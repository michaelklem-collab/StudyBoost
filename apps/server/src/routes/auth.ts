import { changePasswordSchema, confirmSchema, detailsSchema, forgotSchema, loginSchema, newId, recoverSchema, registerSchema, resetSchema, type Me, type SessionInfo } from '@tensile/core';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { isPremium, me, type Ctx, type Routes, type User } from '../context.ts';
import { check, Problem } from '../problem.ts';
import { deviceName, hashPassword, hashToken, newCode, newToken, verifyPassword } from '../security.ts';
import { cancelSubscription } from './billing.ts';

const DAY = 86_400_000;
const LIFETIME = 90 * DAY;
export const cookieNames = ['__Host-session', 'session'] as const;

const secure = (ctx: Ctx, req: FastifyRequest) => ctx.config.APP_URL?.startsWith('https:') === true || req.protocol === 'https';

async function signIn(ctx: Ctx, req: FastifyRequest, reply: FastifyReply, user: string): Promise<{ session: string; token?: string }> {
  const token = newToken();
  const id = newId();
  const now = ctx.now();
  await ctx.db.query('insert into sessions (token_hash, id, user_id, device, created_at, last_seen, expires_at) values ($1, $2, $3, $4, $5, $5, $6)', [hashToken(token), id, user, deviceName(req.headers['user-agent'], req.native), now, now + LIFETIME]);
  // The phone apps keep the token in the device's own secure storage. Browsers never get to see it.
  if (req.native) return { session: id, token };
  const https = secure(ctx, req);
  void reply.setCookie(cookieNames[https ? 0 : 1], token, { path: '/', httpOnly: true, sameSite: 'lax', secure: https, maxAge: LIFETIME / 1000 });
  return { session: id };
}
const clear = (reply: FastifyReply) => { for (const n of cookieNames) void reply.clearCookie(n, { path: '/', httpOnly: true, sameSite: 'lax', secure: n.startsWith('__Host-') }); };

/** Finds who a request belongs to and keeps their session alive while they use the app. */
export async function findUser(ctx: Ctx, req: FastifyRequest): Promise<User | null> {
  const token = req.native ? /^Bearer (\S+)$/i.exec(req.headers.authorization ?? '')?.[1] : req.cookies[cookieNames[0]] ?? req.cookies[cookieNames[1]];
  if (!token) return null;
  const hash = hashToken(token);
  const now = ctx.now();
  const [r] = await ctx.db.query('select s.id as session, s.last_seen, u.id, u.email, u.name, u.birth_year, u.created_at, u.premium_until, u.recovery is not null as recovery from sessions s join users u on u.id = s.user_id where s.token_hash = $1 and s.expires_at > $2', [hash, now]);
  if (!r) return null;
  if (now - r.last_seen > 3_600_000) await ctx.db.query('update sessions set last_seen = $2, expires_at = $3 where token_hash = $1', [hash, now, now + LIFETIME]);
  return { id: r.id, email: r.email, name: r.name, birthYear: r.birth_year, createdAt: r.created_at, premiumUntil: r.premium_until, recovery: r.recovery, session: r.session };
}

const view = (ctx: Ctx, u: User): Me => ({ id: u.id, email: u.email, name: u.name, premium: isPremium(ctx, u), createdAt: u.createdAt, recovery: u.recovery });
// Counted by address even when logged in, so having many accounts doesn't buy more guesses.
const strict = (max: number, timeWindow: string) => ({ public: true, rateLimit: { max, timeWindow, keyGenerator: (req: FastifyRequest) => req.ip } });

export const authRoutes: Routes = (app, ctx) => {
  const { db, config } = ctx;
  // Used when an email is unknown, so a wrong address takes as long as a wrong password.
  const decoy = hashPassword(newToken(), config.SCRYPT_LOG_N);
  const load = async (id: string, session: string): Promise<User> => {
    const [u] = await db.query('select * from users where id = $1', [id]);
    return { id: u!.id, email: u!.email, name: u!.name, birthYear: u!.birth_year, createdAt: u!.created_at, premiumUntil: u!.premium_until, recovery: u!.recovery !== null, session };
  };
  const enter = async (req: FastifyRequest, reply: FastifyReply, id: string) => { const { session, token } = await signIn(ctx, req, reply, id); return { me: view(ctx, await load(id, session)), ...(token ? { token } : {}) }; };
  const confirm = async (id: string, password: string) => {
    const [u] = await db.query('select password from users where id = $1', [id]);
    if (!u || !(await verifyPassword(password, u.password))) throw new Problem(403, 'wrong-password', 'That password isn’t right.', { password: 'That password isn’t right.' });
  };

  app.post('/api/auth/register', { config: strict(10, '1 hour') }, async (req, reply) => {
    const b = check(registerSchema, req.body);
    if (new Date(ctx.now()).getUTCFullYear() - b.birthYear <= config.MIN_AGE) throw new Problem(403, 'too-young', `Accounts are for people over ${config.MIN_AGE}. We only ask for your birth year, so if you turned ${config.MIN_AGE} this year you can sign up from January.`, { birthYear: `You need to be over ${config.MIN_AGE}.` });
    const id = newId(); const recovery = newCode(16);
    const made = await db.query('insert into users (id, email, name, password, birth_year, created_at, recovery) values ($1, $2, $3, $4, $5, $6, $7) on conflict (email) do nothing returning id', [id, b.email, b.name, await hashPassword(b.password, config.SCRYPT_LOG_N), b.birthYear, ctx.now(), hashToken(recovery)]);
    if (!made.length) throw new Problem(409, 'email-taken', 'There is already an account with this email. Log in instead?', { email: 'This email already has an account.' });
    // Shown once. After this, only its hash exists.
    return { ...(await enter(req, reply, id)), recovery };
  });

  app.post('/api/auth/login', { config: strict(10, '10 minutes') }, async (req, reply) => {
    const b = check(loginSchema, req.body);
    const [u] = await db.query('select id, password from users where email = $1', [b.email]);
    const ok = await verifyPassword(b.password, u?.password ?? (await decoy));
    if (!u || !ok) throw new Problem(401, 'wrong-login', 'That email and password don’t match.');
    return enter(req, reply, u.id);
  });

  app.get('/api/auth/me', { config: { public: true } }, async (req) => ({ me: req.user ? view(ctx, req.user) : null }));

  app.post('/api/auth/logout', { config: { public: true } }, async (req, reply) => {
    if (req.user) {
      await db.query('delete from sessions where id = $1', [req.user.session]);
      await ctx.hub.cut(req.user.id, req.user.session);
    }
    clear(reply);
    return { ok: true };
  });

  app.post('/api/auth/password', { config: { rateLimit: { max: 10, timeWindow: '10 minutes' } } }, async (req) => {
    const b = check(changePasswordSchema, req.body);
    const u = me(req);
    await confirm(u.id, b.current);
    await db.query('update users set password = $2 where id = $1', [u.id, await hashPassword(b.next, config.SCRYPT_LOG_N)]);
    const others = await db.query('delete from sessions where user_id = $1 and id <> $2 returning id', [u.id, u.session]);
    await Promise.all(others.map((s) => ctx.hub.cut(u.id, s.id)));
    return { ok: true, signedOut: others.length };
  });

  app.post('/api/auth/forgot', { config: strict(5, '1 hour') }, async (req) => {
    if (!ctx.mail) throw new Problem(501, 'email-off', 'This server isn’t set up to send email yet, so passwords can’t be reset.');
    const b = check(forgotSchema, req.body);
    const [u] = await db.query('select id, name from users where email = $1', [b.email]);
    if (u) {
      const token = newToken();
      await db.query('delete from password_resets where user_id = $1 or expires_at < $2', [u.id, ctx.now()]);
      await db.query('insert into password_resets (token_hash, user_id, expires_at) values ($1, $2, $3)', [hashToken(token), u.id, ctx.now() + 3_600_000]);
      // Not awaited, so the answer takes the same time whether or not the account exists.
      ctx.mail({ to: b.email, subject: 'Reset your password', text: `Hi ${u.name},\n\nUse this link within an hour to choose a new password:\n\n${config.APP_URL}/reset?token=${token}\n\nIf you didn’t ask for this, you can ignore it. Your password hasn’t changed.` }).catch((e: Error) => req.log.error({ err: e.message }, 'reset email failed'));
    }
    return { ok: true };
  });

  app.post('/api/auth/reset', { config: strict(10, '1 hour') }, async (req, reply) => {
    const b = check(resetSchema, req.body);
    const password = await hashPassword(b.password, config.SCRYPT_LOG_N);
    const user = await db.tx(async (q) => {
      const [r] = await q.query('delete from password_resets where token_hash = $1 and expires_at > $2 returning user_id', [hashToken(b.token), ctx.now()]);
      if (!r) throw new Problem(400, 'link-expired', 'This link has expired or was already used. Ask for a new one.');
      await q.query('update users set password = $2 where id = $1', [r.user_id, password]);
      await q.query('delete from sessions where user_id = $1', [r.user_id]);
      return r.user_id as string;
    });
    await ctx.hub.cut(user);
    return enter(req, reply, user);
  });

  /** Choosing a new password with the recovery code. The code is used up, and a new one takes its place. */
  app.post('/api/auth/recover', { config: strict(10, '1 hour') }, async (req, reply) => {
    const b = check(recoverSchema, req.body);
    const password = await hashPassword(b.password, config.SCRYPT_LOG_N); const recovery = newCode(16);
    const user = await db.tx(async (q) => {
      const [u] = await q.query('update users set password = $3, recovery = $4 where email = $1 and recovery = $2 returning id', [b.email, hashToken(b.code), password, hashToken(recovery)]);
      if (!u) throw new Problem(401, 'wrong-code', 'That email and recovery code don’t match. Each code works once, and making a new one replaces the old one.');
      await q.query('delete from sessions where user_id = $1', [u.id]);
      await q.query('delete from password_resets where user_id = $1', [u.id]);
      return u.id as string;
    });
    await ctx.hub.cut(user);
    return { ...(await enter(req, reply, user)), recovery };
  });

  /** Swaps the recovery code for a new one, for anyone who has lost theirs. */
  app.post('/api/auth/recovery', { config: { rateLimit: { max: 10, timeWindow: '10 minutes' } } }, async (req) => {
    const u = me(req); const recovery = newCode(16);
    await confirm(u.id, check(confirmSchema, req.body).password);
    await db.query('update users set recovery = $2 where id = $1', [u.id, hashToken(recovery)]);
    return { recovery, me: view(ctx, await load(u.id, u.session)) };
  });

  app.post('/api/auth/details', { config: { rateLimit: { max: 10, timeWindow: '10 minutes' } } }, async (req) => {
    const u = me(req); const b = check(detailsSchema, req.body);
    await confirm(u.id, b.password);
    const taken = () => new Problem(409, 'email-taken', 'Another account uses this email.', { email: 'Another account uses this email.' });
    if ((await db.query('select 1 as x from users where email = $1 and id <> $2', [b.email, u.id])).length) throw taken();
    try { await db.query('update users set email = $2, name = $3 where id = $1', [u.id, b.email, b.name]); } catch (e) { if ((e as { code?: string }).code === '23505') throw taken(); throw e; }
    // A reset link sent to the old address must not work any more.
    if (b.email !== u.email) await db.query('delete from password_resets where user_id = $1', [u.id]);
    return { me: view(ctx, await load(u.id, u.session)) };
  });

  app.get('/api/auth/sessions', async (req): Promise<{ sessions: SessionInfo[] }> => {
    const u = me(req);
    const rows = await db.query('select id, device, created_at, last_seen from sessions where user_id = $1 and expires_at > $2 order by last_seen desc', [u.id, ctx.now()]);
    return { sessions: rows.map((s) => ({ id: s.id, device: s.device, createdAt: s.created_at, lastSeen: s.last_seen, current: s.id === u.session })) };
  });

  app.delete<{ Params: { id: string } }>('/api/auth/sessions/:id', async (req) => {
    const u = me(req);
    await db.query('delete from sessions where user_id = $1 and id = $2', [u.id, req.params.id]);
    await ctx.hub.cut(u.id, req.params.id);
    return { ok: true };
  });

  app.post('/api/auth/delete', { config: { rateLimit: { max: 5, timeWindow: '10 minutes' } } }, async (req, reply) => {
    const u = me(req);
    await confirm(u.id, check(confirmSchema, req.body).password);
    await cancelSubscription(ctx, u.id);
    await db.query('delete from users where id = $1', [u.id]);
    await ctx.hub.cut(u.id);
    clear(reply);
    return { ok: true };
  });

  /** Everything the server holds about someone, apart from password and session secrets. */
  app.get('/api/auth/export', { config: { rateLimit: { max: 5, timeWindow: '10 minutes' } } }, async (req, reply) => {
    const u = me(req);
    const all = (sql: string) => db.query(sql, [u.id]);
    const [records, social, friends, posts, comments, groups, contributions, reports, reminders, usage] = await Promise.all([
      all('select collection, id, data, updated_at from records where user_id = $1 and data is not null order by collection, id'),
      all('select handle, name, bio, findable, share_workouts, share_achievements, requests, created_at from social_profiles where user_id = $1'),
      all('select p.handle, f.state, f.created_at from friendships f join social_profiles p on p.user_id = f.friend_id where f.user_id = $1'),
      all('select id, group_id, text, body, created_at from posts where user_id = $1 order by created_at'),
      all('select id, post_id, text, created_at from comments where user_id = $1 order by created_at'),
      all('select g.name, m.joined_at, g.owner_id = $1 as owner from group_members m join groups g on g.id = m.group_id where m.user_id = $1'),
      all('select challenge_id, day, value from contributions where user_id = $1'),
      all('select kind, target_id, reason, note, created_at from reports where reporter_id = $1'),
      all('select kind, title, body, at from reminders where user_id = $1'),
      all('select day, calls from ai_usage where user_id = $1'),
    ]);
    const data: Record<string, unknown[]> = {};
    for (const r of records) (data[r.collection] ??= []).push({ id: r.id, updatedAt: r.updated_at, ...r.data });
    void reply.header('content-disposition', 'attachment; filename="my-data.json"');
    return { exportedAt: new Date(ctx.now()).toISOString(), account: { email: u.email, name: u.name, birthYear: u.birthYear, createdAt: u.createdAt }, data, community: { profile: social[0] ?? null, friends, posts, comments, groups, contributions, reports }, reminders, aiRequestsByDay: usage };
  });
};
