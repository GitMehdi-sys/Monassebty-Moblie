import { purchase } from './catalog/commerce.js';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import { z } from 'zod';
import { accounts } from './accounts.js';
import { localClock } from './shared/dates.js';
import { callService, HttpError, input, server, slug } from './shared/http.js';

type Services = { catalog: string; planner: string; quotes: string };

export async function gateway(
  services: Services,
  origins: string[] = [],
  directory = './data',
  options: { ownerId?: string; demo?: boolean } = {},
) {
  const app = server();
  await app.register(helmet);
  await app.register(cors, {
    origin: origins.length ? origins : true,
    methods: ['GET', 'POST', 'PUT', 'DELETE'],
  });
  await app.register(rateLimit, { max: 120, timeWindow: '1 minute' });

  app.addHook('onSend', async (_, reply) => {
    reply.header('cache-control', 'no-store');
  });
  const { accountId, allow, userSummary } = accounts(app, directory, services.catalog, options.ownerId);
  app.get('/api/v1/orders', async (request) => {
    const user = await allow(request, 'customer', 'vendor');
    return { orders: await callService(services.catalog, '/orders', { id: user.id }) };
  });
  app.post('/api/v1/orders', async (request, reply) => {
    const user = await allow(request, 'customer');
    if (!options.demo) throw new HttpError(403, 'Test checkout disabled.');
    const body = { ...input(purchase, request.body), email: user.email };
    const result = await callService(services.catalog, '/orders', { method: 'POST', id: user.id, body });
    const receipt = z
      .object({
        id: z.uuid(),
        name: z.string(),
        date: z.iso.date(),
        total: z.int(),
        payment: z.literal('simulated'),
        currency: z.literal('MAD'),
      })
      .parse(result);
    return reply.code(201).send(receipt);
  });
  app.get('/api/v1/admin/dashboard', async (request) => {
    await allow(request, 'super_admin');
    const [accountsData, catalogStats, quoteStats] = await Promise.all([
      userSummary(),
      callService(services.catalog, '/stats'),
      callService(services.quotes, '/stats'),
    ]);
    return {
      users: accountsData.summary,
      owners: accountsData.owners,
      vendorRequests: accountsData.users.filter((u) => u.application),
      catalog: catalogStats,
      quotes: quoteStats,
    };
  });
  app.post('/api/v1/admin/listings', async (request, reply) => {
    await allow(request, 'super_admin');
    const created = await callService(services.catalog, '/listings', {
      method: 'POST',
      admin: true,
      body: request.body,
    });
    return reply.code(201).send(created);
  });
  app.put<{ Params: { id: string } }>('/api/v1/admin/listings/:id', async (request) => {
    await allow(request, 'super_admin');
    return callService(services.catalog, '/listings/' + input(slug, request.params.id), {
      method: 'PUT',
      admin: true,
      body: request.body,
    });
  });
  app.delete<{ Params: { id: string } }>('/api/v1/admin/listings/:id', async (request) => {
    await allow(request, 'super_admin');
    return callService(services.catalog, '/listings/' + input(slug, request.params.id), {
      method: 'DELETE',
      admin: true,
    });
  });

  app.get('/api/v1/vendor', async (request) => {
    const { id } = await allow(request, 'vendor');
    const [venues, servicesList, requests] = await Promise.all([
      callService(services.catalog, '/managed', { id }),
      callService(services.catalog, '/vendor-services', { id }),
      callService(services.quotes, '/inbox', { id }),
    ]);
    return { venues, services: servicesList, requests };
  });
  app.post('/api/v1/vendor/listings', async (request, reply) => {
    const { id } = await allow(request, 'vendor');
    const created = await callService(services.catalog, '/listings', {
      method: 'POST',
      id,
      body: request.body,
    });
    return reply.code(201).send(created);
  });
  app.put<{ Params: { id: string } }>('/api/v1/vendor/listings/:id', async (request) => {
    const { id } = await allow(request, 'vendor');
    return callService(services.catalog, '/listings/' + input(slug, request.params.id), {
      method: 'PUT',
      id,
      body: request.body,
    });
  });
  app.delete<{ Params: { id: string } }>('/api/v1/vendor/listings/:id', async (request) => {
    const { id } = await allow(request, 'vendor');
    return callService(services.catalog, '/listings/' + input(slug, request.params.id), {
      method: 'DELETE',
      id,
    });
  });
  app.put('/api/v1/vendor/availability', async (request) =>
    callService(services.catalog, '/availability', {
      id: (await allow(request, 'vendor')).id,
      method: 'PUT',
      body: request.body,
    }),
  );

  app.get('/ready', async () => {
    await Promise.all(Object.values(services).map((url) => callService(url, '/health')));
    return { status: 'ok' };
  });

  app.get('/api/v1/catalog', async () => ({
    ...z.record(z.string(), z.unknown()).parse(await callService(services.catalog, '/catalog')),
    ...localClock(),
    demo: options.demo === true,
  }));
  app.get('/api/v1/clock', async () => localClock());
  app.get('/api/v1/planner-template', async () => callService(services.planner, '/planner-template'));
  app.get('/api/v1/venues', async (request) => {
    const query = new URLSearchParams(input(z.record(z.string(), z.string()), request.query));
    return callService(services.catalog, '/venues?' + query);
  });
  app.get<{ Params: { id: string } }>('/api/v1/venues/:id', async (request) =>
    callService(services.catalog, '/venues/' + input(slug, request.params.id)),
  );
  app.get('/api/v1/vendor-categories', async () => callService(services.catalog, '/vendor-categories'));

  app.get('/api/v1/planner', async (request) => {
    const id = await accountId(request);
    const [plan, requests] = await Promise.all([
      callService(services.planner, '/planner', { id }),
      callService(services.quotes, '/quote-requests', { id }),
    ]);
    return { ...z.record(z.string(), z.unknown()).parse(plan), requests };
  });
  app.put('/api/v1/planner', async (request) =>
    callService(services.planner, '/planner', {
      id: await accountId(request),
      method: 'PUT',
      body: request.body,
    }),
  );

  app.get('/api/v1/quote-requests', async (request) =>
    callService(services.quotes, '/quote-requests', { id: await accountId(request) }),
  );
  app.post('/api/v1/quote-requests', async (request, reply) => {
    const quote = await callService(services.quotes, '/quote-requests', {
      id: await accountId(request),
      method: 'POST',
      body: request.body,
    });
    return reply.code(201).send(quote);
  });
  return app;
}
