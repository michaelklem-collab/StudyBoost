import type { AddressInfo } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { sampleData } from '@tensile/core/model/sample.ts';
import { start, type Client, type Running } from './helpers.ts';

let s: Running;
beforeAll(async () => { s = await start(); });
afterAll(() => s.close());
const water = (id: string, t: number, ml = 250) => ({ c: 'water', id, t, d: { day: '2026-03-12', ml, at: 1 } });
const push = (c: Client, cursor: number, changes: unknown[]) => c.post('/api/sync', { cursor, changes });
const twin = async (c: Client) => { const b = s.guest(); await b.post('/api/auth/login', { email: c.email, password: 'correct horse battery' }); return b; };

describe('sync', () => {
  it('needs an account', async () => { expect((await push(s.guest(), 0, [])).status).toBe(401); });

  it('carries changes to a second device and does not echo your own', async () => {
    const a = await s.person();
    const b = await twin(a);
    const one = await push(a, 0, [water('w1', 10), water('w2', 11)]);
    expect(one.body).toMatchObject({ changes: [], rejected: [], more: false, now: s.clock.t });
    const two = await push(b, 0, []);
    expect(two.body.changes).toEqual([water('w1', 10), water('w2', 11)]);
    expect((await push(b, two.body.cursor, [])).body.changes).toEqual([]);
    await push(b, two.body.cursor, [{ c: 'water', id: 'w1', t: 20, d: null }]);
    expect((await push(a, one.body.cursor, [])).body.changes).toEqual([{ c: 'water', id: 'w1', t: 20, d: null }]);
  });

  it('keeps the latest edit whichever device sends first', async () => {
    const a = await s.person();
    const b = await twin(a);
    const first = await push(b, 0, [water('w', 200, 500)]);
    const late = await push(a, 0, [water('w', 100, 100)]);
    expect(late.body.changes).toEqual([water('w', 200, 500)]);
    // Even when this device has already read past the winning edit.
    const again = await push(b, first.body.cursor + 5, [water('w', 150, 1)]);
    expect(again.body.changes).toEqual([water('w', 200, 500)]);
  });

  it('takes the good changes and names the bad ones', async () => {
    const a = await s.person();
    const r = await push(a, 0, [water('ok', 1), { c: 'water', id: 'bad', t: 1, d: { day: 'today' } }, { c: 'coachThreads', id: 'big', t: 1, d: { title: 'x', startedAt: 1, messages: Array.from({ length: 30 }, (_, i) => ({ id: `m${i}`, role: 'user', at: 1, text: 'x'.repeat(6000) })) } }]);
    expect(r.body.rejected.map((x: { id: string }) => x.id)).toEqual(['bad', 'big']);
    expect((await push(await twin(a), 0, [])).body.changes).toHaveLength(1);
    expect((await push(a, 0, [{ c: 'secrets', id: 'x', t: 1, d: {} }])).status).toBe(422);
    expect((await push(a, 0, [{ c: 'water', id: '../../x', t: 1, d: {} }])).status).toBe(422);
  });

  it('strips fields it does not know, and odd characters', async () => {
    const a = await s.person();
    await push(a, 0, [{ c: 'savedMeals', id: 'm', t: 1, d: { name: 'Eggs "quoted", {braces}\\ \u0000 null 🥚', items: [], extra: 'no' } }]);
    expect((await push(await twin(a), 0, [])).body.changes[0].d).toEqual({ name: 'Eggs "quoted", {braces}\\  null 🥚', items: [] });
  });

  it('does not let a fast clock win forever', async () => {
    const a = await s.person();
    const b = await twin(a);
    await push(a, 0, [water('w', s.clock.t + 9e9, 1)]);
    s.clock.t += 120_000;
    expect((await push(b, 0, [water('w', s.clock.t, 2)])).body.changes).toEqual([]);
  });

  it('keeps people’s data apart', async () => {
    const [a, b] = [await s.person(), await s.person()];
    await push(a, 0, [water('same', 5, 111)]);
    await push(b, 0, [water('same', 6, 222)]);
    expect((await push(await twin(a), 0, [])).body.changes).toEqual([water('same', 5, 111)]);
  });

  it('moves a whole history in pages and never skips a record under load', async () => {
    const a = await s.person();
    const all = sampleData('2026-03-12', s.clock.t);
    const parts = Array.from({ length: Math.ceil(all.length / 100) }, (_, i) => all.slice(i * 100, i * 100 + 100));
    const replies = await Promise.all(parts.map((p) => push(a, 0, p)));
    expect(replies.flatMap((r) => r.body.rejected)).toEqual([]);
    const b = await twin(a);
    const got = new Set<string>();
    let cursor = 0;
    for (let i = 0; i < 40; i++) { const r = (await push(b, cursor, [])).body; for (const c of r.changes) got.add(`${c.c}/${c.id}`); cursor = r.cursor; if (!r.more) break; }
    expect(got.size).toBe(all.length);
  });

  it('two devices writing at once never miss each other', async () => {
    const a = await s.person();
    const b = await twin(a);
    const run = async (c: Client, tag: string) => { const seen = new Set<string>(); let cursor = 0; for (let i = 0; i < 25; i++) { const r = (await push(c, cursor, [water(`${tag}${i}`, 1000 + i)])).body; cursor = r.cursor; for (const x of r.changes) seen.add(x.id); } const r = (await push(c, cursor, [])).body; for (const x of r.changes) seen.add(x.id); return { seen, cursor: r.cursor }; };
    const [x, y] = await Promise.all([run(a, 'a'), run(b, 'b')]);
    for (const x2 of (await push(a, x.cursor, [])).body.changes) x.seen.add(x2.id);
    for (const y2 of (await push(b, y.cursor, [])).body.changes) y.seen.add(y2.id);
    expect([...x.seen].filter((i) => i.startsWith('b'))).toHaveLength(25);
    expect([...y.seen].filter((i) => i.startsWith('a'))).toHaveLength(25);
  });
});

describe('live updates', () => {
  it('tells other devices at once and stops when signed out', async () => {
    await s.app.listen({ port: 0, host: '127.0.0.1' });
    const base = `http://127.0.0.1:${(s.app.server.address() as AddressInfo).port}`;
    const a = await s.person();
    expect((await fetch(`${base}/api/events`)).status).toBe(401);
    const res = await fetch(`${base}/api/events`, { headers: { cookie: a.cookie() } });
    expect(res.headers.get('content-type')).toMatch(/event-stream/);
    const reader = res.body!.pipeThrough(new TextDecoderStream()).getReader();
    let text = '';
    const until = async (want: RegExp) => { while (!want.test(text)) { const r = await reader.read(); if (r.done) return false; text += r.value; } return true; };
    expect(await until(/event: hello/)).toBe(true);
    const b = await twin(a);
    const r = await push(b, 0, [water('live', 5)]);
    expect(await until(new RegExp(`event: sync\\ndata: ${r.body.cursor}`))).toBe(true);
    await a.post('/api/auth/logout');
    expect(await until(/never/)).toBe(false);
  });
});
