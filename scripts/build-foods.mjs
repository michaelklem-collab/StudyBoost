/**
 * Builds the food data from a USDA FoodData Central table.
 *
 *   node scripts/build-foods.mjs path/to/fooddata.csv
 *
 * Input: a CSV with one row per food and nutrients per 100 g (the `fooddata.csv` shipped with the
 * MIT-licensed `pyfooda` package, itself taken from USDA FoodData Central, which is public domain).
 * Output: `packages/core/src/foods/common.json` (everyday foods, bundled) and
 *         `apps/web/public/data/foods.json` (the full table, loaded when you search).
 * Blank nutrient cells stay unknown (null). They are never written as zero.
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const input = process.argv[2];
if (!input) throw new Error('Pass the path to fooddata.csv');

function* parseCsv(text) {
  let row = [], cell = '', quoted = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c === '"') { if (text[i + 1] === '"') { cell += '"'; i++; } else quoted = false; } else cell += c;
    } else if (c === '"') quoted = true;
    else if (c === ',') { row.push(cell); cell = ''; }
    else if (c === '\n') { row.push(cell); yield row; row = []; cell = ''; }
    else if (c !== '\r') cell += c;
  }
  if (cell || row.length) { row.push(cell); yield row; }
}

const it = parseCsv(readFileSync(input, 'utf8'));
const header = it.next().value;
const at = (name) => { const i = header.indexOf(name); if (i < 0) throw new Error(`Missing column ${name}`); return i; };

/** Order must match NUTRIENT_KEYS in packages/core/src/foods/nutrients.ts. */
const one = (name, dp) => { const i = at(name); return (r) => num(r[i], dp); };
const sum = (names, dp) => { const is = names.map(at); return (r) => { const v = is.map((i) => num(r[i], 6)).filter((x) => x !== null); return v.length ? round(v.reduce((a, b) => a + b, 0), dp) : null; }; };
const first = (names, dp) => { const is = names.map(at); return (r) => { for (const i of is) { const v = num(r[i], dp); if (v !== null) return v; } return null; }; };
const round = (n, dp) => Number(n.toFixed(dp));
const num = (s, dp) => { if (s === undefined || s.trim() === '') return null; const n = Number(s); return Number.isFinite(n) && n >= 0 ? round(n, dp) : null; };

const NUTRIENTS = {
  kcal: one('Energy', 0), protein: one('Protein', 1), carbs: one('Carbohydrate', 1), fat: one('Total fat', 1),
  fiber: first(['Fiber', 'Fiber (AOAC 2011.25)'], 1), sugar: first(['Total Sugars', 'Sugars, Total'], 1),
  satFat: one('Fatty acids, total saturated', 1), omega3: sum(['EPA', 'DHA'], 2), cholesterol: one('Cholesterol', 0),
  sodium: one('Sodium', 0), potassium: one('Potassium', 0), calcium: one('Calcium', 0), iron: one('Iron', 1),
  magnesium: one('Magnesium', 0), zinc: one('Zinc', 1), phosphorus: one('Phosphorus', 0), selenium: one('Selenium', 1),
  vitA: one('Vitamin A, RAE', 0), vitC: one('Vitamin C', 1), vitD: one('Vitamin D (D2 + D3)', 1), vitE: one('Vitamin E', 1),
  vitK: one('Vitamin K1', 1), b1: one('Thiamin', 2), b2: one('Riboflavin', 2), b3: one('Niacin', 1), b6: one('Vitamin B-6', 2),
  folate: one('Folate, total', 0), b12: one('Vitamin B-12', 2), choline: one('Choline', 0),
};
const TYPES = { survey_fndds_food: 0, foundation_food: 1, sr_legacy_food: 2 };
const [T, N, C, PU, PG] = ['data_type', 'foodName', 'food_category', 'portion_unit_name', 'portion_gram_weight'].map(at);

const rows = [];
for (const r of it) {
  if (!(r[T] in TYPES)) continue;
  const n = Object.values(NUTRIENTS).map((f) => f(r));
  // Foundation foods sometimes omit energy. Derive it from the macros the same way labels do.
  if (n[0] === null && n[1] !== null && n[2] !== null && n[3] !== null) n[0] = Math.round(n[1] * 4 + n[2] * 4 + n[3] * 9);
  if (n[0] === null) continue;
  rows.push({ name: r[N].trim().replace(/\s+/g, ' '), type: TYPES[r[T]], cat: r[C].trim(), n, unit: r[PU], grams: num(r[PG], 1) });
}
const known = (r) => r.n.filter((x) => x !== null).length;
const byName = new Map();
for (const r of rows) { const p = byName.get(r.name); if (!p || known(r) > known(p)) byName.set(r.name, r); }

// --- Everyday foods
const problems = [];
const seen = new Set();
const common = readFileSync(join(root, 'scripts/foods-curated.txt'), 'utf8').split('\n').filter((l) => l.trim() && !l.startsWith('#')).map((line) => {
  const [id, name, source, group, portions, aliases = '', flags = ''] = line.split('|').map((s) => s.trim());
  if (seen.has(id)) problems.push(`Duplicate id ${id}`);
  seen.add(id);
  // "Row", "Row*0.18" (scaled, for example dry to cooked) or "Row + Other row*0.8" (fills gaps only).
  const [main, fill] = source.split(' + ').map((p) => p.trim().split('*'));
  const [usda, factor] = main;
  const row = byName.get(usda);
  const extra = fill ? byName.get(fill[0]) : null;
  if (!row || (fill && !extra)) { problems.push(`No USDA row for ${id}: ${source}`); return null; }
  const k = factor ? Number(factor) : 1;
  const nutrients = row.n.map((v, i) => (v !== null ? round(v * k, 2) : extra && extra.n[i] !== null ? round(extra.n[i] * Number(fill[1] ?? 1), 2) : null));
  const parsed = portions.split(';').map((p) => { const i = p.lastIndexOf('='); return [p.slice(0, i).trim(), Number(p.slice(i + 1))]; });
  if (parsed.some(([l, g]) => !l || !(g > 0))) problems.push(`Bad portion for ${id}`);
  return { id, name, group, usda, n: nutrients, portions: parsed, aliases: aliases ? aliases.split(',').map((s) => s.trim()) : [], flags: flags ? flags.split(/\s+/) : [], ...(factor ? { derived: true } : {}) };
});
if (problems.length) { console.error(problems.join('\n')); process.exit(1); }

const keys = Object.keys(NUTRIENTS);
writeFileSync(join(root, 'packages/core/src/foods/common.json'), `{"keys":${JSON.stringify(keys)},"foods":[\n${common.map((c) => JSON.stringify(c)).join(',\n')}\n]}\n`);

// --- The full table
const cats = [...new Set(rows.map((r) => r.cat))].sort();
const skip = new Set(common.filter((c) => !c.derived).map((c) => c.usda));
const list = [...byName.values()].filter((r) => !skip.has(r.name)).sort((a, b) => a.type - b.type || a.name.localeCompare(b.name));
const slim = (n) => { const a = [...n]; while (a.length && a[a.length - 1] === null) a.pop(); return a; };
const out = {
  source: 'USDA FoodData Central: FNDDS survey foods, Foundation Foods and SR Legacy (public domain). Values per 100 g.',
  keys, cats,
  foods: list.map((r) => {
    const portion = r.grams && r.grams > 0.5 && r.grams < 1500 ? [r.unit && r.unit !== 'undetermined' ? `1 ${r.unit.toLowerCase()}` : '1 serving', r.grams] : null;
    return portion ? [r.name, r.type, cats.indexOf(r.cat), slim(r.n), portion[0], portion[1]] : [r.name, r.type, cats.indexOf(r.cat), slim(r.n)];
  }),
};
mkdirSync(join(root, 'apps/web/public/data'), { recursive: true });
const json = JSON.stringify(out);
writeFileSync(join(root, 'apps/web/public/data/foods.json'), json);
const gaps = common.map((c) => [c.id, c.n.filter((x) => x === null).length]).filter((x) => x[1] > 5);
if (gaps.length) console.log('Everyday foods with several unknown nutrients:', gaps.map((g) => g.join(' ')).join(', '));
console.log(`${common.length} everyday foods, ${out.foods.length} more in the full table (${(json.length / 1024).toFixed(0)} KB)`);
