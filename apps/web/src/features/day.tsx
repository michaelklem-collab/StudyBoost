import { useMemo, useState } from 'react';
import { useNavigate } from 'react-router';
import { Camera, Check, ClipboardCheck, Droplet, Egg, Footprints, Play, Plus, Wind, type LucideIcon } from 'lucide-react';
import { daysBetween, dayTasks, followById, newId, routineById, type Day, type DayTask } from '@tensile/core';
import { Button, Card, cx, FILL, Head, IconButton, List, More, Page, WASH, type Tone } from '../ui/kit.tsx';
import { toast } from '../ui/sheet.tsx';
import { Ring } from '../charts/charts.tsx';
import { Thumb } from '../figure/demo.tsx';
import { haptic, unlockSound } from '../lib/device.ts';
import { live, show, startSession } from '../lib/live.ts';
import { usePhotos } from '../lib/photos.ts';
import { addWater } from '../lib/plan.ts';
import { put, remove, useAll, useSettings } from '../lib/store.ts';
import { find, isMinor, useData, useFmt, useProgram, useTargets, useToday } from '../lib/use.ts';
import { CheckinSheet, dateText, dayName, HabitRow, Hero, SessionCard, WeekStrip } from './bits.tsx';
import { RunFollow, RunRoutine } from './run.tsx';

const TONE: Record<DayTask['kind'], Tone> = { checkin: 'recover', session: 'train', follow: 'train', routine: 'recover', walk: 'fuel', protein: 'fuel', water: 'water', breathe: 'recover' };
const ICON: Partial<Record<DayTask['kind'], LucideIcon>> = { checkin: ClipboardCheck, protein: Egg, water: Droplet, walk: Footprints, breathe: Wind };

/** Whether it is time for the next progress photo. Only for adults who asked to be reminded. */
export function usePhotoDue(): boolean {
  const every = useSettings().photoDays; const t = useToday(); const l = usePhotos(); const last = l?.[0]?.day;
  return !!every && !isMinor() && !!l && (!last || daysBetween(last, t) >= every);
}
/** Everything for one day: the main thing with someone moving in it, then the smaller things, each with a tick or a play button. */
export function DayPlan({ day, link }: { day: Day; link?: boolean }) {
  const d = useData(); const t = useToday(); const p = useProgram(); const f = useFmt(); const g = useTargets(); const go = useNavigate(); const l = live.use(); const photo = usePhotoDue(); const now = day === t;
  const tasks = useMemo(() => dayTasks(d, day, t), [d, day, t]); const [run, setRun] = useState<DayTask | null>(null); const [check, setCheck] = useState(false);
  const mains = tasks.filter((x) => x.main); const main = mains.find((x) => !x.done) ?? mains[0]; const rest = tasks.filter((x) => x !== main); const n = tasks.filter((x) => x.done).length;
  const walked = (min: number) => { const id = newId(); haptic('done'); put('activities', id, { type: 'walk', day: t, startedAt: Date.now() - min * 60_000, sec: min * 60, source: 'manual' }); toast(`${min}-minute walk logged`, { undo: remove.bind(null, 'activities', id) }); };
  const play = (x: DayTask) => { unlockSound(); if (x.kind === 'session' && x.session && p) { if (l) show(true); else startSession(p, x.session); } else setRun(x); };
  const Main = () => {
    if (!main) return null; const w = main.kind === 'session' || main.kind === 'follow'; const open = <Button key="see" to={`/train/workout/${main.ref}`}>See how it went</Button>;
    if (main.kind === 'session' && !main.done && p && main.session) return <SessionCard p={p} s={main.session} from={main.from!} day={day} />;
    const fp = main.kind === 'follow' && !main.done ? followById(main.ref!) : undefined; const r = main.kind === 'routine' ? routineById(main.ref!) : undefined; const moves = main.done && w ? ['standing-forward-fold'] : fp ? [...new Set(fp.moves)] : r ? r.steps.map((x) => x.ex) : [main.ex ?? 'cat-cow'];
    return <Card pad={false} className="overflow-hidden"><Hero hue={main.done ? 'fuel' : TONE[main.kind]} moves={moves} over={main.done ? `${dayName(day, t)}, done` : main.kind === 'routine' ? `${dayName(day, t)}, rest day` : dayName(day, t)} title={main.title} note={main.done ? (w ? 'That’s the big one ticked off.' : 'Nice and easy. That counts.') : `${main.note}${main.minutes ? `, about ${main.minutes} min` : ''}`} /><div className="grid gap-2 p-4 pt-3 sm:flex sm:flex-wrap sm:p-5 sm:pt-3">
      {main.done ? <>{main.kind !== 'routine' && main.ref && open}{now && <Button look="ghost" to="/train/quick">Do a bit more</Button>}</> : now ? <><Button look="main" size="lg" icon={Play} className="flex-1" onClick={() => play(main)}>Start, about {main.minutes} min</Button><Button size="lg" to={main.kind === 'routine' ? '/train/quick' : '/train/follow'}>{main.kind === 'routine' ? 'Train anyway' : 'Pick another'}</Button></> : null}</div></Card>;
  };
  const line = (x: DayTask) => {
    const Icon = ICON[x.kind]; const tone = TONE[x.kind]; const e = find(x.ex ?? ''); const water = x.kind === 'water' ? d.water.filter((w) => w.day === day).reduce((s, w) => s + w.ml, 0) : 0; const glass = f.u === 'metric' ? 250 : 237;
    const note = x.done && x.kind !== 'water' && x.kind !== 'protein' ? 'Done' : x.kind === 'water' ? `${f.water(water)} of ${f.water(g.water)}` : `${x.note}${x.minutes ? `, ${x.minutes} min` : ''}`;
    const act = x.done || !now ? null : x.kind === 'checkin' ? <Button size="sm" onClick={() => setCheck(true)}>Check in</Button> : x.kind === 'water' ? <Button size="sm" icon={Plus} aria-label={`Add ${f.water(glass)} of water`} onClick={() => { haptic(); toast(`${f.water(glass)} added`, { undo: addWater(glass, t) }); }}>{f.water(glass)}</Button> : x.kind === 'protein' ? <Button size="sm" icon={Plus} aria-label="Log food" to="/fuel/add">Food</Button> : x.kind === 'walk' ? <><Button size="sm" to="/train/record">Record</Button><IconButton icon={Check} look="soft" size={18} label={`Tick off: ${x.title}, ${x.minutes} minutes`} onClick={() => walked(x.minutes ?? 20)} /></> : x.kind === 'breathe' ? <IconButton icon={Play} look="soft" size={18} label={`Start: ${x.title}`} to={`/recover/breathe/${x.ref}`} /> : <IconButton icon={Play} look="soft" size={18} label={`Start: ${x.title}`} onClick={() => play(x)} />;
    return <li key={x.id} className="flex min-h-17 items-center gap-3 py-2"><span className="relative shrink-0">{e && x.kind !== 'walk' ? <Thumb e={e} size={48} /> : <span className={cx('grid size-12 place-items-center rounded-2xl', WASH[tone])}>{Icon && <Icon size={21} aria-hidden />}</span>}{x.done && <span className={cx('absolute -right-1 -bottom-1 grid size-5.5 place-items-center rounded-full text-black ring-3 ring-card', FILL[tone])}><Check size={13} strokeWidth={3.5} aria-hidden /></span>}</span><span className="min-w-0 flex-1"><span className={cx('block font-medium', x.done && 'text-ink2')}>{x.title}</span><span className="block text-[0.8125rem] text-ink2">{note}</span>{x.share !== undefined && !x.done && <span aria-hidden className="mt-1.5 block h-1 max-w-40 overflow-hidden rounded-full bg-well"><span className={cx('block h-full rounded-full', FILL[tone])} style={{ width: `${x.share * 100}%` }} /></span>}</span><span className="flex shrink-0 items-center gap-1.5">{act}</span></li>;
  };
  const r = run?.kind === 'routine' ? routineById(run.ref!) : undefined; const fp = run?.kind === 'follow' ? followById(run.ref!) : undefined;
  return <div className="grid gap-4">{Main()}
    <Card><Head title={now ? 'Also today' : dayName(day, t)} note={day > t ? 'What’s coming up' : now ? 'Pick what fits. Nothing here is compulsory.' : 'What you did'} action={day <= t ? <Ring size={48} width={5} hue="fuel" share={tasks.length ? n / tasks.length : 0} label={`${n} of ${tasks.length} done`}><span className="num text-xs font-semibold">{n}/{tasks.length}</span></Ring> : undefined} />
      <ul className="divide-y divide-line">{rest.map(line)}{now && photo && <li className="flex min-h-17 items-center gap-3 py-2"><span className={cx('grid size-12 place-items-center rounded-2xl', WASH.sun)}><Camera size={21} aria-hidden /></span><span className="min-w-0 flex-1"><span className="block font-medium">Progress photo</span><span className="block text-[0.8125rem] text-ink2">Only if you feel like it. It stays on this device.</span></span><Button size="sm" to="/progress/photos">Open</Button></li>}</ul>
      {link && <div className="mt-2 -mb-1"><More to="/plan">See the whole week</More></div>}</Card>
    <CheckinSheet open={check} onClose={() => setCheck(false)} day={t} />
    {r && <RunRoutine r={r} onClose={() => setRun(null)} />}{fp && <RunFollow plan={fp} onClose={() => setRun(null)} onDone={(id) => void go(`/train/workout/${id}?done=1`)} />}
  </div>;
}
export function MyPlan() {
  const t = useToday(); const [day, setDay] = useState(t); const p = useProgram(); const hs = useAll('habits').filter((h) => !h.archived).sort((a, b) => a.order - b.order);
  return <Page title="Your plan" sub={dateText(day, { weekday: 'long', day: 'numeric', month: 'long' })} back="/" action={p && <Button size="sm" to="/train/program">Programme</Button>}>
    <Card><WeekStrip day={t} sel={day} onPick={setDay} /></Card><DayPlan key={day} day={day} />
    {hs.length > 0 && day <= t && <Card><Head title="Habits" action={<More to="/habits" />} /><List>{hs.map((h) => <HabitRow key={h.id} h={h} day={day} />)}</List></Card>}
    {!p && <Card><Head title="Want a programme?" note="It picks your exercises for each day and builds up week by week." /><Button look="main" to="/train/program/new">Build my programme</Button></Card>}
  </Page>;
}
