// Rebuilds js/mapdata.js from Natural Earth (public domain).
// Usage: node tools/build-map.mjs <folder with the Natural Earth geojson files> <path to mapshaper's bin>
// Coordinates are written in kilometres on a conic projection centred on eastern Ukraine.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [src, mapshaper] = process.argv.slice(2);
const read = (f) => JSON.parse(readFileSync(join(src, f), 'utf8'));
const rad = Math.PI / 180;
const [p1, p2, lat0, lon0] = [46 * rad, 54 * rad, 49 * rad, 34 * rad];
const t = (p) => Math.tan(Math.PI / 4 + p / 2);
const n = Math.log(Math.cos(p1) / Math.cos(p2)) / Math.log(t(p2) / t(p1));
const F = (Math.cos(p1) * t(p1) ** n) / n;
const rho0 = F / t(lat0) ** n;
const proj = ([lon, lat]) => {
  const r = F / t(lat * rad) ** n;
  const a = n * (lon * rad - lon0);
  return [Math.round(6371 * r * Math.sin(a)), Math.round(6371 * (r * Math.cos(a) - rho0))];
};

const IDS = {
  Chernihiv: 'chernihiv', Volyn: 'volyn', Rivne: 'rivne', Zhytomyr: 'zhytomyr', Kyiv: 'kyiv', Zakarpattia: 'zakarpattia',
  Chernivtsi: 'chernivtsi', 'Ivano-Frankivsk': 'ivano', Odessa: 'odesa', Vinnytsia: 'vinnytsia', Lviv: 'lviv', Sumy: 'sumy',
  Kharkiv: 'kharkiv', Luhansk: 'luhansk', Donetsk: 'donetsk', Kherson: 'kherson', Zaporizhzhia: 'zaporizhzhia', Mykolaiv: 'mykolaiv',
  Poltava: 'poltava', Khmelnytskyi: 'khmelnytskyi', Ternopil: 'ternopil', Dnipropetrovsk: 'dnipro', Cherkasy: 'cherkasy',
  Kirovohrad: 'kirovohrad', 'Autonomous Republic of Crimea': 'crimea', Sevastopol: 'crimea',
  Bryansk: 'bryansk', Kursk: 'kursk', Belgorod: 'belgorod', Voronezh: 'voronezh', Rostov: 'rostov', 'Krasnodar Krai': 'krasnodar', 'Republic of Adygea': 'krasnodar',
};
const admin = read('ne_10m_admin_1_states_provinces.geojson');
const feats = [];
for (const f of admin.features) {
  const p = f.properties;
  if (p.adm0_a3 !== 'UKR' && p.adm0_a3 !== 'RUS') continue;
  if (p.adm0_a3 === 'RUS' && !(p.longitude > 19 && p.longitude < 56 && p.latitude < 64)) continue;
  const id = IDS[p.name_en];
  feats.push({ type: 'Feature', geometry: f.geometry, properties: { id: id || 'ru:' + p.name_en } });
}
writeFileSync(join(src, 'a.json'), JSON.stringify({ type: 'FeatureCollection', features: feats }));
execFileSync('node', [mapshaper, join(src, 'a.json'), '-clip', 'bbox=17,42.3,53,58.5', '-dissolve2', 'id', '-simplify', '9%', 'keep-shapes', '-filter-islands', 'min-area=60km2', '-o', join(src, 'b.json')]);
execFileSync('node', [mapshaper, join(src, 'ne_50m_admin_0_countries.geojson'), '-filter', '"RUS,UKR".indexOf(ADM0_A3)<0', '-clip', 'bbox=14,40.5,55,60', '-filter-fields', 'NAME', '-simplify', '45%', 'keep-shapes', '-o', join(src, 'c.json')]);

const rings = (g) => (g.type === 'Polygon' ? [g.coordinates] : g.coordinates).flat().map((r) => {
  const out = [];
  for (const c of r) { const q = proj(c); const l = out.at(-1); if (!l || l[0] !== q[0] || l[1] !== q[1]) out.push(q); }
  return out.flat();
}).filter((r) => r.length >= 8);
const regions = {}, back = [], land = [];
for (const f of JSON.parse(readFileSync(join(src, 'b.json'))).features) {
  if (f.properties.id.startsWith('ru:')) back.push(...rings(f.geometry)); else regions[f.properties.id] = rings(f.geometry);
}
for (const f of JSON.parse(readFileSync(join(src, 'c.json'))).features) if (f.geometry) land.push({ n: f.properties.NAME, r: rings(f.geometry) });

const rivers = [];
const want = new Set(['Dnipro', 'Desna', 'Donets', 'Don', 'Southern Bug', 'Dniester', 'Pripyat', 'Seym', 'Oka', 'Kuban', 'Danube', 'Prut']);
for (const f of read('ne_10m_rivers_lake_centerlines.geojson').features) {
  if (!want.has(f.properties.name)) continue;
  for (const l of f.geometry.type === 'LineString' ? [f.geometry.coordinates] : f.geometry.coordinates) {
    const pts = l.filter((c) => c[0] > 20 && c[0] < 48 && c[1] > 43 && c[1] < 57).filter((_, i, a) => i % 3 === 0 || i === a.length - 1).map(proj);
    if (pts.length > 1) rivers.push({ n: f.properties.name, p: pts.flat() });
  }
}

// name, lon, lat, size (3 = national hub), region, base: a air, n naval, d depot, i industry
const CITIES = [
  ['Kyiv', 30.52, 50.45, 3, 'kyiv', 'adi'], ['Kharkiv', 36.25, 49.99, 3, 'kharkiv', 'di'], ['Odesa', 30.72, 46.48, 3, 'odesa', 'nd'],
  ['Dnipro', 35.04, 48.46, 3, 'dnipro', 'di'], ['Lviv', 24.03, 49.84, 3, 'lviv', 'ad'], ['Zaporizhzhia', 35.14, 47.84, 2, 'zaporizhzhia', 'i'],
  ['Kryvyi Rih', 33.39, 47.91, 2, 'dnipro', 'i'], ['Mykolaiv', 32.0, 46.97, 2, 'mykolaiv', 'an'], ['Kherson', 32.61, 46.64, 2, 'kherson', ''],
  ['Donetsk', 37.8, 48.01, 3, 'donetsk', 'di'], ['Mariupol', 37.55, 47.1, 2, 'donetsk', 'i'], ['Kramatorsk', 37.56, 48.74, 1, 'donetsk', 'd'],
  ['Luhansk', 39.31, 48.57, 2, 'luhansk', 'd'], ['Sievierodonetsk', 38.49, 48.95, 1, 'luhansk', ''], ['Melitopol', 35.37, 46.85, 1, 'zaporizhzhia', 'a'],
  ['Simferopol', 34.1, 44.95, 2, 'crimea', 'ad'], ['Sevastopol', 33.53, 44.62, 2, 'crimea', 'n'], ['Kerch', 36.47, 45.36, 1, 'crimea', ''],
  ['Poltava', 34.55, 49.59, 2, 'poltava', 'ad'], ['Sumy', 34.8, 50.91, 2, 'sumy', ''], ['Chernihiv', 31.29, 51.5, 2, 'chernihiv', ''],
  ['Zhytomyr', 28.66, 50.25, 1, 'zhytomyr', 'a'], ['Vinnytsia', 28.47, 49.23, 2, 'vinnytsia', 'ad'], ['Khmelnytskyi', 26.99, 49.42, 1, 'khmelnytskyi', 'a'],
  ['Rivne', 26.25, 50.62, 1, 'rivne', ''], ['Lutsk', 25.33, 50.75, 1, 'volyn', ''], ['Ternopil', 25.59, 49.55, 1, 'ternopil', ''],
  ['Ivano-Frankivsk', 24.71, 48.92, 1, 'ivano', ''], ['Uzhhorod', 22.29, 48.62, 1, 'zakarpattia', ''], ['Chernivtsi', 25.94, 48.29, 1, 'chernivtsi', ''],
  ['Cherkasy', 32.06, 49.44, 1, 'cherkasy', ''], ['Kropyvnytskyi', 32.26, 48.51, 1, 'kirovohrad', 'd'],
  ['Moscow', 37.62, 55.75, 3, '', 'ai'], ['Smolensk', 32.05, 54.78, 1, '', ''], ['Bryansk', 34.36, 53.24, 1, 'bryansk', 'd'], ['Kursk', 36.19, 51.73, 2, 'kursk', 'ad'],
  ['Belgorod', 36.58, 50.6, 2, 'belgorod', 'd'], ['Voronezh', 39.2, 51.66, 2, 'voronezh', 'adi'], ['Rostov-on-Don', 39.71, 47.23, 3, 'rostov', 'adi'],
  ['Krasnodar', 38.98, 45.04, 2, 'krasnodar', 'ad'], ['Novorossiysk', 37.77, 44.72, 1, 'krasnodar', 'n'], ['Volgograd', 44.51, 48.71, 2, '', 'i'],
  ['Saratov', 46.03, 51.53, 1, '', 'a'], ['Tula', 37.62, 54.19, 1, '', 'i'], ['Minsk', 27.56, 53.9, 3, '', ''], ['Homel', 31.0, 52.43, 1, '', ''],
  ['Warsaw', 21.01, 52.23, 3, '', ''], ['Chișinău', 28.86, 47.01, 2, '', ''], ['Bucharest', 26.1, 44.43, 3, '', ''], ['Vilnius', 25.28, 54.69, 2, '', ''], ['Rzeszów', 22.0, 50.04, 1, '', ''],
];
const RAIL = 'Rzeszów-Lviv,Lviv-Ternopil,Ternopil-Khmelnytskyi,Khmelnytskyi-Vinnytsia,Vinnytsia-Kyiv,Lviv-Rivne,Rivne-Zhytomyr,Zhytomyr-Kyiv,Lutsk-Rivne,Lviv-Ivano-Frankivsk,Ivano-Frankivsk-Chernivtsi,Lviv-Uzhhorod,Kyiv-Poltava,Poltava-Kharkiv,Kyiv-Chernihiv,Kyiv-Sumy,Sumy-Kharkiv,Kyiv-Cherkasy,Cherkasy-Dnipro,Vinnytsia-Odesa,Odesa-Mykolaiv,Mykolaiv-Kherson,Kropyvnytskyi-Mykolaiv,Cherkasy-Kropyvnytskyi,Kropyvnytskyi-Kryvyi Rih,Kryvyi Rih-Dnipro,Poltava-Dnipro,Dnipro-Zaporizhzhia,Dnipro-Kramatorsk,Kharkiv-Kramatorsk,Kramatorsk-Donetsk,Zaporizhzhia-Melitopol,Melitopol-Simferopol,Kherson-Simferopol,Simferopol-Sevastopol,Simferopol-Kerch,Kerch-Krasnodar,Donetsk-Mariupol,Donetsk-Luhansk,Donetsk-Rostov-on-Don,Luhansk-Rostov-on-Don,Sievierodonetsk-Luhansk,Kramatorsk-Sievierodonetsk,Kharkiv-Belgorod,Belgorod-Kursk,Kursk-Bryansk,Bryansk-Smolensk,Belgorod-Voronezh,Kursk-Voronezh,Voronezh-Rostov-on-Don,Rostov-on-Don-Krasnodar,Krasnodar-Novorossiysk,Kursk-Tula,Tula-Moscow,Voronezh-Moscow,Smolensk-Moscow,Smolensk-Minsk,Volgograd-Rostov-on-Don,Saratov-Voronezh,Saratov-Volgograd,Warsaw-Rzeszów,Minsk-Homel,Homel-Chernihiv,Chișinău-Odesa,Bryansk-Moscow';
const names = CITIES.map((c) => c[0]);
const rail = RAIL.split(',').map((s) => {
  for (const a of names) if (s.startsWith(a + '-') && names.includes(s.slice(a.length + 1))) return [names.indexOf(a), names.indexOf(s.slice(a.length + 1))];
  throw new Error('rail ' + s);
});
// Rough, simplified areas held by Russia at each start date. Crimea is added in full by the engine.
const DON = [[38, 46.8], [37.85, 47.08], [37.7, 47.35], [37.5, 47.7], [37.55, 47.95], [37.72, 48.1], [38, 48.25], [38.3, 48.45], [38.6, 48.6], [39, 48.72], [39.5, 48.68], [40.3, 48.6], [40.5, 47]];
const SOUTH = [[31.3, 46.2], [31.5, 46.52], [32.3, 46.56], [32.9, 46.7], [33.35, 46.8], [33.6, 47.1], [34.1, 47.4], [34.6, 47.5], [35.1, 47.47], [35.6, 47.5], [36.3, 47.58], [36.8, 47.7], [37.2, 47.75]];
const E = [[41, 50.2], [41, 46.5], [37, 45.8], [35.2, 45], [33, 45.5]];
const fronts = {
  y22: [DON],
  n22: [[...SOUTH, [37.5, 47.95], [37.68, 48.15], [37.95, 48.35], [38.05, 48.6], [38.12, 48.9], [38, 49.2], [37.92, 49.6], [37.85, 50.1], ...E]],
  j24: [[...SOUTH, [37.45, 47.95], [37.58, 48.15], [37.78, 48.38], [37.83, 48.62], [38.02, 48.9], [37.9, 49.2], [37.82, 49.6], [37.75, 50.1], ...E]],
};
for (const k in fronts) fronts[k] = fronts[k].map((r) => r.map(proj).flat());
const cities = CITIES.map(([nm, lo, la, s, r, b]) => ({ n: nm, p: proj([lo, la]), s, r, b }));
const data = { regions, back, land, rivers, cities, rail, fronts };
writeFileSync(new URL('../js/mapdata.js', import.meta.url), '// Generated by tools/build-map.mjs from Natural Earth (public domain). Do not edit by hand.\nglobalThis.TW = globalThis.TW || {};\nTW.map = {\n' + Object.entries(data).map(([k, v]) => `${k}: ${JSON.stringify(v)}`).join(',\n') + '\n};\n');
console.log(Object.keys(regions).length, 'regions', land.length, 'countries', rivers.length, 'rivers');
