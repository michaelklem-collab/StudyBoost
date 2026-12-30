// node --test games/total-war/test/*.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { TW, bad } from './helpers.mjs';


test('all what-if scenarios start', () => { for (const alt in TW.ALTS) { const G = TW.newGame({ side: 'ru', start: 'j24', mode: 'alt', alt, seed: 3 }); G.auto = 1; for (let i = 0; i < 20; i++) TW.step(G); assert.equal(bad(G), null); } });
test('a saved game continues identically', () => {
  const G = TW.newGame({ side: 'ua', start: 'n22', seed: 5 }); G.auto = 1; for (let i = 0; i < 15; i++) TW.step(G);
  const H = JSON.parse(JSON.stringify(G)); for (let i = 0; i < 15; i++) { TW.step(G); TW.step(H); }
  assert.deepEqual(JSON.parse(JSON.stringify(G)), JSON.parse(JSON.stringify(H)));
});
test('orders are refused when resources are missing', () => {
  const G = TW.newGame({ side: 'ua', start: 'n22', seed: 5 }), S = G.sides.ua; S.acct = 0; S.tre = 0; S.pc = 0;
  assert.match(TW.act(G, 'ua', 'buy', { id: 'ut1' }), /money/); assert.match(TW.act(G, 'ua', 'project', { id: 'grid' }), /treasury/); assert.match(TW.act(G, 'ua', 'diplo', { act: 'arms', c: 'us' }), /political/); assert.match(TW.act(G, 'ua', 'research', { id: 'd4' }), /earlier/);
});
test('every event choice applies cleanly', () => {
  for (const e of TW.EVENTS) for (const s of e.s ? [e.s] : ['ua', 'ru']) for (const fx of e.news ? [e.fx] : e.o.map((o) => o.fx)) { const G = TW.newGame({ side: s, start: 'n22', seed: 2 }); TW.applyFx(G, s, fx); assert.equal(bad(G), null, e.id); }
});
test('returning all land pleases Ukraine and not Russia', () => {
  const G = TW.newGame({ side: 'ua', start: 'n22', seed: 5 }), full = { terr: {}, status: 'guard', relief: 'none', rep: 100 }; for (const id of TW.contested(G)) full.terr[id] = 'ua';
  assert.ok(TW.judge(G, 'ua', full).score > 0); assert.ok(TW.judge(G, 'ru', full).score < 0);
});
