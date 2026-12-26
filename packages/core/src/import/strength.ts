import type { CustomExercise, SetEntry, Workout } from '../model/records.ts';
import { newId } from '../model/ids.ts';
import { toDay } from '../model/dates.ts';
import { exerciseById } from '../exercises/index.ts';
import { parseCsv } from './csv.ts';
import { guessMuscle, matchExercise } from './match.ts';

export interface StrengthImport {
  app: 'Strong' | 'Hevy'; workouts: Workout[];
  /** Exercises the library doesn't have, added so no history is lost. */
  custom: Record<string, CustomExercise>;
  matched: number; sets: number; skipped: number;
}

const num = (s: string | undefined) => { const n = Number((s ?? '').replace(',', '.')); return s && Number.isFinite(n) ? n : undefined; };
const LB = 0.45359237;
const MONTHS = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
/** Reads "2024-03-15 18:05:11" and "15 Mar 2024, 18:05" as local time. */
export const readDate = (s: string): number | undefined => {
  let m = /^(\d{4})-(\d\d)-(\d\d)[T ](\d\d):(\d\d)(?::(\d\d))?/.exec(s);
  if (m) return new Date(+m[1]!, +m[2]! - 1, +m[3]!, +m[4]!, +m[5]!, +(m[6] ?? 0)).getTime();
  m = /^(\d{1,2}) (\w{3})\w* (\d{4}),? (\d\d):(\d\d)/.exec(s);
  if (m && MONTHS.includes(m[2]!.toLowerCase())) return new Date(+m[3]!, MONTHS.indexOf(m[2]!.toLowerCase()), +m[1]!, +m[4]!, +m[5]!).getTime();
  return undefined;
};
const readLength = (s: string): number => { if (/^\d+$/.test(s)) return +s; const g = (r: RegExp) => +(r.exec(s)?.[1] ?? 0); return g(/(\d+)\s*h/) * 3600 + g(/(\d+)\s*m/) * 60 + g(/(\d+)\s*s/); };
const rirFrom = (rpe?: number) => (rpe && rpe >= 5 && rpe <= 10 ? Math.round((10 - rpe) * 2) / 2 : undefined);

/** Reads a Strong or Hevy CSV export. `lb` says how to read Strong files that don't name their unit. */
export function importStrength(text: string, opts: { lb?: boolean } = {}): StrengthImport {
  const rows = parseCsv(text);
  const keys = Object.keys(rows[0] ?? {});
  const hevy = keys.includes('exercise_title');
  if (!hevy && !(keys.includes('exercise name') && keys.includes('set order'))) throw new Error('This doesn’t look like a Strong or Hevy export. Export workouts as CSV from either app and try that file.');
  const out: StrengthImport = { app: hevy ? 'Hevy' : 'Strong', workouts: [], custom: {}, matched: 0, sets: 0, skipped: 0 };
  const byKey = new Map<string, Workout>();
  const ids = new Map<string, string>();
  const names = new Set<string>();
  const wKey = keys.find((k) => k === 'weight' || k.startsWith('weight (') || k.startsWith('weight_')) ?? 'weight';
  const pounds = /lb/.test(wKey) || (!/kg/.test(wKey) && (keys.includes('weight unit') ? false : !!opts.lb));
  const resolve = (name: string, timed: boolean): string => {
    const key = name.toLowerCase();
    if (ids.has(key)) return ids.get(key)!;
    const e = matchExercise(name);
    const id = e?.id ?? `custom-${key.replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 60)}`;
    if (e) names.add(e.id);
    else out.custom[id] = { name: name.slice(0, 80), pattern: 'conditioning', track: timed ? 'time' : 'weight-reps', needs: [], primary: [guessMuscle(name)], secondary: [], unilateral: false, note: `Added from your ${out.app} history` };
    ids.set(key, id);
    return id;
  };
  for (const r of rows) {
    const name = hevy ? r.exercise_title : r['exercise name'];
    const start = readDate(hevy ? r.start_time ?? '' : r.date ?? '');
    const order = r['set order'] ?? '';
    if (!name || !start || /rest timer|note/i.test(order)) { if (name && !/rest timer|note/i.test(order)) out.skipped++; continue; }
    const title = (hevy ? r.title : r['workout name']) || 'Workout';
    const key = `${start}|${title}`;
    let w = byKey.get(key);
    if (!w) {
      const end = hevy ? readDate(r.end_time ?? '') : start + readLength(r.duration || r['duration (sec)'] || '0') * 1000;
      w = { name: title.slice(0, 100), day: toDay(new Date(start)), startedAt: start, endedAt: end && end > start ? Math.min(end, start + 6 * 3_600_000) : start + 3_600_000, exercises: [], kind: 'strength', source: out.app.toLowerCase(), ...((hevy ? r.description : r['workout notes']) ? { note: (hevy ? r.description : r['workout notes'])!.slice(0, 4000) } : {}) };
      byKey.set(key, w);
      out.workouts.push(w);
    }
    const lb = pounds || /lb/i.test(r['weight unit'] ?? '');
    const kg = num(r[wKey]);
    const sec = num(hevy ? r.duration_seconds : r.seconds);
    const km = num(r.distance_km); const mi = num(r.distance_miles); const strongM = num(r['distance (meters)'] ?? r.distance);
    const m = km ? km * 1000 : mi ? mi * 1609.344 : strongM;
    const reps = num(r.reps);
    const ex = resolve(name, !!sec && !reps);
    const kind = hevy ? ({ warmup: 'warmup', dropset: 'drop', failure: 'failure' } as Record<string, SetEntry['kind']>)[r.set_type ?? ''] ?? 'work' : /^w/i.test(order) ? 'warmup' : /^d/i.test(order) ? 'drop' : /^f/i.test(order) ? 'failure' : 'work';
    const rir = rirFrom(num(r.rpe));
    const set: SetEntry = {
      id: newId(), kind, done: true, at: start,
      ...(kg ? { kg: Math.min(1500, Math.round(kg * (lb ? LB : 1) * 100) / 100) } : exerciseById(ex)?.track === 'weight-reps' ? { kg: 0 } : {}), ...(reps ? { reps: Math.min(1000, Math.round(reps)) } : {}), ...(sec ? { sec: Math.min(86_400, sec) } : {}), ...(m ? { m: Math.min(1_000_000, m) } : {}), ...(rir !== undefined ? { rir } : {}),
    };
    if (!set.reps && !set.sec && !set.m) { out.skipped++; continue; }
    const last = w.exercises.at(-1);
    const group = hevy && r.superset_id ? String.fromCharCode(65 + (Number(r.superset_id) % 26)) : undefined;
    if (last?.ex === ex) last.sets.push(set);
    else w.exercises.push({ id: newId(), ex, name: exerciseById(ex)?.name ?? name.slice(0, 80), sets: [set], ...(group ? { group } : {}), ...((hevy ? r.exercise_notes : r.notes) ? { note: (hevy ? r.exercise_notes : r.notes)!.slice(0, 1000) } : {}) });
    out.sets++;
  }
  out.workouts = out.workouts.filter((w) => w.exercises.length);
  out.matched = names.size;
  return out;
}
