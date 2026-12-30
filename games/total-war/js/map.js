// Canvas map: geography, control, front lines, supply, bases and force counters.
globalThis.TW = globalThis.TW || {};
{
  const { REGIONS, RID, geo, SIDES } = TW, M = TW.map, { cells } = geo;
  const INK = '#13242e', C = { sea: '#b9dbe6', shelf: '#cfe8ee', land: '#eceee4', back: '#efe2d8', ua: '#9dbfec', ru: '#ecd0c4', ruOcc: '#e79c8d', uaOcc: '#7fa9e2', river: '#6fb0cc', sel: '#d6127e' };
  const path = (rs) => { const p = new Path2D(); for (const r of rs) { p.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) p.lineTo(r[i], r[i + 1]); p.closePath(); } return p; };
  const line = (r) => { const p = new Path2D(); p.moveTo(r[0], r[1]); for (let i = 2; i < r.length; i += 2) p.lineTo(r[i], r[i + 1]); return p; };
  const RP = Object.fromEntries(RID.map((id) => [id, path(M.regions[id])]));
  const joined = (h) => { const p = new Path2D(); for (const id of RID) if (REGIONS[id].home === h) p.addPath(RP[id]); return p; };
  const HOME = { ua: joined('ua'), ru: joined('ru') }, BACK = path(M.back), LAND = M.land.map((l) => path(l.r)), RIV = M.rivers.map((r) => [line(r.p), r.n]);
  const MID = Object.fromEntries(RID.map((id, r) => { const a = geo.by[r]; return [id, [a.reduce((s, i) => s + cells[i].x, 0) / a.length, a.reduce((s, i) => s + cells[i].y, 0) / a.length]]; }));
  const COUNTRY = [['Russia', 420, -260], ['Belarus', -420, -520], ['Poland', -900, -340], ['Romania', -650, 330], ['Moldova', -395, 175], ['Black Sea', -60, 590], ['Sea of Azov', 215, 325], ['Lithuania', -700, -690], ['Bulgaria', -640, 640], ['Türkiye', -10, 860], ['Slovakia', -1010, 30], ['Hungary', -1060, 190], ['Georgia', 760, 790], ['Kazakhstan', 1010, -40]];

  let cv, cx, w = 0, h = 0, dpr = 1, k = .6, ox = 0, oy = 0, G = null, F = null, field = null, sel = null, hov = null, dirty = 0, onPick = null, onHover = null;
  const layers = { forces: true, supply: false, bases: true, forts: false };

  // Smooth control field per country, so the front is a curve and never follows a peaceful border
  const STEP = 8, R = 42;
  const build = () => {
    const out = {};
    for (const home of ['ua', 'ru']) {
      const list = cells.filter((c) => REGIONS[RID[c.r]].home === home), x0 = Math.min(...list.map((c) => c.x)) - 48, y0 = Math.min(...list.map((c) => c.y)) - 48;
      const nx = Math.ceil((Math.max(...list.map((c) => c.x)) + 48 - x0) / STEP) + 1, ny = Math.ceil((Math.max(...list.map((c) => c.y)) + 48 - y0) / STEP) + 1;
      const v = new Float32Array(nx * ny), n = new Float32Array(nx * ny);
      for (const c of list) for (let j = Math.max(0, Math.ceil((c.y - R - y0) / STEP)); j <= Math.min(ny - 1, (c.y + R - y0) / STEP); j++) for (let i = Math.max(0, Math.ceil((c.x - R - x0) / STEP)); i <= Math.min(nx - 1, (c.x + R - x0) / STEP); i++) { const d = (x0 + i * STEP - c.x) ** 2 + (y0 + j * STEP - c.y) ** 2, g = Math.exp(-d / 330); v[j * nx + i] += g * G.cells[c.i]; n[j * nx + i] += g; }
      const occ = new Path2D(), iso = new Path2D(), want = home === 'ua' ? -1 : 1;
      const val = (i, j) => (n[j * nx + i] > 1e-5 ? (v[j * nx + i] / n[j * nx + i]) * want : -1);
      for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
        const q = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]], a = q.map((p) => val(p[0], p[1])); if (a.every((x) => x <= 0)) continue;
        const pts = [], cut = [];
        for (let e = 0; e < 4; e++) { const f = (e + 1) % 4, P = q[e], Q = q[f]; if (a[e] > 0) pts.push([x0 + P[0] * STEP, y0 + P[1] * STEP]); if (a[e] > 0 !== a[f] > 0) { const t = a[e] / (a[e] - a[f]), z = [x0 + (P[0] + (Q[0] - P[0]) * t) * STEP, y0 + (P[1] + (Q[1] - P[1]) * t) * STEP]; pts.push(z); cut.push(z); } }
        pts.forEach((p, m) => (m ? occ.lineTo(p[0], p[1]) : occ.moveTo(p[0], p[1]))); occ.closePath();
        for (let m = 0; m + 1 < cut.length; m += 2) { iso.moveTo(cut[m][0], cut[m][1]); iso.lineTo(cut[m + 1][0], cut[m + 1][1]); }
      }
      out[home] = { occ, iso };
    }
    return out;
  };
  let hatch = {};
  const mkHatch = (col) => { const c = document.createElement('canvas'); c.width = c.height = 8 * dpr; const x = c.getContext('2d'); x.scale(dpr, dpr); x.strokeStyle = col; x.lineWidth = 1.1; x.beginPath(); for (const o of [-8, 0, 8]) { x.moveTo(o, 8); x.lineTo(o + 8, 0); } x.stroke(); return cx.createPattern(c, 'repeat'); };

  const S = (x, y) => [x * k + ox, y * k + oy];
  const text = (t, x, y, font, col, halo = 3, align = 'center') => { cx.font = font; cx.textAlign = align; cx.textBaseline = 'middle'; if (halo) { cx.lineWidth = halo; cx.strokeStyle = 'rgba(246,247,242,.88)'; cx.lineJoin = 'round'; cx.strokeText(t, x, y); } cx.fillStyle = col; cx.fillText(t, x, y); };
  const FF = 'Overpass, "Segoe UI", Arial, sans-serif';

  const counter = (x, y, s, val, main, est) => {
    const t = (est ? '~' : '') + Math.round(val), fs = main ? 13 : 12; cx.font = `700 ${fs}px ${FF}`;
    const W = 25 + cx.measureText(t).width, H = main ? 26 : 22, col = SIDES[s].color;
    cx.fillStyle = 'rgba(19,36,46,.32)'; cx.fillRect(x - W / 2 + 2.5, y - H / 2 + 3, W, H);
    cx.fillStyle = col; cx.fillRect(x - W / 2, y - H / 2, W, H); cx.strokeStyle = '#fff'; cx.lineWidth = main ? 2 : 1.2; cx.strokeRect(x - W / 2, y - H / 2, W, H);
    const b = x - W / 2 + 4; cx.lineWidth = 1.2; cx.strokeRect(b, y - 5, 12, 10); cx.beginPath(); cx.moveTo(b, y - 5); cx.lineTo(b + 12, y + 5); cx.moveTo(b + 12, y - 5); cx.lineTo(b, y + 5); cx.stroke();
    text(t, b + 16, y + 1, cx.font, '#fff', 0, 'left');
  };
  const arrow = (x1, y1, x2, y2, col, wd) => {
    const a = Math.atan2(y2 - y1, x2 - x1), L = Math.hypot(x2 - x1, y2 - y1), hd = wd * 2.1; cx.save(); cx.translate(x1, y1); cx.rotate(a);
    cx.beginPath(); cx.moveTo(0, -wd * .75); cx.quadraticCurveTo(L * .5, -wd * .35, L - hd, -wd * .5); cx.lineTo(L - hd, -wd * 1.25); cx.lineTo(L, 0); cx.lineTo(L - hd, wd * 1.25); cx.lineTo(L - hd, wd * .5); cx.quadraticCurveTo(L * .5, wd * .35, 0, wd * .75); cx.closePath();
    cx.fillStyle = col; cx.globalAlpha = .9; cx.fill(); cx.globalAlpha = 1; cx.strokeStyle = '#fff'; cx.lineWidth = 1.4; cx.stroke(); cx.restore();
  };

  const draw = () => {
    dirty = 0; if (!cx || !w) return;
    cx.setTransform(dpr, 0, 0, dpr, 0, 0); cx.fillStyle = C.sea; cx.fillRect(0, 0, w, h);
    const T = () => cx.setTransform(dpr * k, 0, 0, dpr * k, dpr * ox, dpr * oy), U = () => cx.setTransform(dpr, 0, 0, dpr, 0, 0);
    T(); cx.lineJoin = 'round';
    const all = [...LAND, BACK, HOME.ua, HOME.ru];
    cx.strokeStyle = C.shelf; cx.lineWidth = 26; for (const p of all) cx.stroke(p);
    cx.fillStyle = C.land; for (const p of LAND) cx.fill(p); cx.strokeStyle = '#a9ada0'; cx.lineWidth = 1.2 / k; for (const p of LAND) cx.stroke(p);
    cx.fillStyle = C.back; cx.fill(BACK); cx.strokeStyle = '#dccabd'; cx.lineWidth = .8 / k; cx.stroke(BACK);
    cx.fillStyle = C.ru; cx.fill(HOME.ru); cx.fillStyle = C.ua; cx.fill(HOME.ua);
    if (G) for (const home of ['ua', 'ru']) {
      T(); cx.save(); cx.clip(HOME[home]); cx.fillStyle = home === 'ua' ? C.ruOcc : C.uaOcc; cx.fill(field[home].occ); cx.clip(field[home].occ); U(); cx.fillStyle = hatch[home]; cx.fillRect(0, 0, w, h); cx.restore();
    }
    if (G && layers.supply && F) { T(); const d = F.dist[G.side], o = G.side === 'ua' ? 1 : -1; for (const c of cells) if (G.cells[c.i] === o) { const v = Math.max(0, Math.min(1, 1.1 - d[c.i] / 75)); cx.fillStyle = `rgba(${Math.round(150 - 137 * v)},${Math.round(60 + 60 * v)},${Math.round(20 + 90 * v)},${.62 - .42 * v})`; cx.beginPath(); cx.arc(c.x, c.y, 10.5, 0, 7); cx.fill(); } }
    T(); cx.strokeStyle = 'rgba(255,255,255,.75)'; cx.lineWidth = 1.1 / k; for (const id of RID) cx.stroke(RP[id]);
    cx.strokeStyle = C.river; cx.lineCap = 'round'; for (const [p, n] of RIV) { cx.lineWidth = (n === 'Dnipro' ? 3.4 : 1.5) / Math.sqrt(k) * .9; cx.stroke(p); }
    // Railways, broken where infrastructure is poor
    if (layers.bases) for (const [a, b] of M.rail) { const A = M.cities[a], B = M.cities[b], bad = G && [A, B].some((c) => c.r && G.reg[c.r].infra < 45); cx.strokeStyle = bad ? 'rgba(168,85,27,.55)' : 'rgba(19,36,46,.42)'; cx.lineWidth = 1.5 / k; cx.setLineDash(bad ? [3 / k, 5 / k] : [7 / k, 2.5 / k]); cx.beginPath(); cx.moveTo(A.p[0], A.p[1]); cx.lineTo(B.p[0], B.p[1]); cx.stroke(); }
    cx.setLineDash([]);
    // National border
    cx.strokeStyle = 'rgba(19,36,46,.75)'; cx.lineWidth = 1.7 / k; cx.setLineDash([9 / k, 3 / k, 2 / k, 3 / k]);
    cx.save(); { const o = new Path2D(); o.rect(-4000, -4000, 8000, 8000); o.addPath(HOME.ua); cx.clip(o, 'evenodd'); cx.lineWidth = 3.4 / k; cx.stroke(HOME.ua); } cx.restore(); cx.setLineDash([]);
    if (hov && hov !== sel) { cx.fillStyle = 'rgba(255,255,255,.22)'; cx.fill(RP[hov]); }
    if (sel) { cx.strokeStyle = '#fff'; cx.lineWidth = 6 / k; cx.stroke(RP[sel]); cx.strokeStyle = C.sel; cx.lineWidth = 3 / k; cx.stroke(RP[sel]); }
    if (G) for (const home of ['ua', 'ru']) { cx.save(); cx.clip(HOME[home]); cx.lineCap = 'round'; cx.strokeStyle = '#fff'; cx.lineWidth = 7 / k; cx.stroke(field[home].iso); cx.strokeStyle = INK; cx.lineWidth = 3.4 / k; cx.stroke(field[home].iso); cx.restore(); }
    U();
    // Names
    for (const [n, x, y] of COUNTRY) { const [a, b] = S(x, y); text(n, a, b, `italic 600 ${Math.min(24, 13 + 9 * k)}px ${FF}`, n.includes('Sea') ? '#3f7f9c' : 'rgba(19,36,46,.42)', 0); }
    const boxes = [];
    const clear = (x, y, W, H) => { if (boxes.some((b) => Math.abs(b[0] - x) < (b[2] + W) / 2 && Math.abs(b[1] - y) < (b[3] + H) / 2)) return false; boxes.push([x, y, W, H]); return true; };
    // Force counters and attack arrows
    if (G && F && layers.forces) {
      const list = [];
      for (const id in F.sec) {
        const x = F.sec[id];
        for (const s of ['ua', 'ru']) {
          const d = TW.foe(s), f = TW.front(G, s, id), mine = s === G.side, atk = f.st >= 3 && x.len[s] && !G.talks.cease; if (!(x.len.ua && x.len.ru) && !atk && !(TW.front(G, d, id).st >= 3 && x.len[d])) continue;
          const avg = (a) => a.reduce((p, [i]) => [p[0] + cells[i].x / a.length, p[1] + cells[i].y / a.length], [0, 0]);
          let own = x.len[d] ? avg(x.T[d]) : null, en = x.len[s] ? avg(x.T[s]) : null;
          if (!own) { const nb = x.T[s].flatMap(([i]) => cells[i].nb.map((n) => n[0]).filter((j) => G.cells[j] === (s === 'ua' ? 1 : -1))); own = nb.length ? avg(nb.map((i) => [i])) : [en[0], en[1] - 30]; } if (!en) en = [own[0] + (s === 'ua' ? 20 : -20), own[1]];
          const p = S(own[0], own[1]), q = S(en[0], en[1]); let dx = p[0] - q[0], dy = p[1] - q[1]; const L = Math.hypot(dx, dy) || 1; dx /= L; dy /= L;
          const val = F.P[s][atk ? 'att' : 'def'] * F[s][id] * 10; list.push({ id, s, f, atk, mine, x: p[0] + dx * 22, y: p[1] + dy * 22, dx, dy, val: mine ? val : TW.intel(G, id + s, val) });
        }
      }
      for (const c of list) if (c.atk) arrow(c.x, c.y, c.x - c.dx * (c.f.st === 4 ? 78 : 60), c.y - c.dy * (c.f.st === 4 ? 78 : 60), SIDES[c.s].color, c.f.st === 4 ? 9 : 6);
      for (const c of list) { let t = 0; while (!clear(c.x, c.y, 54, 27) && t++ < 6) { c.x += c.dx * 12 + (t % 2 ? 5 : -5); c.y += c.dy * 12 + 4; } counter(c.x, c.y, c.s, c.val, c.f.p === 4, !c.mine); }
    }
    for (const c of M.cities) {
      if (c.s < 3 && k < .55 || c.s < 2 && k < .95) continue; const [x, y] = S(c.p[0], c.p[1]); if (x < -60 || y < -30 || x > w + 60 || y > h + 30) continue;
      cx.beginPath(); cx.arc(x, y, c.s + 1.6, 0, 7); cx.fillStyle = '#fff'; cx.fill(); cx.lineWidth = 1.8; cx.strokeStyle = INK; cx.stroke();
      const fs = [0, 12, 13, 14.5][c.s]; cx.font = `${c.s > 2 ? 800 : 600} ${fs}px ${FF}`; const tw = cx.measureText(c.n).width;
      if (clear(x + 9 + tw / 2, y - 1, tw, fs)) text(c.n, x + 8, y, cx.font, INK, 3.5, 'left'); else if (clear(x - 9 - tw / 2, y - 1, tw, fs)) text(c.n, x - 8, y, cx.font, INK, 3.5, 'right');
      if (layers.bases && c.b && k > .8 && clear(x - 10 + (c.b.length - 1) * 7.5, y + 15, c.b.length * 15, 13)) [...c.b].forEach((b, i) => { const bx = x - 10 + i * 15, by = y + 15; cx.fillStyle = INK; cx.beginPath(); cx.roundRect(bx - 6.5, by - 6.5, 13, 13, 3); cx.fill(); cx.strokeStyle = cx.fillStyle = '#fff'; cx.lineWidth = 1.5; cx.beginPath(); if (b === 'a') { cx.moveTo(bx, by - 4); cx.lineTo(bx, by + 4); cx.moveTo(bx - 4, by + 1); cx.lineTo(bx, by - 1.5); cx.lineTo(bx + 4, by + 1); } else if (b === 'n') { cx.moveTo(bx, by - 4); cx.lineTo(bx, by + 4); cx.moveTo(bx - 4, by + 1); cx.quadraticCurveTo(bx, by + 6, bx + 4, by + 1); cx.moveTo(bx - 2, by - 2); cx.lineTo(bx + 2, by - 2); } else if (b === 'd') { cx.rect(bx - 3.5, by - 2.5, 7, 6); cx.moveTo(bx - 3.5, by + .5); cx.lineTo(bx + 3.5, by + .5); } else { cx.moveTo(bx - 4, by + 3.5); cx.lineTo(bx - 4, by - 1); cx.lineTo(bx, by + 1); cx.lineTo(bx, by - 1); cx.lineTo(bx + 4, by + 1); cx.lineTo(bx + 4, by + 3.5); cx.closePath(); } cx.stroke(); });
    }
    if (k > .62) for (const id of RID) { const [x, y] = S(...MID[id]), n = REGIONS[id].name; cx.font = `600 12.5px ${FF}`; if (clear(x, y, cx.measureText(n).width + 6, 14)) text(n, x, y, cx.font, 'rgba(19,36,46,.62)', 0); }
    if (G && layers.forts && F) for (const id in F.sec) { const v = G.reg[id].fort[G.side], e = TW.intel(G, 'f' + id, G.reg[id].fort[TW.foe(G.side)]), [x, y] = S(MID[id][0], MID[id][1] + 26 / k); cx.font = `700 13px ${FF}`; const t = 'Yours ' + Math.round(v) + '  Enemy ~' + Math.round(e), W = cx.measureText(t).width + 12; cx.fillStyle = INK; cx.fillRect(x - W / 2, y - 10, W, 20); text(t, x, y + 1, cx.font, '#fff', 0); }
  };
  const paint = () => { if (!dirty) dirty = requestAnimationFrame(draw); };
  const limit = () => { k = Math.max(.28, Math.min(4, k)); ox = Math.max(w * .5 - 1000 * k, Math.min(w * .5 + 1000 * k, ox)); oy = Math.max(h * .5 - 750 * k, Math.min(h * .5 + 750 * k, oy)); };
  const zoom = (f, x = w / 2, y = h / 2) => { const o = k; k = Math.max(.28, Math.min(4, k * f)); ox = x - ((x - ox) * k) / o; oy = y - ((y - oy) * k) / o; limit(); paint(); };
  const hit = (px, py) => { const x = (px - ox) / k, y = (py - oy) / k; return RID.find((id) => geo.inside(x, y, M.regions[id])) || null; };

  TW.Map = {
    layers, zoom, paint,
    init(canvas, pick, hover) {
      cv = canvas; cx = cv.getContext('2d'); onPick = pick; onHover = hover;
      const size = () => { const b = cv.getBoundingClientRect(); if (!b.width || !b.height) return; const first = !w, mx = w ? (w / 2 - ox) / k : 0, my = w ? (h / 2 - oy) / k : 0; w = b.width; h = b.height; dpr = Math.min(2, devicePixelRatio || 1); cv.width = w * dpr; cv.height = h * dpr; hatch = { ua: mkHatch('rgba(160,30,15,.34)'), ru: mkHatch('rgba(20,60,140,.4)') }; if (first) this.home(); else { ox = w / 2 - mx * k; oy = h / 2 - my * k; } limit(); draw(); };
      new ResizeObserver(size).observe(cv); size(); if (document.fonts) document.fonts.ready.then(paint);
      const pts = new Map(); let moved = 0, gap = 0;
      const at = (e) => { const b = cv.getBoundingClientRect(); return [e.clientX - b.left, e.clientY - b.top]; };
      cv.addEventListener('pointerdown', (e) => { cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, at(e)); if (pts.size === 1) moved = 0; gap = 0; });
      cv.addEventListener('pointermove', (e) => {
        const p = at(e), q = pts.get(e.pointerId);
        if (!q) { const r = hit(...p); if (r !== hov) { hov = r; cv.style.cursor = r ? 'pointer' : 'grab'; paint(); } onHover(r, p); return; }
        pts.set(e.pointerId, p); moved += Math.abs(p[0] - q[0]) + Math.abs(p[1] - q[1]);
        if (pts.size === 2) { const [a, b] = [...pts.values()], g = Math.hypot(a[0] - b[0], a[1] - b[1]); if (gap) zoom(g / gap, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2); gap = g; }
        else if (moved > 5) { ox += p[0] - q[0]; oy += p[1] - q[1]; limit(); paint(); onHover(null); }
      });
      const up = (e) => { if (pts.delete(e.pointerId) && e.type === 'pointerup' && moved <= 5 && !pts.size) onPick(hit(...at(e))); gap = 0; };
      cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up); cv.addEventListener('pointerleave', () => { hov = null; onHover(null); paint(); });
      cv.addEventListener('wheel', (e) => { e.preventDefault(); zoom(Math.exp(-e.deltaY * .0014), ...at(e)); }, { passive: false });
    },
    home() { k = Math.min(w / 1420, h / 1000); if (w < 620) { k = Math.max(k, h / 1050); ox = w / 2 - 130 * k; } else ox = w / 2 - 20 * k; oy = h / 2 - 30 * k; limit(); paint(); },
    focus(id) { const m = MID[id]; k = Math.max(k, .95); ox = w / 2 - m[0] * k; oy = h / 2 - m[1] * k; limit(); paint(); },
    set(g, f) { G = g; F = f; field = g && build(); paint(); }, select(id) { sel = id; paint(); },
  };
}
