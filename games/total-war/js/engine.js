// The simulation. Both sides run through exactly the same rules; the enemy AI (ai.js) only chooses inputs.
// One step is one week. State `G` is plain JSON so it can be saved. No DOM access here.
globalThis.TW = globalThis.TW || {};
{
  const { REGIONS, EQ, BRIG, TECH, COUNTRIES } = TW;
  const clamp = (x, a = 0, b = 100) => Math.max(a, Math.min(b, x));
  const RID = Object.keys(REGIONS);
  const foe = (s) => (s === 'ua' ? 'ru' : 'ua');
  const own = (s) => (s === 'ua' ? 1 : -1);
  TW.clamp = clamp; TW.foe = foe; TW.RID = RID;

  // ---------- Map cells: a hex grid laid over the playable regions ----------
  const inRing = (x, y, r) => {
    let c = false;
    for (let i = 0, j = r.length - 2; i < r.length; j = i, i += 2) if ((r[i + 1] > y) !== (r[j + 1] > y) && x < ((r[j] - r[i]) * (y - r[i + 1])) / (r[j + 1] - r[i + 1]) + r[i]) c = !c;
    return c;
  };
  const inside = (x, y, rs) => rs.reduce((c, r) => c !== inRing(x, y, r), false);
  const crosses = (a, b, p) => {
    const s = (x1, y1, x2, y2, x3, y3) => (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1);
    for (let i = 0; i + 3 < p.length; i += 2) {
      const [c, d, e, f] = [p[i], p[i + 1], p[i + 2], p[i + 3]];
      if (s(a.x, a.y, b.x, b.y, c, d) * s(a.x, a.y, b.x, b.y, e, f) < 0 && s(c, d, e, f, a.x, a.y) * s(c, d, e, f, b.x, b.y) < 0) return true;
    }
    return false;
  };
  const D = 24, H = D * 0.866;
  TW.geo = (() => {
    const cells = [], at = new Map(), belarus = TW.map.land.find((l) => l.n === 'Belarus').r;
    const boxes = RID.map((id) => { const xs = [], ys = []; TW.map.regions[id].forEach((r) => r.forEach((v, i) => (i % 2 ? ys : xs).push(v))); return [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)]; });
    const minY = Math.min(...boxes.map((b) => b[1])), maxY = Math.max(...boxes.map((b) => b[3])), minX = Math.min(...boxes.map((b) => b[0])), maxX = Math.max(...boxes.map((b) => b[2]));
    for (let row = 0, y = minY; y <= maxY; y += H, row++) for (let col = 0, x = minX + (row % 2) * D / 2; x <= maxX; x += D, col++) {
      const r = RID.findIndex((id, i) => x >= boxes[i][0] && x <= boxes[i][2] && y >= boxes[i][1] && y <= boxes[i][3] && inside(x, y, TW.map.regions[id]));
      if (r >= 0) { at.set(row + ',' + col, cells.length); cells.push({ i: cells.length, x, y, r, row, col, nb: [], city: 0 }); }
    }
    const dn = TW.map.rivers.filter((r) => r.n === 'Dnipro'), dt = TW.map.rivers.filter((r) => r.n === 'Donets');
    for (const c of cells) {
      const o = c.row % 2;
      for (const [dr, dc] of [[0, -1], [0, 1], [-1, o - 1], [-1, o], [1, o - 1], [1, o]]) {
        const j = at.get(c.row + dr + ',' + (c.col + dc));
        if (j === undefined) {
          const nx = c.x + (dr ? (dc === o ? D / 2 : -D / 2) : dc * D), ny = c.y + dr * H;
          if (REGIONS[RID[c.r]].home === 'ua' && inside(nx, ny, belarus)) c.by = 1;
          continue;
        }
        const e = cells[j];
        c.nb.push([j, dn.some((r) => crosses(c, e, r.p)) ? .14 : dt.some((r) => crosses(c, e, r.p)) ? .6 : 1]);
      }
    }
    const near = (p, id) => cells.reduce((b, c) => { const d = (c.x - p[0]) ** 2 + (c.y - p[1]) ** 2; return (!id || RID[c.r] === id) && d < b[0] ? [d, c] : b; }, [1e9, null])[1];
    for (const c of TW.map.cities) if (c.r) { const k = near(c.p, c.r); k.city = Math.max(k.city, c.s); c.cell = k.i; }
    const by = RID.map(() => []);
    cells.forEach((c) => by[c.r].push(c.i));
    return { cells, by, inside, D };
  })();
  const { cells, by } = TW.geo;
  const cityCell = (n) => TW.map.cities.find((c) => c.n === n).cell;

  // ---------- Randomness, dates, log ----------
  const rnd = (G) => { G.seed = (G.seed + 0x6d2b79f5) | 0; let t = G.seed; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const pick = (G, a) => a[Math.floor(rnd(G) * a.length)];
  TW.rnd = rnd; TW.pick = pick;
  TW.month = (G) => new Date(G.date).getUTCMonth();
  TW.dateStr = (d) => new Date(d).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' });
  TW.season = (G) => { const m = TW.month(G); return [2, 3].includes(m) || m === 10 ? { n: 'Mud season', k: .5 } : [11, 0, 1].includes(m) ? { n: 'Winter', k: .75 } : { n: m < 8 && m > 4 ? 'Summer' : 'Dry season', k: 1 }; };
  // kind: war, home, world, tech, eco, key
  const log = (G, kind, t, x, side) => { G.log.push({ w: G.week, d: G.date, k: kind, t, x: x || '', s: side || '' }); if (G.log.length > 700) G.log.splice(0, 100); };
  TW.log = log;

  // ---------- Derived values ----------
  const mod = (S, k) => TECH.reduce((a, t) => a + (S.tech[t.id] && t.m[k] ? t.m[k] : 0), 0);
  TW.mod = mod;
  const regionShare = (G, r) => { const a = by[r]; let u = 0; for (const i of a) if (G.cells[i] > 0) u++; return u / a.length; };
  TW.share = (G, id, s) => { const u = regionShare(G, RID.indexOf(id)); return s === 'ua' ? u : 1 - u; };
  TW.heldShare = (G) => { let u = 0, n = 0; for (const c of cells) if (REGIONS[RID[c.r]].home === 'ua') { n++; if (G.cells[c.i] > 0) u++; } return u / n; };
  TW.km2 = (n) => Math.round((n * D * H) / 100) * 100;
  const econShare = (G, s) => { // share of home economic base still under control
    let v = 0, t = 0;
    for (const id of RID) { const R = REGIONS[id]; if (R.home !== s) continue; const w = R.ind + R.pop * 2; t += w; v += w * TW.share(G, id, s) * (.65 + .35 * G.reg[id].infra / 100); }
    return s === 'ua' ? v / t : 1 - .16 * (1 - v / t);
  };
  TW.menNeeded = (S) => Object.keys(BRIG).reduce((a, k) => a + S.brig[k] * BRIG[k].men, 0);
  TW.eqNeeded = (S, c) => Object.keys(BRIG).reduce((a, k) => a + S.brig[k] * (BRIG[k].need[c] || 0), 0);
  const fill = (S, c) => { const n = TW.eqNeeded(S, c); return n ? Math.min(1, (S.eq[c].n * (c === 'drones' ? 1 : S.ready)) / n) : 1; };
  TW.fill = fill;
  TW.manning = (S) => Math.min(1, S.active / Math.max(1, TW.menNeeded(S)));
  TW.shellNeed = (S) => Math.max(4, S.eq.arty.n * .017 * (S.tempo || 1) * (1 + mod(S, 'shells')));
  TW.ammo = (S) => clamp(S.eq.shells.n / (TW.shellNeed(S) * 5), 0, 1);

  // Troops tied down by holding foreign ground, in thousands
  TW.garrison = (G, s) => { let n = 0; for (const c of cells) if (REGIONS[RID[c.r]].home !== s && G.cells[c.i] === own(s) && RID[c.r] !== 'crimea') n++; return Math.min(n * .3 + (n * n) / 1500, G.sides[s].active * .75); };
  // The first weeks of the 2022 start: surprise and thin lines favour the attacker
  TW.surprise = (G) => (G.start === 'y22' ? 1 + 1.7 * Math.max(0, 1 - G.week / 7) : 1);
  // Total fighting power of one side, split by attack and defence
  const W = { inf: { b: .45, afv: .15, arty: .2, drones: .2 }, mech: { b: .2, tanks: .3, afv: .25, arty: .15, drones: .1 }, arty: { b: .15, arty: .75, drones: .1 }, drone: { b: .2, drones: .8 }, terr: { b: .8, arty: .1, drones: .1 } };
  TW.power = (G, s) => {
    const S = G.sides[s], E = G.sides[foe(s)], amm = TW.ammo(S);
    const val = (c) => {
      const m = c === 'arty' ? (1 + mod(S, 'arty')) * (.35 + .65 * amm) : c === 'drones' ? (1 + mod(S, 'drone')) * (1 - mod(E, 'jam')) : c === 'tanks' || c === 'afv' ? 1 + mod(S, 'armor') : 1;
      return fill(S, c) * S.eq[c].q ** .6 * m;
    };
    const v = Object.fromEntries(['tanks', 'afv', 'arty', 'drones'].map((c) => [c, val(c)]));
    let att = 0, def = 0;
    for (const k in BRIG) { let x = W[k].b; for (const c in W[k]) if (c !== 'b') x += W[k][c] * v[c]; att += S.brig[k] * BRIG[k].att * x; def += S.brig[k] * BRIG[k].def * x; }
    const people = TW.manning(S) ** .85 * (1 - TW.garrison(G, s) / Math.max(60, S.active + 40)) * S.xp * (.55 + .45 * clamp(S.morale, 0, 100) / 65) * (1 + mod(S, 'cmd'));
    const ap = S.eq.air.n * S.eq.air.q * (1 + mod(S, 'air')), air = 1 + .32 * (ap / (ap + E.eq.ad.n * E.eq.ad.q * .55 + 60));
    const f = G.diff && s === G.side ? TW.DIFF[G.diff].me : TW.DIFF[G.diff].ai;
    const fuel = .6 + .4 * clamp(S.fuel / 35, 0, 1);
    return { att: att * people * air * f * fuel * (s === 'ru' ? TW.surprise(G) : 1), def: def * people * (1 + (air - 1) * .5) * f, people, air, amm, fuel };
  };

  // Who touches whom. For each region and side: enemy cells that side could attack there, with an approach weight.
  TW.contacts = (G) => {
    const T = RID.map(() => ({ ua: [], ru: [] }));
    for (const c of cells) {
      const o = G.cells[c.i]; let w = 0;
      for (const [j, k] of c.nb) if (G.cells[j] !== o) w += k;
      if (c.by && G.world.by && o > 0) w += .8;
      if (w > 0) T[c.r][o > 0 ? 'ru' : 'ua'].push([c.i, w]);
    }
    return T;
  };

  // Supply distance from each side's rear, over ground it holds
  TW.supply = (G, s) => {
    const o = own(s), d = new Float32Array(cells.length).fill(1e9), q = [];
    const src = (i, v) => { if (G.cells[i] === o && v < d[i]) { d[i] = v; q.push(i); } };
    if (s === 'ua') { for (const id of ['lviv', 'volyn', 'ternopil', 'ivano', 'zakarpattia', 'khmelnytskyi', 'vinnytsia', 'chernivtsi', 'rivne', 'zhytomyr']) for (const i of by[RID.indexOf(id)]) src(i, 0); src(cityCell('Odesa'), 4); src(cityCell('Kyiv'), 4); }
    else { for (const id of RID) if (REGIONS[id].home === 'ru') for (const i of by[RID.indexOf(id)]) src(i, cells[i].city ? 0 : 4); src(cityCell('Kerch'), 10); if (G.world.by) for (const c of cells) if (c.by) src(c.i, 14); }
    for (let h = 0; h < q.length; h++) {
      const c = cells[q[h]], v = d[c.i];
      for (const [j, k] of c.nb) if (G.cells[j] === o) {
        const R = REGIONS[RID[cells[j].r]], g = G.reg[RID[cells[j].r]];
        const n = v + (R.home === s ? .8 : 2.1) * (1 + (70 - g.infra) / 110) + (k < .5 ? 3 : 0);
        if (n < d[j] - .01) { d[j] = n; q.push(j); }
      }
    }
    return d;
  };
  const supplyAt = (G, s, r, dist, T) => { // 0..1 supply of side s in region r
    const front = T[r][foe(s)].length ? T[r][foe(s)].map((x) => x[0]) : T[r][s].flatMap(([i]) => cells[i].nb.map((n) => n[0]).filter((j) => G.cells[j] === own(s)));
    if (!front.length) return 1;
    let a = 0, n = 0; for (const i of front) { a += Math.min(90, dist[i]); n++; }
    const S = G.sides[s], g = G.reg[RID[r]];
    return clamp((1.12 - .0085 * (a / n)) * (.5 + .5 * clamp((S.log + mod(S, 'log') * 100) / 72, 0, 1.15)) * (.9 + .05 * (g.depot[s] || 0)), .18, 1.1);
  };

  // Complete front picture, used by combat, the AI and the interface
  TW.frontState = (G) => {
    const T = TW.contacts(G), P = { ua: TW.power(G, 'ua'), ru: TW.power(G, 'ru') }, dist = { ua: TW.supply(G, 'ua'), ru: TW.supply(G, 'ru') }, sec = {};
    RID.forEach((id, r) => {
      const len = { ua: T[r].ua.length, ru: T[r].ru.length };
      if (len.ua + len.ru) sec[id] = { id, r, T: T[r], len, sup: { ua: supplyAt(G, 'ua', r, dist.ua, T), ru: supplyAt(G, 'ru', r, dist.ru, T) } };
    });
    const F = { sec, P, dist };
    for (const s of ['ua', 'ru']) { F[s] = {}; TW.allocate(G, F, s); }
    return F;
  };
  const front = (G, s, id) => G.sides[s].front[id] || { p: 1, st: 1 };
  TW.front = front;
  TW.allocate = (G, F, s, over) => {
    let sum = 0; const w = {};
    for (const id in F.sec) {
      const f = (over && over[id]) || front(G, s, id), x = F.sec[id];
      const quiet = REGIONS[id].home === 'ru' || !(x.len.ua && x.len.ru) ? .35 : 1; // calm international borders tie down less
      const active = f.st >= 3 ? 1 : quiet;
      w[id] = TW.PRIW[f.p] * Math.sqrt(x.len.ua + x.len.ru) * active; sum += w[id];
    }
    const out = {}; for (const id in w) out[id] = w[id] / sum;
    if (over) return out;
    F[s] = out;
  };
  // Expected attack:defence ratio if side s attacks in region id
  TW.odds = (G, F, s, id, o) => {
    const x = F.sec[id], d = foe(s); if (!x) return 0;
    const f = o || front(G, s, id), e = front(G, d, id), post = TW.POSTURE[Math.max(3, f.st)], R = REGIONS[id], g = G.reg[id];
    const sh = o ? TW.allocate(G, F, s, { [id]: { p: f.p, st: Math.max(3, f.st) } })[id] : F[s][id];
    const cap = (v) => { const c = 2.6 * (x.len.ua + x.len.ru) + 3; return v < c ? v : c + (v - c) * .35; };
    const A = cap(F.P[s].att * sh) * x.sup[s] * post.att;
    const B = (cap(F.P[d].def * F[d][id]) * x.sup[d] + .10 * x.len[s] + (R.home === d ? .3 : 0)) * TW.POSTURE[e.st].def * (1 + g.fort[d] / 85) * (R.home === d || R.home === 'ua' ? R.ter : 1);
    return A / Math.max(.2, B);
  };

  // ---------- Applying effects ----------
  TW.applyFx = (G, s, fx) => {
    const S = G.sides[s];
    for (const k in fx) {
      const v = fx[k];
      if (k === 'foe') TW.applyFx(G, foe(s), v);
      else if (k === 'op') { if (typeof v === 'object') for (const c in v) S.op[c] = clamp(S.op[c] + v[c]); else for (const c in S.op) if (COUNTRIES[c].t === 'west') S.op[c] = clamp(S.op[c] + v); }
      else if (k === 'west') { for (const c in G.sides.ua.op) if (COUNTRIES[c].t === 'west') G.sides.ua.op[c] = clamp(G.sides.ua.op[c] + v); }
      else if (k === 'eq') { for (const c in v) S.eq[c].n = Math.max(0, S.eq[c].n + v[c]); }
      else if (k === 'eqp') { for (const c in v) S.eq[c].n = Math.max(0, S.eq[c].n * (1 + v[c])); }
      else if (k === 'brig') { for (const c in v) S.brig[c] += v[c]; }
      else if (k === 'esc') G.world.esc = clamp(G.world.esc + v);
      else if (k === 'sea') G.world.sea = clamp(G.world.sea + v, 5, 100);
      else if (k === 'oil') G.world.oil = clamp(G.world.oil * (1 + v), .4, 2);
      else if (k === 'trust') G.talks.trust = clamp(G.talks.trust + v);
      else if (k === 'by') G.world.by = v;
      else if (k === 'gdp') S.gdp *= 1 + v / 100;
      else if (k === 'res') S.res.pts += v;
      else if (k === 'ind') S.ind *= v;
      else if (k === 'reserve' || k === 'active') S[k] = Math.max(0, S[k] + v);
      else if (k === 'xp') S.xp = clamp(S.xp + v, .5, 1.6);
      else if (k === 'tre') S.tre += v;
      else if (k === 'infl') S.infl = clamp(S.infl + v, 0, 90);
      else if (k in S) S[k] = clamp(S[k] + v);
    }
  };

  // ---------- New game ----------
  const EQN = Object.keys(EQ);
  const side = (id, o) => ({
    id, tre: 0, debt: 0, gdp: 0, gdp0: 0, tax: 34, def: 12, civ: 100, maint: 100, infl: 9, energy: 90, fuel: 70, fuelGain: 0, food: 70, foodExp: 60, ind: 100, sanc: 0, rnd: 10,
    support: 70, morale: 70, stability: 65, standing: 60, pc: 40, exh: 5, log: 65, ready: .85, xp: 1, active: 0, reserve: 0, train: [], mob: 1, trainLen: 1, acct: 0, tempo: 1, trend: 0,
    eq: {}, lines: { tanks: 1, afv: 2, arty: 2, ad: 1, air: 0, drones: 3, missiles: 1, shells: 3, naval: 0 }, brig: {}, orders: [], projects: [], tech: {}, res: { id: null, pts: 0 }, front: {}, strike: { t: 'none', i: 1 },
    cas: 0, dead: 0, lost: {}, aid: [], op: {}, cool: {}, deleg: {}, pacts: [], trades: [], embargo: [], sold: {}, bud: {}, ...o,
  });
  const eq = (...v) => Object.fromEntries(EQN.map((k, i) => [k, { n: v[i][0], q: v[i][1] }]));
  const SETUP = {
    y22: {
      ua: { tre: 6000, debt: 95000, gdp: 200000, tax: 37, def: 11, mob: 2, support: 90, morale: 84, exh: 2, standing: 74, stability: 74, xp: .98, active: 270, reserve: 60, log: 62, ind: 115, sanc: 0, tech: { l1: 1 },
        brig: { inf: 24, mech: 19, arty: 9, drone: 1, terr: 26 }, eq: eq([980, .9], [2900, .85], [1350, .9], [260, .95], [105, .85], [6, 1], [90, .8], [330, .95], [8, .9]) },
      ru: { tre: 145000, debt: 300000, gdp: 2150000, tax: 34, def: 3.4, mob: 0, support: 66, morale: 60, exh: 3, standing: 38, stability: 70, xp: .94, active: 350, reserve: 20, log: 56, ind: 480, sanc: 28, tech: { l1: 1, a1: 1 },
        brig: { inf: 14, mech: 46, arty: 21, drone: 1, terr: 12 }, eq: eq([2900, .95], [7600, .9], [2700, .9], [420, 1.1], [330, 1.05], [5, .9], [1500, 1.15], [3200, .9], [52, 1.05]) },
      esc: 34, sea: 20, by: 1, trust: 12, fort: { ua: { donetsk: 72, luhansk: 48, crimea: 0 }, ru: { donetsk: 50, luhansk: 45, crimea: 40 } }, infra: 88,
    },
    n22: {
      ua: { tre: 4200, debt: 118000, gdp: 152000, tax: 37, def: 26, mob: 2, support: 84, morale: 78, exh: 18, standing: 78, stability: 70, xp: 1.06, active: 520, reserve: 45, log: 66, ind: 150, sanc: 0, energy: 66, tech: { l1: 1, d1: 1, o1: 1 },
        brig: { inf: 48, mech: 31, arty: 20, drone: 6, terr: 34 }, eq: eq([1350, .95], [3500, 1], [1600, 1.05], [270, 1.05], [95, .85], [24, 1], [110, .9], [620, 1.05], [14, 1]) },
      ru: { tre: 118000, debt: 330000, gdp: 2060000, tax: 34, def: 5.4, mob: 1, support: 60, morale: 54, exh: 18, standing: 26, stability: 60, xp: .86, active: 520, reserve: 130, log: 58, ind: 700, sanc: 55, tech: { l1: 1, a1: 1, l3: 1 },
        brig: { inf: 58, mech: 40, arty: 28, drone: 3, terr: 32 }, eq: eq([2500, .9], [6700, .85], [3000, .9], [430, 1.1], [300, 1.05], [12, .9], [1100, 1], [3400, .9], [44, 1]) },
      esc: 42, sea: 52, by: 0, trust: 8, fort: { ua: { donetsk: 60, luhansk: 20, zaporizhzhia: 30, kherson: 30, kharkiv: 30 }, ru: { donetsk: 45, luhansk: 32, zaporizhzhia: 40, kherson: 45, crimea: 45 } }, infra: 74,
    },
    j24: {
      ua: { tre: 5200, debt: 150000, gdp: 168000, tax: 38, def: 27, mob: 1, support: 74, morale: 68, exh: 36, standing: 74, stability: 64, xp: 1.05, active: 610, reserve: 25, log: 67, ind: 235, sanc: 0, energy: 72, tech: { l1: 1, d1: 1, d2: 1, a1: 1, o1: 1, i1: 1 },
        brig: { inf: 54, mech: 33, arty: 24, drone: 13, terr: 34 }, eq: eq([1450, 1], [4100, 1.05], [1850, 1.1], [285, 1.2], [88, .9], [85, 1.05], [240, .95], [520, 1.08], [26, 1.15]) },
      ru: { tre: 98000, debt: 380000, gdp: 2180000, tax: 35, def: 7, mob: 1, support: 62, morale: 60, exh: 32, standing: 24, stability: 62, xp: .92, active: 680, reserve: 70, log: 63, ind: 1050, sanc: 62, tech: { l1: 1, a1: 1, l3: 1, d1: 1, d2: 1, a2: 1 },
        brig: { inf: 72, mech: 43, arty: 34, drone: 10, terr: 34 }, eq: eq([2500, .92], [6300, .85], [3300, .92], [410, 1.12], [285, 1.1], [75, .95], [1100, .95], [3600, .92], [36, 1]) },
      esc: 44, sea: 66, by: 0, trust: 5, fort: { ua: { donetsk: 60, luhansk: 45, zaporizhzhia: 55, kherson: 45, kharkiv: 50, sumy: 25 }, ru: { donetsk: 55, luhansk: 50, zaporizhzhia: 78, kherson: 60, crimea: 50, belgorod: 25 } }, infra: 66,
    },
  };

  TW.newGame = (o) => {
    const C = structuredClone(SETUP[o.start || 'n22']);
    const G = { v: 1, seed: (o.seed || 1) | 0, week: 0, start: o.start || 'n22', mode: o.mode || 'hist', diff: o.diff || 'normal', side: o.side, alt: o.alt || '', date: Date.parse(TW.STARTS[o.start || 'n22'].date), cells: [], sides: {}, reg: {},
      world: { esc: C.esc, sea: C.sea, oil: 1, by: C.by }, talks: { trust: C.trust, cease: 0, cool: 0, last: null, meet: 0 }, log: [], hist: [], pending: [], seen: {}, over: null, report: null };
    for (const s of ['ua', 'ru']) {
      const S = (G.sides[s] = side(s, C[s])); S.gdp0 = S.gdp; S.acct = s === 'ua' ? 500 : 2600;
      for (const c in COUNTRIES) S.op[c] = COUNTRIES[c][s];
      if (s === 'ru') { S.lines = { tanks: 2, afv: 2, arty: 2, ad: 1, air: 1, drones: 2, missiles: 2, shells: 3, naval: 0 }; S.tax = C.ru.tax; }
      if (s === 'ua') S.aid = o.start === 'y22' ? [{ c: 'us', k: 'money', v: 330, w: 20 }, { c: 'eu', k: 'money', v: 270, w: 26 }] : [{ c: 'us', k: 'money', v: 330, w: 26 }, { c: 'eu', k: 'money', v: 370, w: 32 }];
    }
    const occ = TW.map.fronts[G.start];
    G.cells = cells.map((c) => { const id = RID[c.r]; return REGIONS[id].home === 'ru' || id === 'crimea' || occ.some((p) => inRing(c.x, c.y, p)) ? -1 : 1; });
    for (const id of RID) G.reg[id] = { fort: { ua: C.fort.ua[id] ?? (G.start === 'y22' ? 3 : 12), ru: C.fort.ru[id] ?? 14 }, infra: REGIONS[id].home === 'ru' ? 92 : ['donetsk', 'luhansk', 'kherson', 'zaporizhzhia', 'kharkiv'].includes(id) ? C.infra - 8 : C.infra, depot: { ua: 0, ru: 0 }, shield: 0, adv: { ua: 0, ru: 0 }, stance: 'open' };
    G.held0 = TW.heldShare(G);
    if (G.mode === 'alt' && TW.ALTS[o.alt]) {
      const f = TW.ALTS[o.alt].fx;
      for (const k in f) if (k === 'ua' || k === 'ru') TW.applyFx(G, k, f[k]); else if (k === 'oil') G.world.oil = f[k]; else TW.applyFx(G, 'ua', { [k]: f[k] });
      log(G, 'key', TW.ALTS[o.alt].n, TW.ALTS[o.alt].d);
    }
    if (G.mode === 'random') for (const s of ['ua', 'ru']) {
      const S = G.sides[s], j = (a) => 1 + (rnd(G) - .5) * 2 * a;
      for (const c of EQN) S.eq[c].n *= j(.35);
      S.gdp *= j(.15); S.ind *= j(.25); S.tre *= j(.5); S.support = clamp(S.support + (rnd(G) - .5) * 26); S.stability = clamp(S.stability + (rnd(G) - .5) * 26);
      for (const c in S.op) S.op[c] = clamp(S.op[c] + (rnd(G) - .5) * 34);
      if (s === 'ua') { G.world.oil = j(.35); G.world.sea = clamp(G.world.sea * j(.5)); }
    }
    if (G.mode === 'sandbox' && o.sand) for (const s of ['ua', 'ru']) {
      const k = o.sand[s === o.side ? 'me' : 'foe'], S = G.sides[s];
      for (const c of EQN) S.eq[c].n *= k.eq; S.gdp *= k.eco; S.tre *= k.eco; S.ind *= k.eco; S.reserve *= k.men; S.active *= Math.min(1.3, k.men); S.support = clamp(S.support * (.6 + .4 * k.men));
    }
    for (const s of ['ua', 'ru']) { const S = G.sides[s]; S.gdp0 = S.gdp; S.base = S.gdp / Object.values(TW.gdpFactors(G, s)).reduce((a, x) => a * x, 1); S.eq0 = Object.fromEntries(EQN.map((c) => [c, S.eq[c].n])); S.res.id = TECH.find((t) => !S.tech[t.id] && t.t <= 2 && TW.canResearch(S, t)).id; }
    // Opening dispositions
    const set = (s, m) => { for (const id in m) G.sides[s].front[id] = { p: m[id][0], st: m[id][1] }; };
    if (G.start === 'y22') { set('ru', { kyiv: [4, 4], chernihiv: [2, 3], sumy: [2, 3], kharkiv: [3, 4], luhansk: [2, 3], donetsk: [3, 3], kherson: [3, 4], zaporizhzhia: [2, 3], mykolaiv: [2, 3], zhytomyr: [1, 2] }); set('ua', { kyiv: [4, 2], chernihiv: [2, 1], sumy: [1, 1], kharkiv: [3, 2], luhansk: [2, 1], donetsk: [3, 1], kherson: [2, 1], zaporizhzhia: [2, 1], mykolaiv: [2, 2] }); }
    else { set('ru', { luhansk: [2, 2], donetsk: [4, 3], zaporizhzhia: [2, 1], kherson: [1, 1], kharkiv: [1, 1] }); set('ua', { luhansk: [2, 2], donetsk: [4, 1], zaporizhzhia: [2, 2], kherson: [1, 1], kharkiv: [2, 1] }); }
    TW.budget(G, 'ua'); TW.budget(G, 'ru');
    log(G, 'key', TW.STARTS[G.start].n + ': you lead ' + TW.SIDES[G.side].name, TW.STARTS[G.start].d);
    TW.record(G);
    return G;
  };

  // ---------- Economy ----------
  TW.gdpFactors = (G, s) => {
    const S = G.sides[s], f = {};
    f['Territory and infrastructure'] = econShare(G, s) ** .8;
    f['Power supply'] = .72 + .28 * clamp(S.energy / 85, 0, 1.05);
    f['Workers called up'] = 1 + TW.MOB[S.mob].gdp / 100 - Math.max(0, S.active - (s === 'ua' ? 300 : 800)) * (s === 'ua' ? .00012 : .00003);
    f['Sanctions'] = 1 - S.sanc * .0014;
    f['Sea trade'] = s === 'ua' ? .9 + .1 * G.world.sea / 100 : 1 - .015 * (1 - G.world.sea / 100);
    f['Trade agreements'] = 1 + .012 * S.trades.length - .01 * S.embargo.length;
    f['Taxes'] = 1 - (S.tax - 34) * .005;
    f['Inflation'] = 1 - Math.max(0, S.infl - 6) * .003;
    f['War industry demand'] = 1 + Math.min(.05, (S.def - 5) * .002);
    return f;
  };
  // Partners keep a basic level of budget support going as long as opinion holds
  TW.standingAid = (S) => { if (S.id !== 'ua') return 0; const w = Object.keys(S.op).filter((c) => COUNTRIES[c].t === 'west'); return clamp((w.reduce((a, c) => a + S.op[c], 0) / w.length - 40) * 9, 0, 380); };
  TW.budget = (G, s) => {
    const S = G.sides[s], wk = S.gdp / 52, b = {};
    b.tax = wk * S.tax / 100;
    b.energy = s === 'ru' ? 2300 * G.world.oil * (1 - S.sanc * .0055) * clamp(.4 + S.fuel / 100, .4, 1.05) : 0;
    b.food = (s === 'ua' ? 210 * (.25 + .75 * G.world.sea / 100) : 330) * (S.foodExp / 100) * clamp(S.food / 45, 0, 1);
    b.aid = S.aid.filter((a) => a.k === 'money').reduce((a, x) => a + x.v, 0) + TW.standingAid(S);
    b.civil = -(S.gdp0 / 52) * (s === 'ua' ? .315 : .362) * S.civ / 100;
    b.defence = -wk * S.def / 100;
    const rate = .035 + .05 * clamp(S.debt / S.gdp - (s === 'ua' ? .7 : .15), 0, 1.6) + S.infl * .0012;
    b.interest = -(S.debt * rate * (s === 'ua' ? .35 : 1)) / 52;
    b.net = Object.values(b).reduce((a, x) => a + x, 0);
    b.rate = rate; S.bud = b;
    // Defence account
    const men = (S.active + S.reserve + S.train.reduce((a, t) => a + t.n, 0)) * (s === 'ua' ? .44 : .72);
    let up = 0; for (const c of EQN) up += S.eq[c].n * EQ[c].maint; up *= S.maint / 100;
    const lineCap = S.ind * (.6 + .4 * clamp(S.energy / 80, 0, 1)) * (1 - S.sanc * .0022);
    S.dbud = { inn: -b.defence, pay: men, maint: up, research: S.rnd * (s === 'ua' ? 1 : 3.2), lines: lineCap * .82, cap: lineCap };
    return b;
  };
  const economy = (G, s) => {
    const S = G.sides[s], f = TW.gdpFactors(G, s);
    const target = S.base * Object.values(f).reduce((a, x) => a * x, 1) * (1 + .0002 * G.week);
    S.gdp += (target - S.gdp) * .045;
    const b = TW.budget(G, s), d = S.dbud;
    S.tre += b.net;
    if (S.tre < 0) { // borrow, or print money when lenders are out of reach
      const limit = S.gdp * (s === 'ua' ? 1.35 : .5), can = Math.max(0, Math.min(-S.tre, limit - S.debt));
      S.debt += can; const gap = -S.tre - can; S.tre = 0;
      if (gap > 1) { S.infl += clamp(gap / (S.gdp / 52) * 7, 0, 2.5); S.stability -= .5; if (!S.warnDebt) { S.warnDebt = 1; log(G, 'eco', TW.SIDES[s].name + ' can no longer borrow', 'The central bank is printing money to cover the budget. Prices are rising.', s); } }
    } else if (S.tre > S.gdp * .02 && S.debt > 0 && s === 'ua') { const pay = (S.tre - S.gdp * .02) * .1; S.tre -= pay; S.debt -= pay; }
    // Defence account: pay, then upkeep, research, production lines
    S.acct += d.inn;
    const spend = (x) => { const v = Math.min(Math.max(0, S.acct), x); S.acct -= v; return x > 0 ? v / x : 1; };
    const paid = spend(d.pay), kept = spend(d.maint), sci = spend(d.research);
    if (paid < .97) { S.morale -= (1 - paid) * 5; S.arrears = 1; } else S.arrears = 0;
    S.ready += ((.62 + .3 * kept * (S.maint / 100)) * (S.log > 40 ? 1 : .94) - S.ready) * .12; S.ready = clamp(S.ready, .3, .97);
    if (S.res.id) {
      S.res.pts += (3 + S.rnd * .34) * sci; const t = TECH.find((x) => x.id === S.res.id);
      if (S.res.pts >= t.cost) { S.tech[t.id] = 1; S.res = { id: null, pts: S.res.pts - t.cost }; if (s === G.side) log(G, 'tech', 'Research finished: ' + t.n, t.d, s); else if (rnd(G) < .5) log(G, 'tech', 'Intelligence: the enemy is fielding ' + t.n.toLowerCase(), t.d, s); }
    }
    // Lines: money follows the weights
    const tot = Object.values(S.lines).reduce((a, x) => a + x, 0) || 1, eff = spend(d.lines) * d.lines * (1 + mod(S, 'prod')) * (s === 'ru' ? 1.12 : 1);
    S.made = {};
    for (const c in S.lines) { const u = (eff * S.lines[c]) / tot / EQ[c].cost * (c === 'shells' ? 1 + mod(S, 'shellp') : 1); if (u > 0) { TW.addEq(S, c, u, c === 'drones' ? 1.05 : 1.08); S.made[c] = u; } }
    S.ind = clamp(S.ind * (1 + (S.def > 18 || (s === 'ru' && S.def > 6) ? (s === 'ru' ? .0006 : .0018) : .0004)), 20, 4000);
    for (const o2 of S.orders) if (--o2.wk <= 0) { TW.addEq(S, o2.c, o2.q, o2.ql); if (s === G.side) log(G, 'eco', 'Delivered: ' + o2.n, Math.round(o2.q) + ' ' + (EQ[o2.c].u || 'units') + ' reached the army.', s); }
    S.orders = S.orders.filter((x) => x.wk > 0);
    for (const p of S.projects) if (--p.wk <= 0) TW.finishProject(G, s, p);
    S.projects = S.projects.filter((x) => x.wk > 0);
    // Energy, fuel, food, prices
    const winter = [11, 0, 1].includes(TW.month(G));
    S.energy = clamp(S.energy + (.75 + mod(S, 'grid') * 1.2) * (S.energy < 92 ? 1 : 0) - (winter ? .55 : 0));
    const fg = (s === 'ru' ? 3.6 : 1.5 + 1.3 * G.world.sea / 100 + (S.tre > 0 ? .5 : 0)) + S.fuelGain - (s === 'ru' ? 1.7 : 1.5) * S.tempo * (S.eq.tanks.n + S.eq.afv.n * .3) / (s === 'ru' ? 3600 : 2100);
    S.fuel = clamp(S.fuel + fg * .8); S.fuelNet = fg * .8;
    const farm = RID.reduce((a, id) => a + (REGIONS[id].home === 'ua' ? REGIONS[id].farm * TW.share(G, id, 'ua') : 0), 0) / 115, m = TW.month(G);
    const fd = (m >= 6 && m <= 8 ? (s === 'ua' ? 6.4 * farm : 5.4) : 0) - .72 - S.foodExp * .0085;
    S.food = clamp(S.food + fd); S.foodNet = fd;
    const it = 5 + S.sanc * .05 + Math.max(0, S.def - (s === 'ua' ? 26 : 6)) * (s === 'ua' ? .25 : .9) + (S.food < 25 ? 6 : 0) + (S.fuel < 20 ? 5 : 0) + (S.energy < 40 ? 4 : 0) + Math.max(0, -b.net) / (S.gdp / 52) * 28;
    S.infl += (it - S.infl) * .035;
  };
  TW.addEq = (S, c, n, q) => { const e = S.eq[c], t = e.n + n; if (t > 0) e.q = (e.n * e.q + n * q) / t; e.n = t; };
  TW.finishProject = (G, s, p) => {
    const S = G.sides[s], g = G.reg[p.r];
    if (p.id === 'grid') S.energy = clamp(S.energy + 14); else if (p.id === 'factory') S.ind *= 1.12; else if (p.id === 'refinery') S.fuelGain += 1.2; else if (p.id === 'rail') S.log = clamp(S.log + 5);
    else if (p.id === 'grain') S.food = clamp(S.food + 14); else if (p.id === 'civil') S.base *= 1.03; else if (p.id === 'social') { S.support = clamp(S.support + 4); S.exh = clamp(S.exh - 3); }
    else if (p.id === 'fort') g.fort[s] = clamp(g.fort[s] + 22 * (1 + mod(S, 'fort'))); else if (p.id === 'infra') g.infra = clamp(g.infra + 20); else if (p.id === 'depot') g.depot[s] = Math.min(3, (g.depot[s] || 0) + 1); else if (p.id === 'shield') g.shield = Math.min(3, g.shield + 1);
    if (s === G.side) log(G, 'home', 'Completed: ' + p.n, p.r ? REGIONS[p.r].name : '', s);
  };
  TW.LOCAL = { fort: { n: 'Build fortifications', cost: 90, wk: 5, d: '+22 defences' }, infra: { n: 'Repair roads and rail', cost: 110, wk: 5, d: '+20 infrastructure' }, depot: { n: 'Supply depot', cost: 80, wk: 4, d: '+5% supply here, up to 3' }, shield: { n: 'Air defence cover', cost: 130, wk: 5, d: 'Reduces strike damage here, up to 3' } };

  // ---------- Orders the leader can give ----------
  const need = (ok, why) => { if (!ok) throw new Error(why); };
  TW.act = (G, s, a, x = {}) => { // returns '' or the reason it was refused
    const S = G.sides[s];
    try {
      if (a === 'buy') {
        const c = TW.CONTRACTS[s].find((k) => k.id === x.id); need(S.acct >= c.cost, 'Not enough money in the defence account.');
        need(!c.need || S.op[c.need[0]] >= c.need[1], c.need && COUNTRIES[c.need[0]].n + ' will only sell when their opinion of you reaches ' + c.need[1] + '.');
        need(!c.lim || (S.sold[c.id] || 0) < c.lim, 'The storage sites are empty.'); need(S.orders.length < 14, 'Too many open contracts. Wait for deliveries.');
        S.sold[c.id] = (S.sold[c.id] || 0) + 1; S.acct -= c.cost; S.orders.push({ id: c.id, c: c.c, n: c.n, q: c.q, ql: c.ql, wk: c.wk, w0: c.wk });
      } else if (a === 'raise') {
        const b = BRIG[x.k]; need(S.acct >= b.cost, 'Not enough money in the defence account.'); need(S.reserve >= b.men, 'Not enough trained reserves.'); S.acct -= b.cost; S.reserve -= b.men; S.active += b.men; S.brig[x.k]++;
      } else if (a === 'disband') { need(S.brig[x.k] > 1, 'You need to keep at least one.'); S.brig[x.k]--; }
      else if (a === 'project' || a === 'local') {
        const p = a === 'project' ? TW.PROJECTS[x.id] : TW.LOCAL[x.id], cost = p.cost[s] || p.cost; need(S.tre >= cost, 'The treasury cannot cover this.');
        need(!S.projects.some((q) => q.id === x.id && q.r === x.r), 'This is already under way.');
        S.tre -= cost; S.projects.push({ id: x.id, r: x.r, n: p.n, wk: p.wk, w0: p.wk });
      } else if (a === 'mob') { need(x.v !== S.mob, 'This is already the policy.'); const pc = 8 * Math.abs(x.v - S.mob); need(S.pc >= pc, 'You need ' + pc + ' political capital.'); S.pc -= pc; if (x.v > S.mob) { const d = TW.MOB[x.v].sup - TW.MOB[S.mob].sup; S.support = clamp(S.support + d * .45); S.stability = clamp(S.stability + d * .2); } S.mob = x.v; log(G, 'home', TW.SIDES[s].name + ': ' + TW.MOB[x.v].n.toLowerCase(), 'Recruitment policy has changed.', s); }
      else if (a === 'research') { need(TW.canResearch(S, TECH.find((t) => t.id === x.id)), 'Finish the earlier step first.'); if (S.res.id && S.res.id !== x.id) S.res.pts *= .5; S.res.id = x.id; }
      else if (a === 'diplo') return TW.diplo(G, s, x.act, x.c);
      else if (a === 'speech') { need(S.pc >= 10, 'You need 10 political capital.'); need(!(S.cool.speech > G.week), 'Wait a few weeks before the next address.'); S.pc -= 10; S.support = clamp(S.support + 4 * (S.support < 50 ? .7 : 1)); S.morale = clamp(S.morale + 2); S.cool.speech = G.week + 6; }
      else if (a === 'fund') { need(S.tre >= x.v, 'The treasury cannot cover this.'); S.tre -= x.v; S.acct += x.v; }
      return '';
    } catch (e) { return e.message; }
  };
  TW.canResearch = (S, t) => !S.tech[t.id] && (t.t === 1 || !!S.tech[t.id[0] + (t.t - 1)]);

  // ---------- Diplomacy ----------
  TW.diploOdds = (G, s, act, cid) => { // null = not available, otherwise 0..1
    const S = G.sides[s], C = COUNTRIES[cid], op = S.op[cid], west = C.t === 'west';
    const bad = G.sides[foe(s)].op[cid];
    if (act === 'relations') return op >= 97 ? null : 1;
    if (act === 'embargo') return S.embargo.includes(cid) ? null : 1;
    if (act === 'arms' || act === 'money') { if (S.aid.some((a) => a.c === cid && a.k === act)) return null; if ((s === 'ua' && !west && C.t !== 'mid') || (s === 'ru' && C.t !== 'east')) return null; return clamp((op - 42) / 52 + (S.standing - 50) / 260 - S.exh / 420 - (act === 'arms' ? G.world.esc / 480 : 0) - (bad > 45 ? .12 : 0), 0, .95); }
    if (act === 'trade') return S.trades.includes(cid) || S.embargo.includes(cid) ? null : clamp((op - 38) / 48, 0, .95);
    if (act === 'sanction') { if (s === 'ru' || S.cool['s' + cid] > G.week) return null; return clamp((op - 45) / 50 - (bad > 40 ? .35 : 0), 0, .92); }
    if (act === 'evade') return s === 'ua' || west || S.sanc < 12 ? null : clamp((op - 44) / 40, 0, .9);
    if (act === 'pact') return S.pacts.includes(cid) ? null : op < 78 ? 0 : clamp((op - 72) / 34, 0, .85);
    if (act === 'mediate') return C.t === 'mid' || cid === 'cn' || cid === 'us' ? clamp(.35 + op / 160, 0, .9) : null;
    return null;
  };
  TW.diplo = (G, s, act, cid) => {
    const S = G.sides[s], A = TW.DIPLO[act], C = COUNTRIES[cid], p = TW.diploOdds(G, s, act, cid), key = act + cid, me = s === G.side;
    if (p === null) return 'This is not possible with ' + C.n + ' right now.';
    if (S.pc < A.pc) return 'You need ' + A.pc + ' political capital.';
    if (S.cool[key] > G.week) return C.n + ' will consider this again in ' + (S.cool[key] - G.week) + ' weeks.';
    S.pc -= A.pc; S.cool[key] = G.week + (act === 'relations' ? 4 : 9);
    const say = (t, x) => { if (me) log(G, 'world', t, x, s); };
    if (rnd(G) > p) { S.op[cid] = clamp(S.op[cid] - 2); say(C.n + ' declined', A.n + ': not this time.'); return ''; }
    if (act === 'relations') { const v = 3 + Math.round(rnd(G) * 4); S.op[cid] = clamp(S.op[cid] + v); say('Warmer relations with ' + C.n, 'Their opinion of you rose by ' + v + '.'); }
    if (act === 'arms') { const k = C.w / 100 * (S.pacts.includes(cid) ? 1.3 : 1); S.aid.push({ c: cid, k: 'arms', v: k, w: 12 }); S.op[cid] = clamp(S.op[cid] - 4); G.world.esc = clamp(G.world.esc + 2 * k + .5); log(G, 'world', C.n + ' will send weapons to ' + TW.SIDES[s].name, 'Deliveries run for twelve weeks.', s); }
    if (act === 'money') { const v = Math.round(C.w * (s === 'ua' ? 5.6 : 9) * (.8 + rnd(G) * .4)); S.aid.push({ c: cid, k: 'money', v, w: 26 }); S.op[cid] = clamp(S.op[cid] - 4); log(G, 'world', C.n + ' funds ' + TW.SIDES[s].name, '$' + v + 'M a week for half a year.', s); }
    if (act === 'trade') { S.trades.push(cid); say('Trade agreement with ' + C.n, 'GDP will grow faster.'); }
    if (act === 'sanction') { const v = 2 + C.w / 16; G.sides[foe(s)].sanc = clamp(G.sides[foe(s)].sanc + v); S.cool['s' + cid] = G.week + 26; log(G, 'world', C.n + ' tightens sanctions on ' + TW.SIDES[foe(s)].name, '', s); }
    if (act === 'evade') { S.sanc = clamp(S.sanc - 1.5 - C.w / 45); S.standing = clamp(S.standing - 1); say(C.n + ' helps trade continue', 'Pressure from sanctions is lower.'); }
    if (act === 'pact') { S.pacts.push(cid); G.world.esc = clamp(G.world.esc + 9); S.support = clamp(S.support + 4); if (cid === 'by' && s === 'ru') G.world.by = 1; log(G, 'key', TW.SIDES[s].name + ' and ' + C.n + ' sign a security agreement', cid === 'by' ? 'Belarus opens its territory to Russian forces.' : 'Weapons deliveries will be larger, and opinion will fall more slowly.', s); }
    if (act === 'embargo') { S.embargo.push(cid); S.trades = S.trades.filter((x) => x !== cid); S.op[cid] = clamp(S.op[cid] - 25); if (s === 'ru') for (const a of G.sides.ua.aid) if (a.c === cid && a.k === 'money') a.v *= .8; log(G, 'world', TW.SIDES[s].name + ' imposes sanctions on ' + C.n, '', s); }
    if (act === 'mediate') { G.talks.trust = clamp(G.talks.trust + 7 + rnd(G) * 6); G.world.esc = clamp(G.world.esc - 3); say(C.n + ' offers to host talks', 'Trust between the two sides has grown.'); }
    return '';
  };
  const ARMS = { ua: { shells: 55, afv: 24, arty: 9, tanks: 7, ad: 4.5, drones: 5, missiles: 12, air: .5 }, ru: { shells: 260, drones: 26, missiles: 60, arty: 10 } };
  const abroad = (G, s) => {
    const S = G.sides[s];
    for (const a of S.aid) { a.w--; if (a.k === 'arms') for (const c in ARMS[s]) TW.addEq(S, c, ARMS[s][c] * a.v * (s === 'ru' ? 1.6 : 1), s === 'ua' ? 1.3 : .85); }
    for (const a of S.aid.filter((q) => q.w <= 0)) if (s === G.side) log(G, 'world', COUNTRIES[a.c].n + (a.k === 'arms' ? ': weapons package completed' : ': funding has ended'), 'You can ask again.', s);
    S.aid = S.aid.filter((q) => q.w > 0);
    for (const c in S.op) { const base = COUNTRIES[c][s] - (COUNTRIES[c].t === 'west' && s === 'ua' ? S.exh * .14 : 0) + (COUNTRIES[c].t === 'west' && s === 'ua' ? clamp((G.held0 - TW.heldShare(G)) * 110, -4, 22) : 0) + (S.standing - 55) * .15 + (S.pacts.includes(c) ? 12 : 0) - (S.embargo.includes(c) ? 25 : 0); S.op[c] = clamp(S.op[c] + (base - S.op[c]) * .02 + (rnd(G) - .5) * .8); }
    S.pc = clamp(S.pc + 1.6 + S.support / 45 + S.stability / 80);
    S.sanc = clamp(S.sanc - (s === 'ru' ? .04 : 0));
  };

  // ---------- War ----------
  const loseMen = (S, k) => { const n = Math.min(S.active * .3, k); S.active -= n; S.cas += n; const back = .5 + mod(S, 'med'); S.dead += n * (1 - back) * .62; S.train.push({ n: n * back * .8, w: 7, q: 1.08 }); return n; };
  const loseEq = (S, c, n) => { n = Math.min(S.eq[c].n, n); S.eq[c].n -= n; S.lost[c] = (S.lost[c] || 0) + n; return n; };
  const strikes = (G, s, rep) => {
    const S = G.sides[s], E = G.sides[foe(s)], t = S.strike.t; if (t === 'none') return;
    const n = Math.min(S.eq.missiles.n * .5, [0, 18, 42, 85][S.strike.i] * (s === 'ru' ? 1.7 : 1)); if (n < 2) return;
    S.eq.missiles.n -= n;
    const ad = E.eq.ad.n * E.eq.ad.q * (1 + mod(E, 'ad')), stop = clamp(.18 + .72 * ad / (ad + (s === 'ua' ? 480 : 190)) - (S.eq.missiles.q - 1) * .25, .15, .9);
    const hit = n * (1 - stop) * (1 + mod(S, 'strike')) * (.75 + rnd(G) * .5) * S.eq.missiles.q;
    loseEq(E, 'ad', E.eq.ad.n * .0012 + n * .006);
    rep.strikes.push({ s, t, n: Math.round(n), stop: Math.round(stop * 100) });
    if (t === 'energy') { E.energy = clamp(E.energy - hit * (s === 'ru' ? .1 : .09) * (1 - mod(E, 'grid'))); E.fuel = clamp(E.fuel - hit * .1); E.support = clamp(E.support + .35 - hit * .008); S.standing = clamp(S.standing - .1 - hit * .012); G.world.esc = clamp(G.world.esc + .15); }
    if (t === 'industry') { E.ind *= 1 - clamp(hit * (s === 'ru' ? .00055 : .0004) * (1 - mod(E, 'hard')), 0, .05); E.gdp *= 1 - hit * (s === 'ru' ? .00012 : .00001); }
    if (t === 'logistics') { E.log = clamp(E.log - hit * .035, 25, 100); for (const id of RID) if (G.reg[id].hot && TW.share(G, id, foe(s)) > .05) G.reg[id].infra = clamp(G.reg[id].infra - hit * .018 * (1 - .25 * G.reg[id].shield), 25, 100); }
    if (t === 'airbases') { loseEq(E, 'air', hit * .035); loseEq(E, 'ad', hit * .09); }
    if (t === 'ports') { if (s === 'ru') { G.world.sea = clamp(G.world.sea - hit * .08, 5, 100); G.reg.odesa.infra = clamp(G.reg.odesa.infra - hit * .05, 20, 100); } else { loseEq(E, 'naval', hit * .02); G.world.sea = clamp(G.world.sea + hit * .06); } }
    if (s === 'ua' && t !== 'logistics' && t !== 'ports') G.world.esc = clamp(G.world.esc + hit * .012);
  };
  const war = (G, rep) => {
    for (const id of RID) G.reg[id].hot = 0;
    if (G.talks.cease > 0) { for (const s of ['ua', 'ru']) G.sides[s].tempo = .3; return; }
    const F = TW.frontState(G), season = TW.season(G).k, tempo = { ua: .5, ru: .5 }, flips = [];
    for (const id in F.sec) {
      const x = F.sec[id], g = G.reg[id], R = REGIONS[id];
      for (const s of ['ua', 'ru']) {
        const d = foe(s), f = front(G, s, id), P = TW.POSTURE[f.st], Q = TW.POSTURE[front(G, d, id).st];
        const A = F.P[s].att * F[s][id] * x.sup[s], B = F.P[d].def * F[d][id] * x.sup[d];
        tempo[s] += F[s][id] * (P.use - .5);
        if (!x.len[s] || !P.att) { if (x.len[s] && x.len[d]) { loseMen(G.sides[s], Math.min(A, B) * .007); } continue; }
        g.hot = 1;
        const st = f.st >= 3 ? f : null, post = st ? 1 : .45 / .85;
        const ratio = TW.odds(G, F, s, id) * post * (.84 + rnd(G) * .32);
        const I = Math.min(A, B * 1.4) * P.use, big = f.st >= 3 ? 1 : .3;
        const la = loseMen(G.sides[s], I * .068 * big * P.own * clamp(ratio, .3, 3) ** -.4), ld = loseMen(G.sides[d], I * .051 * big * Q.own * clamp(ratio, .3, 3) ** .35);
        rep.cas[s] += la; rep.cas[d] += ld;
        for (const [side2, l, k] of [[s, la, 1.35], [d, ld, .85]]) { const Z = G.sides[side2], h = l * k * (1 - mod(Z, 'armor')); for (const [c, v] of [['tanks', 4], ['afv', 10], ['arty', 2.6]]) rep.eq[side2][c] = (rep.eq[side2][c] || 0) + loseEq(Z, c, h * v * Math.min(1, fill(Z, c) * 1.1)); }
        // Ground
        const pace = f.st >= 3 ? 1 : .5;
        let gain = ratio > 1 ? 1.25 * (ratio - 1) * Math.sqrt(x.len[s]) * season * pace / (1 + g.fort[d] / 45) : 0;
        if (ratio > 1.8) gain *= 1 + (ratio - 1.8) * .9;
        if (TW.POSTURE.indexOf(Q) === 0) gain += .8;
        g.adv[s] = Math.min(g.adv[s] * .8 + Math.min(gain, 13), 16);
        const T = x.T[s].map(([i, w]) => [i, w ** 1.4 * (.7 + rnd(G) * .6) / (1 + cells[i].city * .8), 1 + cells[i].city * (R.home === d || cells[i].city > 1 ? 1.6 : 1) + (w < .5 ? 2.2 : 0)]).sort((a, b) => b[1] - a[1]);
        let took = 0;
        while (T.length && g.adv[s] >= T[0][2]) { const [i, , c] = T.shift(); g.adv[s] -= c; flips.push([i, s, d, id]); took++; }
        if (took) { g.fort[d] = clamp(g.fort[d] - took * 2.2); g.fort[s] = clamp(g.fort[s] * .93); g.infra = clamp(g.infra - took * .4, 25, 100); if (took > 4) { const Z = G.sides[d]; loseMen(Z, took * .22); } }
        g.infra = clamp(g.infra - big * .06, 25, 100);
      }
      for (const s of ['ua', 'ru']) if (x.len[foe(s)]) { const st = front(G, s, id).st; g.fort[s] = clamp(g.fort[s] + [0, 1.5, .8, .3, .1][st] * (1 + mod(G.sides[s], 'fort')) * (1 - g.fort[s] / 130)); }
    }
    for (const [i, s, , id] of flips) { G.cells[i] = own(s); rep.gain[id] = (rep.gain[id] || 0) + own(s); if (cells[i].city) { const n = TW.map.cities.find((c) => c.cell === i); if (n) TW.cityFalls(G, n, s); } }
    // Cut-off pockets
    for (const s of ['ua', 'ru']) { const d = TW.supply(G, s); let lostCells = 0; for (const c of cells) if (G.cells[c.i] === own(s) && d[c.i] > 1e8 && rnd(G) < (c.city ? .12 : .4)) { G.cells[c.i] = -own(s); rep.gain[RID[c.r]] = (rep.gain[RID[c.r]] || 0) - own(s); lostCells++; if (c.city) { const n = TW.map.cities.find((q) => q.cell === c.i); if (n) TW.cityFalls(G, n, foe(s)); } } if (lostCells) { loseMen(G.sides[s], lostCells * .5); if (lostCells > 3) log(G, 'war', TW.SIDES[s].adj + ' units cut off', 'Encircled positions are being lost.', s); } }
    for (const s of ['ua', 'ru']) {
      const S = G.sides[s], E = G.sides[foe(s)]; S.tempo = tempo[s] * (s === 'ru' ? 1 : 1);
      S.eq.shells.n = Math.max(0, S.eq.shells.n - TW.shellNeed(S) * (.45 + .55 * TW.ammo(S)));
      const du = S.eq.drones.n * .085 * tempo[s]; S.eq.drones.n -= du; S.lost.drones = (S.lost.drones || 0) + du;
      loseEq(S, 'air', S.eq.air.n * .0035 * tempo[s] * clamp(E.eq.ad.n * E.eq.ad.q / 300, .3, 1.6)); loseEq(S, 'ad', S.eq.ad.n * .0025 * tempo[s]);
    }
    const nu = G.sides.ua.eq.naval, nr = G.sides.ru.eq.naval, bal = clamp(58 + nu.n * nu.q * 1.1 - nr.n * nr.q * .75 + (TW.share(G, 'odesa', 'ua') - 1) * 90, 5, 100);
    G.world.sea = clamp(G.world.sea + (bal - G.world.sea) * .02, 5, 100);
    loseEq(G.sides.ru, 'naval', nu.n * nu.q * .0035); loseEq(G.sides.ua, 'naval', nr.n * .003);
  };
  TW.cityFalls = (G, c, s) => {
    const d = foe(s), big = c.s; log(G, c.s > 1 ? 'key' : 'war', TW.SIDES[s].adj + ' forces take ' + c.n, REGIONS[c.r].name, s);
    G.sides[s].morale = clamp(G.sides[s].morale + big * 1.2); G.sides[s].support = clamp(G.sides[s].support + big * .8); G.sides[d].morale = clamp(G.sides[d].morale - big * 1.3); G.sides[d].support = clamp(G.sides[d].support - big);
    if (REGIONS[c.r].home === 'ru' && s === 'ua') G.world.esc = clamp(G.world.esc + 4 * big);
    if (c.n === 'Kyiv' && s === 'ru') { TW.applyFx(G, 'ua', { stability: -30, morale: -14, pc: -40, west: 8 }); log(G, 'key', 'The government leaves Kyiv', 'Ministries continue their work from the west.', 'ua'); }
  };

  // ---------- People and society ----------
  const people = (G, s, rep) => {
    const S = G.sides[s], M = TW.MOB[S.mob], T = TW.TRAIN[S.trainLen];
    const will = clamp(.55 + S.support / 130 - S.exh / 260, .35, 1.2);
    S.intake = M[s] * will; S.train.push({ n: S.intake, w: T.w, q: T.q * (1 + mod(S, 'train')) });
    for (const t of S.train) if (--t.w <= 0) { const n = S.active + S.reserve; S.xp = clamp((S.xp * n + t.q * .97 * t.n) / (n + t.n), .5, 1.6); S.reserve += t.n; }
    S.train = S.train.filter((t) => t.w > 0);
    const gap = TW.menNeeded(S) - S.active; if (gap > 0) { const n = Math.min(gap, S.reserve, 26); S.active += n; S.reserve -= n; } else if (gap < -5) { S.active += gap * .2; S.reserve -= gap * .2; }
    const lossRate = rep.cas[s] / Math.max(80, S.active), ground = Object.entries(rep.gain).reduce((a, [id, v]) => a + v * own(s) * (REGIONS[id].home === s ? 1.4 : 1), 0);
    S.trend = S.trend * .86 + ground;
    const F = rep.sup[s];
    const mt = 58 + (s === 'ua' ? 9 : 0) + (F - .8) * 45 + (TW.ammo(S) - .7) * 14 + clamp(S.trend * .6, -16, 12) - S.exh * .22 - lossRate * 700 + (S.support - 55) * .16 + (S.maint - 100) * .05 - (S.arrears ? 10 : 0) + (TW.manning(S) - .9) * 22;
    S.morale = clamp(S.morale + (mt - S.morale) * .07);
    S.exh = clamp(S.exh + (G.talks.cease > 0 ? -.35 : .1 + lossRate * 16 + S.mob * .035 + Math.max(0, S.infl - 12) * .008 + (S.energy < 45 ? .08 : 0)) - S.exh * .0016);
    const terr = s === 'ua' ? clamp((TW.heldShare(G) - G.held0) * 80, -14, 14) : (G.held0 - TW.heldShare(G)) * 60 - (1 - ['bryansk', 'kursk', 'belgorod', 'voronezh', 'rostov', 'krasnodar'].reduce((a, id) => a + TW.share(G, id, 'ru'), 0) / 6) * 60;
    const st = (s === 'ua' ? 80 : 68) + clamp(terr, -30, 14) - S.exh * .42 + TW.MOB[S.mob].sup * .55 - Math.max(0, S.infl - 8) * .8 - Math.max(0, S.tax - 36) * .9 + (S.civ - 100) * .22 - Math.max(0, 50 - S.energy) * .25 - Math.max(0, 25 - S.food) * .7 + clamp(S.trend * .35, -9, 7) + (s === G.side ? Math.min(5, TW.firm(G)) : 0);
    S.supTarget = clamp(st); S.support = clamp(S.support + (st - S.support) * .045);
    const sb = 34 + S.support * .52 - Math.max(0, S.infl - 12) * .7 + (S.civ - 100) * .15 - (S.food < 15 ? 12 : 0) + (S.pc > 60 ? 3 : 0);
    S.stability = clamp(S.stability + (sb - S.stability) * .045);
    S.standing = clamp(S.standing + ((s === 'ua' ? 72 : 26) - S.standing) * .008);
    S.log = clamp(S.log + (68 - S.log) * .03, 20, 100);
  };

  // ---------- Peace ----------
  const relief = { ru: { none: -8, part: 9, full: 20 }, ua: { none: 0, part: -3, full: -9 } };
  const status = { ru: { neutral: 16, open: -3, guard: -15 }, ua: { neutral: -15, open: -4, guard: 17 } };
  TW.contested = (G) => RID.filter((id) => { const a = TW.share(G, id, REGIONS[id].home); return a < 1; });
  TW.regionValue = (id) => REGIONS[id].pop * 1.2 + REGIONS[id].ind * .5 + (id === 'crimea' ? 3 : 0);
  // How a side sees a settlement. 0 or more means it would sign.
  TW.judge = (G, s, D) => {
    const S = G.sides[s], E = G.sides[foe(s)], parts = {}; let terr = 0;
    for (const id of TW.contested(G)) {
      const now = TW.share(G, id, s), then = D.terr[id] === 'line' || !D.terr[id] ? now : D.terr[id] === s ? 1 : 0;
      const care = s === 'ua' ? 1.15 : id === 'crimea' ? 1.7 : REGIONS[id].home === 'ru' ? 1.8 : 1;
      terr += (then - now) * TW.regionValue(id) * care;
      if (s === 'ua') terr -= (1 - now) * TW.regionValue(id) * .22; // accepting a lasting loss is hard even at the current line
    }
    parts['Territory'] = terr * 1.9; parts['Status'] = status[s][D.status]; parts['Sanctions'] = relief[s][D.relief];
    parts['Reparations'] = D.rep * (s === 'ru' ? -.13 : .09);
    parts['War weariness'] = (S.exh - 44) * .62 + Math.max(0, 45 - S.support) * .5 + Math.max(0, 42 - S.stability) * .6;
    parts['Battlefield outlook'] = -clamp(S.trend, -18, 18) * .9 - clamp((TW.power(G, s).att / Math.max(1, TW.power(G, foe(s)).def) - .75) * 22, -14, 14);
    if (s === 'ua' && TW.heldShare(G) < .68) parts['Survival'] = (.68 - TW.heldShare(G)) * 110;
    parts['Trust'] = (G.talks.trust - 38) * .3; parts['Enemy resolve'] = (E.support - E.exh - 30) * .1;
    return { score: Object.values(parts).reduce((a, x) => a + x, 0), parts };
  };
  TW.ceaseScore = (G, s) => { const S = G.sides[s]; return (S.exh - 40) * .7 + (G.talks.trust - 32) * .6 - clamp(S.trend, -15, 15) * 1.3 + (TW.ammo(S) < .5 ? 9 : 0) + (S.morale < 45 ? 8 : 0); };
  TW.propose = (G, s, D) => { // player's treaty offer to the other side
    const t = G.talks; if (t.cool > G.week) return { err: 'The other side will not meet again for ' + (t.cool - G.week) + ' weeks.' };
    const J = TW.judge(G, foe(s), D); t.meet++; t.last = { D, score: J.score, w: G.week };
    if (J.score >= 0) { TW.sign(G, D); return { ok: 1 }; }
    t.cool = G.week + 5; t.trust = clamp(t.trust + (J.score > -18 ? 4 : J.score < -50 ? -5 : 0));
    log(G, 'world', 'Peace proposal rejected', J.score > -18 ? 'They were close to accepting. Talks continue.' : 'The positions are still far apart.', s);
    return { no: J };
  };
  TW.cease = (G, s) => {
    const t = G.talks; if (t.cease) return 'A ceasefire is already in force.'; if (t.cool > G.week) return 'The other side will not meet again for ' + (t.cool - G.week) + ' weeks.';
    if (TW.ceaseScore(G, foe(s)) + rnd(G) * 8 > 0) { t.cease = 12; t.trust = clamp(t.trust + 8); G.world.esc = clamp(G.world.esc - 10); log(G, 'key', 'Ceasefire', 'Guns fall silent along the front for twelve weeks.'); return ''; }
    t.cool = G.week + 4; log(G, 'world', TW.SIDES[foe(s)].name + ' refuses a ceasefire', 'They believe time is on their side.', s); return 'refused';
  };
  TW.breach = (G, s) => { G.talks.cease = 0; G.talks.trust = clamp(G.talks.trust - 30); G.sides[s].standing = clamp(G.sides[s].standing - 12); for (const c in G.sides[s].op) G.sides[s].op[c] = clamp(G.sides[s].op[c] - 5); log(G, 'key', TW.SIDES[s].name + ' ends the ceasefire', 'Fighting resumes.', s); };
  // Regions the player has declared non-negotiable: popular at home, corrosive at the table, painful to give up
  TW.firm = (G) => TW.contested(G).filter((id) => G.reg[id].stance === 'firm').length;
  TW.broken = (G, D) => TW.contested(G).filter((id) => G.reg[id].stance === 'firm' && (D.terr[id] === foe(G.side) || (D.terr[id] !== G.side && TW.share(G, id, G.side) < .98)));
  TW.sign = (G, D) => {
    const broken = TW.broken(G, D).length, me = G.sides[G.side]; me.support = clamp(me.support - broken * 7); me.stability = clamp(me.stability - broken * 6);
    for (const id in D.terr) if (D.terr[id] === 'ua' || D.terr[id] === 'ru') for (const i of by[RID.indexOf(id)]) G.cells[i] = own(D.terr[id]);
    G.sides.ru.tre -= D.rep * 1000; G.sides.ua.tre += D.rep * 1000; if (D.relief !== 'none') G.sides.ru.sanc *= D.relief === 'full' ? .1 : .5;
    log(G, 'key', 'Peace treaty signed', 'The war is over.'); TW.finish(G, 'peace', D);
  };

  TW.finish = (G, type, D) => {
    const s = G.side, S = G.sides[s], E = G.sides[foe(s)], held = TW.heldShare(G), parts = [];
    const ru = ['bryansk', 'kursk', 'belgorod', 'voronezh', 'rostov', 'krasnodar'].reduce((a, id) => a + TW.share(G, id, 'ru'), 0) / 6;
    const terr = s === 'ua' ? clamp((held - .55) / .45 * 100) : clamp(38 + (G.held0 - held) * 260 - (1 - ru) * 200);
    parts.push(['Territory', terr, .34]); parts.push(['Economy', clamp(S.gdp / S.gdp0 * 100 - 30 - Math.max(0, S.debt / S.gdp - 1) * 25), .16]); parts.push(['National unity', clamp((S.support + S.stability) / 2), .16]);
    parts.push(['Lives', clamp(100 - S.cas / (s === 'ua' ? 9 : 14)), .16]); parts.push(['World standing', clamp(S.standing), .08]);
    parts.push(['Settlement', type === 'peace' && D ? clamp(50 + status[s][D.status] * 1.6 + relief[s][D.relief] * .9 + D.rep * (s === 'ua' ? .15 : -.15)) : type === 'restored' ? (s === 'ua' ? 85 : 15) : 25, .1]);
    let score = parts.reduce((a, p) => a + p[1] * p[2], 0); const lost = (type === 'fall' && D === s) || type === 'esc' || type === 'overrun' && s === 'ua';
    if (lost) score = Math.min(score, type === 'esc' ? 5 : 18); if (type === 'fall' && D !== s) score = Math.max(score + 14, 60);
    score = Math.round(clamp(score));
    const T = { peace: 'Peace', restored: 'Borders restored', fall: D === s ? 'Your government has fallen' : 'The enemy government has fallen', esc: 'The war spreads beyond control', overrun: s === 'ua' ? 'Organised resistance ends' : 'Occupation', time: 'A frozen conflict' }[type];
    const X = { peace: 'Delegations signed in a neutral capital. What was agreed there will shape the region for a generation.', restored: 'No foreign army stands on Ukrainian soil. The fighting fades out along the old border.', fall: D === s ? 'Support collapsed before the front did. A transitional council has taken power and is asking for terms.' : 'Protests and defections brought down the leadership. Its successors ordered a withdrawal and asked for terms.', esc: 'One incident too many. Other powers entered the war, and no side can still call the outcome a victory.', overrun: 'The army can no longer hold a connected front. A government in exile continues abroad, and so does resistance at home.', time: 'After five years neither side can force a decision. The line hardens into a border nobody recognises.' }[type];
    G.over = { type, t: T, x: X, score, parts, lost: lost ? 1 : 0, D: type === 'peace' ? D : null, grade: score >= 78 ? 'A lasting success' : score >= 62 ? 'A hard-won result' : score >= 45 ? 'A costly compromise' : score >= 25 ? 'A bitter outcome' : 'Defeat' };
    log(G, 'key', T, X);
  };

  // ---------- Events ----------
  TW.event = (G, s, e) => {
    G.seen[e.id + s] = G.week;
    if (e.news) { TW.applyFx(G, s, e.fx); log(G, 'world', e.t, e.x); return; }
    if (s === G.side && !G.auto) G.pending.push({ id: e.id });
    else { const i = Math.floor(rnd(G) * e.o.length); TW.applyFx(G, s, e.o[i].fx); if (s !== G.side) log(G, 'world', TW.SIDES[s].name + ': ' + e.t.toLowerCase(), 'Their decision: ' + e.o[i].t.toLowerCase() + '.', s); }
  };
  TW.choose = (G, i) => { const p = G.pending.shift(), e = TW.EVENTS.find((x) => x.id === p.id), o = e.o[i]; TW.applyFx(G, G.side, o.fx); log(G, 'home', e.t, 'You decided: ' + o.t.toLowerCase() + '.', G.side); };
  const events = (G) => {
    const ym = new Date(G.date).toISOString().slice(0, 7), many = G.mode === 'random';
    if (G.mode !== 'random' && G.mode !== 'sandbox') for (const e of TW.EVENTS) if (e.at === ym && !G.seen[e.id + e.s] && rnd(G) < .45 && !(G.mode === 'alt' && rnd(G) < .5)) { TW.event(G, e.s, e); return; }
    for (const s of ['ua', 'ru']) if (rnd(G) < (many ? .22 : .105)) {
      const L = TW.EVENTS.filter((e) => (many || !e.at) && (!e.s || e.s === s) && !(e.once && G.seen[e.id + s] !== undefined) && !(G.seen[e.id + s] > G.week - 45) && (!e.c || e.c(G, G.sides[s])));
      let t = L.reduce((a, e) => a + (e.w || 2), 0) * rnd(G); for (const e of L) if ((t -= e.w || 2) <= 0) { TW.event(G, s, e); break; }
    }
  };

  TW.record = (G) => {
    const r = { w: G.week, d: G.date, held: +(TW.heldShare(G) * 100).toFixed(2), esc: Math.round(G.world.esc) };
    for (const s of ['ua', 'ru']) { const S = G.sides[s]; r[s] = { gdp: Math.round(S.gdp), sup: +S.support.toFixed(1), mor: +S.morale.toFixed(1), cas: +S.cas.toFixed(1), act: +S.active.toFixed(1), tre: Math.round(S.tre), infl: +S.infl.toFixed(1), debt: Math.round(S.debt), tanks: Math.round(S.eq.tanks.n), pow: +TW.power(G, s).def.toFixed(1) }; }
    G.hist.push(r);
  };

  // ---------- One week ----------
  TW.step = (G) => {
    if (G.over) return;
    G.week++; G.date += 6048e5; const mark = G.log.length, sides = ['ua', 'ru'];
    for (const s of sides) if (s !== G.side || G.auto) TW.ai(G, s, {}); else TW.ai(G, s, G.sides[s].deleg, true);
    const F = TW.frontState(G), rep = { cas: { ua: 0, ru: 0 }, eq: { ua: {}, ru: {} }, gain: {}, strikes: [], sup: {} };
    for (const s of sides) { let a = 0, n = 0; for (const id in F.sec) { const w = F[s][id]; a += F.sec[id].sup[s] * w; n += w; } rep.sup[s] = n ? a / n : 1; G.sides[s].supply = rep.sup[s]; }
    for (const s of sides) economy(G, s);
    if (!G.talks.cease) for (const s of sides) strikes(G, s, rep);
    war(G, rep);
    for (const s of sides) { people(G, s, rep); abroad(G, s); }
    // Escalation cools slowly, and rises while Russian home regions are contested
    let deep = 0; for (const id of RID) if (REGIONS[id].home === 'ru') deep += TW.share(G, id, 'ua') * by[RID.indexOf(id)].length;
    G.world.esc = clamp(G.world.esc + (30 - G.world.esc) * .012 + Math.min(.5, deep * .02) + (G.sides.ru.stability < 25 ? .4 : 0));
    G.talks.trust = clamp(G.talks.trust - .25 - Math.min(.3, TW.firm(G) * .05) + (G.talks.cease ? 1 : 0));
    for (const id of RID) G.reg[id].infra = clamp(G.reg[id].infra + (G.reg[id].hot ? .006 : .004) * (92 - G.reg[id].infra), 0, 92);
    if (G.talks.cease) { G.talks.cease--; if (!G.talks.cease) log(G, 'key', 'The ceasefire has expired', 'Both armies are back in position.'); else if (rnd(G) < .05) { G.talks.trust -= 5; log(G, 'war', 'Shots fired across the ceasefire line', 'Both sides blame each other.'); } }
    if (G.world.by && G.mode !== 'alt' && G.start === 'y22' && G.week > 7 && G.sides.ru.op.by < 97 && TW.share(G, 'kyiv', 'ru') < .25 && !G.sides.ru.pacts.includes('by')) { G.world.by = 0; log(G, 'key', 'Belarus closes the northern axis', 'Its leadership no longer allows attacks from its territory. Units north of Kyiv are cut off from supply.'); }
    events(G);
    G.report = rep;
    for (const id in rep.gain) if (Math.abs(rep.gain[id]) >= 3) log(G, 'war', TW.SIDES[rep.gain[id] > 0 ? 'ua' : 'ru'].adj + ' advance in ' + REGIONS[id].name, 'About ' + TW.km2(Math.abs(rep.gain[id])).toLocaleString('en-US') + ' km² changed hands.', rep.gain[id] > 0 ? 'ua' : 'ru');
    TW.record(G);
    // Endings
    const held = TW.heldShare(G); G.clear = held >= .9995 ? (G.clear || 0) + 1 : 0;
    if (G.world.esc >= 100) TW.finish(G, 'esc');
    else if (G.sides.ua.stability < 9 || G.sides.ru.stability < 9) { const l = G.sides.ua.stability < G.sides.ru.stability ? 'ua' : 'ru'; TW.finish(G, 'fall', l); }
    else if (held < .42) TW.finish(G, 'overrun');
    else if (G.clear >= 6) TW.finish(G, 'restored');
    else if (G.mode !== 'sandbox' && G.week >= 260) TW.finish(G, 'time');
    G.fresh = G.log.length - mark > 0 ? G.log.slice(mark) : [];
  };
  // Intelligence: what one side believes about the other. Stable for a month, sharper with research.
  TW.intel = (G, key, v) => { const n = Math.max(.03, .2 - mod(G.sides[G.side], 'intel') * .5); let h = 7 + Math.floor(G.week / 4) * 131; for (const c of key) h = (h * 33 + c.charCodeAt(0)) | 0; const u = ((Math.imul(h, 2654435761) >>> 0) % 1000) / 1000; return v * (1 + (u - .5) * 2 * n); };
}
