import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import { z } from 'zod';
import { callService, input, plannerId, server, slug } from './shared/http.js';

type Services = { catalog: string; planner: string; quotes: string };

export async function gateway(services: Services, origins: string[] = []) {
  const app = server();
  await app.register(helmet);
  await app.register(cors, {
    origin: origins.length ? origins : true,
    methods: ['GET', 'POST', 'PUT'],
  });
  await app.register(rateLimit, { max: 120, timeWindow: '1 minute' });

  app.get('/ready', async () => {
    await Promise.all(Object.values(services).map((url) => callService(url, '/health')));
    return { status: 'ok' };
  });

  app.get('/api/v1/catalog', async () => callService(services.catalog, '/catalog'));
  app.get('/api/v1/venues', async (request) => {
    const query = new URLSearchParams(input(z.record(z.string(), z.string()), request.query));
    return callService(services.catalog, '/venues?' + query);
  });
  app.get<{ Params: { id: string } }>('/api/v1/venues/:id', async (request) =>
    callService(services.catalog, '/venues/' + input(slug, request.params.id)),
  );
  app.get('/api/v1/vendor-categories', async () => callService(services.catalog, '/vendor-categories'));

  app.get('/api/v1/planner', async (request) => {
    const id = plannerId(request);
    const [plan, requests] = await Promise.all([
      callService(services.planner, '/planner', { id }),
      callService(services.quotes, '/quote-requests', { id }),
    ]);
    return { ...z.record(z.string(), z.unknown()).parse(plan), requests };
  });
  app.put('/api/v1/planner', async (request) =>
    callService(services.planner, '/planner', {
      id: plannerId(request),
      method: 'PUT',
      body: request.body,
    }),
  );

  app.get('/api/v1/quote-requests', async (request) =>
    callService(services.quotes, '/quote-requests', { id: plannerId(request) }),
  );
  app.post('/api/v1/quote-requests', async (request, reply) => {
    const quote = await callService(services.quotes, '/quote-requests', {
      id: plannerId(request),
      method: 'POST',
      body: request.body,
    });
    return reply.code(201).send(quote);
  });
  return app;
}
