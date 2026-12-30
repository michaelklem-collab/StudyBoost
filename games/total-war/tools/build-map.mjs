// Rebuilds js/mapdata.js from Natural Earth (public domain).
// Also writes js/places.js: settlements from GeoNames (CC BY 4.0, through the npm package all-the-cities), roads and urban areas.
// Usage: node tools/build-map.mjs <folder with the Natural Earth geojson files> <node_modules folder with mapshaper and all-the-cities>
// Coordinates are written in kilometres on a conic projection centred on eastern Ukraine.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join, resolve } from 'node:path';

const [src, mods] = process.argv.slice(2);
const mapshaper = join(mods, 'mapshaper/bin/mapshaper');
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
const J26 = [[31.3, 46.2], [31.5, 46.52], [32.3, 46.56], [32.9, 46.7], [33.35, 46.8], [33.6, 47.1], [34.1, 47.4], [34.6, 47.52], [35.1, 47.52], [35.35, 47.6], [35.75, 47.52], [36.1, 47.6], [36.28, 47.72], [36.25, 47.95], [36.45, 48.08], [36.75, 48.1], [36.95, 48.22], [37.12, 48.33], [37.25, 48.44], [37.38, 48.33], [37.55, 48.38], [37.7, 48.47], [37.82, 48.62], [37.9, 48.75], [37.88, 48.9], [37.95, 48.98], [37.82, 49.15], [37.68, 49.4], [37.58, 49.7], [37.7, 49.9], [37.6, 50.15], [37.6, 50.6]];
const POCKETS = [[[36.75, 50.6], [36.85, 50.28], [37.05, 50.27], [37.1, 50.6]], [[34.8, 51.4], [34.9, 51.13], [35.15, 51.1], [35.3, 51.4]]];
const fronts = {
  j26: [[...J26, [41, 50.6], [41, 46.5], [37, 45.8], [35.2, 45], [33, 45.5]], ...POCKETS],
  y22: [DON],
  n22: [[...SOUTH, [37.5, 47.95], [37.68, 48.15], [37.95, 48.35], [38.05, 48.6], [38.12, 48.9], [38, 49.2], [37.92, 49.6], [37.85, 50.1], ...E]],
  j24: [[...SOUTH, [37.45, 47.95], [37.58, 48.15], [37.78, 48.38], [37.83, 48.62], [38.02, 48.9], [37.9, 49.2], [37.82, 49.6], [37.75, 50.1], ...E]],
};
for (const k in fronts) fronts[k] = fronts[k].map((r) => r.map(proj).flat());
const cities = CITIES.map(([nm, lo, la, s, r, b]) => ({ n: nm, p: proj([lo, la]), s, r, b }));
const data = { regions, back, land, rivers, cities, rail, fronts };
writeFileSync(new URL('../js/mapdata.js', import.meta.url), '// Generated by tools/build-map.mjs from Natural Earth (public domain). Do not edit by hand.\nglobalThis.TW = globalThis.TW || {};\nTW.map = {\n' + Object.entries(data).map(([k, v]) => `${k}: ${JSON.stringify(v)}`).join(',\n') + '\n};\n');
console.log(Object.keys(regions).length, 'regions', land.length, 'countries', rivers.length, 'rivers');

// ---------- Places ----------
const p1k = ([lon, lat]) => { const r = F / t(lat * rad) ** n, a = n * (lon * rad - lon0); return [Math.round(63710 * r * Math.sin(a)) / 10, Math.round(63710 * (r * Math.cos(a) - rho0)) / 10]; };
const inRing = (x, y, r) => { let c = false; for (let i = 0, j = r.length - 2; i < r.length; j = i, i += 2) if ((r[i + 1] > y) !== (r[j + 1] > y) && x < ((r[j] - r[i]) * (y - r[i + 1])) / (r[j + 1] - r[i + 1]) + r[i]) c = !c; return c; };
const where = (x, y) => Object.keys(regions).findIndex((id) => regions[id].reduce((c, r) => c !== inRing(x, y, r), false));
const SPELL = { Odessa: 'Odesa', Syevyerodonetsk: 'Sievierodonetsk', Zaporizhia: 'Zaporizhzhia', 'Rostov-na-Donu': 'Rostov-on-Don', Artemivsk: 'Bakhmut' };
const clean = (s) => SPELL[s] || s.replace(/[’'`ʹ]/g, '');
const towns = createRequire(resolve(mods, 'x.js'))('all-the-cities').filter((c) => (c.country === 'UA' || c.country === 'RU') && !['PPLX', 'PPLQ', 'PPLH', 'PPLW'].includes(c.featureCode)).map((c) => ({ n: clean(c.name), p: p1k(c.loc.coordinates), pop: c.population })).map((c) => [c.n, ...c.p, c.pop || 800, where(...c.p)]).filter((c) => c[4] >= 0).sort((a, b) => b[3] - a[3]);
const kept = [];
for (const c of towns) if (!kept.some((k) => Math.hypot(k[1] - c[1], k[2] - c[2]) < (c[3] > 9000 ? 2 : 3.2))) kept.push(c);
const box = (c) => c[0] > 22 && c[0] < 42 && c[1] > 43.8 && c[1] < 53.8;
const lines = (g) => (g.type === 'LineString' ? [g.coordinates] : g.coordinates);
const thin = (l, d) => { const o = []; for (const q of l) { const z = o.at(-1); if (!z || Math.hypot(z[0] - q[0], z[1] - q[1]) > d) o.push(q); } if (o.length > 1) o[o.length - 1] = l.at(-1); return o; };
const roads = [], brooks = [], urban = [];
for (const f of read('ne_10m_roads.geojson').features) if (f.geometry && f.properties.featurecla !== 'Ferry') for (const l of lines(f.geometry)) if (l.some(box)) { const o = thin(l.map(p1k), 2.5); if (o.length > 1) roads.push(o.flat()); }
for (const f of read('ne_10m_rivers_europe.geojson').features) if (f.geometry) for (const l of lines(f.geometry)) if (l.some(box)) { const o = thin(l.map(p1k), 1.5); if (o.length > 1) brooks.push(o.flat()); }
for (const f of read('ne_10m_urban_areas.geojson').features) if (f.geometry && f.properties.area_sqkm > 12) for (const poly of f.geometry.type === 'Polygon' ? [f.geometry.coordinates] : f.geometry.coordinates) if (box(poly[0][0])) { const o = thin(poly[0].map(p1k), .8); if (o.length > 3 && where(o[0][0], o[0][1]) >= 0) urban.push(o.flat()); }
writeFileSync(new URL('../js/places.js', import.meta.url), '// Generated by tools/build-map.mjs. Settlements: GeoNames, CC BY 4.0. Roads, rivers, urban areas: Natural Earth, public domain.\n// towns: name, x, y, population, region index\nglobalThis.TW = globalThis.TW || {};\nTW.places = {\n' + Object.entries({ order: Object.keys(regions), towns: kept, roads, brooks, urban }).map(([k, v]) => `${k}: ${JSON.stringify(v)}`).join(',\n') + '\n};\n');
console.log(kept.length, 'towns', roads.length, 'roads', brooks.length, 'brooks', urban.length, 'urban areas');
