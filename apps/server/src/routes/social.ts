import {
  addDays, BODY_TALK, BODY_TALK_NOTE, challengeSchema, commentSchema, contributionSchema, DAILY_CAP, groupSchema, newId, partnerWeekSchema, postSchema, reportSchema, socialProfileSchema, startOfWeek, toDay,
  type ChallengeKind, type ChallengeView, type CommentView, type FriendView, type GroupView, type InboxItem, type Person, type PersonView, type PostView, type SocialMe,
} from '@tensile/core';
import { z } from 'zod';
import { isMinor, me, type Routes, type User } from '../context.ts';
import type { Row } from '../db.ts';
import { check, Problem } from '../problem.ts';
import { newCode, newToken } from '../security.ts';

const code = () => newCode(8);
const person = (r: Row): Person => ({ id: r.user_id, handle: r.handle, name: r.name });
const PAGE = 20;

/** Rows of people the viewer has blocked, or who have blocked them, never appear anywhere. */
const unblocked = (them: string) => `not exists (select 1 from blocks b where (b.user_id = $1 and b.blocked_id = ${them}) or (b.user_id = ${them} and b.blocked_id = $1))`;
const visible = `(p.hidden = false or p.user_id = $1) and ${unblocked('p.user_id')} and (
  (p.group_id is null and (p.user_id = $1 or exists (select 1 from friendships f where f.user_id = $1 and f.friend_id = p.user_id and f.state = 'friend')))
  or exists (select 1 from group_members m where m.group_id = p.group_id and m.user_id = $1))`;

export const socialRoutes: Routes = (app, ctx) => {
  const { db, hub } = ctx;
  const kind = (text: string) => { if (BODY_TALK.test(text)) throw new Problem(422, 'body-talk', BODY_TALK_NOTE, { text: BODY_TALK_NOTE }); };

  /** Community is optional, so everything here needs a community profile first. */
  const need = async (u: User): Promise<Row> => {
    const [p] = await db.query('select * from social_profiles where user_id = $1', [u.id]);
    if (!p) throw new Problem(409, 'no-profile', 'Set up your community profile first.');
    return p;
  };
  const tell = async (user: string, title: string, body: string, url: string, log: { warn: (o: object, m: string) => void }) => {
    await hub.send('social', user);
    ctx.push.social(user, title, body, url).catch((e: Error) => log.warn({ cause: e.message }, 'push failed'));
  };
  const apart = async (a: string, b: string) => (await db.query('select 1 as x from blocks where (user_id = $1 and blocked_id = $2) or (user_id = $2 and blocked_id = $1)', [a, b])).length > 0;

  // ---------- your profile ----------
  app.get('/api/social/me', async (req): Promise<SocialMe> => {
    const u = me(req);
    const [p] = await db.query('select * from social_profiles where user_id = $1', [u.id]);
    const minor = isMinor(ctx, u);
    if (!p) return { profile: null, requests: 0, unseen: 0, minor };
    const [n] = await db.query(
      `select (select count(*) from friendships where friend_id = $1 and state = 'asked') as requests,
        (select count(*) from kudos k join posts p on p.id = k.post_id where p.user_id = $1 and k.user_id <> $1 and k.created_at > $2) + (select count(*) from comments c join posts p on p.id = c.post_id where p.user_id = $1 and c.user_id <> $1 and c.created_at > $2 and not c.hidden) as unseen`,
      [u.id, p.seen_at],
    );
    return { profile: { handle: p.handle, name: p.name, bio: p.bio, findable: p.findable, shareWorkouts: p.share_workouts, shareAchievements: p.share_achievements, requests: p.requests, invite: p.invite }, requests: n!.requests, unseen: n!.unseen, minor };
  });

  app.put('/api/social/me', async (req) => {
    const u = me(req);
    const b = check(socialProfileSchema, req.body);
    kind(`${b.name} ${b.bio}`);
    const findable = b.findable && !isMinor(ctx, u);
    const taken = await db.query('select 1 as x from social_profiles where handle = $1 and user_id <> $2', [b.handle, u.id]);
    if (taken.length) throw new Problem(409, 'handle-taken', 'Someone already uses that name. Try another.', { handle: 'Already taken.' });
    try {
      await db.query(
        `insert into social_profiles (user_id, handle, name, bio, findable, share_workouts, share_achievements, requests, invite, seen_at, created_at) values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $10)
         on conflict (user_id) do update set handle = excluded.handle, name = excluded.name, bio = excluded.bio, findable = excluded.findable, share_workouts = excluded.share_workouts, share_achievements = excluded.share_achievements, requests = excluded.requests`,
        [u.id, b.handle, b.name, b.bio, findable, b.shareWorkouts, b.shareAchievements, b.requests, newToken(12), ctx.now()],
      );
    } catch (e) { if ((e as { code?: string }).code === '23505') throw new Problem(409, 'handle-taken', 'Someone already uses that name. Try another.', { handle: 'Already taken.' }); throw e; }
    return { ok: true };
  });

  /** Leaves the community and removes everything posted there. Training data is untouched. */
  app.delete('/api/social/me', async (req) => {
    const u = me(req);
    await handOver(u.id);
    await db.query('delete from social_profiles where user_id = $1', [u.id]);
    return { ok: true };
  });

  app.post('/api/social/invite', async (req) => {
    await need(me(req));
    const invite = newToken(12);
    await db.query('update social_profiles set invite = $2 where user_id = $1', [me(req).id, invite]);
    return { invite };
  });

  // ---------- friends ----------
  const stateWith = async (u: string, them: Row): Promise<FriendView> => {
    const [mine] = await db.query('select state, created_at from friendships where user_id = $1 and friend_id = $2', [u, them.user_id]);
    const [theirs] = await db.query('select state from friendships where user_id = $2 and friend_id = $1', [u, them.user_id]);
    return { ...person(them), bio: them.bio, state: mine?.state === 'friend' ? 'friend' : mine ? 'outgoing' : theirs ? 'incoming' : 'none' };
  };
  app.get<{ Querystring: { handle?: string; invite?: string } }>('/api/social/find', { config: { rateLimit: { max: 30, timeWindow: '1 minute' } } }, async (req) => {
    const u = me(req);
    await need(u);
    const { handle, invite } = req.query;
    const [them] = invite
      ? await db.query('select * from social_profiles where invite = $1', [String(invite)])
      : await db.query('select * from social_profiles where handle = $1 and findable', [String(handle ?? '').trim().toLowerCase().replace(/^@/, '')]);
    if (!them || them.user_id === u.id || (await apart(u.id, them.user_id))) return { person: null };
    return { person: await stateWith(u.id, them) };
  });

  app.get('/api/social/friends', async (req): Promise<{ people: FriendView[] }> => {
    const u = me(req);
    const rows = await db.query(
      `select p.user_id, p.handle, p.name, p.bio, p.week, f.state, f.created_at, f.partner as mine, coalesce(g.partner, false) as theirs, true as from_me from friendships f join social_profiles p on p.user_id = f.friend_id left join friendships g on g.user_id = f.friend_id and g.friend_id = $1 where f.user_id = $1
       union all select p.user_id, p.handle, p.name, p.bio, null, f.state, f.created_at, false, false, false from friendships f join social_profiles p on p.user_id = f.user_id where f.friend_id = $1 and f.state = 'asked'
       order by name`, [u.id]);
    const week = [0, 6].map((d) => startOfWeek(toDay(new Date(ctx.now())), d as 0 | 6));
    return { people: rows.map((r): FriendView => ({
      ...person(r), bio: r.bio, since: r.created_at, state: r.state === 'friend' ? 'friend' : r.from_me ? 'outgoing' : 'incoming',
      ...(r.state === 'friend' ? { partner: { mine: r.mine, theirs: r.theirs, ...(r.mine && r.theirs && r.week && week.some((w) => r.week.week >= addDays(w, -1)) ? { week: r.week } : {}) } } : {}),
    })) };
  });

  /** Someone's page. Only for people who already know of each other: friends, a request either way, or a shared group. */
  app.get<{ Params: { id: string } }>('/api/social/people/:id', async (req): Promise<PersonView> => {
    const u = me(req);
    await need(u);
    const [them] = await db.query('select * from social_profiles where user_id = $1', [req.params.id]);
    const gone = new Problem(404, 'not-found', 'That person can’t be found.');
    if (!them || (await apart(u.id, them.user_id))) throw gone;
    const known = await stateWith(u.id, them);
    const [p] = known.state === 'friend' ? await db.query('select a.partner as mine, coalesce(b.partner, false) as theirs from friendships a left join friendships b on b.user_id = a.friend_id and b.friend_id = a.user_id where a.user_id = $1 and a.friend_id = $2', [u.id, them.user_id]) : [];
    const person: FriendView = { ...known, ...(p ? { partner: { mine: p.mine, theirs: p.theirs } } : {}) };
    const groups = await db.query('select g.id, g.name from groups g join group_members a on a.group_id = g.id and a.user_id = $1 join group_members b on b.group_id = g.id and b.user_id = $2 order by g.name', [u.id, them.user_id]);
    if (them.user_id !== u.id && person.state === 'none' && !groups.length) throw gone;
    return { person, joined: them.created_at, groups: them.user_id === u.id ? [] : groups.map((g) => ({ id: g.id, name: g.name })) };
  });

  app.post('/api/social/friends', { config: { rateLimit: { max: 30, timeWindow: '1 hour' } } }, async (req) => {
    const u = me(req);
    const mine = await need(u);
    const b = check(z.object({ id: z.string().max(80), invite: z.string().max(60).optional() }), req.body);
    const [them] = await db.query('select * from social_profiles where user_id = $1', [b.id]);
    const invited = them && b.invite === them.invite;
    if (!them || them.user_id === u.id || (await apart(u.id, b.id)) || (!invited && !them.findable && (await stateWith(u.id, them)).state !== 'incoming')) throw new Problem(404, 'not-found', 'That person can’t be found.');
    const [count] = await db.query('select count(*) as n from friendships where user_id = $1', [u.id]);
    if (count!.n >= 500) throw new Problem(409, 'too-many', 'That’s the most friends one person can have here.');
    const state = await db.tx(async (q) => {
      const [asked] = await q.query("select 1 as x from friendships where user_id = $2 and friend_id = $1 and state = 'asked'", [u.id, b.id]);
      if (asked) {
        await q.query("update friendships set state = 'friend', created_at = $3 where user_id = $2 and friend_id = $1", [u.id, b.id, ctx.now()]);
        await q.query("insert into friendships (user_id, friend_id, state, created_at) values ($1, $2, 'friend', $3) on conflict (user_id, friend_id) do update set state = 'friend'", [u.id, b.id, ctx.now()]);
        return 'friend' as const;
      }
      if (them.requests === 'nobody' && !invited) throw new Problem(403, 'not-accepting', 'They aren’t taking friend requests right now. Ask them for an invite link.');
      await q.query("insert into friendships (user_id, friend_id, state, created_at) values ($1, $2, 'asked', $3) on conflict do nothing", [u.id, b.id, ctx.now()]);
      return 'outgoing' as const;
    });
    await tell(b.id, state === 'friend' ? 'You’re now friends' : 'New friend request', state === 'friend' ? `${mine.name} accepted.` : `${mine.name} would like to connect.`, '/community/friends', req.log);
    return { state };
  });

  app.delete<{ Params: { id: string } }>('/api/social/friends/:id', async (req) => {
    await db.query('delete from friendships where (user_id = $1 and friend_id = $2) or (user_id = $2 and friend_id = $1)', [me(req).id, req.params.id]);
    await hub.send('social', req.params.id);
    return { ok: true };
  });

  /** Both people have to turn this on before either sees anything. */
  app.put<{ Params: { id: string } }>('/api/social/friends/:id/partner', async (req) => {
    const u = me(req);
    const mine = await need(u);
    const { on } = check(z.object({ on: z.boolean() }), req.body);
    const done = await db.query("update friendships set partner = $3 where user_id = $1 and friend_id = $2 and state = 'friend' returning friend_id", [u.id, req.params.id, on]);
    if (!done.length) throw new Problem(404, 'not-found', 'You need to be friends first.');
    const [back] = await db.query('select partner from friendships where user_id = $2 and friend_id = $1', [u.id, req.params.id]);
    if (on) await tell(req.params.id, back?.partner ? 'You’re training partners' : 'Training partner request', back?.partner ? `You and ${mine.name} can now see each other’s training days.` : `${mine.name} would like to be training partners.`, '/community/friends', req.log);
    return { mine: on, theirs: Boolean(back?.partner) };
  });
  app.put('/api/social/week', async (req) => {
    const b = check(partnerWeekSchema, req.body);
    await db.query('update social_profiles set week = $2::jsonb where user_id = $1', [me(req).id, JSON.stringify(b)]);
    const partners = await db.query('select a.friend_id from friendships a join friendships b on b.user_id = a.friend_id and b.friend_id = a.user_id where a.user_id = $1 and a.partner and b.partner', [me(req).id]);
    await Promise.all(partners.map((p) => hub.send('social', p.friend_id)));
    return { ok: true };
  });

  app.get('/api/social/blocks', async (req) => ({ people: (await db.query('select p.user_id, p.handle, p.name from blocks b join social_profiles p on p.user_id = b.blocked_id where b.user_id = $1 order by p.name', [me(req).id])).map(person) }));
  app.post<{ Params: { id: string } }>('/api/social/blocks/:id', async (req) => {
    const u = me(req);
    await need(u);
    const { id } = req.params;
    if (id === u.id || !(await db.query('select 1 as x from social_profiles where user_id = $1', [id])).length) throw new Problem(404, 'not-found', 'That person can’t be found.');
    await db.tx(async (q) => {
      await q.query('insert into blocks (user_id, blocked_id, created_at) values ($1, $2, $3) on conflict do nothing', [u.id, id, ctx.now()]);
      await q.query('delete from friendships where (user_id = $1 and friend_id = $2) or (user_id = $2 and friend_id = $1)', [u.id, id]);
    });
    return { ok: true };
  });
  app.delete<{ Params: { id: string } }>('/api/social/blocks/:id', async (req) => { await db.query('delete from blocks where user_id = $1 and blocked_id = $2', [me(req).id, req.params.id]); return { ok: true }; });

  // ---------- posts ----------
  const toPost = (r: Row, viewer: string): PostView => ({ id: r.id, author: person(r), text: r.text, body: r.body, at: r.created_at, kudos: r.kudos, given: r.given, comments: r.comments, mine: r.user_id === viewer, ...(r.group_id ? { group: { id: r.group_id, name: r.group_name } } : {}) });
  const postSql = `select p.*, a.handle, a.name, g.name as group_name, (select count(*) from kudos k where k.post_id = p.id) as kudos, exists (select 1 from kudos k where k.post_id = p.id and k.user_id = $1) as given,
    (select count(*) from comments c where c.post_id = p.id and (not c.hidden or c.user_id = $1) and ${unblocked('c.user_id')}) as comments from posts p join social_profiles a on a.user_id = p.user_id left join groups g on g.id = p.group_id where ${visible}`;
  const seePost = async (viewer: string, id: string): Promise<Row> => {
    const [p] = await db.query(`${postSql} and p.id = $2`, [viewer, id]);
    if (!p) throw new Problem(404, 'not-found', 'That post is gone.');
    return p;
  };

  app.get<{ Querystring: { before?: string; group?: string; by?: string } }>('/api/social/feed', async (req): Promise<{ posts: PostView[]; next: number | null }> => {
    const u = me(req);
    const before = Number(req.query.before) || ctx.now() + 60_000;
    const rows = await db.query(`${postSql} and p.created_at < $2 and ($3::text is null or p.group_id = $3) and ($4::text is null or p.user_id = $4) order by p.created_at desc limit ${PAGE + 1}`, [u.id, before, req.query.group ?? null, req.query.by ?? null]);
    return { posts: rows.slice(0, PAGE).map((r) => toPost(r, u.id)), next: rows.length > PAGE ? (rows[PAGE - 1]!.created_at as number) : null };
  });

  app.get<{ Params: { id: string } }>('/api/social/posts/:id', async (req) => { const u = me(req); return { post: toPost(await seePost(u.id, req.params.id), u.id) }; });

  app.post('/api/social/posts', { config: { rateLimit: { max: 20, timeWindow: '1 hour' } } }, async (req) => {
    const u = me(req);
    await need(u);
    const b = check(postSchema, req.body);
    kind(`${b.text} ${'name' in b.body ? b.body.name : ''}`);
    if (b.groupId && !(await db.query('select 1 as x from group_members where group_id = $1 and user_id = $2', [b.groupId, u.id])).length) throw new Problem(403, 'not-a-member', 'You’re not in that group.');
    const id = newId();
    await db.query('insert into posts (id, user_id, group_id, text, body, created_at) values ($1, $2, $3, $4, $5::jsonb, $6)', [id, u.id, b.groupId ?? null, b.text, JSON.stringify(b.body), ctx.now()]);
    const readers = b.groupId ? await db.query('select user_id as id from group_members where group_id = $1 and user_id <> $2', [b.groupId, u.id]) : await db.query("select friend_id as id from friendships where user_id = $1 and state = 'friend'", [u.id]);
    await Promise.all(readers.slice(0, 200).map((r) => hub.send('social', r.id)));
    return { post: toPost(await seePost(u.id, id), u.id) };
  });
  app.delete<{ Params: { id: string } }>('/api/social/posts/:id', async (req) => { await db.query('delete from posts where id = $1 and (user_id = $2 or group_id in (select id from groups where owner_id = $2))', [req.params.id, me(req).id]); return { ok: true }; });

  app.put<{ Params: { id: string } }>('/api/social/posts/:id/kudos', async (req) => {
    const u = me(req);
    const mine = await need(u);
    const { on } = check(z.object({ on: z.boolean() }), req.body);
    const p = await seePost(u.id, req.params.id);
    if (p.user_id === u.id) throw new Problem(422, 'own-post', 'That’s your own post.');
    if (on) {
      const added = await db.query('insert into kudos (post_id, user_id, created_at) values ($1, $2, $3) on conflict do nothing returning post_id', [p.id, u.id, ctx.now()]);
      if (added.length) await tell(p.user_id, 'Kudos', `${mine.name} liked your post.`, '/community', req.log);
    } else await db.query('delete from kudos where post_id = $1 and user_id = $2', [p.id, u.id]);
    return { on };
  });

  app.get<{ Params: { id: string } }>('/api/social/posts/:id/comments', async (req): Promise<{ comments: CommentView[] }> => {
    const u = me(req);
    await seePost(u.id, req.params.id);
    const rows = await db.query(`select c.id, c.user_id, c.text, c.created_at, a.handle, a.name from comments c join social_profiles a on a.user_id = c.user_id where c.post_id = $2 and (not c.hidden or c.user_id = $1) and ${unblocked('c.user_id')} order by c.created_at limit 200`, [u.id, req.params.id]);
    return { comments: rows.map((r) => ({ id: r.id, author: person(r), text: r.text, at: r.created_at, mine: r.user_id === u.id })) };
  });
  app.post<{ Params: { id: string } }>('/api/social/posts/:id/comments', { config: { rateLimit: { max: 30, timeWindow: '10 minutes' } } }, async (req) => {
    const u = me(req);
    const mine = await need(u);
    const { text } = check(commentSchema, req.body);
    kind(text);
    const p = await seePost(u.id, req.params.id);
    const id = newId();
    await db.query('insert into comments (id, post_id, user_id, text, created_at) values ($1, $2, $3, $4, $5)', [id, p.id, u.id, text, ctx.now()]);
    if (p.user_id !== u.id) await tell(p.user_id, 'New comment', `${mine.name}: ${text.slice(0, 100)}`, '/community', req.log);
    return { comment: { id, author: { id: u.id, handle: mine.handle, name: mine.name }, text, at: ctx.now(), mine: true } satisfies CommentView };
  });
  app.delete<{ Params: { id: string } }>('/api/social/comments/:id', async (req) => { await db.query('delete from comments where id = $1 and (user_id = $2 or post_id in (select id from posts where user_id = $2))', [req.params.id, me(req).id]); return { ok: true }; });

  /** What friends did on your posts lately. Opening it marks everything as seen. */
  app.get('/api/social/inbox', async (req): Promise<{ items: InboxItem[] }> => {
    const u = me(req);
    const p = await need(u);
    const rows = await db.query(
      `select * from (
        select 'kudos' as kind, k.user_id, a.handle, a.name, k.created_at, k.post_id, null as text from kudos k join posts p on p.id = k.post_id join social_profiles a on a.user_id = k.user_id where p.user_id = $1 and k.user_id <> $1 and ${unblocked('k.user_id')}
        union all select 'comment', c.user_id, a.handle, a.name, c.created_at, c.post_id, c.text from comments c join posts p on p.id = c.post_id join social_profiles a on a.user_id = c.user_id where p.user_id = $1 and c.user_id <> $1 and not c.hidden and ${unblocked('c.user_id')}
        union all select 'friend', f.friend_id, a.handle, a.name, f.created_at, null, null from friendships f join social_profiles a on a.user_id = f.friend_id where f.user_id = $1 and f.state = 'friend'
      ) x order by created_at desc limit 40`, [u.id]);
    await db.query('update social_profiles set seen_at = $2 where user_id = $1', [u.id, ctx.now()]);
    return { items: rows.map((r) => ({ kind: r.kind, who: person(r), at: r.created_at, ...(r.post_id ? { postId: r.post_id } : {}), ...(r.text ? { text: r.text } : {}), seen: r.created_at <= p.seen_at })) };
  });

  // ---------- groups and shared challenges ----------
  const today = () => toDay(new Date(ctx.now()));
  const challengeOf = async (group: string, viewer: string): Promise<ChallengeView | undefined> => {
    const [c] = await db.query('select c.*, coalesce((select sum(value) from contributions x where x.challenge_id = c.id), 0) as total, coalesce((select sum(value) from contributions x where x.challenge_id = c.id and x.user_id = $2), 0) as mine, (select count(distinct user_id) from contributions x where x.challenge_id = c.id and x.value > 0) as people from challenges c where c.group_id = $1 and c.end_day >= $3 order by c.created_at desc limit 1', [group, viewer, addDays(today(), -7)]);
    return c && { id: c.id, kind: c.kind as ChallengeKind, target: c.target, total: Math.round(Number(c.total)), people: c.people, start: c.start_day, end: c.end_day, mine: Math.round(Number(c.mine)) };
  };
  const toGroup = async (g: Row, viewer: string): Promise<GroupView> => {
    const challenge = await challengeOf(g.id, viewer);
    return { id: g.id, name: g.name, about: g.about, members: g.members, role: g.owner_id === viewer ? 'owner' : 'member', code: g.code, ...(challenge ? { challenge } : {}) };
  };
  const groupSql = 'select g.*, (select count(*) from group_members x where x.group_id = g.id) as members from groups g join group_members m on m.group_id = g.id and m.user_id = $1';
  const myGroup = async (u: string, id: string, owner = false): Promise<Row> => {
    const [g] = await db.query(`${groupSql} where g.id = $2`, [u, id]);
    if (!g) throw new Problem(404, 'not-found', 'You’re not in that group.');
    if (owner && g.owner_id !== u) throw new Problem(403, 'owner-only', 'Only the person who runs the group can do that.');
    return g;
  };
  /** When someone leaves, a group they run passes to its longest-standing member. */
  async function handOver(u: string, group?: string): Promise<void> {
    for (const g of await db.query('select id from groups where owner_id = $1 and ($2::text is null or id = $2)', [u, group ?? null])) {
      const [next] = await db.query('select user_id from group_members where group_id = $1 and user_id <> $2 order by joined_at limit 1', [g.id, u]);
      if (next) await db.query('update groups set owner_id = $2 where id = $1', [g.id, next.user_id]);
      else await db.query('delete from groups where id = $1', [g.id]);
    }
  }

  app.get('/api/social/groups', async (req) => { const u = me(req); return { groups: await Promise.all((await db.query(`${groupSql} order by g.name`, [u.id])).map((g) => toGroup(g, u.id))) }; });
  app.post('/api/social/groups', { config: { rateLimit: { max: 10, timeWindow: '1 day' } } }, async (req) => {
    const u = me(req);
    await need(u);
    const b = check(groupSchema, req.body);
    kind(`${b.name} ${b.about}`);
    const id = newId();
    await db.tx(async (q) => {
      await q.query('insert into groups (id, name, about, owner_id, code, created_at) values ($1, $2, $3, $4, $5, $6)', [id, b.name, b.about, u.id, code(), ctx.now()]);
      await q.query('insert into group_members (group_id, user_id, joined_at) values ($1, $2, $3)', [id, u.id, ctx.now()]);
    });
    return { group: await toGroup(await myGroup(u.id, id), u.id) };
  });
  app.post('/api/social/groups/join', { config: { rateLimit: { max: 15, timeWindow: '10 minutes' } } }, async (req) => {
    const u = me(req);
    await need(u);
    const b = check(z.object({ code: z.string().trim().toUpperCase().max(20) }), req.body);
    const [g] = await db.query('select g.id, g.owner_id, (select count(*) from group_members m where m.group_id = g.id) as members from groups g where g.code = $1', [b.code]);
    if (!g || (await apart(u.id, g.owner_id))) throw new Problem(404, 'not-found', 'No group has that code. Check it with whoever invited you.', { code: 'No group has that code.' });
    if (g.members >= 200) throw new Problem(409, 'full', 'That group is full.');
    await db.query('insert into group_members (group_id, user_id, joined_at) values ($1, $2, $3) on conflict do nothing', [g.id, u.id, ctx.now()]);
    return { group: await toGroup(await myGroup(u.id, g.id), u.id) };
  });
  app.get<{ Params: { id: string } }>('/api/social/groups/:id', async (req) => {
    const u = me(req);
    const g = await myGroup(u.id, req.params.id);
    const people = await db.query(`select a.user_id, a.handle, a.name from group_members m join social_profiles a on a.user_id = m.user_id where m.group_id = $2 and ${unblocked('m.user_id')} order by a.name`, [u.id, g.id]);
    return { group: await toGroup(g, u.id), people: people.map((r) => ({ ...person(r), owner: r.user_id === g.owner_id })) };
  });
  app.delete<{ Params: { id: string } }>('/api/social/groups/:id', async (req) => { const g = await myGroup(me(req).id, req.params.id, true); await db.query('delete from groups where id = $1', [g.id]); return { ok: true }; });
  app.delete<{ Params: { id: string; user: string } }>('/api/social/groups/:id/members/:user', async (req) => {
    const u = me(req);
    const { id, user } = req.params;
    if (user !== u.id) await myGroup(u.id, id, true); else { await myGroup(u.id, id); await handOver(u.id, id); }
    await db.query('delete from group_members where group_id = $1 and user_id = $2', [id, user]);
    return { ok: true };
  });

  app.post<{ Params: { id: string } }>('/api/social/groups/:id/challenge', async (req) => {
    const u = me(req);
    const g = await myGroup(u.id, req.params.id, true);
    const b = check(challengeSchema, req.body);
    const start = today();
    if ((await db.query('select 1 as x from challenges where group_id = $1 and end_day >= $2', [g.id, start])).length) throw new Problem(409, 'already-running', 'Finish or end the current challenge first.');
    await db.query('insert into challenges (id, group_id, kind, target, start_day, end_day, created_at) values ($1, $2, $3, $4, $5, $6, $7)', [newId(), g.id, b.kind, b.target, start, addDays(start, b.days - 1), ctx.now()]);
    for (const m of await db.query('select user_id from group_members where group_id = $1 and user_id <> $2', [g.id, u.id])) await tell(m.user_id, g.name, 'A new group challenge has started. Every bit adds to one shared total.', `/community/groups/${g.id}`, req.log);
    return { group: await toGroup(g, u.id) };
  });
  app.delete<{ Params: { id: string } }>('/api/social/challenges/:id', async (req) => { await db.query('delete from challenges where id = $1 and group_id in (select id from groups where owner_id = $2)', [req.params.id, me(req).id]); return { ok: true }; });
  /** The app adds up someone's own days and sends them. Each day is capped, so more is never better past a sensible point. */
  app.put<{ Params: { id: string } }>('/api/social/challenges/:id/mine', async (req) => {
    const u = me(req);
    const { days } = check(z.object({ days: z.array(contributionSchema).max(40) }), req.body);
    const [c] = await db.query('select c.* from challenges c join group_members m on m.group_id = c.group_id and m.user_id = $2 where c.id = $1', [req.params.id, u.id]);
    if (!c) throw new Problem(404, 'not-found', 'That challenge has ended.');
    const last = addDays(today(), 1);
    const ok = [...new Map(days.map((d) => [d.day, d])).values()].filter((d) => d.day >= c.start_day && d.day <= c.end_day && d.day <= last);
    if (ok.length) await db.query('insert into contributions (challenge_id, user_id, day, value) select $1, $2, t.d, t.v from unnest($3::text[], $4::real[]) as t(d, v) on conflict (challenge_id, user_id, day) do update set value = excluded.value', [c.id, u.id, ok.map((d) => d.day), ok.map((d) => Math.min(d.value, DAILY_CAP[c.kind as ChallengeKind]))]);
    return { challenge: await challengeOf(c.group_id, u.id) };
  });

  // ---------- reports ----------
  app.post('/api/social/reports', { config: { rateLimit: { max: 20, timeWindow: '1 hour' } } }, async (req) => {
    const u = me(req);
    await need(u);
    const b = check(reportSchema, req.body);
    if (b.kind === 'post') await seePost(u.id, b.id);
    await db.query('insert into reports (id, reporter_id, kind, target_id, reason, note, created_at) values ($1, $2, $3, $4, $5, $6, $7) on conflict do nothing', [newId(), u.id, b.kind, b.id, b.reason, b.note, ctx.now()]);
    if (b.kind !== 'person') {
      // Three different people is enough to hide something until it has been looked at.
      const [n] = await db.query('select count(*) as n from reports where kind = $1 and target_id = $2', [b.kind, b.id]);
      if (n!.n >= 3) await db.query(b.kind === 'post' ? 'update posts set hidden = true where id = $1' : 'update comments set hidden = true where id = $1', [b.id]);
    }
    if (ctx.mail && ctx.config.MODERATION_EMAIL) ctx.mail({ to: ctx.config.MODERATION_EMAIL, subject: `Report: ${b.reason}`, text: `A ${b.kind} was reported.\n\nId: ${b.id}\nReason: ${b.reason}\nNote: ${b.note || '(none)'}` }).catch((e: Error) => req.log.warn({ cause: e.message }, 'report email failed'));
    return { ok: true };
  });
};
