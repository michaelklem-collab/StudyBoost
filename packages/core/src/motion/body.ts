import type { Equip } from './draw.ts';
import type { Skeleton } from './skeleton.ts';
import { add, cross, dot, len, lerp, mul, norm, rot, sub, type Frame, type V3 } from './vec.ts';

/** Muscle areas of the body mesh, in the order the mesh file stores them. */
export const PARTS = ['chest', 'delts', 'lats', 'upperback', 'traps', 'lowerback', 'biceps', 'triceps', 'forearms', 'abs', 'obliques', 'glutes', 'quads', 'hams', 'adductors', 'calves', 'neck'] as const;

export const BONES = 37;
const SIDE = 16;
const ARM = (50 * Math.PI) / 180;
/** Rest pose: arms out at fifty degrees, legs straight. The mesh in apps/web is built around the same numbers. */
const REST = (s: 1 | -1) => {
  const d: V3 = [0, -Math.cos(ARM), Math.sin(ARM) * s];
  const S: V3 = [0, 1.41, 0.18 * s];
  return { d, S, E: add(S, mul(d, 0.285)), W: add(S, mul(d, 0.535)), H: [0, 0.93, 0.095 * s] as V3, K: [0, 0.5, 0.095 * s] as V3, A: [0, 0.08, 0.095 * s] as V3 };
};

type Q = readonly [number, number, number, number];
const frame = (f: V3, u: V3): Frame => { const g = norm(sub(f, mul(u, dot(f, u)))); return { f: g, u, r: cross(g, u) }; };
/** The turn that takes one frame onto another, as a quaternion. */
const turn = (a: Frame, b: Frame): Q => {
  const m = (i: 0 | 1 | 2, j: 0 | 1 | 2) => b.f[i] * a.f[j] + b.u[i] * a.u[j] + b.r[i] * a.r[j];
  const [a00, a11, a22] = [m(0, 0), m(1, 1), m(2, 2)]; const t = a00 + a11 + a22;
  if (t > 0) { const s = Math.sqrt(t + 1) * 2; return [(m(2, 1) - m(1, 2)) / s, (m(0, 2) - m(2, 0)) / s, (m(1, 0) - m(0, 1)) / s, s / 4]; }
  if (a00 > a11 && a00 > a22) { const s = Math.sqrt(1 + a00 - a11 - a22) * 2; return [s / 4, (m(0, 1) + m(1, 0)) / s, (m(0, 2) + m(2, 0)) / s, (m(2, 1) - m(1, 2)) / s]; }
  if (a11 > a22) { const s = Math.sqrt(1 + a11 - a00 - a22) * 2; return [(m(0, 1) + m(1, 0)) / s, s / 4, (m(1, 2) + m(2, 1)) / s, (m(0, 2) - m(2, 0)) / s]; }
  const s = Math.sqrt(1 + a22 - a00 - a11) * 2; return [(m(0, 2) + m(2, 0)) / s, (m(1, 2) + m(2, 1)) / s, s / 4, (m(1, 0) - m(0, 1)) / s];
};
const half = (a: Q, b: Q, t = 0.5): Q => { const s = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3] < 0 ? -1 : 1; const q = a.map((x, i) => x * (1 - t) + b[i]! * t * s); const l = Math.hypot(...q) || 1; return [q[0]! / l, q[1]! / l, q[2]! / l, q[3]! / l]; };
const spin = (fr: Frame, axis: V3, deg: number): Frame => ({ f: rot(fr.f, axis, deg), u: rot(fr.u, axis, deg), r: rot(fr.r, axis, deg) });
/** Swing a frame so its long axis points a new way, without twisting it. */
const swing = (fr: Frame, from: V3, to: V3): Frame => { const ax = cross(from, to); const s = len(ax); if (s < 1e-5) return fr; const deg = (Math.atan2(s, dot(from, to)) * 180) / Math.PI; return spin(fr, mul(ax, 1 / s), deg); };
const angle = (a: V3, b: V3, axis: V3) => (Math.atan2(dot(cross(a, b), axis), dot(a, b)) * 180) / Math.PI;
const flat = (v: V3, axis: V3) => sub(v, mul(axis, dot(v, axis)));
const I: Frame = { f: [1, 0, 0], u: [0, 1, 0], r: [0, 0, 1] };

/** How a hand is held: the way the thumb points, or palm down on a surface, and how far the fingers close. */
interface Hold { thumb?: V3; palm?: V3; tips?: V3; curl: number }
const surfaces = (list: readonly Equip[]) => list.flatMap((q): [number, number, number][] => q.k === 'box' ? [[q.x - (q.d ?? 0.5) / 2 - 0.05, q.x + (q.d ?? 0.5) / 2 + 0.05, q.h]] : q.k === 'bench' && !q.angle ? [[q.x - (q.len ?? 1.15) - 0.05, q.x + (q.seat ?? 0) + 0.05, (q.y ?? 0.42) + 0.03]] : []);

function hold(k: Skeleton, i: 0 | 1, list: readonly Equip[], under: boolean): Hold {
  const s = i ? -1 : 1; const c = k.chest; const w = k.wrist[i]; const arm = norm(sub(w, k.elbow[i])); const across = (v: V3, sign = 1): Hold => ({ thumb: mul(v, sign), curl: 104 }); const inward = under ? s : -s;
  for (const q of list) {
    if ((q.k === 'barbell' && q.at !== 'hips') || q.k === 'smith') { const l = sub(k.wrist[0], k.wrist[1]); return across(q.k === 'barbell' && q.at !== 'back' && len(l) > 0.1 ? norm(l) : c.r, q.k === 'barbell' && q.at === 'front' ? s : inward); }
    if (q.k === 'dumbbells') { if ((q.only === 'R' && i) || (q.only === 'L' && !i)) continue; if (q.axis === 'f') return across(norm(cross(c.r, arm))); if (q.axis === 'u') return across(c.u); if (q.axis === 'arm') return { curl: 70 }; return across(norm(flat(c.r, arm)), inward); }
    if (q.k === 'goblet') return { palm: mul(c.r, -s), tips: norm(add(c.u, mul(c.f, 0.5))), curl: 26 };
    if (q.k === 'kettlebell') { if ((q.at === 'R' && i) || (q.at === 'L' && !i)) continue; return across(c.r, inward); }
    if (q.k === 'bar' && Math.abs(w[1] - q.y) < 0.24 && Math.abs(w[0] - (q.x ?? 0)) < 0.24) return across([0, 0, 1], inward);
    if (q.k === 'rails') return across([1, 0, 0]);
    if (q.k === 'handles') return across([0, 1, 0]);
    if (q.k === 'trapbar') return across([1, 0, 0]);
    if (q.k === 'sled') return across([0, 1, 0]);
    if (q.k === 'landmine' || q.k === 'erg' || q.k === 'bike' || q.k === 'treadmill' || (q.k === 'cable' && q.bar) || q.k === 'wheel') return q.k === 'treadmill' ? { curl: 55 } : across([0, 0, 1], inward);
    if (q.k === 'plate' || (q.k === 'ball' && !q.at && !q.feet)) return { palm: mul(c.r, -s), curl: 22 };
    if (q.k === 'wall' && Math.abs(w[0] - q.x) < 0.14) return { palm: [Math.sign(q.x - w[0]) || 1, 0, 0], tips: [0, 1, 0], curl: 4 };
    if (q.k === 'cable' && !q.to?.startsWith('ankle')) { if ((q.to === 'R' && i) || (q.to === 'L' && !i)) continue; return { curl: 104 }; }
    if (q.k === 'band' && q.from !== 'knees' && q.from !== 'ankles' && !q.to?.startsWith('ankle')) return { curl: 104 };
    if (q.k === 'rope' || q.k === 'ropes' || q.k === 'straps' || q.k === 'elliptical' || q.k === 'climber') return { curl: 104 };
  }
  const near = surfaces(list).find(([a, b, y]) => w[0] > a && w[0] < b && Math.abs(w[1] - y) < 0.09);
  if ((w[1] < 0.115 && arm[1] < 0.35) || near) {
    // Weight on the hand: palm down, fingers toward the head, or ahead when sitting up.
    const ahead = norm([arm[0] * 0.15 + c.u[0], 0, c.u[2] - arm[2] * 0.15]); const lie = Math.hypot(c.u[0], c.u[2]) > 0.35;
    return Math.abs(arm[1]) < 0.4 && w[1] < 0.1 ? { palm: [0, -1, 0], curl: 8 } : { palm: [0, -1, 0], tips: lie ? ahead : [c.f[0], 0, c.f[2]], curl: 5 };
  }
  return { curl: 24 };
}

/** Where every bone of the mesh goes for one skeleton: rows of a 3 by 4 matrix each. Also returns where the hands grip. */
export function rig(k: Skeleton, list: readonly Equip[] = [], under = false, out = new Float32Array(BONES * 12)): { bones: Float32Array; grip: [V3, V3] } {
  const put = (id: number, q: Q, from: V3, to: V3) => {
    const [x, y, z, w] = q; const m = [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)];
    for (let r = 0; r < 3; r++) { const o = id * 12 + r * 4; const a = m[r * 3]!, b = m[r * 3 + 1]!, c = m[r * 3 + 2]!; out[o] = a; out[o + 1] = b; out[o + 2] = c; out[o + 3] = to[r]! - a * from[0] - b * from[1] - c * from[2]; }
  };
  const P = turn(I, k.pelvis), C = turn(I, k.chest), Hd = turn(I, k.headF); const mid: V3 = [0, 1.15, 0], neck: V3 = [0, 1.45, 0];
  put(0, P, [0, 0.93, 0], k.hip); put(1, half(P, C), mid, k.mid); put(2, C, mid, k.mid);
  // The neck bends over its length rather than at one point.
  const nq = half(C, Hd); const up = k.chest.u; put(3, nq, neck, k.neck); put(4, Hd, [0.015, 1.64, 0], lerp(k.head, add(k.neck, mul(up, 0.19)), 0.12));
  const grip: V3[] = [];
  for (const i of [0, 1] as const) {
    const s = i ? -1 : 1; const at = REST(s); const o = i ? SIDE : 0; const S = k.shoulder[i], E = k.elbow[i], W = k.wrist[i], H = k.hipJ[i], K = k.knee[i], A = k.ankle[i];
    // ---- Arm
    const restArm = frame([1, 0, 0], mul(at.d, -1)); const uu = norm(sub(S, E)); const ua = frame(mul(k.elbowWay[i], -1), uu);
    const hung: Frame = { f: k.chest.f, u: add(add(mul(k.chest.f, restArm.u[0]), mul(k.chest.u, restArm.u[1])), mul(k.chest.r, restArm.u[2])), r: k.chest.r }; const hang = frame(hung.f, hung.u);
    const free = swing(hang, hang.u, uu); const twist = angle(free.f, ua.f, uu); const upper = turn(restArm, spin(free, uu, twist * 0.4)), lower = turn(restArm, ua);
    put(5 + o, half(C, upper), at.S, S); put(6 + o, upper, at.S, S); put(7 + o, lower, at.S, S);
    const fu = norm(sub(E, W)); const fa: Frame = { r: ua.r, u: fu, f: cross(fu, ua.r) };
    const g = hold(k, i, list, under); let hand: Frame;
    if (g.palm) { const r = mul(g.palm, -s); const tips = g.tips ?? mul(fu, -1); const u = norm(mul(flat(tips, r), -1)); hand = { u, r, f: cross(u, r) }; }
    else if (g.thumb && Math.abs(dot(g.thumb, fu)) < 0.86) { const f = g.thumb; const u = norm(flat(fu, f)); hand = { f, u, r: cross(f, u) }; } else hand = fa;
    let tw = angle(fa.f, norm(flat(hand.f, fu)), fu); if (len(flat(hand.f, fu)) < 0.25) tw = 0;
    const fore0 = turn(restArm, spin(fa, fu, tw * 0.3)), fore1 = turn(restArm, spin(fa, fu, tw));
    put(8 + o, half(lower, turn(restArm, fa)), at.E, E); put(9 + o, fore0, at.E, E); put(10 + o, fore1, at.E, E);
    if (g.palm && g.palm[1] < -0.9 && g.curl < 12) hand = spin(hand, hand.f, s * 10);
    put(11 + o, turn(restArm, hand), at.W, W);
    // Fingers fold toward the palm around the knuckles.
    const kn = add(at.W, mul(at.d, 0.079)); const knuckle = add(W, mul(hand.u, -0.079)); const c1 = Math.min(82, g.curl); const f1 = spin(hand, hand.f, s * c1); put(12 + o, turn(restArm, f1), kn, knuckle); put(13 + o, turn(restArm, spin(f1, hand.f, s * Math.min(100, g.curl * 0.95))), add(at.W, mul(at.d, 0.121)), add(knuckle, mul(f1.u, -0.042)));
    grip.push(add(add(W, mul(hand.u, -0.066)), mul(hand.r, -s * 0.031)));
    // ---- Leg
    const tu = norm(sub(H, K)); const th = frame(k.kneeWay[i], tu); const loose = swing(k.pelvis, k.pelvis.u, tu); const lt = angle(loose.f, th.f, tu); const t0 = turn(I, spin(loose, tu, lt * 0.35)), t1 = turn(I, th);
    put(14 + o, half(P, t0), at.H, H); put(15 + o, t0, at.H, H); put(16 + o, t1, at.H, H);
    const su = norm(sub(K, A)); const sh: Frame = { r: th.r, u: su, f: cross(su, th.r) }; const s1 = turn(I, sh); put(17 + o, half(t1, s1), at.K, K); put(18 + o, s1, at.K, K);
    const toe = k.toe[i], heel = k.heel[i]; const ff = norm(sub(toe, heel)); const planted = Math.max(0, Math.min(1, (0.93 - Math.abs(ff[1])) * 4)) * (A[1] < 0.3 || Math.abs(ff[1]) < 0.3 ? 1 : 0);
    const push = list.find((q) => q.k === 'platform' && Math.abs(q.dir[1] ?? 0) < 0.92); 
    const side = norm(add(mul(flat(sh.r, ff), 1 - planted), mul(cross(ff, [0, 1, 0]), planted * (dot(cross(ff, [0, 1, 0]), sh.r) < -0.2 ? -1 : 1)))); let foot: Frame = { f: ff, r: side, u: cross(side, ff) };
    if (push?.k === 'platform') { const u = norm(mul(push.dir as V3, -1)); const f = norm(flat(ff, u)); foot = { f, u, r: cross(f, u) }; if (k.lift[i]) foot = spin(foot, foot.r, -k.lift[i]); }
    put(19 + o, turn(I, foot), at.A, A);
    // Heels up, toes still on the floor.
    const ball = add(add(A, mul(ff, 0.098)), mul(foot.u, -0.06)); const lift = !push && ff[1] < -0.12 && ball[1] < 0.075 ? Math.min(58, (Math.asin(-ff[1]) * 180) / Math.PI) : 0;
    put(20 + o, turn(I, lift ? spin(foot, foot.r, lift) : foot), [0.098, 0.02, 0.095 * s], ball);
  }
  return { bones: out, grip: [grip[0]!, grip[1]!] };
}
