import { useEffect, useMemo, useRef, useState } from 'react';
import { Flag, Pause, Play, RotateCcw } from 'lucide-react';
import { beatSeconds, formatDuration, newId, type Beat } from '@tensile/core';
import { Button, Card, cx, Page, Segmented, Stepper } from '../ui/kit.tsx';
import { confirmThat, toast } from '../ui/sheet.tsx';
import { Player } from './player.tsx';
import { chime, haptic, keepAwake, unlockSound } from '../lib/device.ts';
import { put, remove } from '../lib/store.ts';
import { today } from '../lib/use.ts';

const PRESETS = [{ name: 'Tabata', note: '20 on, 10 off', work: 20, rest: 10, rounds: 8 }, { name: 'Every minute', note: 'A bell each minute', work: 60, rest: 0, rounds: 10 }, { name: 'Steady', note: '40 on, 20 off', work: 40, rest: 20, rounds: 10 }, { name: 'Long', note: '3 min on, 1 off', work: 180, rest: 60, rounds: 5 }] as const;
const lay = (x: { work: number; rest: number; rounds: number }): Beat[] => { const out: Beat[] = [{ kind: 'rest', ex: '', sec: 8, sides: false, round: 1, of: x.rounds }]; for (let r = 1; r <= x.rounds; r++) { if (r > 1 && x.rest) out.push({ kind: 'rest', ex: '', sec: x.rest, sides: false, round: r, of: x.rounds }); out.push({ kind: 'work', ex: '', sec: x.work, sides: false, round: r, of: x.rounds }); } return out; };
/** A plain interval timer and stopwatch, for training that isn't in the app. */
export function TimerPage() {
  const [mode, setMode] = useState<'intervals' | 'stopwatch'>('intervals'); const [x, setX] = useState({ work: 40, rest: 20, rounds: 10 }); const [on, setOn] = useState(false); const beats = useMemo(() => lay(x), [x]); const say = (v: number) => (v >= 60 ? formatDuration(v) : `${v} s`);
  return <Page title="Timer" back="/train"><Segmented label="Kind of timer" value={mode} onChange={setMode} options={[{ id: 'intervals', label: 'Intervals' }, { id: 'stopwatch', label: 'Stopwatch' }]} />
    {mode === 'stopwatch' ? <Stopwatch /> : <>
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">{PRESETS.map((p) => { const sel = p.work === x.work && p.rest === x.rest && p.rounds === x.rounds; return <button key={p.name} type="button" aria-pressed={sel} onClick={() => { haptic(); setX({ work: p.work, rest: p.rest, rounds: p.rounds }); }} className={cx('press rounded-3xl p-4 text-left', sel ? 'bg-ink text-bg' : 'face')}><span className="block font-semibold">{p.name}</span><span className={cx('mt-0.5 block text-[0.8125rem]', !sel && 'text-ink2')}>{p.note}</span></button>; })}</div>
      <Card className="grid gap-3"><div className="py-3 text-center"><div className="big text-6xl">{formatDuration(beatSeconds(beats) - 8)}</div><p className="mt-2 text-ink2">in all</p></div>{([['work', 'Work', 5, 600], ['rest', 'Rest', 0, 300]] as const).map(([k, l, lo, hi]) => <div key={k} className="flex items-center justify-between"><span>{l}</span><Stepper label={l} min={lo} max={hi} step={x[k] >= 120 ? 30 : 5} value={x[k]} onChange={(v) => setX({ ...x, [k]: v })} show={say} /></div>)}<div className="flex items-center justify-between"><span>Rounds</span><Stepper label="Rounds" min={1} max={40} value={x.rounds} onChange={(rounds) => setX({ ...x, rounds })} /></div></Card>
      <Button look="main" size="lg" icon={Play} onClick={() => { unlockSound(); setOn(true); }}>Start</Button></>}
    {on && <Player title="Interval timer" beats={beats} counts={(d) => d.reduce((n, t) => n + (t.kind === 'work' ? t.sec : 0), 0) >= 30} onClose={() => setOn(false)} onEnd={(d, startedAt) => { setOn(false); chime('win'); void keep(Math.round(d.reduce((n, t) => n + t.sec, 0)), startedAt); }} />}</Page>;
}
async function keep(sec: number, startedAt: number) {
  if (!(await confirmThat({ title: `${formatDuration(sec)} done`, body: 'Add it to your training log?', yes: 'Add it' }))) return;
  const id = newId(); put('activities', id, { type: 'other', name: 'Interval training', day: today(), startedAt, sec, source: 'manual' }); toast('Added to your log', { undo: () => remove('activities', id) });
}
function Stopwatch() {
  const [from, setFrom] = useState<number | null>(null); const [kept, setKept] = useState(0); const [laps, setLaps] = useState<number[]>([]); const [, tick] = useState(0); const raf = useRef(0);
  useEffect(() => { if (from === null) return undefined; const free = keepAwake(); const f = () => { tick((n) => n + 1); raf.current = requestAnimationFrame(f); }; f(); return () => { cancelAnimationFrame(raf.current); free(); }; }, [from]);
  const ms = kept + (from === null ? 0 : Date.now() - from); const text = (v: number) => `${formatDuration(Math.floor(v / 1000))}.${String(Math.floor((v % 1000) / 10)).padStart(2, '0')}`;
  return <Card className="grid gap-6 text-center"><div role="timer" className="big tick pt-6 text-[clamp(3.2rem,17vw,6rem)]">{text(ms)}</div><div className="flex justify-center gap-3">{from === null ? <><Button size="lg" look="main" icon={Play} onClick={() => { haptic(); setFrom(Date.now()); }}>{ms ? 'Carry on' : 'Start'}</Button>{ms > 0 && <Button size="lg" icon={RotateCcw} onClick={() => { setKept(0); setLaps([]); }}>Reset</Button>}</> : <><Button size="lg" look="main" icon={Pause} onClick={() => { haptic(); setKept(ms); setFrom(null); }}>Pause</Button><Button size="lg" icon={Flag} onClick={() => { haptic(); setLaps([ms, ...laps]); }}>Lap</Button></>}</div>
    {laps.length > 0 && <ol className="divide-y divide-line text-left">{laps.map((l, i) => <li key={laps.length - i} className="tick flex justify-between py-3"><span className="text-ink2">Lap {laps.length - i}</span><span>{text(l - (laps[i + 1] ?? 0))}</span></li>)}</ol>}</Card>;
}
