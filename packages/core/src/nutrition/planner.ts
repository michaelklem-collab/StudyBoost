import type { Allergen, Diet, Meal } from '../model/enums.ts';
import type { Grocery, MealPlan, Profile } from '../model/records.ts';
import { newId } from '../model/ids.ts';
import { addDays, dayRange, type Day } from '../model/dates.ts';
import { commonFood, type FoodGroup } from '../foods/index.ts';
import { RECIPES, recipeById, type Recipe, type RecipeTag } from '../foods/recipes.ts';
import type { Targets } from './targets.ts';

export interface RecipeFilter {
  diet?: Diet; allergens?: readonly Allergen[]; dislikes?: readonly string[]; meal?: Meal; maxMinutes?: number; budget?: boolean; tags?: readonly RecipeTag[]; text?: string;
}
const words = (s: string) => s.toLowerCase().split(/[^a-z]+/).filter((x) => x.length > 2);
const stem = (s: string) => s.replace(/(es|s)$/, '');

/** True when a disliked food appears in the recipe's name or ingredients. */
export const dislikes = (r: Recipe, list: readonly string[]): boolean => {
  if (!list.length) return false;
  const has = new Set([...words(r.name), ...r.ingredients.flatMap((i) => [...words(commonFood(i.food)?.name ?? ''), ...(commonFood(i.food)?.aliases ?? []).flatMap(words)])].map(stem));
  return list.some((d) => { const w = words(d).map(stem); return w.length > 0 && w.every((x) => has.has(x)); });
};

export const findRecipes = (f: RecipeFilter, list: readonly Recipe[] = RECIPES): Recipe[] => list.filter((r) =>
  (!f.diet || r.diets.includes(f.diet)) && !(f.allergens ?? []).some((a) => r.allergens.includes(a)) && !dislikes(r, f.dislikes ?? [])
  && (!f.meal || r.meals.includes(f.meal)) && (!f.maxMinutes || r.minutes <= f.maxMinutes) && (!f.budget || r.cost === 1)
  && (f.tags ?? []).every((t) => r.tags.includes(t))
  && (!f.text || words(f.text).every((w) => [...words(r.name), ...r.ingredients.flatMap((i) => words(commonFood(i.food)?.name ?? i.food))].some((x) => x.startsWith(stem(w))))));

/** The filter that comes from someone's saved preferences. */
export const filterFrom = (p: Pick<Profile, 'diet' | 'allergens' | 'dislikes'>): RecipeFilter => ({ diet: p.diet, allergens: p.allergens, dislikes: p.dislikes });

const hash = (s: string, seed: number) => { let h = 2166136261 ^ seed; for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619); return ((h >>> 0) % 1000) / 1000; };

export interface PlanOptions {
  profile: Pick<Profile, 'diet' | 'allergens' | 'dislikes' | 'budget' | 'cookMinutes'>; targets: Pick<Targets, 'kcal' | 'protein'>; days: readonly Day[]; meals?: readonly Meal[];
  /** Days with training planned, which get more carbohydrate-rich meals. */
  trainingDays?: ReadonlySet<Day>; people?: number; seed?: number; recent?: ReadonlySet<string>;
}

/**
 * Fills a week from recipes that fit the person's diet, allergies, time and budget. Batch recipes are
 * reused the next day so there is less cooking, and nothing appears more than twice.
 */
export function planMeals(o: PlanOptions): { entries: MealPlan['entries']; notes: string[] } {
  const meals = o.meals ?? ['breakfast', 'lunch', 'dinner', 'snack'];
  const seed = o.seed ?? 1;
  const people = o.people ?? 1;
  const notes: string[] = [];
  const entries: MealPlan['entries'] = [];
  const uses = new Map<string, number>();
  const base: RecipeFilter = filterFrom(o.profile);
  const share: Record<Meal, number> = { breakfast: 0.24, lunch: 0.3, dinner: 0.34, snack: 0.12 };
  let relaxed = false;
  o.days.forEach((day, di) => {
    let protein = 0;
    const used = new Set<string>();
    for (const meal of meals) {
      const limit = meal === 'dinner' ? o.profile.cookMinutes : meal === 'lunch' ? Math.min(30, o.profile.cookMinutes) : 20;
      let pool = findRecipes({ ...base, meal, maxMinutes: limit, budget: o.profile.budget === 'low' });
      if (pool.length < 3) { relaxed = true; pool = findRecipes({ ...base, meal, maxMinutes: Math.max(limit, 45) }); }
      if (!pool.length) { notes.push(`No ${meal} recipes fit every preference.`); continue; }
      const left = meals.slice(meals.indexOf(meal)).length;
      const wantProtein = Math.max(10, (o.targets.protein - protein) / left);
      const wantKcal = o.targets.kcal ? o.targets.kcal * share[meal] : undefined;
      const prev = di ? entries.find((e) => e.day === o.days[di - 1] && e.meal === (meal === 'lunch' ? 'dinner' : meal)) : undefined;
      const score = (r: Recipe) => {
        const n = uses.get(r.id) ?? 0;
        let s = hash(r.id + day, seed) * 3 - n * 6 - (used.has(r.id) ? 20 : 0) - (o.recent?.has(r.id) ? 2 : 0);
        s += Math.min(1.2, (r.perServing.protein ?? 0) / wantProtein) * 3;
        if (wantKcal) s -= Math.abs((r.perServing.kcal ?? 0) - wantKcal) / wantKcal * 1.6;
        if (o.trainingDays?.has(day) && (r.tags.includes('before') || r.tags.includes('after'))) s += 1;
        // Last night's batch dinner makes an easy lunch.
        if (prev && r.id === prev.recipeId && r.tags.includes('batch') && n < 2) s += meal === 'lunch' ? 10 : 6;
        if (o.profile.budget === 'low') s -= (r.cost - 1) * 1.5;
        return s;
      };
      const best = pool.reduce<{ r: Recipe; s: number } | null>((b, r) => { const s = score(r); return !b || s > b.s ? { r, s } : b; }, null)!.r;
      uses.set(best.id, (uses.get(best.id) ?? 0) + 1);
      used.add(best.id);
      protein += best.perServing.protein ?? 0;
      entries.push({ id: newId(), day, meal, recipeId: best.id, servings: people });
    }
  });
  if (relaxed) notes.push('A few recipes take longer or cost a little more than you asked, because too few fit everything.');
  return { entries, notes };
}

export const planDays = (start: Day, n = 7): Day[] => dayRange(start, addDays(start, n - 1));

const AISLE: Record<FoodGroup, string> = {
  veg: 'Vegetables', fruit: 'Fruit', grain: 'Bread, grains and pasta', protein: 'Meat, fish, eggs and tofu', legume: 'Tins and beans', dairy: 'Dairy and chilled', nuts: 'Nuts and seeds',
  fat: 'Oils and dressings', sweet: 'Baking and sweet', drink: 'Drinks', mixed: 'Prepared foods', extra: 'Herbs, spices and sauces',
};
export const AISLES = [...new Set(Object.values(AISLE)), 'Other'];
export const aisleOf = (food: string): string => { const f = commonFood(food); return f ? AISLE[f.group as FoodGroup] ?? 'Other' : 'Other'; };

export const formatGrams = (g: number, units: 'metric' | 'imperial' = 'metric'): string => {
  if (units === 'imperial') { const oz = g / 28.35; return oz >= 16 ? `${Math.round((oz / 16) * 10) / 10} lb` : `${oz < 10 ? Math.round(oz * 2) / 2 : Math.round(oz)} oz`; }
  return g >= 1000 ? `${Math.round(g / 100) / 10} kg` : `${g >= 50 ? Math.round(g / 10) * 10 : Math.max(1, Math.round(g))} g`;
};

/** Whole things people buy by count, with the weight of one as bought. */
const COUNT: Record<string, [grams: number, one: string, many: string]> = {
  egg: [50, 'egg', 'eggs'], banana: [118, 'banana', 'bananas'], apple: [182, 'apple', 'apples'], avocado: [150, 'avocado', 'avocados'], onion: [110, 'onion', 'onions'], 'red-onion': [150, 'onion', 'onions'], tomato: [123, 'tomato', 'tomatoes'],
  'bell-pepper': [119, 'pepper', 'peppers'], carrot: [61, 'carrot', 'carrots'], cucumber: [300, 'cucumber', 'cucumbers'], 'sweet-potato': [200, 'sweet potato', 'sweet potatoes'], zucchini: [196, 'courgette', 'courgettes'], orange: [140, 'orange', 'oranges'], peach: [150, 'peach', 'peaches'], pear: [178, 'pear', 'pears'], celery: [40, 'stalk', 'stalks'],
};
const TINS = new Set(['black-beans', 'chickpeas', 'kidney-beans', 'white-beans', 'canned-tomatoes', 'tuna', 'coconut-milk', 'sweetcorn']);

export const groceryLabel = (food: string, grams: number, units: 'metric' | 'imperial' = 'metric'): string => {
  const c = COUNT[food];
  if (c) { const n = Math.max(1, Math.ceil(grams / c[0] - 0.15)); return `${n} ${n === 1 ? c[1] : c[2]}`; }
  if (TINS.has(food)) { const size = food === 'tuna' ? 120 : food === 'canned-tomatoes' || food === 'coconut-milk' ? 400 : 240; const n = Math.max(1, Math.ceil(grams / size - 0.15)); return `${n} ${n === 1 ? 'tin' : 'tins'}`; }
  return formatGrams(grams, units);
};

/** Adds up ingredients across planned meals, one line per food. */
export function groceriesFor(entries: readonly { recipeId: string; servings: number }[], units: 'metric' | 'imperial' = 'metric', find: (id: string) => Pick<Recipe, 'servings' | 'ingredients'> | undefined = recipeById): Omit<Grocery, 'checked' | 'custom'>[] {
  const sum = new Map<string, number>();
  for (const e of entries) {
    const r = find(e.recipeId);
    for (const i of r?.ingredients ?? []) sum.set(i.food, (sum.get(i.food) ?? 0) + (i.grams * e.servings) / r!.servings);
  }
  sum.delete('water');
  return [...sum].map(([food, grams]) => ({ name: (commonFood(food)?.name ?? food).replace(/, (raw|dry|canned|uncooked)$/i, ''), food, grams: Math.round(grams), label: groceryLabel(food, grams, units), aisle: aisleOf(food) }))
    .sort((a, b) => AISLES.indexOf(a.aisle) - AISLES.indexOf(b.aisle) || a.name.localeCompare(b.name));
}

export interface MealIdea { recipe: Recipe; why: string }
/** Ideas for the next meal, given what has been eaten and what is coming up. */
export function suggestMeals(o: { profile: Pick<Profile, 'diet' | 'allergens' | 'dislikes' | 'budget' | 'cookMinutes'>; meal: Meal; proteinLeft: number; fibreLeft: number; mealsLeft: number; training?: 'soon' | 'done'; recent?: ReadonlySet<string>; seed?: number; limit?: number }): MealIdea[] {
  const pool = findRecipes({ ...filterFrom(o.profile), meal: o.meal, maxMinutes: Math.max(20, o.profile.cookMinutes) });
  const need = o.proteinLeft / Math.max(1, o.mealsLeft);
  return pool.map((r) => {
    const p = r.perServing.protein ?? 0;
    const f = r.perServing.fiber ?? 0;
    let s = hash(r.id, o.seed ?? 1) * 2 - (o.recent?.has(r.id) ? 3 : 0) - (o.profile.budget === 'low' ? (r.cost - 1) * 2 : 0);
    s += Math.min(1.3, p / Math.max(10, need)) * 2.5 + Math.min(1, f / 10) * (o.fibreLeft > 12 ? 2 : 0.8);
    if (o.training === 'soon' && r.tags.includes('before')) s += 3;
    if (o.training === 'done' && r.tags.includes('after')) s += 3;
    const why = o.training === 'done' && r.tags.includes('after') ? `${Math.round(p)} g of protein and some carbs to refuel after training.`
      : o.training === 'soon' && r.tags.includes('before') ? 'Easy to digest, with carbs for the session ahead.'
      : need >= 25 && p >= 25 ? `${Math.round(p)} g of protein, which gets you most of the way for this meal.`
      : o.fibreLeft > 12 && f >= 8 ? `${Math.round(f)} g of fibre in one go.`
      : r.minutes <= 10 ? `On the table in ${r.minutes} minutes.`
      : r.cost === 1 ? 'Low cost, with ingredients that keep.'
      : `${Math.round(p)} g of protein and ${Math.round(f)} g of fibre.`;
    return { recipe: r, why, s };
  }).sort((a, b) => b.s - a.s).slice(0, o.limit ?? 4).map(({ recipe, why }) => ({ recipe, why }));
}
