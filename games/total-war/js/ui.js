// Interface: start screen, panels, dialogs, saving. All game rules live in engine.js.
{
  const { REGIONS, EQ, BRIG, TECH, COUNTRIES, SIDES, EVENTS, clamp, foe, intel } = TW;
  const $ = (q) => document.querySelector(q);
  const esc = (s) => String(s).replace(/[&<>"']/g, (c) => '&#' + c.charCodeAt(0) + ';');
  const n0 = (v) => Math.round(v).toLocaleString('en-US').replace('-', '−'), n1 = (v) => (Math.round(v * 10) / 10).toFixed(1).replace('-', '−');
  const men = (k) => (k >= 1000 ? (k / 1000).toFixed(2) + 'M' : k >= 10 ? n0(k) + 'k' : n0(k * 1000));
  const usd = (m) => (m < 0 ? '−' : '') + '$' + (Math.abs(m) >= 1e6 ? (Math.abs(m) / 1e6).toFixed(2) + 'T' : Math.abs(m) >= 1000 ? (Math.abs(m) / 1000).toFixed(1) + 'B' : Math.round(Math.abs(m)) + 'M');
  const sgn = (v, f = n1) => (v > 0 ? '+' : '') + f(v);
  const wks = (n) => n + (n === 1 ? ' week' : ' weeks');
  const KEY = 'total-war-save';

  let G = null, F = null, view = 'war', region = null, filter = 'all', shopCat = 'all', country = null, draft = null, last = '';
  const me = () => G.sides[G.side], en = () => G.sides[foe(G.side)];

  // ---------- Pictures ----------
  const PIC = {
    tanks: '<path d="M4 27h50l-5 8H10z"/><path d="M12 20h32l7 6H6z"/><path d="M20 12h17l5 8H17z"/><path d="M38 14h23v3H40z"/>', afv: '<path d="M5 17h43l9 9-3 7H8l-5-7z"/><path d="M24 10h13l3 7H21z"/><path d="M38 12h15v2.4H39z"/><circle cx="14" cy="34" r="4.5"/><circle cx="27" cy="34" r="4.5"/><circle cx="40" cy="34" r="4.5"/>',
    arty: '<path d="M22 22 58 5l2 4-34 20z"/><path d="M14 20h14v11H14z"/><path d="M2 36 18 26l2 4L5 39z"/><circle cx="24" cy="33" r="6"/>', ad: '<path d="M4 28h46l4 6H4z"/><path d="M12 26 34 4l5 5-20 18z"/><path d="M22 27 42 10l5 5-15 13z"/><circle cx="13" cy="36" r="4"/><circle cx="28" cy="36" r="4"/><circle cx="44" cy="36" r="4"/>',
    air: '<path d="M60 21 44 17 30 3h-6l7 14-14 1-7-7H5l5 10-5 10h5l7-7 14 1-7 14h6l14-14z"/>', drones: '<path d="M22 17h20v9H22z"/><path d="M8 10 24 18M56 10 40 18M8 34 24 25M56 34 40 25" stroke="currentColor" stroke-width="3"/><ellipse cx="8" cy="9" rx="8" ry="2.4"/><ellipse cx="56" cy="9" rx="8" ry="2.4"/><ellipse cx="8" cy="35" rx="8" ry="2.4"/><ellipse cx="56" cy="35" rx="8" ry="2.4"/>',
    missiles: '<path d="M10 17h38l12 5-12 5H10z"/><path d="M26 17 18 7h8l12 10zM26 27l-8 10h8l12-10z"/><path d="M10 17 4 10h6l6 7zM10 27l-6 7h6l6-7z"/>', shells: '<path d="M10 36V20q0-9 5-15 5 6 5 15v16zM27 36V20q0-9 5-15 5 6 5 15v16zM44 36V20q0-9 5-15 5 6 5 15v16z"/>', naval: '<path d="M3 25h58l-8 11H11z"/><path d="M18 16h22l3 9H16z"/><path d="M27 5h4v11h-4z"/><path d="M42 20h12v2H42z"/>',
  };
  const pic = (c) => `<svg class="pic" viewBox="0 0 64 42" fill="currentColor" aria-hidden="true">${PIC[c]}</svg>`;
  const ico = (d) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true"><path d="${d}"/></svg>`;
  const NAV = [
    ['war', 'War', 'M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14'], ['forces', 'Forces', 'M4 6h16v12H4zM4 6l16 12M20 6L4 18'], ['shop', 'Equipment|Arms', 'M3 16h18l-2 4H5zM6 12h11l3 4H4zM9 8h6l2 4H8zM15 9h7'],
    ['tech', 'Research', 'M9 3h6M10 3v6l-5 10h14L14 9V3M8 14h8'], ['eco', 'Economy', 'M4 20V10M10 20V4M16 20v-8M21 20H3'], ['dip', 'Diplomacy|Abroad', 'M12 3a9 9 0 100 18 9 9 0 000-18M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18'], ['log', 'Timeline', 'M12 3a9 9 0 100 18 9 9 0 000-18M12 7v5l4 2'],
  ];

  // ---------- Small building blocks ----------
  const bar = (v, max = 100, cls = '') => `<i class="bar ${cls}"><b style="width:${clamp((v / max) * 100)}%"></b></i>`;
  const meter = (n, v, note, bad) => `<div class="meter"><span>${n}</span><strong>${v < 0 ? '−' : ''}${n0(Math.abs(v))}</strong>${bar(v, 100, bad ? 'bad' : '')}<small>${note || ''}</small></div>`;
  const btn = (a, t, cls = '', dis = '') => `<button data-a="${a}" class="${cls}" ${dis ? `disabled title="${esc(dis)}"` : ''}>${t}</button>`;
  const slider = (k, n, v, lo, hi, st, show, note) => `<label class="slide" for="r-${k}"><span>${n}</span><output id="o-${k}">${show(v)}</output><input id="r-${k}" type="range" data-set="${k}" min="${lo}" max="${hi}" step="${st}" value="${v}"><small>${note}</small></label>`;
  const pct = (v) => n1(+v) + '%';
  const seg = (name, items, on, label) => `<div class="seg" role="group" aria-label="${label}">${items.map((t, i) => `<button data-a="${name}:${i}" aria-pressed="${on === i}">${t}</button>`).join('')}</div>`;
  const deleg = (k, n) => `<label class="check" for="d-${k}"><input type="checkbox" id="d-${k}" data-del="${k}" ${me().deleg[k] ? 'checked' : ''}><span>${n}</span></label>`;

  // Line charts: two sides, one axis, crosshair on hover
  let charts = [];
  const chart = (t, get, fmt, o = {}) => { charts.push({ get, fmt, ...o }); return `<figure class="chart"><figcaption>${t}</figcaption><div data-chart="${charts.length - 1}"></div></figure>`; };
  const drawCharts = () => document.querySelectorAll('[data-chart]').forEach((el) => {
    const c = charts[+el.dataset.chart]; if (!c) return; const W = el.clientWidth || 380, H = 132, R = 62, B = 20, h = G.hist, S = c.one ? [['', c.color || '#13242e']] : ['ua', 'ru'].map((s) => [s, SIDES[s].color]);
    const vals = S.map(([s]) => h.map((r) => c.get(r, s))), flat = vals.flat(); let lo = c.min ?? Math.min(...flat), hi = c.max ?? Math.max(...flat); if (hi - lo < 1e-6) { hi += 1; lo -= c.min === undefined ? 1 : 0; } const pad = c.max === undefined ? (hi - lo) * .08 : 0; hi += pad; if (c.min === undefined) lo -= pad;
    const X = (i) => 2 + (h.length < 2 ? 0 : (i / (h.length - 1)) * (W - R - 4)), Y = (v) => 6 + (1 - (v - lo) / (hi - lo)) * (H - B - 10);
    let ends = S.map(([s, col], i) => ({ y: Y(vals[i].at(-1)), v: vals[i].at(-1), col, s })); if (ends.length === 2 && Math.abs(ends[0].y - ends[1].y) < 28) { const m = clamp((ends[0].y + ends[1].y) / 2, 20, H - B - 16), up = ends[0].y <= ends[1].y ? 0 : 1; ends[up].ly = m - 14; ends[1 - up].ly = m + 14; }
    el.innerHTML = `<svg width="${W}" height="${H}" role="img" aria-label="${esc(ends.map((e) => (e.s ? SIDES[e.s].name + ' ' : '') + c.fmt(e.v)).join(', '))}">${[lo, (lo + hi) / 2, hi].map((v) => `<line x1="0" x2="${W - R}" y1="${Y(v)}" y2="${Y(v)}" stroke="#dcdfd3"/>`).join('')}${vals.map((a, i) => `<path d="M${a.map((v, j) => X(j).toFixed(1) + ' ' + Y(v).toFixed(1)).join('L')}" fill="none" stroke="${S[i][1]}" stroke-width="2" stroke-linejoin="round"/>`).join('')}${ends.map((e) => `<circle cx="${X(h.length - 1)}" cy="${e.y}" r="4" fill="${e.col}" stroke="#f7f8f3" stroke-width="2"/><text x="${W - R + 9}" y="${(e.ly ?? e.y) + (e.s ? -1 : 4)}" class="cv">${c.fmt(e.v)}</text>${e.s ? `<text x="${W - R + 9}" y="${(e.ly ?? e.y) + 11}" class="cn">${SIDES[e.s].name}</text>` : ''}`).join('')}<text x="0" y="${H - 4}" class="cn">${TW.dateStr(h[0].d)}</text><text x="${W - R}" y="${H - 4}" class="cn" text-anchor="end">${h.length > 1 ? TW.dateStr(h.at(-1).d) : ''}</text><line class="cross" y1="4" y2="${H - B}" stroke="#13242e" visibility="hidden"/></svg><div class="ctip" hidden></div>`;
    const sv = el.firstChild, cr = sv.querySelector('.cross'), tip = el.lastChild;
    sv.onpointermove = (e) => { const x = e.clientX - sv.getBoundingClientRect().left, i = clamp(Math.round(((x - 2) / (W - R - 4)) * (h.length - 1)), 0, h.length - 1); cr.setAttribute('x1', X(i)); cr.setAttribute('x2', X(i)); cr.setAttribute('visibility', 'visible'); tip.hidden = false; tip.innerHTML = `${TW.dateStr(h[i].d)}${S.map(([s, col], j) => `<br><i style="background:${col}"></i>${s ? SIDES[s].name + ' ' : ''}<b>${c.fmt(vals[j][i])}</b>`).join('')}`; tip.style.left = clamp(X(i) + 10, 0, W - 150) + 'px'; };
    sv.onpointerleave = () => { cr.setAttribute('visibility', 'hidden'); tip.hidden = true; };
  });

  // Effects in plain words
  const FX = { support: 'public support', morale: 'morale', stability: 'stability', standing: 'world standing', pc: 'political capital', energy: 'energy', fuel: 'fuel', food: 'food', log: 'logistics', infl: 'inflation', sanc: 'sanctions on you', exh: 'war weariness', esc: 'escalation', sea: 'sea corridor', trust: 'trust in talks', res: 'research', west: 'Western opinion of Ukraine' };
  const fxText = (fx, pre = '') => Object.entries(fx).flatMap(([k, v]) => {
    if (k === 'foe') return fxText(v, 'enemy '); if (k === 'tre') return [`${sgn(v, usd)} ${pre}treasury`]; if (k === 'gdp') return [`${sgn(v)}% ${pre}GDP`]; if (k === 'oil') return [`${sgn(v * 100, n0)}% oil price`]; if (k === 'xp') return [`+${Math.round(v * 100)}% troop quality`];
    if (k === 'reserve') return [`${sgn(v, n0)}k ${pre}reserves`]; if (k === 'active') return [`${sgn(v, n0)}k ${pre}troops`]; if (k === 'op') return Object.entries(v).map(([c, x]) => `${sgn(x, n0)} ${COUNTRIES[c].n}`);
    if (k === 'eq') return Object.entries(v).map(([c, x]) => `${sgn(x, n0)}${c === 'shells' || c === 'drones' ? 'k' : ''} ${EQ[c].n.toLowerCase()}`); if (k === 'eqp') return Object.entries(v).map(([c, x]) => `${sgn(x * 100, n0)}% ${pre}${EQ[c].n.toLowerCase()}`);
    return FX[k] ? [`${sgn(v, Number.isInteger(v) ? n0 : n1)} ${pre}${FX[k]}`] : [];
  });

  // ---------- Header, navigation ----------
  const drawTop = () => {
    const S = me(), b = S.bud, st = (n, v, sub, bad) => `<div class="st ${bad ? 'low' : ''}"><small>${n}</small><b>${v}</b><span>${sub}</span></div>`;
    $('#top').innerHTML = `<div class="who"><span class="flag">${SIDES[G.side].flag}</span><div><b>${TW.dateStr(G.date)}</b><small>Week ${G.week}, ${TW.season(G).n.toLowerCase()}</small></div></div>
    <div class="stats">${st('Treasury', usd(S.tre), sgn(b.net, usd) + ' a week', S.tre <= 0)}${st('Defence account', usd(S.acct), usd(b.defence * -1) + ' a week', S.arrears)}${st('Troops', men(S.active), 'of ' + men(TW.menNeeded(S)) + ' needed', TW.manning(S) < .85)}${st('Support', n0(S.support), S.supTarget > S.support + 2 ? 'rising' : S.supTarget < S.support - 2 ? 'falling' : 'steady', S.support < 40)}${st('Morale', n0(S.morale), S.morale > 62 ? 'high' : S.morale > 42 ? 'holding' : 'poor', S.morale < 40)}${st('Stability', n0(S.stability), S.stability > 50 ? 'secure' : S.stability > 28 ? 'uneasy' : 'in danger', S.stability < 30)}${st('Political capital', n0(S.pc), 'to spend', false)}${st('Escalation', n0(G.world.esc), G.world.esc > 75 ? 'dangerous' : G.world.esc > 55 ? 'tense' : 'contained', G.world.esc > 75)}</div>
    <div class="go">${btn('next:1', 'Next week', 'cta')}${btn('next:4', '4 weeks')}${btn('menu', 'Menu')}</div>`;
    $('#nav').innerHTML = NAV.map(([id, n, d]) => `<button data-a="view:${id}" aria-current="${view === id}">${ico(d)}${n.includes('|') ? `<span class="wide-only">${n.split('|')[0]}</span><span class="narrow-only">${n.split('|')[1]}</span>` : `<span>${n}</span>`}</button>`).join('');
  };
  const drawTools = () => { const L = TW.Map.layers; $('#tools').innerHTML = `<div class="layers">${[['forces', 'Forces'], ['bases', 'Bases and rail'], ['supply', 'Supply'], ['forts', 'Defences']].map(([k, n]) => `<button data-a="layer:${k}" aria-pressed="${L[k]}">${n}</button>`).join('')}</div><div class="zoom"><button data-a="zoom:1.35" aria-label="Zoom in">+</button><button data-a="zoom:0.74" aria-label="Zoom out">−</button><button data-a="home" aria-label="Show the whole map">${ico('M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5')}</button></div>`; };

  // ---------- War ----------
  const chance = (o) => (o > 1.8 ? ['Breakthrough likely', 'good'] : o > 1.25 ? ['Good chance to advance', 'good'] : o > 1 ? ['Slow, costly gains', 'mid'] : o > .75 ? ['Likely to stall', 'bad'] : ['Likely to fail', 'bad']);
  const warView = () => {
    if (region) return regionView(region);
    const S = me(), held = TW.heldShare(G) * 100, r = G.report, ids = Object.keys(F.sec).filter((id) => { const x = F.sec[id]; return (x.len.ua && x.len.ru) || TW.front(G, 'ua', id).st >= 3 || TW.front(G, 'ru', id).st >= 3; }).sort((a, b) => F[G.side][b] - F[G.side][a]);
    const adv = []; const say = (c, t, v) => c && adv.push([t, v]);
    say(S.arrears, 'The defence account cannot cover pay. Raise the defence share or move money from the treasury.', 'eco'); say(TW.ammo(S) < .5, 'Shells are running short. Artillery is firing at reduced rates.', 'shop'); say(TW.manning(S) < .88, 'Units are under strength. Change recruitment, or disband some formations.', 'forces'); say(S.reserve > 40 && TW.manning(S) > .95, men(S.reserve) + ' trained reserves are waiting. Raise new formations.', 'forces'); say(!S.res.id, 'No research project is running.', 'tech');
    say(S.energy < 50, 'The power grid is failing. Industry is slowing down.', 'eco'); say(S.fuel < 28, 'Fuel is low. Offensives will lose force.', 'eco'); say(S.food < 25, 'Food stocks are low. Cut exports or build reserves.', 'eco'); say(S.acct > S.dbud.inn * 1.2 && S.acct > 600, usd(S.acct) + ' sits unspent in the defence account.', 'shop'); say(b2(S) , 'The budget is losing money every week.', 'eco'); say(G.world.esc > 72, 'Escalation is close to the point of no return. Avoid attacks on Russian territory and talk to mediators.', 'dip'); say(S.pc > 45, 'You have political capital to use abroad.', 'dip');
    return `<h1>War overview</h1>
    <div class="split" role="img" aria-label="Control of Ukraine's recognised territory"><b class="ua" style="width:${held}%">${n1(held)}%</b><b class="ru" style="width:${100 - held}%">${100 - held > 9 ? n1(100 - held) + '%' : ''}</b></div>
    <p class="cap">Control of Ukraine’s internationally recognised territory. Change since the start: ${sgn((TW.heldShare(G) - G.held0) * 100)} points for Ukraine.</p>
    ${G.talks.cease ? `<p class="note">Ceasefire in force for ${wks(G.talks.cease)}. ${btn('breach', 'End it now', 'small')}</p>` : ''}
    <h2>Staff briefing</h2><ul class="brief">${(adv.length ? adv.slice(0, 5) : [['No urgent problems. Look for an opening, or build for the long term.', 'forces']]).map(([t, v]) => `<li><button data-a="view:${v}">${t}</button></li>`).join('')}</ul>
    <h2>Sectors</h2>${deleg('fronts', 'Let staff set front priorities')}
    <div class="sectors">${ids.map((id) => { const f = TW.front(G, G.side, id), e = TW.front(G, foe(G.side), id), o = F.sec[id].len[G.side] ? TW.odds(G, F, G.side, id) : 0, gain = r && r.gain[id] ? r.gain[id] * (G.side === 'ua' ? 1 : -1) : 0; return `<button data-a="region:${id}"><b>${REGIONS[id].name}</b><span>${TW.POSTURE[f.st].n}, ${TW.PRI[f.p].toLowerCase()}${e.st >= 3 ? '. <em>Enemy attacking</em>' : ''}</span><span class="num">${gain ? sgn(gain > 0 ? TW.km2(gain) : -TW.km2(-gain), n0) + ' km²' : 'No change'}</span>${o ? `<span class="num ${chance(o)[1]}">${o.toFixed(1)} : 1</span>` : '<span class="num"></span>'}</button>`; }).join('')}</div><p class="cap">The ratio is your expected attack strength against theirs. Tap a region here or on the map to give orders.</p>
    <h2>Balance of forces</h2>${balance()}
    ${r && r.strikes.length ? `<h2>Strikes this week</h2><ul class="plain">${r.strikes.map((x) => `<li>${SIDES[x.s].name} sent ${n0(x.n)} long-range weapons at ${TW.TARGETS[x.t].n.toLowerCase()}. ${x.stop}% were stopped.</li>`).join('')}</ul>` : ''}
    <h2>The war so far</h2>${chart('Ukrainian control, % of territory', (q) => q.held, (v) => n1(v) + '%', { one: 1, color: SIDES.ua.color })}${chart('Total casualties, estimated', (q, s) => q[s].cas, men, { min: 0 })}${chart('Troops at the front', (q, s) => q[s].act, men, { min: 0 })}
    <details><summary>Show as a table</summary><div class="scroll"><table><thead><tr><th>Week</th><th>Control</th><th>UA casualties</th><th>RU casualties</th><th>UA troops</th><th>RU troops</th></tr></thead><tbody>${G.hist.filter((_, i, a) => i % Math.ceil(a.length / 14) === 0 || i === a.length - 1).map((q) => `<tr><td>${q.w}</td><td>${n1(q.held)}%</td><td>${men(q.ua.cas)}</td><td>${men(q.ru.cas)}</td><td>${men(q.ua.act)}</td><td>${men(q.ru.act)}</td></tr>`).join('')}</tbody></table></div></details>`;
  };
  const b2 = (S) => S.bud.net < -S.gdp / 52 * .05;
  const balance = () => {
    const S = me(), E = en(), rows = [['Troops', S.active, intel(G, 'act', E.active), men], ['Brigades', Object.values(S.brig).reduce((a, x) => a + x, 0), intel(G, 'brig', Object.values(E.brig).reduce((a, x) => a + x, 0)), n0], ...['tanks', 'afv', 'arty', 'ad', 'air', 'drones', 'missiles', 'shells', 'naval'].map((c) => [EQ[c].n, S.eq[c].n, intel(G, c, E.eq[c].n), (v) => n0(v) + (c === 'drones' || c === 'shells' ? 'k' : '')]), ['Casualties', S.cas, intel(G, 'cas', E.cas), men], ['of them killed', S.dead, intel(G, 'dead', E.dead), men]];
    return `<table class="bal"><thead><tr><th></th><th>${SIDES[G.side].name}</th><th>${SIDES[foe(G.side)].name}, est.</th></tr></thead><tbody>${rows.map(([n, a, b, f]) => { const t = a + b || 1; return `<tr><td>${n}</td><td>${f(a)}</td><td>${f(b)}</td></tr><tr class="duo" aria-hidden="true"><td colspan="3"><i><b class="${G.side}" style="width:${(a / t) * 100}%"></b><b class="${foe(G.side)}" style="width:${(b / t) * 100}%"></b></i></td></tr>`; }).join('')}</tbody></table>`;
  };
  const regionView = (id) => {
    const R = REGIONS[id], g = G.reg[id], s = G.side, d = foe(s), x = F.sec[id], share = TW.share(G, id, s) * 100, f = TW.front(G, s, id), e = TW.front(G, d, id), S = me();
    const local = Object.entries(TW.LOCAL).map(([k, p]) => { const run = S.projects.find((q) => q.id === k && q.r === id), full = (k === 'depot' && g.depot[s] >= 3) || (k === 'shield' && g.shield >= 3) || (k === 'infra' && g.infra > 91) || (k === 'fort' && g.fort[s] > 99); return `<div class="row"><div><b>${p.n}</b><small>${p.d}, ${wks(p.wk)}</small></div>${run ? `<span class="tag">${wks(run.wk)} left</span>` : btn(`local:${k}`, usd(p.cost), 'small', share < 5 ? 'You do not hold this region.' : full ? 'Nothing left to improve.' : S.tre < p.cost ? 'The treasury cannot cover this.' : '')}</div>`; }).join('');
    let orders = '<p>No enemy forces are close to this region. It supports the war through its people, farms and factories.</p>';
    if (x) {
      const o = x.len[s] ? TW.odds(G, F, s, id) : 0, inc = x.len[d] ? intel(G, 'o' + id, TW.odds(G, F, d, id)) : 0;
      orders = `<h2>Orders</h2><div class="post">${TW.POSTURE.map((p, i) => `<button data-a="post:${i}" aria-pressed="${f.st === i}" ${i >= 3 && !x.len[s] ? 'disabled' : ''}><b>${p.n}</b><small>${p.d}</small></button>`).join('')}</div>
      <h3>Priority for troops and supplies</h3>${seg('pri', TW.PRI, f.p, 'Priority')}<p class="cap">${n0(F[s][id] * 100)}% of your strength is here. Raising one sector thins the others.</p>
      <div class="odds">${o ? `<div class="${chance(o)[1]}"><small>Your attack</small><b>${o.toFixed(1)} : 1</b><span>${chance(o)[0]}</span></div>` : ''}${inc ? `<div class="${inc > 1.25 ? 'bad' : inc > .9 ? 'mid' : 'good'}"><small>Their attack, est.</small><b>${inc.toFixed(1)} : 1</b><span>${inc > 1.25 ? 'The line is in danger' : inc > .9 ? 'Pressure is building' : 'The line should hold'}</span></div>` : ''}</div>
      ${R.home === 'ru' && s === 'ua' ? '<p class="note">Operations on Russian territory raise escalation and worry your partners.</p>' : ''}`;
    }
    return `<div class="head">${btn('back', 'All sectors', 'small')}<h1>${R.name}</h1></div>
    <div class="split"><b class="${s}" style="width:${share}%">${share > 12 ? n0(share) + '% yours' : ''}</b><b class="${d}" style="width:${100 - share}%">${share < 88 ? n0(100 - share) + '% theirs' : ''}</b></div>
    <dl class="facts"><div><dt>People before the war</dt><dd>${R.pop}M</dd></div><div><dt>Infrastructure</dt><dd>${n0(g.infra)}</dd></div><div><dt>Your defences</dt><dd>${n0(g.fort[s])}</dd></div>${x ? `<div><dt>Enemy defences, est.</dt><dd>${n0(intel(G, 'f' + id, g.fort[d]))}</dd></div><div><dt>Your supply</dt><dd>${n0(x.sup[s] * 100)}%</dd></div><div><dt>Enemy posture</dt><dd>${intel(G, 'p' + id, 1) > .93 ? TW.POSTURE[e.st].n : 'Unclear'}</dd></div>` : ''}<div><dt>Terrain</dt><dd>${R.ter > 1.15 ? 'Favours defence' : R.ter < 1 ? 'Open' : 'Mixed'}</dd></div><div><dt>Depots</dt><dd>${g.depot[s]} of 3</dd></div></dl>
    ${orders}<h2>Build here</h2>${local}
    <h2>At the negotiating table</h2>${seg('stance', ['Open to discussion', 'Non-negotiable'], g.stance === 'firm' ? 1 : 0, 'Negotiating stance')}<p class="cap">Declaring a contested region non-negotiable raises support at home, but slows talks. Breaking that promise in a treaty costs you dearly.</p>`;
  };

  // ---------- Forces ----------
  const forcesView = () => {
    const S = me(), tr = S.train.reduce((a, t) => a + t.n, 0);
    return `<h1>Armed forces</h1>
    <dl class="facts big"><div><dt>At the front</dt><dd>${men(S.active)}</dd></div><div><dt>Trained reserve</dt><dd>${men(S.reserve)}</dd></div><div><dt>In training or hospital</dt><dd>${men(tr)}</dd></div><div><dt>Recruits a week</dt><dd>${n1(S.intake || 0)}k</dd></div></dl>
    ${meter('Manning', TW.manning(S) * 100, 'Troops present against what your formations need')}${meter('Equipment readiness', S.ready * 100, 'Depends on the maintenance budget and logistics')}${meter('Troop quality', S.xp * 70, 'Raised by training, lowered by rushed recruits')}${meter('Supply at the front', clamp((S.supply || .8) * 100), 'Falls with distance from your rear and damaged railways')}${meter('War weariness', S.exh, 'Grows with losses and time, and weighs on everything', 1)}
    <h2>Formations</h2>${deleg('forces', 'Let staff handle recruitment and formations')}<p class="cap">Raising a formation takes trained reserves and money from the defence account (${usd(S.acct)}).</p>
    ${Object.entries(BRIG).map(([k, b]) => `<div class="row brig"><div><b>${b.n}</b><small>${b.d} ${n1(b.men)}k troops${Object.entries(b.need).map(([c, v]) => ', ' + (c === 'drones' ? n0(v * 1000) + ' drones' : v + ' ' + EQ[c].n.toLowerCase())).join('')}.</small></div><strong>${n0(S.brig[k])}</strong><div class="pair">${btn('disband:' + k, 'Disband', 'small')}${btn('raise:' + k, 'Raise ' + usd(b.cost), 'small', S.reserve < b.men ? 'Not enough trained reserves.' : S.acct < b.cost ? 'Not enough money in the defence account.' : '')}</div></div>`).join('')}
    <h2>Recruitment policy</h2><div class="post">${TW.MOB.map((m, i) => `<button data-a="mob:${i}" aria-pressed="${S.mob === i}"><b>${m.n}</b><small>Up to ${m[G.side]}k a week. ${m.sup ? 'Lowers support and the workforce.' : 'No political cost.'}</small></button>`).join('')}</div><p class="cap">Each step costs 8 political capital.</p>
    <h3>Training length</h3>${seg('train', TW.TRAIN.map((t) => t.n), S.trainLen, 'Training length')}
    <h2>Long-range strikes</h2>${deleg('strikes', 'Let staff choose targets')}<div class="post">${Object.entries(TW.TARGETS).map(([k, t]) => `<button data-a="target:${k}" aria-pressed="${S.strike.t === k}"><b>${t.n}</b><small>${t.d}</small></button>`).join('')}</div><h3>Intensity</h3>${seg('inten', ['Low', 'Medium', 'High'], S.strike.i - 1, 'Intensity')}<p class="cap">${n0(S.eq.missiles.n)} long-range weapons in stock.</p>`;
  };

  // ---------- Equipment ----------
  const shopView = () => {
    const S = me(), cats = Object.keys(EQ), need = (c) => (c === 'shells' ? TW.shellNeed(S) * 5 : TW.eqNeeded(S, c)), list = TW.CONTRACTS[G.side].filter((c) => shopCat === 'all' || c.c === shopCat);
    const tot = Object.values(S.lines).reduce((a, x) => a + x, 0) || 1;
    return `<h1>Equipment</h1><p class="lead"><b>${usd(S.acct)}</b> in the defence account. ${btn('fund:' + (G.side === 'ua' ? 200 : 1500), 'Add ' + usd(G.side === 'ua' ? 200 : 1500) + ' from the treasury', 'small')}</p>
    <h2>Stocks and production</h2>${deleg('production', 'Let staff run production and buying')}<p class="cap">Give a line more points to move factory capacity towards it.</p>
    <div class="stocks">${cats.map((c) => { const nd = need(c), v = S.eq[c].n; return `<div class="stock">${pic(c)}<div><b>${EQ[c].n}</b><span class="num">${n0(v)}${c === 'shells' || c === 'drones' ? 'k' : ''}${nd > 0 ? ` <small>of ${n0(nd)}${c === 'shells' || c === 'drones' ? 'k' : ''} needed</small>` : ''}</span>${nd > 0 ? bar(v, nd, v < nd * .75 ? 'bad' : '') : ''}<small>+${n1((S.dbud.lines * S.lines[c]) / tot / EQ[c].cost * (1 + TW.mod(S, 'prod')) * (c === 'shells' ? 1 + TW.mod(S, 'shellp') : 1) * (G.side === 'ru' ? 1.12 : 1))} a week, quality ${Math.round(S.eq[c].q * 100)}, lost ${n0(S.lost[c] || 0)}</small></div><div class="step">${btn('line:' + c + ':-1', '−', 'small')}<b title="${Math.round((S.lines[c] / tot) * 100)}% of capacity">${S.lines[c]}</b>${btn('line:' + c + ':1', '+', 'small')}</div></div>`; }).join('')}</div>
    <h2>Contracts</h2><div class="chips"><button data-a="cat:all" aria-pressed="${shopCat === 'all'}">All</button>${cats.map((c) => `<button data-a="cat:${c}" aria-pressed="${shopCat === c}">${EQ[c].n}</button>`).join('')}</div>
    ${list.map((c) => { const lack = c.need && S.op[c.need[0]] < c.need[1], left = c.lim ? c.lim - (S.sold[c.id] || 0) : 1; return `<div class="row deal">${pic(c.c)}<div><b>${c.n}</b><small>${c.d}</small><small>${c.q}${EQ[c.c].u === 'thousand' ? 'k' : ''} ${EQ[c.c].n.toLowerCase()}, ${c.wk} weeks, quality ${Math.round(c.ql * 100)}${c.lim ? `, ${left} batches left` : ''}</small>${lack ? `<small class="warn">Needs ${COUNTRIES[c.need[0]].n} at ${c.need[1]}, now ${n0(S.op[c.need[0]])}</small>` : ''}</div>${btn('buy:' + c.id, usd(c.cost), 'small', lack ? 'Your relations are not good enough.' : left < 1 ? 'The storage sites are empty.' : S.acct < c.cost ? 'Not enough money in the defence account.' : '')}</div>`; }).join('')}
    ${S.orders.length ? `<h2>On order</h2>${S.orders.map((o) => `<div class="prog"><span>${o.n}</span><small>${wks(o.wk)}</small>${bar(o.w0 - o.wk, o.w0)}</div>`).join('')}` : ''}`;
  };

  // ---------- Research ----------
  const techView = () => {
    const S = me(), cur = TECH.find((t) => t.id === S.res.id), rate = 3 + S.rnd * .34;
    return `<h1>Research</h1>${cur ? `<div class="now"><b>${cur.n}</b><small>${n0(S.res.pts)} of ${cur.cost} points, about ${wks(Math.max(1, Math.ceil((cur.cost - S.res.pts) / rate)))} left</small>${bar(S.res.pts, cur.cost)}</div>` : '<p class="note">Choose a project to start.</p>'}
    ${slider('rnd', 'Research budget', S.rnd, 0, 40, 1, (v) => usd(v * (G.side === 'ua' ? 1 : 3.2)) + ' a week', 'Paid from the defence account. Changing projects loses half the progress.')}${deleg('research', 'Let staff choose projects')}
    ${Object.entries(TW.BRANCH).map(([b, n]) => `<h2>${n}</h2><div class="tree">${TECH.filter((t) => t.b === b).map((t) => { const done = S.tech[t.id], can = TW.canResearch(S, t); return `<button data-a="research:${t.id}" class="${done ? 'done' : ''}" aria-pressed="${S.res.id === t.id}" ${done || !can ? 'disabled' : ''}><b>${t.n}</b><small>${t.d}</small><small>${done ? 'In service' : can ? t.cost + ' points' : 'Needs the step before'}</small></button>`; }).join('')}</div>`).join('')}`;
  };

  // ---------- Economy ----------
  const ecoView = () => {
    const S = me(), b = TW.budget(G, G.side), d = S.dbud, f = TW.gdpFactors(G, G.side), big = Math.max(...Object.entries(b).filter(([k]) => k !== 'rate' && k !== 'net').map(([, v]) => Math.abs(v)));
    const NM = { tax: 'Taxes', energy: 'Energy exports', food: 'Food exports', aid: 'Foreign funding', civil: 'Civil services', defence: 'Defence', interest: 'Debt interest' };
    const debt = S.debt / S.gdp;
    return `<h1>Economy</h1><dl class="facts big"><div><dt>GDP, yearly</dt><dd>${usd(S.gdp)}</dd></div><div><dt>Debt</dt><dd>${n0(debt * 100)}% of GDP</dd></div><div><dt>Inflation</dt><dd>${pct(S.infl)}</dd></div><div><dt>Sanctions on you</dt><dd>${n0(S.sanc)}</dd></div></dl>
    ${deleg('economy', 'Let staff manage the budget and projects')}
    <h2>Budget, per week</h2><div class="flow">${Object.entries(NM).filter(([k]) => Math.abs(b[k]) > .5).map(([k, n]) => `<div><span>${n}</span><i><b class="${b[k] > 0 ? 'in' : 'out'}" style="width:${(Math.abs(b[k]) / big) * 100}%"></b></i><strong>${sgn(b[k], usd)}</strong></div>`).join('')}<div class="sum"><span>Balance</span><i></i><strong class="${b.net < 0 ? 'bad' : ''}">${sgn(b.net, usd)}</strong></div></div>
    <p class="cap">When the treasury is empty the state borrows at ${n1(b.rate * 100)}%. Past the lenders’ limit it prints money, and prices rise.</p>
    ${slider('tax', 'Taxes', S.tax, 24, 50, .5, pct, 'Above 36% people object and growth slows.')}${slider('def', 'Defence share of GDP', S.def, 2, 45, .5, pct, `Pays for troops (${usd(d.pay)}), upkeep (${usd(d.maint)}), research (${usd(d.research)}) and factories (${usd(d.lines)}). Total ${usd(d.pay + d.maint + d.research + d.lines)} a week.`)}${slider('civ', 'Civil services', S.civ, 60, 120, 1, (v) => v + '%', 'Pensions, health and schools. Cuts wear down support.')}${slider('maint', 'Equipment maintenance', S.maint, 50, 120, 5, (v) => v + '%', 'Below 100% more vehicles stand broken.')}${slider('foodExp', 'Food exports', S.foodExp, 0, 100, 5, (v) => v + '%', 'Earns money and drains reserves. The harvest runs from July to September.')}
    <h2>Resources</h2>${meter('Energy', S.energy, 'Power grid capacity')}${meter('Fuel', S.fuel, sgn(S.fuelNet || 0) + ' a week')}${meter('Food', S.food, sgn(S.foodNet || 0) + ' a week')}${meter('Logistics', S.log, 'Trucks, trains and warehouses')}${meter('Black Sea corridor', G.world.sea, G.side === 'ua' ? 'Open lanes carry your exports' : 'A closed sea hurts Ukrainian exports most')}
    <p class="cap">Oil price: ${n0(G.world.oil * 100)}% of normal. Arms industry capacity: ${usd(S.ind)} a week. World standing: ${n0(S.standing)}.</p>
    <h2>What shapes your GDP</h2><div class="flow fac">${Object.entries(f).map(([k, v]) => `<div><span>${k}</span><i><b class="${v >= .995 ? 'in' : 'out'}" style="width:${clamp(Math.abs(v - 1) * 250, 1)}%"></b></i><strong>${sgn((v - 1) * 100)}%</strong></div>`).join('')}</div>
    <h2>National projects</h2>${Object.entries(TW.PROJECTS).map(([k, p]) => { const c = p.cost[G.side] || p.cost, run = S.projects.find((q) => q.id === k); return `<div class="row"><div><b>${p.n}</b><small>${p.d}, ${wks(p.wk)}</small></div>${run ? `<span class="tag">${wks(run.wk)} left</span>` : btn('project:' + k, usd(c), 'small', S.tre < c ? 'The treasury cannot cover this.' : '')}</div>`; }).join('')}
    <h2>Over time</h2>${chart('GDP, start = 100', (q, s) => (q[s].gdp / G.hist[0][s].gdp) * 100, n0)}${chart('Inflation, %', (q, s) => q[s].infl, (v) => n1(v) + '%', { min: 0 })}${chart('Public support', (q, s) => q[s].sup, n0, { min: 0, max: 100 })}`;
  };

  // ---------- Diplomacy ----------
  const blank = () => ({ terr: Object.fromEntries(TW.contested(G).map((id) => [id, REGIONS[id].home === 'ru' ? 'ru' : 'line'])), status: 'open', relief: 'part', rep: 0 });
  const dipView = () => {
    const S = me(), t = G.talks, D = (draft = draft || blank()); for (const id of TW.contested(G)) D.terr[id] ??= 'line'; const J = TW.judge(G, foe(G.side), D), guess = intel(G, 'deal', 1), sc = J.score + (guess - 1) * 60, own = TW.judge(G, G.side, D).score, br = TW.broken(G, D);
    const read = sc > 6 ? ['They would probably sign', 'good'] : sc > -14 ? ['Close. Small changes could do it', 'mid'] : sc > -45 ? ['Far apart', 'bad'] : ['They would walk out', 'bad'];
    const top = Object.entries(J.parts).sort((a, b) => a[1] - b[1])[0];
    const sel = (id, k, v, o) => `<select id="${id}" data-deal="${k}">${o.map(([a, n]) => `<option value="${a}" ${v == a ? 'selected' : ''}>${n}</option>`).join('')}</select>`;
    return `<h1>Diplomacy</h1><p class="lead"><b>${n0(S.pc)}</b> political capital. ${btn('speech', 'Address the nation, 10', 'small', S.pc < 10 ? 'Not enough political capital.' : S.cool.speech > G.week ? 'Wait a few weeks.' : '')}</p>${deleg('diplomacy', 'Let staff handle requests abroad')}
    <h2>Countries</h2><div class="lands">${Object.values(COUNTRIES).map((c) => { const open = country === c.id; return `<div class="land"><button data-a="country:${c.id}" aria-expanded="${open}"><span>${c.f}</span><b>${c.n}</b>${bar(S.op[c.id], 100, S.op[c.id] < 40 ? 'bad' : '')}<strong>${n0(S.op[c.id])}</strong></button>${open ? `<div class="acts">${S.pacts.includes(c.id) ? '<span class="tag">Security agreement</span>' : ''}${S.trades.includes(c.id) ? '<span class="tag">Trade agreement</span>' : ''}${S.embargo.includes(c.id) ? '<span class="tag">Under your sanctions</span>' : ''}${S.aid.filter((a) => a.c === c.id).map((a) => `<span class="tag">${a.k === 'arms' ? 'Weapons' : usd(a.v) + ' a week'}, ${wks(a.w)} left</span>`).join('')}<small>Opinion of ${SIDES[foe(G.side)].name}: ${n0(en().op[c.id])}</small>${Object.entries(TW.DIPLO).map(([a, x]) => { const p = TW.diploOdds(G, G.side, a, c.id); if (p === null) return ''; const wait = (S.cool[a + c.id] || 0) - G.week; return `<button data-a="diplo:${a}:${c.id}" ${wait > 0 || S.pc < x.pc ? 'disabled' : ''}><b>${x.n}</b><small>${x.d}</small><span>${wait > 0 ? 'In ' + wks(wait) : x.pc + ' capital, ' + Math.round(p * 100) + '% chance'}</span></button>`; }).join('')}</div>` : ''}</div>`; }).join('')}</div>
    <h2>Peace talks</h2>${meter('Trust between the sides', t.trust, 'Mediators, exchanges and restraint raise it')}
    <div class="row"><div><b>Propose a ceasefire</b><small>Twelve weeks without fighting. Both armies recover.</small></div>${btn('cease', 'Propose', 'small', t.cease ? 'Already in force.' : t.cool > G.week ? 'They will meet again in ' + wks(t.cool - G.week) + '.' : '')}</div>
    <h3>Draft a treaty</h3><div class="chips">${btn('terms:line', 'Freeze the line')}${btn('terms:swap', 'Swap territory')}${btn('terms:full', G.side === 'ua' ? 'Full withdrawal' : 'Everything we hold')}</div>
    <div class="deal-terr">${TW.contested(G).map((id) => `<label for="t-${id}"><span>${REGIONS[id].name}<small>${n0(TW.share(G, id, 'ua') * 100)}% Ukrainian-held${G.reg[id].stance === 'firm' ? ', non-negotiable' : ''}</small></span>${sel('t-' + id, 'terr.' + id, D.terr[id], [['ua', 'To Ukraine'], ['line', 'Split at the front'], ['ru', 'To Russia']])}</label>`).join('') || '<p>No territory is in dispute.</p>'}
    <label for="t-status"><span>Ukraine’s status</span>${sel('t-status', 'status', D.status, [['guard', 'Security guarantees'], ['open', 'Left open'], ['neutral', 'Neutrality']])}</label><label for="t-relief"><span>Sanctions on Russia</span>${sel('t-relief', 'relief', D.relief, [['none', 'Stay in place'], ['part', 'Partly lifted'], ['full', 'Lifted']])}</label><label for="t-rep"><span>Russian reparations</span>${sel('t-rep', 'rep', D.rep, [[0, 'None'], [50, '$50B'], [100, '$100B'], [200, '$200B']])}</label></div>
    <div class="odds one"><div class="${read[1]}"><small>Your diplomats’ reading</small><b>${read[0]}</b><span>Their main objection: ${top[0].toLowerCase()}.${own < -25 ? ' Your own public would see this as a defeat.' : ''}${br.length ? ' It breaks your promise on ' + br.map((id) => REGIONS[id].name).join(', ') + '.' : ''}</span></div></div>
    ${btn('propose', 'Present this treaty', 'cta wide', t.cool > G.week ? 'They will meet again in ' + wks(t.cool - G.week) + '.' : '')}${t.cool > G.week ? `<p class="cap">The other side will meet again in ${wks(t.cool - G.week)}.</p>` : '<p class="cap">If they accept, the war ends immediately on these terms.</p>'}`;
  };

  // ---------- Timeline ----------
  const KIND = { all: 'Everything', key: 'Turning points', war: 'Front', home: 'Home', world: 'World', eco: 'Economy', tech: 'Research' };
  const logView = () => { const L = G.log.filter((l) => filter === 'all' || l.k === filter).slice(-160).reverse(); let d = ''; return `<h1>Timeline</h1><div class="chips">${Object.entries(KIND).map(([k, n]) => `<button data-a="filter:${k}" aria-pressed="${filter === k}">${n}</button>`).join('')}</div><ol class="time">${L.map((l) => { const h = TW.dateStr(l.d), s = h !== d ? `<li class="day">${h}</li>` : ''; d = h; return s + `<li class="${l.k === 'key' ? 'key' : ''} ${l.s === 'ua' || l.s === 'ru' ? l.s : ''}"><b>${esc(l.t)}</b>${l.x ? `<span>${esc(l.x)}</span>` : ''}</li>`; }).join('') || '<li>Nothing here yet.</li>'}</ol>`; };

  const VIEWS = { war: warView, forces: forcesView, shop: shopView, tech: techView, eco: ecoView, dip: dipView, log: logView };
  const render = (keep = true) => {
    if (!G) return; F = TW.frontState(G); charts = []; const p = $('#panel'), y = p.scrollTop, id = view + (region || ''), foc = document.activeElement, fk = foc && (foc.id ? '#' + foc.id : foc.dataset && foc.dataset.a ? `[data-a="${foc.dataset.a}"]` : '');
    drawTop(); p.innerHTML = VIEWS[view](); p.scrollTop = keep && id === last ? y : 0; last = id; drawCharts(); TW.Map.set(G, F); if (fk && $(fk)) $(fk).focus({ preventScroll: true });
  };
  const show = (v) => { view = v; if (v !== 'war') region = null; TW.Map.select(region); render(false); };

  // ---------- Messages and dialogs ----------
  const toast = (t, x = '', cls = '') => { const e = document.createElement('div'); e.className = 'toast ' + cls; e.innerHTML = `<b>${esc(t)}</b>${x ? `<span>${esc(x)}</span>` : ''}`; const box = $('#toasts'); box.append(e); while (box.children.length > 4) box.firstChild.remove(); setTimeout(() => e.remove(), 6500); };
  const modal = (html, cls = '') => { const m = $('#modal'); m.hidden = false; m.innerHTML = `<div class="box ${cls}" role="dialog" aria-modal="true" tabindex="-1">${html}</div>`; m.firstChild.focus(); };
  const close = () => { $('#modal').hidden = true; $('#modal').innerHTML = ''; };
  const termsList = (D) => `<ul class="plain">${Object.entries(D.terr).map(([id, v]) => `<li>${REGIONS[id].name}: ${v === 'line' ? 'divided at the current front' : 'to ' + SIDES[v].name}</li>`).join('')}<li>${{ guard: 'Ukraine receives security guarantees', open: 'Ukraine’s status stays open', neutral: 'Ukraine becomes neutral' }[D.status]}</li><li>${{ none: 'Sanctions stay in place', part: 'Sanctions are partly lifted', full: 'Sanctions are lifted' }[D.relief]}</li>${D.rep ? `<li>Russia pays $${D.rep}B</li>` : ''}</ul>`;
  const pending = () => {
    if (G.over) return ending(); const p = G.pending[0]; if (!p) return close();
    if (p.kind === 'cease') return modal(`<h2>${SIDES[foe(G.side)].name} proposes a ceasefire</h2><p>Twelve weeks without fighting. Both armies would rest, train and rebuild their stocks. Whoever is winning gives up momentum.</p><div class="opts">${btn('offer:1', '<b>Accept the ceasefire</b>')}${btn('offer:0', '<b>Refuse</b><small>Trust falls</small>')}</div>`);
    if (p.kind === 'peace') return modal(`<h2>${SIDES[foe(G.side)].name} offers peace</h2><p>${SIDES[foe(G.side)].leader} has sent a draft treaty through mediators. Signing ends the war on these terms.</p>${termsList(p.D)}${TW.judge(G, G.side, p.D).score < -20 ? '<p class="note">Much of your public would call this a defeat.</p>' : ''}<div class="opts">${btn('offer:1', '<b>Sign the treaty</b>')}${btn('offer:2', '<b>Make a counter-proposal</b><small>Opens the treaty draft with their terms</small>')}${btn('offer:0', '<b>Reject it</b>')}</div>`);
    const e = EVENTS.find((x) => x.id === p.id);
    modal(`<small class="date">${TW.dateStr(G.date)}</small><h2>${e.t}</h2><p>${e.x}</p><div class="opts">${e.o.map((o, i) => btn('choose:' + i, `<b>${o.t}</b><small>${fxText(o.fx).join(', ')}</small>`)).join('')}</div>`);
  };
  const ending = () => { const o = G.over, S = me(); modal(`<small class="date">${TW.dateStr(G.date)}, week ${G.week}</small><h1>${o.t}</h1><p>${o.x}</p><div class="score"><strong>${o.score}</strong><span><b>${o.grade}</b><small>out of 100</small></span></div><div class="flow">${o.parts.map(([n, v]) => `<div><span>${n}</span><i><b class="in" style="width:${v}%"></b></i><strong>${n0(v)}</strong></div>`).join('')}</div>${o.D ? termsList(o.D) : ''}<p>${men(S.cas + en().cas)} soldiers on both sides were killed, wounded or captured. ${men(S.dead + en().dead)} of them died.</p><div class="opts two">${btn('close', '<b>Look at the map</b>')}${btn('newgame', '<b>Start a new war</b>')}</div>`, 'end'); };
  const menu = () => modal(`<h2>Menu</h2><p>The game saves in this browser after every week.</p><div class="opts">${G && G.over ? btn('result', '<b>Show the result</b>') : ''}${btn('help', '<b>How to play</b>')}${btn('copysave', '<b>Copy save code</b><small>Move your game to another device</small>')}${btn('loadsave', '<b>Load a save code</b>')}${btn('newgame', '<b>Start a new war</b><small>Your current game is replaced once the new one begins</small>')}${btn('close', '<b>Back to the game</b>')}</div>`);
  const help = () => modal(`<h2>How to play</h2><p>One turn is one week. Give orders, then press <b>Next week</b>. The enemy leadership plans at the same time, under the same rules.</p><ul class="plain"><li><b>Fronts.</b> Tap a region on the map. Choose a posture and a priority. Strength is limited, so a main effort in one sector weakens the rest.</li><li><b>Attacks</b> need a clear advantage in strength, supply, shells and season. Mud slows everything in spring and November.</li><li><b>Money</b> flows from the treasury to the defence account. Defence spending costs growth and support in the long run.</li><li><b>Partners</b> respond to opinion, standing and results. Political capital pays for every request.</li><li><b>Ending the war.</b> Win back or hold territory, outlast the enemy government, or agree on a treaty. If escalation reaches 100, everybody loses.</li><li><b>Staff</b> can run any area for you. Look for the checkbox on each page.</li></ul><p class="cap">Numbers for the enemy are estimates. Keys: N for next week, 1 to 7 for sections, Esc to close.</p><div class="opts">${btn('close', '<b>Take command</b>')}</div>`);

  // ---------- Start screen ----------
  const cfg = { side: 'ua', mode: 'hist', start: 'n22', diff: 'normal', alt: 'armed', sand: { me: { eq: 1, eco: 1, men: 1 }, foe: { eq: 1, eco: 1, men: 1 } } };
  const load = () => { try { const t = localStorage.getItem(KEY); return t ? check(JSON.parse(t)) : null; } catch { return null; } };
  const check = (g) => (g && g.v === 1 && SIDES[g.side] && g.sides && g.sides.ua && g.sides.ru && Array.isArray(g.cells) && g.cells.length === TW.geo.cells.length && Number.isFinite(g.week) ? g : null);
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(G)); } catch { /* storage unavailable: play on without saving */ } };
  const startView = () => {
    const old = load(), k = (g, v, n, d, extra = '') => `<button data-a="cfg:${g}:${v}" aria-pressed="${cfg[g] === v}"><b>${n}</b><small>${d}</small>${extra}</button>`, y = $('#start').scrollTop;
    const sand = (w, t) => `<fieldset><legend>${t}</legend>${[['eq', 'Equipment'], ['eco', 'Economy'], ['men', 'Manpower']].map(([a, n]) => `<label class="slide" for="s-${w}-${a}"><span>${n}</span><output>${Math.round(cfg.sand[w][a] * 100)}%</output><input type="range" id="s-${w}-${a}" data-sand="${w}.${a}" min=".5" max="2" step=".1" value="${cfg.sand[w][a]}"></label>`).join('')}</fieldset>`;
    const el = $('#start'); el.hidden = false; $('#app').inert = true;
    el.innerHTML = `<div class="sheet"><header><h1>Total War<span>Russia vs Ukraine</span></h1><p>Lead a country through a fictionalised war. Run its army, budget and alliances, and decide how it ends.</p>${old ? btn('resume', `Continue: ${SIDES[old.side].name}, week ${old.week}`, 'cta') : ''}</header>
    <div class="sides">${['ua', 'ru'].map((s) => `<button data-a="cfg:side:${s}" class="${s}" aria-pressed="${cfg.side === s}"><span class="flag">${SIDES[s].flag}</span><b>${SIDES[s].name}</b><p>${SIDES[s].pitch}</p><ul>${SIDES[s].pros.map((x) => `<li>+ ${x}</li>`).join('')}${SIDES[s].cons.map((x) => `<li>− ${x}</li>`).join('')}</ul></button>`).join('')}</div>
    <h2>Game mode</h2><div class="opt4">${Object.entries(TW.MODES).map(([v, m]) => k('mode', v, m.n, m.d)).join('')}</div>
    ${cfg.mode === 'alt' ? `<h2>What changes?</h2><div class="opt3">${Object.entries(TW.ALTS).map(([v, m]) => k('alt', v, m.n, m.d)).join('')}</div>` : ''}${cfg.mode === 'sandbox' ? `<h2>Starting conditions</h2><div class="sand">${sand('me', 'Your country')}${sand('foe', 'The enemy')}</div>` : ''}
    <h2>Starting point</h2><div class="opt3">${Object.entries(TW.STARTS).map(([v, m]) => k('start', v, m.n, m.d)).join('')}</div><h2>Difficulty</h2><div class="opt3">${Object.entries(TW.DIFF).map(([v, m]) => k('diff', v, m.n, m.d)).join('')}</div>
    <div class="launch">${btn('begin', 'Take command of ' + SIDES[cfg.side].name, 'cta')}<p>Leaders, statistics and events are invented for the game. The real war has cost many thousands of lives. This is a study of hard choices, not a prediction or a guide.</p></div></div>`;
    el.scrollTop = y;
  };
  const enter = (g, fresh) => { G = g; region = null; draft = null; view = 'war'; $('#start').hidden = true; $('#app').inert = false; TW.Map.select(null); render(false); TW.Map.home(); if (fresh) { save(); help(); } else if (G.pending.length || G.over) pending(); else close(); };

  // ---------- Turn ----------
  const next = (n) => {
    if (G.over) return ending(); if (G.pending.length) return pending(); const seen = [];
    for (let i = 0; i < n; i++) { TW.step(G); seen.push(...G.fresh); if (G.pending.length || G.over || G.fresh.some((l) => l.k === 'key')) break; }
    save(); render(); const rank = { key: 3, war: 2, world: 1, tech: 1, home: 1, eco: 1 }; seen.sort((a, b) => rank[b.k] - rank[a.k]).slice(0, n > 1 ? 4 : 3).reverse().forEach((l) => toast(l.t, l.x, l.k === 'key' ? 'key' : l.s === 'ua' || l.s === 'ru' ? l.s : ''));
    if (G.pending.length || G.over) pending();
  };
  const order = (a, x, ok) => { const e = TW.act(G, G.side, a, x); if (e) toast('Not possible', e, 'warn'); else if (ok) toast(ok); save(); render(); };
  const setFront = (o) => { const S = me(); S.front[region] = { ...TW.front(G, G.side, region), ...o }; if (S.deleg.fronts) { S.deleg.fronts = 0; toast('You have taken over the fronts', 'Staff will no longer change front orders.'); } save(); render(); };

  const A = {
    next: (n) => next(+n), view: (v) => show(v), menu, help, close, back() { region = null; TW.Map.select(null); render(false); }, region: (id) => { view = 'war'; region = id; TW.Map.select(id); TW.Map.focus(id); render(false); },
    layer(k) { TW.Map.layers[k] = !TW.Map.layers[k]; drawTools(); TW.Map.paint(); }, zoom: (f) => TW.Map.zoom(+f), home: () => TW.Map.home(),
    post: (i) => setFront({ st: +i }), pri: (i) => setFront({ p: +i }), stance(i) { G.reg[region].stance = +i ? 'firm' : 'open'; save(); render(); }, local: (k) => order('local', { id: k, r: region }, 'Work has started'),
    raise: (k) => order('raise', { k }), disband: (k) => order('disband', { k }), mob: (v) => order('mob', { v: +v }), train(i) { me().trainLen = +i; save(); render(); }, target(k) { me().strike.t = k; me().deleg.strikes = 0; save(); render(); }, inten(i) { me().strike.i = +i + 1; save(); render(); },
    line(c, d) { const L = me().lines; L[c] = clamp(L[c] + +d, 0, 6); me().deleg.production = 0; save(); render(); }, cat(c) { shopCat = c; render(); }, buy: (id) => order('buy', { id }, 'Contract signed'), fund: (v) => order('fund', { v: +v }),
    research: (id) => order('research', { id }), project: (id) => order('project', { id }, 'Project started'), speech: () => order('speech', {}, 'The nation is listening'),
    country(c) { country = country === c ? null : c; render(); }, diplo(act, c) { const m = G.log.length, e = TW.act(G, G.side, 'diplo', { act, c }); if (e) toast('Not possible', e, 'warn'); else G.log.slice(m).forEach((l) => toast(l.t, l.x)); save(); render(); },
    terms(k) { const D = blank(); for (const id in D.terr) if (k === 'full') D.terr[id] = REGIONS[id].home === 'ru' ? 'ru' : G.side === 'ua' ? 'ua' : TW.share(G, id, 'ru') > .3 ? 'ru' : 'line'; else if (k === 'swap') D.terr[id] = REGIONS[id].home === 'ru' ? 'ru' : TW.share(G, id, 'ua') > .5 ? 'ua' : id === 'crimea' || TW.share(G, id, 'ru') > .9 ? 'ru' : 'line'; if (k === 'full') Object.assign(D, G.side === 'ua' ? { status: 'guard', relief: 'none', rep: 100 } : { status: 'neutral', relief: 'full' }); draft = D; render(); },
    propose() { const r = TW.propose(G, G.side, draft); if (r.err) toast('Not possible', r.err, 'warn'); else if (r.no) { const w = Object.entries(r.no.parts).sort((a, b) => a[1] - b[1]).slice(0, 2).map((p) => p[0].toLowerCase()); modal(`<h2>They reject the treaty</h2><p>The other delegation objects most to: ${w.join(' and ')}. ${r.no.score > -18 ? 'They were close to accepting.' : 'The positions are far apart.'}</p><div class="opts">${btn('close', '<b>Return to your capital</b>')}</div>`); } save(); render(); if (r.ok) ending(); },
    cease() { const e = TW.cease(G, G.side); if (!e) toast('Ceasefire agreed', 'Twelve weeks without fighting.', 'key'); else toast(e === 'refused' ? 'Ceasefire refused' : 'Not possible', e === 'refused' ? 'They believe time is on their side.' : e, 'warn'); save(); render(); }, breach() { TW.breach(G, G.side); save(); render(); }, filter(k) { filter = k; render(false); },
    choose(i) { TW.choose(G, +i); save(); render(); pending(); },
    offer(v) { const p = G.pending.shift(), t = G.talks; if (p.kind === 'cease') { if (+v) { t.cease = 12; t.trust = clamp(t.trust + 8); G.world.esc = clamp(G.world.esc - 10); TW.log(G, 'key', 'Ceasefire', 'Guns fall silent along the front for twelve weeks.'); } else { t.trust = clamp(t.trust - 4); TW.log(G, 'world', 'You refused a ceasefire', '', G.side); } } else if (v === '1') TW.sign(G, p.D); else if (v === '2') { draft = structuredClone(p.D); view = 'dip'; region = null; t.cool = 0; t.trust = clamp(t.trust + 3); } else { t.trust = clamp(t.trust - 5); TW.log(G, 'world', 'You rejected a peace offer', '', G.side); } save(); render(v !== '2'); pending(); },
    result: ending, newgame() { close(); startView(); }, cfg(k, v) { cfg[k] = v; startView(); const f = $(`[data-a="cfg:${k}:${v}"]`); if (f) f.focus({ preventScroll: true }); }, begin: () => enter(TW.newGame({ ...cfg, seed: (Math.random() * 2 ** 31) | 0 }), 1), resume: () => enter(load()),
    async copysave() { try { await navigator.clipboard.writeText(JSON.stringify(G)); toast('Save code copied'); close(); } catch { modal(`<h2>Save code</h2><p>Copy this text.</p><textarea id="savebox" readonly>${esc(JSON.stringify(G))}</textarea><div class="opts">${btn('close', '<b>Done</b>')}</div>`); $('#savebox').select(); } },
    loadsave: () => modal(`<h2>Load a save code</h2><label for="savebox">Paste the code here</label><textarea id="savebox"></textarea><div class="opts">${btn('doload', '<b>Load</b>')}${btn('close', '<b>Cancel</b>')}</div>`),
    doload() { try { const g = check(JSON.parse($('#savebox').value)); if (!g) throw 0; TW.frontState(g); const c = structuredClone(g); c.auto = 1; TW.step(c); enter(g); save(); } catch { toast('That code does not work', 'Paste the whole text you copied.', 'warn'); } },
  };
  document.addEventListener('click', (e) => { const b = e.target.closest('[data-a]'); if (!b || b.disabled) return; const [a, ...x] = b.dataset.a.split(':'); A[a](...x); });
  const SHOW = { tax: pct, def: pct, civ: (v) => v + '%', maint: (v) => v + '%', foodExp: (v) => v + '%', rnd: (v) => usd(v * (G.side === 'ua' ? 1 : 3.2)) + ' a week' };
  document.addEventListener('input', (e) => { const t = e.target; if (t.dataset.set) $('#o-' + t.dataset.set).textContent = SHOW[t.dataset.set](t.value); if (t.dataset.sand) { const [w, a] = t.dataset.sand.split('.'); cfg.sand[w][a] = +t.value; t.previousElementSibling.textContent = Math.round(t.value * 100) + '%'; } });
  document.addEventListener('change', (e) => {
    const t = e.target, d = t.dataset;
    if (d.set) { me()[d.set] = +t.value; if (d.set !== 'rnd') me().deleg.economy = 0; TW.budget(G, G.side); save(); render(); }
    if (d.del) { me().deleg[d.del] = t.checked ? 1 : 0; if (t.checked) toast('Staff will take over from next week'); save(); render(); }
    if (d.deal) { if (d.deal.startsWith('terr.')) draft.terr[d.deal.slice(5)] = t.value; else draft[d.deal] = d.deal === 'rep' ? +t.value : t.value; render(); }
  });
  document.addEventListener('keydown', (e) => {
    const open = !$('#modal').hidden; if (open && e.key === 'Tab') { const f = [...$('#modal').querySelectorAll('button,textarea')], a = document.activeElement; if (e.shiftKey && (a === f[0] || !f.includes(a))) { e.preventDefault(); f.at(-1).focus(); } else if (!e.shiftKey && a === f.at(-1)) { e.preventDefault(); f[0].focus(); } }
    if (/INPUT|TEXTAREA|SELECT/.test(e.target.tagName) || !G || !$('#start').hidden || e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key === 'Escape') { if (open && (!G.pending.length || G.over)) close(); else if (!open && region) A.back(); } if (open) return;
    if (e.key === 'n' || e.key === 'N') next(1); if (NAV[+e.key - 1]) show(NAV[+e.key - 1][0]);
  });
  let rt; addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(drawCharts, 150); });
  TW.Map.init($('#map'), (id) => { if (!G) return; view = 'war'; region = id; TW.Map.select(id); render(false); }, (id, p) => {
    const t = $('#tip'); t.hidden = !id || !G; if (t.hidden) return; const x = F.sec[id], s = TW.share(G, id, 'ua') * 100;
    t.innerHTML = `<b>${REGIONS[id].name}</b>${s > 99.5 ? 'Held by Ukraine' : s < .5 ? 'Held by Russia' : `${n0(s)}% Ukraine, ${n0(100 - s)}% Russia`}${x ? `<br>${TW.POSTURE[TW.front(G, G.side, id).st].n}` : ''}`;
    const b = $('#stage').getBoundingClientRect(); t.style.left = Math.min(p[0] + 16, b.width - 190) + 'px'; t.style.top = Math.min(p[1] + 16, b.height - 80) + 'px';
  });
  drawTools();
  // The map behind the start screen shows a sample position
  { const g = TW.newGame({ side: 'ua', start: 'n22', seed: 4 }); TW.Map.set(g, TW.frontState(g)); }
  const boot = (d) => { let g = null; try { g = d && d.g ? check(JSON.parse(d.g)) : null; } catch { /* ignore */ } if (g) enter(g); else startView(); };
  const hot = globalThis.claude && globalThis.claude.hot; if (hot && hot.snapshot) hot.snapshot(() => (G ? { g: JSON.stringify(G) } : {})); if (hot && hot.ready) hot.ready(boot); else boot(hot && hot.data);
}
