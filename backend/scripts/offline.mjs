import { readFile, writeFile } from 'node:fs/promises';

const catalog = JSON.parse(await readFile('data/catalog.json', 'utf8'));
const defaults = JSON.parse(await readFile('data/defaults.json', 'utf8'));
const snapshot = {
  ...catalog,
  ...defaults,
  date: defaults.date ?? new Intl.DateTimeFormat('sv-SE', { timeZone: 'Africa/Casablanca' }).format(new Date()),
  checklist: defaults.tasks.map(({ id, title, subtitle }) => ({ id, title, subtitle })),
  tasks: defaults.tasks.map((task) => task.complete),
  requests: [],
};
await writeFile('../Monassebty-flutter/assets/offline.json', JSON.stringify(snapshot, null, 2) + '\n');
