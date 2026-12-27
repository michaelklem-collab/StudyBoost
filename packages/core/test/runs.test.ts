import { describe, expect, it } from 'vitest';
import { FIRST_5K, Follower, forecast, GUIDES, guideSeconds, next5k, Pacer, RunCoach, runBests, summarise, TOP_SPEED, type Fix } from '../src/index.ts';

const M = 1 / 111_195; const K = Math.cos((52 * Math.PI) / 180);
/** Repeatable noise that drifts, the way a phone's error does. */
const noise = (seed: number, keep = 0.85) => { let s = seed; const r = () => { s = (s * 16_807) % 2_147_483_647; return s / 2_147_483_647; }; const g = () => Math.sqrt(-2 * Math.log(r())) * Math.cos(2 * Math.PI * r()); let v = 0; return () => (v = keep * v + Math.sqrt(1 - keep * keep) * g()); };
const path = (sec: number, speed: number, acc: number, o: { t0?: number; seed?: number } = {}): Fix[] => { const [x, y] = [noise((o.seed ?? 7) * 991), noise((o.seed ?? 7) * 7919)]; return Array.from({ length: sec }, (_, i) => { const d = i * speed; const a = d / 160; return { lat: 52 + (160 * Math.sin(a) + y() * acc * 0.4) * M, lon: 13 + ((160 * (1 - Math.cos(a)) + x() * acc * 0.4) * M) / K, t: (o.t0 ?? 1e12) + i * 1000, acc }; }); };
const feed = (f: Follower, l: Fix[]) => { const n: Record<string, number> = {}; for (const x of l) { const v = f.add(x); n[v] = (n[v] ?? 0) + 1; } return n; };

describe('following a phone’s location', () => {
  it.each([[5, 0.02], [20, 0.06], [45, 0.12], [80, 0.18]])('measures a run when readings are within %i m', (acc, off) => {
    for (const seed of [3, 5, 11]) { const f = new Follower(TOP_SPEED.run!); feed(f, path(1200, 3, acc, { seed })); expect(Math.abs(summarise(f.fixes).m / 3597 - 1), `seed ${seed}`).toBeLessThan(off); }
  });
  it('adds next to nothing while standing still', () => { for (const seed of [3, 5, 11]) { const f = new Follower(TOP_SPEED.walk!); feed(f, path(300, 0, 12, { seed }).map((x) => ({ ...x, speed: 0 }))); expect(summarise(f.fixes).m).toBeLessThan(15); } });
  it('ignores one wild reading, and readings that are only roughly right', () => {
    const f = new Follower(TOP_SPEED.run!); const l = path(60, 3, 5); l[30] = { ...l[30]!, lat: l[30]!.lat + 500 * M }; const n = feed(f, l); expect(n.odd).toBe(1); expect(summarise(f.fixes).m).toBeLessThan(190);
    expect(new Follower(9).add({ lat: 52, lon: 13, t: 1, acc: 1400 })).toBe('weak');
  });
  it('believes someone who goes faster than expected', () => { const f = new Follower(TOP_SPEED.walk!); feed(f, path(300, 12, 6)); expect(Math.abs(summarise(f.fixes).m / 3588 - 1)).toBeLessThan(0.05); });
  it('moves to the right place when the first reading was wrong', () => { const f = new Follower(TOP_SPEED.walk!); const l = path(120, 1.4, 6); feed(f, [{ lat: 52.02, lon: 13.01, t: l[0]!.t - 1000, acc: 30 }, ...l]); expect(summarise(f.fixes).m).toBeGreaterThan(140); expect(summarise(f.fixes).m).toBeLessThan(180); });
  it('joins up after the screen was off, and keeps the time', () => { const f = new Follower(TOP_SPEED.run!); const l = path(400, 3, 6).filter((_, i) => i < 100 || i > 160); feed(f, l); const s = summarise(f.fixes); expect(s.m).toBeGreaterThan(1130); expect(s.movingSec).toBeGreaterThan(385); });
  it('carries on from a recording that was interrupted', () => { const l = path(200, 3, 6); const a = new Follower(9); feed(a, l.slice(0, 100)); const b = new Follower(9, a.raw); feed(b, l.slice(100)); expect(Math.abs(summarise(b.fixes).m / 597 - 1)).toBeLessThan(0.05); });
});

describe('guided runs', () => {
  it('builds up gently to thirty minutes', () => {
    expect(FIRST_5K).toHaveLength(24); expect(new Set([...FIRST_5K, ...GUIDES].map((g) => g.id)).size).toBe(24 + GUIDES.length);
    const run = FIRST_5K.map((g) => g.legs.filter((l) => l.kind === 'run').reduce((n, l) => n + l.sec, 0) / 60); expect(run[0]).toBe(8); expect(run.at(-1)).toBe(30);
    for (let i = 3; i < run.length; i++) expect(run[i]! - run[i - 3]!, FIRST_5K[i]!.id).toBeLessThanOrEqual(8);
    for (const g of [...FIRST_5K, ...GUIDES]) { expect(g.legs.every((l) => l.sec > 0), g.id).toBe(true); expect(guideSeconds(g) / 60).toBeLessThanOrEqual(56); }
  });
  it('knows which session is next', () => { expect(next5k([]).next!.id).toBe('5k-1-1'); expect(next5k([{ guide: '5k-1-1', sec: 1700 }, { guide: '5k-1-2', sec: 200 }]).next!.id).toBe('5k-1-2'); });
  const hear = (c: RunCoach, sec: number, speed: number, from = 0) => { const l: string[] = []; for (let s = from; s <= sec; s++) { const x = c.tick({ sec: s, m: s * speed }); if (x) l.push(`${s} ${x.text}`); } return l; };
  it('says each part of a session once', () => {
    const l = hear(new RunCoach({ kind: 'guide', id: '5k-1-1' }, 'metric', { pace: false }), 2000, 2); expect(l[0]).toBe('0 Walk at a comfortable pace to warm up for 5 minutes.'); expect(l.find((x) => x.startsWith('300 '))).toContain('Here we go. Run gently'); expect(l.filter((x) => x.includes('Last one'))).toHaveLength(1);
    expect(l.filter((x) => x.includes('Ten seconds'))).toHaveLength(17); expect(l.at(-1)).toContain('whole session');
  });
  it('gives distance, time, halfway and the finish', () => {
    const l = hear(new RunCoach({ kind: 'distance', m: 3000 }, 'metric'), 1100, 3); expect(l.map((x) => Number(x.split(' ')[0]))).toEqual([334, 500, 667, 1000]); expect(l[2]).toContain('2 kilometres, in 11 minutes 7 seconds. The last kilometre took 5 minutes 33 seconds'); expect(l[3]).toContain('your goal');
    expect(hear(new RunCoach({ kind: 'distance', m: 3000 }, 'metric', { from: { sec: 700, m: 2100 } }), 990, 3, 700)).toEqual([]);
  });
  const p = new Pacer(Array.from({ length: 101 }, (_, i) => ({ lat: 52 + i * 60 * M, lon: 13 })), Array.from({ length: 101 }, (_, i) => (i <= 50 ? i * 20 : 1000 + (i - 50) * 15)));
  it('races an earlier run', () => { expect(p.metres).toBeCloseTo(6000, -1); const l = hear(new RunCoach({ kind: 'race', id: 'x' }, 'metric', { rival: p }), 1700, 3.6); expect(l[0]).toContain('ahead of your earlier run'); expect(l.some((x) => x.includes('Finished,') && x.includes('faster than last time'))).toBe(true); expect(p.placeAt(1000).lat).toBeCloseTo(52 + 3000 * M, 6); });
  it('finds the quickest stretch and makes a careful forecast', () => {
    expect(p.best(1000)).toBeCloseTo(250, 0); expect(p.best(10_000)).toBeUndefined(); const b = runBests([{ id: 'a', day: '2026-01-01', pacer: p }]); expect(b.map((x) => x.name)).toEqual(['1 km', '1 mile', '5 km']);
    const f = forecast(b); expect(f.map((x) => x.name)).toEqual(['5 km', '10 km', 'Half marathon']); expect(f[1]!.sec).toBeGreaterThan(f[0]!.sec * 2); expect(forecast([])).toEqual([]);
  });
});
