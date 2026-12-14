import { readdir, rm } from 'node:fs/promises';
import { assignments, review } from './catalog/commerce.js';
import { callService } from './shared/http.js';
import { createHash, randomBytes, randomUUID, scrypt, timingSafeEqual } from 'node:crypto';
import { join } from 'node:path';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { Documents } from './shared/files.js';
import { HttpError, input } from './shared/http.js';

const credentials = z.object({
  email: z.email().max(320).toLowerCase(),
  password: z.string().min(10).max(128),
});
const profile = z.object({
  name: z.string().trim().min(1).max(80),
  language: z.enum(['ar', 'fr', 'en']),
  city: z.string().min(1).max(80),
});
const application = z.object({
  business: z.string().trim().min(2).max(100),
  phone: z
    .string()
    .trim()
    .regex(/^\+?[0-9](?:[ -]?[0-9]){7,14}$/),
});
const registration = credentials
  .extend(profile.shape)
  .extend({
    accountType: z.enum(['customer', 'vendor']).default('customer'),
    business: application.shape.business.optional(),
    phone: application.shape.phone.optional(),
  })
  .strict();
const account = profile.extend({
  application: application.optional(),
  id: z.uuid(),
  email: z.email(),
  salt: z.string(),
  passwordHash: z.string(),
  sessions: z.array(z.object({ hash: z.string(), expires: z.number() })),
});
type Account = z.infer<typeof account>;
const digest = (value: string) => createHash('sha256').update(value).digest('hex');
type Role = 'super_admin' | 'vendor' | 'pending' | 'rejected' | 'customer';
type Access = z.infer<typeof assignments>;
const forbidden = () => new HttpError(403, 'Permission denied.');

const unauthorized = () => new HttpError(401, 'Sign in again.');

function derive(password: string, salt: string) {
  return new Promise<Buffer>((resolve, reject) =>
    scrypt(password, salt, 64, { N: 32768, r: 8, p: 3, maxmem: 64 * 1024 ** 2 }, (error, key) =>
      error ? reject(error) : resolve(key),
    ),
  );
}

export async function demoAccount(directory: string, fields: z.input<typeof registration>) {
  const data = registration.parse(fields);
  const users = new Documents(join(directory, 'accounts'), account);
  const key = digest(data.email);
  const existing = await users.read(key);
  const salt = existing?.salt ?? randomBytes(16).toString('hex');
  const passwordHash = (await derive(data.password, salt)).toString('hex');
  const vendor = data.accountType === 'vendor' ? application.parse(data) : undefined;
  return users.update(key, (current) => {
    if (!current) {
      return account.parse({ ...data, id: randomUUID(), salt, passwordHash, sessions: [], application: vendor });
    }
    const passwordChanged = current.passwordHash !== passwordHash;
    if (!passwordChanged && (current.application || !vendor)) return current;
    return {
      ...current,
      salt,
      passwordHash,
      sessions: passwordChanged ? [] : current.sessions,
      application: current.application ?? vendor,
    };
  });
}

export function accounts(app: FastifyInstance, directory: string, catalog: string, ownerId?: string) {
  const cities = async () =>
    z.object({ cities: z.array(z.string()) }).parse(await callService(catalog, '/catalog')).cities;
  const access = async () => assignments.parse(await callService(catalog, '/assignments'));
  function roleOf(user: Account, grants: Access): Role {
    if (user.id === ownerId) return 'super_admin';
    if (grants.rejected.includes(user.id)) return 'rejected';
    if (grants.approved.includes(user.id) || Object.values(grants.owners).includes(user.id)) return 'vendor';
    return user.application ? 'pending' : 'customer';
  }
  function details(user: Account, grants: Access) {
    const { id, name, email, city, language, application } = user;
    return { id, name, email, city, language, application, role: roleOf(user, grants) };
  }
  const publicProfile = async (user: Account) => details(user, await access());
  async function allow(request: FastifyRequest, ...roles: Role[]) {
    const { user } = await authenticate(request);
    if (!roles.includes(roleOf(user, await access()))) throw forbidden();
    return user;
  }

  async function listAccounts() {
    let names: string[];
    try {
      names = await readdir(join(directory, 'accounts'));
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'ENOENT') return [];
      throw error;
    }
    const result: Array<{ key: string; user: Account }> = [];
    for (const file of names) {
      if (!/^[0-9a-f]{64}\.json$/.test(file)) continue;
      const key = file.slice(0, -5);
      const user = await users.read(key);
      if (user && user.id !== ownerId) result.push({ key, user });
    }
    return result;
  }

  async function applicants() {
    return (await listAccounts()).map((entry) => entry.user).filter((user) => Boolean(user.application));
  }

  async function userSummary() {
    const [entries, grants] = await Promise.all([listAccounts(), access()]);
    const counts = { total: entries.length, customer: 0, vendor: 0, pending: 0, rejected: 0 };
    const list = entries.map(({ user }) => {
      const info = details(user, grants);
      if (info.role !== 'super_admin') counts[info.role]++;
      return info;
    });
    return { users: list, summary: counts, owners: grants.owners };
  }

  app.get('/api/v1/admin/vendors', async (request) => {
    await allow(request, 'super_admin');
    const grants = await access();
    return { owners: grants.owners, vendors: (await applicants()).map((user) => details(user, grants)) };
  });
  app.put('/api/v1/admin/vendors', async (request) => {
    await allow(request, 'super_admin');
    const data = input(review, request.body);
    if (!(await applicants()).some((user) => user.id === data.id))
      throw new HttpError(404, 'Vendor application not found.');
    return callService(catalog, '/assignments', { method: 'PUT', body: data });
  });
  app.get('/api/v1/admin/users', async (request) => {
    await allow(request, 'super_admin');
    const { users: list, summary } = await userSummary();
    return { users: list, summary };
  });
  app.put<{ Params: { id: string } }>('/api/v1/admin/users/:id', async (request) => {
    await allow(request, 'super_admin');
    const targetId = input(z.uuid(), request.params.id);
    if (targetId === ownerId) throw new HttpError(403, 'Cannot modify super admin.');
    const body = input(
      z.strictObject({
        role: z.enum(['customer', 'vendor', 'rejected']).optional(),
        name: profile.shape.name.optional(),
        city: profile.shape.city.optional(),
        language: profile.shape.language.optional(),
      }),
      request.body,
    );
    const match = (await listAccounts()).find((entry) => entry.user.id === targetId);
    if (!match) throw new HttpError(404, 'User not found.');
    if (body.city) await checkCity(body.city);
    if (body.role) {
      await callService(catalog, '/user-role', {
        method: 'PUT',
        body: { id: targetId, role: body.role },
      });
    }
    const updated = await users.update(match.key, (current) => ({
      ...current!,
      ...(body.name !== undefined && { name: body.name }),
      ...(body.city !== undefined && { city: body.city }),
      ...(body.language !== undefined && { language: body.language }),
    }));
    return publicProfile(updated);
  });
  app.delete<{ Params: { id: string } }>('/api/v1/admin/users/:id', async (request) => {
    await allow(request, 'super_admin');
    const targetId = input(z.uuid(), request.params.id);
    if (targetId === ownerId) throw new HttpError(403, 'Cannot delete super admin.');
    const match = (await listAccounts()).find((entry) => entry.user.id === targetId);
    if (!match) throw new HttpError(404, 'User not found.');
    await callService(catalog, '/user-access/' + targetId, { method: 'DELETE' });
    await rm(join(directory, 'accounts', match.key + '.json'), { force: true });
    return { ok: true };
  });
  const users = new Documents(join(directory, 'accounts'), account);
  async function authenticate(request: FastifyRequest) {
    const token = request.headers.authorization?.match(/^Bearer ([a-f0-9]{64})\.([a-f0-9]{64})$/);
    if (!token) throw unauthorized();
    const key = token[1]!;
    const hash = digest(token[2]!);
    const user = await users.read(key);
    if (!user?.sessions.some((s) => s.hash === hash && s.expires > Date.now())) throw unauthorized();
    return { user, key, hash };
  }
  async function checkCity(city: string) {
    if (!(await cities()).includes(city)) throw new HttpError(400, 'Unknown city.');
  }

  for (const action of ['register', 'login']) {
    app.post(
      '/api/v1/auth/' + action,
      { config: { rateLimit: { max: 12, timeWindow: '1 minute' } } },
      async (request, reply) => {
        const { email, password } = input(credentials, request.body);
        const key = digest(email);
        const signUp = action === 'register' ? input(registration, request.body) : undefined;
        const fields = signUp ? input(profile, signUp) : undefined;
        const vendor = signUp?.accountType === 'vendor' ? input(application, signUp) : undefined;
        if (fields) await checkCity(fields.city);
        const existing = await users.read(key);
        const salt = existing?.salt ?? randomBytes(16).toString('hex');
        const derived = await derive(password, salt);
        if (!fields && (!existing || !timingSafeEqual(derived, Buffer.from(existing.passwordHash, 'hex')))) {
          throw unauthorized();
        }
        const secret = randomBytes(32).toString('hex');
        const user = await users.update(key, (current) => {
          if (fields && current) throw new HttpError(409, 'Email already registered.');
          const base = current ?? {
            ...fields!,
            application: vendor,
            email,
            id: randomUUID(),
            salt,
            passwordHash: derived.toString('hex'),
            sessions: [],
          };
          const sessions = base.sessions.filter((s) => s.expires > Date.now()).slice(-7);
          sessions.push({ hash: digest(secret), expires: Date.now() + 7 * 86400000 });
          return { ...base, sessions };
        });
        return reply
          .code(fields ? 201 : 200)
          .send({ token: key + '.' + secret, profile: await publicProfile(user) });
      },
    );
  }
  app.get('/api/v1/profile', async (request) => publicProfile((await authenticate(request)).user));
  app.put('/api/v1/profile', async (request) => {
    const { key } = await authenticate(request);
    const fields = input(profile.strict(), request.body);
    await checkCity(fields.city);
    return publicProfile(await users.update(key, (user) => ({ ...user!, ...fields })));
  });
  app.post('/api/v1/auth/logout', async (request) => {
    const { key, hash } = await authenticate(request);
    await users.update(key, (user) => ({
      ...user!,
      sessions: user!.sessions.filter((s) => s.hash !== hash),
    }));
    return { ok: true };
  });
  return {
    allow,
    userSummary,
    accountId: async (request: FastifyRequest) => (await authenticate(request)).user.id,
  };
}
