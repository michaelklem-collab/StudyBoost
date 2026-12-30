// Watches the AI play itself, to tune balance. Usage: node tools/balance.mjs [start] [games] [trace] [first game] [weeks]
for (const f of ['mapdata', 'places', 'data', 'events', 'engine', 'battle', 'ai']) await import(`../js/${f}.js`);
const TW = globalThis.TW, [start = 'j26', n = 6, trace, first = 0, weeks = 260] = process.argv.slice(2);
const t0 = Date.now(); let wk = 0;
for (let i = +first; i < +first + +n; i++) {
  const G = TW.newGame({ side: 'ua', start, seed: 100 + i * 77 }); G.auto = 1;
  while (!G.over && G.week < +weeks) {
    TW.step(G); wk++;
    if (+trace && (G.week % +trace === 0 || G.week < 5)) { const f = (s) => { const S = G.sides[s], p = TW.power(G, s); return `${s} act${S.active.toFixed(0)} res${S.reserve.toFixed(0)} man${TW.manning(S).toFixed(2)} att${p.att.toFixed(0)} def${p.def.toFixed(0)} am${p.amm.toFixed(2)} mor${S.morale.toFixed(0)} sup${S.support.toFixed(0)} stb${S.stability.toFixed(0)} exh${S.exh.toFixed(0)} gdp${(S.gdp / S.gdp0).toFixed(2)} tre${(S.tre / 1e3).toFixed(1)} acct${S.acct.toFixed(0)} debt${(S.debt / S.gdp).toFixed(2)} inf${S.infl.toFixed(0)} en${S.energy.toFixed(0)} fu${S.fuel.toFixed(0)} fd${S.food.toFixed(0)} supl${S.supply.toFixed(2)} cas${S.cas.toFixed(0)} T${S.eq.tanks.n.toFixed(0)} A${S.eq.arty.n.toFixed(0)} M${S.eq.missiles.n.toFixed(0)} D${S.eq.drones.n.toFixed(0)} ops:${S.ops.map((o) => o.t + o.n)} mob${S.mob}`; }; console.log(`w${G.week} held${(TW.heldShare(G) * 100).toFixed(1)} esc${G.world.esc.toFixed(0)} sea${G.world.sea.toFixed(0)}\n  ${f('ua')}\n  ${f('ru')}`); }
  }
  const h = G.hist, at = (w) => (h[w] ? h[w].held.toFixed(0) : '-');
  console.log(start, G.over ? G.over.type : 'none', 'wk', G.week, 'held', [0, 2, 4, 8, 16, 26, 52, 104, 156, 208, 259].map(at).join(' '), 'cas', G.sides.ua.cas.toFixed(0), G.sides.ru.cas.toFixed(0), 'gdp', ['ua', 'ru'].map((s) => (G.sides[s].gdp / G.sides[s].gdp0).toFixed(2)).join(), 'pow', ['ua', 'ru'].map((s) => TW.power(G, s).att.toFixed(0)).join(), 'esc', G.world.esc.toFixed(0), 'score', G.over && G.over.score);
}
console.log(((Date.now() - t0) / wk).toFixed(1), 'ms/week');
