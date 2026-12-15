import { today, weddingDate } from '../shared/dates.js';
import { join } from 'node:path';
import { z } from 'zod';
import { Documents, readJson } from '../shared/files.js';
import { callService, distinctIds, HttpError, slug } from '../shared/http.js';

const amounts = (max: number) =>
  z
    .record(z.string().min(1).max(80), z.int().min(0).max(max))
    .refine((items) => Object.keys(items).length <= 100);
const fields = z.object({
  date: z.iso.date(),
  saved: z.array(slug).max(500),
  budget: amounts(2_000_000_000),
  groups: amounts(1_000_000),
});
const task = z.object({ id: slug, complete: z.boolean() });
const defaults = fields.extend({
  date: z.iso.date().optional(),
  tasks: z
    .array(task.extend({ title: z.string().min(1), subtitle: z.string() }))
    .min(1)
    .max(500)
    .refine(distinctIds),
});
const stored = fields.extend({
  revision: z.int().nonnegative().default(0),
  tasks: z.array(task).refine(distinctIds),
});
export const replacement = fields.extend({
  revision: z.int().nonnegative(),
  date: weddingDate,
  tasks: z.array(z.boolean()).max(500),
  taskIds: z.array(slug).max(500).optional(),
});
export type Plan = z.infer<typeof stored>;
export type Template = z.infer<typeof defaults>;

export class Planners {
  private plans: Documents<Plan>;

  constructor(
    private directory: string,
    private catalog: string,
  ) {
    this.plans = new Documents(join(directory, 'planners'), stored);
  }

  private template() {
    return readJson(join(this.directory, 'defaults.json'), defaults);
  }

  private initial(template: Template) {
    const current = today();
    const date = template.date && template.date >= current ? template.date : current;
    return stored.parse({ ...template, date });
  }

  async guestTemplate() {
    const template = await this.template();
    return { plan: this.initial(template), template };
  }

  private async context() {
    const [template, venues, categories] = await Promise.all([
      this.template(),
      callService(this.catalog, '/venues'),
      callService(this.catalog, '/vendor-categories'),
    ]);
    const ids = new Set([
      ...z
        .array(z.object({ id: slug }))
        .parse(venues)
        .map((v) => v.id),
      ...z
        .array(z.object({ listings: z.array(z.object({ id: slug.optional() })).default([]) }))
        .parse(categories)
        .flatMap((c) => c.listings.map((item) => item.id).filter((id): id is string => Boolean(id))),
    ]);
    return { template, ids };
  }

  async load(id: string) {
    const { template, ids } = await this.context();
    const plan = await this.plans.update(
      id,
      (current) =>
        current ?? this.initial(template),
    );
    return { plan, template, ids };
  }

  async save(id: string, data: z.infer<typeof replacement>) {
    const { template, ids } = await this.context();
    if (data.saved.some((venueId) => !ids.has(venueId))) {
      throw new HttpError(400, 'One or more saved venue IDs are unknown.');
    }
    if (data.tasks.length !== template.tasks.length) {
      throw new HttpError(400, 'Expected one completion value per checklist task.');
    }
    const taskIds = data.taskIds ?? template.tasks.map((task) => task.id);
    if (
      taskIds.length !== data.tasks.length ||
      new Set(taskIds).size !== taskIds.length ||
      template.tasks.some((task) => !taskIds.includes(task.id))
    ) {
      throw new HttpError(409, 'Checklist changed. Reload the planner.');
    }
    const result = await this.plans.update(id, (current) => {
      if (data.revision !== (current?.revision ?? 0)) {
        throw new HttpError(409, 'Planner changed. Reload the planner.');
      }
      return stored.parse({
        ...data,
        revision: data.revision + 1,
        saved: [...new Set(data.saved)],
        tasks: taskIds.map((id, i) => ({ id, complete: data.tasks[i] })),
      });
    });
    return result.revision;
  }
}
