import { EQUIPMENT_LABEL, type Equipment, type Experience, type Goal, type Joint, type Muscle, MUSCLE_GROUPS, type MuscleGroup } from '../model/enums.ts';
import { CONDITIONING } from './conditioning.ts';
import { CORE } from './core.ts';
import { LOWER } from './lower.ts';
import { MOBILITY } from './mobility.ts';
import { UPPER } from './upper.ts';
import type { Exercise, Family, LoadKind, Needs, Pattern, Track } from './types.ts';

export * from './types.ts';

const LOADED: readonly Equipment[] = ['barbell', 'dumbbell', 'kettlebell', 'cable', 'machine', 'smith', 'ez-bar', 'trap-bar', 'landmine', 'sled'];

const flat = (needs: Needs): Equipment[] => needs.flatMap((n) => (typeof n === 'string' ? [n] : [...n]));

const loadOf = (needs: Needs): LoadKind => {
  const all = flat(needs);
  if (all.some((e) => ['barbell', 'ez-bar', 'trap-bar', 'smith', 'landmine', 'sled'].includes(e))) return 'bar';
  if (all.includes('dumbbell')) return 'dumbbell';
  if (all.includes('cable') || all.includes('machine')) return 'stack';
  if (all.includes('kettlebell')) return 'kettlebell';
  return 'body';
};

const WARM: readonly Pattern[] = ['mobility', 'stretch', 'release', 'breathing'];

const goalsFor = (pattern: Pattern, tier: 1 | 2 | 3, track: Track, level: 1 | 2 | 3, needs: Needs): Goal[] => {
  if (WARM.includes(pattern)) return ['mobility', 'recovery'];
  if (pattern === 'cardio' || pattern === 'conditioning') return level === 1 ? ['endurance', 'active', 'performance'] : ['endurance', 'performance'];
  if (pattern === 'power') return ['performance', 'strength', 'endurance'];
  const out: Goal[] = ['muscle'];
  if (tier < 3 && track !== 'time') out.push('strength');
  if (level === 1) out.push('active');
  if (tier === 1 || pattern === 'carry' || pattern === 'lunge') out.push('performance');
  if (!needs.length && level === 1) out.push('endurance');
  return out;
};

const build = (families: Family[]): Exercise[] =>
  families.flatMap((f) =>
    f.items.map(([id, name, needs, level, clip, o = {}]): Exercise => {
      const track: Track = o.track ?? f.track ?? (flat(needs).some((e) => LOADED.includes(e)) ? 'weight-reps' : 'reps');
      const tier = o.tier ?? f.tier ?? 2;
      const steps = o.steps ? [o.setup ?? f.steps[0]!, ...o.steps] : o.setup ? [o.setup, ...f.steps.slice(1)] : f.steps;
      return {
        id, name, aliases: o.also ?? [], pattern: f.pattern, track, load: o.load ?? loadOf(needs), needs,
        primary: o.p ?? f.p, secondary: (o.s ?? f.s ?? []).filter((m) => !(o.p ?? f.p).includes(m)),
        level, tier, unilateral: o.uni ?? f.uni ?? false, bodyShare: o.body ?? f.body ?? 0,
        steps, mistakes: o.mistakes ?? f.mistakes, tips: o.tip ? [o.tip, ...f.tips] : f.tips,
        easier: o.easier ?? f.easier, safer: (o.safer ?? f.safer).filter((s) => s !== id),
        stress: o.stress ?? f.stress ?? [], goals: goalsFor(f.pattern, tier, track, level, needs),
        clip, ...(o.eq ? { equip: o.eq } : {}), staple: o.staple ?? false,
      };
    }),
  );

export const EXERCISES: readonly Exercise[] = build([...LOWER, ...UPPER, ...CORE, ...CONDITIONING, ...MOBILITY]);

const byId = new Map(EXERCISES.map((e) => [e.id, e]));
export const exerciseById = (id: string): Exercise | undefined => byId.get(id);

export const PATTERN_LABEL: Record<Pattern, string> = {
  squat: 'Squat', lunge: 'Lunge', hinge: 'Hinge', bridge: 'Hip thrust', 'knee-extension': 'Quads', 'knee-flexion': 'Hamstrings',
  'hip-abduction': 'Outer hip', 'hip-adduction': 'Inner thigh', calf: 'Calves and shins', press: 'Horizontal press',
  'incline-press': 'Incline press', 'overhead-press': 'Overhead press', fly: 'Chest fly', dip: 'Dip', 'side-delt': 'Side delts',
  'front-delt': 'Front delts', 'rear-delt': 'Rear delts', 'shoulder-health': 'Shoulder control', row: 'Row', pulldown: 'Vertical pull',
  'lat-isolation': 'Lats', shrug: 'Traps', curl: 'Biceps', triceps: 'Triceps', forearm: 'Forearms', 'core-flexion': 'Abs',
  'core-stability': 'Core stability', 'core-rotation': 'Core rotation', carry: 'Carry', power: 'Power', conditioning: 'Conditioning',
  cardio: 'Cardio', mobility: 'Mobility', stretch: 'Stretch', release: 'Foam rolling', breathing: 'Breathing',
};

export const LEVEL_LABEL = { 1: 'Beginner', 2: 'Intermediate', 3: 'Advanced' } as const;
export const levelFor = (e: Experience): 1 | 2 | 3 => (e === 'beginner' ? 1 : e === 'intermediate' ? 2 : 3);

export const isTraining = (e: Pick<Exercise, 'pattern'>) => !WARM.includes(e.pattern);

/** Whether everything an exercise needs is on hand. */
export const canDo = (needs: Needs, have: ReadonlySet<Equipment>): boolean =>
  needs.every((n) => (typeof n === 'string' ? have.has(n) : n.some((x) => have.has(x))));

export const needsLabel = (needs: Needs): string => {
  if (!needs.length) return 'No equipment';
  const one = (e: Equipment) => EQUIPMENT_LABEL[e];
  return needs
    .map((n) => (typeof n === 'string' ? one(n) : n.map(one).reduce((a, b, i, all) => (i === 0 ? b : `${a}${i === all.length - 1 ? ' or ' : ', '}${b.toLowerCase()}`), '')))
    .map((s, i) => (i === 0 ? s : s.charAt(0).toLowerCase() + s.slice(1)))
    .join(', ');
};

/** The full set of kit an exercise could involve, for filters. */
export const kitOf = (e: Pick<Exercise, 'needs'>): Equipment[] => flat(e.needs);

const strip = (s: string) => s.toLowerCase().normalize('NFKD').replace(/[^a-z0-9 ]+/g, ' ').replace(/\s+/g, ' ').trim();
const haystack = new WeakMap<Exercise, string>();
const textOf = (e: Exercise) => {
  let t = haystack.get(e);
  if (!t) haystack.set(e, (t = strip([e.name, ...e.aliases, PATTERN_LABEL[e.pattern], ...e.primary].join(' '))));
  return t;
};

export interface ExerciseFilter {
  text?: string;
  groups?: readonly MuscleGroup[];
  muscles?: readonly Muscle[];
  equipment?: readonly Equipment[];
  /** Only show what can be done with this kit. */
  have?: ReadonlySet<Equipment>;
  levels?: readonly (1 | 2 | 3)[];
  goals?: readonly Goal[];
  patterns?: readonly Pattern[];
}

/** Search and filter, best matches first. */
export function findExercises(list: readonly Exercise[], f: ExerciseFilter): Exercise[] {
  const words = strip(f.text ?? '').split(' ').filter(Boolean);
  const wanted = new Set<Muscle>([...(f.muscles ?? []), ...(f.groups ?? []).flatMap((g) => MUSCLE_GROUPS[g].muscles as readonly Muscle[])]);
  const scored: [number, number, Exercise][] = [];
  list.forEach((e, i) => {
    if (wanted.size && !e.primary.some((m) => wanted.has(m))) return;
    if (f.equipment?.length) {
      const kit = kitOf(e);
      if (!f.equipment.some((x) => kit.includes(x))) return;
    }
    if (f.have && !canDo(e.needs, f.have)) return;
    if (f.levels?.length && !f.levels.includes(e.level)) return;
    if (f.goals?.length && !f.goals.some((g) => e.goals.includes(g))) return;
    if (f.patterns?.length && !f.patterns.includes(e.pattern)) return;
    let score = e.staple ? 1 : 0;
    if (words.length) {
      const name = strip(e.name);
      const text = textOf(e);
      for (const w of words) {
        if (name === words.join(' ')) score += 20;
        if (name.startsWith(w)) score += 6;
        else if (name.includes(` ${w}`)) score += 4;
        else if (text.includes(w) || (w.length > 3 && w.endsWith('s') && text.includes(w.slice(0, -1)))) score += 2;
        else return;
      }
      score -= name.length / 40;
    }
    scored.push([score, i, e]);
  });
  if (words.length) scored.sort((a, b) => b[0] - a[0] || a[1] - b[1]);
  return scored.map((s) => s[2]);
}

export interface SubstituteContext {
  have?: ReadonlySet<Equipment>;
  maxLevel?: 1 | 2 | 3;
  avoid?: readonly Joint[];
  exclude?: ReadonlySet<string>;
}
export interface Substitute { exercise: Exercise; why: string }

const RELATED: Partial<Record<Pattern, readonly Pattern[]>> = {
  press: ['incline-press', 'dip', 'fly'], 'incline-press': ['press', 'overhead-press'], dip: ['press', 'triceps'], fly: ['press'],
  'overhead-press': ['incline-press', 'side-delt', 'front-delt'], 'front-delt': ['overhead-press'], pulldown: ['row', 'lat-isolation'],
  'lat-isolation': ['pulldown'], row: ['pulldown', 'rear-delt'], 'rear-delt': ['row', 'shoulder-health'], squat: ['lunge', 'knee-extension'],
  lunge: ['squat', 'bridge'], hinge: ['bridge', 'knee-flexion'], bridge: ['hinge', 'hip-abduction'], 'knee-extension': ['squat', 'lunge'],
  'knee-flexion': ['hinge', 'bridge'], 'core-flexion': ['core-stability', 'core-rotation'], 'core-stability': ['core-flexion', 'core-rotation'],
  'core-rotation': ['core-stability'], conditioning: ['cardio', 'power'], cardio: ['conditioning'], power: ['conditioning', 'hinge'], carry: ['core-stability', 'shrug'],
};

/** Stand-ins for an exercise, ranked by how closely they do the same job, each with a reason. */
export function substitutes(e: Exercise, list: readonly Exercise[], ctx: SubstituteContext = {}, limit = 6): Substitute[] {
  const related = RELATED[e.pattern] ?? [];
  const out: (Substitute & { score: number })[] = [];
  for (const x of list) {
    if (x.id === e.id || ctx.exclude?.has(x.id)) continue;
    if (ctx.have && !canDo(x.needs, ctx.have)) continue;
    if (ctx.maxLevel && x.level > ctx.maxLevel) continue;
    if (ctx.avoid?.some((j) => x.stress.includes(j))) continue;
    const same = x.pattern === e.pattern;
    if (!same && !related.includes(x.pattern)) continue;
    const shared = x.primary.filter((m) => e.primary.includes(m));
    if (!shared.length) continue;
    let score = same ? 6 : 2;
    score += (shared.length / Math.max(e.primary.length, x.primary.length)) * 4;
    if (x.track === e.track) score += 1.5;
    if (x.tier === e.tier) score += 1.5;
    if (x.unilateral === e.unilateral) score += 0.5;
    if (x.staple) score += 1.2;
    score -= Math.abs(x.level - e.level) * 0.6;
    const eased = e.stress.filter((j) => !x.stress.includes(j));
    const names = shared.slice(0, 2).map((m) => m.replace('-', ' ')).join(' and ');
    const why = [
      same ? `Same movement, ${names}` : `Also trains ${names}`,
      eased.length ? `easier on the ${eased.map((j) => (j === 'lower-back' ? 'lower back' : `${j}s`)).join(' and ')}` : x.needs.length === 0 && e.needs.length ? 'no equipment needed' : '',
    ].filter(Boolean).join(', ');
    out.push({ exercise: x, why, score });
  }
  return out.sort((a, b) => b.score - a.score).slice(0, limit).map(({ exercise, why }) => ({ exercise, why }));
}
