/** Order matches the arrays in the food data files. All values are per 100 g. */
export const NUTRIENT_KEYS = [
  'kcal', 'protein', 'carbs', 'fat', 'fiber', 'sugar', 'satFat', 'omega3', 'cholesterol', 'sodium', 'potassium', 'calcium',
  'iron', 'magnesium', 'zinc', 'phosphorus', 'selenium', 'vitA', 'vitC', 'vitD', 'vitE', 'vitK', 'b1', 'b2', 'b3', 'b6',
  'folate', 'b12', 'choline',
] as const;
export type Nutrient = (typeof NUTRIENT_KEYS)[number];

/** A missing key means the value is unknown, which is different from zero. */
export type Nutrition = Partial<Record<Nutrient, number>>;

export interface NutrientInfo {
  label: string;
  unit: 'kcal' | 'g' | 'mg' | 'µg';
  /** Adult Daily Value (US FDA), except omega-3, which uses the EFSA intake for EPA + DHA. */
  daily?: number;
  /** `limit` for things most people do well to keep an eye on rather than chase. */
  kind: 'energy' | 'macro' | 'mineral' | 'vitamin' | 'limit';
  dp: number;
  from?: string;
}

export const NUTRIENT_INFO: Record<Nutrient, NutrientInfo> = {
  kcal: { label: 'Energy', unit: 'kcal', kind: 'energy', dp: 0 },
  protein: { label: 'Protein', unit: 'g', kind: 'macro', dp: 0 },
  carbs: { label: 'Carbs', unit: 'g', kind: 'macro', dp: 0 },
  fat: { label: 'Fat', unit: 'g', kind: 'macro', dp: 0 },
  fiber: { label: 'Fibre', unit: 'g', daily: 28, kind: 'macro', dp: 0, from: 'Beans, oats, berries, wholegrains, vegetables' },
  sugar: { label: 'Total sugars', unit: 'g', kind: 'limit', dp: 0 },
  satFat: { label: 'Saturated fat', unit: 'g', daily: 20, kind: 'limit', dp: 0 },
  omega3: { label: 'Omega-3 (EPA + DHA)', unit: 'g', daily: 0.25, kind: 'vitamin', dp: 2, from: 'Salmon, sardines, mackerel' },
  cholesterol: { label: 'Cholesterol', unit: 'mg', kind: 'limit', dp: 0 },
  sodium: { label: 'Sodium', unit: 'mg', daily: 2300, kind: 'limit', dp: 0 },
  potassium: { label: 'Potassium', unit: 'mg', daily: 4700, kind: 'mineral', dp: 0, from: 'Potatoes, beans, bananas, yogurt' },
  calcium: { label: 'Calcium', unit: 'mg', daily: 1300, kind: 'mineral', dp: 0, from: 'Yogurt, milk, tofu set with calcium, kale' },
  iron: { label: 'Iron', unit: 'mg', daily: 18, kind: 'mineral', dp: 1, from: 'Lentils, red meat, spinach, tofu' },
  magnesium: { label: 'Magnesium', unit: 'mg', daily: 420, kind: 'mineral', dp: 0, from: 'Pumpkin seeds, almonds, oats, beans' },
  zinc: { label: 'Zinc', unit: 'mg', daily: 11, kind: 'mineral', dp: 1, from: 'Beef, pumpkin seeds, chickpeas, yogurt' },
  phosphorus: { label: 'Phosphorus', unit: 'mg', daily: 1250, kind: 'mineral', dp: 0, from: 'Fish, dairy, meat, beans' },
  selenium: { label: 'Selenium', unit: 'µg', daily: 55, kind: 'mineral', dp: 0, from: 'Tuna, eggs, pasta, turkey' },
  vitA: { label: 'Vitamin A', unit: 'µg', daily: 900, kind: 'vitamin', dp: 0, from: 'Sweet potato, carrots, spinach' },
  vitC: { label: 'Vitamin C', unit: 'mg', daily: 90, kind: 'vitamin', dp: 0, from: 'Peppers, citrus, strawberries, broccoli' },
  vitD: { label: 'Vitamin D', unit: 'µg', daily: 20, kind: 'vitamin', dp: 1, from: 'Oily fish, eggs, fortified milk, sunlight' },
  vitE: { label: 'Vitamin E', unit: 'mg', daily: 15, kind: 'vitamin', dp: 1, from: 'Almonds, sunflower seeds, olive oil' },
  vitK: { label: 'Vitamin K', unit: 'µg', daily: 120, kind: 'vitamin', dp: 0, from: 'Kale, spinach, broccoli' },
  b1: { label: 'Thiamin (B1)', unit: 'mg', daily: 1.2, kind: 'vitamin', dp: 2, from: 'Pork, wholegrains, beans' },
  b2: { label: 'Riboflavin (B2)', unit: 'mg', daily: 1.3, kind: 'vitamin', dp: 2, from: 'Milk, yogurt, eggs' },
  b3: { label: 'Niacin (B3)', unit: 'mg', daily: 16, kind: 'vitamin', dp: 1, from: 'Chicken, tuna, peanuts' },
  b6: { label: 'Vitamin B6', unit: 'mg', daily: 1.7, kind: 'vitamin', dp: 2, from: 'Chickpeas, chicken, bananas' },
  folate: { label: 'Folate', unit: 'µg', daily: 400, kind: 'vitamin', dp: 0, from: 'Lentils, spinach, asparagus' },
  b12: { label: 'Vitamin B12', unit: 'µg', daily: 2.4, kind: 'vitamin', dp: 1, from: 'Fish, meat, eggs, dairy, fortified plant milk' },
  choline: { label: 'Choline', unit: 'mg', daily: 550, kind: 'vitamin', dp: 0, from: 'Eggs, chicken, soybeans' },
};

export const fromArray = (a: readonly (number | null)[]): Nutrition => {
  const out: Nutrition = {};
  NUTRIENT_KEYS.forEach((k, i) => { const v = a[i]; if (v !== null && v !== undefined) out[k] = v; });
  return out;
};

export const scale = (n: Nutrition, by: number): Nutrition => {
  const out: Nutrition = {};
  for (const k of NUTRIENT_KEYS) if (n[k] !== undefined) out[k] = n[k]! * by;
  return out;
};

export const addNutrition = (list: readonly Nutrition[]): Nutrition => {
  const out: Nutrition = {};
  for (const n of list) for (const k of NUTRIENT_KEYS) if (n[k] !== undefined) out[k] = (out[k] ?? 0) + n[k]!;
  return out;
};

/** How much of the energy comes from foods with a value for this nutrient. Low coverage means "don't read much into it". */
export const coverage = (list: readonly Nutrition[], k: Nutrient): number => {
  const total = list.reduce((s, n) => s + (n.kcal ?? 0), 0);
  return total ? list.reduce((s, n) => s + (n[k] !== undefined ? n.kcal ?? 0 : 0), 0) / total : 0;
};

export const formatNutrient = (k: Nutrient, v: number | undefined): string => {
  if (v === undefined) return '–';
  const i = NUTRIENT_INFO[k];
  const dp = v >= 100 ? 0 : i.dp;
  return `${dp ? Number(v.toFixed(dp)) : Math.round(v).toLocaleString('en-US')} ${i.unit}`;
};
