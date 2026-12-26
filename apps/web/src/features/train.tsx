import { useState } from 'react';
import { BookOpen, CalendarDays, Dumbbell, FileUp, Footprints, LayoutTemplate, Play, Plus, Route, Shuffle } from 'lucide-react';
import { ACTIVITY_LABEL, formatMinutes, MUSCLE_GROUPS, MUSCLE_GROUP_IDS, READY, WEEKDAYS_SHORT, weekdayIndex, workoutSeconds, workoutSets, workoutVolume, type Day } from '@tensile/core';
import { Button, Card, Empty, Head, List, More, Page, Row } from '../ui/kit.tsx';
import { RowBars } from '../charts/charts.tsx';
import { dateText, dayName, SessionCard, useRecovery, WeekStrip } from './bits.tsx';
import { Thumb } from '../figure/demo.tsx';
import { dayPlan } from '../lib/plan.ts';
import { live, show, start } from '../lib/live.ts';
import { useAll } from '../lib/store.ts';
import { find, plural, useData, useFmt, useProgram, useToday, type Fmt } from '../lib/use.ts';
import type { Stored } from '@tensile/core';

export const WorkoutLine = ({ w, f, today }: { w: Stored<'workouts'>; f: Fmt; today: Day }) => { const v = workoutVolume(w, find); return <Row lead={<Thumb e={find(w.exercises[0]?.ex ?? '')} size={48} />} title={w.name} note={`${dayName(w.day, today)}, ${formatMinutes(Math.max(1, Math.round(workoutSeconds(w) / 60)))}, ${plural(workoutSets(w), 'set')}${v ? `, ${f.volume(v)}` : ''}`} to={`/train/workout/${w.id}`} />; };
export const ActivityLine = ({ a, f, today }: { a: Stored<'activities'>; f: Fmt; today: Day }) => <Row icon={a.line ? Route : Footprints} tone="train" title={a.name || ACTIVITY_LABEL[a.type]} note={`${dayName(a.day, today)}, ${formatMinutes(Math.max(1, Math.round((a.movingSec ?? a.sec) / 60)))}${a.m ? `, ${f.distance(a.m)}` : ''}`} to={`/train/activity/${a.id}`} />;

export function Train() {
  const t = useToday(); const [day, setDay] = useState(t); const p = useProgram(); const d = useData(); const f = useFmt(); const l = live.use(); const rec = useRecovery(); const temps = useAll('templates');
  const plan = dayPlan(day, p); const open = plan.items.filter((i) => !i.done); const recent = [...d.workouts.filter((w) => w.endedAt).map((w) => ({ at: w.startedAt, el: <WorkoutLine key={w.id} w={w} f={f} today={t} /> })), ...d.activities.map((a) => ({ at: a.startedAt, el: <ActivityLine key={a.id} a={a} f={f} today={t} /> }))].sort((a, b) => b.at - a.at).slice(0, 4);
  return (
    <Page title="Train" wide action={<Button size="sm" icon={BookOpen} to="/train/library">Exercises</Button>}>
      <Card><WeekStrip day={t} sel={day} onPick={setDay} /></Card>
      <div className="grid items-start gap-4 lg:grid-cols-2 [&>*]:min-w-0">
        <div className="grid min-w-0 gap-4">
          {p && open[0] ? <SessionCard key={day} p={p} s={open[0].session} from={open[0].from} day={day} /> : <Card><h2 className="text-xl">{plan.items.length || plan.other.length || plan.activities.length ? 'Done' : p ? 'Rest day' : 'No programme yet'}</h2><p className="mt-1.5 text-sm text-ink2">{plan.items.length || plan.other.length || plan.activities.length ? `${dayName(day, t)}’s training is logged.` : p ? `Nothing planned for ${WEEKDAYS_SHORT[weekdayIndex(day)]} ${dateText(day)}.` : 'A programme picks your exercises, builds weights week by week and plans lighter weeks.'}</p>{!p && <Button look="main" className="mt-4" to="/train/program/new">Build my programme</Button>}<List className="mt-2">{plan.items.flatMap((i) => (i.done ? [<WorkoutLine key={i.done.id} w={i.done} f={f} today={t} />] : []))}{plan.other.map((w) => <WorkoutLine key={w.id} w={w} f={f} today={t} />)}{plan.activities.map((a) => <ActivityLine key={a.id} a={a} f={f} today={t} />)}</List></Card>}
          <div className="grid grid-cols-3 gap-2.5">{([[l ? 'Return' : 'Empty workout', Plus, () => (l ? show(true) : start({ name: 'Workout', slots: [] }))], ['For today', Shuffle, '/train/quick'], ['Run or walk', Route, '/train/record']] as const).map(([label, Icon, to]) => { const body = <span className="flex flex-col items-center gap-2 py-1.5"><Icon size={22} aria-hidden /><span className="text-[0.8125rem]">{label}</span></span>; return typeof to === 'string' ? <Button key={label} to={to} look="line" className="rounded-2xl! px-1">{body}</Button> : <Button key={label} onClick={to} look="line" className="rounded-2xl! px-1">{body}</Button>; })}</div>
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
