import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createServer, type AddressInfo } from 'node:net';
import { test } from 'node:test';
import { setTimeout as delay } from 'node:timers/promises';

test('entry point starts all services with local HTTP origins', { timeout: 45000 }, async (t) => {
  const reservations = await Promise.all(
    Array.from({ length: 4 }, async () => {
      const socket = createServer().listen(0, '127.0.0.1');
      await once(socket, 'listening');
      return socket;
    }),
  );
  const ports = reservations.map((socket) => String((socket.address() as AddressInfo).port));
  await Promise.all(
    reservations.map((socket) => new Promise<void>((resolve) => socket.close(() => resolve()))),
  );

  const child = spawn(process.execPath, ['--import', 'tsx', 'src/server.ts'], {
    env: {
      PATH: process.env.PATH,
      SERVICE: 'all',
      LOG_LEVEL: 'silent',
      HOST: '127.0.0.1',
      INTERNAL_HOST: '127.0.0.1',
      PORT: ports[0],
      CATALOG_PORT: ports[1],
      PLANNER_PORT: ports[2],
      QUOTES_PORT: ports[3],
    },
  });
  let errors = '';
  child.stderr.on('data', (chunk) => {
    errors += chunk;
  });
  t.after(async () => {
    if (child.exitCode === null && !child.signalCode) {
      child.kill();
      await once(child, 'exit');
    }
  });
  const deadline = performance.now() + 30000;
  while (performance.now() < deadline) {
    await delay(100);
    assert.equal(child.exitCode, null, errors);
    const response = await fetch(`http://127.0.0.1:${ports[0]}/ready`, {
      signal: AbortSignal.timeout(1000),
    }).catch(() => null);
    if (response) {
      assert.equal(response.status, 200);
      assert.deepEqual(await response.json(), { status: 'ok' });
      return;
    }
  }
  assert.fail('Timed out waiting for the gateway. ' + errors);
});
