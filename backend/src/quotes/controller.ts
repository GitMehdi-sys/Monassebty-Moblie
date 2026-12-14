import { input, plannerId, server } from '../shared/http.js';
import { Quotes, submission } from './model.js';
import { quoteView } from './view.js';

export function quoteService(directory: string, catalog: string) {
  const app = server(true);
  const quotes = new Quotes(directory, catalog);
  app.get('/inbox', async (request) => (await quotes.inbox(plannerId(request))).map(quoteView));
  app.get('/stats', async () => ({ total: await quotes.count() }));
  app.get('/quote-requests', async (request) => (await quotes.list(plannerId(request))).map(quoteView));
  app.post('/quote-requests', async (request, reply) => {
    const quote = await quotes.create(plannerId(request), input(submission, request.body));
    return reply.code(201).send(quoteView(quote));
  });
  return app;
}
