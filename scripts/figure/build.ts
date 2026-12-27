/** Turns the distance field into the mesh the site draws: node scripts/figure/build.ts [cell in mm] */
import { mkdirSync, writeFileSync } from 'node:fs';
import { gzipSync } from 'node:zlib';
import { body, BUILDS, D, J, type Fn, type P } from './shape.ts';
import { PARTS } from '../../packages/core/src/motion/body.ts';

const cell = Number(process.argv[2] ?? 8) / 1000; const out = process.argv[3] ?? 'apps/web/src/figure/body.bin';
const lo: P = [-0.16, -0.02, -0.86], hi: P = [0.24, 1.84, 0.86]; const n = [0, 1, 2].map((i) => Math.ceil((hi[i]! - lo[i]!) / cell) + 1) as P;
// The middle of the body runs through the middle of a row of cells, so the two halves are exact mirrors and only one is stored.
lo[2] = -1.5 * cell; n[2] = Math.ceil(hi[2] / cell) + 3;
const at = (i: number, j: number, k: number) => i + n[0] * (j + n[1] * k);
const shape = body(BUILDS[0]!); const f = shape.all;

// Sample in blocks, and skip the ones that are plainly empty or plainly inside.
const g = new Float32Array(n[0] * n[1] * n[2]).fill(1); const B = 5;
for (let k = 0; k < n[2]; k += B) for (let j = 0; j < n[1]; j += B) for (let i = 0; i < n[0]; i += B) {
  const c = f(lo[0] + (i + B / 2) * cell, lo[1] + (j + B / 2) * cell, lo[2] + (k + B / 2) * cell); const skip = Math.abs(c) > B * cell * 1.7 + 0.02;
  for (let c2 = k; c2 < Math.min(k + B, n[2]); c2++) for (let b = j; b < Math.min(j + B, n[1]); b++) for (let a = i; a < Math.min(i + B, n[0]); a++) g[at(a, b, c2)] = skip ? c : f(lo[0] + a * cell, lo[1] + b * cell, lo[2] + c2 * cell);
}
// Naive surface nets.
const vert = new Int32Array(g.length).fill(-1); const pos: P[] = []; const tri: number[] = [];
for (let k = 0; k + 1 < n[2]; k++) for (let j = 0; j + 1 < n[1]; j++) for (let i = 0; i + 1 < n[0]; i++) {
  let count = 0; const s: P = [0, 0, 0]; const v = (a: number) => g[at(i + (a & 1), j + ((a >> 1) & 1), k + (a >> 2))]!;
  for (let a = 0; a < 8; a++) for (const bit of [1, 2, 4]) { if (a & bit) continue; const p = v(a), q = v(a | bit); if (p < 0 === q < 0) continue; const t = p / (p - q); count++; s[0] += (a & 1) + (bit === 1 ? t : 0); s[1] += ((a >> 1) & 1) + (bit === 2 ? t : 0); s[2] += (a >> 2) + (bit === 4 ? t : 0); }
  if (count) { vert[at(i, j, k)] = pos.length; pos.push([lo[0] + (i + s[0] / count) * cell, lo[1] + (j + s[1] / count) * cell, lo[2] + (k + s[2] / count) * cell]); }
}
const step = [at(1, 0, 0), at(0, 1, 0), at(0, 0, 1)];
for (let k = 2; k + 1 < n[2]; k++) for (let j = 1; j + 1 < n[1]; j++) for (let i = 1; i + 1 < n[0]; i++) for (let ax = 0; ax < 3; ax++) {
  const c = at(i, j, k); if (ax === 2 && k < 2) continue; const a = g[c]!, b = g[c + step[ax]!]!; if (a < 0 === b < 0) continue; const u = step[(ax + 1) % 3]!, v = step[(ax + 2) % 3]!;
  const q = [vert[c - u - v]!, vert[c - v]!, vert[c]!, vert[c - u]!]; if (q.some((x) => x < 0)) throw new Error('hole'); const [q0, q1, q2, q3] = (a < 0 ? q : [...q].reverse()) as [number, number, number, number]; tri.push(q0, q1, q2, q0, q2, q3);
}
const grad = (fn: Fn, p: P, e: number): P => { const x = fn(p[0] + e, p[1], p[2]) - fn(p[0] - e, p[1], p[2]), y = fn(p[0], p[1] + e, p[2]) - fn(p[0], p[1] - e, p[2]), z = fn(p[0], p[1], p[2] + e) - fn(p[0], p[1], p[2] - e); const l = Math.hypot(x, y, z) || 1; return [x / l, y / l, z / l]; };
const settle = (fn: Fn, p: P, times: number) => { let q = p; for (let i = 0; i < times; i++) { const d = fn(...q); const m = grad(fn, q, 0.0015); const s = Math.max(-0.02, Math.min(0.02, d)) * 0.9; q = [q[0] - m[0] * s, q[1] - m[1] * s, q[2] - m[2] * s]; } return q; };
const middle = pos.map((p) => Math.abs(p[2]) < cell * 0.499); const flat0 = (p: P, i: number): P => (middle[i] ? [p[0], p[1], 0] : p);
const P0 = pos.map((p, i) => flat0(settle(f, flat0(p, i), 3), i)); const N0 = P0.map((p) => grad(f, p, 0.0022));
const g2 = body(BUILDS[1]!).all; const P1 = P0.map((p, i) => flat0(settle(g2, p, 7), i)); const N1 = P1.map((p) => grad(g2, p, 0.0022));
const shade = (fn: Fn, p: P, m: P) => { let a = 0; for (const [d, w] of [[0.015, 0.4], [0.035, 0.35], [0.07, 0.25]] as const) a += w * Math.max(0, Math.min(1, fn(p[0] + m[0] * d, p[1] + m[1] * d, p[2] + m[2] * d) / d)); return Math.min(1, a); };

// ---- What moves each point ----
const BONE = { pelvis: 0, waist: 1, chest: 2, neck: 3, head: 4, shoulder: 5, arm0: 6, arm1: 7, elbow: 8, fore: 9, twist: 10, hand: 11, finger: 12, tip: 13, hip: 14, leg0: 15, leg1: 16, knee: 17, shin: 18, foot: 19, toe: 20 }; const L = 16;
const st = (a: number, b: number, x: number) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
/** Weights along a chain of bones as one number goes from 0 to the last. */
const chain = (ids: number[], u: number): [number, number][] => { const t = Math.max(0, Math.min(ids.length - 1, u)); const i = Math.min(ids.length - 2, Math.floor(t)); return [[ids[i]!, 1 - (t - i)], [ids[i + 1]!, t - i]]; };
const weights = (p: P): [number, number][] => {
  const [x, y, z] = p; const a = Math.abs(z); const o = z < 0 ? L : 0; const w = new Map<number, number>(); const put = (l: [number, number][], k: number) => { for (const [b, v] of l) if (v * k > 0) w.set(b, (w.get(b) ?? 0) + v * k); };
  const t = (y - J.S[1]) * D[1] + (a - J.S[2]) * D[2]; const way = (y - J.S[1]) * D[2] - (a - J.S[2]) * D[1]; const off = Math.hypot(x, way);
  const arm = off > 0.125 ? 0 : t > 0.16 ? 1 : st(-0.055, 0.075, t - Math.max(0, -way - 0.045) * 1.7 - Math.max(0, way - 0.075) * 0.6 + (y > 1.4 ? (y - 1.4) * 0.35 : 0)) * (a > 0.08 ? 1 : 0);
  const legLine = 0.955 - y - (x < 0 ? -x * 0.35 : -x * 0.25) + (a - 0.095) * 0.25; const leg = y > 1.1 || arm > 0 ? 0 : st(-0.07, 0.11, legLine);
  const trunk = y > 1.4 && a < 0.12 ? chain([BONE.chest, BONE.neck, BONE.head], 2 * st(1.455, 1.6, y - (x > 0.03 ? -(x - 0.03) * 0.6 : 0) + (x < -0.03 ? 0.02 : 0))) : chain([BONE.pelvis, BONE.waist, BONE.chest], 2 * st(1.0, 1.24, y));
  if (arm > 0) {
    const e = t - 0.285, wr = t - 0.535; let own: [number, number][];
    if (e < -0.05) own = chain([BONE.arm0, BONE.arm1], st(0.05, 0.22, t)); else if (e < 0.05) own = chain([BONE.arm1, BONE.elbow, BONE.fore], 2 * st(-0.048, 0.048, e)); else if (wr < -0.02) own = chain([BONE.fore, BONE.twist], st(0.06, 0.215, e)); else if (wr < 0.03) own = chain([BONE.twist, BONE.hand], st(-0.02, 0.025, wr));
    else { const thumb = x > 0.0375 && wr < 0.12; own = thumb ? [[BONE.hand, 1]] : wr < 0.105 ? chain([BONE.hand, BONE.finger], st(0.07, 0.092, wr)) : chain([BONE.finger, BONE.tip], st(0.112, 0.128, wr)); }
    own = own.map(([b, v]) => [b + o, v]);
    if (arm < 1) { const u = arm * 2; if (u < 1) { put(trunk, 1 - u); put([[BONE.shoulder + o, 1]], u); } else { put([[BONE.shoulder + o, 1]], 2 - u); put(own, u - 1); } } else put(own, 1);
  } else if (leg > 0) {
    const kn = 0.5 - y; const an = 0.09 - y; let own: [number, number][];
    if (kn < -0.075) own = chain([BONE.leg0, BONE.leg1], st(0.02, 0.3, 0.93 - y)); else if (kn < 0.075) own = chain([BONE.leg1, BONE.knee, BONE.shin], 2 * st(-0.07, 0.07, kn)); else if (an < 0.02 && x < 0.075) own = chain([BONE.shin, BONE.foot], st(-0.045, 0.012, an + Math.max(0, x - 0.02) * 0.8)); else own = chain([BONE.foot, BONE.toe], st(0.088, 0.122, x));
    own = own.map(([b, v]) => [b + o, v]); const mid = 1 - st(0, 0.018, a); if (mid > 0 && y > 0.8) own = own.flatMap(([b, v]): [number, number][] => [[b, v * (1 - mid / 2)], [b >= L + 5 ? b - L : b + L, (v * mid) / 2]]);
    if (leg < 1) { const u = leg * 2; if (u < 1) { put(trunk, 1 - u); put([[BONE.hip + o, 1]], u); } else { put([[BONE.hip + o, 1]], 2 - u); put(own, u - 1); } } else put(own, 1);
  } else put(trunk, 1);
  const l = [...w].sort((p2, q) => q[1] - p2[1]).slice(0, 4); const sum = l.reduce((s, q) => s + q[1], 0); return l.map(([b, v]) => [b, v / sum]);
};

// ---- Which muscle each point belongs to, with soft edges ----
const inArm = (p: P) => { const a = Math.abs(p[2]); const off = Math.abs((p[1] - J.S[1]) * D[2] - (a - J.S[2]) * D[1]); return off > 0.12 ? -1 : (p[1] - J.S[1]) * D[1] + (a - J.S[2]) * D[2]; };
const band = (x: number, a: number, b: number, s: number) => st(a - s, a + s, x) * (1 - st(b - s, b + s, x));
const muscles = (p: P): [number, number][] => {
  const [x, y] = p; const a = Math.abs(p[2]); const t = inArm(p); const r: [string, number][] = []; const zone = t > 0.02 && a > 0.17 ? 1 : 0;
  const delt = band(t, -0.055, 0.125, 0.016) * st(0.12, 0.15, a) * (1 - st(0.02, 0.05, (1.375 - y) - Math.max(0, a - 0.17) * 1.1));
  if (delt > 0) r.push(['delts', delt]);
  if (zone) { const front = st(-0.008, 0.012, x); r.push(['biceps', band(t, 0.105, 0.262, 0.014) * front * (1 - delt)], ['triceps', band(t, 0.075, 0.262, 0.014) * (1 - front) * (1 - delt)], ['forearms', band(t, 0.292, 0.505, 0.014)]); }
  else if (y > 0.96 && y < 1.56) {
    const front = st(0.0, 0.02, x), back = 1 - st(-0.03, -0.01, x);
    r.push(['chest', front * band(y, 1.262, 1.392, 0.01) * (1 - st(0.13, 0.15, a)) * (1 - delt)], ['abs', st(0.03, 0.045, x) * band(y, 0.985, 1.255, 0.01) * (1 - st(0.05, 0.062, a))], ['obliques', st(-0.03, 0.0, x) * band(y, 0.985, 1.235, 0.014) * st(0.055, 0.068, a)],
      ['traps', back * band(y, 1.405, 1.53, 0.012) * (1 - delt)], ['traps', (1 - st(0.0, 0.02, x)) * band(y, 1.425, 1.53, 0.008) * (1 - back) * (1 - delt)], ['upperback', back * band(y, 1.275, 1.405, 0.012) * (1 - st(0.095, 0.115, a))], ['lats', back * band(y, 1.12, 1.375, 0.014) * st(0.045, 0.075, a + Math.max(0, 1.3 - y) * 0.25 - (y > 1.275 ? 0.05 : 0)) * (1 - delt)], ['lowerback', back * band(y, 1.0, 1.21, 0.014) * (1 - st(0.05, 0.07, a + Math.max(0, y - 1.12) * 0.4))]);
  }
  if (y >= 1.45 && y < 1.59 && a < 0.08) r.push(['neck', band(y, 1.47, 1.575, 0.012)]);
  if (y < 1.02 && !zone) {
    const front = st(-0.012, 0.012, x), inner = 1 - st(0.042, 0.062, a - (0.9 - y) * 0.02 + Math.max(0, x) * 0.5);
    r.push(['glutes', (1 - st(-0.035, -0.01, x - Math.max(0, a - 0.13) * 1.4)) * band(y, 0.835, 0.98, 0.022)], ['adductors', inner * band(y, 0.66, 0.87, 0.02) * (1 - st(0.035, 0.05, x))], ['quads', front * band(y, 0.56, 0.885, 0.026) * (1 - inner * st(0.66, 0.7, y) * (1 - st(0.035, 0.05, x)))], ['hams', (1 - front) * band(y, 0.55, 0.83, 0.022) * (1 - inner * st(0.66, 0.7, y))], ['calves', (1 - st(0.0, 0.016, x)) * band(y, 0.24, 0.47, 0.018)]);
  }
  const best = new Map<number, number>(); for (const [k, v] of r) if (v > 0.02) best.set(PARTS.indexOf(k as never), Math.max(best.get(PARTS.indexOf(k as never)) ?? 0, v)); return [...best].sort((p2, q) => q[1] - p2[1]).slice(0, 2);
};

const N = P0.length, T = tri.length / 3; if (N > 65535) throw new Error(`${N} points is too many`);
// Order triangles so neighbours sit together, which compresses far better.
const remap = new Int32Array(N).fill(-1); let next = 0; for (const v of tri) if (remap[v]! < 0) remap[v] = next++; const order = new Int32Array(next); remap.forEach((v, i) => { if (v >= 0) order[v] = i; });
const V = next; const stride = 28; const buf = Buffer.alloc(16 + V * stride + T * 6); buf.write('FIG1', 0); buf.writeUInt32LE(V, 4); buf.writeUInt32LE(T * 3, 8);
// Stored a column at a time, for the same reason.
const col = (offset: number, width: number) => (i: number, b: number) => 16 + offset * V + i * width + b; const i16 = (v: number) => Math.max(-32767, Math.min(32767, Math.round(v * 16000))); const i8 = (v: number) => Math.max(-127, Math.min(127, Math.round(v * 127)));
const cp = col(0, 6), cd = col(6, 3), cn = col(9, 3), cm = col(12, 3), cb = col(15, 4), cw = col(19, 4), cp2 = col(23, 4), ca = col(27, 1);
order.forEach((o, i) => {
  const p = P0[o]!, q = P1[o]!, m = N0[o]!, m2 = N1[o]!; for (let c = 0; c < 3; c++) { buf.writeInt16LE(i16(p[c]!), cp(i, c * 2)); buf.writeInt8(Math.max(-127, Math.min(127, Math.round((q[c]! - p[c]!) * 2500))), cd(i, c)); buf.writeInt8(i8(m[c]!), cn(i, c)); buf.writeInt8(i8(m2[c]!), cm(i, c)); }
  const w = weights(p); let left = 255; w.forEach(([b, v], c) => { const x = c === w.length - 1 ? left : Math.round(v * 255); left -= x; buf.writeUInt8(b, cb(i, c)); buf.writeUInt8(Math.max(0, x), cw(i, c)); });
  muscles(p).forEach(([id, v], c) => { buf.writeUInt8(id + 1, cp2(i, c * 2)); buf.writeUInt8(Math.round(v * 255), cp2(i, c * 2 + 1)); }); buf.writeUInt8(Math.round(shade(f, p, m) * 255), ca(i, 0));
});
tri.forEach((v, i) => buf.writeUInt16LE(remap[v]!, 16 + V * stride + i * 2));
mkdirSync(out.split('/').slice(0, -1).join('/'), { recursive: true }); writeFileSync(out, buf); console.log(`${V} points, ${T} triangles, ${Math.round(buf.length / 1024)} KB, ${Math.round(gzipSync(buf, { level: 9 }).length / 1024)} KB compressed`);
