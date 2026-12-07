import Fastify from 'fastify';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import { Prisma, PrismaClient } from '@prisma/client';
import { z } from 'zod';

const prisma = new PrismaClient();
const app = Fastify({ logger: { level: process.env.LOG_LEVEL ?? 'info' } });
const plannerHeader = z.string().uuid();
const taskTitles = [
  'Set the wedding date', 'Choose a venue', 'Confirm the guest list', 'Book a photographer',
];
const defaults = {
  date: '2027-05-17', saved: ['riad'],
  tasks: [true, false, false, false],
  budget: { Venue: 30000, Catering: 35000, Photography: 10000 },
  groups: { Family: 80, Friends: 50, 'Other guests': 20 },
};

await app.register(helmet);
await app.register(cors, {
  origin: (origin, callback) => {
    const configured = (process.env.CORS_ORIGINS ?? '').split(',').map((s) => s.trim()).filter(Boolean);
    callback(null, configured.length === 0 || origin === undefined || configured.includes(origin));
  },
});
await app.register(rateLimit, { max: 120, timeWindow: '1 minute' });

const badRequest = (message: string) => ({ statusCode: 400, error: 'Bad Request', message });
const plannerIdFrom = (request: { headers: Record<string, unknown> }) => {
  const parsed = plannerHeader.safeParse(request.headers['x-planner-id']);
  return parsed.success ? parsed.data : null;
};
const dateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/).refine((value) => {
  const date = new Date(`${value}T00:00:00.000Z`);
  return !Number.isNaN(date.valueOf()) && date.toISOString().slice(0, 10) === value;
});
const planSchema = z.object({
  date: dateSchema,
  saved: z.array(z.string().min(1).max(100)).max(500),
  tasks: z.array(z.boolean()).length(taskTitles.length),
  budget: z.record(z.string().min(1).max(80), z.number().int().min(0).max(2_000_000_000)).refine((v) => Object.keys(v).length <= 100),
  groups: z.record(z.string().min(1).max(80), z.number().int().min(0).max(1_000_000)).refine((v) => Object.keys(v).length <= 100),
});

async function ensurePlanner(id: string) {
  return prisma.planner.upsert({
    where: { id },
    create: {
      id, date: new Date(`${defaults.date}T00:00:00.000Z`),
      saved: { create: [{ venueId: 'riad' }] },
      tasks: { create: taskTitles.map((title, index) => ({ taskId: String(index), title, complete: defaults.tasks[index]! })) },
      budget: { create: Object.entries(defaults.budget).map(([category, amount]) => ({ category, amount })) },
      groups: { create: Object.entries(defaults.groups).map(([name, count]) => ({ name, count })) },
    },
    update: {},
  });
}

function plannerResponse(p: Prisma.PlannerGetPayload<{
  include: { saved: { include: { venue: true } }; tasks: true; budget: true; groups: true; requests: { include: { venue: true }; orderBy: { createdAt: 'desc' } } };
}>) {
  return {
    date: p.date.toISOString().slice(0, 10),
    saved: p.saved.map((item) => item.venueId),
    tasks: [...p.tasks].sort((a, b) => Number(a.taskId) - Number(b.taskId)).map((item) => item.complete),
    budget: Object.fromEntries(p.budget.map((item) => [item.category, item.amount])),
    groups: Object.fromEntries(p.groups.map((item) => [item.name, item.count])),
    requests: p.requests.map((item) => ({
      id: item.id, venue: item.venueId, date: item.date.toISOString().slice(0, 10),
      guests: item.guests, email: item.email, message: item.message, createdAt: item.createdAt.toISOString(),
    })),
  };
}

app.get('/health', async () => ({ status: 'ok' }));

app.get('/api/v1/venues', async (request, reply) => {
  const q = z.object({
    query: z.string().max(200).optional(), capacity: z.enum(['any', 'small', 'medium', 'large']).optional(),
    minPrice: z.coerce.number().int().min(0).optional(), maxPrice: z.coerce.number().int().min(0).optional(),
  }).safeParse(request.query);
  if (!q.success) return reply.code(400).send(badRequest(q.error.message));
  const term = q.data.query?.trim();
  const capacity = q.data.capacity;
  const venues = await prisma.venue.findMany({
    where: {
      ...(term ? { OR: [
        { name: { contains: term, mode: 'insensitive' as const } },
        { area: { contains: term, mode: 'insensitive' as const } },
        { type: { contains: term, mode: 'insensitive' as const } },
      ] } : {}),
      ...(capacity === 'small' ? { capacity: { lte: 100 } } : {}),
      ...(capacity === 'medium' ? { capacity: { gt: 100, lte: 200 } } : {}),
      ...(capacity === 'large' ? { capacity: { gte: 201 } } : {}),
      ...(q.data.minPrice !== undefined || q.data.maxPrice !== undefined ? { price: { ...(q.data.minPrice !== undefined ? { gte: q.data.minPrice } : {}), ...(q.data.maxPrice !== undefined ? { lte: q.data.maxPrice } : {}) } } : {}),
    }, orderBy: { name: 'asc' },
  });
  return venues;
});

app.get<{ Params: { id: string } }>('/api/v1/venues/:id', async (request, reply) => {
  const venue = await prisma.venue.findUnique({ where: { id: request.params.id } });
  return venue ?? reply.code(404).send({ statusCode: 404, error: 'Not Found', message: 'Venue not found' });
});

app.get('/api/v1/vendor-categories', async () => prisma.vendorCategory.findMany({ orderBy: { name: 'asc' } }));

app.get('/api/v1/planner', async (request, reply) => {
  const id = plannerIdFrom(request);
  if (!id) return reply.code(400).send(badRequest('Send a valid UUID in the X-Planner-Id header.'));
  await ensurePlanner(id);
  const planner = await prisma.planner.findUniqueOrThrow({
    where: { id }, include: { saved: { include: { venue: true } }, tasks: true, budget: true, groups: true, requests: { include: { venue: true }, orderBy: { createdAt: 'desc' } } },
  });
  return plannerResponse(planner);
});

app.put('/api/v1/planner', async (request, reply) => {
  const id = plannerIdFrom(request);
  if (!id) return reply.code(400).send(badRequest('Send a valid UUID in the X-Planner-Id header.'));
  const parsed = planSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send(badRequest(parsed.error.message));
  const data = parsed.data;
  const venueCount = await prisma.venue.count({ where: { id: { in: data.saved } } });
  if (venueCount !== new Set(data.saved).size) return reply.code(400).send(badRequest('One or more saved venue IDs are unknown.'));
  await ensurePlanner(id);
  await prisma.$transaction([
    prisma.planner.update({ where: { id }, data: { date: new Date(`${data.date}T00:00:00.000Z`) } }),
    prisma.savedVenue.deleteMany({ where: { plannerId: id } }),
    prisma.savedVenue.createMany({ data: data.saved.map((venueId) => ({ plannerId: id, venueId })), skipDuplicates: true }),
    prisma.checklistTask.deleteMany({ where: { plannerId: id } }),
    prisma.checklistTask.createMany({ data: data.tasks.map((complete, index) => ({ plannerId: id, taskId: String(index), title: taskTitles[index]!, complete })) }),
    prisma.budgetItem.deleteMany({ where: { plannerId: id } }),
    prisma.budgetItem.createMany({ data: Object.entries(data.budget).map(([category, amount]) => ({ plannerId: id, category, amount })) }),
    prisma.guestGroup.deleteMany({ where: { plannerId: id } }),
    prisma.guestGroup.createMany({ data: Object.entries(data.groups).map(([name, count]) => ({ plannerId: id, name, count })) }),
  ]);
  return { ok: true };
});

const quoteSchema = z.object({
  venue: z.string().min(1).max(100), date: dateSchema,
  guests: z.number().int().min(1).max(100_000),
  email: z.string().email().max(320), message: z.string().max(2000).default(''),
});

app.get('/api/v1/quote-requests', async (request, reply) => {
  const id = plannerIdFrom(request);
  if (!id) return reply.code(400).send(badRequest('Send a valid UUID in the X-Planner-Id header.'));
  const items = await prisma.quoteRequest.findMany({ where: { plannerId: id }, orderBy: { createdAt: 'desc' } });
  return items.map((item) => ({ id: item.id, venue: item.venueId, date: item.date.toISOString().slice(0, 10), guests: item.guests, email: item.email, message: item.message, createdAt: item.createdAt.toISOString() }));
});

app.post('/api/v1/quote-requests', async (request, reply) => {
  const id = plannerIdFrom(request);
  if (!id) return reply.code(400).send(badRequest('Send a valid UUID in the X-Planner-Id header.'));
  const parsed = quoteSchema.safeParse(request.body);
  if (!parsed.success) return reply.code(400).send(badRequest(parsed.error.message));
  await ensurePlanner(id);
  const venue = await prisma.venue.findUnique({ where: { id: parsed.data.venue } });
  if (!venue) return reply.code(404).send({ statusCode: 404, error: 'Not Found', message: 'Venue not found' });
  if (parsed.data.guests > venue.capacity) return reply.code(400).send(badRequest(`This venue supports up to ${venue.capacity} guests.`));
  const item = await prisma.quoteRequest.create({ data: {
    plannerId: id, venueId: venue.id, date: new Date(`${parsed.data.date}T00:00:00.000Z`),
    guests: parsed.data.guests, email: parsed.data.email, message: parsed.data.message,
  } });
  return reply.code(201).send({ id: item.id, venue: item.venueId, date: item.date.toISOString().slice(0, 10), guests: item.guests, email: item.email, message: item.message, createdAt: item.createdAt.toISOString() });
});

app.setErrorHandler((error, _request, reply) => {
  app.log.error(error);
  if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2025') {
    return reply.code(404).send({ statusCode: 404, error: 'Not Found', message: 'Resource not found' });
  }
  return reply.code(500).send({ statusCode: 500, error: 'Internal Server Error', message: 'An unexpected error occurred.' });
});

const port = Number(process.env.PORT ?? 8080);
try {
  await app.listen({ host: process.env.HOST ?? '0.0.0.0', port });
} catch (error) {
  app.log.error(error);
  await prisma.$disconnect();
  process.exit(1);
}

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.on(signal, async () => {
    await app.close();
    await prisma.$disconnect();
    process.exit(0);
  });
}
