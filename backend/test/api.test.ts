import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { copyFile, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test, type TestContext } from 'node:test';
import { demoAccount } from '../src/accounts.js';
import { catalogService } from '../src/catalog/controller.js';
import { gateway } from '../src/gateway.js';
import { plannerService } from '../src/planner/controller.js';
import { quoteService } from '../src/quotes/controller.js';

process.env.LOG_LEVEL = 'silent';

const quote = {
  venue: 'riad',
  guests: 180,
  date: String(new Date().getUTCFullYear() + 2) + '-06-15',
  email: 'a@example.com',
};
const plan = {
  revision: 0,
  date: quote.date,
  saved: ['terrace'],
  tasks: [false, true, false, false],
  budget: { Dresses: 1234 },
  groups: { Neighbours: 3 },
};

async function start(dir: string, ownerId?: string) {
  const catalog = catalogService(dir);
  const url = await catalog.listen({ port: 0, host: '127.0.0.1' });
  const planner = plannerService(dir, url);
  const quotes = quoteService(dir, url);
  const app = await gateway(
    {
      catalog: url,
      planner: await planner.listen({ port: 0, host: '127.0.0.1' }),
      quotes: await quotes.listen({ port: 0, host: '127.0.0.1' }),
    },
    ['http://localhost:3000'],
    dir,
    { ownerId, demo: !!ownerId },
  );
  await app.ready();
  async function close() {
    await Promise.all([app.close(), planner.close(), quotes.close(), catalog.close()]);
  }
  return { app, catalog, close, dir };
}

async function setup(t: TestContext) {
  const dir = await mkdtemp(join(tmpdir(), 'monasebty-'));
  for (const name of ['catalog.json', 'defaults.json']) {
    await copyFile(join('data', name), join(dir, name));
  }
  const services = await start(dir);
  t.after(async () => {
    await services.close();
    await rm(dir, { recursive: true, force: true });
  });
  const register = async () => {
    const email = randomUUID() + '@example.com';
    const payload = { email, password: 'New password 398!', name: 'Aïcha', city: 'Rabat', language: 'fr' };
    const response = await services.app.inject({ method: 'POST', url: '/api/v1/auth/register', payload });
    assert.equal(response.statusCode, 201, response.body);
    const { token, profile } = response.json();
    return { headers: { authorization: 'Bearer ' + token }, id: profile.id, payload };
  };
  const user = await register();
  const vendor = await register();
  const assign = async (venue: string) => {
    await writeFile(join(dir, 'vendors.json'), JSON.stringify({ [venue]: vendor.id }));
    const response = await services.app.inject({
      url: '/api/v1/vendor/availability',
      method: 'PUT',
      headers: vendor.headers,
      payload: { venue, date: quote.date, available: true },
    });
    assert.equal(response.statusCode, 200, response.body);
  };
  await assign('riad');
  return { ...services, headers: user.headers, other: vendor.headers, user, vendor, assign };
}

test('restarting the demo makes the pending login match the local credentials', async (t) => {
  const { app, dir } = await setup(t);
  const fields = {
    email: 'pending@demo.example',
    name: 'Vendor applicant',
    city: 'Laayoune',
    language: 'en',
    accountType: 'vendor',
    business: 'Palmier Events',
    phone: '0000000002',
  } as const;
  const login = (password: string) => app.inject({
    method: 'POST',
    url: '/api/v1/auth/login',
    payload: { email: fields.email, password },
  });
  const original = await demoAccount(dir, { ...fields, password: 'Original demo password' });
  const oldLogin = await login('Original demo password');
  assert.equal(oldLogin.statusCode, 200);
  await demoAccount(dir, { ...fields, password: 'Updated demo password' });
  assert.equal((await login('Original demo password')).statusCode, 401);
  const updated = await login('Updated demo password');
  assert.equal(updated.statusCode, 200);
  assert.equal(updated.json().profile.id, original.id);
  assert.equal(updated.json().profile.role, 'pending');
});

test('gateway health, browser preflight and API protections', async (t) => {
  const { app, catalog } = await setup(t);
  assert.equal((await catalog.inject('/assignments')).statusCode, 403);
  for (const path of ['/health', '/ready']) {
    assert.deepEqual((await app.inject(path)).json(), { status: 'ok' });
  }
  const preflight = await app.inject({
    method: 'OPTIONS',
    url: '/api/v1/planner',
    headers: {
      origin: 'http://localhost:3000',
      'access-control-request-method': 'PUT',
      'access-control-request-headers': 'content-type,authorization',
    },
  });
  assert.equal(preflight.statusCode, 204);
  assert.match(String(preflight.headers['access-control-allow-methods']), /PUT/);
  const denied = await app.inject({ url: '/api/v1/venues', headers: { origin: 'https://example.com' } });
  assert.equal(denied.headers['access-control-allow-origin'], undefined);
  assert.ok(denied.headers['x-ratelimit-limit']);
  assert.equal(denied.headers['x-content-type-options'], 'nosniff');
  for (const url of ['/api/v1/planner', '/api/v1/quote-requests']) {
    assert.equal((await app.inject(url)).statusCode, 401);
    assert.equal((await app.inject({ url, headers: { 'x-planner-id': randomUUID() } })).statusCode, 401);
  }
});

test('catalog search, filters, details and live JSON edits', async (t) => {
  const { app, dir, headers, assign } = await setup(t);
  const url = '/api/v1/venues';
  assert.equal((await app.inject(url + '/missing')).statusCode, 404);
  assert.equal((await app.inject(url + '/riad')).json().capacity, 180);
  for (const query of ['minPrice=-1', 'minPrice=20&maxPrice=10', 'capacity=none', 'maxPrice=']) {
    assert.equal((await app.inject(url + '?' + query)).statusCode, 400);
  }
  const results = await app.inject(
    url + '?query=AIN%20terrasse&capacity=large&minPrice=24000&maxPrice=24000',
  );
  assert.equal(results.json().length, 1);
  assert.equal(results.json()[0].id, 'terrace');
  const path = join(dir, 'catalog.json');
  const data = JSON.parse(await readFile(path, 'utf8'));
  data.venues = [{ ...data.venues[0], id: 'new', capacity: 100 }];
  data.city = 'Rabat';
  data.categories = [
    {
      id: 'music',
      name: 'Music',
      description: 'Live music',
      listings: [{ name: 'Band', description: 'Jazz' }],
    },
  ];
  await writeFile(path, JSON.stringify(data));
  const { serverTime, localDate, timeZone, demo, ...catalog } = (await app.inject('/api/v1/catalog')).json();
  assert.ok(serverTime);
  assert.equal(timeZone, 'Africa/Casablanca');
  const morocco = new Intl.DateTimeFormat('sv-SE', { timeZone });
  assert.equal(localDate, morocco.format(new Date(serverTime)));
  const clock = (await app.inject('/api/v1/clock')).json();
  assert.equal(clock.localDate, morocco.format(new Date(clock.serverTime)));
  assert.equal(demo, false);
  Object.assign(data.venues[0], { connected: false, availableDates: [] });
  assert.deepEqual(catalog, data);
  assert.deepEqual((await app.inject(url + '?capacity=small')).json(), data.venues);
  assert.deepEqual((await app.inject('/api/v1/vendor-categories')).json(), data.categories);
  const templateFile = join(dir, 'defaults.json');
  const defaults = JSON.parse(await readFile(templateFile, 'utf8'));
  defaults.budget = { Catering: 25000 };
  await writeFile(templateFile, JSON.stringify(defaults));
  const template = (await app.inject('/api/v1/planner-template')).json();
  assert.deepEqual(template.budget, defaults.budget);
  assert.equal(template.date, morocco.format(new Date()));
  assert.deepEqual(template.checklist.map((task: { id: string }) => task.id), defaults.tasks.map((task: { id: string }) => task.id));
  assert.equal(template.requests, undefined);
  assert.deepEqual((await app.inject({ url: '/api/v1/planner', headers })).json().saved, []);
  await assign('new');
  const submit = (guests: number) =>
    app.inject({
      url: '/api/v1/quote-requests',
      headers,
      method: 'POST',
      payload: { ...quote, venue: 'new', guests },
    });
  assert.equal((await submit(101)).statusCode, 400);
  assert.equal((await submit(100)).statusCode, 201);
  data.venues = [];
  await writeFile(path, JSON.stringify(data));
  assert.equal((await submit(100)).statusCode, 404);
  assert.equal((await app.inject({ url: '/api/v1/planner', headers })).json().requests.length, 1);
});

test('planner edits persist across restarts and checklist edits follow task IDs', async (t) => {
  const { app, dir, close, headers, other } = await setup(t);
  const url = '/api/v1/planner';
  const initial = (await app.inject({ url, headers })).json();
  assert.deepEqual(initial.saved, ['riad']);
  const saved = await app.inject({
    method: 'PUT',
    url,
    headers,
    payload: { ...plan, saved: ['terrace', 'terrace'] },
  });
  assert.equal(saved.statusCode, 200);
  const path = join(dir, 'defaults.json');
  const data = JSON.parse(await readFile(path, 'utf8'));
  data.tasks.reverse();
  data.tasks.push({ id: 'music', title: 'Pick music', subtitle: '', complete: true });
  data.budget = { Music: 50 };
  await writeFile(path, JSON.stringify(data));
  await close();
  const restarted = await start(dir);
  try {
    const current = (await restarted.app.inject({ url, headers })).json();
    assert.deepEqual(current.tasks, [...plan.tasks].reverse().concat(true));
    assert.equal(current.checklist.at(-1).title, 'Pick music');
    assert.deepEqual(current.budget, plan.budget);
    assert.deepEqual(current.groups, plan.groups);
    assert.equal(current.date, plan.date);
    assert.deepEqual(current.saved, plan.saved);
    assert.deepEqual((await restarted.app.inject({ url, headers: other })).json().budget, data.budget);
  } finally {
    await restarted.close();
  }
});

test('invalid replacements do not corrupt state', async (t) => {
  const { app, headers } = await setup(t);
  const url = '/api/v1/planner';
  const initial = (await app.inject({ url, headers })).json();
  for (const change of [
    { saved: ['missing'] },
    { date: '2027-02-29' },
    { tasks: [true] },
    { budget: { DJ: -1 } },
    { groups: { Kids: 1.2 } },
  ]) {
    const response = await app.inject({ method: 'PUT', url, headers, payload: { ...plan, ...change } });
    assert.equal(response.statusCode, 400, response.body);
  }
  const stale = await app.inject({
    method: 'PUT',
    url,
    headers,
    payload: { ...plan, taskIds: ['bad'] },
  });
  assert.equal(stale.statusCode, 409);
  assert.deepEqual((await app.inject({ url, headers })).json(), initial);
});

test('quotes validate against live venue capacity, survive concurrent writes and remain private to a planner', async (t) => {
  const { app, dir, user, headers, other } = await setup(t);
  const url = '/api/v1/quote-requests';
  const post = (change: object) =>
    app.inject({ method: 'POST', url, headers, payload: { ...quote, ...change } });
  for (const change of [{ guests: 181 }, { guests: 0 }, { email: 'bad' }, { message: 'a'.repeat(2001) }]) {
    assert.equal((await post(change)).statusCode, 400);
  }
  assert.equal((await post({ venue: 'unknown' })).statusCode, 404);
  const results = await Promise.all(Array.from({ length: 20 }, (_, i) => post({ message: String(i) })));
  for (const result of results) assert.equal(result.statusCode, 201, result.body);
  const latest = (await post({})).json();
  assert.equal(latest.message, '');
  const requests = (await app.inject({ url, headers })).json();
  assert.equal(requests.length, 21);
  assert.equal(new Set(requests.map((q: { id: string }) => q.id)).size, 21);
  assert.deepEqual(requests[0], latest);
  assert.deepEqual((await app.inject({ url: '/api/v1/planner', headers })).json().requests, requests);
  assert.deepEqual((await app.inject({ url, headers: other })).json(), []);
  assert.equal(JSON.parse(await readFile(join(dir, 'quotes', user.id + '.json'), 'utf8')).length, 21);
});

test('broken documents are preserved and service outages are reported', async (t) => {
  const { app, catalog, dir, headers, user } = await setup(t);
  const url = '/api/v1/planner';
  await app.inject({ url, headers });
  const path = join(dir, 'planners', user.id + '.json');
  await writeFile(path, 'broken private data');
  const response = await app.inject({ url, method: 'PUT', headers, payload: plan });
  assert.equal(response.statusCode, 503);
  assert.doesNotMatch(response.body, /private|json|planners/i);
  assert.equal(await readFile(path, 'utf8'), 'broken private data');
  await catalog.close();
  assert.equal((await app.inject('/ready')).statusCode, 503);
  assert.equal((await app.inject('/health')).statusCode, 200);
  assert.equal((await app.inject('/api/v1/venues')).statusCode, 503);
  assert.equal((await app.inject({ url: '/api/v1/quote-requests', headers })).statusCode, 200);
});

test('authentication, preferences, session revocation and planner conflicts', async (t) => {
  const { app, user, headers } = await setup(t);
  const payload = user.payload;
  const login = (password: string) =>
    app.inject({ method: 'POST', url: '/api/v1/auth/login', payload: { email: payload.email, password } });
  assert.equal((await login('wrong password')).statusCode, 401);
  assert.equal((await app.inject({ url: '/api/v1/auth/register', method: 'POST', payload })).statusCode, 409);
  const profile = await app.inject({
    method: 'PUT',
    url: '/api/v1/profile',
    headers,
    payload: { name: 'Nadia', language: 'ar', city: 'Fes' },
  });
  assert.equal(profile.statusCode, 200);
  assert.equal(profile.json().passwordHash, undefined);
  const loggedIn = (await login(payload.password)).json();
  assert.equal(loggedIn.profile.name, 'Nadia');
  assert.equal(loggedIn.profile.city, 'Fes');
  assert.equal(loggedIn.profile.language, 'ar');
  const save = (date: string) =>
    app.inject({ method: 'PUT', url: '/api/v1/planner', headers, payload: { ...plan, date } });
  assert.equal((await save('2000-01-01')).statusCode, 400);
  assert.equal((await save(plan.date)).json().revision, 1);
  assert.equal((await save(plan.date)).statusCode, 409);
  assert.equal((await app.inject({ method: 'POST', url: '/api/v1/auth/logout', headers })).statusCode, 200);
  assert.equal((await app.inject({ url: '/api/v1/planner', headers })).statusCode, 401);
});

test('only assigned vendors control available dates and receive private requests once', async (t) => {
  const { app, headers, other } = await setup(t);
  const search = (query: string) => app.inject('/api/v1/venues?' + query);
  assert.equal((await search('city=Rabat')).json().length, 0);
  assert.equal((await search('city=Casablanca&date=' + quote.date)).json().length, 1);
  assert.equal((await search('date=2000-01-01')).statusCode, 400);
  assert.equal((await search('date=2027-02-29')).statusCode, 400);
  const requestId = randomUUID();
  const send = (change = {}) =>
    app.inject({
      method: 'POST',
      url: '/api/v1/quote-requests',
      headers,
      payload: { ...quote, requestId, ...change },
    });
  assert.equal((await send({ date: '2000-01-01' })).statusCode, 400);
  assert.equal((await send({ venue: 'terrace' })).statusCode, 409);
  const [a, b] = await Promise.all([send(), send()]);
  assert.equal(a.statusCode, 201);
  assert.equal(a.json().id, b.json().id);
  assert.equal(a.json().status, 'delivered');
  assert.equal((await send({ guests: 50 })).statusCode, 409);
  const inbox = await app.inject({ url: '/api/v1/vendor', headers: other });
  assert.deepEqual(inbox.json().requests, [a.json()]);
  assert.equal((await app.inject({ url: '/api/v1/vendor', headers })).statusCode, 403);
  const close = (auth: typeof headers) =>
    app.inject({
      method: 'PUT',
      url: '/api/v1/vendor/availability',
      headers: auth,
      payload: { venue: 'riad', date: quote.date, available: false },
    });
  assert.equal((await close(headers)).statusCode, 403);
  assert.equal((await close(other)).statusCode, 200);
  assert.equal((await search('date=' + quote.date)).json().length, 0);
  assert.equal((await send({ requestId: randomUUID() })).statusCode, 409);
  assert.equal((await send()).json().id, a.json().id);
});

test('only the configured owner can verify vendors, and role changes apply to existing sessions', async (t) => {
  const initial = await setup(t);
  const { dir, user } = initial;
  await initial.close();
  const { app, close } = await start(dir, user.id);
  t.after(close);
  const register = async (fields: object) =>
    app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: { ...user.payload, email: randomUUID() + '@example.com', ...fields },
    });
  for (const forged of [{ role: 'super_admin' }, { accountType: 'super_admin' }, { accountType: 'vendor' }]) {
    assert.equal((await register(forged)).statusCode, 400);
  }
  const candidate = (
    await register({ accountType: 'vendor', business: 'Test Co', phone: '+212600000000' })
  ).json();
  const buyer = (await register({})).json();
  assert.equal(candidate.profile.role, 'pending');
  assert.equal(buyer.profile.role, 'customer');
  const vendor = { authorization: 'Bearer ' + candidate.token };
  const customer = { authorization: 'Bearer ' + buyer.token };
  const admin = user.headers;
  const url = '/api/v1/admin/vendors';
  const review = (headers: typeof admin, decision: string, venue?: string) =>
    app.inject({ method: 'PUT', url, headers, payload: { decision, id: candidate.profile.id, venue } });
  const profile = async () => (await app.inject({ url: '/api/v1/profile', headers: vendor })).json().role;
  assert.equal((await app.inject({ url: '/api/v1/profile', headers: admin })).json().role, 'super_admin');
  for (const headers of [customer, vendor]) {
    assert.equal((await app.inject({ url, headers })).statusCode, 403);
    assert.equal((await review(headers, 'approve', 'demo-2')).statusCode, 403);
    assert.equal((await app.inject({ url: '/api/v1/vendor', headers })).statusCode, 403);
    assert.equal(
      (
        await app.inject({
          method: 'PUT',
          url: '/api/v1/profile',
          headers,
          payload: { name: 'A', language: 'en', city: 'Laayoune', role: 'super_admin' },
        })
      ).statusCode,
      400,
    );
  }
  const list = (await app.inject({ url, headers: admin })).json();
  assert.equal(list.vendors[0].application.business, 'Test Co');
  assert.equal(list.vendors[0].passwordHash, undefined);
  assert.equal((await review(admin, 'approve', 'riad')).statusCode, 409);
  assert.equal((await review(admin, 'approve', 'demo-2')).statusCode, 200);
  assert.equal(await profile(), 'vendor');
  assert.equal((await app.inject({ url: '/api/v1/vendor', headers: vendor })).json().venues[0].id, 'demo-2');
  assert.equal((await review(admin, 'reject')).statusCode, 200);
  assert.equal(await profile(), 'rejected');
  assert.equal((await app.inject({ url: '/api/v1/vendor', headers: vendor })).statusCode, 403);
});

test('demo checkout enforces the customer role, current price, availability and one booking per day', async (t) => {
  const initial = await setup(t);
  const { dir, headers, other } = initial;
  const payload = { venue: 'riad', date: quote.date, expectedPrice: 18000, requestId: randomUUID() };
  const url = '/api/v1/orders';
  assert.equal((await initial.app.inject({ url, method: 'POST', headers, payload })).statusCode, 403);
  await initial.close();
  const { app, close } = await start(dir, randomUUID());
  t.after(close);
  const pay = (auth: typeof headers, change: object = {}) =>
    app.inject({ url, method: 'POST', headers: auth, payload: { ...payload, ...change } });
  assert.equal((await pay(other)).statusCode, 403);
  assert.equal((await pay(headers, { expectedPrice: 1 })).statusCode, 409);
  assert.equal((await pay(headers, { buyer: randomUUID() })).statusCode, 400);
  assert.equal((await pay(headers, { venue: 'demo-2' })).statusCode, 409);
  const rival = await app.inject({
    method: 'POST',
    url: '/api/v1/auth/register',
    payload: { ...initial.user.payload, email: 'other@example.com' },
  });
  const rivalHeaders = { authorization: 'Bearer ' + rival.json().token };
  const replies = await Promise.all([pay(headers), pay(rivalHeaders, { requestId: randomUUID() })]);
  assert.deepEqual(replies.map((x) => x.statusCode).sort(), [201, 409]);
  const orders = async (auth: typeof headers) => (await app.inject({ url, headers: auth })).json().orders;
  const [winner, loser] = replies[0].statusCode === 201 ? [headers, rivalHeaders] : [rivalHeaders, headers];
  assert.deepEqual(await orders(loser), []);
  const result = await orders(winner);
  assert.equal(result.length, 1);
  assert.equal(result[0].payment, 'simulated');
  assert.equal(result[0].total, 18000);
  assert.equal((await pay(winner, { requestId: result[0].requestId })).json().id, result[0].id);
  assert.deepEqual(await orders(other), result);
  assert.equal((await app.inject('/api/v1/venues?date=' + quote.date)).json().length, 0);
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: '/api/v1/vendor/availability',
        headers: other,
        payload: { venue: 'riad', date: quote.date, available: true },
      })
    ).statusCode,
    409,
  );
});

test('RBAC isolates super_admin dashboard/users/catalog and vendor category listings', async (t) => {
  const initial = await setup(t);
  const { dir, user } = initial;
  await initial.close();
  const { app, close } = await start(dir, user.id);
  t.after(close);
  const admin = user.headers;
  const register = async (fields: object) =>
    (
      await app.inject({
        method: 'POST',
        url: '/api/v1/auth/register',
        payload: { ...user.payload, email: randomUUID() + '@example.com', ...fields },
      })
    ).json();
  const buyer = await register({ name: 'Normal Buyer' });
  const applicant = await register({
    name: 'Flower Vendor',
    accountType: 'vendor',
    business: 'Petal Co',
    phone: '+212600000001',
  });
  const customerHeaders = { authorization: 'Bearer ' + buyer.token };
  const vendorHeaders = { authorization: 'Bearer ' + applicant.token };

  // Customers and pending vendors cannot access admin or vendor listing routes.
  for (const h of [customerHeaders, vendorHeaders]) {
    assert.equal((await app.inject({ url: '/api/v1/admin/dashboard', headers: h })).statusCode, 403);
    assert.equal((await app.inject({ url: '/api/v1/admin/users', headers: h })).statusCode, 403);
    assert.equal(
      (
        await app.inject({
          method: 'POST',
          url: '/api/v1/vendor/listings',
          headers: h,
          payload: {
            category: 'flowers',
            name: 'Blocked',
            city: 'Casablanca',
            price: 5000,
            description: 'Should be forbidden',
          },
        })
      ).statusCode,
      403,
    );
  }

  // Super admin approves vendor account without pre-assigning an existing venue.
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: '/api/v1/admin/vendors',
        headers: admin,
        payload: { id: applicant.profile.id, decision: 'approve' },
      })
    ).statusCode,
    200,
  );
  assert.equal((await app.inject({ url: '/api/v1/profile', headers: vendorHeaders })).json().role, 'vendor');

  // Approved vendor creates, updates, and deletes their own Flowers listing and Venue.
  const createdFlower = await app.inject({
    method: 'POST',
    url: '/api/v1/vendor/listings',
    headers: vendorHeaders,
    payload: {
      category: 'flowers',
      name: 'Roses Atlas',
      city: 'Casablanca',
      specialty: 'Bridal bouquets',
      price: 7000,
      description: 'Fresh roses and table decor.',
    },
  });
  assert.equal(createdFlower.statusCode, 201);
  const flowerId = createdFlower.json().item.id;

  const createdVenue = await app.inject({
    method: 'POST',
    url: '/api/v1/vendor/listings',
    headers: vendorHeaders,
    payload: {
      category: 'venues',
      name: 'Villa Jasmine',
      city: 'Casablanca',
      capacity: 150,
      price: 19000,
      description: 'Private villa venue.',
    },
  });
  assert.equal(createdVenue.statusCode, 201);
  const venueId = createdVenue.json().item.id;

  // Vendor sees their own listings and cannot modify another vendor's venue ('riad').
  const mine = (await app.inject({ url: '/api/v1/vendor', headers: vendorHeaders })).json();
  assert.equal(mine.services.length, 1);
  assert.equal(mine.venues.some((v: { id: string }) => v.id === venueId), true);
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: '/api/v1/vendor/listings/riad',
        headers: vendorHeaders,
        payload: {
          category: 'venues',
          name: 'Hijack',
          city: 'Casablanca',
          capacity: 100,
          price: 1000,
          description: 'Unauthorized edit',
        },
      })
    ).statusCode,
    403,
  );

  // Vendor updates their Flowers listing into Catering and deletes their Venue.
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: '/api/v1/vendor/listings/' + flowerId,
        headers: vendorHeaders,
        payload: {
          category: 'catering',
          name: 'Atlas Feast',
          city: 'Rabat',
          price: 15000,
          description: 'Updated catering package.',
        },
      })
    ).statusCode,
    200,
  );
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: '/api/v1/vendor/listings/' + venueId,
        headers: vendorHeaders,
      })
    ).statusCode,
    200,
  );

  // Super admin checks dashboard graphs data, creates/deletes any listing, and manages/deletes users.
  const dash = (await app.inject({ url: '/api/v1/admin/dashboard', headers: admin })).json();
  assert.ok(dash.users.total >= 3);
  assert.ok(dash.catalog.venues >= 1);
  assert.ok(dash.catalog.categories.length >= 3);

  const adminListing = await app.inject({
    method: 'POST',
    url: '/api/v1/admin/listings',
    headers: admin,
    payload: {
      category: 'photography',
      name: 'Admin Studio',
      city: 'Fes',
      price: 9000,
      description: 'Managed by admin',
    },
  });
  assert.equal(adminListing.statusCode, 201);
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: '/api/v1/admin/listings/' + adminListing.json().item.id,
        headers: admin,
      })
    ).statusCode,
    200,
  );

  // Super admin changes buyer role and deletes buyer user; cannot delete self.
  assert.equal(
    (
      await app.inject({
        method: 'PUT',
        url: '/api/v1/admin/users/' + buyer.profile.id,
        headers: admin,
        payload: { role: 'rejected' },
      })
    ).statusCode,
    200,
  );
  assert.equal((await app.inject({ url: '/api/v1/profile', headers: customerHeaders })).json().role, 'rejected');
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: '/api/v1/admin/users/' + buyer.profile.id,
        headers: admin,
      })
    ).statusCode,
    200,
  );
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: '/api/v1/admin/users/' + user.id,
        headers: admin,
      })
    ).statusCode,
    403,
  );
});
