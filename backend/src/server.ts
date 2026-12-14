import { existsSync } from 'node:fs';
import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { catalogService } from './catalog/controller.js';
import { plannerService } from './planner/controller.js';
import { quoteService } from './quotes/controller.js';
import { gateway } from './gateway.js';

if (existsSync('.env')) process.loadEnvFile();
const env = process.env;
const service = z.enum(['all', 'catalog', 'planner', 'quotes', 'gateway']).parse(env.SERVICE ?? 'all');
const port = z.coerce.number().int().min(1).max(65535);
const ports = {
  catalog: port.parse(env.CATALOG_PORT ?? 8081),
  planner: port.parse(env.PLANNER_PORT ?? 8082),
  quotes: port.parse(env.QUOTES_PORT ?? 8083),
  gateway: port.parse(env.PORT ?? 8080),
};
const origin = z.url({ protocol: /^https?$/ });
const urls = {
  catalog: origin.parse(env.CATALOG_URL ?? `http://127.0.0.1:${ports.catalog}`),
  planner: origin.parse(env.PLANNER_URL ?? `http://127.0.0.1:${ports.planner}`),
  quotes: origin.parse(env.QUOTES_URL ?? `http://127.0.0.1:${ports.quotes}`),
};
const directory = env.DATA_DIR ?? './data';
const origins = (env.CORS_ORIGINS ?? '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
const factories = {
  catalog: () => catalogService(directory),
  planner: () => plannerService(directory, urls.catalog),
  quotes: () => quoteService(directory, urls.catalog),
  gateway: () => gateway(urls, origins),
};
const running: FastifyInstance[] = [];

async function close() {
  for (const app of running.reverse()) await app.close();
}

try {
  for (const name of Object.keys(factories) as (keyof typeof factories)[]) {
    if (service !== 'all' && service !== name) continue;
    const app = await factories[name]();
    const host = name === 'gateway' ? (env.HOST ?? '0.0.0.0') : (env.INTERNAL_HOST ?? '127.0.0.1');
    await app.listen({ host, port: ports[name] });
    running.push(app);
  }
} catch (error) {
  await close();
  throw error;
}

process.once('SIGINT', close);
process.once('SIGTERM', close);
