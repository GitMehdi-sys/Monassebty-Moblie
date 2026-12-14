import { existsSync } from 'node:fs';
import { z } from 'zod';
import { catalogService } from './catalog/controller.js';
import { plannerService } from './planner/controller.js';
import { quoteService } from './quotes/controller.js';
import { gateway } from './gateway.js';

const demo = process.env.MONASEBTY_DEMO === 'isolated';
if (!demo && existsSync('.env')) process.loadEnvFile();
const env = process.env;
const service = z.enum(['all', 'catalog', 'planner', 'quotes', 'gateway']).parse(env.SERVICE ?? 'all');
if (demo) delete env.INTERNAL_API_KEY;
if (service !== 'all' || env.INTERNAL_API_KEY !== undefined) {
  if ((env.INTERNAL_API_KEY?.trim().length ?? 0) < 32)
    throw new Error('Set a shared INTERNAL_API_KEY of at least 32 characters.');
}
const port = z.coerce.number().int().min(1).max(65535);
const ports = {
  catalog: port.parse(env.CATALOG_PORT ?? 8081),
  planner: port.parse(env.PLANNER_PORT ?? 8082),
  quotes: port.parse(env.QUOTES_PORT ?? 8083),
  gateway: port.parse(env.PORT ?? 8080),
};
const origin = z.url({ protocol: /^https?$/ });
if (demo) {
  for (const key of ['CATALOG_URL', 'PLANNER_URL', 'QUOTES_URL']) delete env[key];
  env.INTERNAL_HOST = env.HOST = '127.0.0.1';
}
const urls = {
  catalog: origin.parse(env.CATALOG_URL ?? `http://127.0.0.1:${ports.catalog}`),
  planner: origin.parse(env.PLANNER_URL ?? `http://127.0.0.1:${ports.planner}`),
  quotes: origin.parse(env.QUOTES_URL ?? `http://127.0.0.1:${ports.quotes}`),
};
const directory = demo ? './.demo' : (env.DATA_DIR ?? './data');
const ownerId = z.uuid().optional().parse(env.SUPER_ADMIN_ID);
const origins = (env.CORS_ORIGINS ?? '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const factories = {
  catalog: () => catalogService(directory),
  planner: () => plannerService(directory, urls.catalog),
  quotes: () => quoteService(directory, urls.catalog),
  gateway: () => gateway(urls, origins, directory, { ownerId, demo }),
};
const running: Array<() => Promise<void>> = [];

async function close() {
  for (const stop of running.reverse()) await stop();
}

try {
  for (const name of Object.keys(factories) as (keyof typeof factories)[]) {
    if (service !== 'all' && service !== name) continue;
    const app = await factories[name]();
    const host = name === 'gateway' ? (env.HOST ?? '0.0.0.0') : (env.INTERNAL_HOST ?? '127.0.0.1');
    await app.listen({ host, port: ports[name] });
    running.push(async () => {
      await app.close();
    });
    if (demo && name === 'gateway' && process.argv.includes('--lan')) {
      const { startPreview } = await import('./preview.js');
      running.push(await startPreview(app, port.parse(env.PREVIEW_PORT ?? 8765)));
    }
  }
} catch (error) {
  await close();
  throw error;
}

process.once('SIGINT', close);
process.once('SIGTERM', close);
