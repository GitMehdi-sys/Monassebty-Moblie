import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { resolve } from 'node:path';
import Fastify from 'fastify';
import { lanAddress, preview } from '../src/preview.js';

test('preview serves the Flutter root and only forwards public app paths', async (t) => {
  const app = Fastify();
  app.post('/api/v1/test', async (req) => ({ body: req.body, auth: req.headers.authorization }));
  app.get('/private', async () => ({ secret: true }));
  await app.ready();
  const site = preview(app, resolve('../Monassebty-flutter/web')).listen(0, '127.0.0.1');
  await once(site, 'listening');
  t.after(async () => {
    site.close();
    await app.close();
  });
  const address = site.address();
  assert.ok(address && typeof address !== 'string');
  const origin = 'http://127.0.0.1:' + address.port;
  const index = await fetch(origin);
  assert.equal(index.status, 200);
  assert.match(await index.text(), /flutter_bootstrap.js/);
  for (const path of ['/private', '/.demo/logins.json', '/assets/offline.json']) {
    assert.equal((await fetch(origin + path)).status, 404);
  }
  assert.equal((await fetch(origin, { headers: { origin: 'http://other.example' } })).status, 403);
  const response = await fetch(origin + '/api/v1/test', {
    method: 'POST',
    headers: { origin, 'content-type': 'application/json', authorization: 'Bearer token' },
    body: '{"city":"Laayoune"}',
  });
  assert.deepEqual(await response.json(), { auth: 'Bearer token', body: { city: 'Laayoune' } });
  assert.throws(() => lanAddress('0.0.0.0'));
});
