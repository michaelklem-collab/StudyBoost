import type { Units } from '../model/units.ts';
import { haversine } from '../body/geo.ts';

/** Guided runs, spoken updates, personal bests and racing an earlier run. */
export type LegKind = 'warm' | 'walk' | 'run' | 'easy' | 'fast' | 'cool';
export interface Leg { kind: LegKind; sec: number }
export interface Guide { id: string; name: string; note: string; legs: Leg[]; /** Its place in the first 5K plan. */ week?: number; nth?: number }

export const LEG: Record<LegKind, { name: string; say: string }> = {
  warm: { name: 'Warm-up walk', say: 'Walk at a comfortable pace to warm up' }, walk: { name: 'Walk', say: 'Walk and get your breath back' }, run: { name: 'Run', say: 'Run gently. You should be able to talk' },
  easy: { name: 'Easy', say: 'Slow down and jog, or walk' }, fast: { name: 'Faster', say: 'Pick it up. Quick, but under control' }, cool: { name: 'Cool-down walk', say: 'Walk to cool down' },
};
const min = (n: number) => Math.round(n * 60);
const times = (n: number, on: Leg, off: Leg): Leg[] => Array.from({ length: n }, (_, i) => (i < n - 1 ? [on, off] : [on])).flat();
const wrap = (legs: Leg[], warm = 5, cool = 5): Leg[] => [{ kind: 'warm', sec: min(warm) }, ...legs, { kind: 'cool', sec: min(cool) }];
const mix = (n: number, run: number, walk: number) => times(n, { kind: 'run', sec: min(run) }, { kind: 'walk', sec: min(walk) });
/** Eight weeks, three sessions a week, from one minute of running to thirty. */
const WEEKS: Leg[][][] = [
  [mix(8, 1, 1.5), mix(8, 1, 1.5), mix(9, 1, 1.5)], [mix(7, 1.5, 2), mix(7, 1.5, 2), mix(6, 2, 2)], [mix(5, 3, 2), mix(5, 3, 2), mix(4, 4, 2)], [mix(4, 5, 2.5), mix(4, 5, 2.5), mix(3, 7, 2.5)],
  [mix(3, 8, 2.5), mix(2, 10, 3), mix(2, 12, 3)], [mix(2, 12, 2), mix(2, 14, 2), mix(1, 20, 0)], [mix(2, 14, 1), mix(1, 22, 0), mix(1, 25, 0)], [mix(1, 25, 0), mix(1, 28, 0), mix(1, 30, 0)],
];
const describe = (l: Leg[]) => { const n = l.filter((x) => x.kind === 'run').length; const r = l.find((x) => x.kind === 'run')!.sec / 60; const w = l.find((x) => x.kind === 'walk'); return n === 1 ? `Run ${r} minutes without stopping` : `${n} times ${r} min running, with ${w!.sec / 60} min walking between`; };
export const FIRST_5K: Guide[] = WEEKS.flatMap((w, i) => w.map((legs, j) => ({ id: `5k-${i + 1}-${j + 1}`, name: `First 5K, week ${i + 1}, run ${j + 1}`, note: describe(legs), week: i + 1, nth: j + 1, legs: wrap(legs) })));
export const GUIDES: Guide[] = [
  { id: 'brisk-walk', name: 'Brisk walk', note: '20 minutes with some quicker stretches', legs: wrap(times(5, { kind: 'fast', sec: min(2) }, { kind: 'easy', sec: min(1) }), 3, 3) },
  { id: 'easy-20', name: 'Easy 20', note: 'A gentle run for any day', legs: wrap([{ kind: 'run', sec: min(20) }], 3, 3) },
  { id: 'minutes', name: 'One on, one off', note: '10 quick minutes with a minute easy between', legs: wrap(times(10, { kind: 'fast', sec: 60 }, { kind: 'easy', sec: 60 }), 6, 5) },
  { id: 'ladder', name: 'Ladder', note: 'Quick for 1, 2, 3, 2 and 1 minutes', legs: wrap([1, 2, 3, 2, 1].flatMap((n, i): Leg[] => [...(i ? [{ kind: 'easy' as const, sec: min(1.5) }] : []), { kind: 'fast', sec: min(n) }]), 6, 5) },
  { id: 'steady-3', name: 'Three steady blocks', note: '3 times 8 minutes at a firm, even effort', legs: wrap(times(3, { kind: 'fast', sec: min(8) }, { kind: 'easy', sec: min(2) }), 8, 5) },
  { id: 'long-easy', name: 'Long and easy', note: '45 minutes, slow enough to chat', legs: wrap([{ kind: 'run', sec: min(45) }], 5, 5) },
];
export const guideById = (id: string | undefined): Guide | undefined => (id ? GUIDES.find((g) => g.id === id) ?? FIRST_5K.find((g) => g.id === id) : undefined);
export const guideSeconds = (g: Guide) => g.legs.reduce((n, l) => n + l.sec, 0);
export function legAt(legs: readonly Leg[], sec: number): { i: number; leg: Leg; left: number } | undefined { let s = sec; for (const [i, leg] of legs.entries()) { if (s < leg.sec) return { i, leg, left: leg.sec - s }; s -= leg.sec; } return undefined; }

/** The next session of the first 5K plan, from what has been done. A session counts once most of it is finished. */
export function next5k(done: readonly { guide?: string | undefined; sec: number }[]): { next: Guide | undefined; did: Set<string> } {
  const did = new Set(done.filter((a) => { const g = guideById(a.guide); return g?.week && a.sec >= guideSeconds(g) * 0.75; }).map((a) => a.guide!));
  return { did, next: FIRST_5K.find((g) => !did.has(g.id)) };
}

/** How far along a saved route someone was at any moment, and the other way round. */
export class Pacer {
  private m: number[] = [0]; private s: number[]; private pts: readonly { lat: number; lon: number }[];
  /** `total` is the recorded distance. The saved line has fewer points, so it comes out slightly short. */
  constructor(pts: readonly { lat: number; lon: number }[], at: readonly number[], total?: number) {
    this.pts = pts; this.s = [...at]; for (let i = 1; i < pts.length; i++) this.m.push(this.m[i - 1]! + haversine(pts[i - 1]!, pts[i]!));
    const len = this.m.at(-1)!; if (total && len && Math.abs(total / len - 1) < 0.12) this.m = this.m.map((x) => (x * total) / len);
  }
  get metres() { return this.m.at(-1)!; } get seconds() { return this.s.at(-1) ?? 0; }
  private static read(x: readonly number[], y: readonly number[], v: number) { if (v <= x[0]!) return { i: 0, k: 0, y: y[0]! }; let a = 0; let b = x.length - 1; if (v >= x[b]!) return { i: b, k: 0, y: y[b]! }; while (b - a > 1) { const c = (a + b) >> 1; if (x[c]! <= v) a = c; else b = c; } const k = (v - x[a]!) / (x[b]! - x[a]! || 1); return { i: a, k, y: y[a]! + k * (y[b]! - y[a]!) }; }
  metresAt(sec: number) { return Pacer.read(this.s, this.m, sec).y; }
  secondsAt(m: number) { return Pacer.read(this.m, this.s, m).y; }
  placeAt(sec: number) { const { i, k } = Pacer.read(this.s, this.m, sec); const a = this.pts[i]!; const b = this.pts[Math.min(i + 1, this.pts.length - 1)]!; return { lat: a.lat + k * (b.lat - a.lat), lon: a.lon + k * (b.lon - a.lon) }; }
  /** The quickest stretch of this length, anywhere in the route. */
  best(m: number): number | undefined { if (this.metres < m) return undefined; let low = Infinity; for (const x of this.m) { if (x + m <= this.metres + 0.01) low = Math.min(low, this.secondsAt(x + m) - this.secondsAt(x)); if (x >= m) low = Math.min(low, this.secondsAt(x) - this.secondsAt(x - m)); } return low === Infinity || low <= 0 ? undefined : low; }
}

export const BEST_AT: { m: number; name: string }[] = [{ m: 1000, name: '1 km' }, { m: 1609.344, name: '1 mile' }, { m: 5000, name: '5 km' }, { m: 10_000, name: '10 km' }, { m: 21_097.5, name: 'Half marathon' }, { m: 42_195, name: 'Marathon' }];
export interface RunBest { m: number; name: string; sec: number; id: string; day: string }
type Route = { id: string; day: string; m?: number | undefined; pacer: Pacer };
/** The quickest time for each distance across all runs. */
export const runBests = (runs: readonly Route[]): RunBest[] => BEST_AT.flatMap(({ m, name }) => { let top: RunBest | undefined; for (const r of runs) { const sec = r.pacer.best(m); if (sec && (!top || sec < top.sec)) top = { m, name, sec, id: r.id, day: r.day }; } return top ? [top] : []; });
/** Rough finish times from recent runs, by Riegel's formula. It holds best when the distances are close, so nothing is guessed past four times the longest run. */
export function forecast(bests: readonly RunBest[]): { m: number; name: string; sec: number; from: RunBest }[] {
  const long = bests.filter((b) => b.m >= 1000); if (!long.length) return [];
  return BEST_AT.filter((d) => [5000, 10_000, 21_097.5, 42_195].includes(d.m)).flatMap((d) => { const from = long.filter((b) => b.m * 4.3 >= d.m).sort((a, b) => a.sec * (d.m / a.m) ** 1.06 - b.sec * (d.m / b.m) ** 1.06)[0]; return from ? [{ ...d, sec: from.m === d.m ? from.sec : from.sec * (d.m / from.m) ** 1.06, from }] : []; });
}

export const sayTime = (sec: number) => { const s = Math.round(sec); const h = Math.floor(s / 3600); const m = Math.floor((s % 3600) / 60); const r = s % 60; const p = (n: number, w: string) => (n ? `${n} ${w}${n === 1 ? '' : 's'}` : ''); return [p(h, 'hour'), p(m, 'minute'), h ? '' : p(r, 'second')].filter(Boolean).join(' ') || '0 seconds'; };
export type RunTarget = { kind: 'free' } | { kind: 'distance'; m: number } | { kind: 'time'; sec: number } | { kind: 'guide'; id: string } | { kind: 'race'; id: string };
export interface RunNow { sec: number; m: number }
/** Decides what the voice says. It is asked about once a second and says each thing once. */
export class RunCoach {
  private last: RunNow; private mark = 0; private markSec = 0; private leg = -1; private half = false; private done = false;
  private target: RunTarget; private units: Units; private pace: boolean; private rival: Pacer | undefined;
  /** `from` is where a recording had got to when it was picked up again, so nothing is said twice. */
  constructor(target: RunTarget, units: Units, o: { pace?: boolean; rival?: Pacer | undefined; from?: RunNow } = {}) {
    this.target = target; this.units = units; this.pace = o.pace ?? true; this.rival = o.rival; this.last = o.from ?? { sec: 0, m: 0 };
    const f = this.last; if (f.sec) { this.mark = Math.floor(f.m / this.unit); this.markSec = f.sec; const g = target.kind === 'guide' ? guideById(target.id) : undefined; if (g) this.leg = legAt(g.legs, f.sec)?.i ?? g.legs.length; const p = this.part(f); this.half = p >= 0.5; this.done = p >= 1; }
  }
  private get unit() { return this.units === 'metric' ? 1000 : 1609.344; }
  private part(n: RunNow) { const t = this.target; return t.kind === 'distance' ? n.m / t.m : t.kind === 'time' ? n.sec / t.sec : t.kind === 'race' && this.rival ? n.m / this.rival.metres : 0; }
  /** Seconds in front of the earlier run. Negative is behind. */
  static lead(r: Pacer, n: RunNow) { return r.secondsAt(Math.min(n.m, r.metres)) - n.sec; }
  tick(n: RunNow): { text: string; bell?: boolean } | undefined {
    const out: string[] = []; let bell = false; const g = this.target.kind === 'guide' ? guideById(this.target.id) : undefined;
    if (g) {
      const now = legAt(g.legs, n.sec); const i = now?.i ?? g.legs.length;
      if (i !== this.leg) {
        const was = g.legs[this.leg]; this.leg = i; bell = true;
        if (!now) { this.done = true; out.push('That’s the whole session. Well done. Finish when you’re ready'); }
        else { const hard = g.legs.filter((l) => l.kind === 'run' || l.kind === 'fast').length; const nth = g.legs.slice(0, i + 1).filter((l) => l.kind === 'run' || l.kind === 'fast').length; const on = now.leg.kind === 'run' || now.leg.kind === 'fast'; out.push(`${was?.kind === 'warm' && on ? 'Here we go. ' : ''}${LEG[now.leg.kind].say} for ${sayTime(now.leg.sec)}${on && hard > 1 ? (nth === hard ? '. Last one' : `. Number ${nth} of ${hard}`) : ''}`); }
      } else if (now && now.leg.sec >= 45 && now.left <= 10 && now.leg.sec - (this.last.sec - (n.sec - (now.leg.sec - now.left))) > 10) out.push('Ten seconds');
    }
    const k = Math.floor(n.m / this.unit + 1e-6);
    if (k > this.mark) {
      const lap = (n.sec - this.markSec) / (k - this.mark); const one = this.units === 'metric' ? 'kilometre' : 'mile'; this.mark = k; this.markSec = n.sec;
      if (this.pace) out.push(`${k} ${one}${k === 1 ? '' : 's'}, in ${sayTime(n.sec)}${k > 1 ? `. The last ${one} took ${sayTime(lap)}` : ''}`);
      if (this.rival && !this.done) { const l = Math.round(RunCoach.lead(this.rival, n)); out.push(Math.abs(l) < 3 ? 'You’re level with your earlier run' : `You’re ${sayTime(Math.abs(l))} ${l > 0 ? 'ahead of' : 'behind'} your earlier run`); }
    }
    const p = this.part(n);
    if (p >= 1 && !this.done) { this.done = true; bell = true; const l = this.rival ? Math.round(RunCoach.lead(this.rival, n)) : 0; out.push(this.rival ? (l > 0 ? `Finished, ${sayTime(l)} faster than last time` : l < 0 ? `Finished. That was ${sayTime(-l)} slower than last time, and it still counts` : 'Finished, level with last time') : 'That’s your goal. Well done. Keep going if you like'); }
    else if (p >= 0.5 && !this.half && !this.done) { this.half = true; out.push('Halfway'); }
    this.last = n; return out.length ? { text: `${out.join('. ')}.`, bell } : undefined;
  }
}
