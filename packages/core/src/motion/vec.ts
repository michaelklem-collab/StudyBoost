export type V3 = readonly [number, number, number];

export const v = (x: number, y: number, z = 0): V3 => [x, y, z];
export const add = (a: V3, b: V3): V3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
export const sub = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
export const mul = (a: V3, k: number): V3 => [a[0] * k, a[1] * k, a[2] * k];
export const dot = (a: V3, b: V3) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const cross = (a: V3, b: V3): V3 => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
export const len = (a: V3) => Math.hypot(a[0], a[1], a[2]);
export const norm = (a: V3): V3 => {
  const l = len(a) || 1;
  return [a[0] / l, a[1] / l, a[2] / l];
};
export const lerp = (a: V3, b: V3, t: number): V3 => [
  a[0] + (b[0] - a[0]) * t,
  a[1] + (b[1] - a[1]) * t,
  a[2] + (b[2] - a[2]) * t,
];
export const mix = (a: number, b: number, t: number) => a + (b - a) * t;

/** Rotate p about a unit axis (Rodrigues). Degrees. */
export const rot = (p: V3, axis: V3, deg: number): V3 => {
  if (!deg) return p;
  const a = (deg * Math.PI) / 180;
  const c = Math.cos(a);
  const s = Math.sin(a);
  return add(add(mul(p, c), mul(cross(axis, p), s)), mul(axis, dot(axis, p) * (1 - c)));
};

/** f = the way the body faces, u = toward the head, r = the body's right. */
export interface Frame {
  f: V3;
  u: V3;
  r: V3;
}
export const local = (o: V3, fr: Frame, p: V3): V3 =>
  add(o, add(add(mul(fr.f, p[0]), mul(fr.u, p[1])), mul(fr.r, p[2])));
export const dir = (fr: Frame, p: V3): V3 => add(add(mul(fr.f, p[0]), mul(fr.u, p[1])), mul(fr.r, p[2]));

/** Two-bone IK. Returns the middle joint, the reachable end point, and the way the middle joint points. */
export const ik = (a: V3, target: V3, l1: number, l2: number, pole: V3): { mid: V3; end: V3; way: V3 } => {
  const to = sub(target, a);
  const d = Math.min(Math.max(len(to), Math.abs(l1 - l2) + 0.02), l1 + l2 - 0.002);
  const n = norm(to);
  const x = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
  const h = Math.sqrt(Math.max(0, l1 * l1 - x * x));
  let p = sub(pole, mul(n, dot(pole, n)));
  if (len(p) < 1e-4) p = Math.abs(n[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0];
  p = norm(p);
  return { mid: add(add(a, mul(n, x)), mul(p, h)), end: add(a, mul(n, d)), way: p };
};
