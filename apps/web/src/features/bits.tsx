import { useEffect, useMemo, useState, type ReactNode } from 'react';
import { Link } from 'react-router';
import { Bed, CalendarClock, Check, CircleCheck, Droplet, Minus, Play, Plus, Shuffle, SkipForward } from 'lucide-react';
import { addDays, daysBetween, formatMinutes, fromDay, habitNudge, habitOn, habitStats, muscleRecovery, groupRecovery, MUSCLE_GROUPS, MUSCLE_GROUP_IDS, phaseOn, readiness, WEEKDAYS, WEEKDAYS_SHORT, weekdayIndex, type Checkin, type Day, type MuscleGroup, type Program, type ProgramSession, type Stored } from '@tensile/core';
import { Area, Button, Card, Chips, cx, Field, Five, glow, IconButton, Input, Meter, Pill, Segmented, Slider, Why, type Tone } from '../ui/kit.tsx';
import { Sheet, toast } from '../ui/sheet.tsx';
import { iconFor } from '../ui/icons.tsx';
import { Demo, Thumb } from '../figure/demo.tsx';
import { live, show, slotsToday, startSession } from '../lib/live.ts';
import { addWater, logHabit, moveSession, weekPlan } from '../lib/plan.ts';
import { one, put, useAll, useOne, useProfile, useSettings } from '../lib/store.ts';
import { find, useCalm, useData, useFmt, useNow, useTargets, useToday } from '../lib/use.ts';
import { haptic } from '../lib/device.ts';

export const dayName = (day: Day, today: Day) => { const n = daysBetween(today, day); return n === 0 ? 'Today' : n === 1 ? 'Tomorrow' : n === -1 ? 'Yesterday' : Math.abs(n) < 7 ? WEEKDAYS[weekdayIndex(day)]! : fromDay(day).toLocaleDateString(undefined, { day: 'numeric', month: 'short', ...(day.slice(0, 4) !== today.slice(0, 4) ? { year: 'numeric' } : {}) }); };
export const dateText = (day: Day, o: Intl.DateTimeFormatOptions = { day: 'numeric', month: 'short' }) => fromDay(day).toLocaleDateString(undefined, o);
export const useReadiness = () => { const d = useData(); const t = useToday(); return useMemo(() => readiness({ today: t, sleepGoal: d.profile.sleepMinutes, sleep: d.sleep, checkins: d.checkins, metrics: d.metrics, workouts: d.workouts }), [d, t]); };
export const useRecovery = () => { const d = useData(); const t = useToday(); const now = useNow(); const half = Math.floor(now / 1_800_000); return useMemo(() => { const m = muscleRecovery({ workouts: d.workouts, activities: d.activities, checkin: d.checkins.find((c) => c.day === t), sleep: d.sleep, now: Date.now(), find: d.find }); return { muscles: m, groups: groupRecovery(m) }; }, [d, t, half]); }; // eslint-disable-line react-hooks/exhaustive-deps

/* Check-in */
const ENERGY = ['Drained', 'Low', 'Okay', 'Good', 'Great']; const SORE = ['None', 'A little', 'Some', 'Quite sore', 'Very sore']; const STRESS = ['Calm', 'Mild', 'Moderate', 'High', 'Very high'];
export function CheckinSheet({ open, onClose, day }: { open: boolean; onClose: () => void; day: Day }) {
  const was = useOne('checkins', day); const slept = useOne('sleep', day); const goal = useProfile().sleepMinutes;
  const [c, set] = useState<Partial<Checkin>>({}); const [mins, setMins] = useState<number | null>(null);
  const v = { energy: c.energy ?? was?.energy, soreness: c.soreness ?? was?.soreness, stress: c.stress ?? was?.stress, sore: c.sore ?? was?.sore ?? [], note: c.note ?? was?.note ?? '' };
  const ready = v.energy && v.soreness && v.stress;
  const save = () => { put('checkins', day, { day, energy: v.energy!, soreness: v.soreness!, stress: v.stress!, sore: v.soreness! > 1 ? v.sore : [], ...(v.note ? { note: v.note } : {}) }); if (mins !== null) put('sleep', day, { ...(slept ?? { source: 'manual' }), day, minutes: mins }); haptic('done'); onClose(); };
  return (
    <Sheet open={open} onClose={onClose} title="How are you today?" foot={<Button look="main" size="lg" wide disabled={!ready} onClick={save}>Save check-in</Button>}>
      <div className="grid gap-6">
        <div><div className="mb-1 flex justify-between text-sm"><span className="font-medium">Sleep last night</span>{mins ?? slept?.minutes ? <span className="num text-ink2">{formatMinutes(mins ?? slept!.minutes)}</span> : <button type="button" className="-my-2 min-h-9 text-ink2 underline underline-offset-4" onClick={() => setMins(goal)}>Not set. Use {formatMinutes(goal)}</button>}</div><Slider label="Sleep last night" min={120} max={720} step={15} value={mins ?? slept?.minutes ?? goal} onChange={setMins} text={formatMinutes(mins ?? slept?.minutes ?? goal)} tone="recover" /></div>
        <Five label="Energy" words={ENERGY} value={v.energy} onChange={(energy) => set({ ...c, energy })} tone="recover" />
        <Five label="Muscle soreness" words={SORE} value={v.soreness} onChange={(soreness) => set({ ...c, soreness })} tone="recover" />
        {(v.soreness ?? 1) > 1 && <div className="-mt-2"><p className="mb-2 text-sm text-ink2">Where?</p><Chips label="Sore areas" value={v.sore} onChange={(sore) => set({ ...c, sore })} options={MUSCLE_GROUP_IDS.map((id) => ({ id: id as string, label: MUSCLE_GROUPS[id].label }))} /></div>}
        <Five label="Stress" words={STRESS} value={v.stress} onChange={(stress) => set({ ...c, stress })} tone="recover" />
        <Field label="Note (optional)">{(a) => <Area {...a} rows={2} maxLength={500} value={v.note} onChange={(e) => set({ ...c, note: e.target.value })} />}</Field>
      </div>
    </Sheet>
  );
}
export function SleepSheet({ day, onClose }: { day: Day | null; onClose: () => void }) {
  const was = useOne('sleep', day ?? undefined); const p = useProfile(); const [bed, setBed] = useState<string>(); const [wake, setWake] = useState<string>(); const [q, setQ] = useState<number>();
  const b = bed ?? was?.bed ?? p.bedtime; const w = wake ?? was?.wake ?? '07:00'; const mm = (t: string) => { const [h, m] = t.split(':').map(Number) as [number, number]; return h * 60 + m; }; const minutes = (mm(w) - mm(b) + 1440) % 1440; const quality = q ?? was?.quality;
  const close = () => { setBed(undefined); setWake(undefined); setQ(undefined); onClose(); };
  return <Sheet open={!!day} onClose={close} title="Log sleep" foot={<Button look="main" size="lg" wide disabled={minutes < 30} onClick={() => { if (day) put('sleep', day, { day, minutes, bed: b, wake: w, ...(quality ? { quality } : {}), source: 'manual' }); close(); }}>Save</Button>}><div className="grid gap-5"><div className="text-center"><div className="big text-4xl">{formatMinutes(minutes)}</div><p className="mt-2 text-sm text-ink2">In bed, waking {day && dateText(day, { weekday: 'long', day: 'numeric', month: 'short' })}</p></div><div className="grid grid-cols-2 gap-3"><Field label="Went to bed">{(a) => <Input {...a} type="time" value={b} onChange={(e) => e.target.value && setBed(e.target.value)} />}</Field><Field label="Woke up">{(a) => <Input {...a} type="time" value={w} onChange={(e) => e.target.value && setWake(e.target.value)} />}</Field></div><Five label="How well did you sleep?" words={['Badly', 'Restless', 'Okay', 'Well', 'Very well']} value={quality} onChange={setQ} tone="recover" /></div></Sheet>;
}

/* Training */
/** The top of a card with someone moving in it. With several moves it shows them in turn. */
export function Hero({ hue, moves, over, title, note, children }: { hue: Tone; moves: readonly string[]; over?: ReactNode; title: ReactNode; note?: ReactNode; children?: ReactNode }) {
  const [at, setAt] = useState(0); const calm = useCalm(); const n = moves.length; useEffect(() => { if (calm || n < 2) return undefined; const t = setInterval(() => setAt((i) => i + 1), 5600); return () => clearInterval(t); }, [calm, n]);
  const e = find(moves[at % Math.max(1, n)] ?? '');
  return <div className="relative min-h-64 overflow-hidden sm:min-h-72" style={glow(hue)}>{e && !e.custom && <Demo e={e} plain className="absolute! inset-y-0 right-0 w-[52%]" />}<div aria-hidden className="absolute inset-x-0 bottom-0 h-20 bg-linear-to-b from-transparent to-card" /><div className="relative flex min-h-64 w-[56%] flex-col items-start justify-end p-4 pr-0 sm:min-h-72 sm:p-5 sm:pr-0">{over && <p className="mb-auto text-sm font-semibold">{over}</p>}<h2 className="text-[1.75rem] leading-[1.04]!" style={{ fontStretch: '116%' }}>{title}</h2>{note && <p className="mt-2 text-sm">{note}</p>}{children}</div></div>;
}
export function SessionCard({ p, s, from, day }: { p: Stored<'programs'>; s: ProgramSession; from: Day; day: Day }) {
  const l = live.use(); const [more, setMore] = useState(false); const today = useToday(); const phase = phaseOn(p, day); const mine = l?.w.sessionId === s.id && l.w.programId === p.id;
  const { slots } = slotsToday(p as Program, s, day); const r = useReadiness(); const low = day === today && r.score !== null && r.score < 45;
  const move = (to: Day | 'skip', text: string) => { const undo = moveSession(p, from, to, text); setMore(false); toast(to === 'skip' ? 'Skipped. Your plan carries on from here.' : `Moved to ${dayName(to, today)}.`, { undo }); };
  return (
    <Card pad={false} className="overflow-hidden"><Hero hue="train" moves={slots.map((x) => x.ex)} over={`${dayName(day, today)}${phase ? `, week ${phase.week}` : ''}`} title={s.name} note={s.focus} /><div className="p-4 pt-0 sm:p-5 sm:pt-0">
      <div className="no-bar bleed mt-4 flex gap-2 overflow-x-auto" style={{ '--gutter': '1.25rem' } as React.CSSProperties}>{slots.map((x) => { const e = find(x.ex); return <Link key={x.id} to={`/train/exercise/${x.ex}`} className="press w-21 shrink-0"><Thumb e={e} size={84} /><span className="mt-1.5 line-clamp-2 text-xs leading-tight text-ink2">{e?.name}</span></Link>; })}</div>
      {low && <p className="mt-3 text-sm text-ink2">You’re low on recovery today. An easier version still counts: start it, then choose Adjust.</p>}
      <div className="mt-4 flex gap-2"><Button look="main" size="lg" className="min-w-0 flex-1" icon={Play} onClick={() => (l ? show(true) : startSession(p, s))}>{mine ? 'Carry on' : l ? 'Return to workout' : `Start, about ${s.minutes} min`}</Button><IconButton icon={CalendarClock} label="Move or skip this session" look="soft" className="size-13" onClick={() => setMore(true)} /></div></div>
      <Sheet open={more} onClose={() => setMore(false)} title={s.name}><p className="mb-3 text-sm text-ink2">Plans bend. Pick what suits your week.</p><div className="grid gap-2"><Segmented label="Move to" value="" onChange={(d) => move(d as Day, `${s.name} moved to ${d}.`)} options={[1, 2, 3].map((n) => { const d = addDays(day, n); return { id: d, label: WEEKDAYS_SHORT[weekdayIndex(d)]! }; })} /><Button icon={Shuffle} to="/train/quick">Do something different today</Button><Button icon={SkipForward} onClick={() => move('skip', `${s.name} skipped.`)}>Skip this one</Button><Button look="ghost" to="/train/program">See the whole programme</Button></div></Sheet>
    </Card>
  );
}
export function WeekStrip({ day, sel, onPick }: { day: Day; sel?: Day; onPick?: (d: Day) => void }) {
  useData(); const first = useSettings().firstDay; const today = useToday(); const week = weekPlan(day, first);
  return <ol className="grid grid-cols-7 gap-1">{week.map((d) => { const done = d.items.some((i) => i.done) || d.other.length > 0 || d.activities.length > 0; const planned = d.items.length > 0; const text = `${dateText(d.day, { weekday: 'long', day: 'numeric' })}: ${done ? 'done' : planned ? 'planned' : 'rest'}`; const body = <><span className="text-xs text-ink3">{WEEKDAYS_SHORT[weekdayIndex(d.day)]!.slice(0, 1)}</span><span className={cx('grid size-10 place-items-center rounded-full text-sm font-semibold', done ? 'bg-train text-black' : planned ? 'border-2 border-dashed border-train/60 text-ink' : 'bg-well text-ink3', (sel ?? today) === d.day && 'outline-2 outline-offset-2 outline-ink')}>{done ? <Check size={18} strokeWidth={3} aria-hidden /> : <span className="num">{Number(d.day.slice(8))}</span>}</span></>; const cls = 'flex w-full flex-col items-center gap-1.5'; return <li key={d.day}>{onPick ? <button type="button" aria-pressed={sel === d.day} className={cx(cls, 'press')} onClick={() => onPick(d.day)}><span className="sr-only">{text}</span><span aria-hidden className={cls}>{body}</span></button> : <div className={cls} role="img" aria-label={text}>{body}</div>}</li>; })}</ol>;
}

/* Habits and water */
export function HabitRow({ h, day }: { h: Stored<'habits'>; day: Day }) {
  const d = useData(); const first = useSettings().firstDay; const on = habitOn(h, day, d); const s = habitStats(h, day, d, first); const Icon = iconFor(h.icon);
  const tap = () => { haptic(on.done ? 'tap' : 'done'); logHabit(h, day, h.kind === 'count' ? on.value + 1 : on.done ? 0 : 1); };
  return (
    <div className="flex min-h-15 items-center gap-3 py-1.5">
      <span className={cx('grid size-10 shrink-0 place-items-center rounded-xl', on.done ? 'bg-habit text-black' : 'bg-habit/14 text-habit-t')}><Icon size={19} aria-hidden /></span>
      <div className="min-w-0 flex-1"><p className="truncate font-medium">{h.name}</p><p className="truncate text-[0.8125rem] text-ink2">{on.done ? `${s.week} of ${s.aim} this week` : habitNudge(h, s, on)}</p></div>
      {h.kind === 'auto' ? <span className="grid size-11 place-items-center" title="Filled in from your logs">{on.done ? <CircleCheck size={24} className="text-habit-t" aria-label="Done" /> : <span className="num text-xs text-ink3">{Math.round(Math.min(1, on.value / on.target) * 100)}%</span>}</span>
        : h.kind === 'count' ? <div className="flex items-center">{on.value > 0 && <IconButton icon={Minus} size={17} label={`One less: ${h.name}`} onClick={() => logHabit(h, day, on.value - 1)} />}<button type="button" onClick={tap} aria-label={`Add one: ${h.name}, ${on.value} of ${on.target}`} className={cx('press num h-10 min-w-14 rounded-full px-3 text-sm font-semibold', on.done ? 'bg-habit text-black' : 'bg-well')}>{on.value}/{on.target}</button></div>
          : <button type="button" role="checkbox" aria-checked={on.done} aria-label={h.name} onClick={tap} className="press grid size-11 place-items-center"><span className={cx('grid size-7 place-items-center rounded-full border-2', on.done ? 'border-habit bg-habit text-black' : 'border-line2')}>{on.done && <Check size={17} strokeWidth={3} aria-hidden />}</span></button>}
    </div>
  );
}
export function Water({ day }: { day: Day }) {
  const f = useFmt(); const t = useTargets(); const logs = useAll('water').filter((w) => w.day === day); const ml = logs.reduce((n, w) => n + w.ml, 0); const sizes = f.u === 'metric' ? [250, 500] : [237, 473];
  return <div><div className="mb-2 flex items-center gap-3"><span className="grid size-10 place-items-center rounded-xl bg-water/14 text-water-t"><Droplet size={19} aria-hidden /></span><div className="min-w-0 flex-1 whitespace-nowrap"><div className="font-medium">{f.water(ml)}</div><div className="text-[0.8125rem] text-ink2">of {f.water(t.water)}</div></div>{sizes.map((s) => <Button key={s} size="sm" icon={Plus} aria-label={`Add ${f.water(s)} of water`} onClick={() => { haptic(); toast(`${f.water(s)} added`, { undo: addWater(s, day) }); }}>{f.water(s)}</Button>)}</div><Meter tone="water" label="Water" value={ml} max={t.water} thin /></div>;
}
export const SleepLine = ({ day }: { day: Day }) => { const s = one('sleep', day); return s ? <Pill icon={Bed} tone="recover">{formatMinutes(s.minutes)}</Pill> : null; };
export const ReadyWhy = () => { const r = useReadiness(); return <Why title="How this is worked out">{r.parts.map((p) => <div key={p.id} className="flex justify-between gap-3"><span>{p.label}: {p.detail}</span><span className="num">{Math.round(p.score)}</span></div>)}{r.missing.length > 0 && <p>Not included yet: {r.missing.join(', ')}.</p>}<p>It’s an estimate from what you log, not a medical measurement.</p></Why>; };
export type { MuscleGroup };
