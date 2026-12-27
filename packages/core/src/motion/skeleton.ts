import { add, cross, dir, dot, ik, lerp, local, mix, mul, norm, rot, sub, type Frame, type V3 } from './vec.ts';

/**
 * A pose is a handful of targets, not a list of joint angles: where the hips are, how the
 * torso leans, where hands and feet go. Elbows and knees are solved. Metres and degrees;
 * the figure faces +x, up is +y, its right side is +z. Omitted keys carry over from the
 * previous key frame, and left-side targets mirror the right unless given.
 */
export interface Pose {
  /** Pelvis centre. */
  h?: readonly number[];
  /** Torso pitch: 0 upright, 90 face down, -90 on the back. */
  t?: number;
  /** Extra chest pitch on top of the pelvis (spinal flexion is positive). */
  c?: number;
  /** Chest rotation toward the right. */
  w?: number;
  /** Side bend toward the right. */
  b?: number;
  /** Whole-body yaw, and roll about the facing axis (side-lying work). */
  yaw?: number;
  roll?: number;
  /** Pelvis turn about the long axis of the body; pair with an opposite `w` to keep the chest still. */
  turn?: number;
  /** Head pitch (chin down positive) and side tilt. */
  n?: number;
  tl?: number;
  /** Shoulder shrug and forward reach, in metres. */
  s?: number;
  p?: number;
  /** Wrist targets: world (H), chest frame from the shoulder (Hc). L variants override the mirror. */
  H?: readonly number[];
  HL?: readonly number[];
  Hc?: readonly number[];
  HcL?: readonly number[];
  /** Ankle targets: world (F) or pelvis frame from the hip joint (Fc). */
  F?: readonly number[];
  FL?: readonly number[];
  Fc?: readonly number[];
  FcL?: readonly number[];
  /** Bend directions: elbows in the chest frame, knees in the pelvis frame. */
  e?: readonly number[];
  eL?: readonly number[];
  k?: readonly number[];
  kL?: readonly number[];
  /** Heel lift in degrees, and toe-out. */
  q?: number;
  qL?: number;
  o?: number;
}

export interface Skeleton {
  pelvis: Frame;
  chest: Frame;
  headF: Frame;
  hip: V3;
  mid: V3;
  neck: V3;
  head: V3;
  shoulder: [V3, V3];
  elbow: [V3, V3];
  wrist: [V3, V3];
  hipJ: [V3, V3];
  knee: [V3, V3];
  ankle: [V3, V3];
  heel: [V3, V3];
  toe: [V3, V3];
  /** The way each elbow and knee points, which stays defined when the limb is straight. */
  elbowWay: [V3, V3];
  kneeWay: [V3, V3];
  /** How far each heel is lifted, in degrees. */
  lift: [number, number];
  /** Where the hands hold something, when that is worked out more finely than from the wrist. */
  grip?: [V3, V3];
}

export const BODY = {
  spineLow: 0.22, spineHigh: 0.3, shoulderDrop: 0.04, shoulderHalf: 0.18, hipHalf: 0.095,
  upperArm: 0.285, foreArm: 0.25, thigh: 0.43, shank: 0.42, headUp: 0.19,
} as const;

type Side = 0 | 1;
const sgn = (s: Side) => (s === 0 ? 1 : -1);
const v3 = (a: readonly number[]): V3 => [a[0] ?? 0, a[1] ?? 0, a[2] ?? 0];
const mirror = (a: V3): V3 => [a[0], a[1], -a[2]];

export type FullPose = Pose & { h: readonly number[] };

/**
 * Fill each key from the one before it. A new target in one space replaces the other space;
 * if a key names both, the one written last wins.
 */
export function fillKeys(keys: Pose[]): FullPose[] {
  const pairs: [keyof Pose, keyof Pose][] = [['H', 'Hc'], ['HL', 'HcL'], ['F', 'Fc'], ['FL', 'FcL']];
  let prev: FullPose = {
    h: [0, 0.93, 0], t: 0, Hc: [0.02, -0.52, 0.06], F: [0, 0.08, 0.11], e: [-1, 0, 0.25], k: [1, 0, 0.12],
  };
  return keys.map((key) => {
    const next: FullPose = { ...prev, ...key };
    const order = Object.keys(key);
    for (const [a, b] of pairs) {
      const ia = key[a] ? order.indexOf(a) : -1;
      const ib = key[b] ? order.indexOf(b) : -1;
      if (ia > ib) delete next[b];
      else if (ib > ia) delete next[a];
    }
    prev = next;
    return next;
  });
}

/** Swap left and right, for alternating movements. */
export function mirrorPose(p: FullPose): FullPose {
  const m = (a?: readonly number[]) => (a ? mirror(v3(a)) : undefined);
  const out: FullPose = {
    ...p,
    h: mirror(v3(p.h)),
    w: -(p.w ?? 0), b: -(p.b ?? 0), yaw: -(p.yaw ?? 0), tl: -(p.tl ?? 0), roll: -(p.roll ?? 0), turn: -(p.turn ?? 0),
    e: p.eL ?? p.e, eL: p.e, k: p.kL ?? p.k, kL: p.k, q: p.qL ?? p.q ?? 0, qL: p.q ?? 0,
  };
  delete out.H; delete out.HL; delete out.Hc; delete out.HcL;
  delete out.F; delete out.FL; delete out.Fc; delete out.FcL;
  // Left targets are stored unmirrored for world space and side-relative for body space.
  const hr = p.H ? { w: v3(p.H) } : { c: v3(p.Hc!) };
  const hl = p.HL ? { w: v3(p.HL) } : p.HcL ? { c: v3(p.HcL) } : 'w' in hr ? { w: mirror(hr.w!) } : hr;
  if ('w' in hl) out.H = m(hl.w)!; else out.Hc = hl.c!;
  if ('w' in hr) out.HL = m(hr.w)!; else out.HcL = hr.c!;
  const fr = p.F ? { w: v3(p.F) } : { c: v3(p.Fc!) };
  const fl = p.FL ? { w: v3(p.FL) } : p.FcL ? { c: v3(p.FcL) } : 'w' in fr ? { w: mirror(fr.w!) } : fr;
  if ('w' in fl) out.F = m(fl.w)!; else out.Fc = fl.c!;
  if ('w' in fr) out.FL = m(fr.w)!; else out.FcL = fr.c!;
  return out;
}

function frames(a: FullPose, b: FullPose, t: number) {
  const m = (k: 't' | 'c' | 'w' | 'b' | 'yaw' | 'roll' | 'n' | 'tl' | 'turn') => mix(a[k] ?? 0, b[k] ?? 0, t);
  let f: V3 = [1, 0, 0];
  let u: V3 = [0, 1, 0];
  const yaw = m('yaw');
  f = rot(f, u, -yaw);
  let r = cross(f, u);
  const pitch = m('t');
  f = rot(f, r, -pitch);
  u = rot(u, r, -pitch);
  const roll = m('roll');
  u = rot(u, f, roll);
  f = rot(f, u, -m('turn'));
  r = cross(f, u);
  const pelvis: Frame = { f, u, r };
  let cf = f;
  let cu = u;
  const curl = m('c');
  cf = rot(cf, r, -curl);
  cu = rot(cu, r, -curl);
  const tw = m('w');
  cf = rot(cf, cu, -tw);
  const bend = m('b');
  cu = rot(cu, cf, bend);
  const chest: Frame = { f: cf, u: cu, r: cross(cf, cu) };
  const n = m('n');
  let hf = rot(cf, chest.r, -n);
  let hu = rot(cu, chest.r, -n);
  hu = rot(hu, hf, m('tl'));
  hf = norm(hf);
  return { pelvis, chest, headF: { f: hf, u: hu, r: cross(hf, hu) } as Frame };
}

/** Turns a bent elbow about the line from shoulder to wrist until it is off the floor. */
function clear(arm: ReturnType<typeof ik>, from: V3): ReturnType<typeof ik> {
  if (arm.mid[1] >= 0.036) return arm;
  const axis = norm(sub(arm.end, from)); const c = add(from, mul(axis, dot(sub(arm.mid, from), axis))); const r = Math.hypot(...sub(arm.mid, c)); const u0 = sub([0, 1, 0], mul(axis, axis[1])); if (r < 1e-3 || Math.hypot(...u0) < 0.05) return arm;
  const u = norm(u0); const v = cross(axis, u); const up = Math.min(1, (0.036 - c[1]) / (r * u[1])); const w = add(mul(u, up), mul(v, (dot(sub(arm.mid, c), v) < 0 ? -1 : 1) * Math.sqrt(Math.max(0, 1 - up * up)))); return { ...arm, mid: add(c, mul(w, r)), way: w };
}
/** Blend two key poses and solve the skeleton. Knees that would go through the floor lift the hips instead. */
export function solve(a: FullPose, b: FullPose, t: number): Skeleton {
  let lift = 0; let k = solveAt(a, b, t, 0);
  for (let i = 0; i < 4; i++) { const need = 0.044 - Math.min(k.knee[0][1], k.knee[1][1]); if (need < 0.001 || need > 0.3) break; lift += need * 1.25; k = solveAt(a, b, t, lift); }
  return k;
}
function solveAt(a: FullPose, b: FullPose, t: number, raise: number): Skeleton {
  const { pelvis, chest, headF } = frames(a, b, t);
  const num = (k: 's' | 'p' | 'q' | 'o') => mix(a[k] ?? 0, b[k] ?? 0, t);
  const hip = add(lerp(v3(a.h), v3(b.h), t), [0, raise, 0]);
  const mid = local(hip, pelvis, [0, BODY.spineLow, 0]);
  const neck = local(mid, chest, [0, BODY.spineHigh, 0]);
  const head = local(neck, headF, [0.015, BODY.headUp, 0]);
  const shrug = num('s');
  const reach = num('p');

  const both = <T,>(fn: (s: Side) => T): [T, T] => [fn(0), fn(1)];
  const shoulder = both((s) => local(neck, chest, [reach, shrug - BODY.shoulderDrop, sgn(s) * BODY.shoulderHalf]));
  const hipJ = both((s) => local(hip, pelvis, [0, 0, sgn(s) * BODY.hipHalf]));

  const hand = (p: FullPose, s: Side): V3 => {
    if (s === 1) {
      if (p.HL) return v3(p.HL);
      if (p.HcL) return local(shoulder[1], chest, mirror(v3(p.HcL)));
    }
    if (p.H) return s === 0 ? v3(p.H) : mirror(v3(p.H));
    const c = v3(p.Hc!);
    return local(shoulder[s], chest, s === 0 ? c : mirror(c));
  };
  const foot = (p: FullPose, s: Side): V3 => {
    if (s === 1) {
      if (p.FL) return v3(p.FL);
      if (p.FcL) return local(hipJ[1], pelvis, mirror(v3(p.FcL)));
    }
    if (p.F) return s === 0 ? v3(p.F) : mirror(v3(p.F));
    const c = v3(p.Fc!);
    return local(hipJ[s], pelvis, s === 0 ? c : mirror(c));
  };
  const pole = (p: FullPose, k: 'e' | 'k', s: Side): V3 => {
    const own = s === 1 ? (k === 'e' ? p.eL : p.kL) : undefined;
    const base = v3(own ?? p[k]!);
    return s === 0 ? base : mirror(base);
  };

  const arms = both((s) =>
    clear(ik(shoulder[s], lerp(hand(a, s), hand(b, s), t), BODY.upperArm, BODY.foreArm, dir(chest, lerp(pole(a, 'e', s), pole(b, 'e', s), t))), shoulder[s]),
  );
  const legs = both((s) =>
    ik(hipJ[s], lerp(foot(a, s), foot(b, s), t), BODY.thigh, BODY.shank, dir(pelvis, lerp(pole(a, 'k', s), pole(b, 'k', s), t))),
  );

  const splay = num('o');
  const yaw = mix(a.yaw ?? 0, b.yaw ?? 0, t);
  const heading = rot([1, 0, 0], [0, 1, 0], -yaw);
  const feet = both((s) => {
    const { mid: knee, end: ankle } = legs[s];
    const lift = ((s === 1 ? mix(a.qL ?? a.q ?? 0, b.qL ?? b.q ?? 0, t) : num('q')) * Math.PI) / 180;
    const shin = norm(sub(ankle, knee));
    const planted = ankle[1] < 0.24 && shin[1] < -0.36;
    const front = planted ? rot(heading, [0, 1, 0], -sgn(s) * (splay + 7)) : norm(cross(pelvis.r, shin));
    const base: V3 = planted ? [0, -1, 0] : shin;
    let along = add(mul(front, Math.cos(lift)), mul(base, Math.sin(lift)));
    let sole = sub(mul(base, Math.cos(lift)), mul(front, Math.sin(lift)));
    // Lay the foot along the floor when it would otherwise point through it.
    if (ankle[1] + along[1] * 0.15 + sole[1] * 0.052 < -0.045) {
      const flat: V3 = [shin[0] + along[0] * 0.4, 0, shin[2] + along[2] * 0.4];
      along = norm(add(norm(flat), [0, -0.12, 0]));
      sole = [0, -1, 0];
    }
    const heel = add(add(ankle, mul(along, -0.045)), mul(sole, 0.045));
    const toe = add(add(ankle, mul(along, 0.15)), mul(sole, 0.052));
    return {
      heel: [heel[0], Math.max(heel[1], 0.02), heel[2]] as V3,
      toe: [toe[0], Math.max(toe[1], 0.018), toe[2]] as V3,
    };
  });

  return {
    pelvis, chest, headF, hip, mid, neck, head, shoulder, hipJ,
    elbow: [arms[0].mid, arms[1].mid], wrist: [arms[0].end, arms[1].end],
    knee: [legs[0].mid, legs[1].mid], ankle: [legs[0].end, legs[1].end],
    heel: [feet[0].heel, feet[1].heel], toe: [feet[0].toe, feet[1].toe],
    lift: [num('q'), mix(a.qL ?? a.q ?? 0, b.qL ?? b.q ?? 0, t)],
    elbowWay: [arms[0].way, arms[1].way], kneeWay: [legs[0].way, legs[1].way],
  };
}
