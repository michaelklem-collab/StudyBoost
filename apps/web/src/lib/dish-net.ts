/**
 * Runs the dish recogniser: a MobileNet V1 that looks at a 192 by 192 picture and names one of about 2,000 dishes.
 * The file holds a JSON heading, then each layer's scales and offsets, then its weights as signed bytes.
 */
type Layer = [deep: 0 | 1, size: number, stride: number, from: number, to: number];
export interface DishNet { names: string[]; run: (rgb: ArrayLike<number>) => Float32Array }
export const SIDE = 192;

export function openNet(file: ArrayBuffer): DishNet {
  const long = new DataView(file).getUint32(0, true);
  const { layers, names } = JSON.parse(new TextDecoder().decode(new Uint8Array(file, 4, long))) as { layers: Layer[]; names: string[] };
  let at = 4 + long;
  const nums = layers.map(([, , , , to]) => { const scale = new Float32Array(file, at, to); const add = new Float32Array(file, at + to * 4, to); at += to * 8; return { scale, add }; });
  const weights = layers.map(([deep, size, , from, to], n) => {
    const each = size * size * (deep ? 1 : from); const raw = new Int8Array(file, at, each * to); at += raw.length;
    const w = new Float32Array(raw.length); const { scale } = nums[n]!;
    for (let c = 0; c < to; c++) for (let i = c * each; i < (c + 1) * each; i++) w[i] = raw[i]! * scale[c]!;
    return w;
  });
  if (at !== file.byteLength) throw new Error('The dish file is incomplete.');

  const run = (rgb: ArrayLike<number>) => {
    let side = SIDE;
    let x = Float32Array.from({ length: SIDE * SIDE * 3 }, (_, i) => (rgb[i]! - 128) / 128);
    layers.forEach(([deep, size, stride, from, to], n) => {
      const last = n === layers.length - 1;
      if (last) { const m = new Float32Array(from); for (let i = 0; i < x.length; i++) m[i % from] = m[i % from]! + x[i]! / (side * side); x = m; side = 1; }
      const w = weights[n]!; const { add } = nums[n]!; const out = side / stride; const y = new Float32Array(out * out * to);
      const pad = Math.max(0, (out - 1) * stride + size - side) >> 1;
      if (deep) deepwise(x, y, w, add, side, out, stride, pad, to); else if (size === 1) mix(x, y, w, add, from, to); else plain(x, y, w, add, side, out, stride, pad, size, from, to);
      if (!last) for (let i = 0; i < y.length; i++) { const v = y[i]!; y[i] = v < 0 ? 0 : v > 6 ? 6 : v; }
      x = y; side = out;
    });
    let top = -Infinity; let sum = 0;
    for (const v of x) if (v > top) top = v;
    for (let i = 0; i < x.length; i++) sum += x[i] = Math.exp(x[i]! - top);
    return x.map((v) => v / sum);
  };
  return { names, run };
}
/** Each output is a weighted mix of one spot's channels. Nearly all the work is here, so it does four outputs at a time. */
function mix(x: Float32Array, y: Float32Array, w: Float32Array, add: Float32Array, from: number, to: number) {
  for (let p = 0, spots = x.length / from; p < spots; p++) {
    const s = p * from; const d = p * to;
    for (let c = 0; c < to; c += 4) {
      const w0 = c * from; const w1 = w0 + from; const w2 = w1 + from; const w3 = w2 + from; let a = add[c]!; let b = add[c + 1]!; let e = add[c + 2]!; let f = add[c + 3]!;
      for (let i = 0; i < from; i++) { const v = x[s + i]!; a += v * w[w0 + i]!; b += v * w[w1 + i]!; e += v * w[w2 + i]!; f += v * w[w3 + i]!; }
      y[d + c] = a; y[d + c + 1] = b; y[d + c + 2] = e; y[d + c + 3] = f;
    }
  }
}
function deepwise(x: Float32Array, y: Float32Array, w: Float32Array, add: Float32Array, side: number, out: number, stride: number, pad: number, to: number) {
  for (let r = 0; r < out; r++) for (let k = 0; k < out; k++) {
    const d = (r * out + k) * to; for (let c = 0; c < to; c++) y[d + c] = add[c]!;
    for (let i = 0; i < 3; i++) { const yy = r * stride - pad + i; if (yy < 0 || yy >= side) continue; for (let j = 0; j < 3; j++) { const xx = k * stride - pad + j; if (xx < 0 || xx >= side) continue; const s = (yy * side + xx) * to; const q = i * 3 + j; for (let c = 0; c < to; c++) y[d + c]! += x[s + c]! * w[c * 9 + q]!; } }
  }
}
function plain(x: Float32Array, y: Float32Array, w: Float32Array, add: Float32Array, side: number, out: number, stride: number, pad: number, size: number, from: number, to: number) {
  for (let r = 0; r < out; r++) for (let k = 0; k < out; k++) for (let c = 0; c < to; c++) {
    let a = add[c]!;
    for (let i = 0; i < size; i++) { const yy = r * stride - pad + i; if (yy < 0 || yy >= side) continue; for (let j = 0; j < size; j++) { const xx = k * stride - pad + j; if (xx < 0 || xx >= side) continue; const s = (yy * side + xx) * from; const q = (c * size + i) * size * from + j * from; for (let v = 0; v < from; v++) a += x[s + v]! * w[q + v]!; } }
    y[(r * out + k) * to + c] = a;
  }
}
