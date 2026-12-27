import { BRAND } from '@tensile/core';
import { MARK } from '../ui/logo.tsx';

/** Draws a picture of a session or a month to share, on the device. A route is drawn as a shape without a map, so it doesn't give away where someone lives. */
export interface CardArt { hue: 'train' | 'fuel' | 'recover' | 'sun'; over: string; title: string; stats: { value: string; label: string }[]; route?: readonly { lat: number; lon: number }[]; lines?: { title: string; note: string }[]; cells?: { day: string; minutes: number; sessions: number }[]; lead?: number }
const HUES = { train: ['#f0713c', '#5a2412'], fuel: ['#23b394', '#0c4034'], recover: ['#8f9df8', '#2b3170'], sun: ['#e0ab3a', '#553d0c'] } as const;
const W = 1080; const H = 1350; const P = 84;
export async function drawCard(o: CardArt): Promise<Blob> {
  const face = '"Mona Sans Variable", system-ui, sans-serif'; await Promise.all(['800 100px', '600 40px'].map((f) => document.fonts.load(`${f} ${face}`).catch(() => undefined)));
  const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d')!; const [hot, deep] = HUES[o.hue]; const font = (w: number, px: number) => { g.font = `${w} ${px}px ${face}`; };
  g.fillStyle = '#0b0c0e'; g.fillRect(0, 0, W, H); const glow = g.createRadialGradient(W * 0.6, H * 0.36, 40, W * 0.6, H * 0.36, 950); glow.addColorStop(0, `${hot}b0`); glow.addColorStop(0.55, deep); glow.addColorStop(1, '#0b0c0e'); g.fillStyle = glow; g.fillRect(0, 0, W, H);
  const fit = (text: string, w: number, px: number, max: number) => { font(w, px); let s = px; while (g.measureText(text).width > max && s > 30) { s -= 2; font(w, s); } return s; };
  const cut = (text: string, max: number) => { let t = text; while (t && g.measureText(t === text ? t : `${t}…`).width > max) t = t.slice(0, -1).trimEnd(); return t === text ? t : `${t}…`; };
  g.fillStyle = '#ffffffcc'; font(600, 36); g.fillText(cut(o.over, W - 2 * P), P, 128); g.fillStyle = '#fff'; const size = fit(o.title, 800, 92, W - 2 * P); g.fillText(cut(o.title, W - 2 * P), P, 150 + size);
  const top = 200 + size; const bottom = 960; const mid = (top + bottom) / 2;
  if (o.route && o.route.length > 1) {
    const k = Math.cos((o.route[0]!.lat * Math.PI) / 180); const xs = o.route.map((p) => p.lon * k); const ys = o.route.map((p) => -p.lat); const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)]; const s = Math.min((W - 2 * P - 60) / Math.max(x1 - x0, 1e-6), (bottom - top - 90) / Math.max(y1 - y0, 1e-6));
    const at = (i: number) => [W / 2 + (xs[i]! - (x0 + x1) / 2) * s, mid + (ys[i]! - (y0 + y1) / 2) * s] as const; g.lineCap = g.lineJoin = 'round'; for (const [w, col] of [[30, '#0000003d'], [14, '#fff']] as const) { g.beginPath(); o.route.forEach((_, i) => g.lineTo(...at(i))); g.lineWidth = w; g.strokeStyle = col; g.stroke(); }
    for (const [i, col] of [[0, '#fff'], [o.route.length - 1, hot]] as const) { g.beginPath(); g.arc(...at(i), 17, 0, 7); g.fillStyle = col; g.fill(); g.lineWidth = 7; g.strokeStyle = '#0b0c0e'; g.stroke(); }
  } else if (o.lines?.length) {
    const gap = Math.min(118, (bottom - top - 40) / o.lines.length); o.lines.forEach((l, i) => { const y = top + 70 + i * gap; g.fillStyle = '#fff'; font(700, 44); g.fillText(cut(l.title, W - 2 * P), P, y); g.fillStyle = '#ffffffb0'; font(500, 32); g.fillText(cut(l.note, W - 2 * P), P, y + 44); });
  } else if (o.cells) {
    const lead = o.lead ?? 0; const rows = Math.ceil((lead + o.cells.length) / 7); const year = o.cells.length > 40; const s = year ? (W - 2 * P) / rows : Math.min((W - 2 * P) / 7, (bottom - top - 30) / rows); const most = Math.max(30, ...o.cells.map((x) => x.minutes)); const wide = year ? rows * s : 7 * s; const x0 = (W - wide) / 2; const y0 = mid - ((year ? 7 : rows) * s) / 2;
    o.cells.forEach((x, i) => { const n = i + lead; const [a, b] = year ? [Math.floor(n / 7), n % 7] : [n % 7, Math.floor(n / 7)]; g.fillStyle = x.sessions ? '#fff' : '#ffffff24'; g.globalAlpha = x.sessions ? 0.5 + 0.5 * Math.min(1, x.minutes / most) : 1; g.beginPath(); g.roundRect(x0 + a * s + s * 0.06, y0 + b * s + s * 0.06, s * 0.88, s * 0.88, s * 0.24); g.fill(); g.globalAlpha = 1; });
  }
  const n = Math.min(3, o.stats.length); const col = (W - 2 * P) / Math.max(1, n); o.stats.slice(0, 3).forEach((x, i) => { g.fillStyle = '#fff'; fit(x.value, 800, 78, col - 24); g.fillText(x.value, P + i * col, 1100); g.fillStyle = '#ffffffb8'; fit(x.label, 500, 32, col - 24); g.fillText(x.label, P + i * col, 1150); });
  g.save(); g.translate(P - 8, 1218); g.scale(1.05, 1.05); g.fillStyle = '#fff'; g.fill(new Path2D(MARK)); g.restore(); g.fillStyle = '#fff'; font(800, 46); g.fillText(BRAND.name, P + 74, 1267);
  return new Promise((ok, no) => c.toBlob((b) => (b ? ok(b) : no(new Error('The picture couldn’t be made.'))), 'image/png'));
}
