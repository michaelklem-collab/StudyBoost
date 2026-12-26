import { CLIPS, type Clip, type ClipId } from './clips.ts';
import { drawBody, drawEquip, Scene, type Camera, type Equip, type Shape } from './draw.ts';
import { fillKeys, mirrorPose, solve, type FullPose, type Skeleton } from './skeleton.ts';

interface Segment { a: FullPose; b: FullPose; sec: number }

export interface Track {
  clip: Clip;
  duration: number;
  /** Seconds of one repetition on one side, without the mirrored half. */
  half: number;
  pose(sec: number): { k: Skeleton; phase: number; side: 0 | 1 };
}

const ease = (t: number) => t * t * (3 - 2 * t);

/** Turn a clip into something that can be sampled at any time. */
export function compile(clip: Clip): Track {
  if (clip.cycle) {
    const sec = clip.sec ?? 1;
    const cycle = clip.cycle;
    return {
      clip, duration: sec, half: sec,
      pose(t) {
        const u = (((t / sec) % 1) + 1) % 1;
        const p = fillKeys([cycle(u)])[0]!;
        return { k: solve(p, p, 0), phase: u, side: 0 };
      },
    };
  }
  const keys = fillKeys(clip.keys ?? [{}]);
  const base = clip.sec ?? 1.1;
  const [p0, p1] = clip.pause ?? [0.35, 0.3];
  const first = keys[0]!;
  const last = keys[keys.length - 1]!;
  const segs: Segment[] = [];
  const hold = (p: FullPose, sec: number) => { if (sec > 0) segs.push({ a: p, b: p, sec }); };
  if (keys.length === 1) {
    // A held position still breathes a little.
    const breath: FullPose = { ...first, s: (first.s ?? 0) + 0.006, c: (first.c ?? 0) - 1 };
    segs.push({ a: first, b: breath, sec: 1.7 }, { a: breath, b: first, sec: 1.9 });
  } else if (clip.loop) {
    hold(first, p0);
    keys.forEach((k, i) => {
      const next = keys[(i + 1) % keys.length]!;
      if (i === keys.length - 1) hold(k, p1);
      segs.push({ a: k, b: next, sec: clip.secs?.[i] ?? base });
    });
  } else {
    hold(first, p0);
    for (let i = 0; i + 1 < keys.length; i++) segs.push({ a: keys[i]!, b: keys[i + 1]!, sec: base });
    hold(last, p1);
    for (let i = keys.length - 1; i > 0; i--) segs.push({ a: keys[i]!, b: keys[i - 1]!, sec: base });
  }
  const half = segs.reduce((s, x) => s + x.sec, 0);
  const all = clip.alt
    ? [...segs, ...segs.map((s) => ({ a: mirrorPose(s.a), b: mirrorPose(s.b), sec: s.sec }))]
    : segs;
  const duration = clip.alt ? half * 2 : half;
  // Multi-key runs ease only at the ends, so the middle does not stutter.
  const moving = (i: number) => all[i] !== undefined && all[i]!.a !== all[i]!.b;
  return {
    clip, duration, half,
    pose(sec) {
      let t = ((sec % duration) + duration) % duration;
      let i = 0;
      while (i < all.length - 1 && t > all[i]!.sec) t -= all[i++]!.sec;
      const s = all[i]!;
      const x = Math.min(1, t / s.sec);
      const smooth = !clip.loop && keys.length > 2;
      const inside = moving(i) && smooth;
      const prev = inside && moving(i - 1) && (i % (all.length / (clip.alt ? 2 : 1))) !== 0;
      const next = inside && moving(i + 1);
      const e = prev && next ? x : prev ? x * (2 - x) * 0.6 + ease(x) * 0.4 : next ? x * x * 0.6 + ease(x) * 0.4 : ease(x);
      const at = ((sec % half) + half) % half;
      return { k: solve(s.a, s.b, e), phase: at / half, side: clip.alt && ((sec % duration) + duration) % duration >= half ? 1 : 0 };
    },
  };
}

export interface View {
  x: number;
  y: number;
  size: number;
}

export interface Figure {
  id: ClipId;
  track: Track;
  equip: readonly Equip[];
  camera: Camera;
  /** The square that contains the whole movement, in view space. */
  view(cam: Camera): View;
  shapes(sec: number, cam: Camera): Shape[];
  /** A representative instant for still images. */
  still: number;
}

const mirrorEquip = (list: readonly Equip[]): Equip[] =>
  list.map((q) => {
    if (q.k === 'cable') {
      const to = q.to === 'R' ? 'L' : q.to === 'L' ? 'R' : q.to === 'ankleR' ? 'ankleL' : q.to;
      return { ...q, from: [q.from[0]!, q.from[1]!, -q.from[2]!], ...(to ? { to } : {}) } as Equip;
    }
    if (q.k === 'band' && Array.isArray(q.from)) {
      const to = q.to === 'R' ? 'L' : q.to === 'L' ? 'R' : q.to === 'ankleR' ? 'ankleL' : q.to;
      return { ...q, from: [q.from[0]!, q.from[1]!, -q.from[2]!], ...(to ? { to } : {}) } as Equip;
    }
    if (q.k === 'kettlebell' && (q.at === 'R' || q.at === 'L')) return { ...q, at: q.at === 'R' ? 'L' : 'R' };
    if (q.k === 'dumbbells' && q.only) return { ...q, only: q.only === 'R' ? 'L' : 'R' };
    return q;
  });

const LOOSE = new Set<Shape['part']>(['floor', 'frame', 'cable', 'band']);
const cache = new Map<string, Figure>();

export function figure(id: ClipId, equip?: readonly Equip[]): Figure {
  const key = equip ? `${id}|${JSON.stringify(equip)}` : id;
  const hit = cache.get(key);
  if (hit) return hit;
  const clip: Clip = CLIPS[id];
  const track = compile(clip);
  const eq = equip ?? clip.equip ?? [];
  const eqL = clip.alt ? mirrorEquip(eq) : eq;
  const camera: Camera = { yaw: clip.cam?.[0] ?? 36, pitch: clip.cam?.[1] ?? 9 };
  const shapes = (sec: number, cam: Camera): Shape[] => {
    const { k, phase, side } = track.pose(sec);
    const sc = new Scene(cam);
    drawEquip(sc, k, side ? eqL : eq, phase);
    drawBody(sc, k);
    return sc.shapes.sort((a, b) => a.z - b.z);
  };
  const views = new Map<string, View>();
  const fig: Figure = {
    id, track, equip: eq, camera, shapes,
    still: track.half * (clip.still ?? (clip.cycle ? 0 : 0.5)),
    view(cam) {
      const vk = `${Math.round(cam.yaw)},${Math.round(cam.pitch)}`;
      const seen = views.get(vk);
      if (seen) return seen;
      // Fit the figure and what it is lifting; walls, posts, mats and cables may run off the edge.
      let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
      const n = 10;
      for (let i = 0; i <= n; i++) {
        for (const s of shapes((track.half * i) / n, cam)) {
          if (LOOSE.has(s.part)) continue;
          x0 = Math.min(x0, s.box[0]); y0 = Math.min(y0, s.box[1]);
          x1 = Math.max(x1, s.box[2]); y1 = Math.max(y1, s.box[3]);
        }
      }
      const size = Math.max(x1 - x0, y1 - y0, 1.15) * 1.1;
      const v = { x: (x0 + x1 - size) / 2, y: y1 + size * 0.05 - size, size };
      // Sit wide, low movements in the middle rather than on the floor line.
      if (y1 - y0 < size * 0.72) v.y = (y0 + y1 - size) / 2 + size * 0.06;
      views.set(vk, v);
      return v;
    },
  };
  cache.set(key, fig);
  return fig;
}
