import type { Equipment, Goal, Joint, Muscle, MuscleGroup } from '../model/enums.ts';
import { MUSCLE_GROUPS } from '../model/enums.ts';
import type { Profile, Slot, WorkoutExercise } from '../model/records.ts';
import { newId } from '../model/ids.ts';
import { canDo, EXERCISES, exerciseById, levelFor, type Exercise, type Pattern } from '../exercises/index.ts';
import { pickExercise, schemeFor, slotMinutes, type PickContext, type Prefs } from './program.ts';
import { READY, type MuscleState } from './recovery.ts';

const LOWER: Pattern[] = ['squat', 'lunge', 'hinge', 'bridge', 'knee-extension', 'knee-flexion', 'calf', 'hip-abduction', 'hip-adduction'];
const PUSH: Pattern[] = ['press', 'incline-press', 'overhead-press', 'dip', 'fly', 'triceps', 'side-delt', 'front-delt'];

/** A short warm-up that matches what follows: one thing to raise your temperature, then the joints you are about to use. */
export function warmupFor(patterns: readonly Pattern[], avoid: readonly Joint[] = [], have: ReadonlySet<Equipment> = new Set()): Slot[] {
  const ids: [string, Slot['target']][] = [];
  const lower = patterns.some((p) => LOWER.includes(p));
  const upper = patterns.some((p) => PUSH.includes(p) || ['row', 'pulldown', 'rear-delt', 'curl'].includes(p));
  ids.push([have.has('bike') ? 'stationary-bike' : have.has('rower') && upper ? 'rowing-machine' : 'march-in-place', { sets: 1, sec: 120, rest: 0 }]);
  if (patterns.includes('hinge') || patterns.includes('core-stability')) ids.push(['cat-cow', { sets: 1, reps: [6, 8], rest: 0 }]);
  if (lower) ids.push(['leg-swing', { sets: 1, reps: [10, 12], rest: 0 }], [patterns.includes('squat') && !avoid.includes('knee') ? 'ankle-rock' : 'hip-circle', { sets: 1, reps: [8, 10], rest: 0 }]);
  if (upper) ids.push([have.has('band') ? 'band-pull-apart' : 'arm-circle', { sets: 1, reps: [12, 15], rest: 0 }]);
  if (patterns.includes('overhead-press')) ids.push(['wall-slide', { sets: 1, reps: [8, 10], rest: 0 }]);
  if (ids.length < 3) ids.push(['worlds-greatest-stretch', { sets: 1, reps: [4, 5], rest: 0 }]);
  return ids.filter(([id]) => { const e = exerciseById(id); return e && !e.stress.some((j) => avoid.includes(j)); }).slice(0, 5).map(([ex, target]) => ({ id: newId(), ex, target }));
}

/** Two to four stretches for the muscles that worked hardest, then slow breathing. */
export function cooldownFor(muscles: readonly Muscle[], avoid: readonly Joint[] = []): Slot[] {
  const pool = EXERCISES.filter((e) => e.pattern === 'stretch' && e.level === 1 && !e.stress.some((j) => avoid.includes(j)));
  const out: Exercise[] = [];
  const covered = new Set<Muscle>();
  for (const m of muscles) {
    if (covered.has(m) || out.length >= 4) continue;
    const e = pool.filter((x) => !out.includes(x)).find((x) => x.primary.includes(m) && x.staple) ?? pool.find((x) => x.primary.includes(m) && !out.includes(x));
    if (e) { out.push(e); e.primary.forEach((p) => covered.add(p)); }
  }
  if (!out.length) out.push(exerciseById('childs-pose')!);
  return [...out.map((e): Slot => ({ id: newId(), ex: e.id, target: { sets: 1, sec: e.unilateral ? 60 : 40, rest: 0 } })), { id: newId(), ex: 'seated-breathing', target: { sets: 1, sec: 60, rest: 0 } }];
}

export interface QuickInput {
  profile: Pick<Profile, 'experience' | 'equipment' | 'avoid' | 'minutes'>; goal: Goal; minutes?: number; groups?: readonly MuscleGroup[]; recovery?: Record<Muscle, MuscleState>;
  prefs?: Prefs; library?: readonly Exercise[]; seed?: number; equipment?: readonly Equipment[]; age?: number;
}
const PATTERNS_FOR: Record<MuscleGroup, Pattern[]> = {
  chest: ['press', 'incline-press', 'fly'], back: ['row', 'pulldown', 'lat-isolation'], shoulders: ['overhead-press', 'side-delt', 'rear-delt'], arms: ['curl', 'triceps', 'forearm'],
  legs: ['squat', 'lunge', 'knee-flexion', 'knee-extension', 'calf'], glutes: ['hinge', 'bridge', 'hip-abduction'], core: ['core-stability', 'core-flexion', 'core-rotation'],
};

/** One-off session for today, leaning toward whatever is most recovered unless told otherwise. */
export function quickSession(input: QuickInput): { name: string; slots: Slot[]; why: string } {
  const minutes = input.minutes ?? input.profile.minutes;
  const fresh = (g: MuscleGroup) => (input.recovery ? Math.min(...MUSCLE_GROUPS[g].muscles.map((m) => input.recovery![m].fresh)) : 100);
  let groups = [...(input.groups ?? [])];
  let why: string;
  if (!groups.length) {
    const all = (Object.keys(PATTERNS_FOR) as MuscleGroup[]).filter((g) => g !== 'arms');
    const ranked = all.sort((a, b) => fresh(b) - fresh(a));
    groups = ranked.filter((g) => fresh(g) >= READY).slice(0, minutes < 30 ? 3 : 5);
    if (!groups.length) groups = ranked.slice(0, 2);
    const tired = all.filter((g) => fresh(g) < READY).map((g) => MUSCLE_GROUPS[g].label.toLowerCase());
    why = tired.length ? `Built around what is recovered. Your ${tired.slice(0, 3).join(', ')} could use more time, so ${tired.length > 1 ? 'they get' : 'it gets'} a rest.` : 'Everything looks recovered, so this covers the whole body.';
  } else {
    const tired = groups.filter((g) => fresh(g) < READY).map((g) => MUSCLE_GROUPS[g].label.toLowerCase());
    why = tired.length ? `You asked for this, so here it is. Your ${tired.join(' and ')} may still be recovering; go a little lighter if the first sets feel heavy.` : 'These muscles look ready to work.';
  }
  const library = input.library ?? EXERCISES;
  const ctx: PickContext = { have: new Set(input.equipment ?? input.profile.equipment), level: levelFor(input.profile.experience), avoid: input.profile.avoid, goal: input.goal, seed: input.seed ?? Math.floor(Math.random() * 1e6), prefs: input.prefs ?? {}, library };
  const slots: Slot[] = [];
  const used = new Set<string>();
  let time = 5;
  for (let round = 0; round < 5; round++) for (const g of groups) {
    const pats = PATTERNS_FOR[g];
    const p = pats[round % pats.length]!;
    const role = (round === 0 && g !== 'core' && g !== 'arms' ? 1 : round < 2 ? 2 : 3) as 1 | 2 | 3;
    const e = pickExercise({ p: [p], role }, ctx, used) ?? pickExercise({ p: pats, role }, ctx, used);
    if (!e || slots.length >= 10) continue;
    const target = schemeFor(input.goal, role, input.profile.experience, e, input.age);
    const cost = slotMinutes({ target }, e.unilateral);
    if (time + cost > minutes + 2) { if (slots.length >= 2) continue; target.sets = 2; }
    time += cost;
    used.add(e.id);
    slots.push({ id: newId(), ex: e.id, target });
  }
  const tier = (id: string) => (library.find((e) => e.id === id)?.pattern.startsWith('core') ? 4 : library.find((e) => e.id === id)?.tier ?? 3);
  slots.sort((a, b) => tier(a.ex) - tier(b.ex));
  const names = groups.map((g) => MUSCLE_GROUPS[g].label);
  return { name: groups.length >= 5 ? 'Full body' : names.length > 1 ? `${names.slice(0, 2).join(' and ')}${names.length > 2 ? ' plus' : ''}` : names[0]!, slots, why };
}

export type AdjustKind = 'short' | 'tired' | 'hard' | 'easy';
export interface Adjustment { exercises: WorkoutExercise[]; summary: string[] }

/** Changes what is left of a session. Finished sets are never touched. */
export function adjustSession(list: readonly WorkoutExercise[], kind: AdjustKind, find: (id: string) => Exercise | undefined, opts: { minutes?: number; stepKg?: (e: Exercise) => number } = {}): Adjustment {
  const summary: string[] = [];
  const open = (x: WorkoutExercise) => x.sets.filter((s) => !s.done && s.kind !== 'warmup').length;
  const doneAny = (x: WorkoutExercise) => x.sets.some((s) => s.done);
  const dropOne = (x: WorkoutExercise): WorkoutExercise => {
    const i = x.sets.findLastIndex((s) => !s.done && s.kind !== 'warmup');
    return i < 0 ? x : { ...x, sets: x.sets.filter((_, j) => j !== i) };
  };
  const tier = (x: WorkoutExercise) => find(x.ex)?.tier ?? 3;
  let out = [...list];

  if (kind === 'short') {
    const budget = opts.minutes ?? 20;
    const mins = (xs: WorkoutExercise[]) => xs.reduce((n, x) => n + (open(x) ? slotMinutes({ target: { ...(x.target ?? { sets: 3, reps: [8, 12], rest: 90 }), sets: open(x), warmups: 0 }, group: x.group }, find(x.ex)?.unilateral) : 0), 0);
    const trimmed: string[] = [];
    for (const t of [3, 2] as const) for (let guard = 0; guard < 20 && mins(out) > budget; guard++) {
      const i = out.findLastIndex((x) => tier(x) === t && open(x) > 0);
      if (i < 0) break;
      const x = out[i]!;
      if (open(x) > 2 || (doneAny(x) && open(x) > 0)) out[i] = dropOne(x);
      else { trimmed.push(x.name); out = out.filter((_, j) => j !== i); }
    }
    for (let guard = 0; guard < 12 && mins(out) > budget; guard++) {
      const i = out.findIndex((x) => open(x) > 2);
      if (i < 0) break;
      out[i] = dropOne(out[i]!);
    }
    if (trimmed.length) summary.push(`Left out ${trimmed.join(', ')}.`);
    summary.push(`Kept your main lifts. About ${Math.max(5, Math.round(mins(out)))} minutes to go.`);
  } else if (kind === 'tired') {
    out = out.map((x) => (open(x) > 2 ? dropOne(x) : x)).map((x) => ({ ...x, sets: x.sets.map((s) => (s.done || s.kg === undefined ? s : { ...s, kg: lighter(s.kg, 0.9, find(x.ex), opts.stepKg) })) }));
    summary.push('One set less on each exercise and about 10% off the weights.', 'Turning up on a low day still counts.');
  } else if (kind === 'hard') {
    out = out.map((x) => ({ ...x, target: x.target ? { ...x.target, rir: Math.min(4, (x.target.rir ?? 2) + 1) } : x.target, sets: x.sets.map((s) => (s.done || s.kg === undefined ? s : { ...s, kg: lighter(s.kg, 0.92, find(x.ex), opts.stepKg) })) }));
    summary.push('About 8% off the remaining weights, and one more rep in reserve.', 'If one exercise is the problem, open it and choose an easier version.');
  } else {
    out = out.map((x) => {
      const e = find(x.ex);
      if (!open(x) || !e || e.tier === 3) return x;
      const model = [...x.sets].reverse().find((s) => s.kind === 'work');
      return model ? { ...x, sets: [...x.sets, { ...model, id: newId(), done: false, at: undefined, rir: undefined }] } : x;
    });
    summary.push('One more set on each of your bigger lifts.', 'If they still feel easy, add weight next time rather than more sets.');
  }
  return { exercises: out, summary };
}

const lighter = (kg: number, by: number, e: Exercise | undefined, step?: (e: Exercise) => number) => {
  const s = e && step ? step(e) : 2.5;
  const v = Math.round((kg * by) / s) * s;
  return v >= kg ? Math.max(0, kg - s) : Math.round(v * 1000) / 1000;
};

/** Pair small exercises that don't share a muscle, so one rests while the other works. */
export function pairAccessories(slots: readonly Slot[], find: (id: string) => Exercise | undefined): Slot[] {
  const out = slots.map((s) => ({ ...s }));
  let letter = 65;
  for (let i = 0; i < out.length - 1; i++) {
    const [a, b] = [find(out[i]!.ex), find(out[i + 1]!.ex)];
    if (!a || !b || out[i]!.group || out[i + 1]!.group || a.tier === 1 || b.tier === 1) continue;
    if (a.primary.some((m) => b.primary.includes(m) || b.secondary.includes(m))) continue;
    const g = String.fromCharCode(letter++);
    out[i]!.group = g; out[i + 1]!.group = g;
    i++;
  }
  return out;
}

export const canDoAll = (slots: readonly Slot[], have: ReadonlySet<Equipment>, find: (id: string) => Exercise | undefined) => slots.every((s) => { const e = find(s.ex); return !e || canDo(e.needs, have); });
