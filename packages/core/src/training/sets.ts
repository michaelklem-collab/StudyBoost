import { groupOf, MUSCLE_GROUP_IDS, type Muscle, type MuscleGroup } from '../model/enums.ts';
import type { SetEntry, Stored, Workout, WorkoutExercise } from '../model/records.ts';
import type { Exercise, Track } from '../exercises/types.ts';

export type FindExercise = (id: string) => Exercise | undefined;

/** Estimated one-rep max (Epley), counting reps left in reserve. Zero when the set says little about strength. */
export const e1rm = (kg: number, reps: number, rir = 0): number => {
  const r = reps + Math.min(rir, 5);
  if (kg <= 0 || reps <= 0 || r > 15) return 0;
  return r <= 1 ? kg : kg * (1 + r / 30);
};
/** The load that should allow `reps` with `rir` left, from an estimated max. */
export const loadFor = (max: number, reps: number, rir = 0): number => (reps + rir <= 1 ? max : max / (1 + (reps + rir) / 30));

export const isWork = (s: SetEntry) => s.done && s.kind !== 'warmup';
/** A set hard enough to count toward weekly training volume. */
export const isHard = (s: SetEntry) => isWork(s) && (s.rir === undefined || s.rir <= 4);

/** Load moved per rep. Body weight is only included when it is known. */
export const effectiveKg = (track: Track, s: SetEntry, bodyShare = 0, bodyKg?: number): number => {
  const body = bodyKg ? bodyKg * bodyShare : 0;
  if (track === 'bodyweight') return body + (s.kg ?? 0);
  if (track === 'assisted') return Math.max(0, body - (s.kg ?? 0));
  if (track === 'reps') return body;
  return s.kg ?? 0;
};

/** Load times reps, as logged. */
export const setVolume = (track: Track, s: SetEntry): number => (isWork(s) && track !== 'assisted' ? (s.kg ?? 0) * (s.reps ?? 0) : 0);
export const exerciseVolume = (x: WorkoutExercise, find: FindExercise): number =>
  x.sets.reduce((sum, s) => sum + setVolume(find(x.ex)?.track ?? 'weight-reps', s), 0);
export const workoutVolume = (w: Pick<Workout, 'exercises'>, find: FindExercise): number => w.exercises.reduce((sum, x) => sum + exerciseVolume(x, find), 0);
export const workoutSets = (w: Pick<Workout, 'exercises'>): number => w.exercises.reduce((sum, x) => sum + x.sets.filter(isWork).length, 0);
export const workoutSeconds = (w: Pick<Workout, 'startedAt' | 'endedAt'>): number => (w.endedAt ? Math.max(0, (w.endedAt - w.startedAt) / 1000) : 0);

/** Hard sets per muscle: 1 for a muscle an exercise targets, half for one that assists. */
export function muscleSets(workouts: readonly Pick<Workout, 'exercises'>[], find: FindExercise): Partial<Record<Muscle, number>> {
  const out: Partial<Record<Muscle, number>> = {};
  for (const w of workouts) for (const x of w.exercises) {
    const ex = find(x.ex);
    if (!ex) continue;
    const n = x.sets.filter(isHard).length;
    if (!n || ['mobility', 'stretch', 'release', 'breathing'].includes(ex.pattern)) continue;
    for (const m of ex.primary) out[m] = (out[m] ?? 0) + n;
    for (const m of ex.secondary) out[m] = (out[m] ?? 0) + n * 0.5;
  }
  return out;
}

/** Group totals count the best-worked muscle in each group, so rows don't make "back" look four times as busy. */
export const groupSets = (per: Partial<Record<Muscle, number>>): Record<MuscleGroup, number> => {
  const out = Object.fromEntries(MUSCLE_GROUP_IDS.map((g) => [g, 0])) as Record<MuscleGroup, number>;
  for (const [m, n] of Object.entries(per) as [Muscle, number][]) out[groupOf(m)] = Math.max(out[groupOf(m)], n);
  return out;
};

export interface Performance { day: string; at: number; workoutId: string; sets: SetEntry[]; feel?: Workout['feel'] }

/** Every time an exercise was done, newest first. */
export const performances = (ex: string, workouts: readonly Stored<'workouts'>[], exceptId?: string): Performance[] =>
  workouts
    // Follow-along sessions are timed, so they say nothing about reps or weight.
    .filter((w) => w.endedAt && w.id !== exceptId && w.source !== 'follow')
    .flatMap((w) => w.exercises.filter((x) => x.ex === ex && x.sets.some(isWork)).map((x) => ({ day: w.day, at: w.startedAt, workoutId: w.id, sets: x.sets.filter(isWork), feel: w.feel })))
    .sort((a, b) => b.at - a.at);

export interface Records {
  /** Heaviest load, best estimated max, most reps in a set, longest hold, furthest distance. */
  kg?: { value: number; reps: number; day: string };
  max?: { value: number; kg: number; reps: number; day: string };
  reps?: { value: number; kg: number; day: string };
  sec?: { value: number; kg: number; day: string };
  m?: { value: number; day: string };
  /** Most reps at each load. */
  at: Map<number, number>;
}

export function recordsOf(list: readonly Performance[], track: Track): Records {
  const r: Records = { at: new Map() };
  for (const p of [...list].reverse()) for (const s of p.sets) {
    const kg = s.kg ?? 0;
    const reps = s.reps ?? 0;
    if (reps && kg > (r.kg?.value ?? 0) && track !== 'assisted') r.kg = { value: kg, reps, day: p.day };
    const max = track === 'weight-reps' || track === 'bodyweight' ? e1rm(kg, reps, s.rir) : 0;
    if (max > (r.max?.value ?? 0)) r.max = { value: max, kg, reps, day: p.day };
    if (reps > (r.reps?.value ?? 0)) r.reps = { value: reps, kg, day: p.day };
    if (reps) r.at.set(kg, Math.max(r.at.get(kg) ?? 0, reps));
    if ((s.sec ?? 0) > (r.sec?.value ?? 0)) r.sec = { value: s.sec!, kg, day: p.day };
    if ((s.m ?? 0) > (r.m?.value ?? 0)) r.m = { value: s.m!, day: p.day };
  }
  return r;
}

export type PrKind = 'weight' | 'estimate' | 'reps' | 'time' | 'distance';
export const PR_LABEL: Record<PrKind, string> = {
  weight: 'Heaviest set', estimate: 'Best estimated max', reps: 'Most reps', time: 'Longest hold', distance: 'Furthest',
};

/** Which records a set beats. The first ever session sets a baseline and is not celebrated as a record. */
export function prsFor(s: SetEntry, before: Records, track: Track): PrKind[] {
  if (!isWork(s)) return [];
  const out: PrKind[] = [];
  const kg = s.kg ?? 0;
  const reps = s.reps ?? 0;
  if (track === 'weight-reps' || track === 'bodyweight') {
    if (before.kg && reps && kg > before.kg.value) out.push('weight');
    if (before.max && e1rm(kg, reps, s.rir) > before.max.value * 1.001) out.push('estimate');
    if (track === 'bodyweight' && !kg && before.reps && reps > (before.at.get(0) ?? Infinity)) out.push('reps');
    else if (!out.length && before.at.has(kg) && reps > before.at.get(kg)!) out.push('reps');
  } else if (track === 'reps' && before.reps && reps > before.reps.value) out.push('reps');
  else if (track === 'assisted' && before.reps && reps > 0) {
    const lowest = Math.min(...before.at.keys());
    if (kg < lowest) out.push('weight');
  } else if ((track === 'time' || track === 'weight-time') && before.sec) {
    if ((s.sec ?? 0) > before.sec.value) out.push('time');
    else if (track === 'weight-time' && kg > (before.sec.kg ?? 0) && (s.sec ?? 0) >= 20) out.push('weight');
  } else if (track === 'distance-time' && before.m && (s.m ?? 0) > before.m.value) out.push('distance');
  return out;
}

export interface PrEvent { workoutId: string; day: string; ex: string; name: string; kind: PrKind; set: SetEntry }

/** Walks history in order and lists the best new record per exercise per session. */
export function prHistory(workouts: readonly Stored<'workouts'>[], find: FindExercise): PrEvent[] {
  const seen = new Map<string, Performance[]>();
  const out: PrEvent[] = [];
  for (const w of [...workouts].filter((x) => x.endedAt).sort((a, b) => a.startedAt - b.startedAt)) {
    for (const x of w.exercises) {
      const track = find(x.ex)?.track ?? 'weight-reps';
      const past = seen.get(x.ex) ?? [];
      const sets = x.sets.filter(isWork);
      if (!sets.length) continue;
      if (past.length) {
        const before = recordsOf(past, track);
        let best: { kind: PrKind; set: SetEntry; score: number } | undefined;
        for (const s of sets) for (const kind of prsFor(s, before, track)) {
          const score = { weight: 3, estimate: 2, reps: 1, time: 1, distance: 1 }[kind] * 1000 + (s.kg ?? 0) + (s.reps ?? 0) / 100 + (s.sec ?? 0) / 1000;
          if (!best || score > best.score) best = { kind, set: s, score };
        }
        if (best) out.push({ workoutId: w.id, day: w.day, ex: x.ex, name: x.name, kind: best.kind, set: best.set });
      }
      seen.set(x.ex, [{ day: w.day, at: w.startedAt, workoutId: w.id, sets }, ...past]);
    }
  }
  return out;
}
