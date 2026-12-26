import type { Allergen, Diet } from '../model/enums.ts';
import raw from './common.json' with { type: 'json' };
import { fromArray, type Nutrition } from './nutrients.ts';

export * from './nutrients.ts';

export const FOOD_GROUPS = ['veg', 'fruit', 'grain', 'protein', 'legume', 'dairy', 'nuts', 'fat', 'sweet', 'drink', 'mixed', 'extra'] as const;
export type FoodGroup = (typeof FOOD_GROUPS)[number];
export const FOOD_GROUP_LABEL: Record<FoodGroup, string> = {
  veg: 'Vegetables', fruit: 'Fruit', grain: 'Grains and starches', protein: 'Meat, fish and eggs', legume: 'Beans and tofu',
  dairy: 'Dairy and alternatives', nuts: 'Nuts and seeds', fat: 'Oils and fats', sweet: 'Treats', drink: 'Drinks', mixed: 'Meals', extra: 'Extras',
};

export interface Portion { label: string; grams: number }

/** One food, whatever it came from. Nutrition is always per 100 g (or 100 ml). */
export interface Food {
  id: string;
  name: string;
  brand?: string;
  group: FoodGroup;
  per100: Nutrition;
  portions: Portion[];
  source: 'usda' | 'off' | 'usda-branded' | 'custom' | 'recipe' | 'ai';
  barcode?: string;
  aliases?: string[];
  flags?: string[];
  /** Where a value was taken from, shown on the food page. */
  note?: string;
}


export const COMMON_FOODS: readonly Food[] = raw.foods.map((f) => ({
  id: f.id, name: f.name, group: f.group as FoodGroup, per100: fromArray(f.n), source: 'usda' as const,
  portions: f.portions.map(([label, grams]) => ({ label: label as string, grams: grams as number })),
  aliases: f.aliases, flags: f.flags, note: `USDA FoodData Central: ${f.usda}`,
}));
const byId = new Map(COMMON_FOODS.map((f) => [f.id, f]));
export const commonFood = (id: string): Food | undefined => byId.get(id);

export const ALLERGEN_FLAGS: readonly Allergen[] = ['milk', 'egg', 'fish', 'shellfish', 'tree-nut', 'peanut', 'wheat', 'soy', 'sesame'];

/** Whether a food with these flags fits a way of eating. */
export const fitsDiet = (flags: readonly string[], diet: Diet): boolean => {
  if (diet === 'everything') return true;
  if (flags.includes('meat')) return false;
  if (diet === 'pescatarian') return true;
  if (flags.includes('fish') || flags.includes('shellfish')) return false;
  if (diet === 'vegetarian') return true;
  return !['milk', 'egg', 'honey'].some((x) => flags.includes(x));
};

export const allergensIn = (flags: readonly string[]): Allergen[] => ALLERGEN_FLAGS.filter((a) => flags.includes(a));

/** The big searchable table, as built by scripts/build-foods.mjs. */
export interface FoodTable {
  source: string;
  keys: string[];
  cats: string[];
  foods: [name: string, type: number, cat: number, n: (number | null)[], portion?: string, grams?: number][];
}

const GROUP_BY_WORD: [RegExp, FoodGroup][] = [
  [/baby|infant|formula/i, 'mixed'],
  [/coffee|tea\b|juice|drink|water|wine|beer|liquor|beverage|smoothie/i, 'drink'],
  [/candy|cookie|cake|pastr|ice cream|pudding|sweets|gelatin|doughnut|jam|sugar|dessert/i, 'sweet'],
  [/sandwich|burger|pizza|mixed dish|soup|entree|fast food|restaurant|burrito|taco|dish|salad|stir-fry|sushi|macaroni|meals/i, 'mixed'],
  [/vegetable|broccoli|carrot|tomato|lettuce|greens|onion|corn\b|potato|cabbage|beans, string|string bean|pickle/i, 'veg'],
  [/fruit|apple|banana|berr|citrus|melon|grape|peach|mango/i, 'fruit'],
  [/bean|legume|pea|soy|tofu/i, 'legume'],
  [/bread|cereal|grain|rice|pasta|cracker|tortilla|bagel|roll|muffin|pancake|baked/i, 'grain'],
  [/milk|dairy|cheese|yogurt|cream/i, 'dairy'],
  [/nut|seed/i, 'nuts'],
  [/fat|oil|butter|dressing|mayonnaise/i, 'fat'],
  [/meat|beef|pork|chicken|turkey|poultry|fish|shell|egg|lamb|sausage|bacon|ham|liver|game/i, 'protein'],
  [/spice|condiment|sauce|dip|gravy/i, 'extra'],
];
const groupFor = (cat: string): FoodGroup => GROUP_BY_WORD.find(([re]) => re.test(cat))?.[1] ?? 'mixed';

export const tableFood = (t: FoodTable, i: number): Food => {
  const [name, , cat, n, label, grams] = t.foods[i]!;
  return {
    id: `usda:${name}`, name, group: groupFor(t.cats[cat] ?? ''), per100: fromArray(n), source: 'usda',
    portions: [...(label && grams ? [{ label, grams }] : []), { label: '100 g', grams: 100 }], note: 'USDA FoodData Central',
  };
};

const norm = (s: string) => s.toLowerCase().normalize('NFKD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9%]+/g, ' ').trim();
const stem = (w: string) => (w.length > 3 && w.endsWith('s') && !w.endsWith('ss') ? w.slice(0, -1) : w);

const score = (name: string, extra: string, words: string[], q: string): number => {
  const n = norm(name);
  const parts = n.split(' ');
  let s = 0;
  for (const w of words) {
    const st = stem(w);
    if (parts[0] === w || parts[0] === `${st}s` || parts[0] === st) s += 8;
    else if (parts.some((p) => p === w || stem(p) === st)) s += 6;
    else if (parts.some((p) => p.startsWith(st))) s += 4;
    else if (extra && norm(extra).split(' ').some((p) => p.startsWith(st))) s += 5;
    else if (n.includes(st)) s += 1.5;
    else return -1;
  }
  if (n === q) s += 10;
  return s - n.length / 30;
};

/** Search everyday foods first, then the full table when it has loaded. */
export function searchFoods(text: string, opts: { table?: FoodTable | null; mine?: readonly Food[]; limit?: number } = {}): Food[] {
  const q = norm(text);
  const words = q.split(' ').filter(Boolean);
  if (!words.length) return [];
  const hits: { s: number; get: () => Food }[] = [];
  for (const f of opts.mine ?? []) { const s = score(f.name, [f.brand, ...(f.aliases ?? [])].join(' '), words, q); if (s >= 0) hits.push({ s: s + 6, get: () => f }); }
  for (const f of COMMON_FOODS) {
    let s = score(f.name, (f.aliases ?? []).join(' '), words, q);
    if (s < 0) continue;
    // "White rice, cooked" is a kind of rice; "Rice cakes" is not what most people mean by "rice".
    const head = stem(norm(f.name.split(',')[0]!).split(' ').at(-1)!);
    if (words.some((w) => stem(w) === head)) s += 4;
    if (/, (raw|dry)$/.test(f.name)) s -= 2;
    if (f.name.endsWith(', cooked')) s += 1;
    if (['extra', 'drink', 'sweet', 'mixed'].includes(f.group)) s -= 2;
    hits.push({ s: s + 5, get: () => f });
  }
  const t = opts.table;
  if (t) for (let i = 0; i < t.foods.length; i++) {
    const row = t.foods[i]!;
    const s = score(row[0], '', words, q);
    if (s >= 0) hits.push({ s: s - (row[1] === 2 ? 1 : 0) - (/baby/i.test(row[0]) && !q.includes('baby') ? 6 : 0) - (/^[A-Z'’&.\d\s-]{4,},/.test(row[0]) ? 2 : 0), get: () => tableFood(t, i) });
  }
  return hits.sort((a, b) => b.s - a.s).slice(0, opts.limit ?? 40).map((h) => h.get());
}
