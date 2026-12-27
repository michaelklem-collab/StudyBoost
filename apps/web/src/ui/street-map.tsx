import { useEffect, useLayoutEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { LocateFixed, Map as MapIcon, Maximize2, Minimize2, Minus, Plus } from 'lucide-react';
import { setSettings, useSettings } from '../lib/store.ts';
import { cx } from './kit.tsx';

/**
 * A route on a street map. The pictures come from OpenStreetMap, which then sees which area is looked at, so people are
 * asked first. Without them the route is drawn on a plain grid and nothing is sent anywhere.
 */
const TILES = 'https://tile.openstreetmap.org'; const S = 256; const FAR = 19;
export interface Spot { lat: number; lon: number; cut?: boolean }
type XY = readonly [number, number];
/** Web Mercator, with the whole world from 0 to 1. */
const flat = (p: Spot): XY => { const s = Math.min(0.9999, Math.max(-0.9999, Math.sin((p.lat * Math.PI) / 180))); return [(p.lon + 180) / 360, 0.5 - Math.log((1 + s) / (1 - s)) / (4 * Math.PI)]; };
const metresAcross = (y: number, z: number) => (40_075_017 * Math.cos(2 * Math.atan(Math.exp(Math.PI * (1 - 2 * y))) - Math.PI / 2)) / (S * 2 ** z);

export function StreetMap({ line, here, other, mark, className, label, children }: { line: readonly Spot[]; /** Where the person is now. The map keeps it in the middle. */ here?: (Spot & { acc?: number | undefined }) | undefined; /** Where the earlier run was at this moment. */ other?: Spot | undefined; /** A point on the way, while a route plays back. */ mark?: Spot | undefined; className?: string; label: string; children?: ReactNode }) {
  const { run } = useSettings(); const streets = run.streets === 'on' && !__PAGE__; const box = useRef<HTMLDivElement>(null); const [[w, h], setSize] = useState<XY>([0, 0]); const [view, setView] = useState<{ x: number; y: number; z: number } | null>(null); const [big, setBig] = useState(false); const [bad, setBad] = useState(0);
  useLayoutEffect(() => { const el = box.current!; const see = () => setSize([el.clientWidth, el.clientHeight]); see(); const o = new ResizeObserver(see); o.observe(el); return () => o.disconnect(); }, []);
  useEffect(() => { if (!big) return undefined; const esc = (e: KeyboardEvent) => { if (e.key === 'Escape') setBig(false); }; addEventListener('keydown', esc); document.documentElement.style.overflow = 'hidden'; return () => { removeEventListener('keydown', esc); document.documentElement.style.overflow = ''; }; }, [big]);
  const pts = useMemo(() => line.map(flat), [line]);
  const auto = useMemo(() => {
    if (here) { const [x, y] = flat(here); return { x, y, z: Math.min(16.5, 16.5 - Math.log2(Math.max(1, (here.acc ?? 0) / 60))) }; }
    if (!pts.length || !w) return { x: 0.5, y: 0.35, z: 2 };
    const xs = pts.map((p) => p[0]); const ys = pts.map((p) => p[1]); const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
    return { x: (x0 + x1) / 2, y: (y0 + y1) / 2, z: Math.min(17, Math.max(1, Math.log2(Math.min((w - 56) / Math.max(x1 - x0, 1e-7), (h - 56) / Math.max(y1 - y0, 1e-7)) / S))) };
  }, [here?.lat, here?.lon, here?.acc, pts, w, h]); // eslint-disable-line react-hooks/exhaustive-deps
  const v = view ?? auto; const world = S * 2 ** v.z; const at = ([x, y]: XY): XY => [(x - v.x) * world + w / 2, (y - v.y) * world + h / 2];
  const d = useMemo(() => pts.map((p, i) => { const [x, y] = at(p); return `${i && !line[i]!.cut ? 'L' : 'M'}${x.toFixed(1)} ${y.toFixed(1)}`; }).join(''), [pts, v.x, v.y, v.z, w, h]); // eslint-disable-line react-hooks/exhaustive-deps
  const z = Math.min(FAR, Math.max(0, Math.round(v.z))); const size = S * 2 ** (v.z - z); const n = 2 ** z; const tiles: { k: string; x: number; y: number; url: string }[] = [];
  if (streets && w) for (let i = Math.floor(v.x * n - w / 2 / size); i <= (v.x * n + w / 2 / size); i++) for (let j = Math.max(0, Math.floor(v.y * n - h / 2 / size)); j <= Math.min(n - 1, v.y * n + h / 2 / size); j++) { const c = ((i % n) + n) % n; tiles.push({ k: `${z}/${i}/${j}`, x: (i - v.x * n) * size + w / 2, y: (j - v.y * n) * size + h / 2, url: `${TILES}/${z}/${c}/${j}.png` }); }
  const zoom = (by: number, px = w / 2, py = h / 2) => setView((o) => { const a = o ?? auto; const nz = Math.min(18.5, Math.max(1, a.z + by)); const k = 1 / (S * 2 ** a.z) - 1 / (S * 2 ** nz); return { z: nz, x: a.x + (px - w / 2) * k, y: a.y + (py - h / 2) * k }; });
  // One finger scrolls the page past a small map. A mouse, or a finger on the large one, moves the map.
  const held = useRef(new Map<number, XY>());
  const move = (e: React.PointerEvent) => {
    const was = held.current.get(e.pointerId); if (!was) return; const now: XY = [e.clientX, e.clientY]; const rest = [...held.current].find(([id]) => id !== e.pointerId)?.[1]; held.current.set(e.pointerId, now); const r = box.current!.getBoundingClientRect();
    if (rest) { const a = Math.hypot(was[0] - rest[0], was[1] - rest[1]); const b = Math.hypot(now[0] - rest[0], now[1] - rest[1]); if (a > 10 && b > 10) zoom(Math.log2(b / a), (now[0] + rest[0]) / 2 - r.left, (now[1] + rest[1]) / 2 - r.top); return; }
    setView((o) => { const a = o ?? auto; const s = S * 2 ** a.z; return { ...a, x: a.x - (now[0] - was[0]) / s, y: Math.min(1, Math.max(0, a.y - (now[1] - was[1]) / s)) }; });
  };
  const lift = (e: React.PointerEvent) => held.current.delete(e.pointerId);
  const bar = [30, 50, 100, 200, 500, 1000, 2000, 5000, 10_000, 50_000, 200_000, 1_000_000].find((m) => m / metresAcross(v.y, v.z) > 44) ?? 5_000_000; const px = bar / metresAcross(v.y, v.z);
  const tool = 'press grid size-11 place-items-center rounded-full bg-card/92 text-ink shadow-lift border border-line'; const a = pts[0] && at(pts[0]); const b = pts.at(-1) && at(pts.at(-1)!); const me = here && at(flat(here)); const you = other && at(flat(other)); const now = mark && at(flat(mark));
  return (
    <div ref={box} role="group" aria-label={label} className={cx('isolate overflow-hidden bg-raise select-none', big ? 'fixed! inset-0 z-50 touch-none' : cx('relative touch-pan-y', className))} onPointerDown={(e) => { if ((e.target as Element).closest('button, a') || (!big && e.pointerType !== 'mouse')) return; e.currentTarget.setPointerCapture(e.pointerId); held.current.set(e.pointerId, [e.clientX, e.clientY]); }} onPointerMove={move} onPointerUp={lift} onPointerCancel={lift}>
      {!streets && <div aria-hidden className="absolute inset-0 opacity-70" style={{ backgroundImage: 'linear-gradient(var(--line) 1px, transparent 1px), linear-gradient(90deg, var(--line) 1px, transparent 1px)', backgroundSize: `${px}px ${px}px`, backgroundPosition: `${w / 2 - v.x * world}px ${h / 2 - v.y * world}px` }} />}
      {streets && <div aria-hidden className="tiles absolute inset-0">{tiles.map((t) => <img key={t.k} src={t.url} alt="" draggable={false} referrerPolicy="strict-origin-when-cross-origin" onError={(e) => { e.currentTarget.style.visibility = 'hidden'; setBad((x) => x + 1); }} className="absolute max-w-none" style={{ left: Math.floor(t.x), top: Math.floor(t.y), width: Math.ceil(size) + 1, height: Math.ceil(size) + 1 }} />)}</div>}
      <svg className="pointer-events-none absolute inset-0 h-full w-full" role="img" aria-label={line.length > 1 ? 'The route, north up' : 'Map, north up'}>
        {here?.acc !== undefined && me && <circle cx={me[0]} cy={me[1]} r={Math.min(h, here.acc / metresAcross(v.y, v.z))} fill="var(--water)" opacity="0.16" />}
        <path d={d} fill="none" stroke="var(--bg)" strokeWidth="8" strokeLinecap="round" strokeLinejoin="round" opacity="0.55" /><path d={d} fill="none" stroke="var(--train)" strokeWidth="4.5" strokeLinecap="round" strokeLinejoin="round" />
        {a && pts.length > 1 && <circle cx={a[0]} cy={a[1]} r="6" fill="var(--card)" stroke="var(--ink)" strokeWidth="2.5" />}{b && pts.length > 1 && !here && <circle cx={b[0]} cy={b[1]} r="6.5" fill="var(--ink)" stroke="var(--card)" strokeWidth="2" />}
        {you && <circle cx={you[0]} cy={you[1]} r="8" fill="var(--recover)" stroke="white" strokeWidth="2.5" />}{me && <circle cx={me[0]} cy={me[1]} r="8.5" fill="var(--water)" stroke="white" strokeWidth="3" />}{now && <circle cx={now[0]} cy={now[1]} r="9" fill="var(--train)" stroke="white" strokeWidth="3" />}
      </svg>
      {run.streets !== 'on' && !__PAGE__ && <div className="absolute inset-x-3 bottom-9 flex justify-center"><button type="button" onClick={() => setSettings({ run: { ...run, streets: 'on' } })} className="press flex min-h-11 items-center gap-2 rounded-full bg-ink px-4 text-left text-sm leading-tight font-semibold text-bg shadow-lift"><MapIcon size={18} aria-hidden /><span>Show streets<span className="block text-xs font-normal opacity-75">Loads the map from OpenStreetMap</span></span></button></div>}
      {streets && bad > 2 && bad >= tiles.length && <p className="absolute inset-x-0 top-3 text-center text-sm text-ink2">The street map couldn’t load. Your route is still recorded.</p>}
      <div className={cx('absolute right-3 grid gap-2', big ? 'top-[max(0.75rem,var(--sat))]' : 'top-3')}>
        <button type="button" className={tool} aria-label={big ? 'Make the map smaller' : 'Make the map larger'} onClick={() => setBig(!big)}>{big ? <Minimize2 size={19} aria-hidden /> : <Maximize2 size={18} aria-hidden />}</button>
        {(big || h > 250) && <><button type="button" className={tool} aria-label="Zoom in" onClick={() => zoom(1)}><Plus size={20} aria-hidden /></button><button type="button" className={tool} aria-label="Zoom out" onClick={() => zoom(-1)}><Minus size={20} aria-hidden /></button></>}
        {view && <button type="button" className={tool} aria-label={here ? 'Back to where I am' : 'Show the whole route'} onClick={() => setView(null)}><LocateFixed size={19} aria-hidden /></button>}
      </div>
      <div className={cx('absolute left-3 text-[0.6875rem] text-ink', big ? 'bottom-[max(0.5rem,var(--sab))]' : 'bottom-1.5')}><span className="block border-x border-b border-ink px-1 text-center" style={{ width: px }}>{bar >= 1000 ? `${bar / 1000} km` : `${bar} m`}</span></div>
      {streets && <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer" className={cx('absolute right-0 rounded-tl-lg bg-card/85 px-2 py-0.5 text-[0.6875rem] text-ink', big ? 'bottom-[var(--sab)]' : 'bottom-0')}>© OpenStreetMap contributors</a>}
      {children}
    </div>
  );
}
