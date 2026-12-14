import type { Quote } from './model.js';

export function quoteView({ id, venue, date, guests, email, message, createdAt }: Quote) {
  return { id, venue, date, guests, email, message, createdAt };
}
