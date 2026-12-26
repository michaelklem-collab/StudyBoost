import type { Profile, Settings } from '../model/records.ts';

export interface Targets {
  /** Absent when an energy number would be a guess or is not appropriate, such as for under-18s. */
  kcal?: number;
  protein: number;
  carbs?: number;
  fat?: number;
  fiber: number;
  water: number;
  source: 'estimate' | 'custom' | 'general';
  /** How each number was reached, in plain language. */
  why: string[];
  /** Set when a custom target was raised to a safe level. */
  raised?: number;
}

const ACTIVITY = { low: 1.3, light: 1.42, moderate: 1.55, high: 1.7 } as const;

/** Never suggested or accepted below this. Enough to train, recover and cover vitamins and minerals. */
export const energyFloor = (sex: Profile['sex'], resting?: number): number =>
  Math.max(sex === 'male' ? 1800 : 1500, Math.round((resting ?? 0) * 1.2));

export const ageOf = (p: Pick<Profile, 'birthYear'>, year: number): number | undefined => (p.birthYear ? year - p.birthYear : undefined);

/** Mifflin–St Jeor resting energy, in kcal a day. */
export const restingEnergy = (kg: number, cm: number, age: number, sex: Profile['sex']): number =>
  10 * kg + 6.25 * cm - 5 * age + (sex === 'male' ? 5 : sex === 'female' ? -161 : -78);

const r = (n: number, to: number) => Math.round(n / to) * to;

/** Daily guides that support training. There is no weight-loss setting, on purpose. */
export function dailyTargets(p: Profile, s: Pick<Settings, 'targets'>, year: number): Targets {
  const age = ageOf(p, year);
  const kg = p.weightKg;
  const goal = p.goals[0] ?? 'active';
  const lifting = goal === 'muscle' || goal === 'strength' || goal === 'performance';
  const why: string[] = [];
  const water = r(kg ? Math.min(3500, Math.max(1600, kg * 30 + p.days.length * p.minutes * 1.2)) : 2000, 100);

  if (age !== undefined && age < 18) {
    const protein = kg ? r(kg * (lifting ? 1.4 : 1.2), 5) : 60;
    return { protein, fiber: 25, water: Math.min(water, 2500), source: 'general', why: ['You are still growing, so there is no calorie target here. Eat regular meals, eat when you are hungry, and have something with protein each time.'] };
  }

  const perKg = lifting ? 1.8 : goal === 'endurance' ? 1.6 : 1.3;
  const protein = kg ? Math.min(220, Math.max(50, r(kg * perKg, 5))) : lifting ? 110 : 80;
  why.push(kg ? `Protein: ${perKg} g per kg of body weight, which is well supported for ${lifting ? 'building and keeping muscle' : goal === 'endurance' ? 'endurance training' : 'staying active'}.` : 'Protein: a general amount for active adults. Add your weight for a closer one.');

  const resting = kg && p.heightCm && age ? restingEnergy(kg, p.heightCm, age, p.sex) : undefined;
  const floor = energyFloor(p.sex, resting);
  let kcal: number | undefined;
  if (resting) {
    const training = (p.days.length * p.minutes * (kg! * 0.085)) / 7;
    const base = resting * ACTIVITY[p.activity] + training;
    const extra = goal === 'muscle' ? 1.08 : goal === 'strength' || goal === 'performance' ? 1.04 : 1;
    kcal = r(Math.max(floor, base * extra), 50);
    why.push(`Energy: about ${Math.round(resting / 10) * 10} kcal at rest, plus daily movement and training${extra > 1 ? ', plus a little extra to build with' : ''}. Estimates like this are often 10% out either way, so trust your hunger and energy too.`);
  }

  const t = s.targets;
  let source: Targets['source'] = kcal ? 'estimate' : 'general';
  let raised: number | undefined;
  let prot = protein;
  if (t.mode === 'custom') {
    source = 'custom';
    if (t.kcal) { kcal = Math.max(floor, t.kcal); if (kcal > t.kcal) raised = floor; }
    if (t.protein) prot = t.protein;
    why.unshift(raised ? `Your custom energy target was raised to ${raised} kcal. Going lower makes it hard to recover, sleep and get enough nutrients. A dietitian can help if you have a medical reason.` : 'These are the targets you set.');
  }
  const fat = t.mode === 'custom' && t.fat ? t.fat : kcal ? r((kcal * 0.31) / 9, 5) : undefined;
  const carbs = t.mode === 'custom' && t.carbs ? t.carbs : kcal && fat ? Math.max(130, r((kcal - prot * 4 - fat * 9) / 4, 5)) : undefined;
  const fiber = t.mode === 'custom' && t.fiber ? t.fiber : kcal ? Math.min(40, Math.max(25, r((kcal / 1000) * 14, 1))) : 28;
  why.push('Fibre: 14 g for every 1,000 kcal, a common public-health guide.');
  return { ...(kcal ? { kcal } : {}), protein: prot, ...(carbs ? { carbs } : {}), ...(fat ? { fat } : {}), fiber, water: t.mode === 'custom' && t.water ? t.water : water, source, why, ...(raised ? { raised } : {}) };
}
