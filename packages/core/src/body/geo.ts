/** GPS maths: distance, polylines, smoothing, splits. */
export interface Fix { lat: number; lon: number; t: number; alt?: number | null; acc?: number; hr?: number }

const R = 6_371_008.8;
const rad = Math.PI / 180;
export const haversine = (a: Pick<Fix, 'lat' | 'lon'>, b: Pick<Fix, 'lat' | 'lon'>): number => {
  const h = Math.sin(((b.lat - a.lat) * rad) / 2) ** 2 + Math.cos(a.lat * rad) * Math.cos(b.lat * rad) * Math.sin(((b.lon - a.lon) * rad) / 2) ** 2;
  return 2 * R * Math.asin(Math.min(1, Math.sqrt(h)));
};

export const encodeLine = (pts: readonly Pick<Fix, 'lat' | 'lon'>[]): string => {
  let out = '';
  let [pa, po] = [0, 0];
  const put = (v: number) => { let n = v < 0 ? ~(v << 1) : v << 1; while (n >= 0x20) { out += String.fromCharCode((0x20 | (n & 0x1f)) + 63); n >>= 5; } out += String.fromCharCode(n + 63); };
  for (const p of pts) { const a = Math.round(p.lat * 1e5); const o = Math.round(p.lon * 1e5); put(a - pa); put(o - po); pa = a; po = o; }
  return out;
};
export const decodeLine = (s: string): { lat: number; lon: number }[] => {
  const out: { lat: number; lon: number }[] = [];
  let i = 0; let a = 0; let o = 0;
  const get = () => { let r = 0; let sh = 0; let b: number; do { b = s.charCodeAt(i++) - 63; r |= (b & 0x1f) << sh; sh += 5; } while (b >= 0x20 && i < s.length); return r & 1 ? ~(r >> 1) : r >> 1; };
  while (i < s.length) { a += get(); o += get(); out.push({ lat: a / 1e5, lon: o / 1e5 }); }
  return out;
};

/** Decides whether a new reading is real movement, using reported accuracy and a sane top speed. */
export function acceptFix(prev: Fix | undefined, next: Fix, maxSpeed = 25): boolean {
  if ((next.acc ?? 0) > 35) return false;
  if (!prev) return true;
  const dt = (next.t - prev.t) / 1000;
  if (dt <= 0) return false;
  const d = haversine(prev, next);
  return d >= Math.max(2, Math.min(12, (next.acc ?? 5) * 0.4)) && d / dt <= maxSpeed;
}

export const TOP_SPEED: Record<string, number> = { walk: 4, hike: 5, run: 9, ride: 28, swim: 3.5, row: 7, other: 28, sport: 12 };

/** Total climb, ignoring wobbles smaller than `noise` metres. */
export function climb(alts: readonly (number | null | undefined)[], noise = 3): number {
  let up = 0; let ref: number | undefined;
  for (const a of alts) { if (a === null || a === undefined) continue; if (ref === undefined) { ref = a; continue; } if (a - ref >= noise) { up += a - ref; ref = a; } else if (ref - a >= noise) ref = a; }
  return up;
}

export interface Summary { m: number; sec: number; movingSec: number; up?: number; avgHr?: number; maxHr?: number }
export function summarise(fixes: readonly Fix[]): Summary {
  let m = 0; let moving = 0;
  for (let i = 1; i < fixes.length; i++) { const d = haversine(fixes[i - 1]!, fixes[i]!); const dt = (fixes[i]!.t - fixes[i - 1]!.t) / 1000; m += d; if (dt > 0 && dt < 30 && d / dt > 0.3) moving += dt; else if (dt > 0 && dt < 30 && d > 0) moving += Math.min(dt, d / 0.6); }
  const hr = fixes.map((f) => f.hr).filter((x): x is number => !!x);
  const hasAlt = fixes.some((f) => typeof f.alt === 'number');
  return { m, sec: fixes.length > 1 ? (fixes.at(-1)!.t - fixes[0]!.t) / 1000 : 0, movingSec: Math.round(moving), ...(hasAlt ? { up: Math.round(climb(fixes.map((f) => f.alt))) } : {}), ...(hr.length ? { avgHr: Math.round(hr.reduce((a, b) => a + b, 0) / hr.length), maxHr: Math.max(...hr) } : {}) };
}

/** Keeps the shape of a track with far fewer points (Ramer–Douglas–Peucker, without recursion). */
export function simplify<T extends Pick<Fix, 'lat' | 'lon'>>(pts: readonly T[], max = 1000): T[] {
  if (pts.length <= max) return [...pts];
  const cos = Math.cos(pts[0]!.lat * rad);
  const xy = pts.map((p) => [p.lon * cos * 111_320, p.lat * 110_540] as const);
  const imp = new Float64Array(pts.length); imp[0] = imp[pts.length - 1] = Infinity;
  const stack: [number, number][] = [[0, pts.length - 1]];
  while (stack.length) {
    const [a, b] = stack.pop()!;
    if (b - a < 2) continue;
    const [ax, ay] = xy[a]!; const [bx, by] = xy[b]!; const len = Math.hypot(bx - ax, by - ay);
    let far = -1; let at = a + 1;
    for (let i = a + 1; i < b; i++) { const [x, y] = xy[i]!; const d = len ? Math.abs((by - ay) * x - (bx - ax) * y + bx * ay - by * ax) / len : Math.hypot(x - ax, y - ay); if (d > far) { far = d; at = i; } }
    imp[at] = Math.min(far, imp[a] === Infinity && imp[b] === Infinity ? Infinity : Math.max(imp[a]!, imp[b]!));
    if (imp[at] === Infinity) imp[at] = far + 1e6;
    stack.push([a, at], [at, b]);
  }
  const keep = [...imp.keys()].sort((x, y) => imp[y]! - imp[x]!).slice(0, max).sort((x, y) => x - y);
  return keep.map((i) => pts[i]!);
}

export interface Split { n: number; m: number; sec: number; up?: number; hr?: number }
/** Time for each kilometre or mile. */
export function splits(line: readonly { lat: number; lon: number }[], at: readonly number[], unit: number, hr?: readonly number[]): Split[] {
  const out: Split[] = [];
  let m = 0; let startSec = at[0] ?? 0; let mark = unit; let beats: number[] = [];
  for (let i = 1; i < line.length; i++) {
    const d = haversine(line[i - 1]!, line[i]!);
    if (hr?.[i]) beats.push(hr[i]!);
    while (d > 0 && m + d >= mark) {
      const t = at[i - 1]! + (at[i]! - at[i - 1]!) * ((mark - m) / d);
      out.push({ n: out.length + 1, m: unit, sec: t - startSec, ...(beats.length ? { hr: Math.round(beats.reduce((a, b) => a + b, 0) / beats.length) } : {}) });
      startSec = t; mark += unit; beats = [];
    }
    m += d;
  }
  const left = m - (mark - unit);
  if (left > unit * 0.05) out.push({ n: out.length + 1, m: left, sec: (at.at(-1) ?? 0) - startSec });
  return out;
}
