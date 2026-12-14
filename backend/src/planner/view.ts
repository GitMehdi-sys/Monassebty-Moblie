import type { Plan, Template } from './model.js';

export function plannerView(plan: Plan, template: Template, ids: Set<string>) {
  const completed = new Map(plan.tasks.map((task) => [task.id, task.complete]));
  return {
    ...plan,
    saved: [...new Set(plan.saved)].filter((id) => ids.has(id)),
    tasks: template.tasks.map((task) => completed.get(task.id) ?? task.complete),
    checklist: template.tasks.map(({ id, title, subtitle }) => ({ id, title, subtitle })),
  };
}
