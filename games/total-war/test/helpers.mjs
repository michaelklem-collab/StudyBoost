import assert from 'node:assert/strict';
for (const f of ['mapdata', 'places', 'data', 'events', 'engine', 'battle', 'ai']) await import(`../js/${f}.js`);
export const TW = globalThis.TW;
// Path of the first number that is not finite, or null
export const bad = (o, path = 'G') => {
  if (ArrayBuffer.isView(o)) { for (let i = 0; i < o.length; i++) if (!Number.isFinite(o[i])) return path + '.' + i; return null; }
  for (const k in o) { const v = o[k]; if (typeof v === 'number' && !Number.isFinite(v)) return path + '.' + k; if (v && typeof v === 'object') { const r = bad(v, path + '.' + k); if (r) return r; } } return null;
};
const sum = (a) => a.reduce((x, y) => x + y, 0);
// Things that must hold in every position
export const sound = (G, at) => {
  assert.equal(bad(G), null, at); const F = TW.field, hold = TW.RID.map(() => 0); for (const p of F.list) if (G.ctl[p] >= 0) hold[F.reg[p]]++; assert.deepEqual(G.hold, hold, at + ': land held');
  for (const s of ['ua', 'ru']) { const L = G.units.filter((u) => u.s === s); assert.ok(Math.abs(sum(L.map(TW.unitMen)) - G.sides[s].active) < .5, at + ': troops'); for (const k in TW.BRIG) assert.equal(L.filter((u) => u.k === k).length, G.sides[s].brig[k], at + ': ' + s + ' ' + k); }
  for (const u of G.units) assert.ok(u.str > 0 && u.str <= 1.001 && u.org >= 0 && u.org <= 100 && TW.ORDERS[u.st] && (!u.task || G.tasks.some((t) => t.id === u.task)), at + ': ' + TW.unitName(u));
};
// Plays a whole war, AI against AI, checking the state every week
export const war = (start, mode, side) => {
  const G = TW.newGame({ side, start, mode, seed: 11 }); G.auto = 1; sound(G, `${start} start`);
  while (!G.over && G.week < 270) { TW.step(G); sound(G, `${start} ${mode} ${side} week ${G.week}`); }
  assert.ok(G.over);
};
