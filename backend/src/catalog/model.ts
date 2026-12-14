import { randomUUID } from 'node:crypto';
import { weddingDate } from '../shared/dates.js';
import { mkdir, rename, rm, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { z } from 'zod';
import { readJson } from '../shared/files.js';
import { distinctIds, slug } from '../shared/http.js';

const venue = z.object({
  city: z.string().min(1),
  id: slug,
  name: z.string().min(1),
  area: z.string().min(1),
  type: z.string().min(1),
  photo: slug,
  gallery: z.array(slug),
  capacity: z.int().positive(),
  rate: z.string(),
  reviews: z.int().nonnegative(),
  price: z.int().nonnegative(),
  description: z.string(),
});
const listing = z.object({
  id: slug.optional(),
  name: z.string().min(1),
  description: z.string(),
  city: z.string().min(1).optional(),
  price: z.int().nonnegative().optional(),
  rate: z.string().optional(),
  reviews: z.int().nonnegative().optional(),
  specialty: z.string().optional(),
  photo: slug.optional(),
  gallery: z.array(slug).optional(),
});
const category = listing.extend({ id: slug, listings: z.array(listing).default([]) });
const catalog = z
  .object({
    cities: z.array(z.string().min(1).max(80)).min(1),
    city: z.string().min(1),
    country: z.string().min(1),
    venues: z.array(venue).refine(distinctIds),
    categories: z.array(category).refine(distinctIds),
  })
  .refine(
    (data) =>
      data.cities.includes(data.city) && data.venues.every((venue) => data.cities.includes(venue.city)),
  );
export type Venue = z.infer<typeof venue>;
export type Category = z.infer<typeof category>;
export type Catalog = z.infer<typeof catalog>;

export const listingInput = z
  .strictObject({
    category: slug,
    name: z.string().trim().min(1).max(100),
    city: z.string().trim().min(1).max(80),
    area: z.string().trim().min(1).max(80).optional(),
    type: z.string().trim().min(1).max(80).optional(),
    capacity: z.int().min(1).max(50000).optional(),
    specialty: z.string().trim().min(1).max(80).optional(),
    price: z.int().min(0).max(2_000_000_000),
    description: z.string().trim().min(1).max(2000),
    photo: slug.optional(),
  })
  .refine((data) => data.category !== 'venues' || data.capacity !== undefined, {
    message: 'Venue capacity is required.',
    path: ['capacity'],
  });

export function loadCatalog(directory: string) {
  return readJson(join(directory, 'catalog.json'), catalog);
}

export async function saveCatalog(directory: string, data: Catalog) {
  const valid = catalog.parse(data);
  const path = join(directory, 'catalog.json');
  await mkdir(dirname(path), { recursive: true, mode: 0o700 });
  const tmp = `${path}.${randomUUID()}.tmp`;
  try {
    await writeFile(tmp, JSON.stringify(valid, null, 2) + '\n', { flag: 'wx', mode: 0o600 });
    await rename(tmp, path);
  } finally {
    await rm(tmp, { force: true });
  }
}

const price = z.string().regex(/^\d+$/).transform(Number).pipe(z.int().nonnegative());
export const filters = z
  .object({
    city: z.string().trim().min(1).max(80).optional(),
    date: weddingDate.optional(),
    query: z.string().trim().max(200).optional(),
    capacity: z.enum(['any', 'small', 'medium', 'large']).optional(),
    minPrice: price.optional(),
    maxPrice: price.optional(),
  })
  .refine((q) => q.minPrice === undefined || q.maxPrice === undefined || q.minPrice <= q.maxPrice);

export function search(venues: (Venue & { availableDates: string[] })[], query: z.infer<typeof filters>) {
  const terms = query.query?.toLowerCase().split(/\s+/) ?? [];
  return venues.filter(({ name, area, type, capacity, price, city, availableDates }) => {
    if (query.city && city.toLowerCase() !== query.city.toLowerCase()) return false;
    if (query.date && !availableDates.includes(query.date)) return false;
    const text = [name, area, type, city].join(' ').toLowerCase();
    if (!terms.every((term) => text.includes(term))) return false;
    if (query.minPrice !== undefined && price < query.minPrice) return false;
    if (query.maxPrice !== undefined && price > query.maxPrice) return false;
    switch (query.capacity) {
      case 'small':
        return capacity <= 100;
      case 'medium':
        return capacity > 100 && capacity < 200;
      case 'large':
        return capacity >= 200;
      default:
        return true;
    }
  });
}
