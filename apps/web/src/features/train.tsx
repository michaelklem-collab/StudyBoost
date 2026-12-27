import { useState } from 'react';
import { BookOpen, CalendarDays, Dumbbell, FileUp, Footprints, LayoutTemplate, Play, Plus, Route, Shuffle, Timer, ScanEye } from 'lucide-react';
import { ACTIVITY_LABEL, formatMinutes, MUSCLE_GROUPS, MUSCLE_GROUP_IDS, next5k, READY, WEEKDAYS_SHORT, weekdayIndex, workoutSeconds, workoutSets, workoutVolume, type Day } from '@tensile/core';
import { Button, Card, cx, Empty, Head, List, More, Page, Row, WASH } from '../ui/kit.tsx';
import { RowBars } from '../charts/charts.tsx';
import { dateText, dayName, Hero, SessionCard, useRecovery, WeekStrip } from './bits.tsx';
import { FollowRow } from './posters.tsx';
import { Thumb } from '../figure/demo.tsx';
import { dayPlan } from '../lib/plan.ts';
import { live, show, start } from '../lib/live.ts';
import { useAll } from '../lib/store.ts';
import { find, plural, useData, useFmt, useProgram, useToday, type Fmt } from '../lib/use.ts';
import type { Stored } from '@tensile/core';

export const WorkoutLine = ({ w, f, today }: { w: Stored<'workouts'>; f: Fmt; today: Day }) => { const v = workoutVolume(w, find); return <Row lead={<Thumb e={find(w.exercises[0]?.ex ?? '')} size={48} />} title={w.name} note={`${dayName(w.day, today)}, ${formatMinutes(Math.max(1, Math.round(workoutSeconds(w) / 60)))}, ${plural(workoutSets(w), 'set')}${v ? `, ${f.volume(v)}` : ''}`} to={`/train/workout/${w.id}`} />; };
export const ActivityLine = ({ a, f, today }: { a: Stored<'activities'>; f: Fmt; today: Day }) => <Row icon={a.line ? Route : Footprints} tone="train" title={a.name || ACTIVITY_LABEL[a.type]} note={`${dayName(a.day, today)}, ${formatMinutes(Math.max(1, Math.round((a.movingSec ?? a.sec) / 60)))}${a.m ? `, ${f.distance(a.m)}` : ''}`} to={`/train/activity/${a.id}`} />;

export function Train() {
  const t = useToday(); const [day, setDay] = useState(t); const p = useProgram(); const d = useData(); const f = useFmt(); const l = live.use(); const rec = useRecovery(); const temps = useAll('templates'); const run5k = next5k(d.activities);
  const plan = dayPlan(day, p); const open = plan.items.filter((i) => !i.done); const did = !!(plan.items.length || plan.other.length || plan.activities.length); const recent = [...d.workouts.filter((w) => w.endedAt).map((w) => ({ at: w.startedAt, el: <WorkoutLine key={w.id} w={w} f={f} today={t} /> })), ...d.activities.map((a) => ({ at: a.startedAt, el: <ActivityLine key={a.id} a={a} f={f} today={t} /> }))].sort((a, b) => b.at - a.at).slice(0, 4);
  return (
    <Page title="Train" wide action={<Button size="sm" icon={BookOpen} to="/train/library">Exercises</Button>}>
      <Card><WeekStrip day={t} sel={day} onPick={setDay} /></Card>
      <div className="grid items-start gap-4 lg:grid-cols-2 [&>*]:min-w-0">
        <div className="grid min-w-0 gap-5">
          {p && open[0] ? <SessionCard key={day} p={p} s={open[0].session} from={open[0].from} day={day} /> : <Card pad={false} className="overflow-hidden"><Hero hue={did ? 'fuel' : p ? 'recover' : 'train'} moves={did ? ['standing-forward-fold'] : p ? ['cat-cow', 'worlds-greatest-stretch'] : ['back-squat', 'push-up', 'kettlebell-swing']} title={did ? 'Done' : p ? 'Rest day' : 'No programme yet'} note={did ? `${dayName(day, t)}’s training is logged.` : p ? `Nothing planned for ${WEEKDAYS_SHORT[weekdayIndex(day)]} ${dateText(day)}.` : 'A programme picks your exercises and builds up week by week.'} /><div className="px-4 pb-4 empty:hidden sm:px-5">{!p && <Button look="main" to="/train/program/new">Build my programme</Button>}{did && <List>{plan.items.flatMap((i) => (i.done ? [<WorkoutLine key={i.done.id} w={i.done} f={f} today={t} />] : []))}{plan.other.map((w) => <WorkoutLine key={w.id} w={w} f={f} today={t} />)}{plan.activities.map((a) => <ActivityLine key={a.id} a={a} f={f} today={t} />)}</List>}</div></Card>}
          <div className="grid grid-cols-4 gap-2">{([[l ? 'Return' : 'Log sets', Plus, () => (l ? show(true) : start({ name: 'Workout', slots: [] })), 'train'], ['Build one', Shuffle, '/train/quick', 'sun'], ['Run, walk', Route, '/train/record', 'fuel'], ['Timer', Timer, '/train/timer', 'water']] as const).map(([label, Icon, to, tone]) => { const body = <span className="flex flex-col items-center gap-2 py-3"><span className={cx('grid size-11 place-items-center rounded-2xl', WASH[tone])}><Icon size={22} aria-hidden /></span><span className="text-[0.8125rem]">{label}</span></span>; return typeof to === 'string' ? <Button key={label} to={to} look="line" className="rounded-3xl! px-0! face">{body}</Button> : <Button key={label} onClick={to} look="line" className="rounded-3xl! px-0! face">{body}</Button>; })}</div>
          <section><div className="mb-3 flex items-end justify-between"><div><h2>Follow along</h2><p className="text-[0.8125rem] text-ink2">Press start and move with the figure</p></div><More to="/train/follow">See all</More></div><FollowRow /></section>
          <Card><Row icon={Footprints} tone="fuel" title="Running" note={run5k.did.size ? (run5k.next ? `First 5K: week ${run5k.next.week}, run ${run5k.next.nth} is next` : 'Guided runs, bests and routes') : 'A first 5K plan, guided runs, bests and routes'} to="/train/running" /><Row icon={ScanEye} tone="train" title="Camera counter" note="Prop up your phone and it counts your reps aloud" to="/train/camera" /></Card>
          {p && <Card><Row icon={CalendarDays} tone="train" title={p.name} note="See every session, phase and the reasons behind it" to="/train/program" /></Card>}
          <Card><Head title="My workouts" action={<Button size="sm" icon={Plus} to="/train/template/new">New</Button>} />{temps.length ? <List>{temps.map((x) => <Row key={x.id} lead={<Thumb e={find(x.slots[0]?.ex ?? '')} size={48} />} title={x.name} note={x.slots.map((s) => find(s.ex)?.name).slice(0, 3).join(', ')} to={`/train/template/${x.id}`} end={<Button size="sm" icon={Play} aria-label={`Start ${x.name}`} onClick={(e) => { e.preventDefault(); if (l) show(true); else start({ name: x.name, slots: x.slots, templateId: x.id }); }}>Start</Button>} />)}</List> : <Empty icon={LayoutTemplate} title="Save workouts you repeat">Build one here, or save any finished workout as a template.</Empty>}</Card>
        </div>
        <div className="grid min-w-0 gap-4">
          <Card><Head title="Muscle recovery" note="Estimated from your training, sleep and soreness" action={<More to="/recover">Details</More>} /><RowBars hue="recover" max={100} text={(n) => `${Math.round(n)}%`} rows={MUSCLE_GROUP_IDS.map((g) => ({ id: g, label: MUSCLE_GROUPS[g].label, value: rec.groups[g], dim: rec.groups[g] < READY }))} /></Card>
          <Card><Head title="Recent" action={<More to="/train/history">History</More>} />{recent.length ? <List>{recent.map((r) => r.el)}</List> : <Empty icon={Dumbbell} title="Your sessions will show up here" action={<Button icon={FileUp} to="/you/integrations">Import from another app</Button>}>Used Strong, Hevy, Strava or Garmin? Bring your history with you.</Empty>}</Card>
        </div>
      </div>
    </Page>
  );
}
