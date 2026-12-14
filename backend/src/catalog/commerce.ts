import { randomUUID } from 'node:crypto';
import { z } from 'zod';
import { Documents } from '../shared/files.js';
import { HttpError, slug } from '../shared/http.js';
import { weddingDate } from '../shared/dates.js';
import { loadCatalog } from './model.js';

export const assignments = z.object({
  owners: z.record(slug, z.uuid()),
  rejected: z.array(z.uuid()),
});
export const review = z.discriminatedUnion('decision', [
  z.object({ id: z.uuid(), decision: z.literal('approve'), venue: slug }),
  z.object({ id: z.uuid(), decision: z.literal('reject') }),
]);
export const purchase = z.strictObject({
  requestId: z.uuid(),
  venue: slug,
  date: weddingDate,
  expectedPrice: z.int().nonnegative(),
});
const order = z.object({
  id: z.uuid(),
  requestId: z.uuid(),
  buyer: z.uuid(),
  vendor: z.uuid(),
  email: z.email(),
  venue: slug,
  name: z.string(),
  date: z.iso.date(),
  total: z.int().nonnegative(),
  currency: z.literal('MAD'),
  payment: z.literal('simulated'),
  createdAt: z.iso.datetime(),
});
const state = assignments.extend({ orders: z.array(order) });
export type Store = z.infer<typeof state>;
export const slot = (venue: string, date: string) => venue + ':' + date;

// The catalog service is the sole writer. Serialize calendar changes and purchases
// together so a booking cannot race a date withdrawal or vendor reassignment.
export class Commerce {
  private store: Documents<Store>;
  private queue = Promise.resolve();
  constructor(private directory: string) {
    this.store = new Documents(directory, state);
  }

  run<T>(operation: () => Promise<T>) {
    const next = this.queue.then(operation);
    this.queue = next.then(
      () => {},
      () => {},
    );
    return next;
  }

  async read(): Promise<Store> {
    const current = await this.store.read('access');
    if (current) return current;
    // Retain private assignments from installations predating vendor review.
    const legacy = await new Documents(this.directory, assignments.shape.owners).read('vendors');
    return { owners: legacy ?? {}, rejected: [], orders: [] };
  }

  async roles() {
    return assignments.parse(await this.read());
  }

  async decide(data: z.infer<typeof review>) {
    return this.run(async () => {
      const current = await this.read();
      const { owners } = current;
      current.rejected = current.rejected.filter((id) => id !== data.id);
      if (data.decision === 'approve') {
        const catalog = await loadCatalog(this.directory);
        if (!catalog.venues.some((v) => v.id === data.venue)) throw new HttpError(404, 'Unknown venue.');
        if (Object.hasOwn(owners, data.venue) && owners[data.venue] !== data.id)
          throw new HttpError(409, 'Venue already assigned.');
        current.owners = { ...owners, [data.venue]: data.id };
      } else {
        current.owners = Object.fromEntries(Object.entries(owners).filter(([, id]) => id !== data.id));
        current.rejected.push(data.id);
      }
      await this.store.update('access', () => current);
      return { ok: true };
    });
  }

  async buy(
    buyer: string,
    email: string,
    data: z.infer<typeof purchase>,
    dates: (id: string, venue: string) => Promise<string[]>,
  ) {
    return this.run(async () => {
      const current = await this.read();
      const existing = current.orders.find((o) => o.buyer === buyer && o.requestId === data.requestId);
      if (existing) {
        if (
          existing.date !== data.date ||
          existing.venue !== data.venue ||
          existing.total !== data.expectedPrice
        ) {
          throw new HttpError(409, 'Checkout ID already used.');
        }
        return existing;
      }
      const venue = (await loadCatalog(this.directory)).venues.find((v) => v.id === data.venue);
      const vendor = current.owners[data.venue];
      if (
        !venue ||
        typeof vendor !== 'string' ||
        vendor === buyer ||
        venue.price !== data.expectedPrice ||
        current.orders.some((o) => o.venue === data.venue && o.date === data.date) ||
        !(await dates(vendor, data.venue)).includes(data.date)
      ) {
        throw new HttpError(409, 'Venue, date or price changed.');
      }
      const result = order.parse({
        id: randomUUID(),
        requestId: data.requestId,
        buyer,
        email,
        vendor,
        venue: venue.id,
        name: venue.name,
        date: data.date,
        total: venue.price,
        currency: 'MAD',
        payment: 'simulated',
        createdAt: new Date().toISOString(),
      });
      current.orders.unshift(result);
      await this.store.update('access', () => current);
      return result;
    });
  }
}
