import { useCallback, useId, useMemo, useRef, useState, type ReactNode } from 'react';
import { ChartNoAxesColumn, Table2 } from 'lucide-react';
import { Card, cx, IconButton } from '../ui/kit.tsx';

export type Hue = 'train' | 'fuel' | 'recover' | 'sun' | 'habit' | 'water';
const v = (h: Hue) => `var(--${h})`;
export function useWidth(): [(el: HTMLElement | null) => void, number] {
  const [w, set] = useState(0); const ro = useRef<ResizeObserver | null>(null);
  const ref = useCallback((el: HTMLElement | null) => { ro.current?.disconnect(); if (el) { set(el.clientWidth); ro.current = new ResizeObserver(() => set(el.clientWidth)); ro.current.observe(el); } }, []);
  return [ref, w];
}
const nice = (max: number, n = 3) => { if (max <= 0) return [0, 1]; const raw = max / n; const p = 10 ** Math.floor(Math.log10(raw)); const s = [1, 2, 2.5, 5, 10].find((x) => x * p >= raw)! * p; const out = [0]; while (out.at(-1)! < max - s * 1e-6) out.push(out.at(-1)! + s); return out; };
const niceRange = (lo: number, hi: number) => { if (hi === lo) { hi += Math.max(1, Math.abs(hi) * 0.05); lo -= Math.max(1, Math.abs(lo) * 0.05); } const raw = (hi - lo) / 3; const p = 10 ** Math.floor(Math.log10(raw)); const s = [1, 2, 2.5, 5, 10].find((x) => x * p >= raw)! * p; const a = Math.floor(lo / s) * s; const out = [a]; while (out.at(-1)! < hi - s * 1e-6) out.push(out.at(-1)! + s); return out; };
const Tip = ({ x, w, children }: { x: number; w: number; children: ReactNode }) => <div className="pointer-events-none absolute top-0 z-10 w-max max-w-52 rounded-xl bg-ink px-3 py-2 text-xs text-bg shadow-lift" style={x > w / 2 ? { right: Math.max(0, w - x + 10) } : { left: x + 10 }}>{children}</div>;
export const Legend = ({ items }: { items: { name: string; hue: Hue; line?: boolean }[] }) => <ul className="mt-3 flex flex-wrap gap-x-4 gap-y-1 text-xs text-ink2">{items.map((i) => <li key={i.name} className="flex items-center gap-1.5"><span className={i.line ? 'h-0.5 w-3.5 rounded' : 'size-2.5 rounded-[3px]'} style={{ background: v(i.hue) }} />{i.name}</li>)}</ul>;

export interface TableData { cols: string[]; rows: (string | number)[][] }
/** Every chart has a table behind it, for screen readers and for anyone who prefers numbers. */
export function ChartCard({ title, note, value, valueNote, table, action, children, className }: { title: string; note?: ReactNode; value?: ReactNode; valueNote?: ReactNode; table: TableData; action?: ReactNode; children: ReactNode; className?: string }) {
  const [flat, setFlat] = useState(false);
  return (
    <Card className={className ?? ''} aria-label={title}>
      <div className="mb-3 flex items-start gap-2"><div className="min-w-0 flex-1"><h2 className="text-[1.0625rem]">{title}</h2>{note && <p className="mt-0.5 text-[0.8125rem] text-ink2">{note}</p>}</div>{action && <div className="-mt-2 shrink-0">{action}</div>}<IconButton icon={flat ? ChartNoAxesColumn : Table2} size={18} className="-mt-2 -mr-2" label={flat ? 'Show chart' : 'Show as table'} onClick={() => setFlat(!flat)} /></div>
      {value !== undefined && <div className="mb-4 flex items-baseline gap-2"><span className="big text-3xl">{value}</span>{valueNote && <span className="text-sm text-ink2">{valueNote}</span>}</div>}
      {flat ? <div className="max-h-72 overflow-auto"><table className="num w-full text-sm"><thead><tr>{table.cols.map((c, i) => <th key={c} scope="col" className={cx('sticky top-0 bg-card py-1.5 font-medium text-ink2', i ? 'text-right' : 'text-left')}>{c}</th>)}</tr></thead><tbody>{table.rows.map((r, i) => <tr key={i} className="border-t border-line">{r.map((c, j) => <td key={j} className={cx('py-1.5', j ? 'text-right' : 'text-left')}>{c}</td>)}</tr>)}</tbody></table></div> : children}
    </Card>
  );
}

export interface Series { name: string; hue: Hue; points: { x: number; y: number }[] }
export function LineChart({ series, height = 180, fx, fy, zero, label, area = series.length === 1, band }: { series: Series[]; height?: number; fx: (x: number) => string; fy: (y: number) => string; zero?: boolean; label: string; area?: boolean; band?: { lo: number; hi: number; name: string } }) {
  const [ref, w] = useWidth(); const [at, setAt] = useState<number | null>(null); const id = useId();
  const g = useMemo(() => {
    const all = series.flatMap((s) => s.points); if (!all.length || !w) return null;
    const ys = [...all.map((p) => p.y), ...(band ? [band.lo, band.hi] : [])];
    const ticks = zero ? nice(Math.max(...ys)) : niceRange(Math.min(...ys), Math.max(...ys));
    const left = 8 + Math.max(...ticks.map((t) => fy(t).length)) * 6.4;
    const [x0, x1] = [Math.min(...all.map((p) => p.x)), Math.max(...all.map((p) => p.x))];
    const [y0, y1] = [ticks[0]!, ticks.at(-1)!];
    const X = (x: number) => (x1 === x0 ? (left + w) / 2 : left + 6 + ((x - x0) / (x1 - x0)) * (w - left - 14));
    const Y = (y: number) => 8 + (1 - (y - y0) / (y1 - y0)) * (height - 32);
    return { ticks, left, X, Y, x0, x1, xs: [...new Set(all.map((p) => p.x))].sort((a, b) => a - b) };
  }, [series, w, height, zero, fy, band]);
  const near = (px: number) => (g ? g.xs.reduce((b, x) => (Math.abs(g.X(x) - px) < Math.abs(g.X(b) - px) ? x : b), g.xs[0]!) : null);
  const step = (d: number) => { if (!g) return; const i = at === null ? g.xs.length - 1 : g.xs.indexOf(at) + d; setAt(g.xs[Math.max(0, Math.min(g.xs.length - 1, i))]!); };
  return (
    <div>
      <div ref={ref} className="relative touch-pan-y select-none" style={{ height }} role="img" aria-label={label} tabIndex={0} onKeyDown={(e) => { if (e.key === 'ArrowLeft') { e.preventDefault(); step(-1); } if (e.key === 'ArrowRight') { e.preventDefault(); step(1); } if (e.key === 'Escape') setAt(null); }} onBlur={() => setAt(null)} onPointerMove={(e) => setAt(near(e.clientX - e.currentTarget.getBoundingClientRect().left))} onPointerDown={(e) => setAt(near(e.clientX - e.currentTarget.getBoundingClientRect().left))} onPointerLeave={() => setAt(null)}>
        {g && <svg width={w} height={height} className="block overflow-visible">
          <defs>{series.map((s) => <linearGradient key={s.name} id={`${id}${s.hue}`} x1="0" x2="0" y1="0" y2="1"><stop offset="0" stopColor={v(s.hue)} stopOpacity=".2" /><stop offset="1" stopColor={v(s.hue)} stopOpacity="0" /></linearGradient>)}</defs>
          {band && <rect x={g.left} width={Math.max(0, w - g.left)} y={g.Y(band.hi)} height={Math.max(1, g.Y(band.lo) - g.Y(band.hi))} fill="var(--ink)" opacity=".06" rx="4" />}
          {g.ticks.map((t) => <g key={t}><line x1={g.left} x2={w} y1={g.Y(t)} y2={g.Y(t)} stroke="var(--line)" /><text x={g.left - 8} y={g.Y(t) + 4} textAnchor="end" className="num fill-ink3 text-[11px]">{fy(t)}</text></g>)}
          <text x={g.X(g.x0)} y={height - 4} textAnchor={g.x0 === g.x1 ? 'middle' : 'start'} className="fill-ink3 text-[11px]">{fx(g.x0)}</text>{g.x1 !== g.x0 && <text x={w} y={height - 4} textAnchor="end" className="fill-ink3 text-[11px]">{fx(g.x1)}</text>}
          {at !== null && <line x1={g.X(at)} x2={g.X(at)} y1="4" y2={height - 24} stroke="var(--line2)" />}
          {series.map((s) => { const d = s.points.map((p, i) => `${i ? 'L' : 'M'}${g.X(p.x).toFixed(1)} ${g.Y(p.y).toFixed(1)}`).join(''); const end = s.points.at(-1); return end && <g key={s.name}>{area && s.points.length > 1 && <path d={`${d}L${g.X(end.x)} ${height - 24}L${g.X(s.points[0]!.x)} ${height - 24}Z`} fill={`url(#${id}${s.hue})`} />}<path d={d} fill="none" stroke={v(s.hue)} strokeWidth="2" strokeLinejoin="round" strokeLinecap="round" />{s.points.filter((p) => p.x === at || p === end).map((p) => <circle key={p.x} cx={g.X(p.x)} cy={g.Y(p.y)} r="4.5" fill={v(s.hue)} stroke="var(--card)" strokeWidth="2" />)}</g>; })}
        </svg>}
        {g && at !== null && <Tip x={g.X(at)} w={w}><div className="mb-0.5 opacity-70">{fx(at)}</div>{series.map((s) => { const p = s.points.find((q) => q.x === at); return p && <div key={s.name} className="flex items-center gap-1.5 font-semibold">{series.length > 1 && <span className="h-0.5 w-3" style={{ background: v(s.hue) }} />}{fy(p.y)}{series.length > 1 && <span className="font-normal opacity-70">{s.name}</span>}</div>; })}</Tip>}
      </div>
      {(series.length > 1 || band) && <Legend items={series.map((s) => ({ name: s.name, hue: s.hue, line: true }))} />}
      {band && <p className="mt-1 text-xs text-ink3">Shaded: {band.name}</p>}
    </div>
  );
}

export interface Bar { label: string; full?: string; value: number; parts?: { hue: Hue; value: number }[]; dim?: boolean }
export function BarChart({ bars, hue, height = 160, fy, label, goal, legend }: { bars: Bar[]; hue: Hue; height?: number; fy: (y: number) => string; label: string; goal?: { value: number; name: string }; legend?: { name: string; hue: Hue }[] }) {
  const [ref, w] = useWidth(); const [at, setAt] = useState<number | null>(null);
  const top = nice(Math.max(...bars.map((b) => b.value), goal?.value ?? 0, 0.001)); const left = 8 + Math.max(...top.map((t) => fy(t).length)) * 6.4;
  const slot = Math.max(0, (w - left) / Math.max(1, bars.length)); const bw = Math.min(24, Math.max(3, slot * 0.62)); const base = height - 22; const Y = (y: number) => 6 + (1 - y / top.at(-1)!) * (base - 6);
  const every = Math.ceil(bars.length / Math.max(1, Math.floor((w - left) / 38)));
  const shape = (x: number, y0: number, y1: number, round: boolean) => { const h = y0 - y1; const r = round ? Math.min(4, h, bw / 2) : 0; return `M${x} ${y0}V${y1 + r}Q${x} ${y1} ${x + r} ${y1}H${x + bw - r}Q${x + bw} ${y1} ${x + bw} ${y1 + r}V${y0}Z`; };
  const pick = (px: number) => { const i = Math.floor((px - left) / slot); setAt(i >= 0 && i < bars.length ? i : null); };
  const on = at === null ? undefined : bars[at];
  return (
    <div>
      <div ref={ref} className="relative touch-pan-y select-none" style={{ height }} role="img" aria-label={label} tabIndex={0} onKeyDown={(e) => { const d = e.key === 'ArrowLeft' ? -1 : e.key === 'ArrowRight' ? 1 : 0; if (d) { e.preventDefault(); setAt(Math.max(0, Math.min(bars.length - 1, (at ?? (d > 0 ? -1 : bars.length)) + d))); } }} onBlur={() => setAt(null)} onPointerMove={(e) => pick(e.clientX - e.currentTarget.getBoundingClientRect().left)} onPointerDown={(e) => pick(e.clientX - e.currentTarget.getBoundingClientRect().left)} onPointerLeave={() => setAt(null)}>
        {w > 0 && <svg width={w} height={height} className="block">
          {top.map((t) => <g key={t}><line x1={left} x2={w} y1={Y(t)} y2={Y(t)} stroke="var(--line)" /><text x={left - 8} y={Y(t) + 4} textAnchor="end" className="num fill-ink3 text-[11px]">{fy(t)}</text></g>)}
          {bars.map((b, i) => { const x = left + slot * i + (slot - bw) / 2; let y = 0; const parts = (b.parts ?? [{ hue, value: b.value }]).filter((p) => p.value > 0); return <g key={i} opacity={at !== null && at !== i ? 0.45 : b.dim ? 0.5 : 1} className="transition-opacity">{parts.map((p, j) => { const a = Y(y); y += p.value; const z = Y(y); const last = j === parts.length - 1; return <path key={j} d={shape(x, a - (j ? 1 : 0), Math.min(z + (last ? 0 : 1), a - 1), last)} fill={v(p.hue)} />; })}{i % every === 0 && <text x={x + bw / 2} y={height - 5} textAnchor="middle" className="fill-ink3 text-[11px]">{b.label}</text>}</g>; })}
          {goal && <line x1={left} x2={w} y1={Y(goal.value)} y2={Y(goal.value)} stroke="var(--ink2)" strokeWidth="1.5" strokeDasharray="4 4" />}
        </svg>}
        {on && <Tip x={left + slot * (at! + 0.5)} w={w}><div className="opacity-70">{on.full ?? on.label}</div><div className="font-semibold">{fy(on.value)}</div>{on.parts && legend && on.parts.map((p, i) => p.value > 0 && <div key={i} className="flex items-center gap-1.5"><span className="size-2 rounded-[2px]" style={{ background: v(p.hue) }} />{fy(p.value)} <span className="opacity-70">{legend[i]?.name}</span></div>)}</Tip>}
      </div>
      {legend && <Legend items={legend} />}{goal && <p className="mt-2 text-xs text-ink3">Dashed line: {goal.name}</p>}
    </div>
  );
}

/** Rows of labelled bars, for comparing named things. */
export const RowBars = ({ rows, hue, max, text }: { rows: { id: string; label: string; value: number; range?: [number, number]; dim?: boolean }[]; hue: Hue; max?: number; text: (n: number) => string }) => {
  const top = max ?? Math.max(1, ...rows.map((r) => Math.max(r.value, r.range?.[1] ?? 0)));
  return <ul className="space-y-3">{rows.map((r) => <li key={r.id} className="grid grid-cols-[5.5rem_1fr_3.25rem] items-center gap-3 text-sm"><span className="truncate text-ink2">{r.label}</span><span className="relative h-3.5">{r.range && <span className="absolute inset-y-0 rounded bg-ink/10" style={{ left: `${(r.range[0] / top) * 100}%`, width: `${((r.range[1] - r.range[0]) / top) * 100}%` }} />}<span className="absolute inset-y-[3px] left-0 rounded-r-[4px] transition-[width] duration-500" style={{ width: `${Math.min(100, (r.value / top) * 100)}%`, background: v(hue), opacity: r.dim ? 0.55 : 1 }} /></span><span className="num text-right font-medium">{text(r.value)}</span></li>)}</ul>;
};

/** A year or season of training at a glance. */
export function Heat({ cells, firstDay = 0, fmtDay }: { cells: { day: string; minutes: number; sessions: number }[]; firstDay?: 0 | 6; fmtDay: (d: string) => string }) {
  const [ref, w] = useWidth(); const [at, setAt] = useState<number | null>(null);
  const lead = cells.length ? (new Date(`${cells[0]!.day}T12:00`).getDay() + 6 + (firstDay === 6 ? 1 : 0)) % 7 : 0;
  const cols = Math.ceil((cells.length + lead) / 7); const s = Math.min(18, (w - 2) / Math.max(1, cols)); const on = at === null ? undefined : cells[at];
  const lvl = (m: number) => (m <= 0 ? 0 : m < 25 ? 0.32 : m < 50 ? 0.55 : m < 80 ? 0.78 : 1);
  return <div><div ref={ref} className="relative" onPointerLeave={() => setAt(null)} onPointerMove={(e) => { const r = e.currentTarget.getBoundingClientRect(); const i = Math.floor((e.clientX - r.left) / s) * 7 + Math.floor((e.clientY - r.top) / s) - lead; setAt(i >= 0 && i < cells.length ? i : null); }}>
    {w > 0 && <svg width={w} height={s * 7} role="img" aria-label={`${cells.filter((c) => c.sessions).length} active days out of ${cells.length}`}>{cells.map((c, i) => { const k = i + lead; return <rect key={c.day} x={Math.floor(k / 7) * s + 1} y={(k % 7) * s + 1} width={s - 2} height={s - 2} rx={Math.min(4, s / 4)} fill={c.minutes ? 'var(--train)' : 'var(--well)'} opacity={c.minutes ? lvl(c.minutes) : 1} stroke={i === at ? 'var(--ink)' : 'none'} />; })}</svg>}
    {on && <Tip x={Math.floor((at! + lead) / 7) * s} w={w}><div className="opacity-70">{fmtDay(on.day)}</div><div className="font-semibold">{on.sessions ? `${Math.round(on.minutes)} min` : 'Rest'}</div></Tip>}
  </div><div className="mt-2.5 flex items-center justify-end gap-1 text-xs text-ink3">Less {[0, 20, 40, 70, 90].map((m) => <span key={m} className="size-2.5 rounded-[3px]" style={{ background: m ? 'var(--train)' : 'var(--well)', opacity: m ? lvl(m) : 1 }} />)} More</div></div>;
}
export const Spark = ({ values, hue, w = 88, h = 28 }: { values: number[]; hue: Hue; w?: number; h?: number }) => { if (values.length < 2) return null; const [a, b] = [Math.min(...values), Math.max(...values)]; const X = (i: number) => 3 + (i / (values.length - 1)) * (w - 6); const Y = (y: number) => 3 + (1 - (b === a ? 0.5 : (y - a) / (b - a))) * (h - 6); return <svg width={w} height={h} aria-hidden><path d={values.map((y, i) => `${i ? 'L' : 'M'}${X(i).toFixed(1)} ${Y(y).toFixed(1)}`).join('')} fill="none" stroke={v(hue)} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" /><circle cx={X(values.length - 1)} cy={Y(values.at(-1)!)} r="3" fill={v(hue)} /></svg>; };

/** The heat-tempered ring. Used for readiness only, so it keeps its meaning. */
export function Ring({ share, size = 132, width = 11, children, label, hue }: { share: number | null; size?: number; width?: number; children?: ReactNode; label: string; hue?: Hue }) {
  const r = (size - width) / 2; const c = 2 * Math.PI * r; const s = Math.max(0, Math.min(1, share ?? 0));
  const mask = `radial-gradient(farthest-side,#0000 calc(100% - ${width}px),#000 calc(100% - ${width - 0.5}px))`;
  const id = useId();
  return (
    <div role="img" aria-label={label} className="relative grid shrink-0 place-items-center" style={{ width: size, height: size }}>
      {hue ? <svg width={size} height={size} className="absolute -rotate-90"><circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="var(--well)" strokeWidth={width} /><circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke={v(hue)} strokeWidth={width} strokeLinecap="round" strokeDasharray={c} strokeDashoffset={c * (1 - s)} opacity={s ? 1 : 0} style={{ transition: 'stroke-dashoffset .8s var(--ease-out)' }} /></svg>
        : <><div className="absolute inset-0 rounded-full bg-well" style={{ mask, WebkitMask: mask }} />
          <svg width={size} height={size} className="absolute -rotate-90"><defs><mask id={id}><circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="#fff" strokeWidth={width} strokeLinecap="round" strokeDasharray={c} strokeDashoffset={c * (1 - s)} opacity={s ? 1 : 0} style={{ transition: 'stroke-dashoffset .9s var(--ease-out)' }} /></mask></defs><foreignObject width={size} height={size} mask={`url(#${id})`}><div style={{ width: size, height: size, background: 'conic-gradient(#ecca7a,#cf8a42 24%,#a1517a 50%,#6c5cc4 75%,#3f86ca 97%,#ecca7a)' }} /></foreignObject></svg></>}
      <div className="relative text-center">{children}</div>
    </div>
  );
}
