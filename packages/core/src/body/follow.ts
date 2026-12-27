import { haversine, type Fix } from './geo.ts';

/** Readings less exact than this say which part of town someone is in, not where they are. */
export const WEAK = 100;
/** Faster than anything people record here, so two readings this far apart can't both be right. */
const LIMIT = 70;
/** How much more evening out a vaguer signal gets, how far a new point has to be, and how close counts as the same place, both as a share of the accuracy. Picked by trying many on made-up walks, runs and rides. */
const SOFT = 0.4; const STEP = 0.5; const NEAR = 0.9;
/** A place that can no longer change, in seconds behind the newest reading. */
const SETTLED = 75;
export type Verdict = 'kept' | 'weak' | 'odd';
type Raw = Fix & { speed?: number | null };

/**
 * Turns the readings a phone gives into a clean track. Each point is evened out with the ones before and after it, so
 * the line neither shakes nor trails behind. Standing still adds no distance, and a single wild reading is ignored. When
 * several agree that the person is somewhere else, or moving faster than expected, they are believed.
 */
export class Follower {
  /** The readings that were believed, as they came. A recording that was interrupted continues from these. */
  raw: Raw[] = []; fixes: Fix[] = [];
  private top: number; private usual: number; private doubt: Raw[] = []; private sure: Fix[] = []; private next = 0;
  constructor(top: number, raw: readonly Raw[] = []) { this.top = top; this.usual = top; this.raw = [...raw]; if (raw.length) this.draw(); }
  add(f: Raw): Verdict {
    if ((f.acc ?? 10) > WEAK) return 'weak';
    const p = this.raw.at(-1); if (!p) { this.raw.push(f); this.draw(); return 'kept'; }
    const dt = (f.t - p.t) / 1000; if (dt <= 0) return 'odd';
    if (haversine(p, f) > this.top * dt + ((f.acc ?? 10) + (p.acc ?? 10)) * 0.75) { if (!this.wonder(f)) return 'odd'; } else { this.doubt = []; this.raw.push(f); }
    this.draw(); return 'kept';
  }
  private wonder(f: Raw): boolean {
    const prev = this.doubt.at(-1); if (prev && haversine(prev, f) > LIMIT * Math.max(0.5, (f.t - prev.t) / 1000)) this.doubt = [];
    this.doubt.push(f); const seen = this.doubt; const a = seen[0]!; const sec = (f.t - a.t) / 1000; if (seen.length < 4 || sec < 3) return false;
    const speed = haversine(a, f) / sec; this.doubt = [];
    // Someone on a bike who chose Walk, or a passenger. The distance is real.
    if (speed > this.top * 0.8) { this.top = Math.max(this.top, speed * 1.6); this.raw.push(...seen); return true; }
    // The place it started from was wrong. A short start is dropped, and a longer one is kept without counting the jump.
    let m = 0; for (let i = 1; i < this.fixes.length; i++) m += haversine(this.fixes[i - 1]!, this.fixes[i]!);
    if (m < 60) { this.raw = []; this.sure = []; this.next = 0; } this.raw.push(...seen.map((x, i) => (i || m < 60 ? x : { ...x, cut: true }))); return true;
  }
  /** Works out the line again from the last settled point on. */
  private draw() {
    const r = this.raw; const end = r.at(-1)!.t; const out = [...this.sure]; const k = Math.cos((r[0]!.lat * Math.PI) / 180) * 111_195; let sure = this.sure.length; let next = this.next;
    const even = (i: number) => {
      const f = r[i]!; const acc = f.acc ?? 10; const soft = ((acc < 20 ? acc : 20 * (acc / 20) ** SOFT) / this.usual) * 2500; let lat = 0; let lon = 0; let sum = 0; let n = 0;
      let a = i; let b = i; while (a > 0 && !r[a]!.cut && f.t - r[a - 1]!.t <= 2.5 * soft && r[a]!.t - r[a - 1]!.t < 15_000) a--; while (b < r.length - 1 && !r[b + 1]!.cut && r[b + 1]!.t - f.t <= 2.5 * soft && r[b + 1]!.t - r[b]!.t < 15_000) b++;
      // The same stretch of time on both sides, so nobody is pulled back towards where they came from.
      const reach = Math.min(f.t - r[a]!.t, r[b]!.t - f.t) + 500;
      for (let j = a; j <= b; j++) { const q = r[j]!; const d = q.t - f.t; if (Math.abs(d) > reach) continue; const w = Math.exp(-0.5 * (d / soft) ** 2) / Math.max(3, q.acc ?? 10) ** 2; lat += w * q.lat; lon += w * q.lon; sum += w; n++; }
      return n > 1 ? { lat: lat / sum, lon: lon / sum } : { lat: f.lat, lon: f.lon };
    };
    for (let i = this.next; i < r.length; i++) {
      const f = r[i]!; const acc = f.acc ?? 10; const p = even(i); const last = out.at(-1); let keep = !last || !!f.cut;
      if (!keep) {
        // Someone who is back where they were a little while ago is standing, however much the readings wander.
        const span = Math.min(30, Math.max(10, acc)) * 1000; let a = i; while (a > 0 && !r[a]!.cut && f.t - r[a - 1]!.t <= span / 2) a--; let b = i; while (b < r.length - 1 && !r[b + 1]!.cut && r[b + 1]!.t - f.t <= span / 2) b++;
        const wide = r[b]!.t - r[a]!.t; const n = Math.max(1, Math.ceil((b - a + 1) / 3)); let dy = 0; let dx = 0; for (let j = 0; j < n; j++) { dy += r[b - j]!.lat - r[a + j]!.lat; dx += r[b - j]!.lon - r[a + j]!.lon; } const far = (Math.hypot(dy * 111_195, dx * k) / n) * 1.5;
        keep = haversine(last!, p) >= Math.max(2, Math.min(25, acc * STEP)) && !(typeof f.speed === 'number' && f.speed < 0.3 && haversine(last!, p) < Math.max(15, acc * 1.5)) && !(wide > span * 0.7 && far < Math.min(18, 2 + acc * NEAR));
      }
      if (keep) { const { speed: _, ...fix } = f; out.push({ ...fix, ...p }); }
      if (end - f.t > SETTLED * 1000) { sure = out.length; next = i + 1; }
    }
    this.fixes = out; this.sure = out.slice(0, sure); this.next = next;
  }
}
