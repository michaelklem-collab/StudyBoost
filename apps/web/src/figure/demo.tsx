import { memo, useEffect, useMemo, useRef, useState } from 'react';
import { Pause, Play, Rotate3d } from 'lucide-react';
import type { Exercise } from '@tensile/core';
import type { Camera } from '@tensile/core/motion/draw.ts';
import type { Figure } from '@tensile/core/motion/player.ts';
import { cx } from '../ui/kit.tsx';
import { useCalm } from '../lib/use.ts';
import { DARK_INK, LIGHT_INK, litParts, paintFigure } from './paint.ts';
import { mode } from '../lib/theme.ts';

/** The motion engine is a separate download, so the first screen doesn't wait for it. */
let engine: Promise<typeof import('@tensile/core/motion/player.ts')> | undefined;
const made = new Map<string, Promise<Figure>>();
const figureOf = (e: Exercise) => { const k = `${e.clip}|${JSON.stringify(e.equip ?? null)}`; let f = made.get(k); if (!f) made.set(k, (f = (engine ??= import('@tensile/core/motion/player.ts')).then((m) => m.figure(e.clip, e.equip)))); return f; };

/** Moving demonstration that can be turned by dragging. */
export function Demo({ e, className }: { e: Exercise; className?: string }) {
  const box = useRef<HTMLDivElement>(null); const canvas = useRef<HTMLCanvasElement>(null);
  const calm = useCalm(); const ink = mode.use() === 'light' ? LIGHT_INK : DARK_INK;
  const [play, setPlay] = useState(!calm); const [slow, setSlow] = useState(false); const [fig, setFig] = useState<Figure>(); const [view, setView] = useState('own');
  const cam = useRef<Camera | null>(null); const time = useRef(0); const dirty = useRef(true);
  const lit = useMemo(() => litParts(e.primary, e.secondary), [e]);
  useEffect(() => { let on = true; void figureOf(e).then((f) => { if (on) { cam.current = { ...f.camera }; time.current = calm ? f.still : 0; setView('own'); setFig(f); } }); return () => { on = false; }; }, [e, calm]);
  useEffect(() => {
    const c = canvas.current; const el = box.current; if (!c || !el || !fig) return;
    const ctx = c.getContext('2d')!; let raf = 0; let last = performance.now(); let seen = true; let px = 0;
    const size = () => { px = Math.round(Math.min(el.clientWidth, el.clientHeight) * Math.min(2, devicePixelRatio)); c.width = c.height = px; dirty.current = true; };
    const ro = new ResizeObserver(size); ro.observe(el); size();
    const io = new IntersectionObserver(([x]) => { seen = !!x?.isIntersecting; }); io.observe(el);
    dirty.current = true;
    const frame = (now: number) => { const dt = Math.min(0.05, (now - last) / 1000); last = now; if (seen && (play || dirty.current) && px) { if (play) time.current += dt * (slow ? 0.45 : 1); paintFigure(ctx, fig, time.current, cam.current!, px, ink, lit); dirty.current = false; } raf = requestAnimationFrame(frame); };
    raf = requestAnimationFrame(frame);
    return () => { cancelAnimationFrame(raf); ro.disconnect(); io.disconnect(); };
  }, [fig, play, slow, ink, lit]);
  const turn = (d: number, pitch = 0) => { const c = cam.current; if (!c) return; cam.current = { ...c, yaw: c.yaw + d, pitch: Math.max(-8, Math.min(50, c.pitch + pitch)) }; dirty.current = true; };
  const from = useRef<[number, number] | null>(null);
  const look = (id: string) => { if (!fig) return; setView(id); cam.current = id === 'own' ? { ...fig.camera } : { ...fig.camera, yaw: { side: 0, front: 90, back: 270 }[id]!, pitch: 6 }; dirty.current = true; };
  return (
    <div className={cx('relative', className)}>
      <div ref={box} role="img" aria-label={`Moving demonstration of ${e.name}. Use the left and right arrow keys to turn it.`} tabIndex={0} className="relative h-full w-full cursor-grab touch-pan-y rounded-3xl active:cursor-grabbing" onKeyDown={(k) => { if (k.key === 'ArrowLeft') { k.preventDefault(); turn(-12); } if (k.key === 'ArrowRight') { k.preventDefault(); turn(12); } }}
        onPointerDown={(p) => { from.current = [p.clientX, p.clientY]; p.currentTarget.setPointerCapture(p.pointerId); }} onPointerMove={(p) => { if (!from.current) return; turn((p.clientX - from.current[0]) * 0.6, p.pointerType === 'mouse' ? (p.clientY - from.current[1]) * 0.25 : 0); from.current = [p.clientX, p.clientY]; }} onPointerUp={() => { from.current = null; }} onPointerCancel={() => { from.current = null; }}>
        <canvas ref={canvas} className="absolute inset-0 m-auto aspect-square h-full max-w-full object-contain" />
      </div>
      <div className="absolute inset-x-3 bottom-3 flex items-center gap-1.5">
        <button type="button" aria-label={play ? 'Pause' : 'Play'} onClick={() => setPlay(!play)} className="press grid size-10 shrink-0 place-items-center rounded-full bg-bg/70 text-ink backdrop-blur">{play ? <Pause size={17} /> : <Play size={17} />}</button>
        <button type="button" aria-pressed={slow} onClick={() => setSlow(!slow)} className={cx('press h-10 rounded-full px-3 text-xs font-semibold backdrop-blur', slow ? 'bg-ink text-bg' : 'bg-bg/70 text-ink')}>Slow</button>
        <span className="flex-1" />
        <Rotate3d size={17} className="hidden shrink-0 text-ink3 sm:block" aria-hidden />
        {([['own', '3/4'], ['side', 'Side'], ['front', 'Front'], ['back', 'Back']] as const).map(([id, l]) => <button key={id} type="button" aria-pressed={view === id} onClick={() => look(id)} className={cx('press h-10 rounded-full px-2.5 text-xs font-semibold backdrop-blur', view === id ? 'bg-ink text-bg' : 'bg-bg/70 text-ink2')}>{l}</button>)}
      </div>
    </div>
  );
}
/** A still for lists. Drawn only once it scrolls into view. */
export const Thumb = memo(function Thumb({ e, size = 52, className }: { e: Exercise | undefined; size?: number; className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null); const light = mode.use() === 'light';
  useEffect(() => {
    const c = ref.current; if (!c || !e || e.custom) return; let on = true;
    const io = new IntersectionObserver(([x]) => { if (!x?.isIntersecting) return; io.disconnect(); void figureOf(e).then((f) => { if (!on) return; const px = Math.round(size * Math.min(2, devicePixelRatio)); c.width = c.height = px; paintFigure(c.getContext('2d')!, f, f.still, f.camera, px, light ? LIGHT_INK : DARK_INK, litParts(e.primary, e.secondary), 1, false); }); }, { rootMargin: '200px' });
    io.observe(c); return () => { on = false; io.disconnect(); };
  }, [e, size, light]);
  return <span className={cx('grid shrink-0 place-items-center overflow-hidden rounded-2xl bg-well', className)} style={{ width: size, height: size }} aria-hidden>{e?.custom ? <span className="font-semibold text-ink2">{e.name.slice(0, 2)}</span> : <canvas ref={ref} style={{ width: size, height: size }} />}</span>;
});
