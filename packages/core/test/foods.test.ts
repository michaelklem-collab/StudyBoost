import { describe, expect, it } from 'vitest';
import raw from '../src/foods/common.json' with { type: 'json' };
import { COMMON_FOODS, NUTRIENT_KEYS, commonFood, coverage, searchFoods } from '../src/foods/index.ts';
import { RECIPES, SWAPS, swapsFor } from '../src/foods/recipes.ts';
import { DIETS, MEALS } from '../src/model/enums.ts';

describe('food data', () => {
  it('lines up with the nutrient keys the app reads', () => expect(raw.keys).toEqual([...NUTRIENT_KEYS]));
  it('has believable energy for its macros', () => {
    for (const f of COMMON_FOODS) {
      const { kcal = 0, protein = 0, carbs = 0, fat = 0, fiber = 0 } = f.per100;
      expect(protein + carbs + fat, f.id).toBeLessThanOrEqual(103);
      if (kcal > 60 && f.group !== 'extra' && !['wine', 'beer'].includes(f.id)) expect(Math.abs(protein * 4 + (carbs - fiber) * 4 + fiber * 2 + fat * 9 - kcal) / kcal, f.id).toBeLessThan(0.3);
    }
  });
  it('flags obvious allergens', () => {
    for (const [id, flag] of [['cheddar', 'milk'], ['egg', 'egg'], ['tofu', 'soy'], ['bread-whole', 'wheat'], ['salmon-raw', 'fish'], ['almonds', 'tree-nut'], ['peanut-butter', 'peanut'], ['tahini', 'sesame'], ['shrimp', 'shellfish']] as const)
      expect(commonFood(id)!.flags, id).toContain(flag);
  });
  it('finds what people mean', () => {
    const top = (q: string) => searchFoods(q)[0]!.id;
    expect(top('rice')).toBe('rice-white');
    expect(top('banana')).toBe('banana');
    expect(top('chicken breast')).toBe('chicken-breast');
    expect(top('eggs')).toBe('egg');
    expect(['shrimp', 'shrimp-raw']).toContain(top('prawns'));
  });
  it('treats unknown values as unknown', () => {
    expect(coverage([{ kcal: 100, iron: 1 }, { kcal: 100 }], 'iron')).toBe(0.5);
  });
});

describe('recipes', () => {
  it('uses only foods that exist and sensible portions', () => {
    expect(RECIPES.length).toBeGreaterThanOrEqual(60);
    expect(new Set(RECIPES.map((r) => r.id)).size).toBe(RECIPES.length);
    for (const r of RECIPES) {
      for (const i of r.ingredients) {
        expect(commonFood(i.food), `${r.id}: ${i.food}`).toBeDefined();
        expect(i.grams, `${r.id}: ${i.food}`).toBeGreaterThan(0);
        expect(i.label.length, `${r.id}: ${i.food}`).toBeGreaterThan(0);
      }
      const k = r.perServing.kcal!;
      if (r.meals.includes('snack')) { expect(k, r.id).toBeGreaterThan(110); expect(k, r.id).toBeLessThan(520); }
      else { expect(k, r.id).toBeGreaterThan(230); expect(k, r.id).toBeLessThan(950); }
      expect(r.steps.length, r.id).toBeGreaterThan(0);
    }
  });
  it('covers every meal for every way of eating', () => {
    for (const d of DIETS) for (const m of MEALS) expect(RECIPES.filter((r) => r.diets.includes(d) && r.meals.includes(m)).length, `${d} ${m}`).toBeGreaterThanOrEqual(4);
  });
  it('never calls a recipe vegan if it has an animal ingredient', () => {
    for (const r of RECIPES.filter((x) => x.diets.includes('vegan'))) for (const i of r.ingredients)
      for (const bad of ['meat', 'fish', 'shellfish', 'milk', 'egg', 'honey']) expect(commonFood(i.food)!.flags, `${r.id}: ${i.food}`).not.toContain(bad);
  });
  it('offers swaps that exist and respect allergies', () => {
    for (const [from, list] of Object.entries(SWAPS)) { expect(commonFood(from), from).toBeDefined(); for (const [to] of list) expect(commonFood(to), `${from} → ${to}`).toBeDefined(); }
    expect(swapsFor('peanut-butter', { avoid: ['peanut', 'tree-nut'] }).every((s) => !s.food.flags?.includes('tree-nut'))).toBe(true);
    expect(swapsFor('milk-semi', { diet: 'vegan' }).map((s) => s.food.id)).toContain('soy-milk');
  });
});
