import { input, plannerId, server } from '../shared/http.js';
import { Quotes, submission } from './model.js';
import { quoteView } from './view.js';

export function quoteService(directory: string, catalog: string) {
  const app = server();
  const quotes = new Quotes(directory, catalog);
  app.get('/quote-requests', async (request) => (await quotes.list(plannerId(request))).map(quoteView));
  app.post('/quote-requests', async (request, reply) => {
    const quote = await quotes.create(plannerId(request), input(submission, request.body));
    return reply.code(201).send(quoteView(quote));
  });
  return app;
}
