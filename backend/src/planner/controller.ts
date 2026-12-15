import { input, plannerId, server } from '../shared/http.js';
import { Planners, replacement } from './model.js';
import { plannerView } from './view.js';

export function plannerService(directory: string, catalog: string) {
  const app = server(true);
  const plans = new Planners(directory, catalog);
  app.get('/planner-template', async () => {
    const { plan, template } = await plans.guestTemplate();
    return plannerView(plan, template, new Set(plan.saved));
  });
  app.get('/planner', async (request) => {
    const { plan, template, ids } = await plans.load(plannerId(request));
    return plannerView(plan, template, ids);
  });
  app.put('/planner', async (request) => {
    const revision = await plans.save(plannerId(request), input(replacement, request.body));
    return { ok: true, revision };
  });
  return app;
}
