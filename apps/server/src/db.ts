import { mkdir } from 'node:fs/promises';
import { dirname } from 'node:path';
import type { Config } from './config.ts';
import { MIGRATIONS } from './migrations.ts';

// oxlint-disable-next-line typescript/no-explicit-any
export type Row = Record<string, any>;
export interface Queryable { query<T = Row>(sql: string, params?: unknown[]): Promise<T[]> }
/** The small part of a database this app needs, so it can run on Postgres or on the built-in engine. */
export interface Db extends Queryable {
  kind: 'postgres' | 'built-in';
  tx<T>(fn: (q: Queryable) => Promise<T>): Promise<T>;
  /** Tells every running copy of the server that something changed for a person. */
  notify(payload: string): Promise<void>;
  listen(fn: (payload: string) => void): Promise<void>;
  close(): Promise<void>;
}

const CHANNEL = 'app_events';

async function postgres(config: Config): Promise<Db> {
  const { default: pg } = await import('pg');
  pg.types.setTypeParser(20, Number);
  const pool = new pg.Pool({ connectionString: config.DATABASE_URL, max: 12, idleTimeoutMillis: 30_000, connectionTimeoutMillis: 10_000, ...(config.DATABASE_SSL ? { ssl: { rejectUnauthorized: true } } : {}) });
  pool.on('error', (e) => console.error('Idle database connection failed:', e.message));
  let listener: InstanceType<typeof pg.Client> | undefined;
  let closing = false;
  const listen = async (fn: (payload: string) => void): Promise<void> => {
    const c = new pg.Client({ connectionString: config.DATABASE_URL, keepAlive: true, ...(config.DATABASE_SSL ? { ssl: { rejectUnauthorized: true } } : {}) });
    listener = c;
    const again = () => { if (!closing && listener === c) { listener = undefined; setTimeout(() => { if (!closing) listen(fn).catch(() => again()); }, 2000).unref(); } };
    c.on('error', again); c.on('end', again);
    c.on('notification', (m) => { if (m.payload) fn(m.payload); });
    await c.connect();
    await c.query(`listen ${CHANNEL}`);
  };
  return {
    kind: 'postgres',
    query: async <T>(sql: string, params: unknown[] = []) => (await pool.query(sql, params)).rows as T[],
    async tx(fn) {
      const c = await pool.connect();
      try {
        await c.query('begin');
        const out = await fn({ query: async <T>(sql: string, params: unknown[] = []) => (await c.query(sql, params)).rows as T[] });
        await c.query('commit');
        return out;
      } catch (e) { await c.query('rollback').catch(() => {}); throw e; } finally { c.release(); }
    },
    notify: async (payload) => { await pool.query('select pg_notify($1, $2)', [CHANNEL, payload]); },
    listen,
    async close() { closing = true; await listener?.end().catch(() => {}); await pool.end(); },
  };
}

async function builtIn(dir: string): Promise<Db> {
  const { PGlite } = await import('@electric-sql/pglite');
  if (dir !== 'memory://') await mkdir(dirname(dir), { recursive: true });
  const db = await PGlite.create(dir, { parsers: { 20: Number } });
  const listeners = new Set<(p: string) => void>();
  return {
    kind: 'built-in',
    query: async <T>(sql: string, params: unknown[] = []) => (await db.query<T>(sql, params)).rows,
    tx: (fn) => db.transaction((t) => fn({ query: async <T>(sql: string, params: unknown[] = []) => (await t.query<T>(sql, params)).rows })),
    // One process owns this database, so there is nobody else to tell.
    notify: async (payload) => { for (const l of listeners) l(payload); },
    listen: async (fn) => { listeners.add(fn); },
    close: async () => { await db.close(); },
  };
}

export async function openDb(config: Config): Promise<Db> {
  const db = config.DATABASE_URL ? await postgres(config) : await builtIn(config.DATA_DIR);
  await migrate(db);
  return db;
}

/** Runs each migration once, in order. Safe when several servers start together. */
export async function migrate(db: Db): Promise<void> {
  await db.query('create table if not exists migrations (id int primary key, at timestamptz not null default now())');
  for (const [i, statements] of MIGRATIONS.entries()) {
    await db.tx(async (q) => {
      await q.query('lock table migrations in exclusive mode');
      if ((await q.query('select id from migrations where id = $1', [i + 1])).length) return;
      for (const s of statements) await q.query(s);
      await q.query('insert into migrations (id) values ($1)', [i + 1]);
    });
  }
}
