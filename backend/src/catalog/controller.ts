import { review, purchase } from './commerce.js';
import { z } from 'zod';
import { Calendars } from './calendar.js';
import { weddingDate } from '../shared/dates.js';
import { slug, plannerId, HttpError, input, server } from '../shared/http.js';
import { filters, loadCatalog, search } from './model.js';
import { byName } from './view.js';

export function catalogService(directory: string) {
  const app = server(true);
  const calendars = new Calendars(directory);
  app.get('/assignments', async () => calendars.commerce.roles());
  app.put('/assignments', async (request) => calendars.commerce.decide(input(review, request.body)));
  app.post('/orders', async (request) => {
    const { email, ...data } = input(purchase.extend({ email: z.email() }), request.body);
    return calendars.commerce.buy(plannerId(request), email, data, (owner, venue) =>
      calendars.published(owner, venue),
    );
  });
  app.get('/orders', async (request) => {
    const id = plannerId(request);
    const { orders, owners } = await calendars.commerce.read();
    return orders
      .filter((o) => o.buyer === id || (o.vendor === id && owners[o.venue] === id))
      .map(({ vendor, buyer, ...details }) => details);
  });
  app.get('/managed', async (request) => calendars.managed(plannerId(request)));
  app.put('/availability', async (request) => {
    const { venue, date, available } = input(
      z.object({ venue: slug, date: weddingDate, available: z.boolean() }),
      request.body,
    );
    return calendars.change(plannerId(request), venue, date, available);
  });
  app.get<{ Params: { id: string } }>('/recipient/:id', async (request) => {
    return calendars.recipient(input(slug, request.params.id));
  });
  app.get('/catalog', async () => {
    const { city, cities, country, venues, categories } = await calendars.catalog();
    return { city, cities, country, venues: byName(venues), categories: byName(categories) };
  });
  app.get('/venues', async (request) => {
    const query = input(filters, request.query);
    return byName(search((await calendars.catalog()).venues, query));
  });
  app.get<{ Params: { id: string } }>('/venues/:id', async (request) => {
    const item = (await calendars.catalog()).venues.find((v) => v.id === request.params.id);
    if (!item) throw new HttpError(404, 'Venue not found');
    return item;
  });
  app.get('/vendor-categories', async () => byName((await loadCatalog(directory)).categories));
  return app;
}
