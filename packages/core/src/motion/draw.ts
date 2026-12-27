import type { Skeleton } from './skeleton.ts';
import { add, cross, dot, len, lerp, local, mul, norm, sub, type V3 } from './vec.ts';

/** What a shape is, so the renderer can colour it. Muscle parts light up when trained. */
export type Part =
  | 'skin' | 'base' | 'chest' | 'delts' | 'lats' | 'upperback' | 'traps' | 'lowerback' | 'biceps' | 'triceps'
  | 'forearms' | 'abs' | 'obliques' | 'glutes' | 'quads' | 'hams' | 'adductors' | 'calves' | 'neck'
  | 'steel' | 'plate' | 'pad' | 'frame' | 'band' | 'cable' | 'floor' | 'wood';

export interface Shape {
  /** SVG path data in view space (metres, y down). */
  d: string;
  part: Part;
  z: number;
  /** 0 = far side of the body, 1 = near. Used for depth shading. */
  near: number;
  /** Stroke width in metres for line-like shapes; fills otherwise. */
  line?: number;
  /** Bounds in view space: x0, y0, x1, y1. */
  box: readonly [number, number, number, number];
  /** Shading line in view space, from the lit edge to the shaded edge. */
  lit: readonly [number, number, number, number];
}

export interface Camera {
  yaw: number;
  pitch: number;
}

export type Equip =
  | { k: 'barbell'; at?: 'hands' | 'back' | 'front' | 'hips'; r?: number; len?: number; bare?: boolean }
  | { k: 'dumbbells'; axis?: 'r' | 'f' | 'u' | 'arm'; only?: 'R' | 'L'; }
  | { k: 'goblet' }
  | { k: 'kettlebell'; at?: 'R' | 'L' | 'both' | 'center'; up?: boolean }
  | { k: 'ball'; r?: number; at?: readonly number[]; feet?: boolean }
  | { k: 'plate' }
  | { k: 'bench'; x: number; y?: number; len?: number; angle?: number; w?: number; seat?: number }
  | { k: 'box'; x: number; h: number; d?: number; w?: number; z?: number }
  | { k: 'pad'; a: readonly number[]; b: readonly number[]; w?: number; r?: number }
  | { k: 'cable'; from: readonly number[]; to?: 'R' | 'L' | 'center' | 'each' | 'ankleR' | 'ankleL'; bar?: number; post?: boolean }
  | { k: 'band'; from: 'hands' | 'feet' | 'knees' | 'ankles' | readonly number[]; to?: 'R' | 'L' | 'both' | 'ankleR' | 'ankleL' }
  | { k: 'bar'; x?: number; y: number; w?: number }
  | { k: 'rails'; x: number; y: number }
  | { k: 'wall'; x: number }
  | { k: 'mat'; x0: number; x1: number; z?: number }
  | { k: 'roller'; at: readonly number[] }
  | { k: 'wheel' }
  | { k: 'rope'; spin?: boolean }
  | { k: 'ropes' }
  | { k: 'landmine'; back?: boolean }
  | { k: 'platform'; dir: readonly number[] }
  | { k: 'backpad' }
  | { k: 'smith' }
  | { k: 'trapbar' }
  | { k: 'shinpad'; side: 'front' | 'back' }
  | { k: 'handles'; from: readonly number[] }
  | { k: 'loopband'; y: number }
  | { k: 'straps'; from: readonly number[] }
  | { k: 'doorframe' }
  | { k: 'climber' }
  | { k: 'elliptical' }
  | { k: 'post'; a: readonly number[]; b: readonly number[] }
  | { k: 'sled'; x: number }
  | { k: 'bike' }
  | { k: 'erg' }
  | { k: 'treadmill'; incline?: number }
  | { k: 'steps' };

const f2 = (n: number) => (Math.abs(n) < 0.0005 ? '0' : n.toFixed(3).replace(/\.?0+$/, ''));

interface P2 { x: number; y: number; z: number; r: number }

/** What equipment is drawn with: flat shapes here, solid ones in the 3D view. */
export interface Brush {
  view(p: V3): { z: number };
  limb(a: V3, ra: number, b: V3, rb: number, part: Part, near?: number, bias?: number): void;
  dot(a: V3, r: number, part: Part, near?: number, bias?: number): void;
  hull(ps: [V3, number][], part: Part, near?: number, bias?: number): void;
  poly(ps: V3[], part: Part, bias?: number, near?: number): void;
  line(ps: V3[], w: number, part: Part, bias?: number): void;
  disc(c: V3, axis: V3, r: number, thick: number, part: Part, bias?: number): void;
}

export class Scene implements Brush {
  shapes: Shape[] = [];
  private R: V3;
  private U: V3;
  private D: V3;
  constructor(cam: Camera) {
    const a = (cam.yaw * Math.PI) / 180;
    const p = (cam.pitch * Math.PI) / 180;
    this.R = [Math.cos(a), 0, -Math.sin(a)];
    this.U = [-Math.sin(p) * Math.sin(a), Math.cos(p), -Math.sin(p) * Math.cos(a)];
    this.D = [Math.cos(p) * Math.sin(a), Math.sin(p), Math.cos(p) * Math.cos(a)];
  }
  view(p: V3, r = 0): P2 {
    return { x: dot(p, this.R), y: -dot(p, this.U), z: dot(p, this.D), r };
  }
  private push(d: string, part: Part, z: number, near: number, box: Shape['box'], line?: number, across?: Shape['lit']) {
    const lit = across ?? [box[0] + (box[2] - box[0]) * 0.25, box[1], box[0] + (box[2] - box[0]) * 0.7, box[3]];
    this.shapes.push(line === undefined ? { d, part, z, near, box, lit } : { d, part, z, near, box, lit, line });
  }
  /** Tapered capsule between two spheres. `bias` nudges its drawing order. */
  limb(a: V3, ra: number, b: V3, rb: number, part: Part, near = 1, bias = 0) {
    const p = this.view(a, ra);
    const q = this.view(b, rb);
    const z = (p.z + q.z) / 2 + bias;
    const dx = q.x - p.x;
    const dy = q.y - p.y;
    const d = Math.hypot(dx, dy);
    if (d <= Math.abs(ra - rb) + 0.002) {
      const c = ra > rb ? p : q;
      this.push(circle(c), part, z, near, bounds([c]));
      return;
    }
    const th = Math.atan2(dy, dx);
    const be = Math.acos((ra - rb) / d);
    // Light comes from the upper left, so shade across the limb like a cylinder.
    const side = -dy * -0.5 + dx * -0.86 >= 0 ? 1 : -1;
    const w = (Math.max(ra, rb) * side) / d;
    const mx = (p.x + q.x) / 2;
    const my = (p.y + q.y) / 2;
    const across: Shape['lit'] = [mx - dy * w, my + dx * w, mx + dy * w, my - dx * w];
    const at = (c: P2, ang: number) => `${f2(c.x + c.r * Math.cos(ang))} ${f2(c.y + c.r * Math.sin(ang))}`;
    this.push(
      `M${at(p, th + be)}L${at(q, th + be)}A${f2(rb)} ${f2(rb)} 0 ${2 * be > Math.PI ? 1 : 0} 0 ${at(q, th - be)}` +
        `L${at(p, th - be)}A${f2(ra)} ${f2(ra)} 0 ${2 * Math.PI - 2 * be > Math.PI ? 1 : 0} 0 ${at(p, th + be)}Z`,
      part, z, near, bounds([p, q]), undefined, across,
    );
  }
  dot(a: V3, r: number, part: Part, near = 1, bias = 0) {
    const p = this.view(a, r);
    this.push(circle(p), part, p.z + bias, near, bounds([p]));
  }
  /** Convex hull of several spheres: torsos, pads, boxes. */
  hull(ps: [V3, number][], part: Part, near = 1, bias = 0) {
    const pts: [number, number][] = [];
    let z = 0;
    for (const [c, r] of ps) {
      const p = this.view(c, r);
      z += p.z / ps.length;
      if (r < 0.004) pts.push([p.x, p.y]);
      else for (let i = 0; i < 12; i++) pts.push([p.x + r * Math.cos((i * Math.PI) / 6), p.y + r * Math.sin((i * Math.PI) / 6)]);
    }
    const h = convex(pts);
    this.push(`M${h.map(([x, y]) => `${f2(x)} ${f2(y)}`).join('L')}Z`, part, z + bias, near, span(h));
  }
  poly(ps: V3[], part: Part, bias = 0, near = 1) {
    const q = ps.map((p) => this.view(p));
    this.push(`M${q.map((p) => `${f2(p.x)} ${f2(p.y)}`).join('L')}Z`, part, q.reduce((s, p) => s + p.z, 0) / q.length + bias, near, bounds(q));
  }
  line(ps: V3[], w: number, part: Part, bias = 0) {
    const q = ps.map((p) => this.view(p));
    this.push(`M${q.map((p) => `${f2(p.x)} ${f2(p.y)}`).join('L')}`, part, q.reduce((s, p) => s + p.z, 0) / q.length + bias, 1, bounds(q), w);
  }
  /** A thick disc with the given axis: plates, wheels, dumbbell heads. */
  disc(c: V3, axis: V3, r: number, thick: number, part: Part, bias = 0) {
    const n = norm(axis);
    const e1 = norm(cross(n, Math.abs(n[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0]));
    const e2 = cross(n, e1);
    const pts: [number, number][] = [];
    for (const s of [-0.5, 0.5]) {
      const o = add(c, mul(n, s * thick));
      for (let i = 0; i < 36; i++) {
        const a = (i * Math.PI) / 18;
        const p = this.view(add(o, add(mul(e1, r * Math.cos(a)), mul(e2, r * Math.sin(a)))));
        pts.push([p.x, p.y]);
      }
    }
    const h = convex(pts);
    this.push(`M${h.map(([x, y]) => `${f2(x)} ${f2(y)}`).join('L')}Z`, part, this.view(c).z + bias, 1, span(h));
  }
}

const circle = (p: P2) =>
  `M${f2(p.x - p.r)} ${f2(p.y)}a${f2(p.r)} ${f2(p.r)} 0 1 0 ${f2(2 * p.r)} 0a${f2(p.r)} ${f2(p.r)} 0 1 0 ${f2(-2 * p.r)} 0Z`;

const bounds = (ps: P2[]): Shape['box'] => [
  Math.min(...ps.map((p) => p.x - p.r)), Math.min(...ps.map((p) => p.y - p.r)),
  Math.max(...ps.map((p) => p.x + p.r)), Math.max(...ps.map((p) => p.y + p.r)),
];
const span = (h: [number, number][]) => bounds(h.map(([x, y]) => ({ x, y, z: 0, r: 0 })));

function convex(pts: [number, number][]): [number, number][] {
  const p = [...pts].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  const half = (list: [number, number][]) => {
    const h: [number, number][] = [];
    for (const q of list) {
      while (h.length >= 2) {
        const a = h[h.length - 2]!;
        const b = h[h.length - 1]!;
        if ((b[0] - a[0]) * (q[1] - a[1]) - (b[1] - a[1]) * (q[0] - a[0]) <= 1e-9) h.pop();
        else break;
      }
      h.push(q);
    }
    h.pop();
    return h;
  };
  return [...half(p), ...half(p.reverse())];
}

/** Draw the body as separate muscle masses so the working ones can light up. */
export function drawBody(sc: Scene, k: Skeleton) {
  const { pelvis: P, chest: C } = k;
  const depth = (p: V3) => sc.view(p).z;
  const midZ = depth(k.mid);
  const near = (p: V3) => Math.max(0, Math.min(1, 0.5 + (depth(p) - midZ) * 2.4));

  // Trunk core sits behind the surface muscles.
  const waist = lerp(k.hip, k.neck, 0.4);
  sc.hull([
    [local(k.neck, C, [0, -0.08, 0.125]), 0.078], [local(k.neck, C, [0, -0.08, -0.125]), 0.078],
    [local(k.neck, C, [0.01, -0.22, 0.09]), 0.08], [local(k.neck, C, [0.01, -0.22, -0.09]), 0.08],
    [add(waist, mul(P.r, 0.06)), 0.07], [add(waist, mul(P.r, -0.06)), 0.07],
  ], 'base', 1, -0.05);
  sc.hull([
    [add(waist, mul(P.r, 0.055)), 0.07], [add(waist, mul(P.r, -0.055)), 0.07],
    [local(k.hip, P, [0, 0, 0.085]), 0.086], [local(k.hip, P, [0, 0, -0.085]), 0.086],
  ], 'base', 1, -0.05);

  sc.limb(local(k.neck, C, [0, -0.03, 0]), 0.062, lerp(k.neck, k.head, 0.55), 0.052, 'neck', 1, -0.01);
  sc.limb(add(k.head, mul(k.headF.u, 0.025)), 0.088, local(k.head, k.headF, [0.018, -0.045, 0]), 0.066, 'skin', 1, 0.01);

  for (const s of [1, -1] as const) {
    const c = (f: number, u: number, r: number) => local(k.neck, C, [f, u, r * s]);
    const h = (f: number, u: number, r: number) => local(k.hip, P, [f, u, r * s]);
    const m = (t: number, f: number, r: number) => add(lerp(k.hip, k.neck, t), add(mul(P.f, f), mul(P.r, r * s)));
    // Surface muscles sit proud of the trunk and only show from their own side.
    const vis = (nrm: V3) => sc.view(nrm).z;
    const front = vis(C.f);
    const back = -front;
    const flank = vis(mul(C.r, s));
    const put = (show: number, fn: (b: number) => void) => { if (show > -0.55) fn(0.03 + show * 0.09); };
    put(front, (b) => sc.limb(c(0.062, -0.135, 0.058), 0.066, c(0.042, -0.1, 0.142), 0.054, 'chest', near(c(0, 0, 0.1)), b));
    put(front, (b) => sc.limb(m(0.55, 0.064, 0.034), 0.04, m(0.12, 0.054, 0.03), 0.036, 'abs', near(m(0.4, 0, 0.03)), b));
    put(Math.max(flank, front - 0.2), (b) => sc.limb(m(0.52, 0.02, 0.104), 0.04, m(0.18, 0.018, 0.096), 0.04, 'obliques', near(m(0.4, 0, 0.1)), b - 0.01));
    put(Math.max(back, flank - 0.15), (b) => sc.limb(c(-0.045, -0.13, 0.122), 0.064, m(0.34, -0.048, 0.068), 0.036, 'lats', near(c(0, 0, 0.1)), b));
    put(back, (b) => sc.limb(c(-0.064, -0.065, 0.048), 0.05, c(-0.058, -0.16, 0.046), 0.043, 'upperback', near(c(0, 0, 0.04)), b + 0.015));
    put(back + 0.35, (b) => sc.limb(c(-0.028, 0.035, 0.03), 0.042, c(-0.026, -0.022, 0.12), 0.042, 'traps', near(c(0, 0, 0.1)), b - 0.02));
    put(back, (b) => sc.limb(m(0.42, -0.058, 0.032), 0.037, m(0.1, -0.058, 0.037), 0.039, 'lowerback', near(m(0.3, 0, 0.03)), b));
    put(Math.max(back + 0.3, flank), (b) => sc.limb(h(-0.055, 0.04, 0.07), 0.076, h(-0.052, -0.045, 0.086), 0.086, 'glutes', near(h(0, 0, 0.1)), b));

    const i = s === 1 ? 0 : 1;
    const S = k.shoulder[i], E = k.elbow[i], W = k.wrist[i];
    const H = k.hipJ[i], K = k.knee[i], A = k.ankle[i];

    const na = near(lerp(S, E, 0.5));
    const ua = norm(sub(E, S));
    let flex = sub(sub(W, E), mul(ua, dot(sub(W, E), ua)));
    flex = len(flex) < 0.03 ? norm(sub(C.f, mul(ua, dot(C.f, ua)))) : norm(flex);
    const off = (p: V3, n: V3, d: number) => add(p, mul(n, d));
    sc.limb(off(lerp(S, E, 0.12), flex, -0.024), 0.054, off(lerp(S, E, 0.86), flex, -0.012), 0.037, 'triceps', na, vis(mul(flex, -1)) * 0.03);
    sc.limb(off(lerp(S, E, 0.18), flex, 0.02), 0.05, off(lerp(S, E, 0.88), flex, 0.01), 0.036, 'biceps', na, vis(flex) * 0.03);
    sc.limb(add(S, mul(C.r, 0.012 * s)), 0.072, off(lerp(S, E, 0.32), flex, 0), 0.05, 'delts', na, 0.045);
    const fa = norm(sub(W, E));
    sc.limb(lerp(E, W, 0.05), 0.046, lerp(E, W, 0.92), 0.029, 'forearms', near(lerp(E, W, 0.5)), 0.012);
    sc.limb(add(W, mul(fa, 0.018)), 0.034, add(W, mul(fa, 0.068)), 0.029, 'skin', near(W), 0.02);

    const nl = near(lerp(H, K, 0.5));
    const th = norm(sub(K, H));
    let fr = sub(sub(H, lerp(H, A, 0.5)), mul(th, dot(sub(H, lerp(H, A, 0.5)), th)));
    const bend = sub(K, lerp(H, A, len(sub(K, H)) / (len(sub(K, H)) + len(sub(A, K)))));
    fr = len(bend) > 0.03 ? norm(sub(bend, mul(th, dot(bend, th)))) : norm(sub(P.f, mul(th, dot(P.f, th))));
    const inner = mul(norm(sub(P.r, mul(th, dot(P.r, th)))), -s);
    sc.limb(off(lerp(H, K, 0.1), inner, 0.03), 0.06, off(lerp(H, K, 0.72), inner, 0.012), 0.038, 'adductors', nl, vis(inner) * 0.05 - 0.01);
    sc.limb(off(lerp(H, K, 0.14), fr, -0.036), 0.066, off(lerp(H, K, 0.9), fr, -0.018), 0.04, 'hams', nl, vis(mul(fr, -1)) * 0.05);
    sc.limb(off(lerp(H, K, 0.1), fr, 0.028), 0.077, off(lerp(H, K, 0.9), fr, 0.01), 0.049, 'quads', nl, vis(fr) * 0.05 + 0.005);
    sc.dot(off(K, fr, 0.008), 0.05, 'base', near(K), 0.012);
    const sh = norm(sub(A, K));
    let cf = norm(sub(fr, mul(sh, dot(fr, sh))));
    if (len(sub(fr, mul(sh, dot(fr, sh)))) < 0.15) cf = norm(sub(mul(th, -1), mul(sh, dot(mul(th, -1), sh))));
    const nk = near(lerp(K, A, 0.5));
    sc.limb(off(lerp(K, A, 0.06), cf, 0.004), 0.043, off(lerp(K, A, 0.96), cf, 0.004), 0.03, 'base', nk, 0);
    sc.limb(off(lerp(K, A, 0.12), cf, -0.026), 0.054, off(lerp(K, A, 0.62), cf, -0.014), 0.034, 'calves', nk, vis(mul(cf, -1)) * 0.04 + 0.004);
    const heel = k.heel[i], toe = k.toe[i];
    sc.hull([[heel, 0.03], [add(A, [0, 0, 0]), 0.031], [lerp(heel, toe, 0.72), 0.031], [toe, 0.022]], 'skin', near(A), 0.004);
  }
}

/** Draw equipment. `ph` is the clip phase, for things that spin or sway. */
export function drawEquip(sc: Brush, k: Skeleton, list: readonly Equip[], ph = 0) {
  const grip = (i: 0 | 1): V3 => {
    if (k.grip) return k.grip[i];
    const e = k.elbow[i];
    const w = k.wrist[i];
    return add(w, mul(norm(sub(w, e)), 0.045));
  };
  const gr = grip(0);
  const gl = grip(1);
  const mid = lerp(gr, gl, 0.5);

  const bar = (c: V3, ax: V3, half: number, plate: number, bare = false) => {
    sc.limb(add(c, mul(ax, half)), 0.013, add(c, mul(ax, -half)), 0.013, 'steel', 1, 0.015);
    if (bare) return;
    for (const s of [1, -1]) {
      const at = (d: number) => add(c, mul(ax, s * (half - d)));
      const out = sc.view(ax).z * s > 0 ? 0.004 : -0.004;
      sc.disc(at(0.1), ax, plate, 0.05, 'plate', 0);
      sc.disc(at(0.07), ax, plate * 0.72, 0.012, 'plate', out);
      sc.disc(at(0.05), ax, plate * 0.2, 0.03, 'steel', out * 2);
    }
  };
  const bell = (c: V3, ax: V3) => {
    const a = norm(ax);
    sc.limb(add(c, mul(a, 0.07)), 0.014, add(c, mul(a, -0.07)), 0.014, 'steel', 1, 0.03);
    for (const s of [1, -1]) sc.disc(add(c, mul(a, s * 0.1)), a, 0.058, 0.07, 'plate', 0.026);
  };
  const board = (c: V3, along: V3, up: V3, L: number, w: number, r = 0.03) => {
    const a = norm(along);
    const side = norm(cross(a, up));
    const corner = (i: number, j: number): V3 => add(add(c, mul(a, (i * L) / 2)), mul(side, (j * w) / 2));
    sc.hull([[corner(1, 1), r], [corner(1, -1), r], [corner(-1, 1), r], [corner(-1, -1), r]], 'pad', 1, -0.16);
  };

  for (const q of list) {
    switch (q.k) {
      case 'barbell': {
        const half = q.len ?? 0.72;
        const R = q.r ?? 0.19;
        if (q.at === 'back') bar(local(k.neck, k.chest, [-0.085, -0.035, 0]), k.chest.r, half, R, q.bare);
        else if (q.at === 'front') bar(local(k.neck, k.chest, [0.1, -0.04, 0]), k.chest.r, half, R, q.bare);
        else if (q.at === 'hips') bar(local(k.hip, k.pelvis, [0.12, 0.0, 0]), k.pelvis.r, half, R, q.bare);
        else bar(mid, len(sub(gr, gl)) > 0.03 ? norm(sub(gr, gl)) : k.chest.r, half, R, q.bare);
        break;
      }
      case 'dumbbells': {
        for (const i of [0, 1] as const) {
          if ((q.only === 'R' && i === 1) || (q.only === 'L' && i === 0)) continue;
          const g = i ? gl : gr;
          const arm = norm(sub(k.wrist[i], k.elbow[i]));
          let ax: V3;
          if (q.axis === 'f') ax = norm(cross(k.chest.r, arm));
          else if (q.axis === 'u') ax = k.chest.u;
          else if (q.axis === 'arm') ax = arm;
          else ax = norm(sub(k.chest.r, mul(arm, dot(k.chest.r, arm))));
          bell(g, ax);
        }
        break;
      }
      case 'goblet':
        bell(add(mid, [0, -0.02, 0]), k.chest.u);
        break;
      case 'kettlebell': {
        const hang = (g: V3, up?: boolean) => {
          const d: V3 = up ? [-0.4, -0.55, 0.1] : [0, -1, 0];
          const n = norm(d);
          sc.limb(add(g, [0, 0, 0.035]), 0.012, add(g, add(mul(n, 0.07), [0, 0, 0.03])), 0.012, 'steel', 1, 0.02);
          sc.limb(add(g, [0, 0, -0.035]), 0.012, add(g, add(mul(n, 0.07), [0, 0, -0.03])), 0.012, 'steel', 1, 0.02);
          sc.dot(add(g, mul(n, 0.145)), 0.088, 'plate', 1, 0.03);
        };
        if (q.at === 'both') { hang(gr, q.up); hang(gl, q.up); }
        else hang(q.at === 'R' ? gr : q.at === 'L' ? gl : mid, q.up);
        break;
      }
      case 'ball': {
        const c = q.at ? ([q.at[0] ?? 0, q.at[1] ?? 0, q.at[2] ?? 0] as V3) : q.feet ? lerp(k.ankle[0], k.ankle[1], 0.5) : mid;
        sc.dot(c, q.r ?? 0.12, 'plate', 1, q.at ? -0.12 : 0.01);
        break;
      }
      case 'plate':
        sc.disc(mid, k.chest.r, 0.17, 0.04, 'plate', 0.01);
        break;
      case 'bench': {
        const y = q.y ?? 0.42;
        const L = q.len ?? 1.15;
        const ang = ((q.angle ?? 0) * Math.PI) / 180;
        // Backrest runs toward -x from the hinge at q.x, raised by `angle`.
        const back: V3 = [-Math.cos(ang), Math.sin(ang), 0];
        const up: V3 = [Math.sin(ang), Math.cos(ang), 0];
        board(add([q.x, y, 0], mul(back, L / 2)), back, up, L, q.w ?? 0.24);
        if (q.seat) board([q.x + q.seat / 2, y, 0], [1, 0, 0], [0, 1, 0], q.seat, q.w ?? 0.28);
        for (const x of [q.x + (q.seat ?? 0) - 0.08, q.x - L * Math.cos(ang) + 0.12]) {
          sc.limb([x, 0.02, 0.12], 0.016, [x, y - 0.03, 0], 0.016, 'frame', 1, -0.2);
          sc.limb([x, 0.02, -0.12], 0.016, [x, y - 0.03, 0], 0.016, 'frame', 1, -0.2);
        }
        if (ang > 0.2) sc.limb([q.x - L * 0.45 * Math.cos(ang), y - 0.02, 0], 0.016, add([q.x, y, 0], mul(back, L * 0.7)), 0.016, 'frame', 1, -0.22);
        break;
      }
      case 'box': {
        const d = (q.d ?? 0.5) / 2;
        const w = (q.w ?? 0.6) / 2;
        const z = q.z ?? 0;
        const c = (i: number, y: number, j: number): V3 => [q.x + i * d, y, z + j * w];
        sc.poly([c(1, 0, 1), c(1, q.h, 1), c(-1, q.h, 1), c(-1, 0, 1)], 'wood', -0.6, 0.55);
        sc.poly([c(1, 0, 1), c(1, q.h, 1), c(1, q.h, -1), c(1, 0, -1)], 'wood', -0.6, 0.2);
        sc.poly([c(1, q.h, 1), c(1, q.h, -1), c(-1, q.h, -1), c(-1, q.h, 1)], 'wood', -0.59, 1);
        break;
      }
      case 'pad': {
        const a = q.a as V3;
        const b = q.b as V3;
        const w = (q.w ?? 0.3) / 2;
        const r = q.r ?? 0.03;
        sc.hull([[add(a, [0, 0, w]), r], [add(a, [0, 0, -w]), r], [add(b, [0, 0, w]), r], [add(b, [0, 0, -w]), r]], 'pad', 1, -0.14);
        break;
      }
      case 'cable': {
        const from = q.from as V3;
        if (q.post !== false) {
          const base: V3 = [from[0] + Math.sign(from[0] || 1) * 0.06, 0, from[2]];
          sc.limb([base[0], 0.02, base[2]], 0.028, [base[0], Math.max(2.1, from[1] + 0.08), base[2]], 0.028, 'frame', 1, -0.5);
        }
        sc.dot(from, 0.035, 'steel', 1, -0.3);
        const run = (to: V3) => sc.line([from, to], 0.009, 'cable', -0.02);
        if (q.to === 'each') {
          run(gr);
          const other: V3 = [from[0], from[1], -from[2]];
          sc.dot(other, 0.035, 'steel', 1, -0.3);
          sc.line([other, gl], 0.009, 'cable', -0.02);
        } else if (q.to === 'ankleR') run(k.ankle[0]);
        else if (q.to === 'ankleL') run(k.ankle[1]);
        else run(q.to === 'R' ? gr : q.to === 'L' ? gl : mid);
        if (q.bar) bar(mid, k.chest.r, q.bar, 0, true);
        break;
      }
      case 'band': {
        const w = 0.016;
        const from = q.from;
        if (from === 'hands') sc.line([gr, gl], w, 'band', 0.05);
        else if (from === 'knees') sc.line([k.knee[0], k.knee[1]], 0.022, 'band', 0.12);
        else if (from === 'ankles') sc.line([k.ankle[0], k.ankle[1]], 0.02, 'band', 0.05);
        else if (from === 'feet') {
          if (q.to !== 'L') sc.line([k.toe[0], gr], w, 'band', 0.05);
          if (q.to !== 'R') sc.line([k.toe[1], gl], w, 'band', 0.05);
        } else {
          const a = from as V3;
          sc.dot(a, 0.025, 'steel', 1, -0.3);
          if (q.to === 'ankleR') sc.line([a, k.ankle[0]], w, 'band', 0.02);
          else if (q.to === 'ankleL') sc.line([a, k.ankle[1]], w, 'band', 0.02);
          else {
            if (q.to !== 'L') sc.line([a, gr], w, 'band', 0.02);
            if (q.to !== 'R') sc.line([a, gl], w, 'band', 0.02);
          }
        }
        break;
      }
      case 'bar': {
        const w = q.w ?? 0.62;
        const x = q.x ?? 0;
        sc.limb([x, q.y, w], 0.016, [x, q.y, -w], 0.016, 'steel', 1, 0.02);
        for (const s of [1, -1]) sc.limb([x, q.y, w * s], 0.022, [x, 0.02, w * s], 0.022, 'frame', 1, -0.3);
        break;
      }
      case 'rails':
        for (const s of [0.24, -0.24]) {
          sc.limb([q.x - 0.45, q.y, s], 0.016, [q.x + 0.35, q.y, s], 0.016, 'steel', 1, 0.01);
          sc.limb([q.x - 0.4, q.y, s], 0.018, [q.x - 0.4, 0.02, s], 0.018, 'frame', 1, -0.2);
          sc.limb([q.x + 0.3, q.y, s], 0.018, [q.x + 0.3, 0.02, s], 0.018, 'frame', 1, -0.2);
        }
        break;
      case 'wall':
        sc.poly([[q.x, 0, 0.75], [q.x, 2.1, 0.75], [q.x, 2.1, -0.75], [q.x, 0, -0.75]], 'floor', -2, 1);
        break;
      case 'mat': {
        const z = q.z ?? 0.36;
        sc.poly([[q.x0, 0, z], [q.x1, 0, z], [q.x1, 0, -z], [q.x0, 0, -z]], 'floor', -3, 1);
        break;
      }
      case 'roller': {
        const c = q.at as V3;
        sc.limb(add(c, [0, 0, 0.24]), 0.07, add(c, [0, 0, -0.24]), 0.07, 'wood', 0.7, -0.15);
        break;
      }
      case 'wheel':
        sc.disc([mid[0], 0.09, 0], [0, 0, 1], 0.09, 0.05, 'plate', 0.02);
        sc.limb([mid[0], 0.09, 0.14], 0.014, [mid[0], 0.09, -0.14], 0.014, 'steel', 1, 0.02);
        break;
      case 'rope': {
        const a = ph * Math.PI * 2 * (q.spin === false ? 0 : 1);
        const pts: V3[] = [];
        for (let i = 0; i <= 18; i++) {
          const u = i / 18;
          const b = lerp(gr, gl, u);
          const r = Math.sin(u * Math.PI) * 1.02;
          pts.push(add(b, [Math.sin(a) * r * 0.85, -Math.cos(a) * r, 0]));
        }
        sc.line(pts, 0.012, 'band', Math.sin(a) > 0 ? 0.3 : -0.3);
        break;
      }
      case 'ropes':
        for (const [g, s, o] of [[gr, 1, 0], [gl, -1, Math.PI]] as const) {
          const pts: V3[] = [];
          for (let i = 0; i <= 16; i++) {
            const u = i / 16;
            pts.push([
              g[0] + u * 1.35,
              Math.max(0.02, g[1] * (1 - u) ** 1.6 + Math.sin(u * 11 - ph * Math.PI * 2 + o) * 0.11 * (1 - u)),
              g[2] * (1 - u) + s * 0.12 * u,
            ]);
          }
          sc.line(pts, 0.026, 'band', 0);
        }
        break;
      case 'landmine': {
        // Pivot in front for presses, behind the lifter for T-bar rows.
        const pivot: V3 = q.back ? [-1.0, 0.05, 0] : [1.15, 0.05, 0];
        const g = len(sub(gr, gl)) < 0.3 ? mid : gr;
        const way = norm(sub(g, pivot));
        sc.limb(pivot, 0.016, add(g, mul(way, q.back ? 0.24 : 0.06)), 0.02, 'steel', 1, q.back ? -0.16 : 0.01);
        sc.disc(add(g, mul(way, q.back ? 0.16 : -0.16)), way, 0.15, 0.05, 'plate', 0);
        break;
      }
      case 'sled': {
        const x = q.x;
        sc.limb([x, 0.05, 0.22], 0.03, [x + 0.7, 0.05, 0.22], 0.03, 'steel', 1, -0.1);
        sc.limb([x, 0.05, -0.22], 0.03, [x + 0.7, 0.05, -0.22], 0.03, 'steel', 1, -0.1);
        sc.limb([x + 0.05, 0.05, 0.22], 0.018, [x + 0.02, 1.0, 0.22], 0.018, 'steel', 1, 0);
        sc.limb([x + 0.05, 0.05, -0.22], 0.018, [x + 0.02, 1.0, -0.22], 0.018, 'steel', 1, 0);
        for (const o of [0, 0.06, 0.12]) sc.disc([x + 0.4, 0.1 + o, 0], [0, 1, 0], 0.2, 0.05, 'plate', -0.05 + o / 10);
        break;
      }
      case 'bike': {
        const hub: V3 = [0.12, 0.3, 0];
        sc.disc([0.62, 0.3, 0], [0, 0, 1], 0.27, 0.05, 'plate', -0.2);
        sc.limb(hub, 0.022, [-0.12, 0.92, 0], 0.022, 'frame', 1, -0.12);
        sc.limb(hub, 0.022, [0.5, 0.95, 0], 0.022, 'frame', 1, -0.12);
        sc.limb([0.62, 0.3, 0], 0.02, [0.5, 1.02, 0], 0.02, 'frame', 1, -0.12);
        sc.limb([-0.22, 0.94, 0], 0.045, [-0.02, 0.96, 0], 0.028, 'pad', 1, -0.05);
        sc.limb([0.52, 1.05, 0.2], 0.016, [0.52, 1.05, -0.2], 0.016, 'steel', 1, 0.02);
        for (const i of [0, 1] as const) {
          const p: V3 = [k.ankle[i][0] + 0.07, k.ankle[i][1] - 0.075, k.ankle[i][2]];
          sc.limb([hub[0], hub[1], p[2] * 0.7], 0.012, p, 0.012, 'steel', 1, 0.02);
        }
        break;
      }
      case 'erg': {
        sc.limb([-0.75, 0.32, 0], 0.03, [0.85, 0.24, 0], 0.03, 'frame', 1, -0.15);
        sc.disc([1.0, 0.38, 0], [0, 0, 1], 0.26, 0.12, 'plate', -0.1);
        sc.limb([k.hip[0] - 0.1, 0.37, 0], 0.035, [k.hip[0] + 0.1, 0.37, 0], 0.035, 'pad', 1, -0.05);
        sc.line([[1.0, 0.55, 0], mid], 0.01, 'cable', 0);
        sc.limb(add(mid, [0, 0, 0.24]), 0.014, add(mid, [0, 0, -0.24]), 0.014, 'steel', 1, 0.03);
        break;
      }
      case 'treadmill': {
        const up = q.incline ?? 0;
        sc.hull([[[-0.75, -0.045, 0.28], 0.03], [[-0.75, -0.045, -0.28], 0.03], [[0.7, -0.045 + up, 0.28], 0.03], [[0.7, -0.045 + up, -0.28], 0.03]], 'frame', 1, -2);
        for (const s of [0.28, -0.28]) sc.limb([0.68, up, s], 0.02, [0.62, 1.05 + up, s], 0.02, 'frame', 1, -0.2);
        sc.limb([0.62, 1.05 + up, 0.28], 0.03, [0.62, 1.05 + up, -0.28], 0.03, 'frame', 1, -0.1);
        break;
      }
      case 'platform': {
        const d = norm(q.dir as V3);
        const [r, l] = k.ankle; const c = add(Math.abs(r[1] - l[1]) > 0.2 ? [...(r[1] > l[1] ? r : l).slice(0, 2), 0] as unknown as V3 : lerp(r, l, 0.5), mul(d, 0.1)); // One leg can work while the other rests on the floor.
        const up: V3 = [-d[1], d[0], 0];
        const w: V3 = [0, 0, 0.3];
        sc.hull([1, -1].flatMap((i) => [1, -1].map((j): [V3, number] => [add(add(c, mul(up, 0.2 * i)), mul(w, j)), 0.018])), 'frame', 1, -0.05);
        sc.limb(add(c, mul(d, 0.02)), 0.022, add(c, mul(d, 0.42)), 0.022, 'frame', 1, -0.3);
        break;
      }
      case 'backpad': {
        const at = (u: number, r: number) => local(k.hip, k.pelvis, [-0.14, u, r]);
        sc.hull([[at(-0.05, 0.13), 0.03], [at(-0.05, -0.13), 0.03], [at(0.62, 0.13), 0.03], [at(0.62, -0.13), 0.03]], 'pad', 1, -0.16);
        for (const s of [1, -1]) sc.limb(local(k.neck, k.chest, [-0.12, 0.05, 0.13 * s]), 0.035, local(k.neck, k.chest, [0.08, 0.04, 0.13 * s]), 0.035, 'pad', 1, 0.05);
        break;
      }
      case 'smith':
        for (const s of [0.62, -0.62]) sc.limb([0.02, 0.02, s], 0.022, [0.02, 2.05, s], 0.022, 'frame', 1, -0.3);
        break;
      case 'trapbar': {
        const y = mid[1] - 0.02;
        const x = mid[0];
        const w = Math.abs(gr[2]) + 0.02;
        const p = (i: number, z: number): V3 => [x + i, y, z];
        sc.limb(p(0.12, w), 0.013, p(-0.12, w), 0.013, 'steel', 1, 0.02);
        sc.limb(p(0.12, -w), 0.013, p(-0.12, -w), 0.013, 'steel', 1, 0.02);
        for (const s of [1, -1]) {
          sc.limb(p(0.12, w * s), 0.013, p(0.3, 0.12 * s), 0.013, 'steel', 1, s * 0.02);
          sc.limb(p(-0.12, w * s), 0.013, p(-0.3, 0.12 * s), 0.013, 'steel', 1, s * 0.02);
          bar(p(0, s * (w + 0.2)), [0, 0, 1], 0.2, 0, true);
          sc.disc(p(0, s * (w + 0.26)), [0, 0, 1], 0.19, 0.05, 'plate', 0);
        }
        sc.limb(p(0.3, 0.12), 0.013, p(0.3, -0.12), 0.013, 'steel');
        sc.limb(p(-0.3, 0.12), 0.013, p(-0.3, -0.12), 0.013, 'steel');
        break;
      }
      case 'shinpad': {
        const out = (i: 0 | 1, z: number): V3 => {
          const shin = norm(sub(k.ankle[i], k.knee[i]));
          const n = norm(cross(k.pelvis.r, shin));
          return add(add(k.ankle[i], mul(shin, -0.04)), add(mul(n, q.side === 'front' ? 0.075 : -0.075), [0, 0, z]));
        };
        const one = Math.abs(k.ankle[0][1] - k.ankle[1][1]) > 0.12 ? (k.ankle[0][1] > k.ankle[1][1] ? 0 : 1) : -1;
        if (one >= 0) sc.limb(out(one as 0 | 1, 0.09), 0.042, out(one as 0 | 1, -0.09), 0.042, 'pad', 1, 0.05); else
        sc.limb(out(0, 0.09), 0.042, out(1, -0.09), 0.042, 'pad', 1, 0.05);
        break;
      }
      case 'handles': {
        const f = q.from as V3;
        for (const [g, s] of [[gr, 1], [gl, -1]] as const) {
          sc.limb([f[0], f[1], f[2] * s], 0.018, g, 0.016, 'frame', 1, -0.12);
          sc.limb(add(g, [0, 0.055, 0]), 0.016, add(g, [0, -0.055, 0]), 0.016, 'steel', 1, 0.03);
        }
        break;
      }
      case 'loopband': {
        for (const s of [0.05, -0.05]) sc.line([[0, q.y, s], add(lerp(k.ankle[0], k.ankle[1], 0.5), [0.03, -0.06, s])], 0.016, 'band', 0.02);
        break;
      }
      case 'straps': {
        const f = q.from as V3;
        sc.line([[f[0], f[1], f[2]], gr], 0.012, 'cable', 0);
        sc.line([[f[0], f[1], -f[2]], gl], 0.012, 'cable', 0);
        for (const g of [gr, gl]) sc.limb(add(g, [0, 0, 0.05]), 0.016, add(g, [0, 0, -0.05]), 0.016, 'steel', 1, 0.03);
        break;
      }
      case 'doorframe':
        for (const s of [0.5, -0.5]) sc.hull([[[-0.02, 0, s], 0.03], [[-0.02, 2.05, s], 0.03], [[0.06, 0, s], 0.03], [[0.06, 2.05, s], 0.03]], 'frame', 1, -0.4);
        break;
      case 'climber':
        for (const i of [0, 1] as const) {
          const a = k.ankle[i];
          sc.hull([[[a[0] - 0.1, a[1] - 0.085, a[2] + 0.07], 0.014], [[a[0] - 0.1, a[1] - 0.085, a[2] - 0.07], 0.014], [[a[0] + 0.2, a[1] - 0.085, a[2] + 0.07], 0.014], [[a[0] + 0.2, a[1] - 0.085, a[2] - 0.07], 0.014]], 'frame', 1, -0.1);
          sc.limb([a[0] + 0.15, a[1] - 0.09, a[2]], 0.012, [0.62, 0.12, a[2]], 0.012, 'steel', 1, -0.15);
        }
        sc.limb([0.6, 0.02, 0], 0.03, [0.5, 1.5, 0], 0.026, 'frame', 1, -0.25);
        for (const s of [0.24, -0.24]) sc.limb([-0.1, 1.06, s], 0.016, [0.5, 1.12, s], 0.016, 'steel', 1, 0);
        break;
      case 'elliptical':
        sc.disc([-0.55, 0.34, 0], [0, 0, 1], 0.28, 0.08, 'plate', -0.25);
        for (const i of [0, 1] as const) {
          const a = k.ankle[i];
          sc.limb([a[0] - 0.1, a[1] - 0.095, a[2]], 0.026, [a[0] + 0.18, a[1] - 0.095, a[2]], 0.026, 'frame', 1, -0.05);
          sc.limb([a[0] - 0.1, a[1] - 0.095, a[2]], 0.014, [-0.55, 0.34, a[2]], 0.014, 'steel', 1, -0.1);
          sc.limb([0.48, 0.2, a[2] * 2.2], 0.016, k.wrist[i], 0.016, 'steel', 1, -0.02);
        }
        sc.limb([0.55, 0.02, 0], 0.03, [0.48, 1.35, 0], 0.024, 'frame', 1, -0.25);
        break;
      case 'post':
        sc.limb(q.a as V3, 0.022, q.b as V3, 0.022, 'frame', 1, -0.22);
        break;
      case 'steps':
        for (let i = 0; i < 4; i++) {
          const x = -0.25 + i * 0.3;
          const y = 0.02 + i * 0.2;
          sc.hull([[[x, y, 0.3], 0.012], [[x, y, -0.3], 0.012], [[x + 0.3, y, 0.3], 0.012], [[x + 0.3, y, -0.3], 0.012]], 'frame', 1, -1.5);
          sc.poly([[x + 0.3, y, 0.3], [x + 0.3, y, -0.3], [x + 0.3, y + 0.2, -0.3], [x + 0.3, y + 0.2, 0.3]], 'wood', -1.6, 0.3);
        }
        break;
    }
  }
}
