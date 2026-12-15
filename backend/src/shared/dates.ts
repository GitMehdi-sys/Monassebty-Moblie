import { z } from 'zod';

const timeZone = 'Africa/Casablanca';
const calendar = new Intl.DateTimeFormat('sv-SE', { timeZone });
export const today = (instant = new Date()) => calendar.format(instant);
export const localClock = (instant = new Date()) => ({
  serverTime: instant.toISOString(),
  localDate: today(instant),
  timeZone,
});
export const weddingDate = z.iso
  .date()
  .refine((date) => {
    const current = today();
    return date >= current && Number(date.slice(0, 4)) <= Number(current.slice(0, 4)) + 20;
  });
