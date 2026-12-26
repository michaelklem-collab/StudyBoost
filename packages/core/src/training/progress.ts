import type { SetEntry, Target } from '../model/records.ts';
import { daysBetween, type Day } from '../model/dates.ts';
import { formatWeight, loadStepKg, roundLoad, type Units } from '../model/units.ts';
import type { Exercise } from '../exercises/types.ts';
import type { Performance } from './sets.ts';

export interface Suggestion {
  kind: 'first' | 'up' | 'reps' | 'hold' | 'down' | 'return';
  kg?: number;
  reps?: number;
  sec?: number;
  m?: number;
  /** Plain-language reason, shown next to the numbers. */
  why: string;
}

const LOWER = new Set(['squat', 'hinge', 'bridge', 'lunge']);
const avg = (a: number[]) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0);
const fmtSec = (s: number) => (s >= 60 ? `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}` : `${Math.round(s)} seconds`);

export interface SuggestContext {
  units: Units;
  today: Day;
  /** 0–100, when known. */
  readiness?: number | null;
  /** Planned lighter week. */
  light?: boolean;
}

/**
 * Double progression. Stay at a load until every set reaches the top of the rep range with something in
 * reserve, then add the smallest useful jump and start again from the bottom of the range.
 */
export function suggest(ex: Exercise, target: Target, past: readonly Performance[], ctx: SuggestContext): Suggestion {
  const [lo, hi] = target.reps ?? [8, 12];
  const rir = target.rir ?? 2;
  const last = past[0];
  const gap = last ? Math.max(0, daysBetween(last.day, ctx.today)) : 0;
  const step = loadStepKg(ex.load, ctx.units);
  const w = (kg: number) => formatWeight(kg, ctx.units);
  const tired = ctx.readiness !== undefined && ctx.readiness !== null && ctx.readiness < 45;

  if (ex.track === 'time' || ex.track === 'weight-time') {
    const goal = target.sec ?? 30;
    if (!last) return { kind: 'first', sec: goal, why: `Start with ${fmtSec(goal)}. Stop a little before your form slips.` };
    const best = Math.min(...last.sets.map((s) => s.sec ?? 0));
    const kg = Math.max(0, ...last.sets.map((s) => s.kg ?? 0)) || undefined;
    if (ctx.light || tired) return { kind: 'hold', sec: Math.max(10, Math.round((Math.min(best, goal) * 0.8) / 5) * 5), kg, why: ctx.light ? 'Lighter week, so a shorter hold.' : 'Your readiness is low today, so a shorter hold is plenty.' };
    if (best >= goal * 1.5 && ex.track === 'weight-time') return { kind: 'up', sec: goal, kg: roundLoad((kg ?? 0) + step, step), why: `You held it well past ${fmtSec(goal)}. Try a little more weight.` };
    if (best >= goal) return { kind: 'up', sec: Math.min(best + (best >= 60 ? 10 : 5), 180), kg, why: `Last time every set reached ${fmtSec(best)}. Add a few seconds.` };
    return { kind: 'hold', sec: goal, kg, why: `Last time your shortest set was ${fmtSec(best)}. Aim for ${fmtSec(goal)} on all of them.` };
  }

  if (ex.track === 'distance-time') {
    if (!last) return { kind: 'first', sec: target.sec, m: target.m, why: 'Go at a pace where you can still talk.' };
    const s = last.sets[0]!;
    const sec = target.sec ?? s.sec;
    return { kind: 'hold', sec, m: target.m, why: s.m && s.sec ? `Last time: ${(s.m / 1000).toFixed(1)} km in ${fmtSec(s.sec)}.` : 'Same easy effort as last time.' };
  }

  if (!last) {
    const why = ex.track === 'weight-reps'
      ? `First time, so there is no number to beat. Warm up, then pick a weight you could lift about ${hi + rir + 1} times and stop at ${lo}–${hi}.`
      : `First time. Do as many clean reps as you can up to ${hi}, stopping with ${rir} left in you.`;
    return { kind: 'first', reps: lo, why };
  }

  const loads = last.sets.map((s) => s.kg ?? 0);
  const top = ex.track === 'assisted' ? Math.min(...loads) : Math.max(...loads);
  const main = last.sets.filter((s) => (s.kg ?? 0) === top && s.kind !== 'drop');
  const reps = main.map((s) => s.reps ?? 0);
  const rirs = main.map((s) => s.rir).filter((x): x is number => x !== undefined);
  const allTop = reps.length > 0 && reps.every((r) => r >= hi) && reps.length >= Math.min(2, target.sets);
  const spare = rirs.length ? avg(rirs) : rir;
  const low = Math.min(...reps);

  if (ex.track === 'reps') {
    if (ctx.light || tired) return { kind: 'hold', reps: Math.max(1, Math.round(low * 0.8)), why: ctx.light ? 'Lighter week. Leave plenty in the tank.' : 'Readiness is low today, so keep a few reps in hand.' };
    if (allTop) return { kind: 'up', reps: hi, why: `Every set hit ${hi}. Time for a harder version, or slow each rep down.` };
    return { kind: 'reps', reps: Math.min(hi, low + 1), why: `Last time your lowest set was ${low}. Try for ${Math.min(hi, low + 1)}.` };
  }

  // Coming back after a break: strength holds up well, tolerance less so.
  if (gap > 13) {
    const cut = gap > 42 ? 0.8 : gap > 27 ? 0.87 : 0.93;
    const kg = ex.track === 'assisted' ? roundLoad(top / cut, step) : roundLoad(top * cut, step);
    return { kind: 'return', kg, reps: lo, why: `It has been ${gap} days. Ease back in at ${w(kg)}; it comes back quickly.` };
  }
  if (ctx.light) {
    const kg = ex.track === 'assisted' ? roundLoad(top * 1.1, step) : roundLoad(top * 0.9, step);
    return { kind: 'down', kg, reps: lo, why: 'Lighter week. Same movements, less strain, so you come back fresher.' };
  }
  if (tired) {
    const kg = ex.track === 'assisted' ? roundLoad(top * 1.08, step) : roundLoad(top * 0.93, step);
    return { kind: 'down', kg, reps: lo, why: 'Your readiness is low today. A bit lighter keeps the habit without digging a hole.' };
  }

  const jump = LOWER.has(ex.pattern) && ex.tier === 1 && ex.load === 'bar' && spare >= 2 ? step * 2 : step;
  if (ex.track === 'assisted') {
    if (allTop && spare >= 1) { const kg = Math.max(0, roundLoad(top - step, step)); return { kind: 'up', kg, reps: lo, why: `All sets reached ${hi}. Use a little less assistance: ${w(kg)}.` }; }
    return { kind: 'reps', kg: top, reps: Math.min(hi, low + 1), why: `Same assistance as last time. Aim for ${Math.min(hi, low + 1)} or more on every set.` };
  }
  // What they said about the whole session counts too, one step at a time.
  if (last.feel === 'hard' && top > 0) {
    if (low < lo) { const kg = Math.max(0, roundLoad(top - step, step)); return { kind: 'down', kg, reps: lo, why: `Last session felt too hard, so drop one step to ${w(kg)} and make every rep clean.` }; }
    return { kind: 'hold', kg: top, reps: Math.min(hi, Math.max(lo, low)), why: `Last session felt too hard, so repeat ${w(top)} without chasing extra reps.` };
  }
  if (last.feel === 'easy' && top > 0 && low >= hi - 1 && spare >= 2 && jump / top <= 0.12) { const kg = roundLoad(top + jump, step); return { kind: 'up', kg, reps: lo, why: `Last session felt easy and you were close to ${hi} reps, so move up to ${w(kg)}.` }; }
  if (allTop && spare >= 1) {
    // Never jump more than about 10% at once on small lifts; build reps instead.
    if (top > 0 && jump / top > 0.12 && !reps.every((r) => r >= hi + 2)) return { kind: 'reps', kg: top, reps: hi + 2, why: `You own ${w(top)}. The next weight is a big jump, so build to ${hi + 2} reps first.` };
    const kg = roundLoad(top + jump, step) || jump;
    return { kind: 'up', kg, reps: lo, why: `You hit ${hi} on every set at ${w(top)}. Go up to ${w(kg)} and build from ${lo} again.` };
  }
  if (allTop) return { kind: 'hold', kg: top, reps: hi, why: `You hit ${hi}, but close to your limit. Repeat ${w(top)} until it feels steadier.` };

  const prev = past[1];
  const missed = (p?: Performance) => !!p && p.sets.filter((s) => (s.kg ?? 0) >= top * 0.99).length > 0 && p.sets.filter((s) => (s.kg ?? 0) >= top * 0.99).every((s) => (s.reps ?? 0) < lo);
  if (missed(last) && missed(prev)) {
    const kg = roundLoad(top * 0.92, step);
    return { kind: 'down', kg, reps: lo, why: `Two sessions below ${lo} reps at ${w(top)}. Drop to ${w(kg)} and build back past it.` };
  }
  const next = Math.min(hi, Math.max(lo, low + 1));
  return { kind: 'reps', kg: top, reps: next, why: `Stay at ${w(top)}. Last time: ${reps.join(', ')}. Aim for ${next} or more on every set.` };
}

/** Ramp-up sets before a heavy first exercise. */
export function warmupSets(kg: number, stepKg: number, barKg = 0): Pick<SetEntry, 'kg' | 'reps'>[] {
  if (kg <= Math.max(barKg * 1.2, 12)) return [];
  const plan: [number, number][] = kg > 60 ? [[0.4, 8], [0.6, 5], [0.8, 3]] : [[0.5, 8], [0.75, 4]];
  const out: Pick<SetEntry, 'kg' | 'reps'>[] = [];
  for (const [f, reps] of plan) {
    const load = Math.max(barKg, roundLoad(kg * f, stepKg));
    if (load < kg * 0.92 && load !== out.at(-1)?.kg) out.push({ kg: load, reps });
  }
  return out;
}

/** Plates per side for a bar, largest first. `over` is what could not be made with the plates on hand. */
export function platesFor(totalKg: number, barKg: number, plates: readonly number[]): { side: number[]; over: number } {
  let rest = (totalKg - barKg) / 2;
  const side: number[] = [];
  if (rest < 0) return { side, over: rest * 2 };
  for (const p of [...plates].sort((a, b) => b - a)) while (rest >= p - 1e-6 && side.length < 12) { side.push(p); rest -= p; }
  return { side, over: Math.round(rest * 2 * 1000) / 1000 };
}
