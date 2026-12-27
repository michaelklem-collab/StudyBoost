import type { Exercise } from '../exercises/index.ts';
import type { Joint } from '../model/enums.ts';
import type { FollowRecord } from '../model/records.ts';
import type { Workout } from '../model/records.ts';
import { substitutes } from '../exercises/index.ts';

/** Follow-along sessions: the app keeps time, shows each move and says what comes next. */
export type FollowFocus = 'full' | 'lower' | 'upper' | 'core' | 'cardio' | 'gentle';
export const FOLLOW_FOCUS: Record<FollowFocus, string> = { full: 'Full body', lower: 'Legs and glutes', upper: 'Upper body', core: 'Core', cardio: 'Cardio', gentle: 'Gentle' };
export interface FollowMove { ex: string; sec: number }
export interface FollowPlan {
  id: string; name: string; blurb: string; focus: FollowFocus; level: 1 | 2 | 3;
  /** Seconds of work, of rest between moves, and of rest between rounds. */
  work: number; rest: number; pause: number; rounds: number;
  warm: readonly FollowMove[]; moves: readonly string[]; cool: readonly FollowMove[];
  /** No jumping, so nothing for the neighbours downstairs to hear. */
  quiet?: boolean; kit?: 'dumbbell';
  /** The move on the poster, when the first one would look like another session's. */
  face?: string;
}
const m = (list: string): FollowMove[] => list.split(' ').map((x) => { const [ex, sec] = x.split(':'); return { ex: ex!, sec: Number(sec) }; });
const WARM = m('march-in-place:30 arm-circle:20 hip-circle:25 inchworm:30');
const WARM_FLOOR = m('march-in-place:30 cat-cow:30 hip-circle:25');
const COOL = m('standing-forward-fold:25 quad-stretch:40 childs-pose:30');
const COOL_LEGS = m('quad-stretch:40 figure-four-stretch:50 standing-forward-fold:30');
const COOL_UP = m('cross-body-shoulder-stretch:40 overhead-triceps-stretch:40 childs-pose:30');
const COOL_CORE = m('cobra-stretch:25 supine-twist:40 childs-pose:30');
export const FOLLOW: readonly FollowPlan[] = [
  { id: 'first-steps', name: 'First steps', blurb: 'Six easy moves with as much rest as work. The place to start.', focus: 'full', level: 1, work: 30, rest: 30, pause: 45, rounds: 2, quiet: true, warm: m('march-in-place:40 arm-circle:20 hip-circle:25'), moves: ['bodyweight-squat', 'wall-push-up', 'glute-bridge', 'bird-dog', 'reverse-lunge', 'dead-bug'], cool: COOL },
  { id: 'full-body-anywhere', name: 'Full body, anywhere', blurb: 'Every big muscle with nothing but floor space.', focus: 'full', level: 2, work: 40, rest: 20, pause: 60, rounds: 3, quiet: true, face: 'push-up', warm: WARM, moves: ['bodyweight-squat', 'push-up', 'reverse-lunge', 'superman', 'glute-bridge', 'plank'], cool: COOL },
  { id: 'quiet-cardio', name: 'Quiet cardio', blurb: 'Gets you breathing hard without a single jump.', focus: 'cardio', level: 1, work: 40, rest: 20, pause: 45, rounds: 3, quiet: true, face: 'lateral-lunge', warm: m('march-in-place:40 arm-circle:20 leg-swing:30'), moves: ['shadow-boxing', 'bodyweight-squat', 'march-in-place', 'lateral-lunge', 'step-back-burpee'], cool: COOL },
  { id: 'heart-racer', name: 'Heart racer', blurb: 'Short bursts, short rests. Jumping included.', focus: 'cardio', level: 3, work: 30, rest: 15, pause: 60, rounds: 4, warm: WARM, moves: ['jumping-jack', 'mountain-climber', 'jump-squat', 'high-knees', 'skater-hop'], cool: COOL_LEGS },
  { id: 'boxing-rounds', name: 'Boxing rounds', blurb: 'Shadow boxing with squats and core work between the bells.', focus: 'cardio', level: 2, work: 45, rest: 15, pause: 60, rounds: 3, warm: m('march-in-place:30 arm-circle:25 hip-circle:25'), moves: ['shadow-boxing', 'bodyweight-squat', 'shadow-boxing', 'mountain-climber', 'shadow-boxing', 'russian-twist'], cool: COOL_UP },
  { id: 'strong-legs', name: 'Strong legs', blurb: 'Single-leg work, a long hold and a burn to finish.', focus: 'lower', level: 2, work: 40, rest: 20, pause: 60, rounds: 3, quiet: true, warm: m('march-in-place:30 leg-swing:30 ankle-rock:30 hip-circle:25'), moves: ['split-squat', 'glute-bridge', 'lateral-lunge', 'wall-sit', 'single-leg-glute-bridge', 'calf-raise-bodyweight'], cool: COOL_LEGS },
  { id: 'glutes-on-the-mat', name: 'Glutes on the mat', blurb: 'All on the floor, kind to knees.', focus: 'lower', level: 1, work: 40, rest: 15, pause: 40, rounds: 2, quiet: true, warm: WARM_FLOOR, moves: ['glute-bridge', 'clamshell', 'donkey-kick', 'fire-hydrant', 'side-lying-leg-raise', 'frog-pump'], cool: m('figure-four-stretch:50 knee-to-chest-stretch:40 childs-pose:30') },
  { id: 'upper-body-no-kit', name: 'Upper body, no kit', blurb: 'Push, hold and pull your shoulders back.', focus: 'upper', level: 2, work: 35, rest: 25, pause: 60, rounds: 3, quiet: true, face: 'pike-push-up', warm: m('arm-circle:25 wall-slide:30 cat-cow:30 inchworm:30'), moves: ['push-up', 'superman', 'pike-push-up', 'shoulder-tap', 'knee-push-up', 'high-plank'], cool: COOL_UP },
  { id: 'core-circuit', name: 'Core circuit', blurb: 'Front, sides and rotation.', focus: 'core', level: 2, work: 35, rest: 15, pause: 40, rounds: 2, quiet: true, face: 'bicycle-crunch', warm: m('cat-cow:30 bird-dog:30'), moves: ['dead-bug', 'knee-side-plank', 'reverse-crunch', 'shoulder-tap', 'bicycle-crunch', 'plank'], cool: COOL_CORE },
  { id: 'core-control', name: 'Core control', blurb: 'Slow and steady moves that keep your back still.', focus: 'core', level: 1, work: 30, rest: 20, pause: 40, rounds: 2, quiet: true, warm: m('cat-cow:40 hip-circle:25'), moves: ['dead-bug', 'glute-bridge', 'bird-dog', 'knee-side-plank'], cool: m('knee-to-chest-stretch:40 supine-twist:40 childs-pose:30') },
  { id: 'dumbbell-full-body', name: 'Dumbbell full body', blurb: 'Five moves that cover everything. Pick a weight you could lift 12 times.', focus: 'full', level: 2, work: 40, rest: 30, pause: 75, rounds: 3, quiet: true, kit: 'dumbbell', warm: WARM, moves: ['goblet-squat', 'bent-over-dumbbell-row', 'dumbbell-floor-press', 'dumbbell-romanian-deadlift', 'dumbbell-shoulder-press'], cool: COOL },
  { id: 'dumbbell-arms', name: 'Dumbbell arms and shoulders', blurb: 'Curls, presses and raises, one after another.', focus: 'upper', level: 1, work: 35, rest: 25, pause: 60, rounds: 3, quiet: true, kit: 'dumbbell', warm: m('arm-circle:25 wall-slide:30 march-in-place:30'), moves: ['dumbbell-curl', 'dumbbell-shoulder-press', 'triceps-kickback', 'dumbbell-lateral-raise', 'hammer-curl', 'dumbbell-floor-press'], cool: COOL_UP },
  { id: 'go-all-out', name: 'Go all out', blurb: 'For days you feel good and want a challenge.', focus: 'full', level: 3, work: 40, rest: 20, pause: 60, rounds: 2, face: 'jump-squat', warm: WARM, moves: ['burpee', 'push-up', 'jump-squat', 'v-up', 'walking-lunge', 'hollow-hold'], cool: COOL },
  { id: 'wake-up-flow', name: 'Wake-up flow', blurb: 'Ten minutes to loosen up and get going.', focus: 'gentle', level: 1, work: 40, rest: 8, pause: 10, rounds: 2, quiet: true, face: 'worlds-greatest-stretch', warm: m('cat-cow:40'), moves: ['inchworm', 'worlds-greatest-stretch', 'bodyweight-squat', 'thread-the-needle', 'march-in-place'], cool: m('standing-forward-fold:30') },
  { id: 'desk-break', name: 'Desk break', blurb: 'Four minutes on your feet to undo a long sit.', focus: 'gentle', level: 1, work: 30, rest: 6, pause: 6, rounds: 1, quiet: true, warm: m('march-in-place:30'), moves: ['side-bend-stretch', 'wall-slide', 'bodyweight-squat', 'standing-forward-fold', 'hip-circle'], cool: m('neck-tilt-stretch:30') },
  { id: 'neck-and-shoulders', name: 'Neck and shoulders', blurb: 'For stiff mornings and long days at a screen.', focus: 'gentle', level: 1, work: 40, rest: 6, pause: 8, rounds: 1, quiet: true, warm: m('arm-circle:30 cat-cow:40'), moves: ['wall-slide', 'neck-tilt-stretch', 'cross-body-shoulder-stretch', 'thread-the-needle', 'overhead-triceps-stretch', 'open-book'], cool: m('childs-pose:40') },
  { id: 'evening-unwind', name: 'Evening unwind', blurb: 'Slow stretches to end the day. Dim the lights.', focus: 'gentle', level: 1, work: 60, rest: 8, pause: 8, rounds: 1, quiet: true, warm: m('cat-cow:45'), moves: ['childs-pose', 'supine-twist', 'figure-four-stretch', 'lying-hamstring-stretch', 'butterfly-stretch'], cool: m('legs-up-the-wall:120 seated-breathing:60') },
];
export const followById = (id: string) => FOLLOW.find((x) => x.id === id);

export type Pace = 'easy' | 'normal' | 'push';
/** Seconds of work and rest at a pace. Rest never shrinks so far that form goes. */
export const paced = (p: Pick<FollowPlan, 'work' | 'rest'>, pace: Pace): { work: number; rest: number } => (pace === 'easy' ? { work: Math.max(15, p.work - 10), rest: p.rest + 10 } : pace === 'push' ? { work: p.work + 10, rest: Math.max(8, p.rest - 5) } : { work: p.work, rest: p.rest });

export interface Beat {
  kind: 'warm' | 'work' | 'rest' | 'cool'; sec: number;
  /** The move being done or, while resting, the one that comes next. */
  ex: string;
  /** One-sided moves change over half way. */
  sides: boolean; round?: number; of?: number;
}
export interface FollowOptions { pace?: Pace; rounds?: number; warm?: boolean; cool?: boolean; swap?: (ex: string) => string }
/** Lays a session out second by second. */
export function timeline(p: Pick<FollowPlan, 'work' | 'rest' | 'pause' | 'rounds' | 'warm' | 'moves' | 'cool'>, find: (id: string) => Exercise | undefined, o: FollowOptions = {}): Beat[] {
  const { work, rest } = paced(p, o.pace ?? 'normal'); const rounds = o.rounds ?? p.rounds; const swap = o.swap ?? ((x) => x); const out: Beat[] = []; const both = (ex: string) => !!find(ex)?.unilateral;
  const ready = (ex: string, sec: number, round?: number) => { if (sec > 0) out.push({ kind: 'rest', ex, sec, sides: both(ex), ...(round ? { round, of: rounds } : {}) }); };
  if (o.warm !== false) for (const x of p.warm) { const ex = swap(x.ex); out.push({ kind: 'warm', ex, sec: x.sec, sides: both(ex) }); }
  const moves = p.moves.map(swap);
  for (let r = 1; r <= rounds; r++) moves.forEach((ex, i) => { ready(ex, i ? rest : r === 1 ? 12 : p.pause, r); out.push({ kind: 'work', ex, sec: work, sides: both(ex), round: r, of: rounds }); });
  if (o.cool !== false) p.cool.forEach((x, i) => { const ex = swap(x.ex); ready(ex, i ? 5 : 12); out.push({ kind: 'cool', ex, sec: x.sec, sides: both(ex) }); });
  return out;
}
export const beatSeconds = (b: readonly Beat[]) => b.reduce((n, x) => n + x.sec, 0);

/** Swaps moves that load a joint someone wants to go easy on, and says which. */
export function gentler(moves: readonly string[], find: (id: string) => Exercise | undefined, library: readonly Exercise[], avoid: readonly Joint[], kit: FollowPlan['kit']): Map<string, string> {
  const out = new Map<string, string>(); if (!avoid.length) return out; const used = new Set(moves);
  for (const id of new Set(moves)) {
    const e = find(id); if (!e || !e.stress.some((j) => avoid.includes(j))) continue;
    const to = substitutes(e, library, { have: new Set(kit ? [kit] : []), avoid: [...avoid], maxLevel: e.level }, 6).map((x) => x.exercise).find((x) => !used.has(x.id) && !x.custom && x.track !== 'distance-time');
    if (to) { used.add(to.id); out.set(id, to.id); }
  }
  return out;
}
/** What a finished session looks like in the training log: one timed set for every turn that was really done. */
export function followWorkout(name: string, focus: FollowFocus | 'own', done: readonly { ex: string; sec: number; kind: Beat['kind']; at: number }[], find: (id: string) => Exercise | undefined, o: { day: string; startedAt: number; endedAt: number; newId: () => string }): Workout {
  const by = new Map<string, { sec: number; at: number }[]>(); for (const d of done) if (d.kind === 'work' && d.sec >= 8) by.set(d.ex, [...(by.get(d.ex) ?? []), d]);
  return { name: name.slice(0, 100), day: o.day, startedAt: o.startedAt, endedAt: o.endedAt, kind: focus === 'gentle' ? 'mobility' : focus === 'cardio' ? 'conditioning' : 'strength', source: 'follow', exercises: [...by].map(([ex, sets]) => ({ id: o.newId(), ex, name: find(ex)?.name ?? ex, sets: sets.slice(0, 60).map((s) => ({ id: o.newId(), kind: 'work' as const, sec: Math.round(s.sec), done: true, at: s.at })) })) };
}
/** A session someone put together, in the same shape as the built-in ones. */
export const ownPlan = (r: FollowRecord & { id: string }): FollowPlan => ({ id: r.id, name: r.name, blurb: '', focus: 'full', level: 1, work: r.work, rest: r.rest, pause: r.pause, rounds: r.rounds, moves: r.moves, warm: r.warm ? WARM : [], cool: r.cool ? COOL : [] });
