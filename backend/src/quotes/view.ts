import type { Quote } from './model.js';

export function quoteView({
  requestId,
  id,
  venue,
  date,
  guests,
  email,
  message,
  createdAt,
  recipient,
}: Quote) {
  return {
    requestId,
    id,
    venue,
    date,
    guests,
    email,
    message,
    createdAt,
    status: recipient ? 'delivered' : 'draft',
  };
}
