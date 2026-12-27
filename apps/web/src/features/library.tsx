import { useMemo, useState } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { Ban, CirclePlay, Heart, Lightbulb, Plus, TriangleAlert, X } from 'lucide-react';
import { EQUIPMENT, EQUIPMENT_LABEL, formatDuration, GOAL_INFO, LEVEL_LABEL, levelFor, liftTrend, MUSCLES, MUSCLE_LABEL, needsLabel, newId, PATTERN_LABEL, performances, recordsOf, substitutes, type CustomExercise, type Exercise, type Muscle } from '@tensile/core';
import { Area, Button, Card, Chips, Empty, Field, Head, IconButton, Input, List, Note, Page, Pill, Row, Segmented, Select, Stat, Toggle } from '../ui/kit.tsx';
import { confirmThat, toast } from '../ui/sheet.tsx';
import { ChartCard, LineChart } from '../charts/charts.tsx';
import { BodyMap } from '../body/map.tsx';
import { Thumb } from '../figure/demo.tsx';
import { Lesson } from '../figure/lesson.tsx';
import { ExerciseLine, FilterBar, Grow, NO_FILTERS, useFiltered, type Filters } from './pickers.tsx';
import { dateText, dayName } from './bits.tsx';
import { addExercises, live, setText, show } from '../lib/live.ts';
import { put, remove, useAll, useOne, useProfile } from '../lib/store.ts';
import { find, plural, useFmt, useLibrary, useToday } from '../lib/use.ts';
import { Link } from 'react-router';

let kept: Filters = NO_FILTERS;
export function Library() {
  const [q] = useSearchParams(); const kind = q.get('kind'); const [f, setF] = useState<Filters>(() => (kind ? { ...NO_FILTERS, kinds: [kind as 'mobility'] } : kept)); const set = (x: Filters) => { kept = x; setF(x); }; const list = useFiltered(f);
  return <Page title="Exercises" back="/train" action={<IconButton icon={Plus} label="Add your own exercise" to="/train/exercise/new" />}><FilterBar f={f} set={set} /><p className="text-[0.8125rem] text-ink3" aria-live="polite">{plural(list.length, 'exercise')}</p>{list.length ? <Grow items={list}>{(e) => <Link key={e.id} to={`/train/exercise/${e.id}`} className="press flex items-center gap-3 py-2.5"><ExerciseLine e={e} /></Link>}</Grow> : <Empty title="Nothing matches" action={<Button onClick={() => set(NO_FILTERS)}>Clear filters</Button>}>Try fewer filters, or a muscle instead of a name.</Empty>}</Page>;
}
function Mine({ e }: { e: Exercise }) {
  const f = useFmt(); const t = useToday(); const ws = useAll('workouts'); const past = useMemo(() => performances(e.id, ws), [e.id, ws]); const r = useMemo(() => recordsOf(past, e.track), [past, e.track]); const trend = useMemo(() => liftTrend({ workouts: ws, find }, e.id), [ws, e.id]);
  if (!past.length) return <Empty title="No history yet">Log this once and your records and trend appear here.</Empty>;
  const pts = trend.filter((p) => p.max > 0).map((p) => ({ x: new Date(`${p.day}T12:00`).getTime(), y: p.max }));
  return <div className="grid gap-4"><Card><div className="grid grid-cols-2 gap-4 sm:grid-cols-3">{r.max && r.max.value > 0 && <Stat label="Estimated one-rep max" value={f.weight(r.max.value)} note={dateText(r.max.day)} />}{r.kg && r.kg.value > 0 && <Stat label="Heaviest" value={f.weight(r.kg.value)} note={`${r.kg.reps} reps, ${dateText(r.kg.day)}`} />}{r.reps && <Stat label="Most reps" value={r.reps.value} note={`${r.reps.kg ? `${f.weight(r.reps.kg)}, ` : ''}${dateText(r.reps.day)}`} />}{r.sec && <Stat label="Longest" value={formatDuration(r.sec.value)} note={dateText(r.sec.day)} />}{r.m && <Stat label="Furthest" value={f.distance(r.m.value)} note={dateText(r.m.day)} />}</div></Card>
    {pts.length > 1 && <ChartCard title="Estimated strength" note="Best set each session, as a one-rep max estimate" table={{ cols: ['Date', 'Estimated max', 'Best set'], rows: trend.map((p) => [dateText(p.day), f.weight(p.max), `${f.weight(p.kg)} × ${p.reps}`]).reverse() }}><LineChart label={`Estimated max for ${e.name} over time`} series={[{ name: e.name, hue: 'train', points: pts }]} fx={(x) => new Date(x).toLocaleDateString(undefined, { day: 'numeric', month: 'short' })} fy={(y) => String(Math.round(f.fromKg(y)))} /></ChartCard>}
    <Card><Head title="Every session" /><List>{past.slice(0, 30).map((p) => <Row key={p.workoutId} title={dayName(p.day, t)} note={p.sets.filter((s) => s.kind !== 'warmup').map((s) => setText(s, f)).join('   ')} to={`/train/workout/${p.workoutId}`} />)}</List></Card></div>;
}
export function ExercisePage() {
  const { id = '' } = useParams(); useLibrary(); const e = find(id); const pref = useOne('exercisePrefs', id); const p = useProfile(); const lib = useLibrary(); const [tab, setTab] = useState<'how' | 'mine'>('how'); const l = live.use(); const go = useNavigate();
  if (!e) return <Page title="Exercise" back="/train/library"><Empty title="That exercise isn’t here" action={<Button to="/train/library">See all exercises</Button>} /></Page>;
  const set = (d: object) => { const { id: _, ...rest } = pref ?? { id }; put('exercisePrefs', id, { ...rest, ...d }); }; const alt = substitutes(e, lib, { have: new Set(p.equipment), maxLevel: levelFor(p.experience), avoid: p.avoid }, 4); const level: Partial<Record<Muscle, number>> = Object.fromEntries([...e.secondary.map((m) => [m, 0.4]), ...e.primary.map((m) => [m, 1])]); const safer = e.safer.map(find).filter((x) => !!x);
  return (
    <Page title={e.name} back="/train/library" action={<IconButton icon={Heart} label={pref?.fav ? 'Remove from favourites' : 'Add to favourites'} className={pref?.fav ? 'text-habit-t [&>svg]:fill-current' : ''} onClick={() => set({ fav: !pref?.fav })} />}>
      <div className="flex flex-wrap gap-1.5"><Pill>{LEVEL_LABEL[e.level]}</Pill><Pill>{PATTERN_LABEL[e.pattern]}</Pill><Pill>{needsLabel(e.needs) || 'No equipment'}</Pill>{e.custom && <Pill tone="sun">Yours</Pill>}{pref?.hidden && <Pill icon={Ban}>Not suggested</Pill>}</div>
      <Segmented label="View" value={tab} onChange={setTab} options={[{ id: 'how', label: 'How to' }, { id: 'mine', label: 'My history' }]} />
      {tab === 'mine' ? <Mine e={e} /> : <>
        {!e.custom && <Lesson e={e} />}
        {l && <Button look="main" icon={Plus} onClick={() => { addExercises([e.id]); show(true); }}>Add to current workout</Button>}
        {e.steps.length > 0 && <Card><Head title={e.custom ? 'Your notes' : 'All the steps'} /><ol className="grid gap-3">{e.steps.map((x, i) => <li key={i} className="flex gap-3"><span className="num grid size-7 shrink-0 place-items-center rounded-full bg-well text-sm font-semibold">{i + 1}</span><span className="pt-0.5">{x}</span></li>)}</ol></Card>}
        <Card><Head title="Muscles worked" /><div className="grid items-center gap-4 sm:grid-cols-2"><BodyMap level={level} height={230} label={`Works ${e.primary.map((m) => MUSCLE_LABEL[m]).join(', ')}`} /><dl className="grid gap-3 text-sm"><div><dt className="text-ink2">Main</dt><dd className="font-medium">{e.primary.map((m) => MUSCLE_LABEL[m]).join(', ')}</dd></div>{e.secondary.length > 0 && <div><dt className="text-ink2">Also working</dt><dd className="font-medium">{e.secondary.map((m) => MUSCLE_LABEL[m]).join(', ')}</dd></div>}<div><dt className="text-ink2">Good for</dt><dd className="font-medium">{e.goals.map((g) => GOAL_INFO[g].label).join(', ')}</dd></div></dl></div></Card>
        {e.mistakes.length > 0 && <Card><Head title="Common mistakes" icon={TriangleAlert} /><ul className="grid gap-2">{e.mistakes.map((m) => <li key={m} className="flex gap-2.5"><X size={17} className="mt-0.5 text-crit-t" aria-hidden />{m}</li>)}</ul></Card>}
        {e.tips.length > 0 && <Card><Head title="Tips" icon={Lightbulb} /><ul className="grid list-disc gap-2 pl-5 marker:text-ink3">{e.tips.map((m) => <li key={m}>{m}</li>)}</ul></Card>}
        {(e.easier || safer.length > 0) && <Card><Head title="Make it easier" /><p>{e.easier}</p>{safer.length > 0 && <List className="mt-2">{safer.map((x) => <Row key={x.id} lead={<Thumb e={x} />} title={x.name} note="Gentler option" to={`/train/exercise/${x.id}`} />)}</List>}</Card>}
        {alt.length > 0 && <Card><Head title="Use instead" note="If the kit is busy or it doesn’t suit you" /><List>{alt.map((s) => <Row key={s.exercise.id} lead={<Thumb e={s.exercise} />} title={s.exercise.name} note={s.why} to={`/train/exercise/${s.exercise.id}`} />)}</List></Card>}
        <Card><List>{!e.custom && <Row icon={CirclePlay} title="Technique videos" note="Opens a YouTube search. Videos are made by other people." href={`https://www.youtube.com/results?search_query=${encodeURIComponent(`${e.name} technique`)}`} />}<Toggle title="Leave this out of suggestions" note="Plans and swaps will skip it" on={!!pref?.hidden} onChange={(hidden) => set({ hidden })} />{e.custom && <div className="py-3"><Button look="danger" onClick={async () => { if (await confirmThat({ title: `Delete ${e.name}?`, body: 'Workouts you’ve logged with it are kept.', yes: 'Delete', danger: true })) { toast('Exercise deleted', { undo: remove('customExercises', id) }); void go('/train/library', { replace: true }); } }}>Delete this exercise</Button></div>}</List></Card>
        {e.stress.length > 0 && !e.custom && <Note>Stop if you feel sharp pain. General technique advice can’t replace a coach or physio who can see you move.</Note>}
      </>}
    </Page>
  );
}
const KINDS: { id: string; label: string; track: CustomExercise['track'] }[] = [{ id: 'weight-reps', label: 'Weight and reps', track: 'weight-reps' }, { id: 'bodyweight', label: 'Body weight, with optional load', track: 'bodyweight' }, { id: 'reps', label: 'Reps only', track: 'reps' }, { id: 'time', label: 'Time', track: 'time' }, { id: 'weight-time', label: 'Weight and time', track: 'weight-time' }, { id: 'distance-time', label: 'Distance and time', track: 'distance-time' }];
export function NewExercise() {
  const [q] = useSearchParams(); const go = useNavigate(); const [x, setX] = useState<CustomExercise>({ name: q.get('name') ?? '', pattern: 'curl', track: 'weight-reps', needs: [], primary: [], secondary: [], unilateral: false }); const set = (d: Partial<CustomExercise>) => setX({ ...x, ...d });
  return <Page title="New exercise" back="/train/library"><Card className="grid gap-5"><Field label="Name">{(a) => <Input {...a} maxLength={80} value={x.name} onChange={(e) => set({ name: e.target.value })} />}</Field><Field label="How it’s logged">{(a) => <Select id={a.id} value={x.track} onChange={(v) => set({ track: v as CustomExercise['track'] })} options={KINDS} />}</Field><Field label="Kind of movement" note="Used for suggestions and recovery">{(a) => <Select id={a.id} value={x.pattern} onChange={(pattern) => set({ pattern })} options={Object.entries(PATTERN_LABEL).map(([id, label]) => ({ id, label }))} />}</Field><div><p className="mb-2 text-sm font-medium text-ink2">Main muscles</p><Chips label="Main muscles" value={x.primary} onChange={(primary) => set({ primary: primary.slice(0, 6) })} options={MUSCLES.map((id) => ({ id, label: MUSCLE_LABEL[id] }))} /></div><div><p className="mb-2 text-sm font-medium text-ink2">Equipment</p><Chips label="Equipment" value={x.needs} onChange={(needs) => set({ needs: needs.slice(0, 6) })} options={EQUIPMENT.map((id) => ({ id, label: EQUIPMENT_LABEL[id] }))} /></div><Toggle title="One side at a time" on={x.unilateral} onChange={(unilateral) => set({ unilateral })} /><Field label="Notes (optional)">{(a) => <Area {...a} maxLength={1000} value={x.note ?? ''} onChange={(e) => set({ note: e.target.value })} />}</Field><Button look="main" size="lg" disabled={!x.name.trim() || !x.primary.length} onClick={() => { const id = newId(); put('customExercises', id, { ...x, name: x.name.trim() }); void go(`/train/exercise/${id}`, { replace: true }); }}>Save exercise</Button></Card></Page>;
}
