import { useEffect, useMemo, useState } from 'react';
import { useNavigate, useParams } from 'react-router';
import { ArrowDown, ArrowUp, Pencil, Play, Plus, Trash2, X } from 'lucide-react';
import { beatSeconds, FOLLOW, FOLLOW_FOCUS, followById, followWorkout, gentler, newId, ownPlan, paced, timeline, workoutSets, type FollowFocus, type FollowPlan, type FollowRecord, type Pace } from '@tensile/core';
import { Button, Card, Chip, Empty, Field, glow, Head, IconButton, Input, List, Note, Page, Row, Segmented, Stepper, Toggle } from '../ui/kit.tsx';
import { toast } from '../ui/sheet.tsx';
import { Demo, Thumb } from '../figure/demo.tsx';
import { ExercisePicker } from './pickers.tsx';
import { FOCUS_HUE, FollowTile, minutes } from './posters.tsx';
import { Player, type Turn } from './player.tsx';
import { chime, haptic, unlockSound } from '../lib/device.ts';
import { autoShare } from '../lib/social.ts';
import { all, one, put, remove, setSettings, useAll, useOne, useProfile, useSettings } from '../lib/store.ts';
import { find, library, plural, today } from '../lib/use.ts';

const planOf = (id: string): FollowPlan | undefined => { const own = one('follows', id); return own ? ownPlan(own) : followById(id); };
export function Follow() {
  const own = useAll('follows'); const [f, setF] = useState<FollowFocus | null>(null); const [quiet, setQuiet] = useState(false); const [short, setShort] = useState(false); const [kit, setKit] = useState(false);
  const list = FOLLOW.filter((p) => (!f || p.focus === f) && (!quiet || p.quiet) && (!short || beatSeconds(timeline(p, find)) <= 930) && (!kit || !p.kit));
  return <Page title="Follow along" sub="Press start and move with the figure" back="/train" wide action={<Button size="sm" icon={Plus} to="/train/follow/edit/new">Make one</Button>}>
    <div role="group" aria-label="Filter" className="no-bar bleed flex gap-2 overflow-x-auto py-0.5">{(Object.keys(FOLLOW_FOCUS) as FollowFocus[]).map((x) => <Chip key={x} on={f === x} onClick={() => setF(f === x ? null : x)}>{FOLLOW_FOCUS[x]}</Chip>)}<Chip on={short} onClick={() => setShort(!short)}>15 min or less</Chip><Chip on={quiet} onClick={() => setQuiet(!quiet)}>No jumping</Chip><Chip on={kit} onClick={() => setKit(!kit)}>No equipment</Chip></div>
    {own.length > 0 && !f && <section className="grid gap-3"><h2>Yours</h2><div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4 xl:grid-cols-5">{own.map((x) => <FollowTile key={x.id} p={ownPlan(x)} own />)}</div></section>}
    {list.length ? <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4 xl:grid-cols-5">{list.map((p) => <FollowTile key={p.id} p={p} />)}</div> : <Empty title="Nothing matches all of that" action={<Button onClick={() => { setF(null); setQuiet(false); setShort(false); setKit(false); }}>Clear filters</Button>} />}
  </Page>;
}
export function FollowPage() {
  const { id = '' } = useParams(); const own = useOne('follows', id); const p = useProfile(); const { voice } = useSettings(); const [pace, setPace] = useState<Pace>('normal'); const [rounds, setRounds] = useState<number>(); const [warm, setWarm] = useState(true); const [cool, setCool] = useState(true); const [ease, setEase] = useState(true); const [on, setOn] = useState(false); const [peek, setPeek] = useState(0); const go = useNavigate();
  const plan = useMemo(() => planOf(id), [id, own]); // eslint-disable-line react-hooks/exhaustive-deps
  const swaps = useMemo(() => (plan && ease ? gentler([...plan.warm.map((x) => x.ex), ...plan.moves], find, library(), p.avoid, plan.kit) : new Map<string, string>()), [plan, ease, p.avoid]);
  const beats = useMemo(() => (plan ? timeline(plan, find, { pace, warm, cool, ...(rounds ? { rounds } : {}), swap: (x) => swaps.get(x) ?? x }) : []), [plan, pace, warm, cool, rounds, swaps]); const moves = plan ? plan.moves.map((x) => swaps.get(x) ?? x) : [];
  useEffect(() => { if (on) return undefined; const t = setInterval(() => setPeek((n) => n + 1), 5200); return () => clearInterval(t); }, [on]);
  if (!plan) return <Page title="Follow along" back="/train/follow"><Empty title="That session isn’t here" action={<Button to="/train/follow">See all sessions</Button>} /></Page>;
  const finish = (done: Turn[], startedAt: number) => { const w = followWorkout(plan.name, own ? 'own' : plan.focus, done, find, { day: today(), startedAt, endedAt: Date.now(), newId }); const key = newId(); put('workouts', key, w); chime('win'); haptic('big'); void autoShare({ type: 'workout', name: w.name, minutes: Math.min(1000, Math.round((w.endedAt! - w.startedAt) / 60_000)), sets: workoutSets(w), exercises: [] }); void go(`/train/workout/${key}?done=1`); };
  const e = find(moves[peek % moves.length]!); const w = paced(plan, pace); const loads = ease ? swaps.size : 0;
  return <Page title={plan.name} back="/train/follow" sub={plan.blurb || undefined} action={own && <><IconButton icon={Pencil} label="Edit" to={`/train/follow/edit/${id}`} /></>}>
    <Card pad={false} className="overflow-hidden"><div className="relative h-[min(21rem,44dvh)]" style={glow(FOCUS_HUE[plan.focus])}>{e && !on && <Demo e={e} plain className="h-full" />}<p key={e?.id} className="cue absolute top-4 left-5 max-w-40 text-lg leading-tight font-bold" aria-hidden>{e?.name}</p></div><dl className="grid grid-cols-3 divide-x divide-line text-center">{([['Minutes', minutes(beats)], ['Moves', new Set(moves).size], ['Rounds', rounds ?? plan.rounds]] as const).map(([l, v]) => <div key={l} className="flex flex-col-reverse py-3.5"><dt className="mt-1 text-[0.8125rem] text-ink2">{l}</dt><dd className="big text-3xl">{v}</dd></div>)}</dl></Card>
    <div className="sticky top-[max(0.75rem,var(--sat))] z-10"><Button look="main" size="lg" icon={Play} wide className="shadow-lift" onClick={() => { unlockSound(); setOn(true); }}>Start</Button></div>
    <Card className="grid gap-4"><div><p className="mb-2 font-medium">Pace</p><Segmented label="Pace" value={pace} onChange={setPace} options={[{ id: 'easy', label: 'Gentle' }, { id: 'normal', label: 'Normal' }, { id: 'push', label: 'Push' }]} /><p className="mt-2 text-[0.8125rem] text-ink2">{w.work} seconds of work, {w.rest} seconds between moves.</p></div><div className="flex items-center justify-between"><span className="font-medium">Rounds</span><Stepper label="Rounds" min={1} max={8} value={rounds ?? plan.rounds} onChange={setRounds} /></div>
      <List>{plan.warm.length > 0 && <Toggle title="Warm-up" on={warm} onChange={setWarm} />}{plan.cool.length > 0 && <Toggle title="Cool-down" on={cool} onChange={setCool} />}<Toggle title="Voice" note="Says what’s next and counts you through" on={voice} onChange={(v) => setSettings({ voice: v })} />{(loads > 0 || !ease) && p.avoid.length > 0 && <Toggle title="Use gentler moves" note={`For your ${p.avoid.join(', ').replaceAll('-', ' ')}`} on={ease} onChange={setEase} />}</List></Card>
    <Card><Head title={(rounds ?? plan.rounds) > 1 ? 'Each round' : 'The moves'} note="Tap one to see how it’s done" /><List>{plan.moves.map((x, i) => { const y = swaps.get(x) ?? x; const m = find(y); return <Row key={`${x}${i}`} lead={<Thumb e={m} size={60} />} title={m?.name ?? x} note={y !== x ? `Instead of ${find(x)?.name.toLowerCase()}` : `${w.work} seconds${m?.unilateral ? ', half each side' : ''}`} to={`/train/exercise/${y}`} />; })}</List></Card>
    {plan.kit && !p.equipment.includes('dumbbell') && <Note>This one needs a pair of dumbbells. Filled water bottles work for the lighter moves.</Note>}
    <Note>Stop if something hurts or you feel dizzy. Resting longer is always fine: pause whenever you need to.</Note>
    {on && <Player title={plan.name} beats={beats} counts={(d) => d.some((x) => x.kind === 'work')} onEnd={finish} onClose={() => setOn(false)} />}
  </Page>;
}

export function FollowEdit() {
  const { id = 'new' } = useParams(); const saved = useOne('follows', id); const go = useNavigate(); const [add, setAdd] = useState(false);
  const [x, setX] = useState<FollowRecord>(() => { const s = one('follows', id); if (!s) return { name: '', work: 40, rest: 20, pause: 60, rounds: 3, moves: [], warm: true, cool: true }; const { id: _, ...d } = s; return d; }); const set = (d: Partial<FollowRecord>) => setX({ ...x, ...d }); const swap = (i: number, by: number) => { const l = [...x.moves]; [l[i], l[i + by]] = [l[i + by]!, l[i]!]; set({ moves: l }); };
  const mins = x.moves.length ? minutes(timeline(ownPlan({ ...x, id: 'x' }), find)) : 0;
  return <Page title={saved ? 'Edit session' : 'New follow-along'} back="/train/follow" action={saved && <IconButton icon={Trash2} label="Delete" onClick={() => { toast('Session deleted', { undo: remove('follows', id) }); void go('/train/follow', { replace: true }); }} />}>
    <Field label="Name">{(a) => <Input {...a} value={x.name} maxLength={100} placeholder="My morning ten" onChange={(e) => set({ name: e.target.value })} />}</Field>
    <Card><Head title="Moves" note={x.moves.length ? `${plural(x.moves.length, 'move')}, about ${mins} min in all` : 'Three to eight works well'} action={<Button size="sm" icon={Plus} onClick={() => setAdd(true)}>Add</Button>} />{x.moves.length ? <List>{x.moves.map((m, i) => <div key={`${m}${i}`} className="flex items-center gap-3 py-2"><Thumb e={find(m)} size={56} /><span className="min-w-0 flex-1 font-medium">{find(m)?.name ?? m}</span><IconButton icon={ArrowUp} size={17} label="Move up" disabled={!i} onClick={() => swap(i, -1)} /><IconButton icon={ArrowDown} size={17} label="Move down" disabled={i === x.moves.length - 1} onClick={() => swap(i, 1)} /><IconButton icon={X} size={17} label={`Remove ${find(m)?.name}`} onClick={() => set({ moves: x.moves.filter((_, j) => j !== i) })} /></div>)}</List> : <Empty title="Choose your moves" action={<Button look="main" icon={Plus} onClick={() => setAdd(true)}>Add moves</Button>} />}</Card>
    <Card className="grid gap-3">{([['work', 'Work', 10, 180], ['rest', 'Rest between moves', 0, 120], ['pause', 'Rest between rounds', 0, 180]] as const).map(([k, l, lo, hi]) => <div key={k} className="flex items-center justify-between"><span>{l}</span><Stepper label={l} min={lo} max={hi} step={5} value={x[k]} onChange={(v) => set({ [k]: v })} show={(v) => `${v} s`} /></div>)}<div className="flex items-center justify-between"><span>Rounds</span><Stepper label="Rounds" min={1} max={12} value={x.rounds} onChange={(rounds) => set({ rounds })} /></div><List><Toggle title="Start with a warm-up" on={x.warm} onChange={(warm) => set({ warm })} /><Toggle title="End with a cool-down" on={x.cool} onChange={(cool) => set({ cool })} /></List></Card>
    <Button look="main" size="lg" disabled={!x.moves.length} onClick={() => { const key = saved ? id : newId(); put('follows', key, { ...x, name: x.name.trim() || `My session${all('follows').length ? ` ${all('follows').length + 1}` : ''}` }); void go(`/train/follow/${key}`, { replace: true }); }}>Save</Button>
    <ExercisePicker open={add} onClose={() => setAdd(false)} title="Add moves" onPick={(ids) => set({ moves: [...x.moves, ...ids].slice(0, 20) })} />
  </Page>;
}
