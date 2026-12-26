import type { FoodRecord } from '../model/records.ts';
import type { FoodGroup } from './index.ts';
import type { Nutrient, Nutrition } from './nutrients.ts';

/** Reads products from Open Food Facts and USDA FoodData Central into our own food format. */
export type FoundFood = FoodRecord & { id: string; group: FoodGroup };
type Json = Record<string, unknown>;

const num = (v: unknown): number | undefined => { const n = typeof v === 'string' ? Number(v) : v; return typeof n === 'number' && Number.isFinite(n) && n >= 0 ? n : undefined; };
export const str = (v: unknown): string => (typeof v === 'string' ? v.trim() : Array.isArray(v) ? v.filter((x) => typeof x === 'string').join(', ') : '');
const round = (n: number) => Number(n.toPrecision(4));

/** Open Food Facts reports everything in grams per 100 g. Ours vary by nutrient. */
const OFF_NUTRIENTS: [Nutrient, string, number][] = [
  ['kcal', 'energy-kcal', 1], ['protein', 'proteins', 1], ['carbs', 'carbohydrates', 1], ['fat', 'fat', 1], ['fiber', 'fiber', 1], ['sugar', 'sugars', 1], ['satFat', 'saturated-fat', 1],
  ['cholesterol', 'cholesterol', 1e3], ['sodium', 'sodium', 1e3], ['potassium', 'potassium', 1e3], ['calcium', 'calcium', 1e3], ['iron', 'iron', 1e3], ['magnesium', 'magnesium', 1e3], ['zinc', 'zinc', 1e3], ['phosphorus', 'phosphorus', 1e3],
  ['selenium', 'selenium', 1e6], ['vitA', 'vitamin-a', 1e6], ['vitC', 'vitamin-c', 1e3], ['vitD', 'vitamin-d', 1e6], ['vitE', 'vitamin-e', 1e3], ['vitK', 'vitamin-k', 1e6],
  ['b1', 'vitamin-b1', 1e3], ['b2', 'vitamin-b2', 1e3], ['b3', 'vitamin-pp', 1e3], ['b6', 'vitamin-b6', 1e3], ['folate', 'vitamin-b9', 1e6], ['b12', 'vitamin-b12', 1e6], ['choline', 'choline', 1e3],
];
/** The most of each that 100 g of food can hold. Values past this are typing mistakes in the source. */
const CEILING: Nutrition = { kcal: 902, protein: 100, carbs: 100, fat: 100, fiber: 100, sugar: 100, satFat: 100, cholesterol: 3500, sodium: 40_000, potassium: 20_000, calcium: 40_000, iron: 200, magnesium: 3000, zinc: 150, phosphorus: 15_000, vitC: 5000 };
const sane = (n: Nutrition): Nutrition => Object.fromEntries(Object.entries(n).filter(([k, v]) => v <= (CEILING[k as Nutrient] ?? 1_000_000)).map(([k, v]) => [k, round(v)]));

const OFF_ALLERGENS: Record<string, string> = { 'en:milk': 'milk', 'en:eggs': 'egg', 'en:fish': 'fish', 'en:crustaceans': 'shellfish', 'en:molluscs': 'shellfish', 'en:nuts': 'tree-nut', 'en:peanuts': 'peanut', 'en:gluten': 'wheat', 'en:soybeans': 'soy', 'en:sesame-seeds': 'sesame' };
const GROUPS: [RegExp, FoodGroup][] = [
  [/beverages|waters|juices|sodas|coffees|teas|drinks/, 'drink'], [/yogurts|cheeses|milks|dairies|plant-based-milk/, 'dairy'], [/nuts|seeds|nut-butters/, 'nuts'], [/legumes|tofu|hummus|beans/, 'legume'],
  [/meats|fishes|seafood|eggs|poultr|sausages/, 'protein'], [/chocolates|biscuits|sweets|candies|desserts|ice-creams|cakes|snacks|confectioneries/, 'sweet'], [/oils|butters|fats|margarines/, 'fat'],
  [/breads|cereals|pastas|rices|flours|crackers/, 'grain'], [/meals|pizzas|soups|sandwiches|dishes/, 'mixed'], [/fruits/, 'fruit'], [/vegetables/, 'veg'], [/sauces|condiments|spices|spreads/, 'extra'],
];

/** Turns an Open Food Facts product into one of our foods. Returns null when it has no usable nutrition. */
export function fromOff(p: Json): FoundFood | null {
  const code = str(p.code).replace(/\D/g, '');
  const name = str(p.product_name_en) || str(p.product_name) || str(p.generic_name);
  const raw = (p.nutriments ?? {}) as Json;
  const n: Nutrition = {};
  for (const [k, key, by] of OFF_NUTRIENTS) { const v = num(raw[`${key}_100g`]); if (v !== undefined) n[k] = v * by; }
  if (n.kcal === undefined) { const kj = num(raw['energy-kj_100g']) ?? num(raw.energy_100g); if (kj !== undefined) n.kcal = kj / 4.184; }
  if (n.sodium === undefined) { const salt = num(raw.salt_100g); if (salt !== undefined) n.sodium = salt * 400; }
  const per100 = sane(n);
  if (!code || !name || per100.kcal === undefined) return null;
  const tags = (Array.isArray(p.categories_tags) ? p.categories_tags : []).join(' ');
  const grams = num(p.serving_quantity);
  const label = str(p.serving_size);
  const analysis = Array.isArray(p.ingredients_analysis_tags) ? (p.ingredients_analysis_tags as string[]) : [];
  const flags = [...new Set([
    ...(Array.isArray(p.allergens_tags) ? (p.allergens_tags as string[]) : []).map((t) => OFF_ALLERGENS[t]).filter((x): x is string => Boolean(x)),
    ...(analysis.includes('en:non-vegetarian') ? ['meat'] : []),
  ])];
  const drink = /beverages|waters|juices|milks/.test(tags);
  return {
    id: `off:${code}`, name: name.slice(0, 140), ...(str(p.brands) ? { brand: str(p.brands).split(',')[0]!.trim().slice(0, 100) } : {}), group: GROUPS.find(([re]) => re.test(tags))?.[1] ?? 'mixed', per100, barcode: code.slice(0, 20), source: 'off', flags,
    portions: [...(grams && grams > 0 && grams < 5000 ? [{ label: (label && !/^\d+([.,]\d+)?\s?(g|ml)$/i.test(label) ? label : '1 serving').slice(0, 60), grams }] : []), { label: drink ? '100 ml' : '100 g', grams: 100 }],
    note: 'Open Food Facts, entered by volunteers. Check it against the pack.',
  };
}

/** USDA nutrient numbers. Branded values are already per 100 g. */
const FDC: Record<number, [Nutrient, number]> = {
  1008: ['kcal', 1], 1003: ['protein', 1], 1005: ['carbs', 1], 1004: ['fat', 1], 1079: ['fiber', 1], 2000: ['sugar', 1], 1258: ['satFat', 1], 1253: ['cholesterol', 1], 1093: ['sodium', 1], 1092: ['potassium', 1], 1087: ['calcium', 1], 1089: ['iron', 1],
  1090: ['magnesium', 1], 1095: ['zinc', 1], 1091: ['phosphorus', 1], 1103: ['selenium', 1], 1106: ['vitA', 1], 1162: ['vitC', 1], 1114: ['vitD', 1], 1110: ['vitD', 0.025], 1109: ['vitE', 1], 1185: ['vitK', 1], 1165: ['b1', 1], 1166: ['b2', 1], 1167: ['b3', 1], 1175: ['b6', 1], 1190: ['folate', 1], 1177: ['folate', 1], 1178: ['b12', 1], 1180: ['choline', 1],
};
const title = (s: string) => (s === s.toUpperCase() ? s.toLowerCase().replace(/(^|[\s(/-])([a-z])/g, (_, a: string, b: string) => a + b.toUpperCase()) : s);

export function fromFdc(f: Json): FoundFood | null {
  const n: Nutrition = {};
  for (const x of (Array.isArray(f.foodNutrients) ? f.foodNutrients : []) as Json[]) {
    const m = FDC[num(x.nutrientId) ?? -1];
    const v = num(x.value);
    if (m && v !== undefined && n[m[0]] === undefined) n[m[0]] = v * m[1];
  }
  const per100 = sane(n);
  const id = num(f.fdcId);
  const name = str(f.description);
  if (!id || !name || per100.kcal === undefined) return null;
  const grams = num(f.servingSize);
  const unit = str(f.servingSizeUnit).toLowerCase();
  const code = str(f.gtinUpc).replace(/\D/g, '');
  const brand = str(f.brandName) || str(f.brandOwner);
  return {
    id: `fdc:${id}`, name: title(name).slice(0, 140), ...(brand ? { brand: title(brand).slice(0, 100) } : {}), group: 'mixed', per100, source: 'usda-branded', ...(code ? { barcode: code.slice(0, 20) } : {}), flags: [],
    portions: [...(grams && ['g', 'grm', 'ml', 'mlt'].includes(unit) ? [{ label: (str(f.householdServingFullText).toLowerCase() || '1 serving').slice(0, 60), grams }] : []), { label: '100 g', grams: 100 }],
    note: 'USDA FoodData Central, supplied by the brand.',
  };
}

/** What to ask Open Food Facts for. Anything not listed here is left out of its answer. */
export const OFF_FIELDS = 'code,product_name,product_name_en,generic_name,brands,serving_size,serving_quantity,nutriments,allergens_tags,ingredients_analysis_tags,categories_tags';
