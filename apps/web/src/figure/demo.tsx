import { memo, useEffect, useMemo, useRef, useState } from 'react';
import { Pause, Play } from 'lucide-react';
import type { Exercise } from '@tensile/core';
import type { Camera } from '@tensile/core/motion/draw.ts';
import type { Figure } from '@tensile/core/motion/player.ts';
import type { Act, Cue, Fault } from '@tensile/core/motion/teach.ts';
import { cx } from '../ui/kit.tsx';
import { settings, useSettings } from '../lib/store.ts';
import { useCalm } from '../lib/use.ts';
import { mode } from '../lib/theme.ts';
import { litParts, type Place } from './paint.ts';
import { lookFor } from './look.ts';
import { solid } from './solid.ts';
import { figureOf, paint, useStage } from './stage.tsx';

const useFigure = (e: Exercise, fault?: string) => { const [f, set] = useState<Figure>(); useEffect(() => { let on = true; void figureOf(e, fault).then((x) => { if (on) set(x); }); return () => { on = false; }; }, [e, fault]); return f; };
const BREATHS = { in: 'Breathe in', out: 'Breathe out', steady: '' } as const;

/**
 * A moving demonstration that can be turned by dragging. It says what to do as it happens and draws
 * the way to move. `act` limits it to one part of the movement, for the step-by-step lesson.
 */
export const Demo = memo(function Demo({ e, className, act = 'whole', plain, side, hold, onCue }: { e: Exercise; className?: string; act?: Act; /** Just the figure: no buttons and no words. */ plain?: boolean; /** Keep to one side of a one-sided move: 0 is right, 1 is left. */ side?: 0 | 1 | undefined; /** In a session: arrows show the way to move, and it stops when the session is paused. */ hold?: boolean; onCue?: ((text: string) => void) | undefined }) {
  const box = useRef<HTMLDivElement>(null); const canvas = useRef<HTMLCanvasElement>(null); const calm = useCalm(); const light = mode.use() === 'light'; const f = useSettings().figure;
  const [play, setPlay] = useState(!calm); const [slow, setSlow] = useState(false); const [view, setView] = useState('own'); const [cue, setCue] = useState<Cue & { n: number }>(); const fig = useFigure(e);
  const cam = useRef<Camera | null>(null); const aim = useRef<Camera | null>(null); const time = useRef(0); const wait = useRef(0); const drift = useRef(0); const shown = useRef(''); const glide = useRef<{ at?: Place; size?: string }>({});
  const lit = useMemo(() => litParts(e.primary, e.secondary), [e]); const look = useMemo(() => lookFor(e.id, f), [e.id, f]);
  useEffect(() => { if (!fig) return; glide.current = {}; cam.current = { ...fig.camera }; aim.current = { ...fig.camera }; setView('own'); }, [fig]);
  useEffect(() => { if (!fig) return; const m = fig.track.moves; time.current = act === 'end' ? m[0]!.to : typeof act === 'number' ? (m[act] ?? m[0]!).from : calm && act === 'whole' ? fig.still : 0; wait.current = 0; drift.current = 0; if (typeof act === 'number') setPlay(!calm); }, [fig, act, calm]);
  useStage(canvas, box, fig && ((dt) => {
    const c = cam.current!, to = aim.current!; const k = calm ? 1 : 1 - Math.exp(-dt * 9); c.yaw += (to.yaw - c.yaw) * k; c.pitch += (to.pitch - c.pitch) * k; let alpha = 1; const still = act === 'start' || act === 'end';
    if (play && still) drift.current += dt; else if (play && typeof act === 'number') {
      // Play the one part, rest at the end so it can be seen, then fade back to its start.
      const m = fig.track.moves[act] ?? fig.track.moves[0]!; if (time.current < m.to) time.current = Math.min(m.to, time.current + dt * (slow ? 0.4 : 0.8)); else { wait.current += dt; if (wait.current > 1.3) { time.current = m.from; wait.current = 0; } } alpha = Math.min(1, wait.current > 1.05 ? (1.3 - wait.current) / 0.25 : 1);
    } else if (play && !hold) time.current += dt * (slow ? 0.45 : 1); const { half, clip } = fig.track; const sec = side === undefined || !clip.alt ? time.current : (time.current % half) + side * half;
    if (!plain || onCue) { const n = fig.now(sec); const key = `${n.move}|${n.side}`; if (key !== shown.current) { shown.current = key; if (onCue) onCue(n.cue.text); else setCue({ ...n.cue, n: n.move }); } }
    return { fig, sec, cam: still && !calm ? { ...c, yaw: c.yaw + Math.sin(drift.current * 0.8) * 9 } : c, look, lit, light, alpha, arrows: !still && (!plain || hold !== undefined), part: typeof act === 'number' ? Math.min(time.current, (fig.track.moves[act] ?? fig.track.moves[0]!).to - 1e-3) : undefined, keep: plain ? [0.03, 0.06] : [act === 'whole' ? 0.13 : 0.02, 0.13], glide: glide.current };
  }));
  const turn = (d: number, pitch = 0) => { const c = aim.current; if (!c) return; aim.current = { ...c, yaw: c.yaw + d, pitch: Math.max(-6, Math.min(60, c.pitch + pitch)) }; }; const from = useRef<[number, number] | null>(null);
  const face = (id: string) => { if (!fig) return; setView(id); const c = cam.current!; const yaw = id === 'own' ? fig.camera.yaw : { side: 0, front: 90, back: 270 }[id]!; const near = c.yaw + ((((yaw - c.yaw) % 360) + 540) % 360) - 180; aim.current = { ...c, yaw: near, pitch: id === 'own' ? fig.camera.pitch : 6 }; };
  if (plain) return <div ref={box} className={cx('relative', className)} aria-hidden><canvas ref={canvas} className={cx('absolute inset-0 h-full w-full', side === 1 && fig && !fig.track.clip.alt && '-scale-x-100')} /></div>;
  return (
    <div className={cx('relative select-none', className)}>
      <div ref={box} role="img" aria-label={`Moving demonstration of ${e.name}. Use the left and right arrow keys to turn it.`} tabIndex={0} className="relative h-full w-full cursor-grab touch-pan-y rounded-3xl active:cursor-grabbing" onKeyDown={(k) => { if (k.key === 'ArrowLeft') { k.preventDefault(); turn(-15); } if (k.key === 'ArrowRight') { k.preventDefault(); turn(15); } }}
        onPointerDown={(p) => { from.current = [p.clientX, p.clientY]; p.currentTarget.setPointerCapture(p.pointerId); }} onPointerMove={(p) => { if (!from.current) return; turn((p.clientX - from.current[0]) * 0.6, p.pointerType === 'mouse' ? (p.clientY - from.current[1]) * 0.25 : 0); from.current = [p.clientX, p.clientY]; }} onPointerUp={() => { from.current = null; }} onPointerCancel={() => { from.current = null; }}>
        <canvas ref={canvas} className="absolute inset-0 h-full w-full" />
      </div>
      {cue && act === 'whole' && <div aria-hidden className="pointer-events-none absolute inset-x-4 top-4"><p key={`${cue.n}${cue.text}`} className="cue max-w-72 text-xl leading-tight font-bold text-balance sm:text-2xl">{cue.text}</p>{cue.breath !== 'steady' && <p className="mt-1.5 flex items-center gap-2 text-sm font-medium text-ink2"><span className={cx('size-2.5 rounded-full bg-water', play && !calm && (cue.breath === 'in' ? 'breath-in' : 'breath-out'))} />{BREATHS[cue.breath]}</p>}</div>}
      <div className="absolute inset-x-3 bottom-3 flex items-center gap-1.5">
        <button type="button" aria-label={play ? 'Pause' : 'Play'} onClick={() => setPlay(!play)} className="press grid size-11 shrink-0 place-items-center rounded-full bg-ink text-bg">{play ? <Pause size={18} className="fill-current" /> : <Play size={18} className="translate-x-px fill-current" />}</button>
        <button type="button" aria-pressed={slow} onClick={() => setSlow(!slow)} className={cx('press h-10 rounded-full px-3 text-xs font-semibold backdrop-blur', slow ? 'bg-ink text-bg' : 'bg-bg/70 text-ink')}>Slow</button>
        <span className="flex-1" />
        {([['own', '3/4'], ['side', 'Side'], ['front', 'Front'], ['back', 'Back']] as const).map(([id, l]) => <button key={id} type="button" aria-pressed={view === id} onClick={() => face(id)} className={cx('press h-10 rounded-full px-2.5 text-xs font-semibold backdrop-blur', view === id ? 'bg-ink text-bg' : 'bg-bg/70 text-ink2')}>{l}</button>)}
      </div>
    </div>
  );
});

/** One half of a right-and-wrong pair. Both halves run off the same clock, so they move together. */
export function Half({ e, fault, wrong, className }: { e: Exercise; fault: Fault; wrong?: boolean; className?: string }) {
  const box = useRef<HTMLDivElement>(null); const canvas = useRef<HTMLCanvasElement>(null); const calm = useCalm(); const light = mode.use() === 'light'; const f = useSettings().figure; const fig = useFigure(e, wrong ? fault.id : undefined);
  const lit = useMemo(() => litParts([], []), []); const look = useMemo(() => lookFor(e.id, f), [e.id, f]); const t = useRef(-1);
  useStage(canvas, box, fig && (() => { const T = fig.track.duration; const now = (performance.now() / 1000) * 0.8; t.current = calm ? (fig.track.moves[0]!.to + (fault.id === 'half-way' ? fig.track.half * 0.99 : 0)) % T : now % T; const cam = fault.cam ? { yaw: fault.cam[0], pitch: fault.cam[1] } : fig.camera; return { fig, sec: t.current, cam, look, lit, light, spot: wrong ? fault.at : undefined }; }));
  return <div ref={box} role="img" aria-label={wrong ? `The mistake: ${fault.wrong}` : `The right way: ${fault.right}`} className={cx('relative', className)}><canvas ref={canvas} className="absolute inset-0 h-full w-full" /></div>;
}

// ---- Stills for lists. Drawn when they scroll into view, a few at a time, and kept so that scrolling back is free.
const kept = new Map<string, HTMLCanvasElement>(); const queue: (() => void)[] = []; let busy = false;
const work = () => { const t = performance.now(); while (queue.length && performance.now() - t < 9) queue.shift()!(); if (queue.length) requestAnimationFrame(work); else busy = false; };
const enqueue = (f: () => void) => { queue.push(f); if (!busy) { busy = true; requestAnimationFrame(work); } };
export const Thumb = memo(function Thumb({ e, size = 52, className }: { e: Exercise | undefined; size?: number; className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null); const light = mode.use() === 'light'; const f = useSettings().figure;
  useEffect(() => {
    const c = ref.current; if (!c || !e || e.custom) return; let on = true; const px = Math.round(size * Math.min(2, devicePixelRatio)); const key = `${e.id}|${px}|${light}|${JSON.stringify(f)}`; const show = (from: HTMLCanvasElement) => { c.width = c.height = px; c.getContext('2d')!.drawImage(from, 0, 0); };
    const io = new IntersectionObserver(([x]) => { if (!x?.isIntersecting) return; io.disconnect(); const old = kept.get(key); if (old) { show(old); return; }
      void Promise.all([figureOf(e), solid()]).then(([fig, s]) => enqueue(() => { if (!on) return; const own = document.createElement('canvas'); own.width = own.height = px; paint(own.getContext('2d')!, s, px, px, { fig, sec: fig.still, cam: fig.camera, look: lookFor(e.id, settings().figure), lit: litParts(e.primary, e.secondary), light, floor: false }); kept.set(key, own); if (kept.size > 160) kept.delete(kept.keys().next().value!); show(own); })); }, { rootMargin: '200px' });
    io.observe(c); return () => { on = false; io.disconnect(); };
  }, [e, size, light, f]);
  return <span className={cx('grid shrink-0 place-items-center overflow-hidden rounded-2xl bg-well', className)} style={{ width: size, height: size }} aria-hidden>{e?.custom ? <span className="font-semibold text-ink2">{e.name.slice(0, 2)}</span> : <canvas ref={ref} style={{ width: size, height: size }} />}</span>;
});
