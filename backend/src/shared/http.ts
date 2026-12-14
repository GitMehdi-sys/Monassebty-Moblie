import { randomBytes } from 'node:crypto';
import { STATUS_CODES } from 'node:http';
import Fastify, { type FastifyRequest } from 'fastify';
import { z } from 'zod';

export class HttpError extends Error {
  constructor(
    public statusCode: number,
    message: string,
  ) {
    super(message);
  }
}

export function input<T>(schema: z.ZodType<T>, value: unknown): T {
  const result = schema.safeParse(value);
  if (!result.success) {
    const field = result.error.issues[0]?.path.join('.');
    throw new HttpError(400, field ? `Invalid value for ${field}.` : 'Invalid request.');
  }
  return result.data;
}

export const slug = z.string().regex(/^[a-zA-Z0-9_-]{1,100}$/);
export const distinctIds = (items: { id: string }[]) =>
  new Set(items.map((item) => item.id)).size === items.length;

export function plannerId(request: FastifyRequest) {
  const id = z.uuid().safeParse(request.headers['x-planner-id']);
  if (!id.success) throw new HttpError(400, 'Send a valid UUID in the X-Planner-Id header.');
  return id.data.toLowerCase();
}

const localKey = randomBytes(32).toString('hex');
const serviceKey = () => process.env.INTERNAL_API_KEY || localKey;

export function server(internal = false) {
  const app = Fastify({ logger: { level: process.env.LOG_LEVEL ?? 'info' } });
  if (internal)
    app.addHook('onRequest', async (request) => {
      if (request.url !== '/health' && request.headers['x-service-key'] !== serviceKey())
        throw new HttpError(403, 'Private service.');
    });
  app.get('/health', async () => ({ status: 'ok' }));
  app.setErrorHandler((error, request, reply) => {
    const code = (error as { statusCode?: number }).statusCode ?? 500;
    if (code >= 500) request.log.error(error);
    const message =
      error instanceof HttpError
        ? error.message
        : code >= 500
          ? 'An unexpected error occurred.'
          : STATUS_CODES[code];
    reply.code(code).send({ statusCode: code, error: STATUS_CODES[code], message });
  });
  return app;
}

type Options = { method?: 'PUT' | 'POST' | 'DELETE'; id?: string; body?: unknown; admin?: boolean };

export async function callService(origin: string, path: string, options: Options = {}) {
  try {
    const response = await fetch(new URL(path, origin), {
      method: options.method ?? 'GET',
      headers: {
        'x-service-key': serviceKey(),
        ...(options.id && { 'x-planner-id': options.id }),
        ...(options.admin && { 'x-admin': 'true' }),
        ...(options.body !== undefined && { 'content-type': 'application/json' }),
      },
      body: options.body !== undefined ? JSON.stringify(options.body) : undefined,
      signal: AbortSignal.timeout(4000),
      redirect: 'error',
    });
    const data: unknown = await response.json();
    if (response.ok) return data;
    if (response.status < 500) {
      const error = z.object({ message: z.string() }).parse(data);
      throw new HttpError(response.status, error.message);
    }
  } catch (error) {
    if (error instanceof HttpError) throw error;
  }
  throw new HttpError(503, 'A required service is unavailable.');
}
