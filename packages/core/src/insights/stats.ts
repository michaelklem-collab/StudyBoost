import { MUSCLE_GROUP_IDS, type MuscleGroup } from '../model/enums.ts';
import { addDays, dayRange, daysBetween, startOfWeek, type Day } from '../model/dates.ts';
import { e1rm, groupSets, isWork, muscleSets, prHistory, workoutSeconds, workoutSets, workoutVolume, type PrEvent } from '../training/sets.ts';
import type { Data } from './data.ts';

export interface WeekStats { start: Day; sessions: number; minutes: number; sets: number; volume: number; activities: number; distance: number; days: number }

const inRange = (day: Day, from: Day, to: Day) => day >= from && day <= to;

export function rangeStats(d: Pick<Data, 'workouts' | 'activities' | 'find'>, from: Day, to: Day): Omit<WeekStats, 'start'> {
  const w = d.workouts.filter((x) => x.endedAt && inRange(x.day, from, to));
  const a = d.activities.filter((x) => inRange(x.day, from, to));
  return {
    sessions: w.length, activities: a.length, minutes: Math.round(w.reduce((n, x) => n + workoutSeconds(x), 0) / 60 + a.reduce((n, x) => n + (x.movingSec ?? x.sec), 0) / 60),
    sets: w.reduce((n, x) => n + workoutSets(x), 0), volume: w.reduce((n, x) => n + workoutVolume(x, d.find), 0), distance: a.reduce((n, x) => n + (x.m ?? 0), 0), days: new Set([...w, ...a].map((x) => x.day)).size,
  };
}

export const weeklyStats = (d: Pick<Data, 'workouts' | 'activities' | 'find'>, today: Day, weeks: number, firstDay: 0 | 6 = 0): WeekStats[] => {
  const now = startOfWeek(today, firstDay);
  return Array.from({ length: weeks }, (_, i) => { const start = addDays(now, -7 * (weeks - 1 - i)); return { start, ...rangeStats(d, start, addDays(start, 6)) }; });
};

/** Consecutive weeks with at least one session. A missing current week does not break it. */
export function activeWeeks(d: Pick<Data, 'workouts' | 'activities'>, today: Day, firstDay: 0 | 6 = 0): number {
  const days = new Set([...d.workouts.filter((w) => w.endedAt), ...d.activities].map((x) => startOfWeek(x.day, firstDay)));
  const now = startOfWeek(today, firstDay);
  let n = days.has(now) ? 1 : 0;
  for (let i = 1; days.has(addDays(now, -7 * i)); i++) n++;
  return n;
}

export const setsByGroup = (d: Pick<Data, 'workouts' | 'find'>, from: Day, to: Day): Record<MuscleGroup, number> =>
  groupSets(muscleSets(d.workouts.filter((w) => w.endedAt && inRange(w.day, from, to)), d.find));

/** A useful weekly range of hard sets per muscle group, by experience. */
export const volumeRange = (exp: 'beginner' | 'intermediate' | 'advanced'): [number, number] => ({ beginner: [6, 12], intermediate: [10, 18], advanced: [12, 22] } as const)[exp] as [number, number];

export interface LiftPoint { day: Day; max: number; kg: number; reps: number; volume: number }
/** Best estimated max per session for one lift. */
export function liftTrend(d: Pick<Data, 'workouts' | 'find'>, ex: string): LiftPoint[] {
  return d.workouts.filter((w) => w.endedAt).flatMap((w) => {
    const sets = w.exercises.filter((x) => x.ex === ex).flatMap((x) => x.sets.filter(isWork));
    if (!sets.length) return [];
    const best = sets.reduce((b, s) => (e1rm(s.kg ?? 0, s.reps ?? 0, s.rir) > e1rm(b.kg ?? 0, b.reps ?? 0, b.rir) ? s : b));
    return [{ day: w.day, max: Math.round(e1rm(best.kg ?? 0, best.reps ?? 0, best.rir) * 10) / 10, kg: best.kg ?? 0, reps: best.reps ?? 0, volume: sets.reduce((n, s) => n + (s.kg ?? 0) * (s.reps ?? 0), 0) }];
  }).sort((a, b) => (a.day < b.day ? -1 : 1));
}

export interface Trend { slope: number; change: number; from: number; to: number }
/** Straight-line trend through points, as change over the whole span. */
export function trendOf(points: readonly { x: number; y: number }[]): Trend | null {
  const n = points.length;
  if (n < 3) return null;
  const mx = points.reduce((s, p) => s + p.x, 0) / n;
  const my = points.reduce((s, p) => s + p.y, 0) / n;
  const den = points.reduce((s, p) => s + (p.x - mx) ** 2, 0);
  if (!den) return null;
  const slope = points.reduce((s, p) => s + (p.x - mx) * (p.y - my), 0) / den;
  const from = my + slope * (points[0]!.x - mx);
  const to = my + slope * (points.at(-1)!.x - mx);
  return { slope, from, to, change: from ? (to - from) / Math.abs(from) : 0 };
}

export interface LiftSummary { ex: string; name: string; sessions: number; best: number; trend: Trend | null; points: LiftPoint[] }
/** The lifts someone does most, with where each is heading over the last twelve weeks. */
export function topLifts(d: Pick<Data, 'workouts' | 'find'>, today: Day, limit = 6): LiftSummary[] {
  const count = new Map<string, number>();
  const names = new Map<string, string>();
  for (const w of d.workouts) if (w.endedAt && w.day > addDays(today, -84)) for (const x of w.exercises) {
    const e = d.find(x.ex);
    if (!x.sets.some(isWork) || !e || !['weight-reps', 'bodyweight'].includes(e.track)) continue;
    count.set(x.ex, (count.get(x.ex) ?? 0) + 1 + (e.tier === 1 ? 0.5 : 0));
    names.set(x.ex, e.name);
  }
  return [...count].sort((a, b) => b[1] - a[1]).slice(0, limit * 2).map(([ex]) => {
    const points = liftTrend(d, ex);
    const recent = points.filter((p) => p.day > addDays(today, -84) && p.max > 0);
    return { ex, name: names.get(ex)!, sessions: recent.length, best: Math.max(0, ...points.map((p) => p.max)), trend: trendOf(recent.map((p) => ({ x: daysBetween(recent[0]!.day, p.day), y: p.max }))), points };
  }).filter((l) => l.best > 0).slice(0, limit);
}

export interface HeatCell { day: Day; minutes: number; sessions: number }
export const calendarHeat = (d: Pick<Data, 'workouts' | 'activities'>, from: Day, to: Day): HeatCell[] => {
  const m = new Map<Day, HeatCell>();
  const add = (day: Day, minutes: number) => { const c = m.get(day) ?? { day, minutes: 0, sessions: 0 }; c.minutes += minutes; c.sessions++; m.set(day, c); };
  for (const w of d.workouts) if (w.endedAt && inRange(w.day, from, to)) add(w.day, workoutSeconds(w) / 60);
  for (const a of d.activities) if (inRange(a.day, from, to)) add(a.day, (a.movingSec ?? a.sec) / 60);
  return dayRange(from, to).map((day) => m.get(day) ?? { day, minutes: 0, sessions: 0 });
};

export const recentPrs = (d: Pick<Data, 'workouts' | 'find'>, from: Day): PrEvent[] => prHistory(d.workouts, d.find).filter((p) => p.day >= from).reverse();

export interface Finding { id: string; title: string; detail: string; tone: 'good' | 'note'; n: number }
const mean = (a: number[]) => a.reduce((x, y) => x + y, 0) / Math.max(1, a.length);

/** Links between habits and training that hold up in the person's own data. Small samples are left out. */
export function patterns(d: Data, today: Day): Finding[] {
  const out: Finding[] = [];
  const from = addDays(today, -84);
  const sleep = new Map(d.sleep.filter((s) => s.day >= from).map((s) => [s.day, s.minutes]));
  const check = new Map(d.checkins.filter((c) => c.day >= from).map((c) => [c.day, c]));
  const both = [...sleep].filter(([day]) => check.has(day));
  if (both.length >= 10) {
    const goal = d.profile.sleepMinutes * 0.94;
    const good = both.filter(([, m]) => m >= goal).map(([day]) => check.get(day)!.energy);
    const short = both.filter(([, m]) => m < goal).map(([day]) => check.get(day)!.energy);
    const diff = mean(good) - mean(short);
    if (good.length >= 4 && short.length >= 4 && Math.abs(diff) >= 0.4) out.push({ id: 'sleep-energy', tone: diff > 0 ? 'good' : 'note', n: both.length, title: diff > 0 ? 'You feel better after a full night' : 'Longer nights haven’t lifted your energy', detail: `Energy averages ${mean(good).toFixed(1)} out of 5 after a full night and ${mean(short).toFixed(1)} after a short one, over ${both.length} days.` });
  }
  const sessions = d.workouts.filter((w) => w.endedAt && w.day >= from && w.kind === 'strength');
  const hours = sessions.map((w) => new Date(w.startedAt).getHours());
  if (sessions.length >= 8) {
    const slots = [['mornings', (h: number) => h < 12], ['afternoons', (h: number) => h >= 12 && h < 17], ['evenings', (h: number) => h >= 17]] as const;
    const top = slots.map(([name, f]) => ({ name, n: hours.filter(f).length })).sort((a, b) => b.n - a.n)[0]!;
    if (top.n / hours.length >= 0.65) out.push({ id: 'time', tone: 'good', n: hours.length, title: `Your sessions happen in the ${top.name.replace(/s$/, '')}`, detail: `${top.n} of your last ${hours.length} sessions. Protecting that slot is the easiest way to stay consistent.` });
    const byDay = Array.from({ length: 7 }, (_, i) => sessions.filter((w) => (new Date(`${w.day}T12:00:00`).getDay() + 6) % 7 === i).length);
    const names = ['Mondays', 'Tuesdays', 'Wednesdays', 'Thursdays', 'Fridays', 'Saturdays', 'Sundays'];
    const best = byDay.indexOf(Math.max(...byDay));
    if (byDay[best]! >= 5) out.push({ id: 'weekday', tone: 'good', n: sessions.length, title: `${names[best]} are your most reliable day`, detail: `${byDay[best]} sessions in twelve weeks. A good home for anything new you want to stick.` });
  }
  const feelBySleep = sessions.filter((w) => w.feel && sleep.has(w.day));
  if (feelBySleep.length >= 8) {
    const short = feelBySleep.filter((w) => sleep.get(w.day)! < 390);
    const rest = feelBySleep.filter((w) => sleep.get(w.day)! >= 390);
    const hard = (l: typeof short) => l.filter((w) => w.feel === 'hard').length / Math.max(1, l.length);
    if (short.length >= 3 && rest.length >= 3 && hard(short) - hard(rest) >= 0.25) out.push({ id: 'sleep-hard', tone: 'note', n: feelBySleep.length, title: 'Short nights make sessions feel harder', detail: `${Math.round(hard(short) * 100)}% of sessions felt too hard after under 6 h 30 min of sleep, against ${Math.round(hard(rest) * 100)}% otherwise. On those days, going lighter is the smart call.` });
  }
  return out;
}

/** Muscle groups that have been left out lately, for a gentle suggestion. */
export function quietGroups(d: Pick<Data, 'workouts' | 'find'>, today: Day): MuscleGroup[] {
  const recent = d.workouts.filter((w) => w.endedAt && w.day > addDays(today, -28));
  if (recent.length < 4) return [];
  const g = setsByGroup(d, addDays(today, -27), today);
  const top = Math.max(...Object.values(g));
  return MUSCLE_GROUP_IDS.filter((id) => g[id] < top * 0.2);
}
