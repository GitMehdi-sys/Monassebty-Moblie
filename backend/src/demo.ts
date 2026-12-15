// Isolated test environment. The optional LAN preview only exposes the UI and gateway routes. Never modify the normal data directory.
import { constants, existsSync } from 'node:fs';
import { copyFile, mkdir, readFile, writeFile } from 'node:fs/promises';
import { demoAccount } from './accounts.js';
import { Calendars } from './catalog/calendar.js';
import { today } from './shared/dates.js';

const directory = './.demo';
await mkdir(directory, { recursive: true, mode: 0o700 });
try {
  await copyFile('./data/catalog.json', directory + '/catalog.json', constants.COPYFILE_EXCL);
} catch (error) {
  if ((error as NodeJS.ErrnoException).code !== 'EEXIST') throw error;
}
const path = directory + '/logins.json';
const credentials = (label: string, password: string) => ({
  email: label + '@demo.example',
  password,
});
const generate = () => ({
  admin: credentials('admin', 'admin12345'),
  customer: credentials('customer', 'customer12'),
  vendor: credentials('vendor', 'vendor1234'),
  pending: credentials('pending', 'pending123'),
});
if (!existsSync(path))
  await writeFile(path, JSON.stringify(generate(), null, 2) + '\n', { flag: 'wx', mode: 0o600 });
const logins: ReturnType<typeof generate> = JSON.parse(await readFile(path, 'utf8'));
const local = { city: 'Laayoune', language: 'en' } as const;
const owner = await demoAccount(directory, { ...local, name: 'Demo owner', ...logins.admin });
await demoAccount(directory, { ...local, name: 'Demo customer', ...logins.customer });
const vendor = await demoAccount(directory, {
  ...local,
  name: 'Verified vendor',
  ...logins.vendor,
  accountType: 'vendor',
  business: 'Sakia Events',
  phone: '0000000001',
});
await demoAccount(directory, {
  ...local,
  name: 'Vendor applicant',
  ...logins.pending,
  accountType: 'vendor',
  business: 'Palmier Events',
  phone: '0000000002',
});
const calendars = new Calendars(directory);
if (!existsSync(directory + '/access.json')) {
  for (const venue of ['demo-1', 'demo-3', 'riad'])
    await calendars.commerce.decide({ id: vendor.id, decision: 'approve', venue });
}
const currentDay = today();
const start = Date.parse(currentDay + 'T12:00:00Z');
const future = (days: number) => new Date(start + days * 86400000).toISOString().slice(0, 10);
const defaults = JSON.parse(await readFile('./data/defaults.json', 'utf8'));
await writeFile(
  directory + '/defaults.json',
  JSON.stringify({ ...defaults, date: currentDay, saved: ['demo-1'] }),
);
for (const venue of await calendars.managed(vendor.id)) {
  const file = directory + '/calendars/' + vendor.id + '-' + venue.id + '.json';
  if (existsSync(file)) continue;
  for (const offset of [3, 7, 14, 21, 30, 60, 90]) {
    await calendars.change(vendor.id, venue.id, future(offset), true);
  }
}
process.env.SUPER_ADMIN_ID = owner.id;
process.env.MONASEBTY_DEMO = 'isolated';
process.env.SERVICE = 'all';
console.log('Simulated payments only. Private test credentials are in backend/.demo/logins.json');
await import('./server.js');
