import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { start, type Client, type Running } from './helpers.ts';

let s: Running;
beforeAll(async () => { s = await start(); });
afterAll(() => s.close());

let n = 0;
async function member(name: string, over: object = {}, birthYear = 1990): Promise<Client> {
  const c = await s.person(name, birthYear);
  const r = await c.put('/api/social/me', { handle: `${name.toLowerCase()}${++n}`, name, ...over });
  expect(r.status).toBe(200);
  return c;
}
const invite = async (c: Client) => (await c.get('/api/social/me')).body.profile.invite as string;
const befriend = async (a: Client, b: Client) => { await a.post('/api/social/friends', { id: b.id, invite: await invite(b) }); expect((await b.post('/api/social/friends', { id: a.id })).body.state).toBe('friend'); };
const feed = async (c: Client, q = '') => (await c.get(`/api/social/feed${q}`)).body.posts as { id: string; text: string; kudos: number; given: boolean; comments: number; mine: boolean }[];
const note = async (c: Client, text: string, groupId?: string) => (await c.post('/api/social/posts', { text, body: { type: 'note' }, ...(groupId ? { groupId } : {}) })).body.post as { id: string };

describe('profiles', () => {
  it('is off until someone sets it up, and private by default', async () => {
    const c = await s.person('Solo');
    expect((await c.get('/api/social/me')).body).toEqual({ profile: null, requests: 0, unseen: 0, minor: false });
    expect((await c.post('/api/social/posts', { text: 'hi', body: { type: 'note' } })).body.error).toBe('no-profile');
    const a = await member('Hidden');
    const me = (await a.get('/api/social/me')).body.profile;
    expect(me).toMatchObject({ findable: false, shareWorkouts: false, shareAchievements: false });
    const b = await member('Seeker');
    expect((await b.get(`/api/social/find?handle=${me.handle}`)).body.person).toBeNull();
    expect((await b.post('/api/social/friends', { id: a.id })).status).toBe(404);
    expect((await b.get(`/api/social/find?invite=${me.invite}`)).body.person).toMatchObject({ name: 'Hidden', state: 'none' });
  });
  it('keeps handles unique and never lists under-18s', async () => {
    const a = await member('Uniq', { findable: true });
    const { handle } = (await a.get('/api/social/me')).body.profile;
    const b = await s.person('Copy');
    expect((await b.put('/api/social/me', { handle: handle.toUpperCase(), name: 'Copy' })).body.error).toBe('handle-taken');
    expect((await b.put('/api/social/me', { handle: 'no spaces', name: 'Copy' })).status).toBe(422);
    const teen = await member('Teen', { findable: true }, 2010);
    expect((await teen.get('/api/social/me')).body).toMatchObject({ minor: true, profile: { findable: false } });
  });
});

describe('friends', () => {
  it('needs both people to agree', async () => {
    const [a, b] = [await member('Ada', { findable: true }), await member('Bob', { findable: true })];
    expect((await a.post('/api/social/friends', { id: b.id })).body.state).toBe('outgoing');
    expect((await b.get('/api/social/me')).body.requests).toBe(1);
    expect((await b.get('/api/social/friends')).body.people).toMatchObject([{ name: 'Ada', state: 'incoming' }]);
    await note(a, 'Not yet');
    expect(await feed(b)).toEqual([]);
    expect((await b.post('/api/social/friends', { id: a.id })).body.state).toBe('friend');
    expect((await feed(b)).map((p) => p.text)).toEqual(['Not yet']);
    await b.del(`/api/social/friends/${a.id}`);
    expect(await feed(b)).toEqual([]);
    expect((await a.get('/api/social/friends')).body.people).toEqual([]);
  });
  it('respects people who aren’t taking requests, unless invited', async () => {
    const [a, b] = [await member('Shy', { findable: true, requests: 'nobody' }), await member('Keen')];
    expect((await b.post('/api/social/friends', { id: a.id })).body.error).toBe('not-accepting');
    expect((await b.post('/api/social/friends', { id: a.id, invite: await invite(a) })).body.state).toBe('outgoing');
  });
  it('shares training days only when both are partners', async () => {
    const [a, b] = [await member('Pat'), await member('Quin')];
    await befriend(a, b);
    await a.put('/api/social/week', { week: '2026-03-09', planned: [0, 2, 4], done: [0] });
    const see = async () => (await b.get('/api/social/friends')).body.people[0].partner;
    expect(await see()).toEqual({ mine: false, theirs: false });
    await a.put(`/api/social/friends/${b.id}/partner`, { on: true });
    expect(await see()).toEqual({ mine: false, theirs: true });
    expect((await b.put(`/api/social/friends/${a.id}/partner`, { on: true })).body).toEqual({ mine: true, theirs: true });
    expect((await see()).week).toEqual({ week: '2026-03-09', planned: [0, 2, 4], done: [0] });
    s.clock.t += 14 * 86_400_000;
    expect((await see()).week).toBeUndefined();
  });
  it('shows someone’s page only to people who know them', async () => {
    const a = await member('Pat', { bio: 'Early runs' }); const b = await member('Quinn'); const c = await member('Stranger');
    await befriend(a, b); await note(a, 'A run'); await note(b, 'A swim');
    const r = await b.get(`/api/social/people/${a.id}`);
    expect(r.body).toMatchObject({ person: { name: 'Pat', bio: 'Early runs', state: 'friend' }, groups: [] }); expect(r.body.joined).toBeGreaterThan(0);
    expect((await feed(b, `?by=${a.id}`)).map((p) => p.text)).toEqual(['A run']);
    expect((await c.get(`/api/social/people/${a.id}`)).status).toBe(404); expect(await feed(c, `?by=${a.id}`)).toEqual([]);
    expect((await a.get(`/api/social/people/${a.id}`)).status).toBe(200);
    await a.post(`/api/social/blocks/${b.id}`); expect((await b.get(`/api/social/people/${a.id}`)).status).toBe(404);
  });
  it('blocking hides both people from each other everywhere', async () => {
    const [a, b, c] = [await member('Bly', { findable: true }), await member('Cyr'), await member('Dee')];
    await befriend(a, b); await befriend(a, c); await befriend(b, c);
    const p = await note(c, 'Hello both');
    await b.post(`/api/social/posts/${p.id}/comments`, { text: 'Great work' });
    await note(b, 'From B');
    await a.post(`/api/social/blocks/${b.id}`);
    expect((await feed(a)).map((x) => [x.text, x.comments])).toEqual([['Hello both', 0]]);
    expect((await a.get(`/api/social/posts/${p.id}/comments`)).body.comments).toEqual([]);
    expect((await b.get('/api/social/friends')).body.people.map((x: { name: string }) => x.name)).toEqual(['Dee']);
    const { handle } = (await a.get('/api/social/me')).body.profile;
    expect((await b.get(`/api/social/find?handle=${handle}`)).body.person).toBeNull();
    expect((await a.get('/api/social/blocks')).body.people).toHaveLength(1);
    await a.del(`/api/social/blocks/${b.id}`);
    expect((await b.get(`/api/social/find?handle=${handle}`)).body.person.state).toBe('none');
  });
});

describe('posts', () => {
  it('shares a workout, takes kudos and comments, and pages', async () => {
    const [a, b, x] = [await member('Eli'), await member('Fay'), await member('Stranger')];
    s.clock.t += 1000;
    await befriend(a, b);
    const body = { type: 'workout', name: 'Leg day', minutes: 48, sets: 15, exercises: [{ ex: 'back-squat', name: 'Back squat', target: { sets: 3, reps: [5, 5] } }] };
    const { post } = (await a.post('/api/social/posts', { text: 'Felt good', body: { ...body, weightKg: 80 } })).body;
    expect(post.body).toEqual(body);
    expect((await a.put(`/api/social/posts/${post.id}/kudos`, { on: true })).status).toBe(422);
    await b.put(`/api/social/posts/${post.id}/kudos`, { on: true }); await b.put(`/api/social/posts/${post.id}/kudos`, { on: true });
    await b.post(`/api/social/posts/${post.id}/comments`, { text: 'Nice depth' });
    expect((await feed(a))[0]).toMatchObject({ kudos: 1, comments: 1, given: false, mine: true });
    expect((await a.get('/api/social/me')).body.unseen).toBe(2);
    expect((await a.get('/api/social/inbox')).body.items.filter((i: { seen: boolean }) => !i.seen).map((i: { kind: string }) => i.kind).sort()).toEqual(['comment', 'friend', 'kudos']);
    s.clock.t += 1000;
    expect((await a.get('/api/social/me')).body.unseen).toBe(0);
    for (const path of ['', '/comments']) expect((await x.get(`/api/social/posts/${post.id}${path}`)).status).toBe(404);
    expect((await x.put(`/api/social/posts/${post.id}/kudos`, { on: true })).status).toBe(404);
    await b.del(`/api/social/posts/${post.id}`);
    expect(await feed(a)).toHaveLength(1);
    for (let i = 0; i < 19; i++) { s.clock.t += 1000; await note(a, `Post ${i}`); }
    await s.db.query('insert into posts (id, user_id, text, body, created_at) select $1 || g, $2, $1 || g, $3::jsonb, g from generate_series(1, 6) g', ['old', a.id, '{"type":"note"}']);
    const one = (await b.get('/api/social/feed')).body;
    const two = (await b.get(`/api/social/feed?before=${one.next}`)).body;
    expect([one.posts.length, two.posts.length, two.next]).toEqual([20, 6, null]);
  });
  it('keeps talk away from weight and shape', async () => {
    const a = await member('Gil');
    for (const text of ['Lost 5 kg this month!', 'getting skinny', 'down 10 lbs']) expect((await a.post('/api/social/posts', { text, body: { type: 'note' } })).body.error, text).toBe('body-talk');
    for (const text of ['Deadlifted 100 kg today', 'Down in the gym for 10 sets', 'Lost my water bottle']) expect((await a.post('/api/social/posts', { text, body: { type: 'note' } })).status, text).toBe(200);
  });
  it('hides something once three people report it', async () => {
    const a = await member('Hal');
    const others = [await member('R1'), await member('R2'), await member('R3')];
    for (const o of others) await befriend(a, o);
    const p = await note(a, 'Something unkind');
    for (const [i, o] of others.entries()) { for (let k = 0; k < 2; k++) await o.post('/api/social/reports', { kind: 'post', id: p.id, reason: 'unkind' }); if (i < 2) expect((await feed(others[2]!)).length).toBe(1); }
    expect(await feed(others[2]!)).toEqual([]);
    expect(await feed(a)).toHaveLength(1);
  });
});

describe('groups', () => {
  it('adds everyone’s effort to one total, with a sensible daily cap', async () => {
    const [a, b, x] = [await member('Ivy'), await member('Jo'), await member('Kit')];
    const { group } = (await a.post('/api/social/groups', { name: 'Morning movers' })).body;
    expect((await b.post('/api/social/groups/join', { code: 'WRONG' })).status).toBe(404);
    expect((await b.post('/api/social/groups/join', { code: ` ${group.code.toLowerCase()} ` })).body.group).toMatchObject({ members: 2, role: 'member' });
    expect((await x.get(`/api/social/groups/${group.id}`)).status).toBe(404);
    expect((await b.post(`/api/social/groups/${group.id}/challenge`, { kind: 'active-minutes', target: 500, days: 7 })).status).toBe(403);
    const c = (await a.post(`/api/social/groups/${group.id}/challenge`, { kind: 'active-minutes', target: 500, days: 7 })).body.group.challenge;
    const start = c.start as string;
    expect((await a.post(`/api/social/groups/${group.id}/challenge`, { kind: 'sessions', target: 5, days: 7 })).body.error).toBe('already-running');
    await a.put(`/api/social/challenges/${c.id}/mine`, { days: [{ day: start, value: 600 }, { day: '2020-01-01', value: 90 }, { day: '2099-01-01', value: 90 }] });
    const r = (await b.put(`/api/social/challenges/${c.id}/mine`, { days: [{ day: start, value: 30 }] })).body.challenge;
    expect(r).toMatchObject({ total: 120, mine: 30, people: 2, target: 500 });
    expect((await x.put(`/api/social/challenges/${c.id}/mine`, { days: [] })).status).toBe(404);
    // Nothing in the answer says who did how much.
    expect(JSON.stringify((await b.get(`/api/social/groups/${group.id}`)).body)).not.toMatch(/rank|"value"/);
  });
  it('keeps group posts inside the group and hands it over when the owner leaves', async () => {
    const [a, b, f] = [await member('Lea'), await member('Max'), await member('Friend')];
    await befriend(a, f);
    const { group } = (await a.post('/api/social/groups', { name: 'Runners' })).body;
    s.clock.t += 1000;
    await b.post('/api/social/groups/join', { code: group.code });
    await note(a, 'Group only', group.id);
    expect((await feed(b, `?group=${group.id}`)).map((p) => p.text)).toEqual(['Group only']);
    expect(await feed(f)).toEqual([]);
    expect((await f.post('/api/social/posts', { text: 'x', body: { type: 'note' }, groupId: group.id })).status).toBe(403);
    await a.del(`/api/social/groups/${group.id}/members/${a.id}`);
    expect((await b.get(`/api/social/groups/${group.id}`)).body.group).toMatchObject({ role: 'owner', members: 1 });
    await b.del('/api/social/me');
    expect(await s.db.query('select id from groups where id = $1', [group.id])).toEqual([]);
    expect((await b.get('/api/auth/me')).body.me).not.toBeNull();
  });
});
