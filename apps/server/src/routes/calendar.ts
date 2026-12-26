import { addDays, exerciseById, programEvents, programSchema, settingsSchema, noticeSetting, toDay, toIcs, BRAND, type CalendarEvent } from '@tensile/core';
import { me, type Routes } from '../context.ts';
import { Problem } from '../problem.ts';
import { newToken } from '../security.ts';

/** A private address that calendar apps check for planned sessions. */
export const calendarRoutes: Routes = (app, ctx) => {
  const { db, config } = ctx;
  const link = (req: { protocol: string; host: string }, token: string) => `${config.APP_URL?.replace(/\/$/, '') ?? `${req.protocol}://${req.host}`}/api/calendar/${token}.ics`;

  app.get('/api/calendar', async (req) => {
    const [u] = await db.query('select calendar_token from users where id = $1', [me(req).id]);
    return { url: u?.calendar_token ? link(req, u.calendar_token) : null };
  });
  /** Makes a new address. Any earlier one stops working. */
  app.post('/api/calendar', async (req) => {
    const token = newToken(24);
    await db.query('update users set calendar_token = $2 where id = $1', [me(req).id, token]);
    return { url: link(req, token) };
  });
  app.delete('/api/calendar', async (req) => {
    await db.query('update users set calendar_token = null where id = $1', [me(req).id]);
    return { url: null };
  });

  app.get<{ Params: { token: string } }>('/api/calendar/:token.ics', { config: { public: true, rateLimit: { max: 60, timeWindow: '1 hour' } } }, async (req, reply) => {
    const [u] = await db.query('select id from users where calendar_token = $1', [req.params.token]);
    if (!u) throw new Problem(404, 'not-found', 'This calendar link has been turned off.');
    const rows = await db.query('select id, collection, data from records where user_id = $1 and data is not null and collection in ($2, $3, $4)', [u.id, 'programs', 'settings', 'customExercises']);
    const settings = settingsSchema.safeParse(rows.find((r) => r.collection === 'settings')?.data ?? {});
    const time = settings.success ? noticeSetting(settings.data, 'workout').at : undefined;
    const custom = new Map(rows.filter((r) => r.collection === 'customExercises').map((r) => [r.id as string, r.data.name as string]));
    const from = addDays(toDay(new Date(ctx.now())), -14);
    const events = rows.filter((r) => r.collection === 'programs').flatMap((r): CalendarEvent[] => {
      const p = programSchema.safeParse(r.data);
      return p.success && p.data.status === 'active' ? programEvents({ ...p.data, id: r.id }, from, 14 + 84, { ...(time ? { time } : {}), name: (ex) => exerciseById(ex)?.name ?? custom.get(ex) ?? 'Exercise' }) : [];
    });
    void reply.header('content-type', 'text/calendar; charset=utf-8').header('cache-control', 'private, max-age=900').header('content-disposition', 'inline; filename="training.ics"');
    return toIcs(events, { name: `${BRAND.name} training`, now: new Date(ctx.now()) });
  });
};
