import { Commerce, slot, type Store } from './commerce.js';
import { join } from 'node:path';
import { z } from 'zod';
import { Documents } from '../shared/files.js';
import { HttpError } from '../shared/http.js';
import { today } from '../shared/dates.js';
import { loadCatalog } from './model.js';

export class Calendars {
  readonly commerce: Commerce;
  private dates: Documents<string[]>;
  constructor(private directory: string) {
    this.commerce = new Commerce(directory);
    this.dates = new Documents(join(directory, 'calendars'), z.array(z.iso.date()));
  }

  async published(owner: string, venue: string) {
    return (await this.dates.read(owner + '-' + venue)) ?? [];
  }
  async catalog() {
    return this.withDates(await this.commerce.read());
  }

  private async withDates(store: Store) {
    const currentDay = today();
    const owners = new Map(Object.entries(store.owners));
    const booked = new Set(store.orders.map((o) => slot(o.venue, o.date)));
    const data = await loadCatalog(this.directory);
    const venues = await Promise.all(
      data.venues.map(async (venue) => {
        const owner = owners.get(venue.id);
        const dates = owner ? await this.published(owner, venue.id) : [];
        return {
          ...venue,
          connected: Boolean(owner),
          availableDates: dates.filter((d) => d >= currentDay && !booked.has(slot(venue.id, d))),
        };
      }),
    );
    return { ...data, venues };
  }

  async recipient(id: string) {
    const store = await this.commerce.read();
    const owners = new Map(Object.entries(store.owners));
    const venue = (await this.withDates(store)).venues.find((v) => v.id === id);
    if (!venue) throw new HttpError(404, 'Venue not found.');
    const owner = owners.get(id);
    if (!owner) throw new HttpError(409, 'No vendor connected.');
    return { recipient: owner, capacity: venue.capacity, availableDates: venue.availableDates };
  }

  async managed(id: string) {
    const store = await this.commerce.read();
    const owners = new Map(Object.entries(store.owners));
    return (await this.withDates(store)).venues.filter((venue) => owners.get(venue.id) === id);
  }

  async change(id: string, venue: string, date: string, available: boolean) {
    return this.commerce.run(async () => {
      if (
        available &&
        (await this.commerce.read()).orders.some((o) => o.venue === venue && o.date === date)
      ) {
        throw new HttpError(409, 'Date already booked.');
      }
      if (!(await this.managed(id)).some((item) => item.id === venue)) {
        throw new HttpError(403, 'Venue is not assigned to this account.');
      }
      return this.dates.update(id + '-' + venue, (current) => {
        const currentDay = today();
        if (available && date < currentDay) throw new HttpError(400, 'Date has passed.');
        const days = new Set((current ?? []).filter((d) => d >= currentDay));
        if (available) days.add(date);
        else days.delete(date);
        return [...days].sort();
      });
    });
  }
}
