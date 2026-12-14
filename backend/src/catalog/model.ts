import { join } from 'node:path';
import { z } from 'zod';
import { readJson } from '../shared/files.js';
import { distinctIds, slug } from '../shared/http.js';

const venue = z.object({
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
const listing = z.object({ name: z.string().min(1), description: z.string() });
const category = listing.extend({ id: slug, listings: z.array(listing).default([]) });
const catalog = z.object({
  city: z.string().min(1),
  country: z.string().min(1),
  venues: z.array(venue).refine(distinctIds),
  categories: z.array(category).refine(distinctIds),
});
export type Venue = z.infer<typeof venue>;
export type Category = z.infer<typeof category>;

const price = z.string().regex(/^\d+$/).transform(Number).pipe(z.int().nonnegative());
export const filters = z
  .object({
    query: z.string().trim().max(200).optional(),
    capacity: z.enum(['any', 'small', 'medium', 'large']).optional(),
    minPrice: price.optional(),
    maxPrice: price.optional(),
  })
  .refine((q) => q.minPrice === undefined || q.maxPrice === undefined || q.minPrice <= q.maxPrice);

export function loadCatalog(directory: string) {
  return readJson(join(directory, 'catalog.json'), catalog);
}

export function search(venues: Venue[], query: z.infer<typeof filters>) {
  const terms = query.query?.toLowerCase().split(/\s+/) ?? [];
  return venues.filter(({ name, area, type, capacity, price }) => {
    const text = [name, area, type].join(' ').toLowerCase();
    if (!terms.every((term) => text.includes(term))) return false;
    if (query.minPrice !== undefined && price < query.minPrice) return false;
    if (query.maxPrice !== undefined && price > query.maxPrice) return false;
    switch (query.capacity) {
      case 'small':
        return capacity <= 100;
      case 'medium':
        return capacity > 100 && capacity <= 200;
      case 'large':
        return capacity > 200;
      default:
        return true;
    }
  });
}
