import { useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { Check, ChevronDown, CircleHelp, ListChecks, Minus, Pause, Play, Plus, Repeat, ScanEye, SkipForward, SlidersHorizontal, Undo2, Volume2, VolumeX } from 'lucide-react';
import { beatSeconds, camMoveFor, cooldownFor, formatDuration, newId, slotBeats, warmupFor, type Beat, type SetEntry, type WorkoutExercise } from '@tensile/core';
import { cues } from '@tensile/core/motion/teach.ts';
import { Button, cx, IconButton, Stepper } from '../ui/kit.tsx';
import { Demo } from '../figure/demo.tsx';
import * as L from '../lib/live.ts';
import { chime, haptic, unlockSound } from '../lib/device.ts';
import { put, setSettings, useProfile, useSettings } from '../lib/store.ts';
import { hush, say } from '../lib/voice.ts';
import { find, today, useFmt, useTick } from '../lib/use.ts';
import { HowTo, SwapSheet } from './live.tsx';
import { Player } from './player.tsx';
import { RepCam } from './camera.tsx';

const TIMED = ['time', 'weight-time', 'distance-time'];
const reps = (x: WorkoutExercise, s?: SetEntry) => { const r = s?.kind === 'warmup' && s.reps ? [s.reps, s.reps] : x.target?.reps; return r ? (r[0] === r[1] ? `${r[0]}` : `${r[0]} to ${r[1]}`) : ''; };
const clock = (n: number) => (n >= 100 ? formatDuration(n) : n);
const mins = (b: readonly Beat[]) => Math.max(1, Math.round(beatSeconds(b) / 60));
/** A number with big minus and plus buttons, for sweaty thumbs. */
const Dial = ({ label, value, unit, by, set, min = 0 }: { label: string; value: number; unit: string; by: number; set: (v: number) => void; min?: number }) => <div role="group" aria-label={label} className="flex items-center justify-between rounded-3xl bg-ink/8 p-1.5"><IconButton icon={Minus} label={`Less: ${label}`} className="size-13!" size={22} disabled={value <= min} onClick={() => { haptic(); set(Math.max(min, Math.round((value - by) * 100) / 100)); }} /><output aria-live="polite" className="min-w-0 text-center"><span className="big block text-3xl">{value}</span><span className="mt-1 block text-xs text-ink2">{unit}</span></output><IconButton icon={Plus} label={`More: ${label}`} className="size-13!" size={22} onClick={() => { haptic(); set(Math.round((value + by) * 100) / 100); }} /></div>;

/**
 * The workout in progress, one move at a time: the figure does it, the voice says what comes next, and rests
 * count themselves down. It works on the same workout as the list, so either can be used at any moment.
 */
export function Guided({ onEnd, onAdjust }: { onEnd: () => void; onAdjust: () => void }) {
  const l = L.live.use()!; const p = useProfile(); const f = useFmt(); const { voice, askEffort, autoRest } = useSettings();
  const xs = l.w.exercises; const total = xs.reduce((n, x) => n + x.sets.length, 0); const did = xs.reduce((n, x) => n + x.sets.filter((s) => s.done).length, 0);
  const last = xs.flatMap((x) => x.sets.filter((s) => s.done).map((s) => ({ x, s }))).sort((a, b) => (b.s.at ?? 0) - (a.s.at ?? 0))[0];
  const up = L.nextUp(l, last?.x.id); const e = up && find(up.x.ex); const timed = !!e && TIMED.includes(e.track); const rest = l.rest;
  const patterns = useMemo(() => [...new Set(xs.flatMap((x) => find(x.ex)?.pattern ?? []))], [xs]); const muscles = useMemo(() => [...new Set(xs.flatMap((x) => find(x.ex)?.primary ?? []))], [xs]);
  const warm = useMemo(() => slotBeats(warmupFor(patterns, p.avoid, new Set(p.equipment)), 'warm', find), [l.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const cool = useMemo(() => slotBeats(cooldownFor(muscles, p.avoid), 'cool', find), [l.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const [play, setPlay] = useState<'warm' | 'cool' | null>(null); const [how, setHow] = useState(false); const [swap, setSwap] = useState(false); const [cue, setCue] = useState(''); const [skipped, setSkipped] = useState<WorkoutExercise[] | null>(null);
  const intro = !did && !l.warmed && l.w.kind === 'strength' && warm.length > 0;

  /* Timed sets: a few seconds to get into place, then the clock runs. Once one has been started by hand the rest start by themselves. */
  const [run, setRun] = useState<{ sid: string; from: number; held?: number } | null>(null); const auto = useRef(false); const [counting, setCount] = useState(false); const cam = !__PAGE__ && up ? camMoveFor(up.x.ex) : undefined; useTick(100, !!run && !run.held); useTick(250, !!rest);
  const mine = run && up?.s.id === run.sid ? run : null; const aim = up?.s.sec ?? up?.x.target?.sec ?? 30; const gone = mine ? ((mine.held ?? Date.now()) - mine.from) / 1000 : 0; const ready = mine && gone < 0;
  const perSet = !!e?.unilateral && timed && up!.x.sets.length === 2; const half = !!e?.unilateral && timed && !perSet; const side: 0 | 1 | undefined = perSet ? (up!.x.sets.indexOf(up!.s) as 0 | 1) : half && mine ? (gone > aim / 2 ? 1 : 0) : undefined;
  const speak = (t: string) => { if (voice) say(t); }; const n = up ? up.x.sets.filter((s) => s.kind !== 'warmup').indexOf(up.s) + 1 : 0; const of = up ? up.x.sets.filter((s) => s.kind !== 'warmup').length : 0; const kind = up?.s.kind === 'warmup' ? 'Warm-up set' : up?.s.kind === 'drop' ? 'Drop set' : `Set ${n} of ${of}`;
  const begin = (after = 5) => { unlockSound(); auto.current = true; setRun({ sid: up!.s.id, from: Date.now() + after * 1000 }); };
  const finishSet = (d: Partial<SetEntry> = {}) => { if (!up) return; if (Object.keys(d).length) L.setPatch(up.x.id, up.s.id, d); L.complete(up.x.id, up.s.id); setRun(null); setSkipped(null); };
  const beat = useRef(0);
  useEffect(() => {
    if (!mine || mine.held) return; const whole = Math.floor(gone); if (whole === beat.current) return; const before = beat.current; beat.current = whole;
    if (whole >= aim) { chime('end'); haptic('done'); finishSet({ sec: Math.round(aim) }); return; }
    if (whole === 0 && before < 0) { chime('end'); haptic('done'); speak(`Go. ${e && !e.custom ? cues(e.clip)[0]!.text : ''}`); } else if (whole < 0 || aim - whole <= 3) chime('tick');
    if (half && before < aim / 2 && whole >= aim / 2) { chime('end'); speak('Switch sides'); }
  });

  // Says what is next, once for every change.
  const key = intro ? 'intro' : play ? 'play' : !up ? 'end' : `${rest ? 'rest' : 'set'}|${up.x.id}|${up.s.id}`; const said = useRef('');
  useEffect(() => {
    if (key === said.current || !l.open) return; const was = said.current; said.current = key; setCue(''); if (play) return;
    if (intro) { speak(`${l.w.name}. Let’s warm up first.`); return; } if (!up) { setRun(null); if (was && did) speak('That was the last set. Nice work.'); return; }
    const name = `${up.x.name}${e?.unilateral && !timed ? ', each side' : ''}`;
    if (rest) { speak(`Rest. Next, ${name}${n > 1 ? `, ${kind}` : ''}`); return; }
    const first = e && !e.custom ? cues(e.clip)[0]!.text : ''; const same = was.startsWith('rest') && was.includes(up.x.id);
    if (timed) { if (auto.current) { beat.current = -99; setRun({ sid: up.s.id, from: Date.now() + (same ? 3 : 5) * 1000 }); speak(same ? 'Ready' : `${name}. ${aim >= 90 ? `${Math.round(aim / 60)} minutes` : `${Math.round(aim)} seconds`}.${half || perSet ? ' Right side first.' : ''}`); } else speak(`${name}. Press start when you’re in place.`); } else speak(`${same ? '' : `${name}. `}${kind}.${reps(up.x, up.s) ? ` ${reps(up.x, up.s)} reps.` : ''} ${same ? '' : first}`);
  }, [key, l.open]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => () => hush(), []);
  const left = rest ? Math.max(0, Math.ceil((rest.until - Date.now()) / 1000)) : 0;

  const undo = () => { haptic(); setRun(null); if (skipped) { L.live.set((x) => (x ? { ...x, w: { ...x.w, exercises: skipped } } : x)); setSkipped(null); return; } if (!last) return; auto.current = false; L.setRest(0); L.complete(last.x.id, last.s.id); };
  const skip = () => { if (rest) { L.setRest(0); return; } if (!up) return; const before = l.w.exercises; haptic(); setRun(null); L.dropSet(up.x.id, up.s.id); setSkipped(before); };
  const yours = () => { const s = last?.s; if (!last || !s) return null; const t = find(last.x.ex); const effort = askEffort && s.reps !== undefined && s.rir === undefined && s.kind !== 'warmup' && last.x.sets.filter((y) => y.kind !== 'warmup').at(-1)?.id === s.id; return <div className="grid w-full max-w-sm justify-items-center gap-2 text-sm">{s.reps !== undefined && <div className="flex items-center gap-2"><span className="text-ink2">You did</span><Stepper label="Reps you did" min={0} max={500} value={s.reps} onChange={(v) => L.setPatch(last.x.id, s.id, { reps: v })} show={(v) => `${v} reps`} />{!!s.kg && <span className="text-ink2">at {f.weight(s.kg)}</span>}</div>}{effort && t && <div className="grid justify-items-center gap-1.5"><span className="text-ink2">How many more could you have done?</span><div className="flex gap-1.5">{[0, 1, 2, 3, 4].map((r) => <button key={r} type="button" onClick={() => { haptic(); L.setPatch(last.x.id, s.id, { rir: r }); }} className="press num size-11 rounded-full bg-ink/8 font-semibold">{r === 4 ? '4+' : r}</button>)}</div></div>}</div>; };

  const show = intro ? find(warm[0]!.ex) : e ?? find('standing-forward-fold'); const hue = intro ? 'var(--sun)' : !up ? 'var(--fuel)' : rest ? 'var(--recover)' : 'var(--train)';
  const loaded = !!e && ['weight-reps', 'weight-time', 'assisted'].includes(e.track); const kg = up?.s.kg; const count = up?.s.reps ?? up?.x.target?.reps?.[1] ?? 10; const by = e ? f.fromKg(L.step(e)) : 1;
  const text = (over: ReactNode, name: ReactNode, note?: ReactNode) => <><p className="text-sm font-semibold text-ink2">{over}</p><h2 className="text-[1.75rem] leading-tight lg:text-4xl" aria-live="polite">{name}</h2>{note !== undefined && <p className="min-h-6 text-ink2">{note}</p>}</>;
  return <div className="flex h-full flex-col" style={{ '--hue': hue, background: 'radial-gradient(95% 60% at 50% 12%, color-mix(in oklab, var(--hue) 42%, var(--bg)), var(--bg))' } as React.CSSProperties}>
    <header className="flex items-center gap-1 px-2 pt-[max(0.5rem,var(--sat))]"><IconButton icon={ChevronDown} label="Minimise. The workout keeps going" size={24} onClick={() => { hush(); L.show(false); }} /><div className="min-w-0 flex-1 px-1"><div role="progressbar" aria-label="Workout" aria-valuemin={0} aria-valuemax={total} aria-valuenow={did} className="h-1.5 overflow-hidden rounded-full bg-ink/15"><div className="h-full rounded-full bg-ink transition-[width] duration-500" style={{ width: `${total ? (did / total) * 100 : 0}%` }} /></div></div><span className="num px-1 text-sm text-ink2">{did}/{total}</span><IconButton icon={voice ? Volume2 : VolumeX} label={voice ? 'Turn the voice off' : 'Turn the voice on'} onClick={() => { if (voice) hush(); setSettings({ voice: !voice }); }} /><IconButton icon={ListChecks} label="Show as a list" onClick={() => { hush(); setSettings({ guide: false }); L.guide(false); }} /><Button size="sm" className="mr-1" onClick={onEnd}>Finish</Button></header>
    <div className="grid min-h-0 flex-1 grid-rows-[minmax(0,1fr)_auto] lg:grid-cols-[minmax(0,1.5fr)_minmax(22rem,1fr)] lg:grid-rows-1 lg:items-center">
      {show && (show.custom ? <div className="grid place-items-center text-ink2">Your own exercise</div> : <Demo key={show.id} e={show} plain side={side} onCue={rest || intro || !up ? undefined : setCue} hold={!!mine?.held} className={cx('h-full min-h-36 transition-opacity duration-500', rest && 'opacity-80')} />)}
      <div className="grid max-h-[72dvh] justify-items-center gap-1 overflow-y-auto px-5 pb-[max(1.25rem,var(--sab))] text-center lg:max-h-full lg:pr-12">
        {intro ? <>{text('First', 'Warm up', `${warm.length / 2} moves, about ${mins(warm)} min. Then ${l.w.name}.`)}<div className="mt-5 grid w-full max-w-sm gap-2"><Button look="main" size="lg" icon={Play} onClick={() => { unlockSound(); setPlay('warm'); }}>Start the warm-up</Button><Button look="ghost" onClick={() => { unlockSound(); L.warmed(); }}>I’m already warm</Button></div></>
          : !up ? <>{text(did ? 'All sets done' : 'Nothing left to do', did ? 'Nice work' : 'No sets left', did ? `Stretch what you’ve just worked, about ${mins(cool)} min.` : 'Add an exercise from the list, or finish here.')}<div className="my-3 w-full"><div className="grid justify-items-center">{yours()}</div></div><div className="grid w-full max-w-sm gap-2">{did > 0 && <Button look="main" size="lg" icon={Play} onClick={() => { unlockSound(); setPlay('cool'); }}>Cool down</Button>}<Button size="lg" onClick={onEnd}>Finish workout</Button></div></>
            : rest ? <>{text('Rest. Up next', up.x.name, `${kind}${reps(up.x, up.s) ? `, ${reps(up.x, up.s)} reps` : timed ? `, ${clock(Math.round(aim))}${aim < 100 ? ' seconds' : ''}` : ''}${kg ? `, ${f.weight(kg)}` : ''}`)}<div role="timer" aria-label={`${left} seconds of rest left`} className="big tick text-[5.5rem] leading-none lg:text-[8rem]">{clock(left)}</div>{yours()}<div className="mt-3 flex w-full max-w-sm gap-2"><Button size="lg" onClick={() => L.addRest(15)}>+15 s</Button><Button look="main" size="lg" className="flex-1" icon={SkipForward} onClick={() => { unlockSound(); L.setRest(0); }}>Skip rest</Button></div></>
              : <>{text(`${kind}${up.x.group ? ', paired' : ''}`, up.x.name, `${side === undefined ? '' : side ? 'Left side. ' : 'Right side. '}${cue}`)}
                {timed ? <div role="timer" aria-label={mine ? `${Math.max(0, Math.ceil(ready ? -gone : aim - gone))} seconds` : `${Math.round(aim)} seconds to do`} className="big tick text-[5.5rem] leading-none lg:text-[8rem]">{ready ? Math.ceil(-gone) : clock(Math.max(0, Math.ceil(aim - gone)))}</div> : <p className="my-1 text-lg font-semibold">{reps(up.x, up.s) || count} reps{e?.unilateral ? ' each side' : ''}</p>}
                {ready && <p className="text-sm text-ink2">Get ready</p>}
                <div className="mt-1 grid w-full max-w-sm gap-2">{!mine && loaded && <Dial label="weight" value={kg === undefined ? 0 : f.fromKg(kg)} unit={kg ? `${f.kgUnit}${e.load === 'dumbbell' && !/one-arm|goblet/.test(e.id) ? ' each hand' : ''}` : `${f.kgUnit}. Pick one you could lift ${(up.x.target?.reps?.[1] ?? 10) + 3} times`} by={by} set={(v) => L.setPatch(up.x.id, up.s.id, { kg: f.toKg(v) })} />}{!timed && <Dial label="reps" value={count} unit="reps done" by={1} set={(v) => L.setPatch(up.x.id, up.s.id, { reps: v })} />}</div>
                <div className="mt-3 flex w-full max-w-sm items-center gap-2"><IconButton icon={Undo2} label={skipped ? 'Bring back the skipped set' : 'Undo last set'} look="soft" className="size-13!" disabled={!last && !skipped} onClick={undo} />{!timed ? <Button look="main" size="lg" className="flex-1" icon={Check} onClick={() => { unlockSound(); finishSet({ reps: count }); }}>Done</Button> : !mine ? <Button look="main" size="lg" className="flex-1" icon={Play} onClick={() => { beat.current = -99; begin(); }}>Start</Button> : <><Button look="main" size="lg" className="flex-1" icon={mine.held ? Play : Pause} onClick={() => { hush(); setRun(mine.held ? { sid: mine.sid, from: mine.from + (Date.now() - mine.held) } : { ...mine, held: Date.now() }); }}>{mine.held ? 'Carry on' : 'Pause'}</Button>{gone > 3 && <Button size="lg" icon={Check} onClick={() => finishSet({ sec: Math.round(gone) })}>Done</Button>}</>}<IconButton icon={SkipForward} label="Skip this set" look="soft" className="size-13!" onClick={skip} /></div>
                <div className="mt-1.5 flex justify-center gap-1"><Button size="sm" look="ghost" icon={CircleHelp} onClick={() => setHow(true)}>How to</Button><Button size="sm" look="ghost" icon={Repeat} onClick={() => setSwap(true)}>Swap</Button>{cam && !mine && <Button size="sm" look="ghost" icon={ScanEye} onClick={() => { hush(); unlockSound(); setCount(true); }} aria-label="Count with the camera">Camera</Button>}<Button size="sm" look="ghost" icon={SlidersHorizontal} onClick={onAdjust}>Adjust</Button></div></>}
        {!autoRest && did > 0 && !rest && up && <p className="text-xs text-ink3">Rests don’t start by themselves. Change that in Settings.</p>}
      </div>
    </div>
    {play === 'warm' && <Player title="Warm-up" beats={warm} plain counts={() => false} onEnd={() => undefined} onClose={() => { setPlay(null); L.warmed(); }} />}
    {play === 'cool' && <Player title="Cool-down" beats={cool} counts={(d) => d.reduce((s, x) => s + (x.kind === 'cool' ? x.sec : 0), 0) > 20} onEnd={(d) => { put('wellness', newId(), { day: today(), at: Date.now(), kind: 'stretch', routine: 'cool-down', sec: Math.round(d.reduce((s, x) => s + x.sec, 0)) }); setPlay(null); onEnd(); }} onClose={() => setPlay(null)} />}
    {counting && cam && up && <RepCam key={up.s.id} move={cam} aim={timed ? Math.round(aim) : up.s.reps ?? up.x.target?.reps?.[1]} onClose={() => setCount(false)} onDone={(n) => { setCount(false); if (n > 0) finishSet(timed ? { sec: n } : { reps: e?.unilateral ? Math.ceil(n / 2) : n }); }} />}
    <HowTo e={how && e ? e : null} onClose={() => setHow(false)} /><SwapSheet e={e} open={swap} onClose={() => setSwap(false)} onPick={(id) => { setRun(null); if (up) L.swapExercise(up.x.id, id); }} />
  </div>;
}
