import { MUSCLE_GROUPS, MUSCLES, type ActivityType, type Muscle, type MuscleGroup, groupOf } from '../model/enums.ts';
import type { Checkin, Metric, Sleep, Stored } from '../model/records.ts';
import { addDays, type Day } from '../model/dates.ts';
import { isHard, workoutSets, type FindExercise } from './sets.ts';

const HALF_LIFE: Partial<Record<Muscle, number>> = {
  quads: 32, glutes: 32, hamstrings: 34, 'lower-back': 36, lats: 30, 'upper-back': 28, chest: 30, adductors: 28,
  calves: 20, forearms: 20, abs: 20, obliques: 20, 'side-delts': 22, 'rear-delts': 22, neck: 20, 'hip-flexors': 22,
};
const halfLife = (m: Muscle) => HALF_LIFE[m] ?? 26;

/** Leg and back work from an hour of steady effort, in set-equivalents. */
const CARDIO_LOAD: Partial<Record<ActivityType, Partial<Record<Muscle, number>>>> = {
  run: { calves: 5, quads: 4, hamstrings: 4, glutes: 3, 'hip-flexors': 3 },
  walk: { calves: 1.2, quads: 0.6, glutes: 0.6 },
  ride: { quads: 4, glutes: 2.5, hamstrings: 1.5, calves: 1.5 },
  hike: { quads: 3.5, glutes: 3, calves: 3, hamstrings: 2 },
  swim: { lats: 3.5, 'front-delts': 2.5, 'upper-back': 2.5, triceps: 2 },
  row: { 'upper-back': 3.5, lats: 3, quads: 3, glutes: 2, 'lower-back': 2 },
  elliptical: { quads: 2, glutes: 2, calves: 1.5 },
  stairs: { quads: 4, glutes: 4, calves: 3 },
  sport: { quads: 3, calves: 3, hamstrings: 2.5, glutes: 2 },
};

export interface MuscleState {
  muscle: Muscle;
  /** 0–100: how recovered this muscle probably is. */
  fresh: number;
  lastDay?: Day;
  /** Hours until it is likely to be ready for hard work again. */
  readyIn: number;
  sore?: boolean;
}

const CAPACITY = 9;
export const READY = 75;

/**
 * A simple fatigue model. Each hard set adds one unit to the muscles it targets and just under half to the
 * ones that assist. Fatigue halves every 20–36 hours depending on the muscle. It estimates, it does not measure.
 */
export function muscleRecovery(data: {
  workouts: readonly Stored<'workouts'>[]; activities: readonly Stored<'activities'>[]; checkin?: Checkin; sleep?: readonly Sleep[]; now: number; find: FindExercise;
}): Record<Muscle, MuscleState> {
  const { workouts, activities, checkin, now, find } = data;
  const nights = (data.sleep ?? []).slice(0, 3);
  const short = nights.length ? nights.filter((s) => s.minutes < 360).length / nights.length : 0;
  const slow = 1 + short * 0.2;
  const load = new Map<Muscle, number>();
  const last = new Map<Muscle, Day>();
  const add = (m: Muscle, units: number, at: number, day: Day) => {
    const hours = Math.max(0, (now - at) / 3_600_000);
    load.set(m, (load.get(m) ?? 0) + units * 0.5 ** (hours / (halfLife(m) * slow)));
    if (units >= 1 && (last.get(m) ?? '') < day) last.set(m, day);
  };
  const since = now - 9 * 86_400_000;
  for (const w of workouts) {
    const at = w.endedAt ?? w.startedAt;
    if (at < since || at > now + 60_000) continue;
    for (const x of w.exercises) {
      const ex = find(x.ex);
      if (!ex || ['mobility', 'stretch', 'release', 'breathing'].includes(ex.pattern)) continue;
      let units = 0;
      for (const s of x.sets) if (isHard(s)) units += s.kind === 'failure' || s.rir === 0 ? 1.2 : s.kind === 'drop' ? 0.7 : s.rir === undefined ? 1 : [1.2, 1.1, 1, 0.85, 0.7][Math.min(4, Math.round(s.rir))]!;
      if (ex.pattern === 'cardio' || ex.pattern === 'conditioning') units *= 0.6;
      for (const m of ex.primary) add(m, units, at, w.day);
      for (const m of ex.secondary) add(m, units * 0.45, at, w.day);
    }
  }
  for (const a of activities) {
    const at = a.startedAt + a.sec * 1000;
    if (at < since || at > now + 60_000) continue;
    const effort = a.feel === 'hard' ? 1.4 : a.feel === 'easy' ? 0.7 : 1;
    for (const [m, u] of Object.entries(CARDIO_LOAD[a.type] ?? {}) as [Muscle, number][]) add(m, u * Math.min(4, (a.movingSec ?? a.sec) / 3600) * effort, at, a.day);
  }
  return Object.fromEntries(MUSCLES.map((m) => {
    const f = load.get(m) ?? 0;
    const sore = checkin?.sore.includes(groupOf(m)) ?? false;
    const base = 100 * Math.exp(-f / CAPACITY);
    const fresh = Math.round(sore ? Math.min(base, 62) : base);
    const target = -CAPACITY * Math.log(READY / 100);
    const readyIn = f > target ? Math.log2(f / target) * halfLife(m) * slow : 0;
    return [m, { muscle: m, fresh, lastDay: last.get(m), readyIn: Math.round(sore ? Math.max(readyIn, 12) : readyIn), ...(sore ? { sore } : {}) }];
  })) as Record<Muscle, MuscleState>;
}

export const groupRecovery = (state: Record<Muscle, MuscleState>): Record<MuscleGroup, number> =>
  Object.fromEntries(Object.entries(MUSCLE_GROUPS).map(([g, { muscles }]) => [g, Math.min(...muscles.map((m) => state[m].fresh))])) as Record<MuscleGroup, number>;

export interface ReadinessPart { id: string; label: string; detail: string; /** 0–100 for this input alone. */ score: number; weight: number }
export interface Readiness {
  /** 0–100, or null when nothing has been logged to base it on. */
  score: number | null;
  label: string;
  advice: string;
  parts: ReadinessPart[];
  missing: string[];
}

const clamp = (n: number, lo = 0, hi = 100) => Math.min(hi, Math.max(lo, n));
const mean = (a: number[]) => a.reduce((x, y) => x + y, 0) / a.length;
const hm = (min: number) => `${Math.floor(min / 60)} h ${Math.round(min % 60) ? `${Math.round(min % 60)} min` : ''}`.trim();

/** Combines sleep, how you feel, recent load and, if you have them, resting heart rate and HRV. */
export function readiness(data: {
  today: Day; sleepGoal: number; sleep: readonly Sleep[]; checkins: readonly Checkin[]; metrics: readonly Metric[]; workouts: readonly Stored<'workouts'>[];
}): Readiness {
  const { today, sleepGoal } = data;
  const parts: ReadinessPart[] = [];
  const missing: string[] = [];
  const night = data.sleep.find((s) => s.day === today);
  if (night) {
    const ratio = night.minutes / sleepGoal;
    const q = night.quality ? (night.quality - 3) * 6 : 0;
    parts.push({ id: 'sleep', label: 'Last night', detail: `${hm(night.minutes)} of a ${hm(sleepGoal)} goal`, score: clamp(100 - Math.max(0, 1 - ratio) * 220 + q), weight: 32 });
  } else missing.push('last night’s sleep');
  const week = data.sleep.filter((s) => s.day < today && s.day >= addDays(today, -7));
  if (week.length >= 3) {
    const m = mean(week.map((s) => s.minutes));
    parts.push({ id: 'sleep-week', label: 'Sleep this week', detail: `${hm(Math.round(m))} a night on average`, score: clamp(100 - Math.max(0, 1 - m / sleepGoal) * 260), weight: 12 });
  }
  const c = data.checkins.find((x) => x.day === today);
  if (c) {
    const words = ['', 'Very low', 'Low', 'Okay', 'Good', 'Great'];
    parts.push({ id: 'energy', label: 'Energy', detail: words[c.energy]!, score: (c.energy - 1) * 25, weight: 22 });
    parts.push({ id: 'soreness', label: 'Soreness', detail: ['', 'None', 'Slight', 'Some', 'Sore', 'Very sore'][c.soreness]!, score: 100 - (c.soreness - 1) * 24, weight: 14 });
    parts.push({ id: 'stress', label: 'Stress', detail: ['', 'Calm', 'Slight', 'Some', 'High', 'Very high'][c.stress]!, score: 100 - (c.stress - 1) * 22, weight: 10 });
  } else missing.push('a check-in');

  const sets = (from: number, to: number) => data.workouts.filter((w) => w.endedAt && w.day > addDays(today, -from) && w.day <= addDays(today, -to)).reduce((n, w) => n + workoutSets(w), 0);
  const acute = sets(7, 0);
  const usual = sets(35, 7) / 4;
  if (usual >= 12) {
    const ratio = acute / usual;
    parts.push({ id: 'load', label: 'Training load', detail: ratio > 1.35 ? `Up ${Math.round((ratio - 1) * 100)}% on your usual week` : ratio < 0.7 ? 'Lighter than usual' : 'In your usual range', score: clamp(ratio <= 1.15 ? 90 : 90 - (ratio - 1.15) * 110), weight: 12 });
  }
  for (const [kind, label, up] of [['restingHr', 'Resting heart rate', false], ['hrv', 'Heart rate variability', true]] as const) {
    const now = data.metrics.find((m) => m.kind === kind && m.day === today);
    const base = data.metrics.filter((m) => m.kind === kind && m.day < today && m.day >= addDays(today, -30));
    if (!now || base.length < 7) continue;
    const b = mean(base.map((m) => m.value));
    const change = (now.value - b) / b;
    const bad = up ? -change : change;
    parts.push({ id: kind, label, detail: `${Math.round(now.value)} ${up ? 'ms' : 'bpm'}, usually ${Math.round(b)}`, score: clamp(85 - bad * (up ? 180 : 700)), weight: 14 });
  }
  if (!parts.some((p) => ['sleep', 'energy', 'restingHr', 'hrv'].includes(p.id))) {
    return { score: null, label: 'Not enough to go on', advice: 'Log last night’s sleep or a ten-second check-in and I can suggest how hard to go.', parts, missing };
  }
  const total = parts.reduce((n, p) => n + p.weight, 0);
  const score = Math.round(parts.reduce((n, p) => n + p.score * p.weight, 0) / total);
  const [label, advice] = score >= 80 ? ['Primed', 'A good day for your harder work, if you have it planned.']
    : score >= 62 ? ['Good to go', 'Train as planned.']
    : score >= 45 ? ['Take it steady', 'Train, but leave a rep or two more in reserve and skip the extras.']
    : ['Go easy', 'A lighter session, a walk or full rest will do you more good than pushing today.'];
  return { score, label: label!, advice: advice!, parts: parts.sort((a, b) => b.weight - a.weight), missing };
}

/** True when several signs point to backing off for a few days, with the reasons spelled out. */
export function lighterWeekSigns(data: { today: Day; sleep: readonly Sleep[]; checkins: readonly Checkin[]; workouts: readonly Stored<'workouts'>[]; sleepGoal: number }): string[] {
  const { today } = data;
  const out: string[] = [];
  const recent = data.checkins.filter((c) => c.day > addDays(today, -7));
  if (recent.length >= 3 && mean(recent.map((c) => c.energy)) <= 2.4) out.push('Your energy has been low for most of the week.');
  if (recent.length >= 3 && mean(recent.map((c) => c.soreness)) >= 3.7) out.push('You have been sore more days than not.');
  const nights = data.sleep.filter((s) => s.day > addDays(today, -7));
  if (nights.length >= 4 && mean(nights.map((s) => s.minutes)) < data.sleepGoal * 0.82) out.push('Sleep has been well short of your goal.');
  const done = data.workouts.filter((w) => w.endedAt).sort((a, b) => b.startedAt - a.startedAt);
  if (done.slice(0, 4).filter((w) => w.feel === 'hard').length >= 3) out.push('Three of your last four sessions felt too hard.');
  const days = new Set(done.filter((w) => w.kind !== 'mobility').map((w) => w.day));
  if (Array.from({ length: 6 }, (_, i) => addDays(today, -i - 1)).every((d) => days.has(d))) out.push('You have trained six days in a row.');
  return out;
}
