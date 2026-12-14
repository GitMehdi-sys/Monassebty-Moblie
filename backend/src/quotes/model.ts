import { readdir } from 'node:fs/promises';
import { weddingDate } from '../shared/dates.js';
import { randomUUID } from 'node:crypto';
import { join } from 'node:path';
import { z } from 'zod';
import { Documents } from '../shared/files.js';
import { callService, HttpError, slug } from '../shared/http.js';

export const submission = z.object({
  requestId: z.uuid().optional(),
  venue: slug,
  date: weddingDate,
  guests: z.int().min(1).max(100_000),
  email: z.email().max(320),
  message: z.string().max(2000).default(''),
});
const quote = submission.extend({
  date: z.iso.date(),
  recipient: z.uuid().optional(),
  id: z.uuid(),
  createdAt: z.iso.datetime(),
});
export type Quote = z.infer<typeof quote>;

export class Quotes {
  private requests: Documents<Quote[]>;

  constructor(
    private directory: string,
    private catalog: string,
  ) {
    this.requests = new Documents(join(directory, 'quotes'), z.array(quote));
  }

  async list(id: string) {
    return (await this.requests.read(id)) ?? [];
  }

  async count() {
    let files: string[];
    try {
      files = await readdir(join(this.directory, 'quotes'));
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'ENOENT') return 0;
      throw error;
    }
    let total = 0;
    for (const file of files) {
      if (!file.endsWith('.json') || !z.uuid().safeParse(file.slice(0, -5)).success) continue;
      total += (await this.list(file.slice(0, -5))).length;
    }
    return total;
  }

  async inbox(id: string) {
    const managed = z
      .array(z.object({ id: slug }))
      .parse(await callService(this.catalog, '/managed', { id }));
    if (managed.length === 0) return [];
    const venues = new Set(managed.map((venue) => venue.id));
    const results: Quote[] = [];
    let files: string[];
    try {
      files = await readdir(join(this.directory, 'quotes'));
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'ENOENT') return [];
      throw error;
    }
    for (const file of files) {
      if (!file.endsWith('.json') || !z.uuid().safeParse(file.slice(0, -5)).success) continue;
      const rows = await this.list(file.slice(0, -5));
      results.push(...rows.filter((q) => q.recipient === id && venues.has(q.venue)));
    }
    return results.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async create(id: string, data: z.infer<typeof submission>) {
    const previous = (rows: Quote[]) => {
      if (!data.requestId) return;
      const match = rows.find((q) => q.requestId === data.requestId);
      if (
        match &&
        Object.keys(data).some((key) => match[key as keyof Quote] !== data[key as keyof typeof data])
      ) {
        throw new HttpError(409, 'Request identifier already used.');
      }
      return match;
    };
    const saved = previous(await this.list(id));
    if (saved) return saved;
    const item = z
      .object({ capacity: z.int().positive(), recipient: z.uuid(), availableDates: z.array(z.iso.date()) })
      .parse(await callService(this.catalog, '/recipient/' + data.venue));
    if (data.guests > item.capacity) {
      throw new HttpError(400, `This venue supports up to ${item.capacity} guests.`);
    }
    if (!item.availableDates.includes(data.date)) throw new HttpError(409, 'Date unavailable.');
    const record = {
      ...data,
      recipient: item.recipient,
      id: randomUUID(),
      createdAt: new Date().toISOString(),
    };
    const rows = await this.requests.update(id, (existing = []) =>
      previous(existing) ? existing : [record, ...existing],
    );
    return previous(rows) ?? record;
  }
}
