import type { Joint } from '../model/enums.ts';

export interface RoutineStep { ex: string; sec: number }
export interface Routine { id: string; name: string; blurb: string; when: 'morning' | 'desk' | 'before' | 'after' | 'evening' | 'anytime'; kind: 'mobility' | 'stretch'; steps: RoutineStep[]; avoid?: Joint[]; needs?: string }

/** One-sided moves get their time split between left and right by the player. */
export const ROUTINES: readonly Routine[] = [
  { id: 'wake-up', name: 'Morning wake-up', blurb: 'Loosen your back, hips and shoulders before the day starts.', when: 'morning', kind: 'mobility', steps: [{ ex: 'cat-cow', sec: 45 }, { ex: 'thread-the-needle', sec: 60 }, { ex: 'downward-dog', sec: 40 }, { ex: 'worlds-greatest-stretch', sec: 80 }, { ex: 'arm-circle', sec: 30 }, { ex: 'standing-forward-fold', sec: 40 }] },
  { id: 'desk-reset', name: 'Desk reset', blurb: 'Undo an hour of sitting without getting on the floor.', when: 'desk', kind: 'stretch', steps: [{ ex: 'neck-tilt-stretch', sec: 50 }, { ex: 'wrist-stretch', sec: 40 }, { ex: 'cross-body-shoulder-stretch', sec: 50 }, { ex: 'side-bend-stretch', sec: 40 }, { ex: 'standing-forward-fold', sec: 40 }] },
  { id: 'lower-prep', name: 'Ready to squat', blurb: 'Ankles, hips and glutes awake before leg day.', when: 'before', kind: 'mobility', avoid: ['knee'], steps: [{ ex: 'march-in-place', sec: 60 }, { ex: 'ankle-rock', sec: 60 }, { ex: 'leg-swing', sec: 60 }, { ex: 'ninety-ninety', sec: 60 }, { ex: 'glute-bridge', sec: 45 }, { ex: 'deep-squat-hold', sec: 40 }] },
  { id: 'upper-prep', name: 'Ready to press', blurb: 'Shoulders and upper back moving well before an upper session.', when: 'before', kind: 'mobility', steps: [{ ex: 'arm-circle', sec: 40 }, { ex: 'thread-the-needle', sec: 60 }, { ex: 'wall-slide', sec: 50 }, { ex: 'scapular-pull-up', sec: 0 }, { ex: 'inchworm', sec: 50 }].filter((s) => s.sec) },
  { id: 'hips-hamstrings', name: 'Hips and hamstrings', blurb: 'For legs that feel tight from sitting, running or lifting.', when: 'anytime', kind: 'stretch', steps: [{ ex: 'hip-flexor-stretch', sec: 80 }, { ex: 'lying-hamstring-stretch', sec: 80 }, { ex: 'figure-four-stretch', sec: 80 }, { ex: 'butterfly-stretch', sec: 50 }, { ex: 'pigeon-stretch', sec: 80 }, { ex: 'supine-twist', sec: 60 }] },
  { id: 'after-run', name: 'After a run', blurb: 'Calves, quads and hips while you are still warm.', when: 'after', kind: 'stretch', steps: [{ ex: 'calf-stretch', sec: 70 }, { ex: 'quad-stretch', sec: 70 }, { ex: 'hip-flexor-stretch', sec: 80 }, { ex: 'lying-hamstring-stretch', sec: 80 }, { ex: 'figure-four-stretch', sec: 70 }] },
  { id: 'after-upper', name: 'After an upper session', blurb: 'Chest, lats and arms, then a slow breath.', when: 'after', kind: 'stretch', steps: [{ ex: 'doorway-pec-stretch', sec: 45 }, { ex: 'lat-stretch', sec: 45 }, { ex: 'overhead-triceps-stretch', sec: 50 }, { ex: 'cross-body-shoulder-stretch', sec: 50 }, { ex: 'childs-pose', sec: 50 }] },
  { id: 'back-ease', name: 'Easy on the back', blurb: 'Gentle movement for a stiff lower back. Stop if anything sharpens or travels down a leg.', when: 'anytime', kind: 'mobility', steps: [{ ex: 'cat-cow', sec: 50 }, { ex: 'knee-to-chest-stretch', sec: 60 }, { ex: 'bird-dog', sec: 50 }, { ex: 'supine-twist', sec: 60 }, { ex: 'childs-pose', sec: 50 }] },
  { id: 'full-body', name: 'Full-body mobility', blurb: 'Every big joint through its range, under control.', when: 'anytime', kind: 'mobility', steps: [{ ex: 'cat-cow', sec: 45 }, { ex: 'open-book', sec: 80 }, { ex: 'worlds-greatest-stretch', sec: 90 }, { ex: 'ninety-ninety', sec: 70 }, { ex: 'ankle-rock', sec: 60 }, { ex: 'deep-squat-hold', sec: 45 }, { ex: 'downward-dog', sec: 45 }, { ex: 'cobra-stretch', sec: 40 }, { ex: 'lat-stretch', sec: 45 }] },
  { id: 'wind-down', name: 'Wind down for sleep', blurb: 'Slow, low to the ground, lights dim.', when: 'evening', kind: 'stretch', steps: [{ ex: 'childs-pose', sec: 60 }, { ex: 'supine-twist', sec: 80 }, { ex: 'figure-four-stretch', sec: 80 }, { ex: 'butterfly-stretch', sec: 60 }, { ex: 'legs-up-the-wall', sec: 150 }, { ex: 'seated-breathing', sec: 60 }] },
];
export const routineById = (id: string) => ROUTINES.find((r) => r.id === id);
export const routineSeconds = (r: Pick<Routine, 'steps'>) => r.steps.reduce((n, s) => n + s.sec, 0) + Math.max(0, r.steps.length - 1) * 5;

export interface BreathPattern { id: string; name: string; blurb: string; minutes: number; phases: { label: 'Breathe in' | 'Top up' | 'Hold' | 'Breathe out'; sec: number }[]; note?: string }
export const BREATHING: readonly BreathPattern[] = [
  { id: 'longer-exhale', name: 'Longer exhale', blurb: 'The simplest way to slow down. Good before bed or a hard conversation.', minutes: 4, phases: [{ label: 'Breathe in', sec: 4 }, { label: 'Breathe out', sec: 6 }] },
  { id: 'box', name: 'Box breathing', blurb: 'Even and steady. Good for focus before a session.', minutes: 4, phases: [{ label: 'Breathe in', sec: 4 }, { label: 'Hold', sec: 4 }, { label: 'Breathe out', sec: 4 }, { label: 'Hold', sec: 4 }] },
  { id: 'sigh', name: 'Double inhale', blurb: 'A deep breath in, a second sip on top, then a long sigh out.', minutes: 5, phases: [{ label: 'Breathe in', sec: 3 }, { label: 'Top up', sec: 1 }, { label: 'Breathe out', sec: 7 }] },
  { id: 'coherent', name: 'Five and a half', blurb: 'About five and a half breaths a minute, in and out the same length.', minutes: 5, phases: [{ label: 'Breathe in', sec: 5.5 }, { label: 'Breathe out', sec: 5.5 }] },
];
export const BREATH_CAUTION = 'Breathe gently. If you feel dizzy, go back to normal breathing. Skip the holds if you are pregnant or have a heart or lung condition.';
