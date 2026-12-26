import type { ActivityType } from '../model/enums.ts';
import type { Fix } from '../body/geo.ts';

/** Reader for the FIT files that Garmin, Wahoo, Coros, Suunto and others write. Only the messages this app needs. */
export interface FitMessage { num: number; fields: Map<number, number | string | (number | undefined)[] | undefined> }

const EPOCH = 631_065_600;
type Def = { num: number; little: boolean; fields: { id: number; size: number; type: number }[]; dev: number };

function readField(v: DataView, at: number, size: number, type: number, le: boolean): number | string | (number | undefined)[] | undefined {
  const base = type & 0x1f;
  if (base === 7) { let s = ''; for (let i = 0; i < size; i++) { const c = v.getUint8(at + i); if (!c) break; s += String.fromCharCode(c); } return s; }
  const width = [1, 1, 1, 2, 2, 4, 4, 1, 4, 8, 1, 2, 4, 1, 8, 8, 8][base] ?? 1;
  const one = (o: number): number | undefined => {
    switch (base) {
      case 1: { const n = v.getInt8(o); return n === 0x7f ? undefined : n; }
      case 3: { const n = v.getInt16(o, le); return n === 0x7fff ? undefined : n; }
      case 4: { const n = v.getUint16(o, le); return n === 0xffff ? undefined : n; }
      case 5: { const n = v.getInt32(o, le); return n === 0x7fffffff ? undefined : n; }
      case 6: { const n = v.getUint32(o, le); return n === 0xffffffff ? undefined : n; }
      case 8: { const n = v.getFloat32(o, le); return Number.isFinite(n) ? n : undefined; }
      case 9: { const n = v.getFloat64(o, le); return Number.isFinite(n) ? n : undefined; }
      case 10: return v.getUint8(o) || undefined;
      case 11: return v.getUint16(o, le) || undefined;
      case 12: return v.getUint32(o, le) || undefined;
      case 14: return Number(v.getBigInt64(o, le));
      case 15: case 16: return Number(v.getBigUint64(o, le));
      default: { const n = v.getUint8(o); return n === 0xff ? undefined : n; }
    }
  };
  if (size < width) return undefined;
  if (size === width) return one(at);
  return Array.from({ length: Math.floor(size / width) }, (_, i) => one(at + i * width));
}

export function fitMessages(bytes: Uint8Array, want: ReadonlySet<number>): FitMessage[] {
  const v = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const out: FitMessage[] = [];
  let base = 0;
  // Files can be joined end to end.
  while (base + 12 <= bytes.length) {
    const head = v.getUint8(base);
    if ((head !== 12 && head !== 14) || String.fromCharCode(...bytes.subarray(base + 8, base + 12)) !== '.FIT') break;
    const end = Math.min(bytes.length, base + head + v.getUint32(base + 4, true));
    const defs = new Map<number, Def>();
    let clock = 0;
    let at = base + head;
    while (at < end) {
      const h = v.getUint8(at++);
      const packed = (h & 0x80) !== 0;
      const local = packed ? (h >> 5) & 3 : h & 15;
      if (!packed && h & 0x40) {
        if (at + 5 > end) break;
        const little = v.getUint8(at + 1) === 0;
        const n = v.getUint8(at + 4);
        const d: Def = { num: v.getUint16(at + 2, little), little, fields: [], dev: 0 };
        at += 5;
        if (at + n * 3 > end) break;
        for (let i = 0; i < n; i++, at += 3) d.fields.push({ id: v.getUint8(at), size: v.getUint8(at + 1), type: v.getUint8(at + 2) });
        if (h & 0x20 && at < end) { const k = v.getUint8(at++); for (let i = 0; i < k && at + 3 <= end; i++, at += 3) d.dev += v.getUint8(at + 1); }
        defs.set(local, d);
        continue;
      }
      const d = defs.get(local);
      if (!d) throw new Error('This FIT file is damaged and can’t be read.');
      const size = d.fields.reduce((n, f) => n + f.size, 0);
      if (at + size + d.dev > end) break;
      const keep = want.has(d.num);
      const m: FitMessage = { num: d.num, fields: new Map() };
      for (const f of d.fields) {
        if (keep || f.id === 253) { const x = readField(v, at, f.size, f.type, d.little); m.fields.set(f.id, x); if (f.id === 253 && typeof x === 'number') clock = x; }
        at += f.size;
      }
      at += d.dev;
      if (packed) { const o = h & 31; clock = (clock & ~31) + o + (o < (clock & 31) ? 32 : 0); m.fields.set(253, clock); }
      if (keep) out.push(m);
    }
    base = end + 2;
  }
  return out;
}

const SPORT: Record<number, ActivityType> = { 1: 'run', 2: 'ride', 5: 'swim', 6: 'sport', 7: 'sport', 8: 'sport', 9: 'sport', 11: 'walk', 15: 'row', 16: 'hike', 17: 'hike', 19: 'row' };
const SUB: Record<number, ActivityType> = { 14: 'row', 15: 'elliptical', 16: 'stairs', 43: 'yoga' };

export function decodeFit(bytes: Uint8Array): { type: ActivityType; fixes: Fix[]; startedAt: number; sec: number; movingSec?: number; m?: number; up?: number; avgHr?: number; maxHr?: number; kcal?: number } {
  const all = fitMessages(bytes, new Set([18, 20]));
  const n = (m: FitMessage | undefined, id: number) => { const x = m?.fields.get(id); return typeof x === 'number' ? x : undefined; };
  const semi = 180 / 2 ** 31;
  const fixes: Fix[] = [];
  const beats: number[] = [];
  let far = 0;
  const recs = all.filter((m) => m.num === 20);
  for (const r of recs) {
    const t = n(r, 253); const lat = n(r, 0); const lon = n(r, 1); const hr = n(r, 3);
    const rawAlt = n(r, 78) ?? n(r, 2);
    if (hr) beats.push(hr);
    far = Math.max(far, (n(r, 5) ?? 0) / 100);
    if (t !== undefined && lat !== undefined && lon !== undefined) fixes.push({ lat: lat * semi, lon: lon * semi, t: (t + EPOCH) * 1000, ...(rawAlt !== undefined ? { alt: rawAlt / 5 - 500 } : {}), ...(hr ? { hr } : {}) });
  }
  const s = all.filter((m) => m.num === 18);
  const first = s[0];
  const t0 = n(first, 2) ?? n(recs[0], 253);
  if (t0 === undefined) throw new Error('This FIT file doesn’t contain a recorded activity.');
  const sum = (id: number) => s.reduce((a, m) => a + (n(m, id) ?? 0), 0);
  const last = n(recs.at(-1), 253);
  const avg = n(first, 16) ?? (beats.length ? beats.reduce((a, b) => a + b, 0) / beats.length : undefined);
  const max = Math.max(0, ...s.map((m) => n(m, 17) ?? 0)) || (beats.length ? beats.reduce((a, b) => Math.max(a, b), 0) : undefined);
  return {
    type: SUB[n(first, 6) ?? -1] ?? SPORT[n(first, 5) ?? -1] ?? 'other', fixes, startedAt: (t0 + EPOCH) * 1000, sec: sum(7) / 1000 || (last ? last - t0 : 0),
    ...(sum(8) ? { movingSec: sum(8) / 1000 } : {}), ...(sum(9) || far ? { m: sum(9) / 100 || far } : {}), ...(sum(22) ? { up: sum(22) } : {}), ...(avg ? { avgHr: avg } : {}), ...(max ? { maxHr: max } : {}), ...(sum(11) ? { kcal: sum(11) } : {}),
  };
}
