import { GOAL_INFO, HURDLE_INFO, MUSCLE_GROUPS, type Equipment, type Goal, type Hurdle, type Joint, type Like, type Muscle, type MuscleGroup } from '../model/enums.ts';
import type { Profile, Program, ProgramSession, Slot, Target } from '../model/records.ts';
import { newId } from '../model/ids.ts';
import { addDays, startOfWeek, WEEKDAYS, type Day } from '../model/dates.ts';
import { canDo, EXERCISES, levelFor, type Exercise, type Pattern } from '../exercises/index.ts';

export interface Prefs { favourites?: ReadonlySet<string>; hidden?: ReadonlySet<string>; known?: ReadonlySet<string> }
export interface PlanInput {
  goal: Goal; experience: Profile['experience']; days: number[]; minutes: number; equipment: readonly Equipment[]; avoid: readonly Joint[];
  startDay: Day; weeks?: number; prefs?: Prefs; library?: readonly Exercise[]; seed?: number; age?: number;
  /** Muscle groups to give extra attention. */
  focus?: readonly MuscleGroup[];
  likes?: readonly Like[]; hurdle?: Hurdle;
  /** Sessions a week over the last month. */
  lately?: number;
  /** What someone can do today: push-ups and squats in one go, minutes of steady movement. */
  able?: Profile['able'];
  /** Keep it gentle: no sprints, jumps or sets near the limit. */
  careful?: boolean;
}
export const PATTERNS_FOR: Record<MuscleGroup, Pattern[]> = {
  chest: ['press', 'incline-press', 'fly'], back: ['row', 'pulldown', 'lat-isolation'], shoulders: ['overhead-press', 'side-delt', 'rear-delt'], arms: ['curl', 'triceps', 'forearm'],
  legs: ['squat', 'lunge', 'knee-flexion', 'knee-extension', 'calf'], glutes: ['hinge', 'bridge', 'hip-abduction'], core: ['core-stability', 'core-flexion', 'core-rotation'],
};

type Want = { p: readonly Pattern[]; role: 1 | 2 | 3 };
const w = (role: 1 | 2 | 3, ...p: Pattern[]): Want => ({ p, role });

type Blueprint = { name: string; focus: string; kind: 'lift' | 'easy' | 'intervals' | 'mobility' | 'circuit'; slots: Want[] };
const B: Record<string, Blueprint> = {
  fullA: { name: 'Full body A', focus: 'Squat, push and pull', kind: 'lift', slots: [w(1, 'squat'), w(1, 'press'), w(1, 'row'), w(2, 'bridge', 'hinge'), w(3, 'side-delt'), w(3, 'core-stability'), w(3, 'curl')] },
  fullB: { name: 'Full body B', focus: 'Hinge, press and vertical pull', kind: 'lift', slots: [w(1, 'hinge'), w(1, 'overhead-press'), w(1, 'pulldown'), w(2, 'lunge'), w(3, 'triceps'), w(3, 'core-rotation', 'core-flexion'), w(3, 'calf')] },
  fullC: { name: 'Full body C', focus: 'Single-leg strength and balance', kind: 'lift', slots: [w(1, 'lunge', 'squat'), w(1, 'incline-press', 'press'), w(1, 'row', 'pulldown'), w(2, 'hinge', 'bridge'), w(3, 'rear-delt'), w(2, 'carry', 'core-stability'), w(3, 'curl')] },
  upperA: { name: 'Upper body A', focus: 'Horizontal push and pull', kind: 'lift', slots: [w(1, 'press'), w(1, 'row'), w(2, 'overhead-press'), w(2, 'pulldown'), w(3, 'side-delt'), w(3, 'curl'), w(3, 'triceps')] },
  upperB: { name: 'Upper body B', focus: 'Vertical push and pull', kind: 'lift', slots: [w(1, 'pulldown'), w(1, 'incline-press', 'overhead-press'), w(2, 'row'), w(2, 'dip', 'press'), w(3, 'rear-delt'), w(3, 'triceps'), w(3, 'curl')] },
  lowerA: { name: 'Lower body A', focus: 'Squat focus', kind: 'lift', slots: [w(1, 'squat'), w(1, 'hinge'), w(2, 'lunge'), w(3, 'knee-flexion', 'bridge'), w(3, 'calf'), w(3, 'core-stability')] },
  lowerB: { name: 'Lower body B', focus: 'Hinge focus', kind: 'lift', slots: [w(1, 'hinge'), w(1, 'lunge', 'squat'), w(2, 'bridge'), w(3, 'knee-extension', 'squat'), w(3, 'calf'), w(3, 'core-flexion', 'core-rotation')] },
  push: { name: 'Push', focus: 'Chest, shoulders and triceps', kind: 'lift', slots: [w(1, 'press'), w(1, 'overhead-press'), w(2, 'incline-press', 'dip', 'press'), w(3, 'side-delt'), w(3, 'triceps'), w(3, 'fly')] },
  pull: { name: 'Pull', focus: 'Back and biceps', kind: 'lift', slots: [w(1, 'pulldown'), w(1, 'row'), w(2, 'row', 'lat-isolation'), w(3, 'rear-delt'), w(3, 'curl'), w(3, 'shrug', 'forearm')] },
  legs: { name: 'Legs', focus: 'Quads, glutes and hamstrings', kind: 'lift', slots: [w(1, 'squat'), w(1, 'hinge'), w(2, 'lunge', 'bridge'), w(3, 'knee-flexion', 'knee-extension'), w(3, 'calf'), w(3, 'core-stability', 'core-flexion')] },
  power: { name: 'Power and strength', focus: 'Fast first, then strong', kind: 'lift', slots: [w(1, 'power'), w(1, 'squat', 'hinge'), w(1, 'press', 'overhead-press'), w(1, 'pulldown', 'row'), w(2, 'lunge'), w(3, 'core-rotation', 'core-stability')] },
  easy: { name: 'Easy cardio', focus: 'Conversational pace', kind: 'easy', slots: [] },
  long: { name: 'Longer easy session', focus: 'Build your base', kind: 'easy', slots: [] },
  intervals: { name: 'Intervals', focus: 'Short hard efforts, full recovery', kind: 'intervals', slots: [] },
  circuit: { name: 'Conditioning circuit', focus: 'Heart rate up, whole body', kind: 'circuit', slots: [] },
  mobility: { name: 'Mobility', focus: 'Range and control', kind: 'mobility', slots: [] },
};

const layout = (goal: Goal, n: number, exp: Profile['experience']): (keyof typeof B)[] => {
  const k = Math.min(Math.max(n, 1), 7);
  if (goal === 'endurance') return ([['easy'], ['fullA', 'long'], ['easy', 'fullA', 'long'], ['easy', 'fullA', 'intervals', 'long'], ['easy', 'fullA', 'intervals', 'fullB', 'long'], ['easy', 'fullA', 'intervals', 'easy', 'fullB', 'long'], ['easy', 'fullA', 'intervals', 'easy', 'fullB', 'long', 'mobility']] as const)[k - 1]!.slice();
  if (goal === 'mobility') return ([['mobility'], ['mobility', 'fullA'], ['mobility', 'fullA', 'mobility'], ['mobility', 'fullA', 'mobility', 'fullB'], ['mobility', 'fullA', 'mobility', 'fullB', 'mobility'], ['mobility', 'fullA', 'mobility', 'fullB', 'easy', 'mobility'], ['mobility', 'fullA', 'mobility', 'fullB', 'easy', 'mobility', 'mobility']] as const)[k - 1]!.slice();
  if (goal === 'performance') return ([['power'], ['power', 'intervals'], ['power', 'fullB', 'intervals'], ['power', 'upperA', 'intervals', 'lowerB'], ['power', 'upperA', 'intervals', 'lowerB', 'easy'], ['power', 'upperA', 'intervals', 'lowerB', 'upperB', 'easy'], ['power', 'upperA', 'intervals', 'lowerB', 'upperB', 'easy', 'mobility']] as const)[k - 1]!.slice();
  if (goal === 'active' || goal === 'eating' || goal === 'recovery') return ([['fullA'], ['fullA', 'fullB'], ['fullA', 'easy', 'fullB'], ['fullA', 'easy', 'fullB', 'mobility'], ['fullA', 'easy', 'fullB', 'circuit', 'mobility'], ['fullA', 'easy', 'fullB', 'mobility', 'circuit', 'easy'], ['fullA', 'easy', 'fullB', 'mobility', 'circuit', 'easy', 'mobility']] as const)[k - 1]!.slice();
  const base = ([['fullA'], ['fullA', 'fullB'], exp === 'beginner' ? ['fullA', 'fullB', 'fullC'] : ['upperA', 'lowerA', 'fullC'], ['upperA', 'lowerA', 'upperB', 'lowerB'],
    exp === 'beginner' ? ['fullA', 'fullB', 'easy', 'fullC', 'mobility'] : ['upperA', 'lowerA', 'push', 'pull', 'legs'],
    exp === 'beginner' ? ['fullA', 'easy', 'fullB', 'mobility', 'fullC', 'easy'] : ['push', 'pull', 'legs', 'upperA', 'lowerB', 'easy'],
    exp === 'beginner' ? ['fullA', 'easy', 'fullB', 'mobility', 'fullC', 'easy', 'mobility'] : ['push', 'pull', 'legs', 'mobility', 'upperA', 'lowerB', 'easy']] as (keyof typeof B)[][])[k - 1]!;
  return base.slice();
};

/** Sets, reps, effort and rest by goal and by how big the movement is. */
export function schemeFor(goal: Goal, role: 1 | 2 | 3, exp: Profile['experience'], ex: Exercise, age?: number): Target {
  const young = age !== undefined && age < 18;
  const table: Record<string, [Target, Target, Target]> = {
    strength: [{ sets: 4, reps: [4, 6], rir: 2, rest: 180 }, { sets: 3, reps: [6, 10], rir: 2, rest: 120 }, { sets: 3, reps: [10, 15], rir: 2, rest: 75 }],
    muscle: [{ sets: 3, reps: [6, 10], rir: 2, rest: 150 }, { sets: 3, reps: [8, 12], rir: 2, rest: 90 }, { sets: 3, reps: [10, 15], rir: 1, rest: 60 }],
    performance: [{ sets: 4, reps: [4, 6], rir: 2, rest: 150 }, { sets: 3, reps: [6, 10], rir: 2, rest: 90 }, { sets: 2, reps: [10, 15], rir: 2, rest: 60 }],
    endurance: [{ sets: 3, reps: [8, 12], rir: 3, rest: 90 }, { sets: 2, reps: [12, 15], rir: 3, rest: 60 }, { sets: 2, reps: [12, 20], rir: 3, rest: 45 }],
    other: [{ sets: 3, reps: [8, 12], rir: 3, rest: 90 }, { sets: 2, reps: [10, 15], rir: 3, rest: 60 }, { sets: 2, reps: [12, 15], rir: 3, rest: 45 }],
  };
  const t = { ...(table[goal] ?? table.other)![role - 1]! };
  let [lo, hi] = t.reps!;
  if (exp === 'beginner' || young) { if (lo < 6) { lo = 6; hi = 10; } t.rir = Math.max(t.rir!, 2); t.sets = Math.min(t.sets, 3); }
  if (exp === 'advanced' && role < 3 && goal !== 'endurance') t.sets += 1;
  if (ex.pattern === 'power') { if (ex.track === 'weight-reps') { lo = 3; hi = 5; t.rest = 120; } else { lo = 5; hi = 8; t.rest = 75; } t.sets = 3; t.rir = 3; }
  if (ex.track === 'reps' || ex.track === 'bodyweight') { if (hi < 10) { lo = Math.max(lo, 5); hi = Math.max(hi, 10); } if (ex.level === 1 && role > 1) { lo = 10; hi = 15; } }
  if (ex.track === 'time') return { sets: Math.min(3, t.sets), sec: ex.pattern === 'conditioning' ? 40 : exp === 'beginner' ? 25 : 40, rest: 45 };
  if (ex.track === 'weight-time') return { sets: 3, sec: exp === 'beginner' ? 30 : 40, rest: 75 };
  if (ex.track === 'distance-time') return { sets: 1, sec: 1200, rest: 0 };
  return { ...t, reps: [lo, hi] };
}

/** Rough minutes for a slot, counting rest and moving between stations. */
export const slotMinutes = (s: Pick<Slot, 'target' | 'group'>, uni = false): number => {
  const t = s.target;
  const work = t.sec ?? (t.reps ? ((t.reps[0] + t.reps[1]) / 2) * 3.4 * (uni ? 1.8 : 1) : 40);
  const rest = s.group ? (t.rest ?? 60) * 0.55 : t.rest ?? 60;
  return (t.sets * (work + rest) + (t.warmups ?? 0) * 60 + 40) / 60;
};

const hash = (s: string, seed: number) => { let h = 2166136261 ^ seed; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return ((h >>> 0) % 1000) / 1000; };

export interface PickContext {
  have: ReadonlySet<Equipment>; level: 1 | 2 | 3; avoid: readonly Joint[]; goal: Goal; seed: number; prefs: Prefs; library: readonly Exercise[]; focus?: readonly Muscle[];
  likes?: readonly Like[]; able?: Profile['able']; /** Avoids repeating an exercise in the same week even harder. */ varied?: boolean;
}
const PUSHES: readonly Pattern[] = ['press', 'incline-press', 'overhead-press', 'dip'];
const SQUATS: readonly Pattern[] = ['squat', 'lunge'];
const own = (e: Exercise) => e.load === 'body' && !e.needs.length;
const counted = (e: Exercise) => e.track === 'reps' || e.track === 'bodyweight';
/** Body-weight moves that would be far too hard or too easy for what someone said they can do. */
const suits = (e: Exercise, able: Profile['able'] | undefined): number => {
  if (!able || !own(e) || !counted(e)) return 0;
  if (PUSHES.includes(e.pattern) && able.push !== undefined) {
    if (e.id === 'wall-push-up') return able.push < 1 ? 6 : able.push < 5 ? 0 : -8;
    if (e.id === 'knee-push-up') return able.push < 1 ? 1 : able.push < 8 ? 6 : -6;
    if (e.level === 1) return able.push < 8 ? -8 : 2;
    return e.level === 3 ? (able.push >= 45 ? 2 : -12) : able.push >= 25 ? 5 : able.push >= 15 ? 0 : -10;
  }
  if (SQUATS.includes(e.pattern) && able.squat !== undefined) return e.level === 3 ? (able.squat >= 60 ? 2 : -12) : e.level === 2 ? (able.squat >= 35 ? 3 : -4) : 0;
  return 0;
};
/** Reps that match a known best: about half to three quarters of what someone can do in one go. */
export const fitted = (e: Exercise, t: Target, able: Profile['able'] | undefined): Target => {
  if (!able || !own(e) || !counted(e) || !t.reps) return t;
  const best = e.id === 'push-up' ? able.push : e.id === 'knee-push-up' && able.push !== undefined ? Math.max(6, able.push * 2.2) : e.id === 'bodyweight-squat' ? able.squat : e.pattern === 'lunge' && e.level === 1 && able.squat !== undefined ? able.squat * 0.5 : undefined;
  if (best === undefined) return t;
  const lo = Math.max(e.pattern === 'lunge' ? 5 : 4, Math.min(20, Math.round(best * 0.5)));
  return { ...t, reps: [lo, Math.max(lo + 2, Math.min(25, Math.round(best * 0.75)))] };
};

/** For someone who has to take care: no very heavy sets, and every set stops well before the limit. */
export const spared = (e: Exercise, t: Target): Target => ({ ...t, ...(t.reps && t.reps[0] < 8 && !own(e) ? { reps: [8, 12] as [number, number] } : {}), rir: Math.max(3, t.rir ?? 3), sets: Math.min(3, t.sets) });

/** The best exercise for a job, given kit, level, limits and taste. */
export function pickExercise(want: Want, ctx: PickContext, used: ReadonlySet<string>, elsewhere: ReadonlySet<string> = new Set()): Exercise | undefined {
  let best: Exercise | undefined;
  let top = -Infinity;
  for (const e of ctx.library) {
    const pi = want.p.indexOf(e.pattern);
    if (pi < 0 || used.has(e.id) || ctx.prefs.hidden?.has(e.id) || e.level > ctx.level + (e.level === 2 && own(e) && suits(e, ctx.able) >= 3 ? 1 : 0) || !canDo(e.needs, ctx.have)) continue;
    if (e.stress.some((j) => ctx.avoid.includes(j))) continue;
    if (e.pattern === 'cardio' || e.track === 'distance-time') continue;
    const fit = suits(e, ctx.able); if (fit <= -8 && want.role === 3) continue;
    let s = -pi * 2.5 + fit;
    if (e.staple) s += 4;
    s += e.tier === want.role ? 3 : -Math.abs(e.tier - want.role) * 1.5;
    if (ctx.prefs.favourites?.has(e.id)) s += 5;
    if (ctx.prefs.known?.has(e.id)) s += 1;
    const loadable = e.track === 'weight-reps' || e.track === 'bodyweight' || e.track === 'weight-time';
    if (loadable && want.role < 3) s += ctx.goal === 'strength' || ctx.goal === 'muscle' || ctx.goal === 'performance' ? 3 : 1.5;
    if (want.role === 1 && ctx.goal === 'strength' && e.load === 'bar') s += 2.5;
    if (want.role === 1 && ctx.level === 1 && e.load === 'bar') s -= 1;
    if (want.role === 1 && e.level === ctx.level) s += 1.2;
    if (e.level === 1 && ctx.level === 3 && want.role < 3) s -= 1.5;
    if (ctx.level > 1 && e.pattern.startsWith('core')) s += e.level === 2 ? 2 : 0;
    if (ctx.likes?.includes('weights') && (e.load === 'dumbbell' || e.load === 'kettlebell' || (e.load === 'bar' && ctx.level > 1))) s += 1.6;
    if (ctx.likes?.includes('machines') && e.load === 'stack') s += 2;
    if (ctx.likes?.includes('bodyweight') && e.load === 'body') s += 2.6;
    if (elsewhere.has(e.id)) s -= (want.role === 1 ? 1 : 3.5) * (ctx.varied ? 2.5 : 1);
    if (ctx.focus?.some((m) => e.primary.includes(m))) s += 1.5;
    s += hash(e.id, ctx.seed) * 2;
    if (s > top) { top = s; best = e; }
  }
  return best;
}

const cardioFor = (have: ReadonlySet<Equipment>, avoid: readonly Joint[], seed: number, intervals: boolean, library: readonly Exercise[]) => {
  const all = library.filter((e) => e.pattern === 'cardio' && canDo(e.needs, have) && !e.stress.some((j) => avoid.includes(j)) && (intervals ? e.track === 'time' : e.track === 'distance-time'));
  return all.sort((a, b) => hash(b.id, seed) + (b.staple ? 0.3 : 0) - hash(a.id, seed) - (a.staple ? 0.3 : 0))[0];
};

const slot = (ex: Exercise, target: Target, why?: string, group?: string): Slot => ({ id: newId(), ex: ex.id, target, ...(why ? { why } : {}), ...(group ? { group } : {}) });
const gentle = (e: Exercise, sets = 1): Target => (e.track === 'time' ? { sets, sec: 40, rest: 10 } : { sets, reps: [8, 10], rest: 15 });
const article = (e: Exercise) => (e.unilateral ? 'one side at a time' : 'both sides together');

const WHY_ROLE: Record<string, (e: Exercise) => string> = {
  squat: () => 'Your main leg builder. Trains quads and glutes through a long range.', hinge: () => 'Builds hamstrings, glutes and back, the muscles behind lifting anything off the floor.',
  lunge: () => 'Evens out left and right and builds balance.', press: () => 'Your main chest and triceps press.', 'incline-press': () => 'Shifts the press toward your upper chest and shoulders.',
  'overhead-press': () => 'Builds shoulders and teaches your trunk to brace.', row: () => 'Balances your pressing and builds your upper back.', pulldown: () => 'Trains your lats through a full reach.',
  bridge: () => 'Glute strength with very little strain on your back.', power: () => 'Placed first while you are fresh, because speed fades fast.', carry: () => 'Grip, posture and core in one simple job.',
};
const whyFor = (e: Exercise) => (WHY_ROLE[e.pattern]?.(e) ?? `Direct work for ${e.primary.slice(0, 2).map((m) => m.replace('-', ' ')).join(' and ')}, ${article(e)}.`);

const UPPER_DAYS: ReadonlySet<string> = new Set(['Upper body A', 'Upper body B', 'Push', 'Pull']);
const LOWER_DAYS: ReadonlySet<string> = new Set(['Lower body A', 'Lower body B', 'Legs']);
const buildLift = (b: Blueprint, input: PlanInput, ctx: PickContext, elsewhere: Set<string>): Slot[] => {
  const out: Slot[] = [];
  const used = new Set<string>();
  const finisher = !input.careful && !!input.likes?.includes('cardio') && input.minutes >= 30; const ends = !!input.likes?.includes('stretching');
  let minutes = 6 + (finisher ? 5 : 0) + (ends ? 2 : 0); // warm-up, and whatever comes last
  const beginner = input.experience === 'beginner';
  // Areas someone asked for go ahead of the other small exercises, and get one of their own if the day has none.
  const asked = (input.focus ?? []).filter((g) => (g === 'legs' || g === 'glutes' ? !UPPER_DAYS.has(b.name) : g === 'core' || !LOWER_DAYS.has(b.name)));
  const forFocus = (x: Want) => asked.some((g) => x.p.some((p) => PATTERNS_FOR[g].includes(p)));
  const small = b.slots.filter((x) => x.role === 3); const extra = asked.filter((g) => !small.some((x) => x.p.some((p) => PATTERNS_FOR[g].includes(p)))).map((g) => w(3, ...[...PATTERNS_FOR[g]].reverse()));
  const wants = [...b.slots.filter((x) => x.role < 3), ...small.filter(forFocus), ...extra, ...small.filter((x) => !forFocus(x))];
  for (const want of wants) {
    const ex = pickExercise(want, ctx, used, elsewhere) ?? pickExercise({ ...want, p: [...want.p, ...fallback(want.p)] }, ctx, used, elsewhere);
    if (!ex) continue;
    const plain = fitted(ex, schemeFor(input.goal, want.role, input.experience, ex, input.age), input.able); const target = input.careful ? spared(ex, plain) : plain;
    const chosen = want.role === 3 && forFocus(want); if (chosen && target.sets < 4) target.sets++;
    if (want.role === 1 && out.length === 0 && ex.track === 'weight-reps') target.warmups = beginner ? 1 : 2;
    let cost = slotMinutes({ target }, ex.unilateral);
    if (minutes + cost > input.minutes + 3) {
      if (out.length >= 3 && want.role === 3) { target.sets = Math.max(2, target.sets - 1); cost = slotMinutes({ target }, ex.unilateral); if (minutes + cost > input.minutes + 3) continue; }
      else if (out.length >= 3) continue;
      else { target.sets = 2; target.rest = Math.min(target.rest ?? 60, 75); cost = slotMinutes({ target }, ex.unilateral); }
    }
    minutes += cost;
    used.add(ex.id);
    elsewhere.add(ex.id);
    out.push(slot(ex, target, chosen ? `${whyFor(ex)} It gets an extra set because you asked for this area.` : whyFor(ex)));
  }
  const last = out.length && finisher ? pickMany(['conditioning'], 1, ctx, 3, elsewhere)[0] : undefined;
  if (last) elsewhere.add(last.id);
  if (last) out.push(slot(last, last.track === 'time' ? { sets: 4, sec: 30, rest: 30 } : { sets: 4, reps: [10, 12], rir: 3, rest: 30 }, 'A short finisher, because you like getting out of breath.'));
  if (ends) out.push(...pickMany(['stretch'], 2, ctx, 3, elsewhere).map((x) => { elsewhere.add(x.id); return slot(x, gentle(x), 'You like stretching, so the session ends with some.'); }));
  return input.hurdle === 'time' ? pairAccessories(out, (id) => ctx.library.find((e) => e.id === id)) : out;
};

/** What to train instead when the kit for a pattern is missing. */
const fallback = (p: readonly Pattern[]): Pattern[] => {
  const map: Partial<Record<Pattern, Pattern[]>> = {
    row: ['rear-delt', 'shoulder-health', 'core-stability'], pulldown: ['row', 'rear-delt', 'shoulder-health', 'core-stability'], hinge: ['bridge', 'knee-flexion'], 'side-delt': ['rear-delt', 'overhead-press'],
    curl: ['pulldown', 'core-flexion'], triceps: ['press', 'dip'], 'knee-extension': ['squat', 'lunge'], 'knee-flexion': ['bridge'], 'rear-delt': ['shoulder-health', 'core-stability'], 'incline-press': ['press'], carry: ['core-stability'], calf: ['conditioning'], 'overhead-press': ['press'],
  };
  return p.flatMap((x) => map[x] ?? []);
};

const pickMany = (patterns: Pattern[], n: number, ctx: PickContext, role: 1 | 2 | 3 = 3, elsewhere?: ReadonlySet<string>): Exercise[] => {
  const used = new Set<string>();
  const out: Exercise[] = [];
  for (let i = 0; i < n; i++) {
    const e = pickExercise({ p: [patterns[i % patterns.length]!], role }, ctx, used, elsewhere) ?? pickExercise({ p: patterns, role }, ctx, used, elsewhere);
    if (!e) break;
    used.add(e.id); out.push(e);
  }
  return out;
};

const buildOther = (b: Blueprint, input: PlanInput, ctx: PickContext): Slot[] => {
  const min = input.minutes;
  if (b.kind === 'easy') {
    const steady = input.able?.steady; const calm = input.careful || (steady !== undefined && steady < 20);
    const e = (calm ? undefined : cardioFor(ctx.have, input.avoid, ctx.seed, false, ctx.library)) ?? ctx.library.find((x) => x.id === 'walk')!;
    const top = Math.min(input.experience === 'beginner' ? 35 : 75, steady === undefined ? 75 : Math.max(10, steady));
    const sec = Math.round((Math.max(steady !== undefined && steady < 15 ? 10 : 15, Math.min(min - 5, top)) * 60) / 300) * 300;
    return [slot(e, { sets: 1, sec, rest: 0 }, 'Easy minutes build the engine that everything else runs on. Keep it light enough to talk.'), ...pickMany(['stretch'], 2, ctx).map((x) => slot(x, gentle(x, x.unilateral ? 2 : 1), 'Two easy stretches while you are warm.'))];
  }
  if (b.kind === 'intervals') {
    const e = (input.experience !== 'beginner' || input.avoid.length === 0 ? cardioFor(ctx.have, input.avoid, ctx.seed, true, ctx.library.filter((x) => x.level <= Math.max(2, ctx.level))) : undefined);
    const rounds = Math.max(4, Math.min(8, Math.round((min - 14) / 3)));
    if (e) return [slot(e, { sets: rounds, sec: 30, rest: 90 }, 'Short hard efforts lift your top end. The long rests are what let each one stay fast.'), ...pickMany(['mobility'], 2, ctx).map((x) => slot(x, gentle(x), 'Settle your breathing and loosen up.'))];
    return buildOther(B.circuit!, input, ctx);
  }
  if (b.kind === 'circuit') {
    const list = pickMany(['conditioning', 'squat', 'press', 'conditioning', 'core-stability'], 5, { ...ctx, library: ctx.library.filter((e) => e.track !== 'weight-reps' || e.load === 'dumbbell' || e.load === 'kettlebell') }, 2);
    const rounds = Math.max(2, Math.min(5, Math.round((min - 10) / 5.5)));
    return list.map((e) => slot(e, e.track === 'reps' || e.track === 'bodyweight' || e.track === 'weight-reps' ? { sets: rounds, reps: [10, 12], rir: 3, rest: 20 } : { sets: rounds, sec: 30, rest: 20 }, 'Part of a circuit: one set of each, a short breather, then round again.', 'A'));
  }
  const n = Math.max(5, Math.min(12, Math.round((min - 3) / 2.2)));
  const list = [...pickMany(['mobility'], Math.ceil(n * 0.55), ctx), ...pickMany(['stretch'], Math.floor(n * 0.45), ctx)];
  return list.map((e) => slot(e, gentle(e, e.track !== 'time' || e.unilateral ? 2 : 1), e.pattern === 'mobility' ? 'Moves the joint through its range under control.' : `Eases ${e.primary.slice(0, 2).map((m) => m.replace('-', ' ')).join(' and ')}.`));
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

/** Spreads hard sessions out over the chosen weekdays. */
const byWeekday = (days: number[], n: number): number[] => [...new Set(days)].sort((a, b) => a - b).slice(0, n);

export const phaseFor = (weeks: number, exp: Profile['experience'], ease = false): Program['phases'] => {
  const every = exp === 'beginner' ? 6 : 4;
  return Array.from({ length: weeks }, (_, i) => {
    const week = i + 1;
    if (week % every === 0) return { week, label: 'Lighter week', sets: -1, rir: 4, note: 'Fewer sets and easier weights. This is where the last few weeks turn into progress.' };
    const inBlock = (i % every) + 1;
    if (ease && week <= 2) return { week, label: 'Ease in', sets: -1, rir: 4, note: week === 1 ? 'One set less and light weights. The aim this week is to turn up and learn the moves.' : 'Still light. Next week moves up to the full plan.' };
    if (inBlock === 1) return { week, label: week === 1 ? 'Settle in' : 'Fresh start', sets: 0, rir: exp === 'beginner' ? 3 : 2, note: week === 1 ? 'Learn the movements and find your weights. Finish every set with reps to spare.' : 'Pick up a little above where the last block began.' };
    if (inBlock === every - 1) return { week, label: 'Push', sets: exp === 'beginner' ? 0 : 1, rir: exp === 'beginner' ? 2 : 1, note: 'Your hardest week of the block. Close to your limit, never past good form.' };
    return { week, label: 'Build', sets: 0, rir: 2, note: 'Add a rep or a little weight wherever it feels solid.' };
  });
};

export function generateProgram(input: PlanInput): Program {
  const seed = input.seed ?? 1;
  const weeks = input.weeks ?? 8;
  const library = input.library ?? EXERCISES;
  const have = new Set(input.equipment);
  const focus = (input.focus ?? []).flatMap((g) => ({ chest: ['chest'], back: ['lats', 'upper-back'], shoulders: ['side-delts', 'front-delts', 'rear-delts'], arms: ['biceps', 'triceps'], legs: ['quads', 'hamstrings'], glutes: ['glutes'], core: ['abs', 'obliques'] })[g] as Muscle[]);
  const ctx: PickContext = { have, level: levelFor(input.experience), avoid: input.avoid, goal: input.goal, seed, prefs: input.prefs ?? {}, library, focus, likes: input.likes ?? [], able: input.able, varied: input.hurdle === 'bored' };
  const days = byWeekday(input.days.length ? input.days : [0, 2, 4], 7);
  const easier = input.careful || (input.able?.steady !== undefined && input.able.steady < 15);
  const keys = layout(input.goal, days.length, input.experience).map((k) => (k === 'intervals' || k === 'circuit' ? (easier ? 'easy' : k) : k === 'power' && input.careful ? 'fullA' : k));
  // Coming from little or nothing, the first two weeks are lighter.
  const ease = input.careful || input.hurdle === 'energy' || (input.lately !== undefined && input.lately < days.length / 2);
  const elsewhere = new Set<string>();
  const sessions: ProgramSession[] = keys.map((k, i) => {
    const b = B[k]!;
    const slots = b.kind === 'lift' ? buildLift(b, input, ctx, elsewhere) : buildOther(b, input, { ...ctx, seed: seed + i * 7 });
    const minutes = Math.round(slots.reduce((n, s) => n + slotMinutes(s, library.find((e) => e.id === s.ex)?.unilateral), b.kind === 'lift' ? 6 : 3) / 5) * 5;
    return { id: newId(), name: b.name, focus: b.focus, weekday: days[i]!, slots, minutes: Math.max(10, minutes) };
  });

  const lifts = keys.filter((k) => B[k]!.kind === 'lift').length;
  const names = days.map((d) => WEEKDAYS[d]!);
  const list = (a: string[]) => (a.length < 2 ? a.join('') : `${a.slice(0, -1).join(', ')} and ${a.at(-1)}`);
  const why: string[] = [
    `${days.length} ${days.length === 1 ? 'session' : 'sessions'} a week on ${list(names)}, about ${input.minutes} minutes each, because that is what you said fits.`,
    { muscle: 'Muscle grows best with steady weekly volume, so each main muscle gets worked about twice a week, mostly in sets of 6 to 15.', strength: 'Strength is a skill as much as a size. Big lifts come first, in low reps with long rests.', endurance: 'Most of your minutes are easy on purpose. Strength work keeps your legs and trunk durable.', mobility: 'Range sticks when you strengthen it, so mobility work is paired with full-range lifting.', active: 'Short, varied sessions are easier to repeat, and repeating them is what matters most.', performance: 'Power work comes first while you are fresh, then strength, then conditioning on separate days.', eating: 'Regular training makes regular eating easier. Sessions are moderate so they give you energy.', recovery: 'Moderate sessions with space between them support sleep instead of competing with it.' }[input.goal],
  ];
  if (input.careful) why.push('You asked for a gentle plan: no sprints or jumps, and every set stops well before your limit. Check with your doctor or midwife before you start.');
  if (ease && !input.careful) why.push(input.hurdle === 'energy' ? 'The first two weeks are lighter, so the plan gives you energy before it asks for any.' : 'The first two weeks are lighter, because that is a step up from what you have been doing lately.');
  if (lifts && input.focus?.length) why.push(`Your ${list(input.focus.map((g) => MUSCLE_GROUPS[g].label.toLowerCase()))} ${input.focus.length === 1 && !['arms', 'legs', 'glutes', 'shoulders'].includes(input.focus[0]!) ? 'gets' : 'get'} extra sets, as you asked.`);
  if (lifts && input.able?.push !== undefined && sessions.some((s) => s.slots.some((x) => ['push-up', 'knee-push-up', 'wall-push-up'].includes(x.ex)))) why.push(input.able.push < 1 ? 'Push-ups start with an easier version, so you build up to full ones.' : `Push-ups start at a version and number that fit the ${Math.round(input.able.push)} or so you can do today.`);
  if (input.hurdle && input.hurdle !== 'energy') why.push(HURDLE_INFO[input.hurdle].plan);
  if (lifts && input.experience === 'beginner') why.push('You practise the same movements often. That is how technique settles, and early progress is mostly technique.');
  if (input.avoid.length) why.push(`Exercises that load your ${list(input.avoid.map((j) => (j === 'lower-back' ? 'lower back' : `${j}s`)))} heavily are left out. If something still hurts, swap it and speak to a physio or doctor.`);
  const pulls = sessions.flatMap((s) => s.slots).filter((s) => ['row', 'pulldown'].includes(library.find((e) => e.id === s.ex)?.pattern ?? ''));
  if (lifts && !pulls.length) why.push('With no equipment there is no good way to train pulling. A resistance band or a pull-up bar would fill that gap.');
  why.push(input.experience === 'beginner' ? 'Every sixth week is lighter, so tiredness never piles up.' : 'Every fourth week is lighter, so tiredness never piles up.');
  if (input.age !== undefined && input.age < 18) why.push('Reps stay moderate and nothing is taken to your limit while you are still growing.');

  const start = startOfWeek(input.startDay);
  const first = days.some((d) => addDays(start, d) >= input.startDay) ? start : addDays(start, 7);
  return { name: `${GOAL_INFO[input.goal].label}: ${days.length} ${days.length === 1 ? 'day' : 'days'} a week`, goal: input.goal, startDay: first, weeks, status: 'active', sessions, phases: phaseFor(weeks, input.experience, ease), why: why.slice(0, 14), log: [], moves: {} };
}

/** 1-based week of a programme for a date, or 0 outside it. */
export const programWeek = (p: Pick<Program, 'startDay' | 'weeks'>, day: Day): number => {
  const n = Math.floor((Date.parse(`${startOfWeek(day)}T12:00:00Z`) - Date.parse(`${startOfWeek(p.startDay)}T12:00:00Z`)) / 604_800_000) + 1;
  return n >= 1 && n <= p.weeks ? n : 0;
};
export const phaseOn = (p: Program, day: Day) => p.phases.find((x) => x.week === programWeek(p, day));

/** Sessions that fall on a day, after any moves. `from` is the day it was first planned for. */
export function sessionsOn(p: Program, day: Day): { session: ProgramSession; from: Day }[] {
  if (p.status !== 'active') return [];
  const out: { session: ProgramSession; from: Day }[] = [];
  const planned = (d: Day) => (programWeek(p, d) ? p.sessions.filter((s) => addDays(startOfWeek(d), s.weekday) === d) : []);
  if (!p.moves[day]) for (const session of planned(day)) out.push({ session, from: day });
  for (const [from, to] of Object.entries(p.moves)) if (to === day) for (const session of planned(from)) out.push({ session, from });
  return out;
}

/** A programme slot with this week's phase applied. */
export const slotForWeek = (s: Slot, phase: Program['phases'][number] | undefined, tier: 1 | 2 | 3): Slot => {
  if (!phase || s.target.sec) return s;
  const sets = Math.max(1, s.target.sets + (phase.sets > 0 && tier === 3 ? 0 : phase.sets));
  return { ...s, target: { ...s.target, sets, rir: phase.sets < 0 ? Math.max(phase.rir, s.target.rir ?? 2) : Math.max(phase.rir, (s.target.rir ?? 2) - 1) } };
};
