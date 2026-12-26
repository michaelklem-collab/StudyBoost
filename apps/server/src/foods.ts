import type { FoodGroup, FoodRecord, Nutrient, Nutrition } from '@tensile/core';
import type { Config } from './config.ts';
import type { Db } from './db.ts';
import { Problem } from './problem.ts';

export type FoundFood = FoodRecord & { id: string };
type Json = Record<string, unknown>;

const num = (v: unknown): number | undefined => { const n = typeof v === 'string' ? Number(v) : v; return typeof n === 'number' && Number.isFinite(n) && n >= 0 ? n : undefined; };
const str = (v: unknown): string => (typeof v === 'string' ? v.trim() : Array.isArray(v) ? v.filter((x) => typeof x === 'string').join(', ') : '');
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

/** Keeps us inside the limits these free services ask for. */
class Budget {
  private left: number;
  private at = 0;
  constructor(private perMinute: number) { this.left = perMinute; }
  take(now: number): boolean {
    this.left = Math.min(this.perMinute, this.left + ((now - this.at) / 60_000) * this.perMinute);
    this.at = now;
    if (this.left < 1) return false;
    this.left -= 1;
    return true;
  }
}

const OFF_FIELDS = 'code,product_name,product_name_en,generic_name,brands,serving_size,serving_quantity,nutriments,allergens_tags,ingredients_analysis_tags,categories_tags';
const DAY = 86_400_000;

export class FoodLookup {
  private products = new Budget(90);
  private searches = new Budget(9);
  private usda = new Budget(15);
  constructor(private config: Config, private db: Db, private now: () => number) {}

  private async get(url: string): Promise<{ status: number; body: Json }> {
    const res = await fetch(url, { headers: { 'user-agent': this.config.FOOD_USER_AGENT, accept: 'application/json' }, signal: AbortSignal.timeout(8000), redirect: 'follow' });
    const body = res.headers.get('content-type')?.includes('json') ? ((await res.json()) as Json) : {};
    return { status: res.status, body };
  }

  private async cached<T>(key: string, ttl: number, load: () => Promise<T>): Promise<T> {
    const [hit] = await this.db.query('select data, fetched_at from food_cache where key = $1', [key]);
    if (hit && this.now() - hit.fetched_at < ttl) return hit.data.v as T;
    try {
      const v = await load();
      await this.db.query('insert into food_cache (key, data, fetched_at) values ($1, $2::jsonb, $3) on conflict (key) do update set data = excluded.data, fetched_at = excluded.fetched_at', [key, JSON.stringify({ v }), this.now()]);
      return v;
    } catch (e) {
      // An old answer is better than none when the service is down.
      if (hit) return hit.data.v as T;
      throw e;
    }
  }

  async barcode(input: string): Promise<FoundFood | null> {
    const code = input.replace(/\D/g, '');
    if (code.length < 8 || code.length > 14) throw new Problem(422, 'bad-barcode', 'That doesn’t look like a product barcode.');
    return this.cached(`code:${code}`, 14 * DAY, async () => {
      let asked = false;
      if (this.config.OFF_ENABLED) {
        if (!this.products.take(this.now())) throw new Problem(503, 'busy', 'The food database is busy. Try again in a minute.');
        const r = await this.get(`${this.config.OFF_API}/api/v2/product/${code}.json?fields=${OFF_FIELDS}`);
        if (r.status !== 200 && r.status !== 404) throw new Problem(502, 'food-service', 'The food database didn’t answer. Try again, or add the food yourself.');
        asked = true;
        const food = r.body.product ? fromOff({ code, ...(r.body.product as Json) }) : null;
        if (food) return food;
      }
      if (this.config.USDA_API_KEY && this.usda.take(this.now())) {
        const r = await this.get(`${this.config.USDA_API}/foods/search?api_key=${encodeURIComponent(this.config.USDA_API_KEY)}&dataType=Branded&pageSize=5&query=${code}`);
        asked = true;
        const bare = code.replace(/^0+/, '');
        const match = ((r.body.foods ?? []) as Json[]).find((f) => str(f.gtinUpc).replace(/^0+/, '') === bare);
        const food = match ? fromFdc(match) : null;
        if (food) return food;
      }
      if (!asked) throw new Problem(501, 'foods-off', 'Barcode lookup is turned off on this server.');
      return null;
    });
  }

  /** Packaged foods by name. Each source can fail on its own without hiding the other. */
  async search(text: string): Promise<{ foods: FoundFood[]; partial: boolean }> {
    const q = text.trim().toLowerCase().replace(/\s+/g, ' ').slice(0, 80);
    const jobs: Promise<FoundFood[]>[] = [];
    if (this.config.OFF_ENABLED) {
      jobs.push(this.cached(`off:${q}`, 3 * DAY, async () => {
        if (!this.searches.take(this.now())) throw new Problem(503, 'busy', 'busy');
        const r = await this.get(`${this.config.OFF_SEARCH}/search?q=${encodeURIComponent(q)}&page_size=24&fields=${OFF_FIELDS}`);
        if (r.status !== 200) throw new Problem(502, 'food-service', 'unavailable');
        return ((r.body.hits ?? []) as Json[]).map(fromOff).filter((f): f is FoundFood => f !== null);
      }));
    }
    if (this.config.USDA_API_KEY) {
      jobs.push(this.cached(`fdc:${q}`, 7 * DAY, async () => {
        if (!this.usda.take(this.now())) throw new Problem(503, 'busy', 'busy');
        const r = await this.get(`${this.config.USDA_API}/foods/search?api_key=${encodeURIComponent(this.config.USDA_API_KEY!)}&dataType=Branded&pageSize=20&query=${encodeURIComponent(q)}`);
        if (r.status !== 200) throw new Problem(502, 'food-service', 'unavailable');
        return ((r.body.foods ?? []) as Json[]).map(fromFdc).filter((f): f is FoundFood => f !== null);
      }));
    }
    if (!jobs.length) throw new Problem(501, 'foods-off', 'Packaged food search is turned off on this server.');
    const done = await Promise.allSettled(jobs);
    if (done.every((d) => d.status === 'rejected')) throw new Problem(503, 'food-service', 'The packaged food database isn’t answering right now. You can still use the built-in foods or add your own.');
    const seen = new Set<string>();
    const foods = done.flatMap((d) => (d.status === 'fulfilled' ? d.value : [])).filter((f) => { const k = f.barcode?.replace(/^0+/, '') || `${f.name}|${f.brand}`.toLowerCase(); if (seen.has(k)) return false; seen.add(k); return true; });
    return { foods: foods.slice(0, 40), partial: done.some((d) => d.status === 'rejected') };
  }
}
