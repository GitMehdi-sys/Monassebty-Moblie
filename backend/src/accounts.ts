import { readdir } from 'node:fs/promises';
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
  const salt = randomBytes(16).toString('hex');
  const users = new Documents(join(directory, 'accounts'), account);
  const passwordHash = (await derive(data.password, salt)).toString('hex');
  return users.update(
    digest(data.email),
    (current) =>
      current ??
      account.parse({
        ...data,
        id: randomUUID(),
        salt,
        passwordHash,
        sessions: [],
        application: data.accountType === 'vendor' ? application.parse(data) : undefined,
      }),
  );
}

export function accounts(app: FastifyInstance, directory: string, catalog: string, ownerId?: string) {
  const cities = async () =>
    z.object({ cities: z.array(z.string()) }).parse(await callService(catalog, '/catalog')).cities;
  const access = async () => assignments.parse(await callService(catalog, '/assignments'));
  function roleOf(user: Account, grants: Access): Role {
    if (user.id === ownerId) return 'super_admin';
    if (grants.rejected.includes(user.id)) return 'rejected';
    if (Object.values(grants.owners).includes(user.id)) return 'vendor';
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

  async function applicants() {
    const names = await readdir(join(directory, 'accounts'));
    const result: Account[] = [];
    for (const file of names) {
      if (!/^[0-9a-f]{64}\.json$/.test(file)) continue;
      const user = await users.read(file.slice(0, -5));
      if (user?.application && user.id !== ownerId) result.push(user);
    }
    return result;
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
  return { allow, accountId: async (request: FastifyRequest) => (await authenticate(request)).user.id };
}
