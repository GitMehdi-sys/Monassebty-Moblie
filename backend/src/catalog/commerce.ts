import { randomUUID } from 'node:crypto';
import { z } from 'zod';
import { Documents } from '../shared/files.js';
import { HttpError, slug } from '../shared/http.js';
import { weddingDate } from '../shared/dates.js';
import { loadCatalog, saveCatalog, listingInput } from './model.js';

export const assignments = z.object({
  owners: z.record(slug, z.uuid()),
  serviceOwners: z.record(slug, z.uuid()).default({}),
  approved: z.array(z.uuid()).default([]),
  rejected: z.array(z.uuid()).default([]),
});
export const review = z.discriminatedUnion('decision', [
  z.object({ id: z.uuid(), decision: z.literal('approve'), venue: slug.optional() }),
  z.object({ id: z.uuid(), decision: z.literal('reject') }),
]);
export const userRoleChange = z.object({
  id: z.uuid(),
  role: z.enum(['customer', 'vendor', 'rejected']),
});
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
    return { owners: legacy ?? {}, serviceOwners: {}, approved: [], rejected: [], orders: [] };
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
        if (data.venue) {
          const catalog = await loadCatalog(this.directory);
          if (!catalog.venues.some((v) => v.id === data.venue)) throw new HttpError(404, 'Unknown venue.');
          if (Object.hasOwn(owners, data.venue) && owners[data.venue] !== data.id)
            throw new HttpError(409, 'Venue already assigned.');
          current.owners = { ...owners, [data.venue]: data.id };
        }
        if (!current.approved.includes(data.id)) current.approved.push(data.id);
      } else {
        current.owners = Object.fromEntries(Object.entries(owners).filter(([, id]) => id !== data.id));
        current.serviceOwners = Object.fromEntries(
          Object.entries(current.serviceOwners).filter(([, id]) => id !== data.id),
        );
        current.approved = current.approved.filter((id) => id !== data.id);
        current.rejected.push(data.id);
      }
      await this.store.update('access', () => current);
      return { ok: true };
    });
  }

  async setUserRole(id: string, role: 'customer' | 'vendor' | 'rejected') {
    return this.run(async () => {
      const current = await this.read();
      current.rejected = current.rejected.filter((x) => x !== id);
      current.approved = current.approved.filter((x) => x !== id);
      if (role === 'vendor') {
        current.approved.push(id);
      } else {
        current.owners = Object.fromEntries(Object.entries(current.owners).filter(([, owner]) => owner !== id));
        current.serviceOwners = Object.fromEntries(
          Object.entries(current.serviceOwners).filter(([, owner]) => owner !== id),
        );
        if (role === 'rejected') current.rejected.push(id);
      }
      await this.store.update('access', () => current);
      return { ok: true };
    });
  }

  async removeUser(id: string) {
    return this.run(async () => {
      const current = await this.read();
      current.rejected = current.rejected.filter((x) => x !== id);
      current.approved = current.approved.filter((x) => x !== id);
      current.owners = Object.fromEntries(Object.entries(current.owners).filter(([, owner]) => owner !== id));
      current.serviceOwners = Object.fromEntries(
        Object.entries(current.serviceOwners).filter(([, owner]) => owner !== id),
      );
      await this.store.update('access', () => current);
      return { ok: true };
    });
  }

  async vendorServices(vendorId: string) {
    const [catalog, access] = await Promise.all([loadCatalog(this.directory), this.read()]);
    const items: Array<{ category: string; categoryName: string; listing: Record<string, unknown> }> = [];
    for (const category of catalog.categories) {
      for (const listing of category.listings) {
        if (listing.id && access.serviceOwners[listing.id] === vendorId) {
          items.push({ category: category.id, categoryName: category.name, listing });
        }
      }
    }
    return items;
  }

  async createListing(actorId: string | undefined, isAdmin: boolean, raw: z.infer<typeof listingInput>) {
    return this.run(async () => {
      const data = listingInput.parse(raw);
      const catalog = await loadCatalog(this.directory);
      if (!catalog.cities.includes(data.city)) throw new HttpError(400, 'Unknown city.');
      const current = await this.read();
      const id = `${data.category === 'venues' ? 'venue' : data.category}-${randomUUID().slice(0, 8)}`;
      if (data.category === 'venues') {
        const photo = data.photo ?? 'garden';
        const venue = {
          id,
          name: data.name,
          area: data.area ?? data.city,
          type: data.type ?? 'Reception hall',
          photo,
          gallery: [photo, 'dinner', 'florals'],
          capacity: data.capacity!,
          rate: '5.0',
          reviews: 0,
          price: data.price,
          description: data.description,
          city: data.city,
        };
        catalog.venues.push(venue);
        if (!isAdmin && actorId) current.owners[id] = actorId;
        await saveCatalog(this.directory, catalog);
        await this.store.update('access', () => current);
        return { category: 'venues', item: venue };
      }
      const target = catalog.categories.find((c) => c.id === data.category);
      if (!target) throw new HttpError(404, 'Unknown category.');
      const photo =
        data.photo ??
        (data.category === 'catering' ? 'dinner' : data.category === 'photography' ? 'garden' : 'florals');
      const service = {
        id,
        name: data.name,
        description: data.description,
        city: data.city,
        price: data.price,
        rate: '5.0',
        reviews: 0,
        specialty: data.specialty ?? target.name,
        photo,
        gallery: [photo, 'dinner', 'florals'],
      };
      target.listings.push(service);
      if (!isAdmin && actorId) current.serviceOwners[id] = actorId;
      await saveCatalog(this.directory, catalog);
      await this.store.update('access', () => current);
      return { category: target.id, item: service };
    });
  }

  async updateListing(
    listingId: string,
    actorId: string | undefined,
    isAdmin: boolean,
    raw: z.infer<typeof listingInput>,
  ) {
    return this.run(async () => {
      const data = listingInput.parse(raw);
      const catalog = await loadCatalog(this.directory);
      if (!catalog.cities.includes(data.city)) throw new HttpError(400, 'Unknown city.');
      const current = await this.read();
      const venueIndex = catalog.venues.findIndex((v) => v.id === listingId);
      if (venueIndex >= 0) {
        if (!isAdmin && current.owners[listingId] !== actorId) throw new HttpError(403, 'Permission denied.');
        if (data.category !== 'venues') throw new HttpError(400, 'Cannot change a venue into a service category.');
        const existing = catalog.venues[venueIndex]!;
        const photo = data.photo ?? existing.photo;
        const updated = {
          ...existing,
          name: data.name,
          city: data.city,
          area: data.area ?? data.city,
          type: data.type ?? existing.type,
          capacity: data.capacity!,
          price: data.price,
          description: data.description,
          photo,
        };
        catalog.venues[venueIndex] = updated;
        await saveCatalog(this.directory, catalog);
        return { category: 'venues', item: updated };
      }
      for (const category of catalog.categories) {
        const index = category.listings.findIndex((item) => item.id === listingId);
        if (index < 0) continue;
        if (!isAdmin && current.serviceOwners[listingId] !== actorId)
          throw new HttpError(403, 'Permission denied.');
        if (data.category === 'venues') throw new HttpError(400, 'Cannot change a service into a venue.');
        const target = catalog.categories.find((c) => c.id === data.category);
        if (!target) throw new HttpError(404, 'Unknown category.');
        const existing = category.listings[index]!;
        const photo = data.photo ?? existing.photo ?? 'florals';
        const updated = {
          ...existing,
          id: listingId,
          name: data.name,
          description: data.description,
          city: data.city,
          price: data.price,
          specialty: data.specialty ?? existing.specialty ?? target.name,
          photo,
          gallery: existing.gallery ?? [photo, 'dinner', 'florals'],
        };
        if (target.id === category.id) {
          category.listings[index] = updated;
        } else {
          category.listings.splice(index, 1);
          target.listings.push(updated);
        }
        await saveCatalog(this.directory, catalog);
        return { category: target.id, item: updated };
      }
      throw new HttpError(404, 'Listing not found.');
    });
  }

  async deleteListing(listingId: string, actorId: string | undefined, isAdmin: boolean) {
    return this.run(async () => {
      const catalog = await loadCatalog(this.directory);
      const current = await this.read();
      const venueIndex = catalog.venues.findIndex((v) => v.id === listingId);
      if (venueIndex >= 0) {
        if (!isAdmin && current.owners[listingId] !== actorId) throw new HttpError(403, 'Permission denied.');
        catalog.venues.splice(venueIndex, 1);
        delete current.owners[listingId];
        await saveCatalog(this.directory, catalog);
        await this.store.update('access', () => current);
        return { ok: true };
      }
      for (const category of catalog.categories) {
        const index = category.listings.findIndex((item) => item.id === listingId);
        if (index < 0) continue;
        if (!isAdmin && current.serviceOwners[listingId] !== actorId)
          throw new HttpError(403, 'Permission denied.');
        category.listings.splice(index, 1);
        delete current.serviceOwners[listingId];
        await saveCatalog(this.directory, catalog);
        await this.store.update('access', () => current);
        return { ok: true };
      }
      throw new HttpError(404, 'Listing not found.');
    });
  }

  async stats() {
    const catalog = await loadCatalog(this.directory);
    const cityCounts = new Map<string, number>();
    for (const v of catalog.venues) {
      cityCounts.set(v.city, (cityCounts.get(v.city) ?? 0) + 1);
    }
    for (const c of catalog.categories) {
      for (const item of c.listings) {
        if (item.city) cityCounts.set(item.city, (cityCounts.get(item.city) ?? 0) + 1);
      }
    }
    const byCity = [...cityCounts.entries()]
      .sort((a, b) => b[1] - a[1])
      .slice(0, 6)
      .map(([city, count]) => ({ city, count }));
    return {
      venues: catalog.venues.length,
      categories: catalog.categories.map((c) => ({ id: c.id, name: c.name, count: c.listings.length })),
      byCity,
    };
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
