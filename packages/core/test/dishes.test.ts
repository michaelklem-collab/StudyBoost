import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { dishFood, type FoodTable } from '../src/index.ts';

const table = JSON.parse(readFileSync(new URL('../../../apps/web/public/data/foods.json', import.meta.url), 'utf8')) as FoodTable;
const at = (d: string) => { const r = dishFood(d, table); return r && [r.food.name, r.close] as const; };
const raw = readFileSync(new URL('../../../apps/web/public/data/dishes.bin', import.meta.url));
const names = (JSON.parse(raw.subarray(4, 4 + raw.readUInt32LE(0)).toString()) as { names: string[] }).names.filter(Boolean);

describe('foods for a dish seen in a photo', () => {
  it('finds common dishes', () => {
    expect(at('Lasagne')).toEqual(['Lasagna with meat', true]);
    expect(at('Sushi')![0]).toMatch(/sushi/i);
    expect(at('Spaghetti')![0]).not.toMatch(/squash/i);
    expect(at('Ramen')![0]).toMatch(/soup/i);
  });
  it('says when it only knows the kind of dish', () => {
    expect(at('Nasi lemak')).toEqual(['Fried rice', false]);
  });
  it('gives nothing rather than something wrong', () => {
    expect(at('Pap')?.[0] ?? '').not.toMatch(/paprika/i);
    expect(at('Not a dish at all')).toBeUndefined();
  });
  it('gives every match a believable portion', () => {
    const got = names.filter((_, i) => i % 9 === 0).map((n) => ({ n, r: dishFood(n, table) })).filter((x) => x.r);
    expect(got.length).toBeGreaterThan(40);
    for (const { n, r } of got) { expect(r!.grams, n).toBeGreaterThanOrEqual(30); expect(r!.grams, n).toBeLessThanOrEqual(600); }
  }, 20_000);
});
