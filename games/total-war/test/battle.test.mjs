import test from 'node:test';
import assert from 'node:assert/strict';
import { TW, sound } from './helpers.mjs';

const F = TW.field, dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
const town = (n) => { const t = TW.places.towns.find((q) => q[0] === n); return [t[1], t[2]]; };
const ring = ([x, y], r) => Array.from({ length: 24 }, (_, i) => [x + Math.cos(i / 24 * 6.283) * r, y + Math.sin(i / 24 * 6.283) * r]);
const game = (o = {}) => TW.newGame({ side: 'ua', start: 'j26', seed: 3, ...o });
const near = (G, s, p, n) => G.units.filter((u) => u.s === s && u.k !== 'terr').sort((a, b) => dist([a.x, a.y], p) - dist([b.x, b.y], p)).slice(0, n);
const mine = (G, p, r) => F.list.filter((q) => dist([F.X(q), F.Y(q)], p) < r && G.ctl[q] > 0).length;
const days = (G, n) => { for (let i = 0; i < n * 8; i++) TW.tick(G); };

test('brigades start on their own side of the line', () => { for (const start in TW.STARTS) { const G = game({ start }); for (const u of G.units) { const p = F.at(u.x, u.y); assert.ok(F.reg[p] < 0 || G.ctl[p] * (u.s === 'ua' ? 1 : -1) > 0, start + ' ' + TW.unitName(u)); } sound(G, start); } });
test('a massed assault on a drawn zone takes ground there', () => {
  const G = game(), c = town('Tokmak'), us = near(G, 'ua', c, 16), a = mine(G, c, 45); assert.ok(TW.addTask(G, 'ua', 'zone', ring(c, 45), us, 'assault')); days(G, 12); assert.ok(mine(G, c, 45) > a + 8, 'gained ' + (mine(G, c, 45) - a)); assert.ok(us.reduce((x, u) => x + u.cas, 0) > 1);
});
test('defending brigades do not advance', () => { const G = game(); G.sides.ru.opCool = 1e9; for (const u of G.units) { u.auto = 0; u.st = 'defend'; u.task = 0; } G.tasks = []; const h = G.hold.join(); for (let i = 0; i < 40; i++) { for (const u of G.units) u.auto = 0; TW.tick(G); } assert.equal(G.hold.join(), h); });
test('a march ends where it was sent, and only on held ground', () => {
  const G = game(), u = near(G, 'ua', town('Dnipro'), 1)[0], to = [town('Poltava')[0], town('Poltava')[1]]; assert.equal(TW.march(G, [u], ...town('Luhansk')), 0); assert.equal(u.way, null); assert.equal(TW.march(G, [u], ...to), 1); days(G, 9); assert.ok(dist([u.x, u.y], to) < 8, 'still ' + dist([u.x, u.y], to)); assert.equal(u.auto, 0);
});
test('a front line is covered along its length', () => { const G = game(), us = near(G, 'ua', town('Orikhiv'), 5), P = [[60, 160], [100, 165], [150, 150], [190, 135]]; TW.addTask(G, 'ua', 'line', P, us); days(G, 5); const xs = us.map((u) => u.x); assert.ok(Math.max(...xs) - Math.min(...xs) > 70); assert.ok(us.every((u) => u.st === 'defend' && u.task)); });
test('stances, clearing and handing back to staff', () => {
  const G = game(), us = G.units.filter((u) => u.s === 'ua').slice(0, 4); TW.addTask(G, 'ua', 'arrow', [[200, 60], [260, 80], [320, 90]], us); assert.ok(us.every((u) => u.st === 'attack' && u.task)); TW.setStance(G, us, 'last'); assert.ok(us.every((u) => u.st === 'last')); TW.clearTask(G, us); assert.equal(G.tasks.filter((t) => t.s === 'ua').length, 0); TW.staff(G, us); assert.ok(us.every((u) => u.auto && u.st === 'defend'));
});
test('a ceasefire freezes the line', () => { const G = game(); days(G, 3); G.talks.cease = 5; const h = G.hold.join(), c = G.sides.ua.cas; days(G, 6); assert.equal(G.hold.join(), h); assert.ok(G.sides.ua.cas - c < .5); });
test('raising and disbanding brigades keeps the books straight', () => { const G = game(), S = G.sides.ua; S.acct = 1e4; S.reserve = 50; const n = G.units.length; assert.equal(TW.act(G, 'ua', 'raise', { k: 'inf' }), ''); assert.equal(G.units.length, n + 1); assert.equal(TW.act(G, 'ua', 'disband', { k: 'inf' }), ''); assert.equal(G.units.length, n); sound(G, 'after'); });
test('a very large army still gets free brigade numbers', () => { const G = game(); for (let i = 0; i < 400; i++) TW.spawn(G, 'ru', 'inf'); const L = G.units.filter((u) => u.s === 'ru' && u.k === 'inf').map((u) => u.no); assert.ok(L.length > 400); assert.equal(new Set(L).size, L.length); });
