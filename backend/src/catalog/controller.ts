import { HttpError, input, server } from '../shared/http.js';
import { filters, loadCatalog, search } from './model.js';
import { byName } from './view.js';

export function catalogService(directory: string) {
  const app = server();
  app.get('/catalog', async () => {
    const { city, country, venues, categories } = await loadCatalog(directory);
    return { city, country, venues: byName(venues), categories: byName(categories) };
  });
  app.get('/venues', async (request) => {
    const query = input(filters, request.query);
    return byName(search((await loadCatalog(directory)).venues, query));
  });
  app.get<{ Params: { id: string } }>('/venues/:id', async (request) => {
    const item = (await loadCatalog(directory)).venues.find((v) => v.id === request.params.id);
    if (!item) throw new HttpError(404, 'Venue not found');
    return item;
  });
  app.get('/vendor-categories', async () => byName((await loadCatalog(directory)).categories));
  return app;
}
