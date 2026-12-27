import { exerciseById, type Exercise, type Pattern } from '../exercises/index.ts';
import { addDays, weekdayIndex, type Day } from '../model/dates.ts';
import type { ProgramSession, Slot } from '../model/records.ts';
import type { Data } from '../insights/data.ts';
import { dailyTargets } from '../nutrition/targets.ts';
import { totals } from '../nutrition/day.ts';
import { routineById, routineSeconds } from '../wellness/routines.ts';
import { beatSeconds, FOLLOW, timeline, type Beat, type FollowPlan } from './follow.ts';
import { sessionsOn } from './program.ts';

/** One thing to do today. `kind` says how it opens and which log ticks it. */
export interface DayTask {
  id: string; kind: 'checkin' | 'session' | 'follow' | 'routine' | 'walk' | 'protein' | 'water' | 'breathe';
  title: string; note: string; minutes?: number;
  /** The part of the day that matters most. There is always exactly one. */
  main?: boolean;
  done: boolean;
  /** How far along, 0 to 1, for things that add up over the day. */
  share?: number;
  /** The routine, follow-along session, breathing exercise or logged workout it belongs to. */
  ref?: string;
  session?: ProgramSession; from?: Day;
  /** The move to show beside it. */
  ex?: string;
}

const LOWER: readonly Pattern[] = ['squat', 'lunge', 'hinge', 'bridge', 'knee-extension', 'knee-flexion', 'calf'];
const lowerShare = (exs: readonly (Exercise | undefined)[]) => { const real = exs.filter((e): e is Exercise => !!e && !['stretch', 'mobility'].includes(e.pattern)); return real.length ? real.filter((e) => LOWER.includes(e.pattern)).length / real.length : 0; };
const allowed = (id: string, avoid: readonly string[]) => { const r = routineById(id); return !!r && !r.avoid?.some((j) => avoid.includes(j)); };

/** The follow-along session for a day without a programme: right level, right kit, and a different one each day. */
export function followFor(d: Pick<Data, 'profile'>, day: Day): FollowPlan {
  const p = d.profile; const level = p.careful ? 1 : { beginner: 1, intermediate: 2, advanced: 3 }[p.experience];
  const fits = FOLLOW.filter((x) => x.focus !== 'gentle' && x.level <= level && x.level >= level - 1 && (!x.kit || p.equipment.includes(x.kit)));
  const n = Math.floor(Date.parse(`${day}T12:00:00Z`) / 86_400_000);
  return fits[n % fits.length]!;
}
/** Easy movement for a rest day, leaning toward whatever worked hardest the day before. */
export function restRoutine(d: Pick<Data, 'profile' | 'workouts' | 'programs' | 'find'>, day: Day): string {
  const before = addDays(day, -1); const plan = d.programs.find((p) => p.status === 'active');
  const did = d.workouts.filter((w) => w.day === before && w.endedAt).flatMap((w) => w.exercises.map((x) => d.find(x.ex)));
  const exs = did.length ? did : plan ? sessionsOn(plan, before).flatMap((s) => s.session.slots.map((x) => d.find(x.ex))) : [];
  const share = lowerShare(exs);
  const order = !exs.length ? ['full-body', 'back-ease', 'hips-hamstrings', 'wake-up'] : share >= 0.6 ? ['hips-hamstrings', 'full-body'] : share <= 0.25 ? ['after-upper', 'full-body'] : ['full-body', 'back-ease', 'hips-hamstrings'];
  const ok = order.filter((x) => allowed(x, d.profile.avoid)); const list = ok.length ? ok : ['wake-up'];
  return exs.length && (share >= 0.6 || share <= 0.25) ? list[0]! : list[weekdayIndex(day) % list.length]!;
}

/** Everything worth doing on a day, in order. Every day has a main thing, and rest days have an easy one. */
export function dayTasks(d: Data, day: Day, today: Day): DayTask[] {
  const p = d.profile; const out: DayTask[] = []; const plan = d.programs.find((x) => x.status === 'active');
  const workouts = d.workouts.filter((w) => w.day === day && w.endedAt); const acts = d.activities.filter((a) => a.day === day); const wells = d.wellness.filter((w) => w.day === day);
  const moved = wells.some((w) => w.kind === 'stretch' || w.kind === 'mobility') || workouts.some((w) => w.kind === 'mobility');
  const planned = plan ? sessionsOn(plan, day) : [];
  if (day <= today) out.push({ id: 'checkin', kind: 'checkin', title: 'Check in', note: 'How you slept and how you feel', minutes: 1, done: d.checkins.some((c) => c.day === day) });

  const used = new Set<string>();
  for (const { session, from } of planned) {
    const w = workouts.find((x) => x.sessionId === session.id && x.programId === plan!.id); if (w) used.add(w.id);
    out.push({ id: `session-${session.id}`, kind: 'session', title: session.name, note: session.focus, minutes: session.minutes, main: true, done: !!w, session, from, ...(w ? { ref: w.id } : {}), ...(session.slots[0] ? { ex: session.slots[0].ex } : {}) });
  }
  const other = workouts.filter((w) => !used.has(w.id));
  if (!planned.length) {
    const trainDay = !plan && p.days.includes(weekdayIndex(day));
    if (trainDay || (!plan && other.some((w) => w.kind !== 'mobility'))) {
      const f = followFor(d, day); const w = other.find((x) => x.kind !== 'mobility');
      out.push({ id: 'follow', kind: 'follow', title: w ? w.name : f.name, note: w ? 'Logged today' : f.blurb, minutes: Math.max(1, Math.round(beatSeconds(timeline(f, d.find)) / 60)), main: true, done: !!w, ref: w ? w.id : f.id, ex: w ? w.exercises[0]?.ex ?? f.moves[0]! : f.face ?? f.moves[0]! });
    } else {
      const r = routineById(restRoutine(d, day))!;
      out.push({ id: 'routine', kind: 'routine', title: r.name, note: 'Easy movement for a rest day', minutes: Math.round(routineSeconds(r) / 60), main: true, done: moved || other.length > 0, ref: r.id, ex: r.steps[0]!.ex });
      out.push({ id: 'walk', kind: 'walk', title: 'A walk', note: 'Any pace, indoors or out', minutes: 20, done: acts.length > 0, ex: 'walk' });
    }
  } else if (p.activity === 'low') out.push({ id: 'walk', kind: 'walk', title: 'A short walk', note: 'Breaks up a day of sitting', minutes: 10, done: acts.length > 0, ex: 'walk' });

  if (day <= today) {
    const t = dailyTargets(p, d.settings, Number(day.slice(0, 4)));
    if (p.goals.some((g) => ['muscle', 'strength', 'performance', 'eating'].includes(g))) {
      const got = totals(d.foodLogs.filter((l) => l.day === day)).protein ?? 0;
      out.push({ id: 'protein', kind: 'protein', title: 'Enough protein', note: `${Math.round(got)} of ${Math.round(t.protein)} g logged`, done: got >= t.protein * 0.9, share: Math.min(1, got / t.protein) });
    }
    const ml = d.water.filter((w) => w.day === day).reduce((n, w) => n + w.ml, 0);
    out.push({ id: 'water', kind: 'water', title: 'Drink water', note: '', done: ml >= t.water * 0.95, share: Math.min(1, ml / t.water) });
  }
  if (planned.length || out.some((x) => x.kind === 'follow')) {
    const exs = planned.flatMap((s) => s.session.slots.map((x) => d.find(x.ex))); const share = lowerShare(exs);
    const id = [exs.length && share <= 0.25 ? 'after-upper' : 'hips-hamstrings', 'wind-down', 'wake-up'].find((x) => allowed(x, p.avoid))!; const r = routineById(id)!;
    out.push({ id: 'evening', kind: 'routine', title: r.name, note: 'Stretch this evening, or straight after training', minutes: Math.round(routineSeconds(r) / 60), done: moved, ref: r.id, ex: r.steps[0]!.ex });
  } else out.push({ id: 'breathe', kind: 'breathe', title: 'Slow breathing', note: 'Before bed, to switch off', minutes: 4, done: wells.some((w) => w.kind === 'breathing'), ref: 'longer-exhale', ex: 'seated-breathing' });
  return out;
}

/** A list of exercises as timed parts, for a warm-up or cool-down the figure does with you. */
export const slotBeats = (slots: readonly Pick<Slot, 'ex' | 'target'>[], kind: 'warm' | 'cool', find: (id: string) => Exercise | undefined = exerciseById): Beat[] => slots.flatMap((s, i): Beat[] => {
  const sides = !!find(s.ex)?.unilateral; const sec = Math.max(20, Math.min(kind === 'warm' ? 60 : 120, s.target.sec ?? Math.round((s.target.reps?.[1] ?? 10) * 3 * (sides ? 1.6 : 1))));
  return [{ kind: 'rest', ex: s.ex, sec: i ? 5 : 8, sides }, { kind, ex: s.ex, sec, sides }];
});
