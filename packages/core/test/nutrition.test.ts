import { describe, expect, it } from 'vitest';
import {
  addDays, ALLERGENS, commonFood, dailyTargets, defaultProfile, defaultSettings, DIETS, dislikes, energyFloor, findRecipes, foodLogSchema, groceriesFor, groceryLabel, microRows, nutritionWeek, planDays, planMeals, plateBalance, profileSchema, recipeById, RECIPES, scale, suggestMeals, totals,
} from '../src/index.ts';

const person = (o: object) => profileSchema.parse({ weightKg: 70, heightCm: 172, birthYear: 1994, activity: 'light', days: [0, 2, 4], minutes: 45, ...o });
const S = defaultSettings();
const log = (o: object) => ({ id: 'x', ...foodLogSchema.parse({ day: '2026-03-02', meal: 'lunch', at: 1, name: 'Food', grams: 100, n: {}, ...o }) });

describe('daily guides', () => {
  it('gives a believable energy estimate with macros that add up', () => {
    const t = dailyTargets(person({ sex: 'female', goals: ['active'] }), S, 2026);
    expect(t.kcal).toBeGreaterThan(1900);
    expect(t.kcal).toBeLessThan(2500);
    expect(Math.abs(t.protein * 4 + t.carbs! * 4 + t.fat! * 9 - t.kcal!)).toBeLessThan(80);
    expect(t.fiber).toBeGreaterThanOrEqual(25);
  });
  it('never goes below the floor, however small the person or the custom target', () => {
    for (const sex of ['female', 'male', 'unspecified'] as const) for (const weightKg of [40, 55, 90, 140]) for (const birthYear of [1940, 1970, 2005]) {
      const p = person({ sex, weightKg, birthYear, activity: 'low', days: [0], minutes: 10 });
      expect(dailyTargets(p, S, 2026).kcal!).toBeGreaterThanOrEqual(energyFloor(sex));
      const custom = dailyTargets(p, { targets: { mode: 'custom', kcal: 900 } }, 2026);
      expect(custom.kcal!).toBeGreaterThanOrEqual(energyFloor(sex));
      expect(custom.raised).toBeDefined();
      expect(custom.why[0]).toMatch(/raised/);
    }
  });
  it('gives under-18s no calorie number', () => {
    const t = dailyTargets(person({ birthYear: 2011 }), { targets: { mode: 'custom', kcal: 1200 } }, 2026);
    expect(t.kcal).toBeUndefined();
    expect(t.source).toBe('general');
  });
  it('works without body measurements', () => {
    const t = dailyTargets(defaultProfile(), S, 2026);
    expect(t).toMatchObject({ source: 'general', protein: 80 });
    expect(t.kcal).toBeUndefined();
  });
});

describe('the day in food', () => {
  it('adds up, and keeps unknown values unknown', () => {
    expect(totals([log({ n: { kcal: 100, protein: 5 } }), log({ n: { kcal: 50 } })])).toEqual({ kcal: 150, protein: 5 });
    expect(totals([])).toEqual({});
  });
  it('counts produce from recipes by their real ingredients', () => {
    const p = plateBalance([log({ produce: 240 }), log({ group: 'fruit', grams: 160 })], { protein: 100, fiber: 30 }).parts[0]!;
    expect(p).toMatchObject({ id: 'produce', done: true });
    expect(plateBalance([], { protein: 100, fiber: 30 }).score).toBe(0);
  });
  it('says how much of the diary has data for a vitamin', () => {
    const rows = microRows([log({ n: { kcal: 300, iron: 3 } }), log({ n: { kcal: 100 } })]);
    expect(rows.find((r) => r.key === 'iron')).toMatchObject({ amount: 3, coverage: 0.75 });
    expect(rows.find((r) => r.key === 'sodium')!.limit).toBe(true);
  });
  it('only averages days that were really logged', () => {
    const days = planDays('2026-03-02', 7);
    const w = nutritionWeek([log({ n: { kcal: 500, protein: 50 } }), log({ n: { kcal: 500, protein: 50 } }), log({ day: '2026-03-03', n: { kcal: 90, protein: 1 } })], days, { protein: 100, fiber: 30 });
    expect(w).toMatchObject({ days: 1, avg: { protein: 100 }, proteinDays: 1 });
  });
});

describe('recipes and planning', () => {
  it('never lets a forbidden food through, for every diet and allergen', () => {
    for (const diet of DIETS) for (const a of ALLERGENS) {
      const p = { diet, allergens: [a], dislikes: [], budget: 'any' as const, cookMinutes: 45 };
      const plan = planMeals({ profile: p, targets: { protein: 110, kcal: 2200 }, days: planDays('2026-03-02', 7), seed: 5 });
      for (const e of plan.entries) {
        const r = recipeById(e.recipeId)!;
        expect(r.diets, `${diet} ${r.id}`).toContain(diet);
        expect(r.allergens, `${a} ${r.id}`).not.toContain(a);
        for (const i of r.ingredients) expect(commonFood(i.food)!.flags ?? [], `${r.id} ${i.food}`).not.toContain(a);
      }
    }
  });
  it('fills a week with variety, enough protein and no dish more than three times', () => {
    const days = planDays('2026-03-02', 7);
    const plan = planMeals({ profile: { diet: 'everything', allergens: [], dislikes: [], budget: 'any', cookMinutes: 40 }, targets: { protein: 120, kcal: 2300 }, days, seed: 9 });
    expect(plan.entries).toHaveLength(28);
    const count = new Map<string, number>();
    for (const e of plan.entries) count.set(e.recipeId, (count.get(e.recipeId) ?? 0) + 1);
    expect(Math.max(...count.values())).toBeLessThanOrEqual(3);
    expect(count.size).toBeGreaterThan(14);
    for (const d of days) {
      const n = plan.entries.filter((e) => e.day === d).map((e) => recipeById(e.recipeId)!.perServing);
      const protein = n.reduce((s, x) => s + x.protein!, 0);
      const kcal = n.reduce((s, x) => s + x.kcal!, 0);
      expect(protein).toBeGreaterThan(75);
      expect(kcal).toBeGreaterThan(1400);
    }
  });
  it('honours time, budget and dislikes', () => {
    const plan = planMeals({ profile: { diet: 'everything', allergens: [], dislikes: ['mushrooms', 'tuna'], budget: 'low', cookMinutes: 30 }, targets: { protein: 90 }, days: planDays('2026-03-02', 5), seed: 1 });
    for (const e of plan.entries) { const r = recipeById(e.recipeId)!; expect(r.minutes).toBeLessThanOrEqual(30); expect(r.cost).toBe(1); expect(r.ingredients.some((i) => ['mushrooms', 'tuna'].includes(i.food))).toBe(false); }
    expect(dislikes(RECIPES.find((r) => r.ingredients.some((i) => i.food === 'mushrooms'))!, ['mushroom'])).toBe(true);
  });
  it('adds up groceries across recipes and servings', () => {
    const a = recipeById('overnight-oats')!;
    const list = groceriesFor([{ recipeId: a.id, servings: 2 }, { recipeId: a.id, servings: 1 }]);
    const oats = a.ingredients.find((i) => i.food === 'oats')!;
    expect(list.find((g) => g.food === 'oats')!.grams).toBe(oats.grams * 3 / a.servings);
    expect(new Set(list.map((g) => g.food)).size).toBe(list.length);
    expect(groceryLabel('egg', 150)).toBe('3 eggs');
    expect(groceryLabel('banana', 118)).toBe('1 banana');
    expect(groceryLabel('chickpeas', 480)).toBe('2 tins');
    expect(groceryLabel('rice-dry', 1240)).toBe('1.2 kg');
    expect(groceryLabel('rice-dry', 454, 'imperial')).toBe('1 lb');
  });
  it('suggests meals with a reason that is true', () => {
    for (const s of suggestMeals({ profile: { diet: 'vegan', allergens: ['soy'], dislikes: [], budget: 'any', cookMinutes: 40 }, meal: 'dinner', proteinLeft: 60, fibreLeft: 20, mealsLeft: 1 })) {
      expect(s.recipe.diets).toContain('vegan');
      expect(s.recipe.allergens).not.toContain('soy');
      expect(s.why).not.toMatch(/undefined|NaN/);
    }
  });
  it('searches recipes by ingredient', () => {
    const found = findRecipes({ text: 'chickpeas' });
    expect(found.length).toBeGreaterThan(2);
    for (const r of found) expect(`${r.name} ${r.ingredients.map((i) => commonFood(i.food)!.name).join(' ')}`.toLowerCase()).toMatch(/chickpea/);
  });
  it('scales portions', () => { expect(scale({ kcal: 200, protein: 10 }, 0.5)).toEqual({ kcal: 100, protein: 5 }); expect(addDays('2026-02-28', 1)).toBe('2026-03-01'); });
});
