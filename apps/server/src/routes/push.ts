import { pushSchema, remindersSchema } from '@tensile/core';
import { me, type Routes } from '../context.ts';
import { check, Problem } from '../problem.ts';

export const pushRoutes: Routes = (app, ctx) => {
  const { db } = ctx;

  app.post('/api/push/subscribe', async (req) => {
    const b = check(pushSchema, req.body);
    // Only real push services, so this can't be used to make the server call other machines.
    const u = new URL(b.endpoint);
    if (ctx.config.production && (u.protocol !== 'https:' || /^(localhost|[\d.]+|\[.*\])$/.test(u.hostname) || !u.hostname.includes('.'))) throw new Problem(422, 'invalid', 'That isn’t a push service address.');
    await db.query('insert into push_subscriptions (endpoint, user_id, p256dh, auth, zone, created_at) values ($1, $2, $3, $4, $5, $6) on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth, zone = excluded.zone', [b.endpoint, me(req).id, b.keys.p256dh, b.keys.auth, b.zone, ctx.now()]);
    await db.query('delete from push_subscriptions where user_id = $1 and endpoint not in (select endpoint from push_subscriptions where user_id = $1 order by created_at desc limit 10)', [me(req).id]);
    return { ok: true };
  });

  app.post<{ Body: { endpoint?: string } }>('/api/push/unsubscribe', async (req) => {
    await db.query('delete from push_subscriptions where user_id = $1 and endpoint = $2', [me(req).id, String(req.body?.endpoint ?? '')]);
    return { ok: true };
  });

  /** The app works out reminders from the plan and sends the next few days here. */
  app.put('/api/push/reminders', { bodyLimit: 256 * 1024 }, async (req) => {
    const list = [...new Map(check(remindersSchema, req.body).reminders.map((r) => [r.id, r])).values()].filter((r) => r.at > ctx.now());
    const u = me(req);
    await db.tx(async (q) => {
      await q.query('delete from reminders where user_id = $1', [u.id]);
      if (list.length) await q.query('insert into reminders (user_id, id, kind, title, body, at, url) select $1, t.* from unnest($2::text[], $3::text[], $4::text[], $5::text[], $6::bigint[], $7::text[]) as t', [u.id, list.map((r) => r.id), list.map((r) => r.kind), list.map((r) => r.title), list.map((r) => r.body), list.map((r) => r.at), list.map((r) => r.url)]);
    });
    return { scheduled: list.length };
  });

  app.post('/api/push/test', { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } }, async (req) => {
    const sent = await ctx.push.send(me(req).id, { title: 'Notifications are working', body: 'This is what a reminder looks like.', url: '/you/notifications', tag: 'test', kind: 'test' });
    if (!sent) throw new Problem(409, 'no-devices', 'None of your devices accepted a notification. Turn them on again and retry.');
    return { sent };
  });
};
