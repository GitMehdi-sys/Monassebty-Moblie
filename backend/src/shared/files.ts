import { randomUUID } from 'node:crypto';
import { mkdir, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import type { z } from 'zod';

export async function readJson<T>(path: string, schema: z.ZodType<T>): Promise<T> {
  const raw = await readFile(path, 'utf8');
  try {
    return schema.parse(JSON.parse(raw));
  } catch {
    // Avoid logging any private document contents or returning them to clients.
    throw new Error(`Invalid JSON document at ${path}`);
  }
}

async function replace(path: string, value: unknown) {
  await mkdir(dirname(path), { recursive: true, mode: 0o700 });
  const tmp = `${path}.${randomUUID()}.tmp`;
  try {
    await writeFile(tmp, JSON.stringify(value, null, 2) + '\n', { flag: 'wx', mode: 0o600 });
    await rename(tmp, path);
  } finally {
    await rm(tmp, { force: true });
  }
}

// One writer process per service. Serialize read-modify-write operations per planner.
export class Documents<T> {
  private pending = new Map<string, Promise<unknown>>();

  constructor(
    private directory: string,
    private schema: z.ZodType<T>,
  ) {}

  async read(id: string): Promise<T | undefined> {
    try {
      return await readJson(join(this.directory, id + '.json'), this.schema);
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'ENOENT') return undefined;
      throw error;
    }
  }

  async update(id: string, change: (current: T | undefined) => T): Promise<T> {
    const previous = this.pending.get(id) ?? Promise.resolve();
    const operation = previous
      .catch(() => undefined)
      .then(async () => {
        const current = await this.read(id);
        const next = change(current);
        if (next !== current) await replace(join(this.directory, id + '.json'), next);
        return next;
      });
    this.pending.set(id, operation);
    try {
      return await operation;
    } finally {
      if (this.pending.get(id) === operation) this.pending.delete(id);
    }
  }
}
