import type { Muscle } from '@tensile/core/model/enums.ts';
import type { Camera, Part, Shape } from '@tensile/core/motion/draw.ts';
import type { Figure } from '@tensile/core/motion/player.ts';

export interface FigureInk {
  body: string;
  skin: string;
  base: string;
  plate: string;
  steel: string;
  pad: string;
  frame: string;
  wood: string;
  floor: string;
  band: string;
  cable: string;
  outline: string;
  primary: string;
  secondary: string;
  far: string;
  shadow: string;
}

export const DARK_INK: FigureInk = {
  body: '#77808c', skin: '#b4bcc7', base: '#4c545f', plate: '#444c57', steel: '#b9c1cb', pad: '#363d47', frame: '#2c323b',
  wood: '#3a424d', floor: '#1b1f25', band: '#3a9fd6', cable: '#87919d', outline: '#0f1115', primary: '#f0713c',
  secondary: '#b5643f', far: '#14171c', shadow: '0,0,0',
};
export const LIGHT_INK: FigureInk = {
  body: '#aab2bd', skin: '#d9dee5', base: '#8b949f', plate: '#5a636f', steel: '#7f8995', pad: '#c3cad3', frame: '#cfd5dc',
  wood: '#d5dae1', floor: '#eceff3', band: '#1f83bd', cable: '#8a939f', outline: '#ffffff', primary: '#e0581f',
  secondary: '#f0a481', far: '#c9d0d8', shadow: '40,48,60',
};

const PART_OF: Record<Muscle, Part> = {
  chest: 'chest', 'front-delts': 'delts', 'side-delts': 'delts', 'rear-delts': 'delts', lats: 'lats', 'upper-back': 'upperback',
  traps: 'traps', 'lower-back': 'lowerback', biceps: 'biceps', triceps: 'triceps', forearms: 'forearms', abs: 'abs',
  obliques: 'obliques', glutes: 'glutes', quads: 'quads', hamstrings: 'hams', adductors: 'adductors', abductors: 'glutes',
  calves: 'calves', 'hip-flexors': 'quads', neck: 'neck',
};

export interface Lit {
  primary: Set<Part>;
  secondary: Set<Part>;
}
export const litParts = (primary: readonly Muscle[], secondary: readonly Muscle[]): Lit => {
  const p = new Set(primary.map((m) => PART_OF[m]));
  return { primary: p, secondary: new Set(secondary.map((m) => PART_OF[m]).filter((x) => !p.has(x))) };
};

type RGB = [number, number, number];
const parse = (h: string): RGB => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
const blend = (a: RGB, b: RGB, t: number): RGB => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
const css = (c: RGB) => `rgb(${c[0] | 0},${c[1] | 0},${c[2] | 0})`;
const WHITE: RGB = [255, 255, 255];
const BLACK: RGB = [0, 0, 0];
const rgbCache = new Map<string, RGB>();
const rgb = (h: string): RGB => {
  let c = rgbCache.get(h);
  if (!c) rgbCache.set(h, (c = parse(h)));
  return c;
};

const FLAT = new Set<Part>(['floor', 'cable', 'band']);
const GEAR = new Set<Part>(['steel', 'plate', 'pad', 'frame', 'band', 'cable', 'floor', 'wood']);

const tone = (s: Shape, ink: FigureInk, lit: Lit, glow: number): RGB => {
  switch (s.part) {
    case 'steel': case 'plate': case 'pad': case 'frame': case 'band': case 'cable': case 'floor': case 'wood':
      return s.part === 'wood' ? blend(rgb(ink.far), rgb(ink.wood), 0.4 + 0.6 * s.near) : rgb(ink[s.part]);
    default: {
      const own = s.part === 'skin' ? rgb(ink.skin) : s.part === 'base' ? rgb(ink.base) : rgb(ink.body);
      let c = own;
      if (lit.primary.has(s.part)) c = blend(own, rgb(ink.primary), glow);
      else if (lit.secondary.has(s.part)) c = blend(own, rgb(ink.secondary), glow * 0.9);
      return blend(rgb(ink.far), c, 0.42 + 0.58 * s.near);
    }
  }
};

/** Where the figure goes: pixels per metre, the point it is centred on, and how far that is from the middle of the canvas. */
export interface Place { k: number; x: number; y: number; ox: number; oy: number }
/** Paint one frame into the middle of a canvas. `glow` 0–1 lights the working muscles. */
export function paintFigure(
  ctx: CanvasRenderingContext2D, fig: Figure, sec: number, cam: Camera, w: number, h: number, at: Place, ink: FigureInk, lit: Lit, glow = 1, floor = true,
) {
  const { k } = at;
  ctx.setTransform(k, 0, 0, k, w / 2 + at.ox - at.x * k, h / 2 + at.oy - at.y * k);
  ctx.lineJoin = 'round';
  ctx.lineCap = 'round';
  const shapes = fig.shapes(sec, cam);
  if (floor) {
    // Contact shadow: an ellipse on the ground under whatever is lowest.
    let x0 = Infinity, x1 = -Infinity;
    for (const s of shapes) if (!GEAR.has(s.part)) { x0 = Math.min(x0, s.box[0]); x1 = Math.max(x1, s.box[2]); }
    const cx = (x0 + x1) / 2;
    const rx = Math.max(0.34, (x1 - x0) * 0.56);
    const ry = Math.max(0.04, Math.sin((cam.pitch * Math.PI) / 180)) * rx;
    ctx.save();
    ctx.translate(cx, 0.01);
    ctx.scale(1, ry / rx);
    const g = ctx.createRadialGradient(0, 0, 0, 0, 0, rx);
    g.addColorStop(0, `rgba(${ink.shadow},.5)`);
    g.addColorStop(0.6, `rgba(${ink.shadow},.22)`);
    g.addColorStop(1, `rgba(${ink.shadow},0)`);
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(0, 0, rx, 0, 7);
    ctx.fill();
    ctx.restore();
  }
  const outline = rgb(ink.outline);
  ctx.lineWidth = Math.max(0.0065, 0.9 / k);
  for (const s of shapes) {
    const c = tone(s, ink, lit, glow);
    const path = new Path2D(s.d);
    if (s.line) {
      ctx.save();
      ctx.lineWidth = Math.max(s.line, 1 / k);
      ctx.strokeStyle = css(c);
      ctx.stroke(path);
      ctx.restore();
      continue;
    }
    if (FLAT.has(s.part)) ctx.fillStyle = css(c);
    else {
      const g = ctx.createLinearGradient(s.lit[0], s.lit[1], s.lit[2], s.lit[3]);
      g.addColorStop(0, css(blend(c, WHITE, 0.2)));
      g.addColorStop(0.42, css(c));
      g.addColorStop(1, css(blend(c, BLACK, 0.34)));
      ctx.fillStyle = g;
    }
    ctx.fill(path);
    if (s.part !== 'floor') {
      ctx.strokeStyle = css(outline);
      ctx.stroke(path);
    }
  }
}
