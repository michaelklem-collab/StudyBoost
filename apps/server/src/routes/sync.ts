import { COLLECTIONS, MAX_RECORD, syncRequestSchema, type Change, type CollectionName, type SyncResponse } from '@tensile/core';
import { me, type Ctx, type Routes } from '../context.ts';
import type { Queryable } from '../db.ts';
import { check } from '../problem.ts';

const PAGE = 500;
/** Roughly how much JSON to send in one answer. */
const PAGE_CHARS = 3_000_000;
const toChange = (r: Record<string, unknown>): Change => ({ c: r.collection as CollectionName, id: r.id as string, t: r.updated_at as number, d: r.data ?? null });

/** Checks each change on its own, so one bad record never blocks the rest. */
function sort(ctx: Ctx, changes: { c: CollectionName; id: string; t: number; d?: unknown }[]) {
  const good = new Map<string, { c: CollectionName; id: string; t: number; json: string | null }>();
  const rejected: SyncResponse['rejected'] = [];
  const latest = ctx.now() + 60_000;
  for (const x of changes) {
    let json: string | null = null;
    if (x.d !== null && x.d !== undefined) {
      const r = COLLECTIONS[x.c].safeParse(x.d);
      if (!r.success) { const i = r.error.issues[0]!; rejected.push({ c: x.c, id: x.id, reason: `${i.path.join('.') || 'record'}: ${i.message}` }); continue; }
      json = JSON.stringify(r.data);
      if (json.length > MAX_RECORD) { rejected.push({ c: x.c, id: x.id, reason: 'This is too large to sync.' }); continue; }
      // Postgres text can't hold this character.
      if (json.includes('\\u0000')) json = json.replaceAll('\\u0000', '');
    }
    const key = `${x.c}/${x.id}`;
    const t = Math.min(x.t, latest);
    if (!good.has(key) || good.get(key)!.t < t) good.set(key, { c: x.c, id: x.id, t, json });
  }
  return { good: [...good.values()], rejected };
}

async function pull(q: Queryable, user: string, cursor: number) {
  const [u] = await q.query('select seq from users where id = $1', [user]);
  const rows = await q.query('select collection, id, data, updated_at, seq from records where user_id = $1 and seq > $2 order by seq limit $3', [user, cursor, PAGE + 1]);
  let size = 0;
  let n = 0;
  while (n < Math.min(rows.length, PAGE) && (n === 0 || size < PAGE_CHARS)) { size += rows[n]!.data ? JSON.stringify(rows[n]!.data).length : 40; n++; }
  const more = n < rows.length;
  return { rows: rows.slice(0, n), more, cursor: more ? (rows[n - 1]!.seq as number) : Math.max(u?.seq ?? 0, (rows.at(-1)?.seq as number | undefined) ?? 0) };
}

export const syncRoutes: Routes = (app, ctx) => {
  app.post('/api/sync', { bodyLimit: 12 * 1024 * 1024, config: { rateLimit: { max: 240, timeWindow: '1 minute' } } }, async (req): Promise<SyncResponse> => {
    const b = check(syncRequestSchema, req.body);
    const user = me(req);
    const { good, rejected } = sort(ctx, b.changes);
    const out = await ctx.db.tx(async (q) => {
      const mine = new Set<string>();
      let winners: Change[] = [];
      if (good.length) {
        // Holding this row keeps one person's changes in order, so another device can never miss one.
        const [u] = await q.query('update users set seq = seq + $2 where id = $1 returning seq', [user.id, good.length]);
        const first = (u!.seq as number) - good.length + 1;
        const saved = await q.query(
          `insert into records (user_id, collection, id, data, updated_at, seq)
           select $1, t.c, t.id, t.d::jsonb, t.t, t.s from unnest($2::text[], $3::text[], $4::text[], $5::bigint[], $6::bigint[]) as t(c, id, d, t, s)
           on conflict (user_id, collection, id) do update set data = excluded.data, updated_at = excluded.updated_at, seq = excluded.seq
           where records.updated_at < excluded.updated_at
           returning collection, id`,
          [user.id, good.map((g) => g.c), good.map((g) => g.id), good.map((g) => g.json), good.map((g) => g.t), good.map((_, i) => first + i)],
        );
        for (const r of saved) mine.add(`${r.collection}/${r.id}`);
        const lost = good.filter((g) => !mine.has(`${g.c}/${g.id}`));
        // Something newer was already saved. Send it back so this device catches up.
        if (lost.length) winners = (await q.query('select collection, id, data, updated_at from records where user_id = $1 and (collection, id) in (select * from unnest($2::text[], $3::text[]))', [user.id, lost.map((g) => g.c), lost.map((g) => g.id)])).map(toChange);
      }
      const page = await pull(q, user.id, b.cursor);
      const news = page.rows.filter((r) => !mine.has(`${r.collection}/${r.id}`)).map(toChange);
      const seen = new Set(news.map((c) => `${c.c}/${c.id}`));
      return { cursor: page.cursor, more: page.more, changes: [...news, ...winners.filter((c) => !seen.has(`${c.c}/${c.id}`))], saved: mine.size };
    });
    if (out.saved) await ctx.hub.send('sync', user.id, String(out.cursor));
    return { cursor: out.cursor, more: out.more, changes: out.changes, rejected, now: ctx.now() };
  });

  /** Tells open devices when there is something new to fetch. */
  app.get('/api/events', (req, reply) => {
    reply.hijack();
    const u = me(req);
    reply.raw.writeHead(200, { 'content-type': 'text/event-stream; charset=utf-8', 'cache-control': 'no-store, no-transform', 'x-accel-buffering': 'no', connection: 'keep-alive' });
    reply.raw.write('retry: 4000\nevent: hello\ndata: 1\n\n');
    ctx.hub.add(u.id, { res: reply.raw, session: u.session });
  });
};
