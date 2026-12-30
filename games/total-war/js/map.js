// Canvas map: a night view with city lights, a front line that bends as the control field moves, brigades, and drawing tools.
globalThis.TW = globalThis.TW || {};
{
  const { REGIONS, RID, geo, clamp, places, field: FD } = TW, M = TW.map, { nx, ny, N, STEP, x0, y0, mine } = FD;
  const C = { sea: '#060a10', land: '#0b1017', ua: '#10233c', ru: '#2c1722', ruOcc: '#4a2030', uaOcc: '#1d3f63', river: '#2f5b80', front: '#ff6a3d', sel: '#ffd23f' };
  const path = (rs) => { const p = new Path2D(); for (const r of rs) { p.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) p.lineTo(r[i], r[i + 1]); p.closePath(); } return p; };
  const lines = (L) => { const p = new Path2D(); for (const r of L) { p.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) p.lineTo(r[i], r[i + 1]); } return p; };
  const RP = Object.fromEntries(RID.map((id) => [id, path(M.regions[id])]));
  const joined = (h) => { const p = new Path2D(); for (const id of RID) if (REGIONS[id].home === h) p.addPath(RP[id]); return p; };
  const HOME = { ua: joined('ua'), ru: joined('ru') }, BACK = path(M.back), LAND = path(M.land.flatMap((l) => l.r)), ALLR = path(RID.flatMap((id) => M.regions[id]));
  const DNIPRO = lines(M.rivers.filter((r) => r.n === 'Dnipro').map((r) => r.p)), RIV = lines(M.rivers.filter((r) => r.n !== 'Dnipro').map((r) => r.p)), BROOK = lines(places.brooks), ROAD = lines(places.roads), RAIL = lines(M.rail.map(([a, b]) => [...M.cities[a].p, ...M.cities[b].p]));
  const MID = Object.fromEntries(RID.map((id, r) => { const a = geo.by[r]; return [id, [a.reduce((s, i) => s + geo.cells[i].x, 0) / a.length, a.reduce((s, i) => s + geo.cells[i].y, 0) / a.length]]; }));
  const NAMES = [['Russia', 480, -330], ['Belarus', -420, -520], ['Poland', -900, -340], ['Romania', -650, 330], ['Moldova', -395, 175], ['Black Sea', -60, 590], ['Sea of Azov', 215, 325], ['Türkiye', -10, 860]];

  // Towns: a built-up shape and a scatter of lights, the same every time
  let sd = 9; const rr = () => { sd = (Math.imul(sd, 1664525) + 1013904223) | 0; return (sd >>> 0) / 4294967296; };
  const TOWNS = places.towns.map(([n, x, y, pop]) => {
    const R = .45 + Math.sqrt(pop / 9000) * .62, d = [], c = Math.round(clamp(Math.sqrt(pop) / 5, 3, 420)); for (let i = 0; i < c; i++) { const a = rr() * 6.283, q = R * (rr() + rr()) * .72; d.push(x + Math.cos(a) * q, y + Math.sin(a) * q * .85); }
    let b = null; if (pop > 6000) { b = []; const m = pop > 1e5 ? 18 : 11; for (let i = 0; i < m; i++) { const a = (i / m) * 6.283, q = R * (.95 + rr() * .5); b.push(x + Math.cos(a) * q, y + Math.sin(a) * q * .85); } }
    return { n, x, y, pop, d, f: FD.at(x, y), b };
  });
  const BUILT = path([...TOWNS.filter((t) => t.b).map((t) => t.b), ...places.urban]);

  // Each country is contoured on its own, so a quiet border keeps its true shape
  const EXT = {}; for (const h of ['ua', 'ru']) { const o = h === 'ua' ? 1 : -1, src = new Int32Array(N).fill(-1); for (const p of FD.list) if (mine[p] === o) src[p] = p; for (let k = 0; k < 2; k++) { const add = []; for (let p = nx + 1; p < N - nx - 1; p++) if (src[p] < 0) for (const d of FD.NB8) if (src[p + d] >= 0) { add.push([p, src[p + d]]); break; } for (const [p, s] of add) src[p] = s; } const L = []; for (let p = 0; p < N; p++) if (src[p] >= 0) L.push(p); EXT[h] = { src, L, o, w: new Float32Array(N) }; }
  const GAU = []; for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) GAU.push([j * nx + i, Math.exp(-(i * i + j * j) / 2.4)]);

  let cv, cx, bc, bx, w = 0, h = 0, dpr = 1, k = 3, ox = 0, oy = 0, G = null, cb = {}, stale = 1, cont = null, contT = -1, last = 0, hovR = null, reg1 = null;
  const layers = { units: true, supply: false, digs: false }, sel = new Set(), pos = new Map(); let mode = null, stroke = null, box = null, hand = false, chips = [];
  const img = () => { const c = document.createElement('canvas'); c.width = nx; c.height = ny; const x = c.getContext('2d'); return { c, x, d: x.createImageData(nx, ny) }; };
  const capI = img(), fogI = img(), supI = img(); let fogDay = -1, supKey = '';
  const FF = '"Barlow Semi Condensed","Arial Narrow",Arial,sans-serif', calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

  const contour = () => {
    const B = TW.live(G), c = G.ctl, out = {};
    for (const H of ['ua', 'ru']) {
      const { src, L, o, w: v } = EXT[H], occ = new Path2D(), iso = new Path2D(), want = -o; v.fill(-1);
      for (const p of L) { const s = src[p]; if (!B.inb[s]) { v[p] = c[s] * want; continue; } let a = 0, b = 0; for (const [d, g] of GAU) { const q = p + d; if (q >= 0 && q < N && src[q] === q) { a += c[q] * g; b += g; } } v[p] = b ? (a / b) * want : c[s] * want; }
      for (let j = 0; j < ny - 1; j++) {
        let run = -1; const row = j * nx, Y0 = y0 + j * STEP;
        for (let i = 0; i < nx - 1; i++) {
          const p = row + i, a0 = v[p], a1 = v[p + 1], a2 = v[p + nx + 1], a3 = v[p + nx], full = a0 > 0 && a1 > 0 && a2 > 0 && a3 > 0;
          if (full) { if (run < 0) run = i; continue; } if (run >= 0) { occ.rect(x0 + run * STEP, Y0, (i - run) * STEP, STEP); run = -1; }
          if (a0 <= 0 && a1 <= 0 && a2 <= 0 && a3 <= 0) continue;
          const X0 = x0 + i * STEP, q = [[X0, Y0], [X0 + STEP, Y0], [X0 + STEP, Y0 + STEP], [X0, Y0 + STEP]], a = [a0, a1, a2, a3], cut = []; let first = 1; const to = (x, y) => { if (first) { occ.moveTo(x, y); first = 0; } else occ.lineTo(x, y); };
          for (let e = 0; e < 4; e++) { const f = (e + 1) % 4; if (a[e] > 0) to(q[e][0], q[e][1]); if (a[e] > 0 !== a[f] > 0) { const t = a[e] / (a[e] - a[f]), x = q[e][0] + (q[f][0] - q[e][0]) * t, y = q[e][1] + (q[f][1] - q[e][1]) * t; to(x, y); cut.push(x, y); } }
          occ.closePath(); for (let m = 0; m + 3 < cut.length; m += 4) { iso.moveTo(cut[m], cut[m + 1]); iso.lineTo(cut[m + 2], cut[m + 3]); }
        }
        if (run >= 0) occ.rect(x0 + run * STEP, Y0, (nx - 1 - run) * STEP, STEP);
      }
      out[H] = { occ, iso };
    }
    // Ground that changed hands lately
    const day = G.t / 8, me = G.side === 'ua' ? 1 : -1, D = capI.d.data; D.fill(0);
    for (const p of FD.list) { const a = 1 - (day - G.cap[p]) / 40; if (a > 0 && a <= 1.1) { const g = c[p] * me >= 0, i = p * 4; D[i] = g ? 6 : 128; D[i + 1] = g ? 140 : 30; D[i + 2] = g ? 112 : 46; D[i + 3] = 235 * Math.min(1, a * 1.25); } } capI.x.putImageData(capI.d, 0, 0);
    if (fogDay !== Math.floor(day) || fogI.g !== G) { // what lies far behind the enemy line stays dark
      fogDay = Math.floor(day); fogI.g = G; const E = fogI.d.data, vis = 7 + TW.mod(G.sides[G.side], 'intel') * 12, us = B.fdist[G.side], en = B.fdist[TW.foe(G.side)]; E.fill(0);
      for (const H of ['ua', 'ru']) for (const p of EXT[H].L) { const enemy = c[EXT[H].src[p]] * me < 0, a = enemy ? clamp((en[p] - vis) / 9, 0, 1) * .8 : clamp((us[p] - 11) / 12, 0, 1) * .42, i = p * 4; E[i] = 5; E[i + 1] = 7; E[i + 2] = 11; E[i + 3] = a * 255; } fogI.x.putImageData(fogI.d, 0, 0);
    }
    cont = out; contT = G.t; last = performance.now(); stale = 1;
  };
  const supplyImg = () => { const key = G.side + Math.floor(G.t / 8); if (supKey === key && supI.g === G) return; supKey = key; supI.g = G; const D = supI.d.data, S = TW.live(G).sup[G.side], me = G.side === 'ua' ? 1 : -1; D.fill(0); for (const p of FD.list) if (G.ctl[p] * me > 0) { const v = clamp(1.1 - S[FD.cell[p]] / 75, 0, 1), i = p * 4; D[i] = 235 - 190 * v; D[i + 1] = 70 + 130 * v; D[i + 2] = 60 + 70 * v; D[i + 3] = 105; } supI.x.putImageData(supI.d, 0, 0); };

  const S = (x, y) => [x * k + ox, y * k + oy];
  const drawBase = () => {
    stale = 0; const c = bx, T = () => c.setTransform(dpr * k, 0, 0, dpr * k, dpr * ox, dpr * oy), U = () => c.setTransform(dpr, 0, 0, dpr, 0, 0); U(); c.fillStyle = C.sea; c.fillRect(0, 0, w, h); T(); c.lineJoin = c.lineCap = 'round';
    c.fillStyle = C.land; c.fill(LAND); c.fillStyle = '#150f17'; c.fill(BACK); c.strokeStyle = 'rgba(120,150,180,.16)'; c.lineWidth = 1 / k; c.stroke(LAND);
    c.fillStyle = C.ru; c.fill(HOME.ru); c.fillStyle = C.ua; c.fill(HOME.ua);
    const pic = (I) => c.drawImage(I.c, x0 - STEP / 2, y0 - STEP / 2, nx * STEP, ny * STEP);
    if (cont) for (const H of ['ua', 'ru']) { c.save(); c.clip(HOME[H]); c.fillStyle = H === 'ua' ? C.ruOcc : C.uaOcc; c.fill(cont[H].occ); c.restore(); }
    if (G) { c.save(); c.clip(ALLR); c.imageSmoothingEnabled = true; pic(capI); if (layers.supply) { supplyImg(); pic(supI); } c.restore(); }
    c.fillStyle = 'rgba(4,7,12,.36)'; c.fill(BUILT); if (k > 1.6) { c.strokeStyle = 'rgba(190,210,235,.13)'; c.lineWidth = .8 / k; c.stroke(BUILT); }
    c.strokeStyle = 'rgba(150,172,200,.17)'; c.lineWidth = 1 / k; for (const id of RID) c.stroke(RP[id]);
    if (k > 1) { c.strokeStyle = 'rgba(160,180,205,.2)'; c.lineWidth = .9 / k; c.stroke(ROAD); }
    c.strokeStyle = 'rgba(170,190,215,.16)'; c.lineWidth = 1.2 / k; c.setLineDash([5 / k, 4 / k]); c.stroke(RAIL); c.setLineDash([]);
    c.strokeStyle = C.river; c.lineWidth = (k > 2 ? 1.7 : 1.2) / k; c.stroke(RIV); if (k > 1.5) { c.lineWidth = 1 / k; c.globalAlpha = .7; c.stroke(BROOK); c.globalAlpha = 1; } c.strokeStyle = '#2b567c'; c.lineWidth = Math.max(2.4 / k, 1.5); c.stroke(DNIPRO);
    // Lights
    U(); const me = G && G.side === 'ua' ? 1 : -1, day = G ? G.t / 8 : 0, minPop = 42000 / (k * k * k), sz = k < 1.5 ? 1 : k < 4 ? 1.35 : 1.9;
    for (const t of TOWNS) {
      if (t.pop < minPop) break; const X = t.x * k + ox, Y = t.y * k + oy, R = 14 * k; if (X < -R || Y < -R || X > w + R || Y > h + R) continue; const got = G && day - G.cap[t.f] < 40 && G.ctl[t.f] * me > 0;
      c.fillStyle = got ? 'rgba(196,255,232,.9)' : 'rgba(255,232,196,.82)'; const st = k < 1 ? 6 : k < 2 ? 4 : 2; for (let i = 0; i < t.d.length; i += st) c.fillRect(t.d[i] * k + ox, t.d[i + 1] * k + oy, sz, sz);
    }
    if (G && fogI.g === G) { T(); c.save(); c.clip(ALLR); pic(fogI); c.restore(); }
    // Trenches
    if (G && (layers.digs || k > 3.2)) { U(); const B = TW.live(G); c.strokeStyle = 'rgba(235,240,248,.5)'; c.lineWidth = 1.2; c.beginPath(); for (const s of ['ua', 'ru']) for (const p of B.front[s]) if (G.dig[p] > 30 && (p % nx + Math.floor(p / nx)) % 2 === 0) { const X = FD.X(p) * k + ox, Y = FD.Y(p) * k + oy; if (X < 0 || Y < 0 || X > w || Y > h) continue; const q = 1.5 + G.dig[p] / 30; c.moveTo(X - q, Y - q); c.lineTo(X + q, Y + q); c.moveTo(X + q, Y - q); c.lineTo(X - q, Y + q); } c.stroke(); }
    // The front, with the calm border fainter
    T(); c.strokeStyle = 'rgba(255,106,61,.4)'; c.lineWidth = 1.3 / k; c.save(); c.clip(HOME.ru); c.lineWidth = 2.6 / k; c.stroke(HOME.ua); c.restore();
    if (reg1) { c.strokeStyle = 'rgba(255,255,255,.55)'; c.lineWidth = 1.6 / k; c.stroke(RP[reg1]); }
    if (cont) for (const H of ['ua', 'ru']) { c.save(); c.clip(HOME[H]); for (const [lw, a] of [[15, .1], [8, .2], [4, .5]]) { c.strokeStyle = `rgba(255,92,48,${a})`; c.lineWidth = lw / k; c.stroke(cont[H].iso); } c.strokeStyle = '#ffa079'; c.lineWidth = 1.7 / k; c.stroke(cont[H].iso); c.restore(); }
    // Names
    U(); c.textBaseline = 'middle'; c.lineJoin = 'round'; for (const [n, x, y] of NAMES) { const [a, b] = S(x, y); c.font = `600 ${clamp(12 + 6 * k, 13, 30)}px ${FF}`; c.textAlign = 'center'; c.fillStyle = 'rgba(150,175,205,.3)'; c.fillText(n.toUpperCase(), a, b); }
    const used = new Set(), free = (x, y, W) => { const a = Math.floor(x / 14), b = Math.floor((x + W) / 14), r = Math.floor((y - 7) / 14), z = Math.floor((y + 7) / 14); for (let j = r; j <= z; j++) for (let i = a; i <= b; i++) if (used.has(j * 1000 + i)) return false; for (let j = r; j <= z; j++) for (let i = a; i <= b; i++) used.add(j * 1000 + i); return true; };
    let cnt = 0; for (const t of TOWNS) { if (t.pop < minPop * 1.6 || cnt > 170) break; const X = t.x * k + ox, Y = t.y * k + oy; if (X < -60 || Y < -10 || X > w || Y > h) continue; const big = t.pop > 25e4 ? 2 : t.pop > 4e4 ? 1 : 0; c.font = `${big ? 600 : 500} ${[11.5, 13, 15.5][big]}px ${FF}`; const W = c.measureText(t.n).width; if (!free(X + 5, Y, W)) continue; cnt++; c.textAlign = 'left'; c.lineWidth = 3; c.strokeStyle = 'rgba(5,8,13,.72)'; c.strokeText(t.n, X + 5, Y); c.fillStyle = ['rgba(186,200,218,.82)', 'rgba(214,224,236,.92)', '#f2f6fb'][big]; c.fillText(t.n, X + 5, Y); }
  };

  // ---------- Brigades ----------
  const W1 = 54, H1 = 25, KG = { inf: (x, y) => { cx.moveTo(x - 5, y - 3.5); cx.lineTo(x + 5, y + 3.5); cx.moveTo(x + 5, y - 3.5); cx.lineTo(x - 5, y + 3.5); }, mech: (x, y) => { cx.moveTo(x + 4, y); cx.ellipse(x, y, 4, 2.3, 0, 0, 7); }, arty: (x, y) => { cx.moveTo(x + 1.6, y); cx.arc(x, y, 1.6, 0, 7); }, drone: (x, y) => { cx.moveTo(x - 4, y - 1.5); cx.lineTo(x, y + 2); cx.lineTo(x + 4, y - 1.5); }, terr: (x, y) => { cx.moveTo(x - 4, y + 2.5); cx.lineTo(x, y - 2.5); cx.lineTo(x + 4, y + 2.5); } };
  const flag = (s, x, y, H) => { const c = s === 'ua' ? ['#3f8cff', '#ffd83d'] : ['#f3f5f8', '#3a63d8', '#e0392f']; c.forEach((q, i) => { cx.fillStyle = q; cx.fillRect(x, y + (H / c.length) * i, 4, H / c.length + .3); }); };
  const segs = (x, y, v, col, W) => { const n = 7, a = (W - n + 1) / n; for (let i = 0; i < n; i++) { cx.fillStyle = v * n > i + .25 ? col : 'rgba(255,255,255,.14)'; cx.fillRect(x + i * (a + 1), y, a, 2.4); } };
  const chip = (x, y, g, n) => {
    const u = g[0], many = n > 1, on = g.some((q) => sel.has(q.id)); cx.globalAlpha = 1; cx.fillStyle = 'rgba(0,0,0,.45)'; cx.fillRect(x + 1.5, y + 2, W1, H1); cx.fillStyle = on ? '#1b2430' : '#0a0e14'; cx.beginPath(); cx.roundRect(x, y, W1, H1, 3); cx.fill(); cx.strokeStyle = on ? C.sel : 'rgba(190,205,225,.38)'; cx.lineWidth = on ? 1.5 : 1; cx.stroke(); flag(u.s, x + 2, y + 2, H1 - 4);
    cx.strokeStyle = '#dfe7f0'; cx.lineWidth = 1.2; if (!many) { cx.strokeRect(x + 9, y + 4, 13, 9); cx.beginPath(); KG[u.k](x + 15.5, y + 8.5); cx.stroke(); } else { cx.strokeRect(x + 11, y + 3.5, 11, 7); cx.fillStyle = '#0a0e14'; cx.fillRect(x + 8.5, y + 6, 11, 7); cx.strokeRect(x + 8.5, y + 6, 11, 7); }
    cx.font = `700 13px ${FF}`; cx.textAlign = 'right'; cx.textBaseline = 'middle'; cx.fillStyle = '#f4f7fb'; cx.fillText(many ? '×' + n : u.no, x + W1 - 4, y + 9.5);
    const own = u.s === G.side || G.auto, str = g.reduce((a, q) => a + q.str, 0) / g.length, org = g.reduce((a, q) => a + q.org, 0) / g.length / 100, col = (v) => (v > .6 ? '#52d273' : v > .32 ? '#f2b83b' : '#f0553f'); segs(x + 9, y + 16.4, own ? str : Math.ceil(str * 4) / 4, col(str), W1 - 13); segs(x + 9, y + 20.4, own ? org : Math.ceil(org * 3) / 3, own ? (org > .32 ? '#7fb8ff' : '#f0553f') : '#7f8a98', W1 - 13);
    if (on) { cx.strokeStyle = C.sel; cx.lineWidth = 2; cx.beginPath(); for (const [a, b, p, q] of [[x - 4, y - 4, 1, 1], [x + W1 + 4, y - 4, -1, 1], [x - 4, y + H1 + 4, 1, -1], [x + W1 + 4, y + H1 + 4, -1, -1]]) { cx.moveTo(a + 8 * p, b); cx.lineTo(a, b); cx.lineTo(a, b + 7 * q); } cx.stroke(); }
    if (u.eng > .5 && !many) { cx.fillStyle = '#ff7a45'; cx.beginPath(); cx.arc(x + W1 - 1, y + 1, 3, 0, 7); cx.fill(); }
  };
  const drawUnits = () => {
    chips = []; const bins = new Map(), B = TW.live(G), far = k < 3.4, gw = far ? 62 : 58, gh = far ? 36 : 84;
    for (const u of G.units) { if (!TW.sees(G, u)) continue; const p = pos.get(u.id); if (!p) continue; const X = p[0] * k + ox, Y = p[1] * k + oy; if (X < -40 || Y < -40 || X > w + 40 || Y > h + 40) continue; const key = u.s + Math.round((X - ox) / gw) + ',' + Math.round((Y - oy) / gh); let b = bins.get(key); if (!b) bins.set(key, (b = { x: 0, y: 0, g: [] })); b.x += X; b.y += Y; b.g.push(u); }
    for (const b of bins.values()) {
      const n = b.g.length, s = b.g[0].s, D = B.fdist[s]; let X = b.x / n - W1 / 2, Y = b.y / n; const p = clamp(FD.at((b.x / n - ox) / k, (b.y / n - oy) / k), 4 * nx + 4, N - 4 * nx - 5), near = D[p]; if (near < 12) { const gx = D[p + 4] - D[p - 4], gy = D[p + 4 * nx] - D[p - 4 * nx], L = Math.hypot(gx, gy); if (L) { const m = Math.max(0, 34 - near * STEP * k); X += (gx / L) * m * 1.35; Y += (gy / L) * m; } } b.g.sort((p, q) => sel.has(q.id) - sel.has(p.id) || p.id - q.id); const rows = far || n === 1 ? [b.g] : n <= 3 ? b.g.map((u) => [u]) : [[b.g[0]], [b.g[1]], b.g.slice(2)];
      rows.forEach((g, i) => { const y = Y - (rows.length * (H1 + 2)) / 2 + i * (H1 + 2); chips.push({ x: X, y, g }); });
    }
    for (let r = 0; r < 7; r++) for (let i = 0; i < chips.length; i++) for (let j = i + 1; j < chips.length; j++) { const a = chips[i], c = chips[j], dx = c.x - a.x, dy = c.y - a.y, px = W1 + 3 - Math.abs(dx), py = H1 + 3 - Math.abs(dy); if (px <= 0 || py <= 0) continue; if (py < px) { const m = (dy < 0 ? -py : py) / 2; a.y -= m; c.y += m; } else { const m = (dx < 0 ? -px : px) / 2; a.x -= m; c.x += m; } }
    chips.sort((a, b) => a.g.some((u) => sel.has(u.id)) - b.g.some((u) => sel.has(u.id))); for (const c of chips) chip(c.x, c.y, c.g, c.g.length);
  };
  const poly = (P, close) => { cx.beginPath(); P.forEach((q, i) => { const [x, y] = S(q[0], q[1]); if (i) cx.lineTo(x, y); else cx.moveTo(x, y); }); if (close) cx.closePath(); };
  const arrow = (P, col, wd) => {
    if (P.length < 2) return; const Q = P.map((q) => S(q[0], q[1])), e = Q.at(-1); let j = Q.length - 2; while (j > 0 && Math.hypot(e[0] - Q[j][0], e[1] - Q[j][1]) < wd * 2.6) j--; const a = Math.atan2(e[1] - Q[j][1], e[0] - Q[j][0]); cx.lineCap = 'butt'; cx.strokeStyle = col; cx.lineWidth = wd; cx.beginPath(); Q.slice(0, j + 1).forEach((q, i) => (i ? cx.lineTo(...q) : cx.moveTo(...q))); cx.lineTo(e[0] - Math.cos(a) * wd * 2, e[1] - Math.sin(a) * wd * 2); cx.stroke();
    cx.fillStyle = col; cx.beginPath(); cx.moveTo(...e); cx.lineTo(e[0] - Math.cos(a - .5) * wd * 2.7, e[1] - Math.sin(a - .5) * wd * 2.7); cx.lineTo(e[0] - Math.cos(a + .5) * wd * 2.7, e[1] - Math.sin(a + .5) * wd * 2.7); cx.fill();
  };
  const drawTasks = () => {
    const labels = [];
    for (const T of G.tasks) {
      if (T.s !== G.side) continue; const us = G.units.filter((u) => u.task === T.id); if (!us.length) continue; const on = us.some((u) => sel.has(u.id)), col = on ? '#ffe28a' : 'rgba(208,226,255,.85)'; cx.lineJoin = 'round';
      if (T.kind === 'zone') { poly(T.pts, 1); cx.fillStyle = on ? 'rgba(255,226,138,.06)' : 'rgba(200,220,255,.05)'; cx.fill(); cx.strokeStyle = col; cx.lineWidth = on ? 2.2 : 1.6; cx.stroke(); } else if (T.kind === 'arrow') arrow(T.pts, on ? 'rgba(255,226,138,.75)' : 'rgba(150,196,255,.6)', clamp(k * 3, 6, 15)); else { poly(T.pts); cx.strokeStyle = on ? '#ffe28a' : '#7fe0a8'; cx.lineWidth = 2.4; cx.setLineDash([10, 6]); cx.stroke(); cx.setLineDash([]); }
      labels.push([T, us, on]);
    }
    cx.setLineDash([4, 5]); cx.lineWidth = 1.4; cx.strokeStyle = 'rgba(255,210,63,.75)'; for (const u of G.units) if (sel.has(u.id)) { const p = pos.get(u.id); if (!p) continue; const Q = u.way ? [p, ...u.way] : u.tx !== null && Math.hypot(u.tx - u.x, u.ty - u.y) > 5 ? [p, [u.tx, u.ty]] : null; if (Q) { poly(Q); cx.stroke(); } } cx.setLineDash([]); return labels;
  };
  const drawLabels = (L) => {
    for (const [T, us, on] of L) {
      const top = T.kind === 'zone' ? T.pts.reduce((a, q) => (q[1] < a[1] ? q : a)) : T.pts[Math.floor(T.pts.length / 2)], [x, y] = S(...top), st = us[0].st, t = (T.kind === 'line' ? 'COVER' : TW.ORDERS[st].n.toUpperCase()) + ' · ' + us.length; cx.font = `700 12.5px ${FF}`; cx.textAlign = 'center'; cx.textBaseline = 'middle'; const W = cx.measureText(t).width + 12; cx.fillStyle = 'rgba(8,12,18,.86)'; cx.fillRect(x - W / 2, y - 21, W, 17); cx.fillStyle = on ? '#ffe28a' : '#dbe8fb'; cx.fillText(t, x, y - 12);
    }
  };
  // Fighting shows as sparks along the line
  const glow = (() => { const c = document.createElement('canvas'); c.width = c.height = 48; const x = c.getContext('2d'), g = x.createRadialGradient(24, 24, 0, 24, 24, 24); g.addColorStop(0, 'rgba(255,236,190,1)'); g.addColorStop(.18, 'rgba(255,164,70,.85)'); g.addColorStop(.5, 'rgba(255,84,30,.25)'); g.addColorStop(1, 'rgba(255,60,20,0)'); x.fillStyle = g; x.fillRect(0, 0, 48, 48); return c; })();
  const drawFire = (t) => {
    const f = TW.live(G).fire; if (!f.length) return; cx.globalCompositeOperation = 'lighter'; const slot = calm ? 3 : Math.floor(t / 90), sc = clamp(k * 3.4, 6, 24);
    for (const [p, a] of f) { let z = Math.imul(p * 7 + 13, 2654435761) ^ Math.imul(slot + (p % 7), 40503); z = (z ^ (z >>> 13)) >>> 0; if (z % 100 > 26 + a * 26) continue; const X = (FD.X(p) + ((z >> 7) % 100) / 25 - 2) * k + ox, Y = (FD.Y(p) + ((z >> 14) % 100) / 25 - 2) * k + oy; if (X < -20 || Y < -20 || X > w + 20 || Y > h + 20) continue; const s = sc * (.5 + ((z >> 3) % 60) / 60) * (.7 + a * .5); cx.globalAlpha = .45 + ((z >> 9) % 50) / 100; cx.drawImage(glow, X - s / 2, Y - s / 2, s, s); }
    cx.globalAlpha = 1; cx.globalCompositeOperation = 'source-over';
  };
  const frame = (t) => {
    requestAnimationFrame(frame); if (!w || document.hidden) return;
    if (G && (contT !== G.t || !cont) && (!cont || t - last > 110)) contour(); if (stale) drawBase();
    cx.setTransform(1, 0, 0, 1, 0, 0); cx.drawImage(bc, 0, 0); cx.setTransform(dpr, 0, 0, dpr, 0, 0); if (!G) return;
    if (pos.g !== G) { pos.clear(); pos.g = G; } for (const u of G.units) { const p = pos.get(u.id); if (!p) pos.set(u.id, [u.x, u.y]); else { p[0] += (u.x - p[0]) * .14; p[1] += (u.y - p[1]) * .14; } }
    drawFire(t); const L = drawTasks(); if (layers.units) drawUnits(); else chips = []; drawLabels(L);
    if (stroke) { const P = stroke.map((q) => q); if (mode === 'arrow') arrow(P, 'rgba(255,210,63,.8)', 10); else { poly(P); cx.strokeStyle = C.sel; cx.lineWidth = 2.6; cx.lineJoin = 'round'; cx.stroke(); if (mode === 'zone' && P.length > 2) { cx.setLineDash([5, 6]); poly([P.at(-1), P[0]]); cx.lineWidth = 1.4; cx.stroke(); cx.setLineDash([]); } } }
    if (box) { cx.fillStyle = 'rgba(255,210,63,.1)'; cx.strokeStyle = C.sel; cx.lineWidth = 1.2; const [a, b, c, d] = box; cx.fillRect(a, b, c - a, d - b); cx.strokeRect(a, b, c - a, d - b); }
  };

  const limit = () => { k = clamp(k, .3, 13); ox = clamp(ox, w * .5 - 1000 * k, w * .5 + 1000 * k); oy = clamp(oy, h * .5 - 750 * k, h * .5 + 750 * k); stale = 1; };
  const zoom = (f, x = w / 2, y = h / 2) => { const o = k; k = clamp(k * f, .3, 13); ox = x - ((x - ox) * k) / o; oy = y - ((y - oy) * k) / o; limit(); };
  const world = (p) => [(p[0] - ox) / k, (p[1] - oy) / k];
  const region = (p) => { const [x, y] = world(p); return RID.find((id) => geo.inside(x, y, M.regions[id])) || null; };
  const chipAt = (p, pad = 0) => { for (let i = chips.length - 1; i >= 0; i--) { const c = chips[i]; if (p[0] >= c.x - pad && p[0] <= c.x + W1 + pad && p[1] >= c.y - pad && p[1] <= c.y + H1 + pad) return c; } return null; };
  const cursor = () => { cv.style.cursor = mode ? 'crosshair' : hand ? 'grab' : 'default'; };

  TW.Map = {
    layers, sel, zoom, units: () => (G ? G.units.filter((u) => sel.has(u.id)) : []),
    get mode() { return mode; }, get hand() { return hand; }, setMode(m) { mode = m; stroke = box = null; cursor(); }, setHand(v) { hand = v; cursor(); }, redraw() { stale = 1; },
    init(canvas, calls) {
      cv = canvas; cx = cv.getContext('2d'); bc = document.createElement('canvas'); bx = bc.getContext('2d'); cb = calls;
      const size = () => { const b = cv.getBoundingClientRect(); if (!b.width || !b.height) return; const first = !w, mx = w ? (w / 2 - ox) / k : 0, my = w ? (h / 2 - oy) / k : 0; w = b.width; h = b.height; dpr = Math.min(2, devicePixelRatio || 1); for (const c of [cv, bc]) { c.width = Math.round(w * dpr); c.height = Math.round(h * dpr); } if (first) this.home(); else { ox = w / 2 - mx * k; oy = h / 2 - my * k; } limit(); };
      new ResizeObserver(size).observe(cv); size(); if (document.fonts) document.fonts.ready.then(() => { stale = 1; }); requestAnimationFrame(frame);
      const pts = new Map(), at = (e) => { const b = cv.getBoundingClientRect(); return [e.clientX - b.left, e.clientY - b.top]; }; let act = null, start = null, moved = 0, gap = 0, hold = 0;
      const drop = () => { act = null; box = stroke = null; clearTimeout(hold); };
      cv.addEventListener('contextmenu', (e) => e.preventDefault());
      cv.addEventListener('pointerdown', (e) => {
        const p = at(e), touch = e.pointerType !== 'mouse'; cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, p); cb.hover(null); if (pts.size > 1) { drop(); act = 'pinch'; gap = 0; return; } start = p; moved = 0;
        if (e.button === 1) act = 'pan'; else if (e.button === 2) act = 'march'; else if (mode === 'march') act = 'tap'; else if (mode) { act = 'draw'; stroke = [world(p)]; } else if (touch && !hand || !touch && hand) act = 'tap'; else act = 'box'; box = null;
        if (touch && act === 'tap' && !mode && sel.size) hold = setTimeout(() => { if (moved < 8) { cb.march(...world(p)); act = 'done'; } }, 420);
      });
      cv.addEventListener('pointermove', (e) => {
        const p = at(e), q = pts.get(e.pointerId);
        if (!q) { const c = chipAt(p); hovR = c ? null : region(p); if (!mode) cv.style.cursor = c ? 'pointer' : hand ? 'grab' : 'default'; cb.hover(c ? c.g : hovR, p); return; }
        pts.set(e.pointerId, p); moved += Math.abs(p[0] - q[0]) + Math.abs(p[1] - q[1]);
        if (pts.size === 2) { const [a, b] = [...pts.values()], g = Math.hypot(a[0] - b[0], a[1] - b[1]); if (gap) zoom(g / gap, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2); ox += (p[0] - q[0]) / 2; oy += (p[1] - q[1]) / 2; limit(); gap = g; return; }
        if (act === 'draw') { const z = world(p), l = stroke.at(-1); if (Math.hypot(z[0] - l[0], z[1] - l[1]) * k > 3) stroke.push(z); }
        else if (act === 'pan' || ((act === 'tap' || act === 'march') && moved > 7)) { clearTimeout(hold); ox += p[0] - q[0]; oy += p[1] - q[1]; limit(); }
        else if (act === 'box' && moved > 6) box = [Math.min(start[0], p[0]), Math.min(start[1], p[1]), Math.max(start[0], p[0]), Math.max(start[1], p[1])];
      });
      const up = (e) => {
        if (!pts.delete(e.pointerId)) return; clearTimeout(hold); const p = at(e), done = act; if (e.type !== 'pointerup' || pts.size || done === 'pinch') { drop(); if (pts.size) act = 'pinch'; return; }
        if (done === 'draw') { const P = stroke; stroke = null; if (P.length > 4) cb.tool(mode, P); else cb.tool(mode, null); }
        else if (done === 'march' && moved <= 7) { if (sel.size) cb.march(...world(p)); }
        else if (done === 'box' && box) { if (!e.shiftKey) sel.clear(); for (const u of G.units) if (u.s === G.side) { const q = pos.get(u.id), [X, Y] = S(q[0], q[1]); if (X >= box[0] && X <= box[2] && Y >= box[1] && Y <= box[3]) sel.add(u.id); } for (const c of chips) if (c.g[0].s === G.side && c.x + W1 > box[0] && c.x < box[2] && c.y + H1 > box[1] && c.y < box[3]) for (const u of c.g) sel.add(u.id); cb.sel(); }
        else if ((done === 'tap' || done === 'box') && moved <= 7) {
          if (mode === 'march') { cb.march(...world(p)); drop(); return; } const c = chipAt(p, e.pointerType === 'mouse' ? 0 : 7);
          if (c && c.g[0].s === G.side) { const all = c.g.every((u) => sel.has(u.id)), add = e.shiftKey || e.pointerType !== 'mouse'; if (!add) sel.clear(); for (const u of c.g) if (all && add) sel.delete(u.id); else sel.add(u.id); cb.sel(); } else if (c) cb.enemy(c.g); else { const had = sel.size; sel.clear(); cb.sel(); if (!had) cb.ground(region(p)); }
        }
        drop();
      };
      cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up); cv.addEventListener('pointerleave', () => { cb.hover(null); });
      cv.addEventListener('dblclick', (e) => { const c = chipAt(at(e)); if (!c || c.g[0].s !== G.side) return; const o = c.g[0]; for (const u of G.units) if (u.s === o.s && Math.hypot(u.x - o.x, u.y - o.y) < 45) sel.add(u.id); cb.sel(); });
      cv.addEventListener('wheel', (e) => { e.preventDefault(); zoom(Math.exp(-e.deltaY * .0016), ...at(e)); }, { passive: false });
    },
    pan(a, b) { ox += a; oy += b; limit(); },
    home() { k = Math.min(w / 1420, h / 1000); if (w < 620) { k = Math.max(k, h / 1300); ox = w / 2 - 130 * k; } else ox = w / 2 - 20 * k; oy = h / 2 - 30 * k; limit(); },
    look(x, y, z) { k = z || Math.max(k, 3); ox = w / 2 - x * k; oy = h / 2 - y * k; limit(); }, focus(id) { this.look(...MID[id], Math.max(k, 1.6)); },
    set(g) { if (g !== G) { sel.clear(); cont = null; } G = g; contT = -1; last = 0; stale = 1; }, region(id) { reg1 = id; stale = 1; },
  };
}
