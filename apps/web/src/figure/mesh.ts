import type { Brush, Part } from '@tensile/core/motion/draw.ts';
import { add, cross, dot, len, mul, norm, sub, type V3 } from '@tensile/core/motion/vec.ts';

export type Paint = (part: Part) => readonly [number, number, number, number];

/** Collects equipment as solid triangles: position, normal, then colour and shine. */
export class Solids implements Brush {
  data = new Float32Array(10 * 3 * 4000); count = 0; private paint: Paint;
  constructor(paint: Paint) { this.paint = paint; }
  reset() { this.count = 0; }
  view() { return { z: 0 }; }
  private v(p: V3, n: V3, c: readonly number[]) { let o = this.count * 10; if (o + 10 > this.data.length) { const d = new Float32Array(this.data.length * 2); d.set(this.data); this.data = d; } const a = this.data; a[o++] = p[0]; a[o++] = p[1]; a[o++] = p[2]; a[o++] = n[0]; a[o++] = n[1]; a[o++] = n[2]; a[o++] = c[0]!; a[o++] = c[1]!; a[o++] = c[2]!; a[o] = c[3]!; this.count++; }
  private tri(a: V3, b: V3, c: V3, n: V3, m: V3, k: V3, col: readonly number[]) { this.v(a, n, col); this.v(b, m, col); this.v(c, k, col); }
  private flat(a: V3, b: V3, c: V3, col: readonly number[]) { const n = norm(cross(sub(b, a), sub(c, a))); this.tri(a, b, c, n, n, n, col); }
  /** A surface of revolution: rings of [distance along, radius, normal along, normal out]. */
  private lathe(o: V3, ax: V3, rings: readonly (readonly [number, number, number, number])[], col: readonly number[], seg = 14) {
    const e1 = norm(cross(ax, Math.abs(ax[1]) > 0.9 ? [1, 0, 0] : [0, 1, 0])); const e2 = cross(ax, e1); const dirs: V3[] = []; for (let i = 0; i <= seg; i++) { const t = (i / seg) * Math.PI * 2; dirs.push(add(mul(e1, Math.cos(t)), mul(e2, Math.sin(t)))); }
    const p = (r: readonly number[], d: V3): V3 => add(add(o, mul(ax, r[0]!)), mul(d, r[1]!)); const n = (r: readonly number[], d: V3): V3 => add(mul(ax, r[2]!), mul(d, r[3]!));
    for (let j = 0; j + 1 < rings.length; j++) { const a = rings[j]!, b = rings[j + 1]!; for (let i = 0; i < seg; i++) { const d = dirs[i]!, e = dirs[i + 1]!; if (a[1] > 1e-5) this.tri(p(a, d), p(b, d), p(a, e), n(a, d), n(b, d), n(a, e), col); if (b[1] > 1e-5) this.tri(p(a, e), p(b, d), p(b, e), n(a, e), n(b, d), n(b, e), col); } }
  }
  limb(a: V3, ra: number, b: V3, rb: number, part: Part) {
    const l = len(sub(b, a)); if (l < 1e-4) return this.dot(a, Math.max(ra, rb), part); const s = Math.max(-0.95, Math.min(0.95, (ra - rb) / l)); const c = Math.sqrt(1 - s * s); const rings: [number, number, number, number][] = []; const th = Math.asin(s);
    for (let i = 0; i <= 3; i++) { const t = -Math.PI / 2 + ((th + Math.PI / 2) * i) / 3; rings.push([ra * Math.sin(t), ra * Math.cos(t), Math.sin(t), Math.cos(t)]); } rings[3] = [ra * s, ra * c, s, c]; for (let i = 0; i <= 3; i++) { const t = th + ((Math.PI / 2 - th) * i) / 3; rings.push([l + rb * Math.sin(t), rb * Math.cos(t), Math.sin(t), Math.cos(t)]); }
    this.lathe(a, mul(sub(b, a), 1 / l), rings, this.paint(part), ra > 0.03 ? 18 : 12);
  }
  dot(a: V3, r: number, part: Part) { const rings: [number, number, number, number][] = []; for (let i = 0; i <= 10; i++) { const t = -Math.PI / 2 + (Math.PI * i) / 10; rings.push([r * Math.sin(t), r * Math.cos(t), Math.sin(t), Math.cos(t)]); } this.lathe(a, [0, 1, 0], rings, this.paint(part), 22); }
  disc(c: V3, axis: V3, r: number, thick: number, part: Part) {
    if (part === 'plate' && thick < 0.02) return; // The raised ring the flat drawing adds; plates here already have one.
    const h = thick / 2, b = Math.min(0.008, h * 0.6, r * 0.2), q = Math.SQRT1_2; const col = this.paint(part); const big = r > 0.12 && part === 'plate';
    const face = (s: 1 | -1): [number, number, number, number][] => big ? [[s * h * 0.55, 0, s, 0], [s * h * 0.55, r * 0.74, s, 0], [s * h * 0.55, r * 0.74, 0, -1], [s * h, r * 0.8, 0, -1], [s * h, r * 0.8, s, 0], [s * h, r - b, s, 0]] : [[s * h, 0, s, 0], [s * h, r - b, s, 0]];
    this.lathe(c, norm(axis), [...face(-1), [-h, r - b, -q, q], [-h + b, r, 0, 1], [h - b, r, 0, 1], [h, r - b, q, q], ...face(1).reverse()], col, 40);
  }
  line(ps: V3[], w: number, part: Part) { for (let i = 0; i + 1 < ps.length; i++) this.limb(ps[i]!, w / 2, ps[i + 1]!, w / 2, part); }
  poly(ps: V3[], part: Part) { const c = this.paint(part); for (let i = 1; i + 1 < ps.length; i++) this.flat(ps[0]!, ps[i]!, ps[i + 1]!, c); }
  /** A box with softened edges. */
  block(c: V3, hx: number, hy: number, hz: number, part: Part) { const r = Math.min(0.012, hy * 0.7); const col = this.paint(part); const h = [hx, hy, hz]; const quad = (p: V3[]) => { const m = cross(sub(p[1]!, p[0]!), sub(p[2]!, p[0]!)); const q = dot(m, sub(p[0]!, c)) < 0 ? [...p].reverse() : p; this.flat(q[0]!, q[1]!, q[2]!, col); if (q.length > 3) this.flat(q[0]!, q[2]!, q[3]!, col); };
    // A corner has three points, one on each face that meets there.
    const at = (s: readonly number[], ax: number): V3 => [0, 1, 2].map((i) => c[i]! + s[i]! * (h[i]! - (i === ax ? 0 : r))) as unknown as V3; const S = [1, -1];
    for (let ax = 0; ax < 3; ax++) { const u = (ax + 1) % 3, w = (ax + 2) % 3; const k = (a: number, b: number, d: number) => { const s = [0, 0, 0]; s[ax] = a; s[u] = b; s[w] = d; return s; }; for (const a of S) quad([at(k(a, 1, 1), ax), at(k(a, 1, -1), ax), at(k(a, -1, -1), ax), at(k(a, -1, 1), ax)]); for (const b of S) for (const d of S) quad([at(k(1, b, d), u), at(k(-1, b, d), u), at(k(-1, b, d), w), at(k(1, b, d), w)]); }
    for (const a of S) for (const b of S) for (const d of S) quad([at([a, b, d], 0), at([a, b, d], 1), at([a, b, d], 2)]); }
  hull(ps: [V3, number][], part: Part) {
    const c = this.paint(part); const pts: V3[] = []; const o = ps.reduce<V3>((s, [p]) => add(s, mul(p, 1 / ps.length)), [0, 0, 0]);
    for (const [p, r] of ps) for (let j = 0; j <= 6; j++) { const t = -Math.PI / 2 + (Math.PI * j) / 6; const m = j % 6 ? 10 : 1; for (let i = 0; i < m; i++) { const a = (i / m) * Math.PI * 2 + 0.31; pts.push([p[0] + r * Math.cos(t) * Math.cos(a), p[1] + r * Math.sin(t), p[2] + r * Math.cos(t) * Math.sin(a)]); } }
    // Large faces come out flat and edges come out rounded, because every triangle keeps its own normal.
    for (const [x, y, z] of hull3(pts, o)) this.flat(pts[x]!, pts[y]!, pts[z]!, c);
  }
}

/** Convex hull, adding one point at a time. Small sets only. */
function hull3(raw: V3[], inside: V3): [number, number, number][] {
  const pts = raw.map((p, i): V3 => [p[0] + Math.sin(i * 12.9) * 1e-6, p[1] + Math.sin(i * 78.2) * 1e-6, p[2] + Math.sin(i * 37.7) * 1e-6]);
  type F = { a: number; b: number; c: number; n: V3; d: number }; const face = (a: number, b: number, c: number): F => { const n = cross(sub(pts[b]!, pts[a]!), sub(pts[c]!, pts[a]!)); const d = dot(n, pts[a]!); return dot(n, inside) > d ? { a, b: c, c: b, n: mul(n, -1), d: -d } : { a, b, c, n, d }; };
  // Start from four points spread far apart.
  const far = (f: (p: V3) => number) => pts.reduce((m, p, i) => (f(p) > f(pts[m]!) ? i : m), 0); const i0 = far((p) => p[0] + p[1] * 0.1), i1 = far((p) => len(sub(p, pts[i0]!))); const e = sub(pts[i1]!, pts[i0]!); const i2 = far((p) => len(cross(sub(p, pts[i0]!), e))); const n = cross(e, sub(pts[i2]!, pts[i0]!)); const i3 = far((p) => Math.abs(dot(sub(p, pts[i0]!), n)));
  inside = mul(add(add(pts[i0]!, pts[i1]!), add(pts[i2]!, pts[i3]!)), 0.25); let fs = [face(i0, i1, i2), face(i0, i1, i3), face(i0, i2, i3), face(i1, i2, i3)];
  pts.forEach((p, i) => {
    if (i === i0 || i === i1 || i === i2 || i === i3) return; const edges = new Map<number, [number, number]>(); const keep: F[] = [];
    for (const f of fs) { if (dot(f.n, p) <= f.d + 1e-12) { keep.push(f); continue; } for (const [a, b] of [[f.a, f.b], [f.b, f.c], [f.c, f.a]] as const) { const back = b * 1000 + a; if (edges.has(back)) edges.delete(back); else edges.set(a * 1000 + b, [a, b]); } }
    if (keep.length === fs.length) return; for (const [a, b] of edges.values()) keep.push(face(a, b, i)); fs = keep;
  });
  return fs.map((f) => [f.a, f.b, f.c]);
}
