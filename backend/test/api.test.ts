import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { copyFile, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test, type TestContext } from 'node:test';
import { catalogService } from '../src/catalog/controller.js';
import { gateway } from '../src/gateway.js';
import { plannerService } from '../src/planner/controller.js';
import { quoteService } from '../src/quotes/controller.js';

process.env.LOG_LEVEL = 'silent';
const headers = { 'x-planner-id': randomUUID() };
const other = { 'x-planner-id': randomUUID() };
const quote = { venue: 'riad', guests: 180, date: '2028-02-29', email: 'a@example.com' };
const plan = {
  date: quote.date,
  saved: ['terrace'],
  tasks: [false, true, false, false],
  budget: { Dresses: 1234 },
  groups: { Neighbours: 3 },
};

async function start(dir: string) {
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
  return services;
}

test('gateway health, browser preflight and API protections', async (t) => {
  const { app } = await setup(t);
  for (const path of ['/health', '/ready']) {
    assert.deepEqual((await app.inject(path)).json(), { status: 'ok' });
  }
  const preflight = await app.inject({
    method: 'OPTIONS',
    url: '/api/v1/planner',
    headers: {
      origin: 'http://localhost:3000',
      'access-control-request-method': 'PUT',
      'access-control-request-headers': 'content-type,x-planner-id',
    },
  });
  assert.equal(preflight.statusCode, 204);
  assert.match(String(preflight.headers['access-control-allow-methods']), /PUT/);
  const denied = await app.inject({ url: '/api/v1/venues', headers: { origin: 'https://example.com' } });
  assert.equal(denied.headers['access-control-allow-origin'], undefined);
  assert.ok(denied.headers['x-ratelimit-limit']);
  assert.equal(denied.headers['x-content-type-options'], 'nosniff');
  for (const url of ['/api/v1/planner', '/api/v1/quote-requests']) {
    assert.equal((await app.inject(url)).statusCode, 400);
    assert.equal((await app.inject({ url, headers: { 'x-planner-id': '../invalid' } })).statusCode, 400);
  }
});

test('catalog search, filters, details and live JSON edits', async (t) => {
  const { app, dir } = await setup(t);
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
  assert.deepEqual((await app.inject('/api/v1/catalog')).json(), data);
  assert.deepEqual((await app.inject(url + '?capacity=small')).json(), data.venues);
  assert.deepEqual((await app.inject('/api/v1/vendor-categories')).json(), data.categories);
  assert.deepEqual((await app.inject({ url: '/api/v1/planner', headers })).json().saved, []);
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
  const { app, dir, close } = await setup(t);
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
  const { app } = await setup(t);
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
  const { app, dir } = await setup(t);
  const url = '/api/v1/quote-requests';
  const post = (change: object) =>
    app.inject({ method: 'POST', url, headers, payload: { ...quote, ...change } });
  for (const change of [
    { guests: 181 },
    { guests: 0 },
    { email: 'bad' },
    { message: 'a'.repeat(2001) },
  ]) {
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
  assert.equal(
    JSON.parse(await readFile(join(dir, 'quotes', headers['x-planner-id'] + '.json'), 'utf8')).length,
    21,
  );
});

test('broken documents are preserved and service outages are reported', async (t) => {
  const { app, catalog, dir } = await setup(t);
  const url = '/api/v1/planner';
  await app.inject({ url, headers });
  const path = join(dir, 'planners', headers['x-planner-id'] + '.json');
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
