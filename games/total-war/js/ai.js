// The opposing leadership. It uses the same orders and the same information rules as the player.
// `only` limits it to areas the player has delegated to staff.
globalThis.TW = globalThis.TW || {};
{
  const { REGIONS, EQ, COUNTRIES } = TW, { clamp, rnd, foe } = TW;
  const production = (G, s) => {
    const S = G.sides[s], miss = (c) => clamp(1 - TW.fill(S, c), 0, 1);
    S.lines = { tanks: 1 + Math.round(miss('tanks') * 4), afv: 1 + Math.round(miss('afv') * 5), arty: 1 + Math.round(miss('arty') * 5), ad: S.energy < 60 || S.eq.ad.n < S.eq0.ad * .8 ? 3 : 1, air: s === 'ru' && S.eq.air.n < S.eq0.air * .85 ? 2 : 0, drones: 2 + Math.round(miss('drones') * 3), missiles: S.eq.missiles.n < 250 ? 2 : 1, shells: TW.ammo(S) < .5 ? 5 : TW.ammo(S) < .9 ? 3 : 1, naval: s === 'ua' && S.eq.naval.n < 25 ? 1 : 0 };
    for (const c in S.lines) S.lines[c] = Math.min(5, S.lines[c]);
    let n = 0; while (n++ < 4 && S.acct > (s === 'ua' ? 420 : 1700)) {
      const want = TW.CONTRACTS[s].map((c) => [c, ((c.c === 'shells' ? 1 - TW.ammo(S) : ['ad', 'air', 'naval', 'missiles'].includes(c.c) ? clamp(1.05 - S.eq[c.c].n / (S.eq0[c.c] * 1.1 + 10), 0, 1) * .8 : miss(c.c)) + .05) * (c.q * c.ql * EQ[c.c].cost / c.cost) * (.7 + rnd(G) * .6)]).sort((a, b) => b[1] - a[1]);
      if (!want.some(([c]) => !TW.act(G, s, 'buy', { id: c.id }))) break;
    }
  };
  const forces = (G, s) => {
    const S = G.sides[s], man = TW.manning(S), full = Object.values(S.brig).reduce((a, x) => a + x, 0) > (s === 'ua' ? 185 : 235) + Math.max(0, S.reserve - 40) * .5;
    for (let i = 0; i < 3 && !full && man > .93 && S.reserve > 14 && S.acct > 250; i++) { const k = TW.fill(S, 'tanks') > .92 && TW.fill(S, 'afv') > .9 ? 'mech' : TW.fill(S, 'drones') > .8 && S.brig.drone < S.brig.inf * .4 ? 'drone' : TW.fill(S, 'arty') > .95 && TW.ammo(S) > .8 && S.brig.arty < S.brig.inf * .5 ? 'arty' : 'inf'; TW.act(G, s, 'raise', { k }); }
    if (S.cool.mob > G.week) return;
    if ((man < .84 || (man < .97 && S.reserve < 6)) && S.reserve < 25 && S.mob < 3 && S.support > (S.mob === 2 ? 52 : 34)) { if (!TW.act(G, s, 'mob', { v: S.mob + 1 })) S.cool.mob = G.week + 14; }
    else if (man > .97 && S.reserve > (S.trend < -4 ? 400 : 150) && S.mob > 0) { if (!TW.act(G, s, 'mob', { v: S.mob - 1 })) S.cool.mob = G.week + 14; }
  };
  const economy = (G, s) => {
    const S = G.sides[s], b = S.bud, d = S.dbud, wk = S.gdp / 52;
    const flush = S.acct > (s === 'ua' ? 1800 : 5200); const wantDef = (flush ? .8 : 1) * d.pay + d.maint + d.research + d.lines + (flush ? -400 : s === 'ua' ? 130 : 420), rich = S.tre > wk * (s === 'ua' ? .8 : 1.5);
    const goal = clamp(wantDef / wk * 100, 4, s === 'ua' ? 40 : 13); S.def += clamp((rich || b.net > -wk * .06 ? goal : Math.min(goal, S.def)) - S.def, -.6, .8);
    if (!rich && b.net < -wk * .05) { S.tax = Math.min(s === 'ua' ? 42 : 39, S.tax + .3); S.civ = Math.max(86, S.civ - .5); if (S.debt > S.gdp * (s === 'ua' ? 1.2 : .42)) S.def = Math.max(5, S.def - .5); }
    else if (b.net > 0 && S.support < 58) { S.civ = Math.min(108, S.civ + .5); S.tax = Math.max(33, S.tax - .2); }
    S.foodExp = S.food > 60 ? 80 : S.food > 35 ? 50 : 10;
    S.maint = S.acct > d.maint ? 105 : 90;
    if (S.tre > 400 && G.week % 2 === 0) {
      const has = (id) => S.projects.some((p) => p.id === id);
      const pick = S.energy < 62 && !has('grid') ? 'grid' : S.fuel < 40 && S.fuelGain < 3.5 && !has('refinery') ? 'refinery' : S.log < 58 && !has('rail') ? 'rail' : S.food < 30 && !has('grain') ? 'grain' : S.support < 46 && !has('social') && S.tre > 900 ? 'social' : rich && !has('factory') && S.ind < (s === 'ua' ? 480 : 1900) ? 'factory' : null;
      if (pick) TW.act(G, s, 'project', { id: pick });
      if (S.tre > 700 && G.week % 4 === 0) { const n = {}; for (const u of G.units) if (u.s !== s) { const q = TW.field.reg[TW.field.at(u.x, u.y)]; if (q >= 0) n[TW.RID[q]] = (n[TW.RID[q]] || 0) + 1; } const press = (id) => G.reg[id].fort[s] / (1 + (n[id] || 0)), hot = TW.RID.filter((id) => G.reg[id].hot && TW.share(G, id, s) > .03).sort((a, b2) => press(a) - press(b2)); if (hot[0] && G.reg[hot[0]].fort[s] < 80) TW.act(G, s, 'local', { id: 'fort', r: hot[0] }); }
    }
  };
  const ORDER = { ua: ['d1', 'o1', 'a1', 'd2', 'i1', 'd3', 'i2', 'i3', 'a2', 'l1', 'o2', 'l2', 'a3', 'a4', 'l3', 'd4', 'i4', 'l4', 'o3', 'o4'], ru: ['l1', 'a1', 'a2', 'd1', 'l2', 'l3', 'd2', 'o1', 'i1', 'i2', 'd3', 'a3', 'o2', 'i3', 'o3', 'd4', 'i4', 'a4', 'l4', 'o4'] };
  const research = (G, s) => { const S = G.sides[s]; if (S.res.id) return; const id = ORDER[s].find((x) => TW.canResearch(S, TW.TECH.find((t) => t.id === x))); if (id) S.res.id = id; };
  const strike = (G, s) => {
    const S = G.sides[s], E = G.sides[foe(s)], m = TW.month(G); if (G.week % 5 !== 1 && S.strike.t !== 'none') return;
    const L = s === 'ru' ? { energy: m > 8 || m < 2 ? 3 : 1, industry: 1.4, logistics: 1.8, airbases: 1, ports: G.world.sea > 55 ? 1.2 : .3 } : { energy: G.world.esc < 60 ? 1.6 : .4, industry: 1, logistics: 2.4, airbases: 1, ports: G.world.sea < 60 ? 1.5 : .4 };
    let t = Object.values(L).reduce((a, x) => a + x, 0) * rnd(G); for (const k in L) if ((t -= L[k]) <= 0) { S.strike.t = k; break; }
    S.strike.i = S.eq.missiles.n > 500 ? 3 : S.eq.missiles.n > 120 ? 2 : 1; if (E.stability < 5) S.strike.t = 'none';
  };
  const diplomacy = (G, s) => {
    const S = G.sides[s]; if (S.pc < 22 || rnd(G) > .5) return;
    const acts = s === 'ua' ? ['arms', 'money', 'arms', 'money', 'sanction', 'pact', 'trade', 'relations'] : ['evade', 'arms', 'trade', 'relations', 'evade', 'pact'];
    let best = null; for (const a of acts) for (const c in COUNTRIES) { const p = TW.diploOdds(G, s, a, c); if (!p || S.cool[a + c] > G.week || S.pc < TW.DIPLO[a].pc) continue; const poor = S.tre < S.gdp / 52; const v = p * (a === 'relations' ? .16 * (S.op[c] < 72 ? 1.5 : .5) : a === 'trade' ? .3 : a === 'pact' ? .7 : a === 'money' ? (poor ? 1.6 : .7) * COUNTRIES[c].w / 60 : (a === 'arms' ? 1.1 : .8) * COUNTRIES[c].w / 60) * (.6 + rnd(G) * .8); if (!best || v > best[0]) best = [v, a, c]; }
    if (best) TW.act(G, s, 'diplo', { act: best[1], c: best[2] });
    if (S.support < 45) TW.act(G, s, 'speech');
  };
  // The enemy puts its own terms on the table when it wants out
  TW.aiTerms = (G, s) => {
    const D = { terr: {}, status: s === 'ru' ? 'neutral' : 'guard', relief: s === 'ru' ? 'full' : 'none', rep: 0 }; for (const id of TW.contested(G)) D.terr[id] = REGIONS[id].home === 'ru' ? 'ru' : 'line';
    const J = TW.judge(G, s, D).score; if (J > 14) { D.status = 'open'; if (s === 'ru') D.relief = 'part'; } return D;
  };
  const peace = (G, s) => {
    const t = G.talks, S = G.sides[s]; if (s === G.side || G.auto || G.pending.length || G.week < 12 || t.offer > G.week - 14) return;
    if (!t.cease && TW.ceaseScore(G, s) > 14 && rnd(G) < .3) { t.offer = G.week; G.pending.push({ kind: 'cease' }); return; }
    const D = TW.aiTerms(G, s); if (TW.judge(G, s, D).score > 2 && rnd(G) < .35) { t.offer = G.week; G.pending.push({ kind: 'peace', D }); }
    if (t.cease && S.exh < 30 && S.trend > 4 && rnd(G) < .1) TW.breach(G, s);
  };

  TW.ai = (G, s, only, staff) => {
    const on = (k) => !staff || only[k];
    if (on('economy')) economy(G, s);
    if (on('forces')) forces(G, s);
    if (on('production')) production(G, s);
    if (on('research')) research(G, s);
    if (on('strikes')) strike(G, s);
    if (on('diplomacy')) diplomacy(G, s);
    if (!staff) peace(G, s);
  };
}
