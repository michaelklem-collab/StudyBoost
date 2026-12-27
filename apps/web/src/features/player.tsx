import { useEffect, useRef, useState } from 'react';
import { Pause, Play, SkipBack, SkipForward, Volume2, VolumeX, X } from 'lucide-react';
import { beatSeconds, formatDuration, type Beat } from '@tensile/core';
import { cues } from '@tensile/core/motion/teach.ts';
import { cx, IconButton } from '../ui/kit.tsx';
import { confirmThat, Sheet } from '../ui/sheet.tsx';
import { Demo } from '../figure/demo.tsx';
import { chime, haptic, keepAwake } from '../lib/device.ts';
import { setSettings, settings, useSettings } from '../lib/store.ts';
import { hush, say } from '../lib/voice.ts';
import { find } from '../lib/use.ts';

const HUE = { warm: 'var(--sun)', work: 'var(--train)', rest: 'var(--recover)', cool: 'var(--water)' } as const;
/** One part that was done, and for how long. */
export interface Turn { ex: string; sec: number; kind: Beat['kind']; at: number }
/**
 * Runs a session on the whole screen: the figure does each move, a voice says what comes next, and the clock
 * moves on by itself. Parts without an exercise are plain intervals and show a ring instead of the figure.
 */
export function Player({ title, beats, counts, onEnd, onClose, plain }: { title: string; beats: readonly Beat[]; /** Whether what was done is worth keeping. */ counts: (done: Turn[]) => boolean; onEnd: (done: Turn[], startedAt: number) => void; onClose: () => void; /** Nothing is saved, so stopping needs no question. */ plain?: boolean }) {
  const { voice } = useSettings(); const [, draw] = useState(0); const [on, setOn] = useState(true); const [cue, setCue] = useState('');
  const at = useRef(0); const left = useRef(beats[0]!.sec); const done = useRef<Turn[]>([]); const began = useRef(Date.now()); const over = useRef(false);
  const speak = (t: string) => { if (settings().voice) say(t); };
  const name = (b: Beat) => (b.ex ? find(b.ex)?.name ?? b.ex : b.kind === 'rest' ? 'Rest' : 'Work'); const first = (b: Beat) => { const e = find(b.ex); return e && !e.custom ? cues(e.clip)[0]!.text : ''; };
  const announce = (i: number) => {
    const b = beats[i]!; const last = beats[i - 1]; const sides = b.sides ? '. Right side first' : '';
    if (b.kind === 'rest') {
      const next = beats[i + 1]!;
      if (!b.ex) speak(last ? 'Rest' : 'Get ready'); else if (!last || last.kind === 'warm') speak(`Get ready. First up, ${name(b)}${sides}`); else if (last.kind === 'cool') speak(`Next, ${name(b)}${sides}`); else if (next.kind === 'cool') speak(`That’s the hard part done. Cool down with ${name(b)}`);
      else if (last.round !== b.round) speak(`Rest. ${b.round === b.of ? 'Last round' : `Round ${b.round} of ${b.of}`} next. It starts with ${name(b)}${sides}`); else speak(`Rest. Next, ${name(b)}${sides}`);
    } else if (b.kind === 'warm') speak(`${i ? '' : 'Let’s warm up. '}${name(b)}${sides}`); else speak(b.kind === 'work' ? `Go. ${first(b)}` : first(b) || name(b));
  };
  const leave = () => { const b = beats[at.current]!; const sec = b.sec - Math.max(0, left.current); if (sec > 1) done.current.push({ ex: b.ex, sec, kind: b.kind, at: Date.now() }); };
  const finish = () => { if (over.current) return; over.current = true; if (counts(done.current)) { speak('All done. Nice work.'); onEnd(done.current, began.current); } else { hush(); onClose(); } };
  const move = (i: number) => { if (i >= beats.length) { left.current = 0; finish(); return; } at.current = i; left.current = beats[i]!.sec; setCue(''); announce(i); draw((n) => n + 1); };
  const skip = () => { leave(); haptic(); move(at.current + 1); };
  const back = () => { haptic(); const b = beats[at.current]!; let i = at.current; if (b.sec - left.current < 3 || b.kind === 'rest') do i--; while (i > 0 && beats[i]!.kind === 'rest'); move(Math.max(0, i)); };
  useEffect(() => { announce(0); return keepAwake(); }, []); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    if (!on) return undefined; let last = performance.now();
    const t = setInterval(() => {
      const now = performance.now(); let dt = (now - last) / 1000; last = now;
      // Phones slow timers down in the background, so one step may cover several parts.
      while (dt > 0 && !over.current) {
        const b = beats[at.current]!; const before = left.current;
        if (dt >= before) { dt -= before; left.current = 0; leave(); chime('end'); haptic('done'); move(at.current + 1); continue; }
        left.current -= dt; dt = 0; const n = Math.ceil(left.current); if (n < Math.ceil(before) && n <= 3) chime('tick');
        if (b.sides && b.kind !== 'rest' && before > b.sec / 2 && left.current <= b.sec / 2) { chime('end'); haptic('done'); speak('Switch sides'); } else if (b.kind === 'work' && b.sec >= 30 && !b.sides && before > 10 && left.current <= 10) speak('Ten seconds');
      }
      draw((n) => n + 1);
    }, 100);
    return () => clearInterval(t);
  }, [on]); // eslint-disable-line react-hooks/exhaustive-deps
  const stop = async () => {
    const was = on; setOn(false); hush(); if (plain) { over.current = true; onClose(); return; }
    const b = beats[at.current]!; const sec = b.sec - left.current; const some = counts([...done.current, ...(sec > 1 ? [{ ex: b.ex, sec, kind: b.kind, at: 0 }] : [])]);
    if (await confirmThat({ title: 'Stop here?', body: some ? 'What you’ve done so far is saved. Stopping early is fine.' : 'There’s nothing to save yet.', yes: some ? 'Save and stop' : 'Stop' })) { leave(); finish(); } else setOn(was);
  };
  const b = beats[at.current]!; const e = find(b.ex); const resting = b.kind === 'rest'; const second = b.sides && !resting && left.current <= b.sec / 2; const next = beats.slice(at.current + 1).find((x) => x.kind !== 'rest'); const total = beatSeconds(beats); const gone = beats.slice(0, at.current).reduce((n, x) => n + x.sec, 0) + b.sec - left.current; const n = Math.max(0, Math.ceil(left.current)); const share = Math.max(0, left.current / b.sec);
  const clock = <div role="timer" aria-label={`${n} seconds left`} className="big tick text-[6.5rem] leading-none lg:text-[9rem]">{n >= 100 ? formatDuration(n) : n}</div>;
  return <Sheet open onClose={() => void stop()} full bare label={title}><div className="flex h-full flex-col" style={{ '--hue': HUE[b.kind], background: 'radial-gradient(95% 60% at 50% 12%, color-mix(in oklab, var(--hue) 42%, var(--bg)), var(--bg))' } as React.CSSProperties}>
    <header className="flex items-center gap-1 px-2 pt-[max(0.5rem,var(--sat))]"><IconButton icon={X} label="Stop" onClick={() => void stop()} /><div className="min-w-0 flex-1 px-1"><div role="progressbar" aria-label="Session" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round((gone / total) * 100)} className="h-1.5 overflow-hidden rounded-full bg-ink/15"><div className="h-full rounded-full bg-ink" style={{ width: `${(gone / total) * 100}%` }} /></div></div><span className="num w-12 text-center text-sm text-ink2">{formatDuration(Math.max(0, Math.round(total - gone)))}</span><IconButton icon={voice ? Volume2 : VolumeX} label={voice ? 'Turn the voice off' : 'Turn the voice on'} onClick={() => { if (voice) hush(); setSettings({ voice: !voice }); }} /></header>
    <div className={cx('grid min-h-0 flex-1 grid-rows-[minmax(0,1fr)_auto]', b.ex && 'lg:grid-cols-[minmax(0,1.5fr)_minmax(22rem,1fr)] lg:grid-rows-1 lg:items-center')}>
      {!b.ex ? <div className="grid place-items-center"><div className="relative grid size-[min(20rem,76vw,46dvh)] place-items-center"><svg viewBox="0 0 100 100" className="absolute inset-0 -rotate-90" aria-hidden><circle cx="50" cy="50" r="46" fill="none" stroke="var(--ink)" strokeOpacity="0.14" strokeWidth="5" /><circle cx="50" cy="50" r="46" fill="none" stroke="var(--hue)" strokeWidth="5" strokeLinecap="round" pathLength="1" strokeDasharray="1" strokeDashoffset={1 - share} /></svg>{clock}</div></div>
        : e && (e.custom ? <div className="grid place-items-center text-ink2">Your own exercise</div> : <Demo key={b.ex} e={e} plain side={b.sides ? (second ? 1 : 0) : undefined} onCue={resting ? undefined : setCue} hold={!on} className={cx('h-full min-h-40 transition-opacity duration-500', resting && 'opacity-80')} />)}
      <div className="grid justify-items-center gap-1 px-5 pb-[max(1.25rem,var(--sab))] text-center lg:pr-12">
        <p className="text-sm font-semibold text-ink2">{resting ? (!b.ex ? (at.current ? `Next: round ${b.round} of ${b.of}` : 'Get ready') : next?.kind === 'cool' && beats[at.current - 1]?.kind !== 'work' ? 'Up next' : 'Rest. Up next') : b.kind === 'warm' ? 'Warm-up' : b.kind === 'cool' ? (b.of ? 'Cool-down' : title) : b.of! > 1 ? `Round ${b.round} of ${b.of}` : title}</p>
        <h2 className="text-[1.75rem] leading-tight lg:text-4xl" aria-live="polite">{name(b)}</h2>
        {b.ex && <><p className="min-h-6 text-ink2">{b.sides && !resting ? `${second ? 'Left' : 'Right'} side${cue ? '. ' : ''}` : ''}{cue}</p>{clock}</>}
        <div className="mt-3 flex items-center gap-5"><IconButton icon={SkipBack} label="Previous" look="soft" size={22} className="size-14!" disabled={at.current === 0} onClick={back} /><button type="button" aria-label={on ? 'Pause' : 'Carry on'} onClick={() => { if (on) hush(); setOn(!on); }} className="press grid size-20 place-items-center rounded-full bg-ink text-bg shadow-lift">{on ? <Pause size={32} className="fill-current" /> : <Play size={32} className="translate-x-0.5 fill-current" />}</button><IconButton icon={SkipForward} label="Skip" look="soft" size={22} className="size-14!" onClick={skip} /></div>
        <p className="mt-4 min-h-6 text-sm text-ink2">{resting || !b.ex ? '' : next ? `Next: ${name(next)}` : 'Last one'}</p>
      </div>
    </div></div></Sheet>;
}
