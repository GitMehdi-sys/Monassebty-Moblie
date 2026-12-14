import { randomUUID } from 'node:crypto';
import { join } from 'node:path';
import { z } from 'zod';
import { Documents } from '../shared/files.js';
import { callService, HttpError, slug } from '../shared/http.js';

export const submission = z.object({
  venue: slug,
  date: z.iso.date(),
  guests: z.int().min(1).max(100_000),
  email: z.email().max(320),
  message: z.string().max(2000).default(''),
});
const quote = submission.extend({ id: z.uuid(), createdAt: z.iso.datetime() });
export type Quote = z.infer<typeof quote>;

export class Quotes {
  private requests: Documents<Quote[]>;

  constructor(
    directory: string,
    private catalog: string,
  ) {
    this.requests = new Documents(join(directory, 'quotes'), z.array(quote));
  }

  async list(id: string) {
    return (await this.requests.read(id)) ?? [];
  }

  async create(id: string, data: z.infer<typeof submission>) {
    const item = z
      .object({ capacity: z.int().positive() })
      .parse(await callService(this.catalog, '/venues/' + data.venue));
    if (data.guests > item.capacity) {
      throw new HttpError(400, `This venue supports up to ${item.capacity} guests.`);
    }
    const record = { ...data, id: randomUUID(), createdAt: new Date().toISOString() };
    await this.requests.update(id, (existing) => [record, ...(existing ?? [])]);
    return record;
  }
}
