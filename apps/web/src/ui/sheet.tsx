import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Undo2, X } from 'lucide-react';
import { Button, cx, IconButton } from './kit.tsx';
import { signal } from '../lib/signal.ts';

/** A panel over the page. The browser's own dialog handles focus, Escape and the backdrop. */
export function Sheet({ open, onClose, title, children, foot, full, bare, label }: { open: boolean; onClose: () => void; title?: ReactNode; children: ReactNode; foot?: ReactNode; full?: boolean; /** Children fill the panel themselves, edge to edge. */ bare?: boolean; label?: string }) {
  const ref = useRef<HTMLDialogElement>(null);
  const [shown, setShown] = useState(open);
  if (open && !shown) setShown(true);
  useEffect(() => {
    const d = ref.current; if (!d) return;
    if (open && !d.open) d.showModal();
    if (!open && d.open) { d.close(); const t = setTimeout(() => setShown(false), 380); return () => clearTimeout(t); }
    if (!open) setShown(false);
    return undefined;
  }, [open, shown]);
  // Drag the top edge down to close.
  const drag = useRef<number | null>(null);
  const pull = (y: number) => ref.current?.style.setProperty('--drag', `${Math.max(0, y)}px`);
  if (!shown) return null;
  return (
    <dialog ref={ref} aria-label={label ?? (typeof title === 'string' ? title : undefined)} className={cx('sheet', full && 'full')} onCancel={(e) => { if (e.target !== ref.current) return; e.preventDefault(); onClose(); }} onClick={(e) => { if (e.target === ref.current) onClose(); }}>
      {title !== undefined && (
        <div className="shrink-0 touch-none" onPointerDown={(e) => { if (full || e.pointerType === 'mouse' || (e.target as HTMLElement).closest('button')) return; drag.current = e.clientY; e.currentTarget.setPointerCapture(e.pointerId); }} onPointerMove={(e) => { if (drag.current !== null) pull(e.clientY - drag.current); }} onPointerUp={(e) => { if (drag.current === null) return; const y = e.clientY - drag.current; drag.current = null; ref.current?.style.removeProperty('--drag'); if (y > 110) onClose(); }} onPointerCancel={() => { drag.current = null; ref.current?.style.removeProperty('--drag'); }}>
          {!full && <div className="mx-auto mt-2.5 h-1 w-9 rounded-full bg-line2 md:hidden" />}
          <div className={cx('flex items-center gap-2 py-2 pr-2 pl-5', full && 'pt-[max(0.5rem,var(--sat))]')}><h2 className="min-w-0 flex-1 text-lg">{title}</h2><IconButton icon={X} label="Close" onClick={onClose} /></div>
        </div>
      )}
      {bare ? children : <div className="min-h-0 flex-1 overflow-y-auto overscroll-contain px-5 pt-1 pb-6" style={{ '--gutter': '1.25rem' } as React.CSSProperties}>{children}</div>}
      {foot && <div className="shrink-0 border-t border-line bg-card px-5 pt-3 pb-[max(0.875rem,var(--sab))]">{foot}</div>}
    </dialog>
  );
}

/* Questions */
interface Ask { title: string; body?: ReactNode; yes: string; danger?: boolean; done: (ok: boolean) => void }
const asking = signal<Ask | null>(null);
export const confirmThat = (q: Omit<Ask, 'done'>) => new Promise<boolean>((done) => asking.set({ ...q, done }));
export function Confirm() {
  const q = asking.use(); const last = useRef<Ask | null>(null); if (q) last.current = q;
  const a = q ?? last.current; const end = (ok: boolean) => { q?.done(ok); asking.set(null); };
  return <Sheet open={!!q} onClose={() => end(false)} title={a?.title ?? ''} foot={<div className="flex gap-2"><Button wide onClick={() => end(false)}>Cancel</Button><Button wide look={a?.danger ? 'danger' : 'main'} onClick={() => end(true)}>{a?.yes}</Button></div>}><div className="text-ink2">{a?.body}</div></Sheet>;
}

/* Messages */
interface Toast { id: number; text: string; undo?: (() => void) | undefined; bad?: boolean }
const toasts = signal<Toast[]>([]); let n = 0;
export const toast = (text: string, o: { undo?: () => void; bad?: boolean } = {}) => { const id = ++n; toasts.set((t) => [...t.slice(-1), { id, text, ...o }]); setTimeout(() => toasts.set((t) => t.filter((x) => x.id !== id)), o.undo ? 7000 : o.bad ? 6000 : 3200); };
export function Toasts() {
  const list = toasts.use(); const box = useRef<HTMLDivElement>(null);
  // The top layer keeps messages above an open sheet.
  useEffect(() => { const el = box.current; if (!el?.showPopover) return; if (el.matches(':popover-open')) el.hidePopover(); if (list.length) el.showPopover(); }, [list]);
  return <div ref={box} popover="manual" role="status" aria-live="polite" className="pointer-events-none fixed inset-x-0 top-auto bottom-[calc(var(--dock)+1.1rem+var(--sab))] m-0 w-full bg-transparent px-4 lg:bottom-8"><div className="flex flex-col items-center gap-2">{list.map((t) => <div key={t.id} className="pointer-events-auto flex max-w-md animate-pop items-center gap-3 rounded-2xl bg-ink py-2.5 pr-2.5 pl-4 text-sm font-medium text-bg shadow-lift"><span className="py-1 pr-1.5">{t.bad && <span className="sr-only">Problem: </span>}{t.text}</span>{t.undo && <button type="button" className="press flex min-h-9 items-center gap-1.5 rounded-xl bg-bg/12 px-3 font-semibold" onClick={() => { t.undo!(); toasts.set((x) => x.filter((y) => y.id !== t.id)); }}><Undo2 size={15} aria-hidden />Undo</button>}</div>)}</div></div>;
}
