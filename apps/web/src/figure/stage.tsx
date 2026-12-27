import { useEffect, useRef, type RefObject } from 'react';
import type { Exercise } from '@tensile/core';
import type { Camera } from '@tensile/core/motion/draw.ts';
import type { Figure } from '@tensile/core/motion/player.ts';
import type { Spot } from '@tensile/core/motion/teach.ts';
import type { V3 } from '@tensile/core/motion/vec.ts';
import { DARK_INK, LIGHT_INK, paintFigure, type Lit, type Place } from './paint.ts';
import { solid, FAR, type Look, type Solid } from './solid.ts';

/** The motion engine is a separate download, so the first screen doesn't wait for it. */
let engine: Promise<typeof import('@tensile/core/motion/player.ts')> | undefined;
const made = new Map<string, Promise<Figure>>();
export const figureOf = (e: Exercise, fault?: string) => { const k = `${e.id}|${fault ?? ''}`; let f = made.get(k); if (!f || e.custom) made.set(k, (f = (engine ??= import('@tensile/core/motion/player.ts')).then((m) => m.figure(e.clip, e.equip, { ex: e.id, ...(fault ? { fault } : {}) })))); return f; };

const SPOT: Record<Spot, (k: ReturnType<Figure['track']['pose']>['k']) => V3> = {
  knee: (k) => k.knee[0], heel: (k) => k.heel[0], hip: (k) => k.hip, elbow: (k) => k.elbow[0], hand: (k) => k.wrist[0], head: (k) => k.head, shoulder: (k) => k.shoulder[0],
  back: (k) => [k.mid[0] - k.chest.f[0] * 0.04, k.mid[1] - k.chest.f[1] * 0.04 + 0.03, k.mid[2] - k.chest.f[2] * 0.04],
};
export interface Frame { fig: Figure; sec: number; cam: Camera; look: Look; lit: Lit; light: boolean; glow?: number; alpha?: number; /** Draw the way to go. */ arrows?: boolean; /** A moment inside the part of the movement being shown, when `sec` may be its very end. */ part?: number | undefined; /** Ring this part of the body. */ spot?: Spot | undefined; floor?: boolean; /** Room kept free above and below, as a share of the height. */ keep?: readonly [number, number]; /** Remembers the framing, so that it glides while the figure is turned. */ glide?: { at?: Place; size?: string } }

const axes = (cam: Camera) => { const y = (cam.yaw * Math.PI) / 180, p = (cam.pitch * Math.PI) / 180; return { R: [Math.cos(y), 0, -Math.sin(y)], U: [-Math.sin(p) * Math.sin(y), Math.cos(p), -Math.sin(p) * Math.cos(y)], F: [Math.cos(p) * Math.sin(y), Math.sin(p), Math.cos(p) * Math.cos(y)] }; };
const dot = (a: readonly number[], b: V3) => a[0]! * b[0] + a[1]! * b[1] + a[2]! * b[2];
const boxes = new WeakMap<Figure, Map<string, readonly number[]>>();
/** The flat outline, grown where perspective brings a hand, a foot or the head closer. */
function outline(fig: Figure, cam: Camera): readonly number[] {
  const flat = fig.view(cam).box; let m = boxes.get(fig); if (!m) boxes.set(fig, (m = new Map())); const key = `${Math.round(cam.yaw)},${Math.round(cam.pitch)}`; const old = m.get(key); if (old) return old;
  const { R, U, F } = axes(cam); const cx = (flat[0] + flat[2]) / 2, cy = (flat[1] + flat[3]) / 2; let [a, b, c, d] = flat as unknown as [number, number, number, number];
  for (let i = 0; i < 8; i++) { const { k } = fig.track.pose((fig.track.half * i) / 8); for (const [p, r] of [[k.head, 0.14], ...k.wrist.map((w) => [w, 0.1]), ...k.toe.map((t) => [t, 0.09]), ...k.heel.map((t) => [t, 0.07]), ...k.knee.map((t) => [t, 0.07])] as [V3, number][]) { const n = FAR / (FAR - dot(F, p)); const x = cx + (dot(R, p) - cx) * n, y = cy + (-dot(U, p) - cy) * n; a = Math.min(a, x - r); b = Math.min(b, y - r); c = Math.max(c, x + r); d = Math.max(d, y + r); } }
  const out = [a, b, c, d]; m.set(key, out); return out;
}
/** As large as it can be with everything it holds still in the picture. */
function placed(f: Frame, w: number, h: number): Place {
  const [x0, y0, x1, y1] = outline(f.fig, f.cam) as [number, number, number, number]; const [top, bottom] = f.keep ?? [0, 0]; const room = h * (1 - top - bottom); const W = x1 - x0, H = y1 - y0; const want: Place = { k: Math.min(w / (Math.max(W, H * 0.4, 0.9) * 1.09), room / (Math.max(H, W * 0.4, 0.75) * 1.09)), x: (x0 + x1) / 2, y: (y0 + y1) / 2, ox: 0, oy: (h * (top - bottom)) / 2 };
  const g = f.glide; if (!g) return want; const a = g.at; const size = `${w},${h}`; if (!a || g.size !== size || Math.abs(a.oy - want.oy) > 1) { g.size = size; return (g.at = want); } for (const k of ['k', 'x', 'y'] as const) a[k] += (want[k] - a[k]) * 0.14; return a;
}

/** Paints one instant into a canvas: the 3D figure if this device can, otherwise the flat drawing, then the arrows. */
export function paint(ctx: CanvasRenderingContext2D, s: Solid | null, w: number, h: number, f: Frame) {
  const ink = f.light ? LIGHT_INK : DARK_INK; const min = Math.min(w, h); ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.clearRect(0, 0, w, h); ctx.globalAlpha = f.alpha ?? 1; const pl = placed(f, w, h);
  if (s && !s.lost) { const c = s.draw(f.fig, f.sec, f.cam, w, h, pl, ink, f.lit, f.look, { glow: f.glow ?? 1, light: f.light, floor: f.floor !== false }); ctx.drawImage(c, 0, c.height - h, w, h, 0, 0, w, h); }
  else paintFigure(ctx, f.fig, f.sec, f.cam, w, h, pl, ink, f.lit, f.glow ?? 1, f.floor !== false);
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  if (f.arrows || f.spot) {
    const { R, U, F } = axes(f.cam);     const at = (p: V3): [number, number] => { const near = s && !s.lost ? FAR / (FAR - dot(F, p)) : 1; return [w / 2 + pl.ox + (dot(R, p) - pl.x) * pl.k * near, h / 2 + pl.oy - (dot(U, p) + pl.y) * pl.k * near]; };
    if (f.arrows) { const n = f.fig.now(f.part ?? f.sec); for (const line of f.fig.paths(n.move, n.side)) arrow(ctx, line.map(at), n.u, min, f.light); }
    if (f.spot) { const [x, y] = at(SPOT[f.spot](f.fig.track.pose(f.sec).k)); const r = min * 0.075; ctx.lineWidth = min * 0.009; ctx.strokeStyle = f.light ? '#c02c2d' : '#ff5d5c'; ctx.beginPath(); ctx.arc(x, y, r, 0, 7); ctx.stroke(); ctx.globalAlpha *= 0.28; ctx.lineWidth = min * 0.022; ctx.beginPath(); ctx.arc(x, y, r + min * 0.017, 0, 7); ctx.stroke(); }
  }
  ctx.globalAlpha = 1;
}
/** The path ahead, faint, with the part already done drawn solid and a point leading the way. */
function arrow(ctx: CanvasRenderingContext2D, p: [number, number][], u: number, size: number, light: boolean) {
  const seg = p.slice(1).map((b, i) => Math.hypot(b[0] - p[i]![0], b[1] - p[i]![1])); const total = seg.reduce((a, b) => a + b, 0); if (total < size * 0.05) return;
  const cut = (share: number) => { let d = total * share; const out = [p[0]!]; for (let i = 0; i < seg.length; i++) { if (d >= seg[i]!) { out.push(p[i + 1]!); d -= seg[i]!; } else { const t = seg[i] ? d / seg[i]! : 0; out.push([p[i]![0] + (p[i + 1]![0] - p[i]![0]) * t, p[i]![1] + (p[i + 1]![1] - p[i]![1]) * t]); break; } } return out; };
  const w = size * 0.0115; const base = ctx.globalAlpha; const fg = light ? '#14171b' : '#ffffff', bg = light ? '#ffffff' : '#0b0c0e'; ctx.lineCap = ctx.lineJoin = 'round';
  const stroke = (q: [number, number][], width: number, color: string, a: number) => { ctx.globalAlpha = base * a; ctx.strokeStyle = color; ctx.lineWidth = width; ctx.beginPath(); q.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y))); ctx.stroke(); };
  const end = p.at(-1)!; let from = p.at(-2)!; for (let i = p.length - 2, d = 0; i >= 0 && d < size * 0.05; i--) { from = p[i]!; d = Math.hypot(end[0] - from[0], end[1] - from[1]); } const a = Math.atan2(end[1] - from[1], end[0] - from[0]); const l = size * 0.042; const head: [number, number][] = [[end[0] - Math.cos(a - 0.62) * l, end[1] - Math.sin(a - 0.62) * l], end, [end[0] - Math.cos(a + 0.62) * l, end[1] - Math.sin(a + 0.62) * l]];
  for (const q of [p, head]) stroke(q, w * 2.1, bg, 0.34); stroke(p, w, fg, 0.36); stroke(head, w, fg, 0.95); if (u > 0.01) stroke(cut(u), w, fg, 0.95); ctx.globalAlpha = base;
}

// ---- One loop draws every figure on the page, so that together they never hold up taps and scrolling.
interface Stage { canvas: HTMLCanvasElement; seen: boolean; last: number; draw: (dt: number) => void; size: () => void }
const stages = new Set<Stage>(); let raf = 0, before = 0, free = 0;
/** How finely to draw, learned from how long drawing takes here and shared by all figures. */
let sharp = 1, slow = 0, quick = 0, raised = 0;
const sharpen = (to: number) => { sharp = Math.max(0.5, Math.min(1, to)); slow = quick = 0; for (const s of stages) s.size(); void solid().then((x) => x?.trim()); };
/** Too slow: first a simpler body, then fewer pixels. */
const ease = () => { slow = 0; void solid().then((x) => { if (x && !x.plain) x.plain = true; else if (sharp > 0.5) sharpen(sharp * 0.75); }); };
function loop(now: number) {
  raf = requestAnimationFrame(loop); const gap = now - before; before = now; const start = performance.now(); if (start < free) return;
  // What is behind an open window can't be seen, so it waits.
  const top = [...document.querySelectorAll('dialog[open]')].at(-1); const due = [...stages].filter((s) => s.seen && (!top || top.contains(s.canvas))).sort((a, b) => a.last - b.last); if (!due.length) return;
  let end = start, n = 0; for (const s of due) { s.draw(Math.min(0.25, (now - s.last) / 1000)); s.last = now; n++; end = performance.now(); if (end - start > 9) break; }
  // After a long drawing, leave the page at least as long to itself.
  const each = (end - start) / n; free = end - start > 9 ? end + (end - start) : 0; if (each > 20 || (gap > 34 && gap < 500 && !free)) { quick = 0; if (++slow > 5) ease(); } else { slow = Math.max(0, slow - 0.5); if (sharp < 1 && raised < 2 && each < 4 && ++quick > 300) { raised++; sharpen(sharp / 0.75); } }
}
/** Draws into a canvas that fills its box, only while it can be seen, at a sharpness the device keeps up with. */
export function useStage(canvas: RefObject<HTMLCanvasElement | null>, box: RefObject<HTMLElement | null>, frame: ((dt: number) => Frame | null) | undefined) {
  const latest = useRef(frame); latest.current = frame; const on = !!frame;
  useEffect(() => {
    const c = canvas.current, el = box.current; if (!c || !el || !on) return undefined; const ctx = c.getContext('2d')!; let w = 0, h = 0; let s: Solid | null | undefined; const load = () => { void solid().then((x) => { s = x; }); }; load();
    const me: Stage = { canvas: c, seen: true, last: performance.now(), size: () => { const d = Math.max(Math.min(2, devicePixelRatio) * sharp, Math.min(1, devicePixelRatio)); w = Math.round(el.clientWidth * d); h = Math.round(el.clientHeight * d); if (c.width !== w) c.width = w; if (c.height !== h) c.height = h; }, draw: (dt) => { if (!w || !h || s === undefined) return; if (s?.lost) { s = undefined; load(); return; } const f = latest.current?.(dt); if (f) paint(ctx, s, w, h, f); } };
    const ro = new ResizeObserver(me.size); ro.observe(el); me.size(); const io = new IntersectionObserver(([x]) => { me.seen = !!x?.isIntersecting; }); io.observe(el);
    stages.add(me); if (!raf) { before = performance.now(); raf = requestAnimationFrame(loop); } return () => { stages.delete(me); ro.disconnect(); io.disconnect(); if (!stages.size) { cancelAnimationFrame(raf); raf = 0; } };
  }, [on, canvas, box]);
}
