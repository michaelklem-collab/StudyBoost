import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { Mail } from '../src/mail.ts';
import { deviceName, hashPassword, verifyPassword } from '../src/security.ts';
import { start, type Running } from './helpers.ts';

let s: Running;
const sent: Mail[] = [];
beforeAll(async () => { s = await start({ APP_URL: 'http://localhost' }, { mail: async (m) => { sent.push(m); } }); });
afterAll(() => s.close());

describe('accounts', () => {
  it('creates an account, stays signed in, and signs out', async () => {
    const c = s.guest();
    const r = await c.post('/api/auth/register', { email: ' Ana@Example.com ', password: 'a long password', name: 'Ana', birthYear: 1992 });
    expect(r.status).toBe(200);
    expect(r.body.me).toMatchObject({ email: 'ana@example.com', name: 'Ana', premium: true });
    const set = String(r.headers['set-cookie']);
    expect(set).toMatch(/HttpOnly/); expect(set).toMatch(/SameSite=Lax/); expect(set).not.toMatch(/Secure/);
    expect((await c.get('/api/auth/me')).body.me.name).toBe('Ana');
    await c.post('/api/auth/logout');
    expect((await c.get('/api/auth/me')).body.me).toBeNull();
    expect((await c.get('/api/auth/sessions')).status).toBe(401);
  });

  it('explains what is wrong with a sign-up', async () => {
    const c = s.guest();
    const bad = await c.post('/api/auth/register', { email: 'nope', password: 'short', name: '', birthYear: 1992 });
    expect(bad.status).toBe(422);
    expect(Object.keys(bad.body.fields).sort()).toEqual(['email', 'name', 'password']);
    expect((await c.post('/api/auth/register', { email: 'kid@example.com', password: 'a long password', name: 'K', birthYear: 2013 })).body.error).toBe('too-young');
    expect((await c.post('/api/auth/register', { email: 'ana@example.com', password: 'a long password', name: 'B', birthYear: 1990 })).body.error).toBe('email-taken');
  });

  it('gives the same answer for an unknown email and a wrong password', async () => {
    const c = s.guest();
    const a = await c.post('/api/auth/login', { email: 'nobody@example.com', password: 'whatever it is' });
    const b = await c.post('/api/auth/login', { email: 'ana@example.com', password: 'whatever it is' });
    expect([a.status, a.body]).toEqual([b.status, b.body]);
    expect((await c.post('/api/auth/login', { email: 'ANA@example.com', password: 'a long password' })).status).toBe(200);
  });

  it('stores neither passwords nor usable session tokens', async () => {
    const c = await s.person('Hash');
    const [u] = await s.db.query('select password from users where id = $1', [c.id]);
    expect(u!.password).toMatch(/^scrypt\$10\$8\$3\$/);
    const rows = await s.db.query('select token_hash from sessions where user_id = $1', [c.id]);
    expect(rows.some((r) => Object.values(c.cookies).includes(r.token_hash))).toBe(false);
  });

  it('gets back in with the recovery code, once', async () => {
    const c = s.guest(); const old = { email: 'rec@example.com', password: 'a long password' };
    const made = (await c.post('/api/auth/register', { ...old, name: 'Rec', birthYear: 1990 })).body;
    expect(made.recovery).toMatch(/^[A-Z2-9]{16}$/); expect(made.me.recovery).toBe(true);
    const [u] = await s.db.query('select recovery from users where email = $1', [old.email]);
    expect(u!.recovery).not.toContain(made.recovery);
    const d = s.guest(); const next = 'another long password';
    expect((await d.post('/api/auth/recover', { email: old.email, code: 'AAAA-BBBB-CCCC-DDDD', password: next })).body.error).toBe('wrong-code');
    expect((await d.post('/api/auth/recover', { email: 'nobody@example.com', code: made.recovery, password: next })).body.error).toBe('wrong-code');
    expect((await d.post('/api/auth/recover', { email: old.email, code: 'short', password: next })).body.fields.code).toBeTruthy();
    // Typed with dashes and in small letters.
    const r = await d.post('/api/auth/recover', { email: old.email, code: made.recovery.toLowerCase().match(/.{4}/g).join('-'), password: next });
    expect(r.status).toBe(200); expect(r.body.recovery).not.toBe(made.recovery);
    expect((await d.get('/api/auth/me')).body.me.email).toBe(old.email);
    // Everyone else is signed out, and the old code and password are finished.
    expect((await c.get('/api/auth/me')).body.me).toBeNull();
    expect((await c.post('/api/auth/recover', { email: old.email, code: made.recovery, password: next })).status).toBe(401);
    expect((await c.post('/api/auth/login', old)).status).toBe(401);
    expect((await d.post('/api/auth/recovery', { password: 'not it' })).status).toBe(403);
    const again = await d.post('/api/auth/recovery', { password: next });
    expect(again.body.recovery).toMatch(/^[A-Z2-9]{16}$/); expect(again.body.recovery).not.toBe(r.body.recovery);
    expect((await d.get('/api/auth/export')).body.account).not.toHaveProperty('recovery');
  });

  it('changes a name and email, with the password', async () => {
    const a = await s.person('Deet'); const b = await s.person('Taken'); const mail = (await b.get('/api/auth/me')).body.me.email; const password = 'correct horse battery';
    expect((await a.post('/api/auth/details', { name: 'New', email: 'new@example.com', password: 'wrong' })).status).toBe(403);
    expect((await a.post('/api/auth/details', { name: 'New', email: mail, password })).body.fields.email).toBeTruthy();
    expect((await a.post('/api/auth/details', { name: 'New', email: 'New@example.com', password })).body.me).toMatchObject({ name: 'New', email: 'new@example.com' });
    expect((await s.guest().post('/api/auth/login', { email: 'new@example.com', password })).status).toBe(200);
  });

  it('blocks guessing', async () => {
    const c = s.guest();
    let last = 0;
    for (let i = 0; i < 12; i++) last = (await c.post('/api/auth/login', { email: 'ana@example.com', password: `guess ${i}` })).status;
    expect(last).toBe(429);
  });

  it('refuses requests from other sites', async () => {
    const c = await s.person('Origin');
    expect((await c.send('POST', '/api/auth/logout', {}, { origin: 'https://evil.example' })).body.error).toBe('wrong-origin');
    expect((await c.send('POST', '/api/auth/logout', {}, { origin: 'null' })).status).toBe(403);
    expect((await c.get('/api/auth/me')).body.me).not.toBeNull();
    expect((await c.send('POST', '/api/auth/login', 'email=a', { 'content-type': 'application/x-www-form-urlencoded' })).status).toBe(415);
    expect((await c.send('POST', '/api/auth/login', '{}', { 'content-type': 'text/plain' })).status).toBe(415);
  });

  it('changes a password and signs out other devices', async () => {
    const c = await s.person('Multi');
    const other = s.guest();
    await other.post('/api/auth/login', { email: c.email, password: 'correct horse battery' });
    const list = (await c.get('/api/auth/sessions')).body.sessions;
    expect(list).toHaveLength(2);
    expect(list.find((x: { current: boolean }) => x.current).device).toBe('Chrome on iPhone');
    expect((await c.post('/api/auth/password', { current: 'wrong', next: 'a brand new password' })).status).toBe(403);
    expect((await c.post('/api/auth/password', { current: 'correct horse battery', next: 'a brand new password' })).body.signedOut).toBe(1);
    expect((await other.get('/api/auth/me')).body.me).toBeNull();
    expect((await c.get('/api/auth/me')).body.me).not.toBeNull();
  });

  it('can’t end someone else’s session', async () => {
    const [a, b] = [await s.person('A'), await s.person('B')];
    const id = (await a.get('/api/auth/sessions')).body.sessions[0].id;
    await b.del(`/api/auth/sessions/${id}`);
    expect((await a.get('/api/auth/me')).body.me).not.toBeNull();
  });

  it('resets a password once, by email', async () => {
    const c = await s.person('Forget');
    const g = s.guest();
    expect((await g.post('/api/auth/forgot', { email: 'missing@example.com' })).body).toEqual({ ok: true });
    expect((await g.post('/api/auth/forgot', { email: c.email })).body).toEqual({ ok: true });
    expect(sent).toHaveLength(1);
    const token = /token=([\w-]+)/.exec(sent[0]!.text)![1]!;
    expect((await g.post('/api/auth/reset', { token, password: 'my second password' })).body.me.name).toBe('Forget');
    expect((await c.get('/api/auth/me')).body.me).toBeNull();
    expect((await g.post('/api/auth/reset', { token, password: 'my third password' })).body.error).toBe('link-expired');
    const later = s.guest();
    await later.post('/api/auth/forgot', { email: c.email });
    const second = /token=([\w-]+)/.exec(sent[1]!.text)![1]!;
    s.clock.t += 3_700_000;
    expect((await later.post('/api/auth/reset', { token: second, password: 'my third password' })).body.error).toBe('link-expired');
  });

  it('expires sessions that go unused for 90 days', async () => {
    const c = await s.person('Old');
    s.clock.t += 60 * 86_400_000;
    expect((await c.get('/api/auth/me')).body.me).not.toBeNull();
    s.clock.t += 60 * 86_400_000;
    expect((await c.get('/api/auth/me')).body.me).not.toBeNull();
    s.clock.t += 91 * 86_400_000;
    expect((await c.get('/api/auth/me')).body.me).toBeNull();
  });

  it('exports and deletes everything', async () => {
    const c = await s.person('Leaver');
    await c.post('/api/sync', { cursor: 0, changes: [{ c: 'water', id: 'w1', t: 1, d: { day: '2026-03-12', ml: 250, at: 1 } }] });
    const out = await c.get('/api/auth/export');
    expect(out.body.data.water).toEqual([{ id: 'w1', updatedAt: 1, day: '2026-03-12', ml: 250, at: 1 }]);
    expect(out.text).not.toMatch(/scrypt|token_hash/);
    expect((await c.post('/api/auth/delete', { password: 'nope' })).status).toBe(403);
    expect((await c.post('/api/auth/delete', { password: 'correct horse battery' })).status).toBe(200);
    expect(await s.db.query('select 1 as x from records where user_id = $1', [c.id])).toEqual([]);
    expect((await c.get('/api/auth/me')).body.me).toBeNull();
  });
});

describe('security headers and errors', () => {
  it('sends a strict policy', async () => {
    const r = await s.guest().get('/api/config');
    expect(r.headers['content-security-policy']).toMatch(/default-src 'self'.*frame-ancestors 'none'/);
    expect(r.headers['permissions-policy']).toMatch(/camera=\(self\)/);
    expect(r.body.features).toMatchObject({ ai: false, billing: false, email: true });
    expect(r.body.features.push).toMatch(/^[\w-]{80,}$/);
  });
  it('answers unknown addresses and broken JSON politely', async () => {
    const c = s.guest();
    expect((await c.get('/api/nope')).status).toBe(404);
    const r = await c.send('POST', '/api/auth/login', '{', { 'content-type': 'application/json' });
    expect([r.status, r.body.error]).toEqual([400, 'bad-request']);
    expect((await c.get('/api/health')).body.ok).toBe(true);
  });
});

describe('passwords', () => {
  it('hashes with a fresh salt and checks normalised text', async () => {
    const [a, b] = await Promise.all([hashPassword('café au lait', 10), hashPassword('café au lait', 10)]);
    expect(a).not.toBe(b);
    expect(await verifyPassword('cafe\u0301 au lait', a)).toBe(true);
    expect(await verifyPassword('cafe au lait', a)).toBe(false);
    expect(await verifyPassword('x', 'garbage')).toBe(false);
  });
  it('names devices without keeping the full browser string', () => {
    expect(deviceName('Mozilla/5.0 (Linux; Android 15) AppleWebKit Chrome/140 Mobile Safari/537')).toBe('Chrome on Android');
    expect(deviceName('Mozilla/5.0 (Macintosh; Intel Mac OS X 14) Version/18 Safari/605')).toBe('Safari on Mac');
    expect(deviceName('')).toBe('Unknown device');
  });

  describe('from the phone apps', () => {
    const app = (origin = 'capacitor://localhost', token = '') => ({ origin, host: 'api.example.com', ...(token ? { authorization: `Bearer ${token}` } : {}) });
    const who = (n: string) => ({ email: `${n}@phone.example.com`, password: 'correct horse battery', name: 'Phone', birthYear: 1990 });

    it('signs in with a token and never sets a cookie', async () => {
      const c = s.guest();
      const r = await c.send('POST', '/api/auth/register', who('a'), app());
      expect(r.status).toBe(200);
      expect(r.body.token).toMatch(/.{30,}/);
      expect(r.headers['set-cookie']).toBeUndefined();
      expect(r.headers['access-control-allow-origin']).toBe('capacitor://localhost');
      expect(r.headers['access-control-allow-credentials']).toBeUndefined();
      const me = await c.send('GET', '/api/auth/sessions', undefined, app('capacitor://localhost', r.body.token));
      expect(me.body.sessions[0]).toMatchObject({ device: 'App on iPhone', current: true });
      await c.send('POST', '/api/auth/logout', {}, app('capacitor://localhost', r.body.token));
      expect((await c.send('GET', '/api/auth/sessions', undefined, app('capacitor://localhost', r.body.token))).status).toBe(401);
    });

    it('ignores cookies from the apps and tokens from browsers', async () => {
      const web = await s.person();
      expect((await web.send('GET', '/api/auth/sessions', undefined, app('https://localhost'))).status).toBe(401);
      const { body } = await s.guest().send('POST', '/api/auth/register', who('b'), app());
      expect((await s.guest().send('GET', '/api/auth/sessions', undefined, { authorization: `Bearer ${body.token}` })).status).toBe(401);
    });

    it('answers the browser’s permission check for the apps only', async () => {
      const c = s.guest();
      const ok = await c.send('OPTIONS', '/api/sync', undefined, app('https://localhost'));
      expect(ok.status).toBe(204);
      expect(ok.headers['access-control-allow-headers']).toContain('authorization');
      const no = await c.send('OPTIONS', '/api/sync', undefined, app('https://evil.example'));
      expect(no.headers['access-control-allow-origin']).toBeUndefined();
      expect((await c.send('POST', '/api/auth/login', who('a'), app('https://evil.example'))).body.error).toBe('wrong-origin');
    });

    it('lets the apps read errors too', async () => {
      const r = await s.guest().send('POST', '/api/auth/login', { email: 'x@example.com', password: 'nope nope nope' }, app());
      expect(r.status).toBe(401);
      expect(r.headers['access-control-allow-origin']).toBe('capacitor://localhost');
    });

    it('streams changes to the apps', async () => {
      const { body } = await s.guest().send('POST', '/api/auth/register', who('c'), app());
      const url = await s.app.listen({ port: 0, host: '127.0.0.1' });
      const stop = new AbortController();
      const r = await fetch(`${url}/api/events`, { headers: { origin: 'capacitor://localhost', authorization: `Bearer ${body.token}` }, signal: stop.signal });
      expect(r.headers.get('access-control-allow-origin')).toBe('capacitor://localhost');
      const first = await r.body!.getReader().read();
      expect(new TextDecoder().decode(first.value)).toContain('event: hello');
      stop.abort();
    });
  });
});
