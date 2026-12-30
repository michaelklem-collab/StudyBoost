import assert from 'node:assert/strict';
for (const f of ['mapdata', 'data', 'events', 'engine', 'ai']) await import(`../js/${f}.js`);
export const TW = globalThis.TW;
// Path of the first number that is not finite, or null
export const bad = (o, path = 'G') => { for (const k in o) { const v = o[k]; if (typeof v === 'number' && !Number.isFinite(v)) return path + '.' + k; if (v && typeof v === 'object') { const r = bad(v, path + '.' + k); if (r) return r; } } return null; };
// Plays whole wars, AI against AI, checking the state every week
export const wars = (start) => { for (const mode of ['hist', 'random']) for (const side of ['ua', 'ru']) {
  const G = TW.newGame({ side, start, mode, seed: 11 }); G.auto = 1;
  while (!G.over && G.week < 270) { TW.step(G); assert.equal(bad(G), null, `${start} ${mode} ${side} week ${G.week}`); }
  assert.ok(G.over);
} };
