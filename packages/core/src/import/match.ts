import type { Muscle } from '../model/enums.ts';
import { EXERCISES, exerciseById, type Exercise } from '../exercises/index.ts';

const SAME: Record<string, string> = {
  bicep: 'curl', biceps: 'curl', tricep: 'triceps', dumbbells: 'dumbbell', db: 'dumbbell', bb: 'barbell', kb: 'kettlebell', ez: 'ez-bar', pullup: 'pull-up', pullups: 'pull-up', chinup: 'chin-up', chinups: 'chin-up', pushup: 'push-up', pushups: 'push-up',
  lateral: 'lateral', flye: 'fly', flys: 'fly', flies: 'fly', military: 'overhead', ohp: 'overhead', rdl: 'romanian', calves: 'calf', delts: 'delt', extensions: 'extension', lunges: 'lunge', squats: 'squat', curls: 'curl', rows: 'row', dips: 'dip', crunches: 'crunch', raises: 'raise', bodyweight: '', body: '', weighted: '', standing: '', lever: 'machine', plate: '', loaded: '', with: '', the: '', on: '', and: '', a: '',
};
const tokens = (s: string): string[] => [...new Set(s.toLowerCase().replace(/pull[\s-]?up/g, 'pullup').replace(/chin[\s-]?up/g, 'chinup').replace(/push[\s-]?up/g, 'pushup').replace(/sit[\s-]?up/g, 'situp').replace(/step[\s-]?up/g, 'stepup').replace(/[’']/g, '').split(/[^a-z0-9]+/).map((t) => SAME[t] ?? t).filter(Boolean))];

/** Names used by other apps that a word match would get wrong. */
export const KNOWN: Record<string, string> = {
  'squat (barbell)': 'back-squat', 'bench press (barbell)': 'bench-press', 'deadlift (barbell)': 'deadlift', 'overhead press (barbell)': 'overhead-press', 'strict military press (barbell)': 'overhead-press', 'bent over row (barbell)': 'barbell-row', 'bent over row (dumbbell)': 'bent-over-dumbbell-row',
  'bench press (dumbbell)': 'dumbbell-bench-press', 'incline bench press (dumbbell)': 'incline-dumbbell-press', 'incline bench press (barbell)': 'incline-bench-press', 'shoulder press (dumbbell)': 'dumbbell-shoulder-press', 'seated overhead press (dumbbell)': 'seated-dumbbell-press', 'seated shoulder press (machine)': 'machine-shoulder-press', 'shoulder press (machine)': 'machine-shoulder-press', 'overhead press (dumbbell)': 'dumbbell-shoulder-press', 'seated overhead press (barbell)': 'seated-barbell-press',
  'lat pulldown (cable)': 'lat-pulldown', 'lat pulldown (machine)': 'lat-pulldown', 'seated row (cable)': 'seated-cable-row', 'seated cable row - v grip (cable)': 'seated-cable-row', 'dumbbell row': 'one-arm-dumbbell-row', 'romanian deadlift (barbell)': 'romanian-deadlift', 'romanian deadlift (dumbbell)': 'dumbbell-romanian-deadlift',
  'bicep curl (dumbbell)': 'dumbbell-curl', 'bicep curl (barbell)': 'barbell-curl', 'bicep curl (cable)': 'cable-curl', 'hammer curl (dumbbell)': 'hammer-curl', 'triceps pushdown': 'triceps-pushdown', 'triceps pushdown (cable - straight bar)': 'triceps-pushdown', 'triceps rope pushdown': 'rope-pushdown', 'skullcrusher (barbell)': 'skull-crusher', 'lateral raise (dumbbell)': 'dumbbell-lateral-raise', 'lateral raise (cable)': 'cable-lateral-raise', 'lateral raise (machine)': 'machine-lateral-raise',
  'leg press': 'leg-press', 'leg press (machine)': 'leg-press', 'leg extension (machine)': 'leg-extension', 'lying leg curl (machine)': 'lying-leg-curl', 'seated leg curl (machine)': 'seated-leg-curl', 'hip thrust (barbell)': 'hip-thrust', 'standing calf raise (dumbbell)': 'dumbbell-calf-raise', 'standing calf raise (machine)': 'smith-calf-raise', 'seated calf raise': 'seated-calf-raise', 'chest fly (machine)': 'pec-deck', 'butterfly (pec deck)': 'pec-deck', 'chest fly (dumbbell)': 'dumbbell-fly', 'cable crossover': 'cable-fly', 'cable fly crossovers': 'cable-fly', 'pull up': 'pull-up', 'pull up (weighted)': 'pull-up', 'pull up (assisted)': 'assisted-pull-up', 'chin up': 'chin-up', 'chin up (weighted)': 'chin-up', 'push up': 'push-up', 'chest dip': 'dip', 'triceps dip': 'dip', 'chest press (machine)': 'machine-chest-press', 'face pull (cable)': 'face-pull', 'face pull': 'face-pull', 'bulgarian split squat': 'bulgarian-split-squat', 'goblet squat (kettlebell)': 'goblet-squat', 'front squat (barbell)': 'front-squat', 'reverse fly (machine)': 'reverse-pec-deck', 'rear delt reverse fly (machine)': 'reverse-pec-deck', 'shrug (barbell)': 'barbell-shrug', 'shrug (dumbbell)': 'dumbbell-shrug', 'arnold press (dumbbell)': 'arnold-press', 'hack squat (machine)': 'hack-squat', 'hack squat': 'hack-squat', 'hanging leg raise': 'hanging-leg-raise', plank: 'plank', 'ab wheel': 'ab-wheel-rollout', 'cable crunch': 'cable-crunch', 'iso-lateral row (machine)': 'machine-row', 'sumo deadlift (barbell)': 'sumo-deadlift', 'trap bar deadlift': 'trap-bar-deadlift', 'deadlift (trap bar)': 'trap-bar-deadlift', running: 'outdoor-run', walking: 'walk', cycling: 'stationary-bike', treadmill: 'treadmill-run', 'rowing machine': 'rowing-machine',
};

/** The movement matters more than the kit: "Preacher Curl (Barbell)" is a preacher curl first. */
const KIT = new Set(['barbell', 'dumbbell', 'cable', 'machine', 'kettlebell', 'band', 'smith', 'ez-bar']);
const weigh = (t: readonly string[]) => t.reduce((n, x) => n + (KIT.has(x) ? 0.5 : 1), 0);
const index = EXERCISES.map((e) => ({ e, sets: [e.name, ...e.aliases].map(tokens) }));

/** Finds the library exercise another app's name refers to, or undefined when it isn't clear. */
export function matchExercise(name: string): Exercise | undefined {
  const known = KNOWN[name.trim().toLowerCase()];
  if (known) return exerciseById(known);
  const t = tokens(name);
  if (!t.length) return undefined;
  let best: Exercise | undefined; let top = 0;
  for (const { e, sets } of index) for (const s of sets) {
    const score = (2 * weigh(t.filter((x) => s.includes(x)))) / (weigh(t) + weigh(s)) + (e.staple ? 0.01 : 0);
    if (score > top) { top = score; best = e; }
  }
  return top >= 0.79 ? best : undefined;
}

/** A sensible guess at the main muscle for exercises the library doesn't have. */
export const guessMuscle = (name: string): Muscle => {
  const n = name.toLowerCase();
  const map: [RegExp, Muscle][] = [[/curl/, /leg/.test(n) ? 'hamstrings' : 'biceps'], [/tricep|pushdown|extension/, /leg/.test(n) ? 'quads' : 'triceps'], [/calf/, 'calves'], [/glute|hip/, 'glutes'], [/dead|hamstring/, 'hamstrings'], [/squat|leg|lunge/, 'quads'], [/row|back/, 'upper-back'], [/pull|lat/, 'lats'], [/chest|bench|push|fly/, 'chest'], [/shoulder|lateral|overhead|press/, 'side-delts'], [/ab|core|crunch|plank/, 'abs']];
  return map.find(([r]) => r.test(n))?.[1] ?? 'abs';
};
