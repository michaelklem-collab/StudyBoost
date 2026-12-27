/**
 * The body as a distance field: rounded cones and ellipsoids for bones, muscle and clothes, melted together.
 * Original work, built for this app. Metres; the figure faces +x, up is +y, its right side is +z.
 */
export type P = [number, number, number];
export type Fn = (x: number, y: number, z: number) => number;

/** Joints of the rest pose. They have to match BODY in packages/core/src/motion/skeleton.ts. */
export const ARM = (50 * Math.PI) / 180;
export const D: P = [0, -Math.cos(ARM), Math.sin(ARM)];
const along = (o: P, t: number, x = 0, n = 0): P => [o[0] + x, o[1] + D[1] * t - Math.sin(ARM) * n, o[2] + D[2] * t - Math.cos(ARM) * n];
export const J = { hip: [0, 0.93, 0] as P, mid: [0, 1.15, 0] as P, neck: [0, 1.45, 0] as P, head: [0.015, 1.64, 0] as P, S: [0, 1.41, 0.18] as P, E: [0, 0, 0] as P, W: [0, 0, 0] as P, H: [0, 0.93, 0.095] as P, K: [0, 0.5, 0.095] as P, A: [0, 0.08, 0.095] as P };
J.E = along(J.S, 0.285); J.W = along(J.S, 0.535);

const smin = (a: number, b: number, k: number) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const smax = (a: number, b: number, k: number) => -smin(-a, -b, k);
const cone = (a: P, ra: number, b: P, rb: number): Fn => {
  const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2]; const l2 = bx * bx + by * by + bz * bz; const rr = ra - rb; const a2 = l2 - rr * rr; const il2 = 1 / l2;
  return (x, y, z) => {
    const px = x - a[0], py = y - a[1], pz = z - a[2]; const yy = px * bx + py * by + pz * bz; const zz = yy - l2;
    const cx = px * l2 - bx * yy, cy = py * l2 - by * yy, cz = pz * l2 - bz * yy; const x2 = cx * cx + cy * cy + cz * cz; const y2 = yy * yy * l2, z2 = zz * zz * l2; const k = Math.sign(rr) * rr * rr * x2;
    if (Math.sign(zz) * a2 * z2 > k) return Math.sqrt(x2 + z2) * il2 - rb; if (Math.sign(yy) * a2 * y2 < k) return Math.sqrt(x2 + y2) * il2 - ra; return (Math.sqrt(x2 * a2 * il2) + yy * rr) * il2 - ra;
  };
};
/** Ellipsoid, optionally tilted in the x-y plane and turned to lie along the arm. */
const egg = (c: P, r: P, tilt = 0, arm = false): Fn => {
  const ct = Math.cos(tilt), st = Math.sin(tilt); const ca = Math.cos(ARM), sa = Math.sin(ARM);
  return (x, y, z) => {
    let px = x - c[0], py = y - c[1], pz = z - c[2];
    if (arm) { const v = -(py * -ca + pz * sa), n = -(py * sa + pz * ca); py = v; pz = n; }
    if (tilt) { const q = px * ct + py * st; py = -px * st + py * ct; px = q; }
    const k0 = Math.hypot(px / r[0], py / r[1], pz / r[2]); const k1 = Math.hypot(px / (r[0] * r[0]), py / (r[1] * r[1]), pz / (r[2] * r[2])); return k1 < 1e-9 ? -Math.min(...r) : (k0 * (k0 - 1)) / k1;
  };
};
const melt = (list: [Fn, number][]): Fn => (x, y, z) => { let d = list[0]![0](x, y, z); for (let i = 1; i < list.length; i++) d = smin(d, list[i]![0](x, y, z), list[i]![1]); return d; };
const pair = (f: Fn, k: number): [Fn, number][] => [[f, k], [(x, y, z) => f(x, y, -z), k]];

/** Two builds share every joint, so they share every animation. */
export interface Build { chest: number; waist: number; hips: number; muscle: number; bust: number; neck: number; jaw: number }
export const BUILDS: Build[] = [
  { chest: 1, waist: 1, hips: 1, muscle: 1, bust: 0, neck: 1, jaw: 1 },
  { chest: 0.9, waist: 0.86, hips: 1.09, muscle: 0.86, bust: 1, neck: 0.84, jaw: 0.88 },
];

export function body(b: Build) {
  const m = b.muscle, c = b.chest, w = b.waist, h = b.hips;
  const torso = melt([
    [egg([-0.004, 1.275, 0], [0.106 * c, 0.19, 0.142 * c]), 0.03],
    [cone([-0.018, 1.405, -0.115 * c], 0.056 * c, [-0.018, 1.405, 0.115 * c], 0.056 * c), 0.07],
    [egg([0.002, 1.08, 0], [0.084 * w, 0.16, 0.116 * w]), 0.08],
    [egg([-0.006, 0.955, 0], [0.098 * h, 0.105, 0.142 * h]), 0.07],
    ...pair(egg([0.066 * c, 1.325, 0.07 * c], [0.032 * m, 0.058, 0.078 * c], 0.26), 0.028),
    ...(b.bust ? pair(egg([0.082, 1.292, 0.063], [0.044, 0.055, 0.057], 0.1), 0.045) : []),
    ...pair(cone([0.07 * w, 1.2, 0.029], 0.025, [0.068 * w, 1.0, 0.026], 0.026), 0.022),
    ...pair(cone([0.02, 1.17, 0.105 * w], 0.03, [0.012, 0.99, 0.108 * h], 0.036), 0.05),
    ...pair(cone([-0.038, 1.335, 0.118 * c], 0.056 * m, [-0.045, 1.13, 0.062], 0.034), 0.04),
    ...pair(egg([-0.074, 1.335, 0.062], [0.036, 0.085, 0.052]), 0.03),
    ...pair(cone([-0.024, 1.515, 0.02], 0.03 * b.neck, [-0.026, 1.43, 0.13 * c], 0.036 * m), 0.045),
    ...pair(cone([-0.066, 1.23, 0.03], 0.031, [-0.066, 1.0, 0.034], 0.033), 0.03),
    ...pair(egg([-0.07, 0.905, 0.072 * h], [0.07 * h, 0.082, 0.07 * h], -0.2), 0.03),
  ]);
  const neck = melt([[cone([-0.012, 1.44, 0], 0.056 * b.neck, [-0.004, 1.61, 0], 0.049 * b.neck), 0], ...pair(cone([0.042, 1.445, 0.018], 0.011, [-0.02, 1.61, 0.046 * b.neck], 0.014), 0.03)]);
  const face = melt([
    [egg([-0.004, 1.69, 0], [0.094, 0.092, 0.074]), 0],
    [egg([0.03, 1.63, 0], [0.058 * b.jaw + 0.004, 0.082, 0.057 * b.jaw]), 0.05],
    [egg([0.075, 1.568, 0], [0.019, 0.016, 0.024 * b.jaw]), 0.04], ...pair(egg([0.008, 1.592, 0.05 * b.jaw], [0.026, 0.016, 0.01]), 0.03),
    [cone([0.087, 1.674, 0], 0.0062, [0.107, 1.6385, 0], 0.0092 * (b.bust ? 0.9 : 1)), 0.013], ...pair(egg([0.095, 1.634, 0.0105], [0.0095, 0.007, 0.0065]), 0.007),
    ...pair(egg([0.076, 1.692, 0.026], [0.012, 0.008, 0.026]), 0.03),
    ...pair(egg([0.062, 1.648, 0.04], [0.018, 0.02, 0.016]), 0.04),
    [egg([0.0865, 1.6085, 0], [0.01, 0.0058, 0.02]), 0.012], [egg([0.0855, 1.5975, 0], [0.0095, 0.0062, 0.018]), 0.01],
    ...pair(egg([-0.004, 1.65, 0.074], [0.016, 0.027, 0.008], -0.18), 0.008),
  ]);
  const sockets: Fn = (x, y, z) => egg([0.094, 1.672, 0.029], [0.0125, 0.0085, 0.017])(x, y, Math.abs(z));
  const headFn: Fn = (x, y, z) => smax(face(x, y, z), -sockets(x, y, z), 0.014);
  const hair: Fn = (x, y, z) => smax(b.bust ? smin(egg([-0.012, 1.697, 0], [0.101, 0.1, 0.085])(x, y, z), 1, 0.01) : smin(egg([-0.012, 1.7, 0], [0.1, 0.1, 0.084])(x, y, z), egg([0.03, 1.768, 0], [0.066, 0.034, 0.062], 0.1)(x, y, z), 0.03), hairline(x, y, z) * 0.7, 0.012);
  const head: Fn = (x, y, z) => (y < 1.42 ? 1 : smin(smin(headFn(x, y, z), neck(x, y, z), 0.014), hair(x, y, z), 0.004));
  const S = J.S, E = J.E, W = J.W;
  const arm = melt([
    [cone(along(S, 0.02), 0.049 * m, along(E, -0.01), 0.037), 0],
    [egg(along(S, 0.035, 0, -0.012), [0.058 * m, 0.082, 0.052 * m], 0, true), 0.03],
    [cone(along(S, 0.1, 0.018), 0.035 * m, along(S, 0.225, 0.014), 0.031 * m), 0.04],
    [cone(along(S, 0.075, -0.024), 0.036 * m, along(S, 0.215, -0.018, -0.004), 0.031 * m), 0.04],
    [cone(along(E, -0.02), 0.0365, along(E, 0.02), 0.0355), 0.03],
    [cone(along(E, 0.02, 0.012, -0.006), 0.032 * m, along(E, 0.1, 0.006), 0.031 * m), 0.04],
    [cone(along(E, 0.02, -0.012), 0.029, along(E, 0.11, -0.008), 0.028 * m), 0.03],
    [cone(along(E, 0.07), 0.037 * m, along(W, -0.008), 0.0235), 0.04],
  ]);
  const hs = b.muscle > 0.9 ? 1 : 0.92;
  const hand = melt([
    [egg(along(W, 0.045), [0.04 * hs, 0.052, 0.0175], 0, true), 0],
    [cone(along(W, -0.012), 0.0215 * hs, along(W, 0.03), 0.021), 0.02],
    ...[0.029, 0.0098, -0.0095, -0.028].map((x, i): [Fn, number] => [cone(along(W, 0.075, x * hs), 0.0102, along(W, [0.158, 0.168, 0.16, 0.142][i]!, x * hs * 0.94, 0.006), 0.0082), 0.006]),
    [melt([[cone(along(W, 0.018, 0.026, 0.004), 0.014, along(W, 0.062, 0.05, 0.012), 0.0115), 0], [cone(along(W, 0.062, 0.05, 0.012), 0.0112, along(W, 0.098, 0.054, 0.018), 0.009), 0.004]]), 0.014],
  ]);
  const z = J.H[2];
  const leg = melt([
    [cone([-0.004, 0.9, z + 0.004], 0.08 * h, [0, 0.52, z], 0.05), 0],
    [cone([0.03, 0.84, z + 0.012], 0.054 * h, [0.02, 0.6, z + 0.008], 0.042 * m), 0.03],
    [cone([0.012, 0.8, z + 0.042], 0.04 * m, [0.012, 0.6, z + 0.03], 0.034 * m), 0.03],
    [cone([0.018, 0.66, z - 0.022], 0.034 * m, [0.014, 0.565, z - 0.016], 0.028 * m), 0.035],
    [cone([-0.012, 0.86, z - 0.036], 0.05 * h, [-0.004, 0.66, z - 0.022], 0.034), 0.035],
    [cone([-0.034, 0.8, z + 0.012], 0.044 * m, [-0.03, 0.56, z + 0.02], 0.026), 0.028],
    [cone([-0.034, 0.8, z - 0.014], 0.044 * m, [-0.03, 0.56, z - 0.018], 0.025), 0.028],
    [egg([0.03, 0.502, z], [0.02, 0.03, 0.026]), 0.035],
    [cone([0, 0.5, z], 0.045, [-0.004, 0.4, z], 0.044), 0.04],
    [cone([0.004, 0.43, z], 0.041, [0, 0.09, z], 0.031), 0.04],
    [egg([-0.026, 0.37, z - 0.012], [0.036 * m, 0.105, 0.036 * m]), 0.04],
    [egg([-0.026, 0.38, z + 0.012], [0.034 * m, 0.1, 0.036 * m]), 0.035],
    [cone([-0.026, 0.28, z], 0.022, [-0.034, 0.1, z], 0.0135), 0.04],
    ...pair(egg([-0.002, 0.092, 0], [0.013, 0.014, 0.012]), 0.02).map(([f, k], i): [Fn, number] => [(x, y, q) => f(x, y, q - z - (i ? -0.029 : 0.031)), k]),
  ]);
  // A trainer: a padded upper on a flat, slightly rockered sole.
  const upper = melt([[cone([-0.03, 0.058, z], 0.036, [0.03, 0.05, z], 0.038), 0], [cone([0.03, 0.055, z], 0.037, [0.135, 0.036, z + 0.004], 0.034), 0.03], [cone([-0.006, 0.075, z], 0.041, [-0.006, 0.105, z], 0.038), 0.02], [egg([0.14, 0.03, z + 0.006], [0.056, 0.03, 0.045]), 0.03]]);
  const sole: Fn = (x, y, q) => { const t = Math.max(0, Math.min(1, (x + 0.07) / 0.27)); const half = 0.036 + 0.0125 * Math.sin(Math.min(1, t * 1.15) * Math.PI * 0.62) - 0.006 * Math.sin(t * Math.PI * 2); const px = Math.max(-0.045 - x, x - 0.152, 0), pz = q - z - 0.005 * t; const plan = Math.hypot(px, pz) - half; const lift = 0.014 * Math.max(0, (x - 0.12) / 0.08) ** 2; const v = Math.abs(y - 0.0165 - lift) - 0.0155; return smax(plan, v, 0.008); };
  const shoe: Fn = (x, y, q) => smin(smax(upper(x, y, q), y - 0.118, 0.006), sole(x, y, q), 0.006);
  const sock: Fn = (x, y, q) => Math.max(leg(x, y, q) - 0.004, y - 0.165, 0.06 - y);
  const legs: Fn = (x, y, q) => Math.min(smin(leg(x, y, q), 1, 0.001), sock(x, y, q));

  const side = (f: Fn): Fn => (x, y, q) => f(x, y, Math.abs(q));
  const parts = { torso, head, arm: side(arm), hand: side(hand), leg: side(legs), shoe: side(shoe) };
  /** Cloth sits a few millimetres off the skin, which gives hems a real edge. */
  const cloth: Fn = (x, y, q) => {
    const a = Math.abs(q); const sleeve = Math.min((y - S[1]) * D[1] + (a - S[2]) * D[2] - 0.135, 0.1 - Math.abs((y - S[1]) * D[2] - (a - S[2]) * D[1])); const skin = smin(smin(torso(x, y, q), arm(x, y, a), 0.045), leg(x, y, a), 0.04);
    const rise = (d: number) => { const u = Math.max(0, Math.min(1, d / 0.014)); return u * u * (3 - 2 * u); };
    const tee = Math.max(skin - 0.0062 * rise(Math.min(y - 0.94, -sleeve, -collar(x, y, a))), 0.93 - y, sleeve - 0.01, collar(x, y, a) - 0.01);
    const shorts = Math.max(skin - (0.0068 + 0.011 * Math.max(0, (0.86 - y) / 0.2)) * rise(Math.min(y - 0.665, 0.999 - y)), 0.65 - y, y - 1.01); return Math.min(tee, shorts);
  };
  const all: Fn = (x, y, q) => {
    const a = Math.abs(q); let d = torso(x, y, q); d = smin(d, head(x, y, q), 0.035); d = smin(d, arm(x, y, a), 0.045); if (y < 1.1) d = smin(d, legs(x, y, a), 0.04); d = smin(d, hand(x, y, a), 0.012);
    d = Math.min(d, cloth(x, y, q)); if (y < 0.2) d = Math.min(d, shoe(x, y, a)); return d;
  };
  return { all, parts };
}
/** Above zero outside the neck opening of the shirt. */
export const collar = (x: number, y: number, a: number) => Math.max(0.074 - Math.hypot((x + 0.004) * 0.8, (y - 1.512) * 0.95, a * 0.86), y - 1.522);
/** Above zero where there is no hair. */
export const hairline = (x: number, y: number, z: number) => { const a = Math.abs(z); const front = 1.727 - a * a * 6; const line = x > 0.03 ? front : x > -0.015 ? 1.672 + (front - 1.672) * ((x + 0.015) / 0.045) ** 1.5 : Math.max(1.588, 1.672 - (-0.015 - x) * 2.4); return line - y; };
