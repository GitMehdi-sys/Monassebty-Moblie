import type { Category, Venue } from './model.js';

export function byName<T extends Venue | Category>(items: T[]) {
  return items.sort((a, b) => a.name.localeCompare(b.name));
}
