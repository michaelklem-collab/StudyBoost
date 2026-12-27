import { CLIPS, type Clip, type ClipId } from './clips.ts';
import { drawBody, drawEquip, Scene, type Camera, type Equip, type Shape } from './draw.ts';
import { fillKeys, mirrorPose, solve, type FullPose, type Skeleton } from './skeleton.ts';

import { cues, faults, VARY, type Cue, type Fault } from './teach.ts';
import type { V3 } from './vec.ts';

/** `move` counts the parts of the movement; there and back is two. */
interface Segment { a: FullPose; b: FullPose; sec: number; move: number }

export interface Track {
  clip: Clip;
  duration: number;
  /** Seconds of one repetition on one side, without the mirrored half. */
  half: number;
  pose(sec: number): { k: Skeleton; phase: number; side: 0 | 1 };
  /** When each part of the movement starts and ends, on the first side. */
  moves: readonly { from: number; to: number }[];
}

const ease = (t: number) => t * t * (3 - 2 * t);

/** Turn a clip into something that can be sampled at any time. */
export function compile(clip: Clip, fault?: Fault): Track {
  if (clip.cycle) {
    const sec = clip.sec ?? 1;
    const own = clip.cycle; const cycle = fault ? (u: number) => fault.bend(fillKeys([own(u)])[0]!, 1) : own;
    return {
      clip, duration: sec, half: sec, moves: [{ from: 0, to: sec }],
      pose(t) {
        const u = (((t / sec) % 1) + 1) % 1;
        const p = fillKeys([cycle(u)])[0]!;
        return { k: solve(p, p, 0), phase: u, side: 0 };
      },
    };
  }
  const good = fillKeys(clip.keys ?? [{}]);
  const keys = fault ? good.map((k, i) => fault.bend(k, good.length > 1 ? i / (good.length - 1) : 1)) : good;
  const base = clip.sec ?? 1.1;
  const [p0, p1] = clip.pause ?? [0.35, 0.3];
  const first = keys[0]!;
  const last = keys[keys.length - 1]!;
  const segs: Segment[] = [];
  const hold = (p: FullPose, sec: number, move: number) => { if (sec > 0) segs.push({ a: p, b: p, sec, move }); };
  if (keys.length === 1) {
    // A held position still breathes a little.
    const breath: FullPose = { ...first, s: (first.s ?? 0) + 0.006, c: (first.c ?? 0) - 1 };
    segs.push({ a: first, b: breath, sec: 1.7, move: 0 }, { a: breath, b: first, sec: 1.9, move: 0 });
  } else if (clip.loop) {
    hold(first, p0, 0);
    keys.forEach((k, i) => {
      const next = keys[(i + 1) % keys.length]!;
      if (i === keys.length - 1) hold(k, p1, i);
      segs.push({ a: k, b: next, sec: clip.secs?.[i] ?? base, move: i });
    });
  } else {
    hold(first, p0, 0);
    for (let i = 0; i + 1 < keys.length; i++) segs.push({ a: keys[i]!, b: keys[i + 1]!, sec: base, move: 0 });
    hold(last, p1, 1);
    for (let i = keys.length - 1; i > 0; i--) segs.push({ a: keys[i]!, b: keys[i - 1]!, sec: base, move: 1 });
  }
  const half = segs.reduce((s, x) => s + x.sec, 0);
  const all = clip.alt
    ? [...segs, ...segs.map((s) => ({ ...s, a: mirrorPose(s.a), b: mirrorPose(s.b) }))]
    : segs;
  const duration = clip.alt ? half * 2 : half;
  const moves: { from: number; to: number }[] = []; let at0 = 0;
  for (const s of segs) { const m = (moves[s.move] ??= { from: Infinity, to: 0 }); if (s.a !== s.b) { m.from = Math.min(m.from, at0); m.to = at0 + s.sec; } at0 += s.sec; }
  // Multi-key runs ease only at the ends, so the middle does not stutter.
  const moving = (i: number) => all[i] !== undefined && all[i]!.a !== all[i]!.b;
  return {
    clip, duration, half, moves,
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
  /** What the figure really covers: left, top, right, bottom. */
  box: readonly [number, number, number, number];
}

export interface Figure {
  id: ClipId;
  track: Track;
  equip: readonly Equip[];
  camera: Camera;
  /** The square that contains the whole movement, in view space. */
  view(cam: Camera): View;
  shapes(sec: number, cam: Camera): Shape[];
  /** The equipment as it is used on one side; alternating movements swap hands. */
  equipOn(side: 0 | 1): readonly Equip[];
  /** A representative instant for still images. */
  still: number;
  /** What to do right now, which part of the movement it is, and how far through that part, 0–1. Between parts it already names the next one. */
  now(sec: number): { cue: Cue; move: number; u: number; side: 0 | 1 };
  /** The lines the hands, feet or hips draw during one part of the movement. */
  paths(move: number, side: 0 | 1): readonly V3[][];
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

/** `ex` is the exercise when it is a version of its own, and `fault` a common mistake to act out. */
export function figure(id: ClipId, equip?: readonly Equip[], { ex, fault }: { ex?: string; fault?: string } = {}): Figure {
  const own = ex ? VARY[ex] : undefined; const key = `${id}|${equip ? JSON.stringify(equip) : ''}|${own ? ex : ''}|${fault ?? ''}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const base: Clip = CLIPS[id];
  const clip: Clip = own ? { ...base, ...(own.keys ? { keys: base.keys!.slice(own.keys[0], own.keys[1] + 1) } : {}), ...(own.over ? { keys: base.keys!.map((k, i) => ({ ...k, ...own.over![i] })) } : {}), ...(own.alt ? { alt: true } : {}), ...(own.pause ? { pause: own.pause } : {}), ...(own.under === undefined ? {} : { under: own.under }) } : base;
  const track = compile(clip, fault ? faults(id).find((f) => f.id === fault) : undefined);
  const eq = own?.equip ?? equip ?? clip.equip ?? [];
  const eqL = clip.alt ? mirrorEquip(eq) : eq;
  const camera: Camera = { yaw: clip.cam?.[0] ?? 36, pitch: clip.cam?.[1] ?? 9 };
  const shapes = (sec: number, cam: Camera): Shape[] => {
    const { k, phase, side } = track.pose(sec);
    const sc = new Scene(cam);
    drawEquip(sc, k, side ? eqL : eq, phase);
    drawBody(sc, k);
    return sc.shapes.sort((a, b) => a.z - b.z);
  };
  const views = new Map<string, View>(); const lines = new Map<string, V3[][]>();
  // A mistake is framed exactly like the right way, so the two can be compared.
  const like = fault ? figure(id, equip, ex ? { ex } : {}) : undefined;
  const fig: Figure = {
    id, track, equip: eq, camera, shapes, equipOn: (side) => (side ? eqL : eq),
    still: track.half * (clip.still ?? (clip.cycle ? 0 : 0.5)),
    now(sec) {
      const t = ((sec % track.half) + track.half) % track.half; const all = cues(id); const n = track.moves.length;
      let move = track.moves.findIndex((m) => t < m.to); if (move < 0) move = 0;
      const m = track.moves[move]!; return { cue: all[Math.min(move, all.length - 1)]!, move: Math.min(move, n - 1), u: Math.max(0, Math.min(1, (t - m.from) / (m.to - m.from))), side: track.pose(sec).side };
    },
    paths(move, side) {
      const id2 = `${move}|${side}`; const seen = lines.get(id2); if (seen) return seen;
      const m = track.moves[move]; if (!m || clip.cycle || (clip.keys?.length ?? 0) < 2) return [];
      const at = (i: number) => track.pose(m.from + ((m.to - m.from) * i) / 16 + (side ? track.half : 0)).k; const ks = Array.from({ length: 17 }, (_, i) => at(i));
      const line = (f: (k: Skeleton) => V3) => ks.map(f); const len = (l: V3[]) => l.slice(1).reduce((s, p, i) => s + Math.hypot(p[0] - l[i]![0], p[1] - l[i]![1], p[2] - l[i]![2]), 0);
      // The hips count for a little more: when they and the hands travel together, the hips are what you think about.
      const pick: [V3[][], number][] = [[[line((k) => k.wrist[0]), line((k) => k.wrist[1])], 1], [[line((k) => k.ankle[0]), line((k) => k.ankle[1])], 1], [[line((k) => k.hip)], 1.3], [[line((k) => k.neck)], 0.8], [[line((k) => k.knee[0]), line((k) => k.knee[1])], 0.7]];
      const scored = pick.map(([ls, w]) => ({ ls, best: Math.max(...ls.map(len)) * w, w })).sort((a, b) => b.best - a.best)[0]!;
      const out = scored.best < 0.05 ? [] : scored.ls.filter((l) => len(l) * scored.w > scored.best * 0.6); lines.set(id2, out); return out;
    },
    view(cam) {
      if (like) return like.view(cam);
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
      const v = { x: (x0 + x1 - size) / 2, y: y1 + size * 0.05 - size, size, box: [x0, y0, x1, y1] as const };
      // Sit wide, low movements in the middle rather than on the floor line.
      if (y1 - y0 < size * 0.72) v.y = (y0 + y1 - size) / 2 + size * 0.06;
      views.set(vk, v);
      return v;
    },
  };
  cache.set(key, fig);
  return fig;
}
