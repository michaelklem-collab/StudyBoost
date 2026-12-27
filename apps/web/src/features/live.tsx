import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router';
import { ArrowDown, ArrowUp, Bluetooth, Check, CircleHelp, Dumbbell, Link2, Minus, MoreHorizontal, NotebookPen, PersonStanding, Plus, Repeat, SkipForward, SlidersHorizontal, Timer, Trash2, Trophy, Unlink2, X, ChevronDown } from 'lucide-react';
import { cooldownFor, estimatedMax, formatDuration, levelFor, performances, platesFor, PR_LABEL, prHistory, substitutes, warmupFor, workoutSets, workoutVolume, zoneOf, zonesFor, type AdjustKind, type Exercise, type PrKind, type SetEntry, type Workout, type WorkoutExercise } from '@tensile/core';
import { Area, Button, Card, Chip, cx, Empty, IconButton, List, Note, NumInput, Pill, Row, Segmented, Stat } from '../ui/kit.tsx';
import { confirmThat, Sheet, toast } from '../ui/sheet.tsx';
import { Demo, Thumb } from '../figure/demo.tsx';
import * as L from '../lib/live.ts';
import { connectHeart, heart, heartSupported } from '../lib/heart.ts';
import { keepAwake, unlockSound } from '../lib/device.ts';
import { autoShare } from '../lib/social.ts';
import { all, patch, setSettings, useAll, useProfile, useSettings } from '../lib/store.ts';
import { age, find, plural, useFmt, useLibrary, useTick } from '../lib/use.ts';
import { ExercisePicker } from './pickers.tsx';
import { Guided } from './guided.tsx';

const KIND = { work: 'Working set', warmup: 'Warm-up', drop: 'Drop set', failure: 'To failure' } as const;
const mark = (s: SetEntry, n: number) => ({ work: String(n), warmup: 'W', drop: 'D', failure: 'F' })[s.kind];
const parseTime = (t: string) => { const [a, b] = t.split(':'); return b === undefined ? Number(a) : Number(a) * 60 + Number(b); };
function TimeInput({ value, onChange, label }: { value: number | undefined; onChange: (v: number | undefined) => void; label: string }) {
  const [t, set] = useState<string | null>(null);
  return <input aria-label={label} inputMode="numeric" value={t ?? (value === undefined ? '' : value < 60 ? String(value) : formatDuration(value))} onFocus={(e) => { set(e.currentTarget.value); e.currentTarget.select(); }} onBlur={() => set(null)} onChange={(e) => { const v = e.target.value.replace(/[^\d:]/g, ''); set(v); const n = parseTime(v); onChange(v === '' || Number.isNaN(n) ? undefined : n); }} className="num h-11 w-full rounded-xl bg-well text-center text-lg font-semibold focus:bg-line2 focus-visible:outline-none" />;
}
function SetLine({ x, s, n, prev, e, onPr }: { x: WorkoutExercise; s: SetEntry; n: number; prev: SetEntry | undefined; e: Exercise | undefined; onPr: (sid: string, p: PrKind[]) => void }) {
  const f = useFmt(); const ask = useSettings().askEffort; const [menu, setMenu] = useState(false); const [stop, setStop] = useState<number | null>(null); useTick(250, stop !== null);
  const track = e?.track ?? 'weight-reps'; const timed = ['time', 'weight-time', 'distance-time'].includes(track); const load = ['weight-reps', 'weight-time', 'assisted', 'bodyweight'].includes(track); const last = x.sets.filter((y) => y.kind !== 'warmup').at(-1)?.id === s.id;
  const box = 'h-11 w-full rounded-xl bg-well text-center text-lg font-semibold focus:bg-line2 focus-visible:outline-none';
  const go = () => { unlockSound(); if (!s.done && s.reps === undefined && !timed) { toast('Enter the reps first.'); return; } const prs = L.complete(x.id, s.id); onPr(s.id, prs); if (prs.length) toast(`New best: ${PR_LABEL[prs[0]!].toLowerCase()}`); };
  return (
    <div className={cx('py-1', s.done && 'opacity-90')}>
      <div className="grid grid-cols-[2.25rem_1fr_1fr_1fr_2.75rem] items-center gap-2">
        <button type="button" onClick={() => setMenu(true)} aria-label={`Set ${mark(s, n)}, ${KIND[s.kind]}. Change type or delete`} className={cx('press num grid h-11 place-items-center rounded-xl text-sm font-bold', s.kind === 'work' ? 'text-ink2' : s.kind === 'warmup' ? 'text-sun-t' : 'text-habit-t')}>{mark(s, n)}</button>
        <button type="button" disabled={!prev} aria-label={prev ? `Copy last time: ${L.setText(prev, f)}` : 'No previous set'} onClick={() => prev && L.setPatch(x.id, s.id, { kg: prev.kg, reps: prev.reps, sec: prev.sec, m: prev.m })} className="num truncate text-center text-[0.8125rem] text-ink3">{prev ? L.setText(prev, { weight: (k) => String(f.fromKg(k)), distance: f.distance }) : '–'}</button>
        {track === 'distance-time' ? <NumInput bare aria-label={`Distance in ${f.distUnit}`} className={box} value={s.m === undefined ? undefined : f.fromM(s.m)} onChange={(v) => L.setPatch(x.id, s.id, { m: v === undefined ? undefined : f.toM(v) })} /> : load ? <NumInput bare aria-label={`Weight in ${f.kgUnit}, set ${mark(s, n)}`} placeholder={track === 'bodyweight' ? '+0' : ''} className={box} value={s.kg === undefined || (track === 'bodyweight' && !s.kg) ? undefined : f.fromKg(s.kg)} onChange={(v) => L.setPatch(x.id, s.id, { kg: v === undefined ? undefined : f.toKg(v) })} /> : <span className="text-center text-sm text-ink3">Body</span>}
        {timed ? <TimeInput label={`Time, set ${mark(s, n)}`} value={s.sec} onChange={(sec) => L.setPatch(x.id, s.id, { sec })} /> : <NumInput bare step={1} aria-label={`Reps, set ${mark(s, n)}`} className={box} value={s.reps} onChange={(reps) => L.setPatch(x.id, s.id, { reps })} />}
        <button type="button" role="checkbox" aria-checked={s.done} aria-label={`Set ${mark(s, n)} done`} onClick={go} className={cx('press grid size-11 place-items-center rounded-xl', s.done ? 'bg-train text-black' : 'bg-well text-ink3')}><Check size={21} strokeWidth={3} aria-hidden /></button>
      </div>
      {timed && !s.done && track !== 'distance-time' && <div className="mt-1.5 flex justify-end"><Button size="sm" icon={Timer} onClick={() => { unlockSound(); if (stop === null) setStop(Date.now()); else { L.setPatch(x.id, s.id, { sec: Math.max(1, Math.round((Date.now() - stop) / 1000)) }); setStop(null); L.complete(x.id, s.id); } }}>{stop === null ? 'Start timer' : `Stop at ${formatDuration((Date.now() - stop) / 1000)}`}</Button></div>}
      {ask && s.done && last && s.kind !== 'warmup' && !timed && s.rir === undefined && <div className="mt-2 flex animate-rise flex-wrap items-center gap-1.5 text-sm"><span className="mr-1 text-ink2">How many more could you have done?</span>{[0, 1, 2, 3, 4].map((r) => <button key={r} type="button" onClick={() => L.setPatch(x.id, s.id, { rir: r })} className="press num size-10 rounded-full bg-well font-semibold">{r === 4 ? '4+' : r}</button>)}</div>}
      <Sheet open={menu} onClose={() => setMenu(false)} title={`Set ${mark(s, n)}`}><div className="grid gap-4"><div className="flex flex-wrap gap-2">{(Object.keys(KIND) as (keyof typeof KIND)[]).map((k) => <Chip key={k} on={s.kind === k} onClick={() => { L.setPatch(x.id, s.id, { kind: k }); setMenu(false); }}>{KIND[k]}</Chip>)}</div><p className="text-sm text-ink2">Warm-ups don’t count towards your volume. A drop set follows straight on with less weight.</p><Button look="danger" icon={Trash2} onClick={() => { L.dropSet(x.id, s.id); setMenu(false); }}>Delete set</Button></div></Sheet>
    </div>
  );
}
function Plates({ kg, e }: { kg: number; e: Exercise }) {
  const s = useSettings(); const f = useFmt(); const r = platesFor(kg, s.bar.kg, s.bar.plates);
  if (e.load !== 'bar' || kg <= s.bar.kg) return null;
  return <div className="flex flex-wrap items-center gap-1.5 text-xs text-ink2"><span>Each side:</span>{r.side.map((p, i) => <span key={i} className="num rounded-md bg-well px-2 py-1 font-semibold text-ink">{f.fromKg(p)}</span>)}{r.over > 0.01 && <span>({f.weight(r.over)} short with your plates)</span>}</div>;
}
/** How to do it, without leaving the workout. */
export const HowTo = ({ e, onClose }: { e: Exercise | null; onClose: () => void }) => <Sheet open={!!e} onClose={onClose} title={e?.name ?? ''}>{e && <div className="grid gap-5">{!e.custom && <Demo e={e} className="h-72" />}<ol className="grid gap-2.5">{e.steps.map((x, i) => <li key={i} className="flex gap-3"><span className="num grid size-6 shrink-0 place-items-center rounded-full bg-well text-xs font-semibold">{i + 1}</span><span>{x}</span></li>)}</ol>{e.mistakes.length > 0 && <div><h3 className="mb-2">Watch out for</h3><ul className="grid gap-1.5 text-ink2">{e.mistakes.map((m) => <li key={m} className="flex gap-2"><X size={16} className="mt-1 text-crit-t" aria-hidden />{m}</li>)}</ul></div>}{e.tips[0] && <Note>{e.tips[0]}</Note>}{e.easier && <p className="text-sm text-ink2"><strong className="text-ink">Make it easier: </strong>{e.easier}</p>}</div>}</Sheet>;
export function SwapSheet({ e, open, onClose, onPick }: { e: Exercise | undefined; open: boolean; onClose: () => void; onPick: (id: string) => void }) {
  const p = useProfile(); const lib = useLibrary(); const [any, setAny] = useState(false); const list = e ? substitutes(e, lib, { have: new Set(p.equipment), maxLevel: levelFor(p.experience), avoid: p.avoid }, 6) : [];
  return <><Sheet open={open} onClose={onClose} title={`Instead of ${e?.name ?? ''}`}><List>{list.map((s) => <Row key={s.exercise.id} lead={<Thumb e={s.exercise} size={52} />} title={s.exercise.name} note={s.why} onClick={() => { onPick(s.exercise.id); onClose(); }} />)}</List>{!list.length && <p className="py-3 text-ink2">Nothing similar fits your equipment.</p>}<Button wide className="mt-3" onClick={() => { onClose(); setAny(true); }}>Choose from the whole library</Button></Sheet><ExercisePicker one open={any} onClose={() => setAny(false)} title="Swap for" onPick={([id]) => id && onPick(id)} /></>;
}
function ExerciseCard({ x, i, n, open, onOpen }: { x: WorkoutExercise; i: number; n: number; open: boolean; onOpen: () => void }) {
  const l = L.live.use()!; const e = find(x.ex); const f = useFmt(); const ws = useAll('workouts'); const past = useMemo(() => performances(x.ex, ws, l.id)[0], [x.ex, ws, l.id]); const [menu, setMenu] = useState(false); const [how, setHow] = useState(false); const [swap, setSwap] = useState(false); const [note, setNote] = useState(!!x.note); const [prs, setPrs] = useState<Record<string, PrKind[]>>({});
  const done = x.sets.filter((s) => s.done).length; const all = done === x.sets.length && done > 0; const best = Object.values(prs).flat()[0]; const next = x.sets.find((s) => !s.done); let k = 0; const prevWork = past?.sets.filter((s) => s.kind !== 'warmup') ?? []; const linked = x.group && l.w.exercises[i + 1]?.group === x.group; const t = x.target;
  return (
    <div className={cx(x.group && 'border-l-2 border-train pl-2.5')}>
      <Card pad={false} className={cx(all && !open && 'opacity-70')}>
        <div className="flex items-center gap-3 p-3 pr-1.5"><button type="button" onClick={onOpen} aria-expanded={open} className="press flex min-w-0 flex-1 items-center gap-3 text-left"><Thumb e={e} size={52} /><span className="min-w-0 flex-1"><span className="block truncate font-semibold">{x.name}</span><span className="num block text-[0.8125rem] text-ink2">{done}/{x.sets.length} sets{t?.reps ? `, ${t.reps[0] === t.reps[1] ? t.reps[0] : `${t.reps[0]}–${t.reps[1]}`} reps` : ''}{x.group ? `, superset ${x.group}` : ''}</span></span>{all ? <Check size={20} className="text-train-t" aria-label="Done" /> : <ChevronDown size={18} className={cx('text-ink3 transition-transform', open && 'rotate-180')} aria-hidden />}</button><IconButton icon={MoreHorizontal} label={`Options for ${x.name}`} onClick={() => setMenu(true)} /></div>
        {open && <div className="animate-rise px-3 pb-3.5">
          {x.why && <p className="mb-3 rounded-xl bg-well/70 px-3 py-2 text-[0.8125rem] text-ink2">{x.why}</p>}{best && <div className="mb-2"><Pill tone="sun" icon={Trophy}>{PR_LABEL[best]}</Pill></div>}
          <div className="grid grid-cols-[2.25rem_1fr_1fr_1fr_2.75rem] gap-2 pb-1 text-center text-xs text-ink3" aria-hidden><span>Set</span><span>Last time</span><span>{e?.track === 'distance-time' ? f.distUnit : f.kgUnit}</span><span>{['time', 'weight-time', 'distance-time'].includes(e?.track ?? '') ? 'Time' : 'Reps'}</span><span /></div>
          {x.sets.map((s) => { const num = s.kind === 'warmup' ? 0 : ++k; return <SetLine key={s.id} x={x} s={s} n={num} e={e} prev={s.kind === 'warmup' ? undefined : prevWork[num - 1]} onPr={(id, p) => setPrs((m) => ({ ...m, [id]: p }))} />; })}
          <div className="mt-2.5 flex flex-wrap items-center gap-2"><Button size="sm" icon={Plus} onClick={() => L.addSet(x.id)}>Set</Button><Button size="sm" look="ghost" onClick={() => L.addSet(x.id, 'drop')}>Drop set</Button><Button size="sm" look="ghost" onClick={() => L.addSet(x.id, 'warmup')}>Warm-up</Button><span className="flex-1" /><IconButton icon={CircleHelp} label="How to do it" onClick={() => setHow(true)} /></div>
          {e && next?.kg && <div className="mt-2"><Plates kg={next.kg} e={e} /></div>}
          {note && <Area aria-label={`Note for ${x.name}`} rows={2} className="mt-3" placeholder="Seat height, grip, how it felt" value={x.note ?? ''} maxLength={1000} onChange={(ev) => L.noteExercise(x.id, ev.target.value)} />}
        </div>}
      </Card>
      <Sheet open={menu} onClose={() => setMenu(false)} title={x.name}><List><Row icon={Repeat} title="Swap exercise" note="Equipment taken, or it doesn’t feel right" onClick={() => { setMenu(false); setSwap(true); }} /><Row icon={CircleHelp} title="How to do it" onClick={() => { setMenu(false); setHow(true); }} />{i < n - 1 && <Row icon={linked ? Unlink2 : Link2} title={linked ? 'Break up the superset' : 'Superset with the next one'} note="Take turns, resting after both" chevron={false} onClick={() => { L.linkNext(x.id); setMenu(false); }} />}<Row icon={NotebookPen} title="Add a note" chevron={false} onClick={() => { setNote(true); setMenu(false); if (!open) onOpen(); }} />{i > 0 && <Row icon={ArrowUp} title="Move up" chevron={false} onClick={() => L.moveExercise(x.id, -1)} />}{i < n - 1 && <Row icon={ArrowDown} title="Move down" chevron={false} onClick={() => L.moveExercise(x.id, 1)} />}<Row icon={Trash2} title="Remove" chevron={false} onClick={() => { setMenu(false); toast(`${x.name} removed`, { undo: L.dropExercise(x.id) }); }} /></List></Sheet>
      <HowTo e={how && e ? e : null} onClose={() => setHow(false)} /><SwapSheet e={e} open={swap} onClose={() => setSwap(false)} onPick={(id) => L.swapExercise(x.id, id)} />
    </div>
  );
}
function RestBar() {
  const l = L.live.use(); useTick(200, !!l?.rest); const r = l?.rest; if (!r) return null; const left = Math.max(0, (r.until - Date.now()) / 1000); const share = Math.max(0, Math.min(1, left / ((r.until - r.from) / 1000)));
  return <div className="animate-rise pb-3"><div className="relative overflow-hidden rounded-2xl bg-well"><div className="absolute inset-y-0 left-0 bg-train/25" style={{ width: `${share * 100}%` }} /><div className="relative flex items-center gap-1 p-1.5 pl-4"><span className="min-w-0 flex-1"><span role="timer" className="big tick text-2xl">{formatDuration(Math.ceil(left))}</span><span className="block truncate text-xs text-ink2">{r.label ? `Next: ${r.label}` : 'Rest'}</span></span><IconButton icon={Minus} label="15 seconds less" onClick={() => L.addRest(-15)} /><IconButton icon={Plus} label="15 seconds more" onClick={() => L.addRest(15)} /><IconButton icon={SkipForward} label="Skip rest" look="line" onClick={() => L.setRest(0)} /></div></div></div>;
}
const Clock = ({ from }: { from: number }) => { useTick(1000); return <span className="num">{formatDuration((Date.now() - from) / 1000)}</span>; };
function HeartLine() { const h = heart.use(); const p = useProfile(); const s = useSettings(); const a = age(); const max = s.heart.max ?? (a ? estimatedMax(a) : undefined); const z = h.bpm && max && !(p.birthYear === undefined && !s.heart.max) ? zoneOf(h.bpm, zonesFor(max, s.heart.rest)) : undefined; if (h.state === 'off') return null; return <Pill tone="habit" icon={Bluetooth}>{h.state === 'on' && h.bpm ? `${h.bpm} bpm${z ? `, zone ${z.n}` : ''}` : h.state === 'lost' ? 'Reconnecting' : 'Connecting'}</Pill>; }

export function LiveScreen() {
  const l = L.live.use(); const go = useNavigate(); const [add, setAdd] = useState(false); const [adj, setAdj] = useState(false); const [openId, setOpen] = useState<string | null | undefined>(undefined); const p = useProfile();
  const isOpen = !!l?.open; const guided = !!l?.guide && l.w.exercises.length > 0;
  useEffect(() => (isOpen ? keepAwake() : undefined), [isOpen]);
  useEffect(() => { if (!l?.id) return undefined; const t = setInterval(() => { const h = heart.get(); if (h.state === 'on' && h.bpm && Date.now() - (h.at ?? 0) < 8000) L.addHeart(h.bpm); }, 10_000); return () => clearInterval(t); }, [l?.id]);
  const up = l ? L.nextUp(l) : undefined; const auto = l?.rest ? l.w.exercises.find((x) => x.name === l.rest!.label)?.id : undefined;
  const lastDone = l?.w.exercises.flatMap((x) => x.sets.filter((s) => s.done).map((s) => ({ id: x.id, at: s.at ?? 0 }))).sort((a, b) => b.at - a.at)[0]?.id; const flow = l ? auto ?? L.nextUp(l, lastDone)?.x.id ?? up?.x.id : undefined;
  useEffect(() => { setOpen(undefined); }, [flow]);
  const shown = openId === undefined ? flow : openId;
  const xs = l?.w.exercises ?? []; const total = xs.reduce((n, x) => n + x.sets.length, 0); const did = xs.reduce((n, x) => n + x.sets.filter((s) => s.done).length, 0);
  const end = async () => {
    if (!did) { if (await confirmThat({ title: 'Discard this workout?', body: 'No sets are ticked, so there’s nothing to save.', yes: 'Discard', danger: true })) { const undo = L.discard(); toast('Workout discarded', { undo }); } return; }
    if (did < total && !(await confirmThat({ title: 'Finish here?', body: `${plural(total - did, 'set')} left unticked won’t be saved. Stopping early is fine.`, yes: 'Finish' }))) return;
    const w = L.finish(); if (w) { void autoShare({ type: 'workout', name: w.name, minutes: Math.min(1000, Math.round((w.endedAt! - w.startedAt) / 60_000)), sets: workoutSets(w), exercises: L.slotsFrom(w).slice(0, 40).map((x) => ({ ex: x.ex, name: (find(x.ex)?.name ?? x.ex).slice(0, 80), target: x.target })) }).then((ok) => { if (ok) toast('Shared with your friends'); }); void go(`/train/workout/${w.id}?done=1`); }
  };
  const run = (k: AdjustKind, min?: number) => { const r = L.adjust(k, min); setAdj(false); toast(r.summary[0] ?? 'Adjusted', { undo: r.undo }); };
  const ready = [...new Set(xs.flatMap((x) => find(x.ex)?.pattern ?? []))]; const [warm, setWarm] = useState(false); const warmups = useMemo(() => warmupFor(ready, p.avoid, new Set(p.equipment)), [warm]); // eslint-disable-line react-hooks/exhaustive-deps
  const cool = useMemo(() => cooldownFor([...new Set(xs.flatMap((x) => find(x.ex)?.primary ?? []))], p.avoid), [adj]); // eslint-disable-line react-hooks/exhaustive-deps
  return (
    <Sheet open={isOpen} onClose={() => L.show(false)} full bare={guided} label="Workout in progress">
      {guided ? <Guided onEnd={() => void end()} onAdjust={() => setAdj(true)} /> : l && <div className="mx-auto max-w-2xl">
        <div className="sticky top-0 z-10 -mx-5 bg-bg/92 px-5 pt-[max(0.5rem,var(--sat))] backdrop-blur-xl"><div className="flex items-center gap-1 pb-2"><IconButton icon={ChevronDown} label="Minimise. The workout keeps going" size={24} className="-ml-3" onClick={() => L.show(false)} /><div className="min-w-0 flex-1"><h2 className="truncate">{l.w.name}</h2><p className="flex items-center gap-2 text-[0.8125rem] text-ink2"><Clock from={l.w.startedAt} /><span className="num">{did}/{total} sets</span></p></div><HeartLine />{xs.length > 0 && <IconButton icon={PersonStanding} label="Show one move at a time" onClick={() => { setSettings({ guide: true }); L.guide(true); }} />}<Button look={did === total && total ? 'main' : 'soft'} size="sm" onClick={() => void end()}>Finish</Button></div><div className="mb-3 h-1 overflow-hidden rounded-full bg-well" aria-hidden><div className="h-full rounded-full bg-train transition-[width] duration-500" style={{ width: `${total ? (did / total) * 100 : 0}%` }} /></div><RestBar /></div>
        <div className="grid gap-2.5 pb-6">
          {!did && l.w.kind === 'strength' && xs.length > 0 && <Card className="flex items-center gap-3"><div className="flex-1"><h3>Warm up first</h3><p className="text-[0.8125rem] text-ink2">{plural(warmups.length, 'move')}, about five minutes</p></div><Button size="sm" onClick={() => setWarm(true)}>Show me</Button></Card>}
          {xs.map((x, i) => <ExerciseCard key={x.id} x={x} i={i} n={xs.length} open={shown === x.id} onOpen={() => setOpen(shown === x.id ? null : x.id)} />)}
          {!xs.length && <Empty icon={Dumbbell} title="Add your first exercise">Your last sets are filled in for you, so most taps are just a tick.</Empty>}
          <div className="grid grid-cols-2 gap-2.5"><Button icon={Plus} onClick={() => setAdd(true)}>Add exercise</Button><Button icon={SlidersHorizontal} onClick={() => setAdj(true)}>Adjust</Button></div>
          {heartSupported() && heart.get().state === 'off' && <Button look="ghost" icon={Bluetooth} onClick={() => { connectHeart().catch((e: Error) => toast(e.message, { bad: true })); }}>Connect heart-rate monitor</Button>}
          {did === total && total > 0 && <Card><h3>Cool down</h3><p className="mt-1 text-sm text-ink2">{cool.map((c) => find(c.ex)?.name).join(', ')}</p><Button size="sm" className="mt-3" onClick={() => { L.addExercises(cool.map((c) => c.ex)); }}>Add to this workout</Button></Card>}
        </div>
      </div>}
      <ExercisePicker open={add} onClose={() => setAdd(false)} onPick={L.addExercises} />
      <Sheet open={adj} onClose={() => setAdj(false)} title="Adjust the rest of this workout"><p className="mb-2 text-sm text-ink2">Finished sets stay as they are. You can undo.</p><List><Row title="Short on time" note="Keeps the main lifts and trims the rest" onClick={() => run('short', 20)} end={<Pill>20 min</Pill>} /><Row title="Low energy" note="One set less each, about 10% lighter" onClick={() => run('tired')} /><Row title="It feels too hard" note="A little lighter, stopping further from your limit" onClick={() => run('hard')} /><Row title="It feels too easy" note="One more set on the big lifts" onClick={() => run('easy')} /></List></Sheet>
      <Sheet open={warm} onClose={() => setWarm(false)} title="Warm-up" foot={<Button look="main" size="lg" wide onClick={() => setWarm(false)}>I’m warm</Button>}><List>{warmups.map((s) => <Row key={s.id} lead={<Thumb e={find(s.ex)} size={64} />} title={find(s.ex)?.name} note={s.target.sec ? `${s.target.sec} seconds` : `${s.target.reps?.[1]} reps`} />)}</List><p className="mt-2 text-sm text-ink2">Then do one or two lighter sets of your first exercise.</p></Sheet>
    </Sheet>
  );
}
/** Shown at the top of a workout straight after finishing it. */
export function Finished({ w }: { w: Workout & { id: string } }) {
  const f = useFmt(); const ws = useAll('workouts'); const prs = useMemo(() => prHistory(ws, find).filter((x) => x.workoutId === w.id), [ws, w.id]); const min = Math.round(((w.endedAt ?? w.startedAt) - w.startedAt) / 60_000); const v = workoutVolume(w, find);
  return <Card className="overflow-hidden text-center"><div className="absolute inset-x-0 top-0 h-1.5" style={{ background: 'var(--heat)' }} /><h2 className="mt-3 text-3xl">Nice work</h2><p className="mt-1.5 text-ink2">{all('workouts').length === 1 ? 'Your first session is in the book.' : `That’s ${all('workouts').length} sessions logged.`}</p><div className="my-6 grid grid-cols-3 gap-2"><Stat label="Minutes" value={min} /><Stat label="Sets" value={workoutSets(w)} />{v > 0 ? <Stat label="Lifted" value={f.volume(v)} /> : <Stat label="Exercises" value={w.exercises.length} />}</div>{prs.length > 0 && <div className="mb-5 flex flex-wrap justify-center gap-2">{prs.map((x) => <Pill key={x.ex + x.kind} tone="sun" icon={Trophy}>{x.name}: {PR_LABEL[x.kind].toLowerCase()}</Pill>)}</div>}<p className="mb-2 text-sm font-medium">How did it feel?</p><Segmented label="How did it feel" value={w.feel ?? ''} onChange={(feel) => patch('workouts', w.id, { feel: feel as 'easy' | 'right' | 'hard' })} options={[{ id: 'easy', label: 'Too easy' }, { id: 'right', label: 'About right' }, { id: 'hard', label: 'Too hard' }]} />{w.feel && <p className="mt-3 animate-rise text-sm text-ink2">{{ easy: w.source === 'follow' ? 'Noted. Try a faster pace or one more round next time.' : 'Noted. Next time’s weights will step up where your reps allow.', right: 'Good. That’s where progress happens.', hard: w.source === 'follow' ? 'Noted. Try the gentle pace or one round less next time.' : 'Noted. Next time’s suggestions will take that into account.' }[w.feel]}</p>}</Card>;
}
