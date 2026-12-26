import { chatRequestSchema, labelRequestSchema, photoRequestSchema, type ChatEvent } from '@tensile/core';
import { Coach, explain } from '../ai.ts';
import { isPremium, me, stream, type Routes, type User } from '../context.ts';
import { check, Problem } from '../problem.ts';

export const aiRoutes: Routes = (app, ctx) => {
  const coach = ctx.config.ai ? new Coach(ctx.config) : null;
  const need = (): Coach => { if (!coach) throw new Problem(501, 'ai-off', 'AI isn’t set up on this server yet. The built-in coach still works.'); return coach; };
  const today = () => new Date(ctx.now()).toISOString().slice(0, 10);
  const allowance = (u: User) => (isPremium(ctx, u) ? ctx.config.AI_DAILY_PREMIUM : ctx.config.AI_DAILY_FREE);

  /** Counts the request first, so several at once can't slip past the limit. */
  const spend = async (u: User): Promise<() => Promise<void>> => {
    const day = today();
    const [r] = await ctx.db.query('insert into ai_usage (user_id, day, calls) values ($1, $2, 1) on conflict (user_id, day) do update set calls = ai_usage.calls + 1 where ai_usage.calls < $3 returning calls', [u.id, day, allowance(u)]);
    if (!r) throw new Problem(429, 'ai-limit', 'That’s all the AI answers for today. The built-in coach still works, and this resets at midnight UTC.');
    return async () => { await ctx.db.query('update ai_usage set calls = calls - 1 where user_id = $1 and day = $2 and calls > 0', [u.id, day]); };
  };
  const limit = { rateLimit: { max: 20, timeWindow: '1 minute' } };

  app.get('/api/ai/usage', async (req) => {
    const u = me(req);
    const [r] = await ctx.db.query('select calls from ai_usage where user_id = $1 and day = $2', [u.id, today()]);
    return { used: (r?.calls as number | undefined) ?? 0, limit: allowance(u) };
  });

  app.post('/api/ai/chat', { bodyLimit: 1024 * 1024, config: limit }, async (req, reply) => {
    const c = need();
    const body = check(chatRequestSchema, req.body);
    const refund = await spend(me(req));
    const stop = new AbortController();
    reply.raw.on('close', () => stop.abort());
    const send = stream(req, reply) as (e: ChatEvent) => void;
    let useful = false;
    try {
      await c.chat(body, (e) => { if (e.type === 'text' || e.type === 'card') useful = true; send(e); }, stop.signal);
    } catch (e) {
      if (!useful) await refund();
      if (!stop.signal.aborted) { const p = explain(e); req.log.warn({ code: p.code, cause: (e as Error).message }, 'chat failed'); send({ type: 'error', code: p.code, message: p.message }); }
    }
    reply.raw.end();
  });

  const picture = async <T>(req: { user: User | null; log: { warn: (o: object, m: string) => void } }, run: (c: Coach) => Promise<T>): Promise<T> => {
    const c = need();
    const refund = await spend(req.user!);
    try { return await run(c); } catch (e) { await refund(); const p = explain(e); req.log.warn({ code: p.code, cause: (e as Error).message }, 'picture failed'); throw p; }
  };
  app.post('/api/ai/photo', { bodyLimit: 9 * 1024 * 1024, config: limit }, (req) => { const b = check(photoRequestSchema, req.body); return picture(req, (c) => c.photo(b.image, b.hint)); });
  app.post('/api/ai/label', { bodyLimit: 9 * 1024 * 1024, config: limit }, (req) => { const b = check(labelRequestSchema, req.body); return picture(req, (c) => c.label(b.image)); });
};
