// The front: a continuous control field and individual brigades, in steps of three hours.
// There are no provinces. Each point of a 4 km grid holds a value from -1 (Russia) to 1 (Ukraine);
// brigades push it, and the line where it crosses zero is the front.
globalThis.TW = globalThis.TW || {};
{
  const { REGIONS, RID, geo, clamp, foe, rnd, places } = TW, STEP = 4;
  const sgn = (s) => (s === 'ua' ? 1 : -1);
  TW.TICKS = 8; // per day

  TW.ORDERS = {
    attack: { n: 'Attack', d: 'Press forward at a steady pace.', att: 1.3, def: .85, loss: 1, drain: 1 },
    assault: { n: 'Assault', d: 'Hit as hard as possible. High losses, exhausts quickly.', att: 1.95, def: .65, loss: 1.7, drain: 1.8 },
    cautious: { n: 'Cautious', d: 'Probe and save lives.', att: .7, def: 1, loss: .55, drain: .55 },
    defend: { n: 'Defend', d: 'Dig in and hold.', att: 0, def: 1.15, loss: 1, drain: 1 },
    last: { n: 'To the last', d: 'No retreat, whatever happens.', att: 0, def: 1.4, loss: 1.45, drain: .7 },
    withdraw: { n: 'Withdraw', d: 'Pull back behind the line.', att: 0, def: .5, loss: .6, drain: .5 },
  };
  const ORD = TW.ORDERS, ATT = { attack: 1, assault: 1, cautious: 1 };
  const REACH = { inf: 13, mech: 15, arty: 30, drone: 24, terr: 11 }, SPEED = { inf: 30, mech: 42, arty: 30, drone: 38, terr: 22 }, STAND = { inf: 3, mech: 3, arty: 14, drone: 9, terr: 4 };

  // ---------- Grid ----------
  const FD = (TW.field = (() => {
    const pts = RID.flatMap((id) => TW.map.regions[id]); let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (const r of pts) for (let i = 0; i < r.length; i += 2) { x0 = Math.min(x0, r[i]); x1 = Math.max(x1, r[i]); y0 = Math.min(y0, r[i + 1]); y1 = Math.max(y1, r[i + 1]); }
    x0 -= 14; y0 -= 14; const nx = Math.ceil((x1 + 14 - x0) / STEP) + 1, ny = Math.ceil((y1 + 14 - y0) / STEP) + 1, N = nx * ny;
    const reg = new Int8Array(N).fill(-1), hard = new Float32Array(N).fill(1), cell = new Int16Array(N).fill(-1), town = new Int16Array(N).fill(-1), list = [], size = RID.map(() => 0);
    // Scanline fill of every region
    RID.forEach((id, r) => { for (let j = 0; j < ny; j++) { const y = y0 + j * STEP + .01, X = []; for (const g of TW.map.regions[id]) for (let i = 0, k = g.length - 2; i < g.length; k = i, i += 2) if ((g[i + 1] > y) !== (g[k + 1] > y)) X.push(((g[k] - g[i]) * (y - g[i + 1])) / (g[k + 1] - g[i + 1]) + g[i]); X.sort((a, b) => a - b); for (let q = 0; q + 1 < X.length; q += 2) for (let i = Math.ceil((X[q] - x0) / STEP); i <= (X[q + 1] - x0) / STEP; i++) reg[j * nx + i] = r; } });
    const at = (x, y) => { const i = Math.round((x - x0) / STEP), j = Math.round((y - y0) / STEP); return i < 0 || j < 0 || i >= nx || j >= ny ? 0 : j * nx + i; };
    // Rivers and towns make ground harder to take
    for (const r of TW.map.rivers) { const k = r.n === 'Dnipro' ? 7 : ['Donets', 'Southern Bug', 'Desna', 'Don'].includes(r.n) ? 1.7 : 1.3; for (let i = 0; i + 3 < r.p.length; i += 2) { const L = Math.hypot(r.p[i + 2] - r.p[i], r.p[i + 3] - r.p[i + 1]); for (let t = 0; t <= L; t += 1.5) { const p = at(r.p[i] + ((r.p[i + 2] - r.p[i]) * t) / L, r.p[i + 1] + ((r.p[i + 3] - r.p[i + 1]) * t) / L); hard[p] = Math.max(hard[p], k); if (k > 2) { hard[p + 1] = Math.max(hard[p + 1], k); hard[p + nx] = Math.max(hard[p + nx], k); } } } }
    places.towns.forEach(([, x, y, pop], n) => { const p = at(x, y); if (town[p] < 0) town[p] = n; const rad = Math.sqrt(pop / 9000) * .9; for (let j = -5; j <= 5; j++) for (let i = -5; i <= 5; i++) { const q = p + j * nx + i; if (q > 0 && q < N && Math.hypot(i, j) * STEP <= Math.max(2, rad)) hard[q] = Math.max(hard[q], 1 + Math.min(1.5, Math.log10(1 + pop / 900) * .45)); } });
    const box = new Map(); geo.cells.forEach((c) => { const k = Math.floor(c.x / 24) + ',' + Math.floor(c.y / 24); if (!box.has(k)) box.set(k, []); box.get(k).push(c); });
    for (let p = 0; p < N; p++) if (reg[p] >= 0) {
      list.push(p); size[reg[p]]++; hard[p] *= REGIONS[RID[reg[p]]].ter; const x = x0 + (p % nx) * STEP, y = y0 + Math.floor(p / nx) * STEP; let b = 1e9;
      for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) for (const c of box.get(Math.floor(x / 24) + i + ',' + (Math.floor(y / 24) + j)) || []) { const d = (c.x - x) ** 2 + (c.y - y) ** 2; if (d < b) { b = d; cell[p] = c.i; } }
      if (cell[p] < 0) cell[p] = geo.by[reg[p]][0];
    }
    for (const c of geo.cells) c.f = at(c.x, c.y);
    for (const c of TW.map.cities) if (c.r) c.f = at(c.p[0], c.p[1]);
    const mine = new Int8Array(N); for (const p of list) mine[p] = REGIONS[RID[reg[p]]].home === 'ua' ? 1 : -1;
    return { x0, y0, nx, ny, N, STEP, reg, hard, cell, town, list, size, at, mine, X: (p) => x0 + (p % nx) * STEP, Y: (p) => y0 + Math.floor(p / nx) * STEP, NB: [1, -1, nx, -nx], NB8: [1, -1, nx, -nx, nx + 1, nx - 1, -nx + 1, -nx - 1] };
  })());
  const { nx, N, reg, hard, list, at, X, Y, NB, NB8 } = FD;
  const inPoly = (x, y, P) => { let c = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) if ((P[i][1] > y) !== (P[j][1] > y) && x < ((P[j][0] - P[i][0]) * (y - P[i][1])) / (P[j][1] - P[i][1]) + P[i][0]) c = !c; return c; };

  // ---------- Saving: long runs of settled ground compress well ----------
  const rle = (a, f = (v) => v) => { const o = []; let v = f(a[0]), n = 0; for (let i = 0; i <= a.length; i++) { const w = i < a.length ? f(a[i]) : NaN; if (w === v) n++; else { o.push(v, n); v = w; n = 1; } } return o; };
  const unrle = (o, a) => { let p = 0; for (let i = 0; i < o.length; i += 2) { a.fill(o[i], p, p + o[i + 1]); p += o[i + 1]; } return a; };
  TW.pack = (G) => JSON.stringify({ ...G, cells: undefined, ctl: rle(G.ctl), dig: rle(G.dig), cap: rle(G.cap) });
  TW.unpack = (t) => { const G = typeof t === 'string' ? JSON.parse(t) : t; G.ctl = unrle(G.ctl, new Float32Array(N)); G.dig = unrle(G.dig, new Uint8Array(N)); G.cap = unrle(G.cap, new Int16Array(N)); coarse(G); return G; };
  const coarse = (G) => { G.cells = geo.cells.map((c) => (G.ctl[c.f] >= 0 ? 1 : -1)); };
  const recount = (G) => { G.hold = RID.map(() => 0); for (const p of list) if (G.ctl[p] >= 0) G.hold[reg[p]]++; };

  // ---------- Units ----------
  const ordn = (n) => n + (n % 100 > 10 && n % 100 < 14 ? 'th' : ['th', 'st', 'nd', 'rd'][n % 10] || 'th');
  const KIND = { ua: { inf: ['Infantry', 'Jäger', 'Airmobile', 'Marine'], mech: ['Mechanised', 'Tank'], arty: ['Artillery'], drone: ['Drone'], terr: ['Territorial'] }, ru: { inf: ['Motor Rifle', 'Rifle', 'Airborne', 'Naval Infantry'], mech: ['Tank', 'Guards Motor Rifle'], arty: ['Artillery'], drone: ['Drone'], terr: ['Reserve'] } };
  TW.unitName = (u) => { const k = KIND[u.s][u.k]; return ordn(u.no) + ' ' + k[u.no % k.length] + ' Brigade'; };
  TW.unitMen = (u) => u.str * TW.BRIG[u.k].men;
  const rear = { ua: ['Kyiv', 'Lviv', 'Vinnytsia', 'Dnipro', 'Poltava', 'Odesa'], ru: ['Rostov-on-Don', 'Voronezh', 'Kursk', 'Krasnodar', 'Belgorod', 'Bryansk'] };
  TW.spawn = (G, s, k, x, y, str = 1) => {
    if (x === undefined) { const c = rear[s].map((n) => TW.map.cities.find((q) => q.n === n)).filter((q) => G.ctl[q.f] * sgn(s) > 0); const q = c.length ? TW.pick(G, c) : { p: [X(at(-700, -60)), Y(at(-700, -60))] }; [x, y] = q.p; }
    const used = new Set(G.units.filter((u) => u.s === s && u.k === k).map((u) => u.no)); let no; do no = 1 + Math.floor(rnd(G) * (150 + used.size * 1.5)); while (used.has(no));
    const u = { id: ++G.uid, s, k, no, x, y, str, org: 80, st: 'defend', auto: 1, task: 0, way: null, post: -1, tx: null, ty: null, eng: 0, cas: 0, sup: .9 }; G.units.push(u); return u;
  };
  const sync = (G) => { for (const s of ['ua', 'ru']) { let a = 0; for (const u of G.units) if (u.s === s) a += TW.unitMen(u); G.sides[s].active = a; } };

  TW.initBattle = (G) => {
    const occ = TW.map.fronts[G.start], sd = G.seed % 997, wob = (x, y, f) => Math.sin(x / 17 + sd + f) * 2.6 + Math.sin(y / 11 - sd * .7 + f * 2) * 2.8 + Math.sin((x + y) / 6.3 + f) * 1.5;
    const ring = (x, y, r) => { let c = false; for (let i = 0, j = r.length - 2; i < r.length; j = i, i += 2) if ((r[i + 1] > y) !== (r[j + 1] > y) && x < ((r[j] - r[i]) * (y - r[i + 1])) / (r[j + 1] - r[i + 1]) + r[i]) c = !c; return c; };
    G.ctl = new Float32Array(N); G.dig = new Uint8Array(N); G.cap = new Int16Array(N).fill(-999); G.units = []; G.tasks = []; G.uid = 0; G.t = 0; G.wk = null;
    const foot = G.start === 'y22' ? geo.cells.filter((c) => c.by && ['kyiv', 'chernihiv'].includes(RID[c.r]) && c.x < -190) : [];
    for (const p of list) { const id = RID[reg[p]], x = X(p), y = Y(p), river = hard[p] > 5; G.ctl[p] = REGIONS[id].home === 'ru' || id === 'crimea' || occ.some((r) => ring(x + (river ? 0 : wob(x, y, 1)), y + (river ? 0 : wob(y, x, 2)), r)) || foot.some((c) => Math.hypot(c.x - x, c.y - y) < 17) ? -1 : 1; }
    coarse(G); recount(G);
    for (const s of ['ua', 'ru']) { const S = G.sides[s], tot = Object.keys(TW.BRIG).reduce((a, k) => a + S.brig[k] * TW.BRIG[k].men, 0), f = clamp(S.active / tot, .4, 1); for (const k in S.brig) { S.brig[k] = Math.round(S.brig[k]); for (let i = 0; i < S.brig[k]; i++) TW.spawn(G, s, k, 0, 0, clamp(f + (rnd(G) - .5) * .12, .3, 1)); } S.ops = []; S.opCool = 6; }
    sync(G); const B = brief(G); for (const s of ['ua', 'ru']) command(G, B, s, 1);
    if (G.start === 'y22') for (const [n, c, w] of [['Kyiv', 20, 34], ['Kharkiv', 11, 26], ['Kherson', 10, 30], ['Mariupol', 9, 26], ['Sievierodonetsk', 8, 24], ['Melitopol', 8, 30], ['Sumy', 6, 24]]) { const t = TW.map.cities.find((q) => q.n === n); launch(G, B, 'ru', { n, x: t.p[0], y: t.p[1] }, c, 'assault', w, 60); }
  };

  // ---------- Daily picture (derived, never saved) ----------
  const live = new WeakMap();
  const LIST = Int32Array.from(list), QUEUE = new Int32Array(N), RING = Int32Array.from(NB8);
  const brief = (G) => {
    let B = live.get(G); if (!B) live.set(G, (B = { fdist: { ua: new Uint8Array(N), ru: new Uint8Array(N) }, inb: new Uint8Array(N), A: { ua: new Float32Array(N), ru: new Float32Array(N) }, D: { ua: new Float32Array(N), ru: new Float32Array(N) }, A0: { ua: new Float32Array(N), ru: new Float32Array(N) }, D0: { ua: new Float32Array(N), ru: new Float32Array(N) }, mask: new Map(), fire: [] }));
    coarse(G); const c = G.ctl; B.inb.fill(0); B.front = { ua: [], ru: [] };
    for (let i = 0, L = LIST.length; i < L; i++) { const p = LIST[i], o = c[p] >= 0; if ((reg[p + 1] >= 0 && c[p + 1] >= 0 !== o) || (reg[p - 1] >= 0 && c[p - 1] >= 0 !== o) || (reg[p + nx] >= 0 && c[p + nx] >= 0 !== o) || (reg[p - nx] >= 0 && c[p - nx] >= 0 !== o)) { B.front[o ? 'ua' : 'ru'].push(p); B.inb[p] = 1; } }
    // Band the front can move through today, and distance to the front on each side (in cells, up to 22)
    B.band = [...B.front.ua, ...B.front.ru]; for (let i = 0, end, r = 0; r < 4; r++) { end = B.band.length; for (; i < end; i++) for (const d of NB) { const q = B.band[i] + d; if (reg[q] >= 0 && !B.inb[q]) { B.inb[q] = 1; B.band.push(q); } } }
    for (const s of ['ua', 'ru']) { const D = B.fdist[s]; let n = 0; D.fill(23); for (const p of B.front[foe(s)]) { D[p] = 0; QUEUE[n++] = p; } for (let h = 0; h < n; h++) { const p = QUEUE[h], v = D[p] + 1; if (v > 22) break; for (let e = 0; e < 8; e++) { const z = p + RING[e]; if (z >= 0 && z < N && D[z] > v) { D[z] = v; QUEUE[n++] = z; } } } }
    B.sup = { ua: TW.supply(G, 'ua'), ru: TW.supply(G, 'ru') }; B.P = { ua: TW.power(G, 'ua').u, ru: TW.power(G, 'ru').u };
    for (const u of G.units) { const S = G.sides[u.s], k = at(u.x, u.y), ci = FD.cell[k], v = ci >= 0 && G.cells[ci] === sgn(u.s) ? B.sup[u.s][ci] : 60, r = reg[k] >= 0 ? G.reg[RID[reg[k]]] : null; u.sup = v > 1e8 ? .22 : clamp((1.12 - .0085 * Math.min(90, v)) * (.5 + .5 * clamp((S.log + TW.mod(S, 'log') * 100) / 72, 0, 1.15)) * (.95 + .05 * (r ? r.depot[u.s] : 0)), .2, 1.1); }
    return B;
  };
  TW.live = (G) => live.get(G) || brief(G);
  const mask = (B, T) => { let m = B.mask.get(T.id); if (!m) { m = new Uint8Array(N); let a = 1e9, b = 1e9, c = -1e9, d = -1e9; const P = T.kind === 'arrow' ? null : T.pts, w = 11; for (const [x, y] of T.pts) { a = Math.min(a, x - w); c = Math.max(c, x + w); b = Math.min(b, y - w); d = Math.max(d, y + w); }
    for (const p of list) { const x = X(p), y = Y(p); if (x < a || x > c || y < b || y > d) continue; if (P) { if (inPoly(x, y, P)) m[p] = 1; } else { let best = 1e9, bi = 0; for (let i = 0; i + 1 < T.pts.length; i++) { const [x1, y1] = T.pts[i], [x2, y2] = T.pts[i + 1], L = (x2 - x1) ** 2 + (y2 - y1) ** 2 || 1, t = clamp(((x - x1) * (x2 - x1) + (y - y1) * (y2 - y1)) / L, 0, 1), e = Math.hypot(x - x1 - t * (x2 - x1), y - y1 - t * (y2 - y1)); if (e < best) { best = e; bi = (i + t) / (T.pts.length - 1); } } if (best < w) m[p] = 1 + Math.round(bi * 100); } }
    B.mask.set(T.id, m); } return m; };

  // ---------- Orders ----------
  const smooth = (P, n = 60) => { const o = []; for (const q of P) { const z = o.at(-1); if (!z || Math.hypot(z[0] - q[0], z[1] - q[1]) > 1.5) o.push([+q[0].toFixed(1), +q[1].toFixed(1)]); } const k = Math.max(1, Math.ceil(o.length / n)); return o.filter((_, i) => i % k === 0 || i === o.length - 1); };
  TW.addTask = (G, s, kind, pts, units, stance) => {
    pts = smooth(pts); if (pts.length < (kind === 'zone' ? 3 : 2)) return null;
    const T = { id: ++G.uid, s, kind, pts, day: G.t / 8, ai: 0 }; G.tasks.push(T);
    for (const u of units) { u.task = T.id; u.auto = 0; u.way = null; u.tx = null; if (stance) u.st = stance; else if (kind !== 'line' && !ATT[u.st]) u.st = 'attack'; else if (kind === 'line') u.st = 'defend'; }
    prune(G); return T;
  };
  const prune = (G) => { const on = new Set(G.units.map((u) => u.task)); G.tasks = G.tasks.filter((T) => on.has(T.id)); };
  TW.clearTask = (G, us) => { for (const u of us) { u.task = 0; u.tx = null; if (ATT[u.st]) u.st = 'defend'; } prune(G); };
  TW.setStance = (G, us, st) => { for (const u of us) { u.st = st; u.auto = 0; if (st === 'withdraw' || st === 'defend' || st === 'last') u.tx = null; if (st === 'withdraw') { u.task = 0; u.way = null; } } prune(G); };
  TW.staff = (G, us) => { for (const u of us) { u.auto = 1; u.task = 0; u.way = null; u.tx = null; u.st = 'defend'; } prune(G); };
  TW.march = (G, us, x, y) => {
    let ok = 0; const B = TW.live(G), n = us.length, s = us[0].s, p = at(x, y); if (reg[p] < 0 || G.ctl[p] * sgn(s) < .2) return 0; // only over ground you hold
    us.forEach((u, i) => { const a = i * 2.4, r = n > 1 ? 2.6 * Math.sqrt(i) : 0; u.auto = 0; u.task = 0; u.tx = null; if (u.st !== 'last') u.st = 'defend'; u.way = route(G, B, u, x + Math.cos(a) * r, y + Math.sin(a) * r); if (u.way) ok++; }); prune(G); return ok;
  };
  // Long marches follow held ground, cell by cell
  const route = (G, B, u, x, y) => {
    if (Math.hypot(u.x - x, u.y - y) < 45) return [[x, y]]; const o = sgn(u.s), a = FD.cell[at(u.x, u.y)], b = FD.cell[at(x, y)]; if (a < 0 || b < 0) return [[x, y]];
    const prev = new Int16Array(geo.cells.length).fill(-2), q = [b]; prev[b] = -1; for (let h = 0; h < q.length && prev[a] === -2; h++) for (const [j] of geo.cells[q[h]].nb) if (prev[j] === -2 && G.cells[j] === o) { prev[j] = q[h]; q.push(j); }
    if (prev[a] === -2) return [[x, y]]; const w = []; let c = prev[a]; while (c > 0 && c !== b) { w.push([geo.cells[c].x, geo.cells[c].y]); c = prev[c]; } return [...w.filter((_, i) => i % 2 === 1), [x, y]];
  };
  const step = (G, u, x, y, d) => {
    const L = Math.hypot(x - u.x, y - u.y); if (L < .2) return true; const o = sgn(u.s), m = Math.min(d, L), a = Math.atan2(y - u.y, x - u.x);
    for (const t of [0, .6, -.6, 1.2, -1.2]) { const X2 = u.x + Math.cos(a + t) * m, Y2 = u.y + Math.sin(a + t) * m, p = at(X2, Y2); if (reg[p] >= 0 && G.ctl[p] * o > .12) { u.x = X2; u.y = Y2; return L <= m + .3; } }
    const p = at(u.x + Math.cos(a) * 12, u.y + Math.sin(a) * 12); if (reg[p] < 0) { u.x += Math.cos(a) * m; u.y += Math.sin(a) * m; } // over narrow water in the rear
    return false;
  };

  // Reach of each kind of brigade: neighbouring grid points and how strongly it acts there
  const KERN = Object.fromEntries(Object.entries(REACH).map(([k, R]) => { const d = [], w = [], r = Math.ceil(R / STEP); for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) { const v = 1 - Math.hypot(i, j) * STEP / R; if (v > .02) { d.push(j * nx + i); w.push(v); } } return [k, [Int32Array.from(d), Float32Array.from(w)]]; }));

  // ---------- One step of three hours ----------
  const MED = {}, ARMOR = {}; // research bonuses, read once per step
  const loseMen = (G, S, k, u) => { S.cas += k; const back = .5 + MED[S.id]; S.dead += k * (1 - back) * .62; S.hurt = (S.hurt || 0) + k * back * .8; G.wk.cas[S.id] += k; if (u) u.cas += k; const h = k * (1 - ARMOR[S.id]); for (const [c, v] of [['tanks', 3.6], ['afv', 9], ['arty', 2.3]]) { const n = Math.min(S.eq[c].n, h * v * Math.min(1, TW.fill(S, c) * 1.1)); S.eq[c].n -= n; S.lost[c] = (S.lost[c] || 0) + n; } };
  TW.newWeek = () => ({ cas: { ua: 0, ru: 0 }, gain: {}, strikes: [], sup: {}, eng: { ua: 0, ru: 0 } });

  TW.battle = (G) => {
    const day0 = G.t % 8 === 0; if (G.t % 56 === 0) live.delete(G); const B = day0 || !live.has(G) ? brief(G) : live.get(G), dt = 1 / 8, day = Math.floor(G.t / 8); if (!G.wk) G.wk = TW.newWeek();
    for (const s of ['ua', 'ru']) { MED[s] = TW.mod(G.sides[s], 'med'); ARMOR[s] = TW.mod(G.sides[s], 'armor'); }
    if (day0) { daily(G, B); for (const s of ['ua', 'ru']) if (day % 2 === (s === 'ua' ? 0 : 1)) command(G, B, s); }
    const peace = G.talks.cease > 0, c = G.ctl, season = TW.season(G).k, sur = TW.surprise(G);
    if (!day0 && G.t % 2 === 0) { B.front.ua = []; B.front.ru = []; for (const p of B.band) { const o = c[p] >= 0; for (const d of NB) if (reg[p + d] >= 0 && c[p + d] >= 0 !== o) { B.front[o ? 'ua' : 'ru'].push(p); break; } } }
    [B.A, B.A0] = [B.A0, B.A]; [B.D, B.D0] = [B.D0, B.D]; for (const s of ['ua', 'ru']) { const a = B.A[s], d = B.D[s]; for (const p of B.band) a[p] = d[p] = 0; }
    const T = new Map(G.tasks.map((t) => [t.id, t])), dead = [];
    for (const u of G.units) {
      const o = sgn(u.s), E = foe(u.s), O = ORD[u.st], S = G.sides[u.s]; let p = at(u.x, u.y), near = B.fdist[u.s][p];
      const task = u.task ? T.get(u.task) : null, att = !!ATT[u.st] && !peace && !u.way;
      // Overrun: fall back to the nearest held ground, or be cut off
      if (reg[p] >= 0 && c[p] * o < 0) { let best = null, bd = 1e9; for (let j = -5; j <= 5; j++) for (let i = -5; i <= 5; i++) { const q = p + j * nx + i, d = i * i + j * j; if (d < bd && reg[q] >= 0 && c[q] * o > .15) { bd = d; best = q; } } if (best === null) { loseMen(G, S, TW.unitMen(u) * .06, u); u.str *= .94; u.org = Math.max(0, u.org - 6); } else { const a = Math.atan2(Y(best) - u.y, X(best) - u.x), m = Math.min(5, Math.sqrt(bd) * STEP); u.x += Math.cos(a) * m; u.y += Math.sin(a) * m; u.org = Math.max(0, u.org - 1.5); } p = at(u.x, u.y); }
      // Fight
      if (near <= 9 && !peace) {
        const [KD, KW] = KERN[u.k], inb = B.inb, f = B.P[u.s][u.k], base = u.str * (.35 + .65 * u.org / 100) * clamp(u.sup + .1, .3, 1.1), pa = att ? f.att * base * O.att : 0, pd = f.def * base * O.def * (u.way ? .6 : 1), M = att && task && task.kind !== 'line' ? mask(B, task) : null, Af = B.A[u.s], Df = B.D[u.s], ea = B.A0[E], ed = B.D0[E], oa = B.A0[u.s], od = B.D0[u.s]; let x1 = 0, x2 = 0, y1 = 0, y2 = 0, hit = 0;
        for (let i = 0; i < KD.length; i++) { const q = p + KD[i]; if (q < 0 || q >= N || inb[q] === 0) continue; const w = KW[i]; if (c[q] * o >= 0) { Df[q] += pd * w; if (ea[q] > .02) { y1 += ea[q] * w; y2 += od[q] * w; } } else { Df[q] += pd * w * .4; if (pa && (!M || M[q])) { Af[q] += pa * w; if (ed[q] > 0 || oa[q] > 0) { x1 += ed[q] * w; x2 += oa[q] * w; hit = 1; } } } }
        const x = hit ? x1 / (x1 + x2 + .01) : 0, y = y1 ? y1 / (y1 + y2 + .01) : 0, soft = u.k === 'arty' || u.k === 'drone' ? .35 : 1, L = ((hit ? .008 + .026 * x : 0) + .0105 * y + (near < 5 ? .0005 : 0)) * O.loss * soft * dt;
        if (L) { const k = TW.unitMen(u) * L; u.str *= 1 - L; loseMen(G, S, k, u); }
        u.eng += ((hit || y > .05 ? 1 : 0) - u.eng) * .2; if (hit || y) G.wk.eng[u.s]++; u.org -= ((hit ? 1.3 + 4.4 * x : 0) + 6 * y) * O.drain * dt * (soft < 1 ? .6 : 1);
      } else u.eng *= .8;
      const cap = 38 + .62 * S.morale * 1.05; if (u.eng < .35) u.org += (near > 6 ? 8 : 5) * u.sup * dt; u.org = clamp(u.org, 0, Math.min(100, cap + 12)); if (u.sup < .3) u.org = Math.max(0, u.org - 5 * dt);
      if (u.org < 16 && u.st !== 'withdraw') { if (ATT[u.st]) { u.st = 'defend'; u.tx = null; if (u.s === G.side && !u.auto) TW.say(G, TW.unitName(u) + ' is exhausted', 'It has stopped attacking to recover.', u); } else if (u.st !== 'last' && u.eng > .4 && u.org < 7) { u.st = 'withdraw'; u.rec = 1; } }
      if (u.str < .1) { dead.push(u); continue; }
      // Move
      let sp = SPEED[u.k] * dt * (near > 7 ? 3.6 : 1) * (.45 + .55 * season) * (u.s === 'ru' ? 1 + (sur - 1) * .6 : 1);
      if (u.way) { if (step(G, u, u.way[0][0], u.way[0][1], sp)) { u.way.shift(); if (!u.way.length) u.way = null; } else if (G.t % 16 === u.id % 16 && u.way && near < 4 && Math.hypot(u.way[0][0] - u.x, u.way[0][1] - u.y) < 12) { u.way.shift(); if (!u.way.length) u.way = null; } }
      else if (u.st === 'withdraw') { if (near < 6) { let b = p, v = -1; for (const [i, j] of [[4, 0], [-4, 0], [0, 4], [0, -4], [3, 3], [3, -3], [-3, 3], [-3, -3]]) { const q = p + j * nx + i; if (reg[q] >= 0 && c[q] * o > 0 && B.fdist[u.s][q] > v) { v = B.fdist[u.s][q]; b = q; } } step(G, u, X(b), Y(b), sp * 1.1); } else if (u.org > 45 && (u.rec || u.auto)) { u.st = 'defend'; u.rec = 0; } }
      else if (att) {
        if (u.tx === null || (G.t + u.id) % 4 === 0) { // choose a stretch of the line to press
          const M = task && task.kind !== 'line' ? mask(B, task) : null; let b = null, bs = 1e9, cx = 0, cy = 0; if (task) { for (const q of task.pts) { cx += q[0] / task.pts.length; cy += q[1] / task.pts.length; } }
          for (const q of B.front[E]) { const x = X(q), y = Y(q), d = Math.hypot(x - u.x, y - u.y); if (d > (task ? 260 : 45) || d > bs) continue; const z = M ? (M[q] ? (task.kind === 'arrow' ? (M[q] - 1) * .25 : 0) : 70 + Math.hypot(x - cx, y - cy)) : 0; const v = d + z + (((q * 7919 + u.id * 104729) % 97) / 97) * 14 + Math.min(20, B.D0[E][q] * 2.2); if (v < bs) { bs = v; b = q; } }
          if (b !== null) { u.tx = X(b); u.ty = Y(b); } else u.tx = null;
        }
        if (u.tx !== null) { const L = Math.hypot(u.tx - u.x, u.ty - u.y); if (L > STAND[u.k]) { if (L > 60 && near > 7) { u.way0 = u.way0 || route(G, B, u, u.tx, u.ty); if (u.way0.length && step(G, u, u.way0[0][0], u.way0[0][1], sp)) u.way0.shift(); if (!u.way0.length) u.way0 = null; } else { u.way0 = null; step(G, u, u.tx, u.ty, Math.min(sp, L - STAND[u.k] + .5)); } } }
      } else if (task && task.kind === 'line') { if (u.tx === null || (G.t + u.id) % 16 === 0) { const g = G.units.filter((v) => v.task === task.id), i = g.indexOf(u), P = task.pts, f = ((i + .5) / g.length) * (P.length - 1), k = Math.min(P.length - 2, Math.floor(f)), t = f - k; let x = P[k][0] + (P[k + 1][0] - P[k][0]) * t, y = P[k][1] + (P[k + 1][1] - P[k][1]) * t, q = at(x, y); if (!(reg[q] >= 0 && c[q] * o > .1 && B.fdist[u.s][q] >= 1)) { let bd = 1e9; for (const z of B.front[u.s]) { const d = (X(z) - x) ** 2 + (Y(z) - y) ** 2; if (d < bd) { bd = d; q = z; } } [x, y] = back(G, B, u.s, q, 1); } u.tx = x; u.ty = y; } if (Math.hypot(u.tx - u.x, u.ty - u.y) > 1.5) step(G, u, u.tx, u.ty, sp); }
      else if (u.auto && u.tx !== null) { if (Math.hypot(u.tx - u.x, u.ty - u.y) > 60) { u.way0 = u.way0 || route(G, B, u, u.tx, u.ty); if (step(G, u, u.way0[0][0], u.way0[0][1], sp)) u.way0.shift(); if (!u.way0.length) u.way0 = null; } else { u.way0 = null; if (Math.hypot(u.tx - u.x, u.ty - u.y) > 1.5) step(G, u, u.tx, u.ty, sp); } }
    }
    for (const u of dead) destroy(G, u);
    if (G.t % 8 === 7) sync(G);
    // The line itself
    B.fire = []; if (peace) return; let i2 = (G.t * 7) % 5;
    for (const p of B.band) {
      const v = c[p], h = v >= 0 ? 'ua' : 'ru', a = v >= 0 ? 'ru' : 'ua', o = v >= 0 ? 1 : -1, A = B.A[a][p];
      if (A <= .015) { if (v * o < 1) c[p] = clamp(v + o * .35 * dt, -1, 1); if (B.D[h][p] < .03 && (G.cells[FD.cell[p]] === o ? B.sup[h][FD.cell[p]] > 1e8 : FD.mine[p] !== o && NB.every((d) => reg[p + d] < 0 || c[p + d] * o < 0)) && NB.some((d) => reg[p + d] >= 0 && c[p + d] * o < -.3)) { c[p] = v - o * .8 * dt; if (c[p] * o < 0) flip(G, p, a); } continue; }
      if (!NB.some((d) => reg[p + d] >= 0 && c[p + d] * o < -.2) && v * o > .6) continue;
      const g = G.reg[RID[reg[p]]], D = B.D[h][p] * (1 + g.fort[h] / 220 + G.dig[p] / 220) * hard[p] + .16 * hard[p], r = A / D, pace = clamp((r - .7) * 4, 0, 11) * season * (.72 + rnd(G) * .56) * (a === 'ru' ? sur : 1);
      if ((i2 = (i2 + 1) % 3) === 0) B.fire.push([p, Math.min(1, .35 + r * .3), a]);
      if (pace > 0) { c[p] = v - o * (pace / STEP) * 2 * dt; if (c[p] * o < 0) flip(G, p, a); g.hot = 1; } else if (v * o < 1) c[p] = clamp(v + o * .2 * dt, -1, 1);
    }
  };
  const flip = (G, p, s) => {
    const r = reg[p], id = RID[r], o = sgn(s); if (Math.abs(G.ctl[p]) < .05) G.ctl[p] = .05 * o; G.cap[p] = Math.floor(G.t / 8); G.dig[p] = 0; G.hold[r] += o; G.wk.gain[id] = (G.wk.gain[id] || 0) + o;
    G.reg[id].infra = clamp(G.reg[id].infra - .02, 25, 100); const n = FD.town[p]; if (n < 0) return; const [name, , , pop] = places.towns[n], c = TW.map.cities.find((q) => q.r && q.f === p);
    if (c) TW.cityFalls(G, c, s); else if (pop > 15000) TW.log(G, 'war', TW.SIDES[s].adj + ' forces take ' + name, REGIONS[id].name, s);
  };
  const destroy = (G, u) => { const S = G.sides[u.s], m = TW.unitMen(u); S.cas += m; S.dead += m * .3; G.wk.cas[u.s] += m; S.brig[u.k] = Math.max(0, S.brig[u.k] - 1); G.units.splice(G.units.indexOf(u), 1); S.morale = clamp(S.morale - .5); TW.log(G, 'war', TW.unitName(u) + ' has been destroyed', TW.SIDES[u.s].name + ' lost the whole formation.', u.s); };
  TW.disband = (G, u) => { const S = G.sides[u.s]; S.reserve += TW.unitMen(u); S.brig[u.k]--; G.units.splice(G.units.indexOf(u), 1); prune(G); sync(G); };
  const back = (G, B, s, p, n) => { let q = p; for (let k = 0; k < n; k++) { let b = q, v = B.fdist[s][q]; for (const d of NB8) if (reg[q + d] >= 0 && G.ctl[q + d] * sgn(s) > .1 && B.fdist[s][q + d] > v) { v = B.fdist[s][q + d]; b = q + d; } if (b === q) break; q = b; } return [X(q), Y(q)]; };

  // Reinforcement, digging in, finished tasks
  const daily = (G, B) => {
    for (const s of ['ua', 'ru']) {
      const S = G.sides[s], L = G.units.filter((u) => u.s === s && u.str < 1 && u.sup > .3).sort((a, b) => a.str - b.str);
      for (const u of L) { if (S.reserve < .05) break; const n = Math.min((u.eng > .4 ? .008 : .028) * TW.BRIG[u.k].men, (1 - u.str) * TW.BRIG[u.k].men, S.reserve); u.str += n / TW.BRIG[u.k].men; S.reserve -= n; }
    }
    for (const u of G.units) if (u.st === 'defend' || u.st === 'last') { const p = at(u.x, u.y), k = (1.2 * (1 + TW.mod(G.sides[u.s], 'fort')) * (u.eng > .4 ? .4 : 1)) > rnd(G) * 2 ? 1 : 0, r = u.k === 'terr' ? 2 : 3; if (B.fdist[u.s][p] < 5) for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) { const q = p + j * nx + i; if (reg[q] >= 0 && G.ctl[q] * sgn(u.s) > 0 && G.dig[q] < 100) G.dig[q] = Math.min(100, G.dig[q] + k); } }
    for (const T of G.tasks.slice()) if (T.kind !== 'line' && G.t / 8 > T.day + 1) { const M = mask(B, T), o = sgn(T.s); let left = 0; for (const p of list) if (M[p] && G.ctl[p] * o < 0) { left++; if (left > 1) break; } if (left <= 1) { const g = G.units.filter((u) => u.task === T.id); for (const u of g) { u.task = 0; u.tx = null; u.st = 'defend'; if (T.ai) u.auto = 1; } if (g.length && T.s === G.side) TW.say(G, 'Objective taken', g.length + (g.length === 1 ? ' brigade is' : ' brigades are') + ' digging in.', g[0]); prune(G); } }
    const ids = new Set(G.tasks.map((t) => t.id)); for (const k of B.mask.keys()) if (!ids.has(k)) B.mask.delete(k);
    sync(G);
  };
  TW.say = (G, t, x, u) => { (G.notes = G.notes || []).push({ t, x, at: u ? [Math.round(u.x), Math.round(u.y)] : null }); if (G.notes.length > 6) G.notes.shift(); };

  // ---------- Commander: covers the line and plans offensives. Runs the enemy, and any of your brigades left with staff ----------
  const LIKE = { ua: { luhansk: 1, donetsk: 1.05, zaporizhzhia: 1.2, kherson: 1, crimea: .8 }, ru: { donetsk: 1.3, luhansk: 1.15, zaporizhzhia: 1.1, kharkiv: .72, dnipro: 1.05, kherson: .8, kyiv: 1, sumy: .6, chernihiv: .5, mykolaiv: .9, odesa: .9 } };
  const command = (G, B, s, place) => {
    const o = sgn(s), mine = [], theirs = []; for (const u of G.units) (u.s === s ? mine : theirs).push(u);
    const free = mine.filter((u) => u.auto && !u.task); if (!free.length && !place) return offensives(G, B, s, mine, theirs, []);
    // Stretches of the line, by 24 km cell
    const g = new Map(); for (const p of B.front[s]) { const k = FD.cell[p]; let z = g.get(k); if (!z) g.set(k, (z = { k, x: 0, y: 0, n: 0, pts: [], border: 0 })); z.x += X(p); z.y += Y(p); z.n++; z.pts.push(p); let b = 0; for (const d of NB) if (reg[p + d] >= 0 && FD.mine[p + d] !== FD.mine[p]) b = 1; z.border += b; }
    const Z = [...g.values()], lost = new Map(), day = G.t / 8; if (!Z.length) return; for (const p of B.band) if (G.ctl[p] * o < 0 && G.cap[p] > day - 6) lost.set(FD.cell[p], (lost.get(FD.cell[p]) || 0) + 1); for (const z of Z) { z.x /= z.n; z.y /= z.n; z.quiet = z.border / z.n > .5; z.u = []; }
    for (const z of Z) { let t = 0; for (const u of theirs) { const d = Math.hypot(u.x - z.x, u.y - z.y); if (d < 48) t += u.str * (ATT[u.st] ? 1.5 : .5) * (u.k === 'terr' ? .3 : 1) * (1 - d / 60); } z.threat = t; const c = geo.cells[z.k], gone = c.nb.reduce((a, [j]) => a + (lost.get(j) || 0), lost.get(z.k) || 0); z.w = Math.sqrt(z.n) * (z.quiet && !gone ? .4 : 1) * (.6 + t * .3) * (1 + Math.min(2.5, gone * .1)) * (1 + (c.city || 0) * .15) * (hard[z.pts[z.n >> 1]] > 5 ? .4 : 1); }
    const pools = [[free.filter((u) => u.k === 'inf' || u.k === 'mech'), (z) => z.w], [free.filter((u) => u.k === 'terr'), (z) => Math.sqrt(z.n) * (z.quiet ? 1.2 : .6)], [free.filter((u) => u.k === 'arty' || u.k === 'drone'), (z) => (z.quiet ? .03 : 1) * z.w ** 1.4]];
    for (const [us, wf] of pools) {
      if (!us.length) continue; const sum = Z.reduce((a, z) => a + wf(z), 0); for (const z of Z) { z.q = (wf(z) / sum) * us.length; z.c = []; } const loose = [];
      for (const u of us) { if (place) { loose.push(u); continue; } let z = u.post >= 0 ? g.get(u.post) : null; if (!z && u.post >= 0) { let bd = 65 * 65; for (const y of Z) { const d = (y.x - u.x) ** 2 + (y.y - u.y) ** 2; if (d < bd) { bd = d; z = y; } } } if (z) z.c.push(u); else loose.push(u); }
      for (const z of Z) while (z.c.length > Math.ceil(z.q) + (z.quiet ? 0 : 1) && loose.length < us.length * .15 + 2) { let b = 0; z.c.forEach((u, i) => { if (u.eng < z.c[b].eng) b = i; }); loose.push(z.c.splice(b, 1)[0]); }
      while (loose.length) { let z = Z[0], v = -1e9; for (const y of Z) { const t = y.q - y.c.length + (y.c.length ? 0 : .35 * y.q); if (t > v) { v = t; z = y; } } let bi = 0; if (!place) { let bd = 1e9; loose.forEach((u, i) => { const d = (u.x - z.x) ** 2 + (u.y - z.y) ** 2 - u.str * 900; if (d < bd) { bd = d; bi = i; } }); } z.c.push(loose.splice(bi, 1)[0]); }
      for (const z of Z) { z.c.sort((a, b) => a.id - b.id); z.c.forEach((u, i) => { u.post = z.k; if (u.st === 'withdraw') return; const p = z.pts[Math.floor(((i + .5) / z.c.length) * z.pts.length)], depth = u.k === 'arty' ? 4 : u.k === 'drone' ? 3 : i % 4 === 3 ? 3 : 1; const [x, y] = back(G, B, s, p, depth); if (u.tx === null || Math.hypot(u.tx - x, u.ty - y) > 5) { u.tx = x; u.ty = y; } u.st = u.st === 'last' ? 'last' : !place && !z.quiet && (u.k === 'inf' || u.k === 'mech') && u.org > 72 && u.str > .7 && (u.id * 7 + Math.floor(G.t / 112)) % 10 < (s === 'ru' ? 4 : 1.5) && !G.talks.cease ? 'cautious' : 'defend'; if (place) { u.x = x + (rnd(G) - .5) * 2; u.y = y + (rnd(G) - .5) * 2; if (G.ctl[at(u.x, u.y)] * o < .1) { u.x = x; u.y = y; } u.org = 82; } }); }
    }
    if (!place) offensives(G, B, s, mine, theirs, free);
  };
  const offensives = (G, B, s, mine, theirs, free) => {
    const S = G.sides[s], day = G.t / 8, staff = s === G.side && !G.auto; S.ops = S.ops || [];
    for (const op of S.ops.slice()) { const T = G.tasks.find((t) => t.id === op.id), g = mine.filter((u) => u.task === op.id); if (T && g.length) { let n = 0; const M = mask(B, T); for (const p of list) if (M[p] && G.ctl[p] * sgn(s) > 0) n++; if (n > op.n + 2) { op.n = n; op.last = day; } for (const u of g) if (u.org < 24 || u.st === 'withdraw') { u.task = 0; u.auto = 1; if (u.st !== 'withdraw') u.st = 'defend'; u.tx = null; } } const org = g.reduce((a, u) => a + u.org, 0) / (g.length || 1); if (!T || g.length < 3 || org < 34 || day > op.end || day - op.last > 13) { for (const u of g) { u.task = 0; u.auto = 1; u.st = 'defend'; u.tx = null; } S.ops.splice(S.ops.indexOf(op), 1); S.opCool = day + 5 + rnd(G) * 12; if (staff) TW.say(G, 'Offensive towards ' + op.t + ' has ended', 'Staff will plan the next one.', g[0]); } }
    prune(G); if ((staff && !S.deleg.fronts) || G.talks.cease || G.t < 24) return;
    const tired = S.fuel < 18 || TW.ammo(S) < .3 || S.morale < 33 || S.exh > 88, Pm = TW.power(G, s), Pe = TW.power(G, foe(s)), rich = Pm.att / Math.max(1, Pe.def), max = (s === 'ru' ? 2 : 1) + (rich > 1 ? 1 : 0) + (rich > 1.5 ? 1 : 0);
    if (tired || S.ops.length >= max || day < S.opCool || TW.season(G).k < .6 && rnd(G) < .8) return;
    const noise = TW.DIFF[G.diff].noise, pool = free.filter((u) => u.k !== 'terr' && u.str > .62 && u.org > 58); if (pool.length < 8) return; let best = null;
    for (const [n, x, y, pop, r] of places.towns) {
      if (pop < 8000) break; const p = at(x, y), id = RID[TOWNR[r]]; if (reg[p] < 0 || G.ctl[p] * sgn(s) > 0 || B.fdist[foe(s)][p] > 9) continue;
      const abroad = REGIONS[id].home === foe(s) && s === 'ua', k0 = abroad ? (G.world.esc < 52 && S.support > 45 ? .5 : .12) : LIKE[s][id] || .8, k = k0 * (s === 'ru' && G.start !== 'y22' && TW.share(G, id, foe(s)) > .97 && G.week < 200 ? .6 : 1);
      let D = .6, A = 0; for (const u of theirs) { const d = Math.hypot(u.x - x, u.y - y); if (d < 42) D += u.str * (.4 + u.org / 160) * B.P[u.s][u.k].def * (1 - d / 70); } const near = []; for (const u of pool) { const d = Math.hypot(u.x - x, u.y - y); if (d < 170) near.push([d, u]); } near.sort((a, b) => a[0] - b[0]); for (const [, u] of near.slice(0, 13)) A += u.str * (.4 + u.org / 160) * B.P[s][u.k].att;
      const o = A / (D * (1 + G.reg[id].fort[foe(s)] / 190) * Math.sqrt(hard[p])) * (1 + (rnd(G) - .5) * 2 * noise), v = o * k * (1 + Math.log10(pop) * .22) / (1 + B.fdist[foe(s)][p] * .07); if (near.length >= 7 && (!best || v > best.v)) best = { n, x, y, v, o };
    }
    if (!best || best.o < (s === 'ru' ? 1 : 1.1)) { S.opCool = day + 4; return; }
    launch(G, B, s, best, best.o > 1.7 ? 14 : 11, best.o > 1.6 ? 'assault' : 'attack', 19, 38); if (staff) TW.say(G, 'Staff launch an offensive towards ' + best.n, 'You can take over the brigades at any time.');
  };
  const TOWNR = places.order.map((id) => RID.indexOf(id));
  const launch = (G, B, s, t, n, st, w, days) => {
    let f = null, bd = 1e9; for (const p of B.front[s]) { const d = Math.hypot(X(p) - t.x, Y(p) - t.y); if (d < bd) { bd = d; f = p; } } if (f === null) return;
    const fx = X(f), fy = Y(f), a = Math.atan2(t.y - fy, t.x - fx), L = bd / 2 + 13, cx = (fx + t.x) / 2 + Math.cos(a) * 4, cy = (fy + t.y) / 2 + Math.sin(a) * 4, P = []; for (let i = 0; i < 26; i++) { const q = (i / 26) * 6.283, x = Math.cos(q) * L, y = Math.sin(q) * Math.max(w, L * .55) * (1 + Math.sin(q * 3 + G.t) * .06); P.push([cx + x * Math.cos(a) - y * Math.sin(a), cy + x * Math.sin(a) + y * Math.cos(a)]); }
    const us = G.units.filter((u) => u.s === s && u.auto && !u.task && u.k !== 'terr' && (G.t === 0 || u.org > 50)).map((u) => [Math.hypot(u.x - fx, u.y - fy) - (u.k === 'mech' ? 35 : 0), u]).sort((x, y) => x[0] - y[0]).slice(0, n).map((x) => x[1]); if (us.length < 4) return;
    const T = TW.addTask(G, s, 'zone', P, us, st); T.ai = 1; T.t = t.n; for (const u of us) { u.auto = 0; if (G.t === 0) { const [x, y] = back(G, B, s, f, 2); u.x = x + (rnd(G) - .5) * 16; u.y = y + (rnd(G) - .5) * 16; if (G.ctl[at(u.x, u.y)] * sgn(s) < .1) { u.x = x; u.y = y; } u.org = 95; } }
    const S = G.sides[s]; S.ops.push({ id: T.id, t: t.n, start: G.t / 8, end: G.t / 8 + days, last: G.t / 8, n: 0 });
  };
  // What the player can see of the enemy
  TW.sees = (G, u) => u.s === G.side || G.auto || TW.live(G).fdist[u.s][at(u.x, u.y)] <= 8 + TW.mod(G.sides[G.side], 'intel') * 12;
}
