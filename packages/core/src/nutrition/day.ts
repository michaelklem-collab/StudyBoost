import type { FoodLog } from '../model/records.ts';
import type { Meal } from '../model/enums.ts';
import type { Day } from '../model/dates.ts';
import { addNutrition, commonFood, coverage, NUTRIENT_INFO, NUTRIENT_KEYS, type Food, type Nutrient, type Nutrition } from '../foods/index.ts';
import type { Ingredient } from '../foods/recipes.ts';
import type { Targets } from './targets.ts';

export const totals = (logs: readonly Pick<FoodLog, 'n'>[]): Nutrition => addNutrition(logs.map((l) => l.n));

export const byMeal = (logs: readonly FoodLog[]): Record<Meal, FoodLog[]> => {
  const out: Record<Meal, FoodLog[]> = { breakfast: [], lunch: [], dinner: [], snack: [] };
  for (const l of [...logs].sort((a, b) => a.at - b.at)) out[l.meal].push(l);
  return out;
};

/** Potatoes and other starchy staples are filed under grains, so they don't count here. */
export const isProduce = (group: string | undefined): boolean => group === 'fruit' || group === 'veg' || group === 'legume';
export const produceIn = (items: readonly Ingredient[], find: (id: string) => Food | undefined = commonFood): number =>
  items.reduce((n, i) => n + (isProduce(find(i.food)?.group) ? i.grams : 0), 0);

export interface PlatePart { id: 'produce' | 'protein' | 'fibre' | 'variety'; label: string; done: boolean; progress: number; detail: string; tip: string }

/**
 * A picture of the day that never needs a calorie number: plants, protein through the day, fibre and
 * variety. Nothing here is a fail; each part has a next small step.
 */
export function plateBalance(logs: readonly FoodLog[], targets: Pick<Targets, 'protein' | 'fiber'>): { parts: PlatePart[]; score: number } {
  const t = totals(logs);
  const portions = logs.reduce((n, l) => n + (l.produce ?? (isProduce(l.group) ? l.grams : 0)), 0) / 80;
  const meals = byMeal(logs);
  const strong = Object.values(meals).filter((l) => l.reduce((n, x) => n + (x.n.protein ?? 0), 0) >= 15).length;
  const variety = new Set(logs.map((l) => l.foodId ?? l.recipeId ?? l.name.toLowerCase())).size;
  const fibre = t.fiber ?? 0;
  const protein = t.protein ?? 0;
  const parts: PlatePart[] = [
    { id: 'produce', label: 'Fruit, veg and beans', progress: portions / 5, done: portions >= 5, detail: `${Math.min(99, Math.floor(portions + 0.25))} of 5 portions`, tip: portions >= 5 ? 'Five or more. Lovely.' : 'A piece of fruit or a handful of frozen veg adds one.' },
    { id: 'protein', label: 'Protein', progress: protein / targets.protein, done: protein >= targets.protein * 0.9, detail: `${Math.round(protein)} of ${targets.protein} g`, tip: strong >= 3 ? 'Nicely spread through the day.' : 'Spreading it over three or four meals helps you use it.' },
    { id: 'fibre', label: 'Fibre', progress: fibre / targets.fiber, done: fibre >= targets.fiber * 0.9, detail: `${Math.round(fibre)} of ${targets.fiber} g`, tip: 'Beans, oats, berries and wholegrains get you there fastest.' },
    { id: 'variety', label: 'Variety', progress: variety / 8, done: variety >= 8, detail: `${variety} different ${variety === 1 ? 'item' : 'items'}`, tip: 'More kinds of food means a wider range of vitamins.' },
  ];
  return { parts, score: Math.round((parts.reduce((n, p) => n + Math.min(1, p.progress), 0) / parts.length) * 100) };
}

export interface MicroRow { key: Nutrient; amount: number; share: number; coverage: number; limit: boolean }
/** Vitamins and minerals against adult daily values, and how much of the diary has data for each. */
export const microRows = (logs: readonly Pick<FoodLog, 'n'>[], days = 1): MicroRow[] => {
  const list = logs.map((l) => l.n as Nutrition);
  const t = addNutrition(list);
  return NUTRIENT_KEYS.filter((k) => { const i = NUTRIENT_INFO[k]; return i.daily && (i.kind === 'vitamin' || i.kind === 'mineral' || i.kind === 'limit'); }).map((key) => ({
    key, amount: (t[key] ?? 0) / days, share: (t[key] ?? 0) / days / NUTRIENT_INFO[key].daily!, coverage: coverage(list, key), limit: NUTRIENT_INFO[key].kind === 'limit',
  }));
};

export interface NutritionWeek {
  /** Days with at least two things logged. Averages only use these. */
  days: number; avg: Nutrition; proteinDays: number; fibreDays: number; produceDays: number; perDay: { day: Day; n: Nutrition; logs: number }[];
}
export function nutritionWeek(logs: readonly FoodLog[], days: readonly Day[], targets: Pick<Targets, 'protein' | 'fiber'>): NutritionWeek {
  const perDay = days.map((day) => { const l = logs.filter((x) => x.day === day); return { day, n: totals(l), logs: l.length, plate: plateBalance(l, targets) }; });
  const full = perDay.filter((d) => d.logs >= 2);
  const sum = addNutrition(full.map((d) => d.n));
  const avg = Object.fromEntries(Object.entries(sum).map(([k, v]) => [k, v / Math.max(1, full.length)])) as Nutrition;
  const done = (id: PlatePart['id']) => full.filter((d) => d.plate.parts.find((p) => p.id === id)!.done).length;
  return { days: full.length, avg, proteinDays: done('protein'), fibreDays: done('fibre'), produceDays: done('produce'), perDay: perDay.map(({ day, n, logs: count }) => ({ day, n, logs: count })) };
}
