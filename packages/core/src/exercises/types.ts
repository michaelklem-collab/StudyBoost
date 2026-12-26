import type { Equipment, Goal, Joint, Muscle } from '../model/enums.ts';
import type { ClipId } from '../motion/clips.ts';
import type { Equip } from '../motion/draw.ts';

export const PATTERNS = [
  'squat', 'lunge', 'hinge', 'bridge', 'knee-extension', 'knee-flexion', 'hip-abduction', 'hip-adduction', 'calf',
  'press', 'incline-press', 'overhead-press', 'fly', 'dip', 'side-delt', 'front-delt', 'rear-delt', 'shoulder-health',
  'row', 'pulldown', 'lat-isolation', 'shrug', 'curl', 'triceps', 'forearm',
  'core-flexion', 'core-stability', 'core-rotation', 'carry', 'power', 'conditioning', 'cardio',
  'mobility', 'stretch', 'release', 'breathing',
] as const;
export type Pattern = (typeof PATTERNS)[number];

/** How a set is logged. */
export type Track = 'weight-reps' | 'reps' | 'bodyweight' | 'assisted' | 'time' | 'weight-time' | 'distance-time';
export type LoadKind = 'bar' | 'dumbbell' | 'stack' | 'kettlebell' | 'body';
/** One entry per thing you need; an inner list means any one of them will do. */
export type Needs = readonly (Equipment | readonly Equipment[])[];
/** 1 main lifts, 2 supporting compounds, 3 single-joint and small work. */
export type Tier = 1 | 2 | 3;

export interface Exercise {
  id: string;
  name: string;
  aliases: readonly string[];
  pattern: Pattern;
  track: Track;
  load: LoadKind;
  needs: Needs;
  primary: readonly Muscle[];
  secondary: readonly Muscle[];
  /** 1 beginner, 2 intermediate, 3 advanced. */
  level: 1 | 2 | 3;
  tier: Tier;
  /** Works one side at a time. */
  unilateral: boolean;
  /** Share of body weight moved, for estimating load on bodyweight work. */
  bodyShare: number;
  steps: readonly string[];
  mistakes: readonly string[];
  tips: readonly string[];
  easier: string;
  /** Ids of lower-demand options. */
  safer: readonly string[];
  /** Joints this asks a lot of, used to steer around limitations. */
  stress: readonly Joint[];
  goals: readonly Goal[];
  clip: ClipId;
  equip?: readonly Equip[];
  /** A default choice when a programme needs this pattern. */
  staple: boolean;
  custom?: boolean;
}

export interface ItemOptions {
  /** Replaces the first step with one specific to this version. */
  setup?: string;
  /** A tip of its own, shown first. */
  tip?: string;
  also?: string[];
  eq?: readonly Equip[];
  track?: Track;
  load?: LoadKind;
  p?: Muscle[];
  s?: Muscle[];
  uni?: boolean;
  body?: number;
  tier?: Tier;
  safer?: string[];
  stress?: Joint[];
  easier?: string;
  staple?: boolean;
  steps?: string[];
  mistakes?: string[];
}

export type Item = readonly [id: string, name: string, needs: Needs, level: 1 | 2 | 3, clip: ClipId, options?: ItemOptions];

export interface Family {
  pattern: Pattern;
  tier?: Tier;
  track?: Track;
  p: Muscle[];
  s?: Muscle[];
  uni?: boolean;
  body?: number;
  stress?: Joint[];
  steps: string[];
  mistakes: string[];
  tips: string[];
  easier: string;
  safer: string[];
  items: Item[];
}
