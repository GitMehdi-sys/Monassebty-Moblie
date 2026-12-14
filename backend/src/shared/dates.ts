import { z } from 'zod';

const calendar = new Intl.DateTimeFormat('sv-SE', { timeZone: 'Africa/Casablanca' });
export const today = () => calendar.format(new Date());
export const weddingDate = z.iso
  .date()
  .refine((date) => date >= today() && Number(date.slice(0, 4)) <= Number(today().slice(0, 4)) + 20);
