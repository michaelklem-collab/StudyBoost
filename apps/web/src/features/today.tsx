import { useMemo, useState, type ReactNode } from 'react';
import { ArrowDown, ArrowUp, Bell, Clapperboard, CloudOff, Eye, EyeOff, Lightbulb, Plus, SlidersHorizontal, Sparkles, X } from 'lucide-react';
import { Link } from 'react-router';
import { addDays, formatMinutes, fromDay, goalProgress, patterns, plateBalance, quietGroups, recap, recentPrs, startOfMonth, MUSCLE_GROUPS, STARTERS, totals } from '@tensile/core';
import { cues } from '@tensile/core/motion/teach.ts';
import { Button, Card, Empty, Head, IconButton, List, Meter, More, Note, Page, Row, type Tone } from '../ui/kit.tsx';
import { Avatar } from '../ui/avatar.tsx';
import { Sheet } from '../ui/sheet.tsx';
import { Ring } from '../charts/charts.tsx';
import { CheckinSheet, dateText, HabitRow, ReadyWhy, useReadiness, Water, WeekStrip } from './bits.tsx';
import { DayPlan } from './day.tsx';
import { FollowRow } from './posters.tsx';
import { Thumb } from '../figure/demo.tsx';
import { mealNow } from '../lib/plan.ts';
import { dropSample, hasSample, setSettings, useAll, useOne, useProfile, useSettings } from '../lib/store.ts';
import { session, syncState } from '../lib/session.ts';
import { SERVER } from '../lib/where.ts';
import { useData, useFmt, useLibrary, useMedia, useTargets, useToday } from '../lib/use.ts';

function Ready() {
  const t = useToday(); const r = useReadiness(); const c = useOne('checkins', t); const [open, set] = useState(false);
  return (
    <Card>
      <div className="flex items-center gap-5"><Ring share={r.score === null ? null : r.score / 100} label={r.score === null ? 'Readiness: not enough logged yet' : `Readiness ${r.score} out of 100`}><div className="big text-[2.6rem]">{r.score ?? '–'}</div><div className="mt-1 text-xs text-ink2">Readiness</div></Ring>
        <div className="min-w-0 flex-1"><h2 className="text-xl">{r.score === null ? 'How are you today?' : r.label}</h2><p className="mt-1.5 text-sm text-ink2">{r.score === null ? 'A 15-second check-in helps match training to how you feel.' : r.advice}</p>{!c && <Button look={r.score === null ? 'main' : 'soft'} size="sm" className="mt-3" onClick={() => set(true)}>Check in</Button>}</div></div>
      {r.score !== null && <div className="mt-4"><ReadyWhy /></div>}
      <CheckinSheet open={open} onClose={() => set(false)} day={t} />
    </Card>
  );
}
const Plan = () => <DayPlan day={useToday()} link />;
function Fuel() {
  const t = useToday(); const logs = useAll('foodLogs').filter((l) => l.day === t); const g = useTargets(); const s = useSettings(); const n = totals(logs); const b = plateBalance(logs, g);
  return (
    <Card><Head title="Food" note={logs.length ? `${b.parts.filter((p) => p.done).length} of ${b.parts.length} balance goals so far` : 'Nothing logged yet today'} action={<Button size="sm" icon={Plus} to={`/fuel/add?meal=${mealNow()}`}>Log food</Button>} />
      <div className="grid gap-3.5">{([['Protein', n.protein ?? 0, g.protein, ' g'], ['Fibre', n.fiber ?? 0, g.fiber, ' g'], ...(s.showCalories && g.kcal ? [['Energy', n.kcal ?? 0, g.kcal, ' kcal']] : [])] as [string, number, number, string][]).map(([l, a, m, u]) => <div key={l}><div className="mb-1.5 flex justify-between text-sm"><span>{l}</span><span className="num text-ink2">{Math.round(a)} of {Math.round(m)}{u}</span></div><Meter tone="fuel" label={l} value={a} max={m} thin /></div>)}<Water day={t} /></div>
    </Card>
  );
}
function Habits() {
  const t = useToday(); const hs = useAll('habits').filter((h) => !h.archived).sort((a, b) => a.order - b.order);
  return <Card><Head title="Habits" action={<More to="/habits" />} />{hs.length ? <List>{hs.slice(0, 5).map((h) => <HabitRow key={h.id} h={h} day={t} />)}</List> : <Empty title="Start with one small habit" action={<Button to="/habits">Choose a habit</Button>}>Tiny and regular beats big and rare.</Empty>}</Card>;
}
function Week() { const t = useToday(); return <Card><Head title="This week" action={<More to="/train/history">Calendar</More>} /><WeekStrip day={t} /></Card>; }
function Goal() {
  const d = useData(); const t = useToday(); const f = useFmt(); const gs = d.goals.filter((g) => g.status === 'active');
  if (!gs.length) return null;
  return <Card><Head title="Goals" action={<More to="/goals" />} /><div className="grid gap-4">{gs.slice(0, 2).map((g) => { const p = goalProgress(g, d, t, f); return <div key={g.id}><div className="flex items-baseline justify-between gap-3"><span className="font-medium">{g.title}</span><span className="num text-sm text-ink2">{Math.round(p.share * 100)}%</span></div><div className="my-2"><Meter tone="sun" label={g.title} value={p.share * 100} max={100} thin /></div><p className="text-[0.8125rem] text-ink2">{p.text}</p></div>; })}</div></Card>;
}
function Insight() {
  const d = useData(); const t = useToday(); const f = useFmt();
  const list = useMemo(() => { const out: { title: string; note: string }[] = patterns(d, t).slice(0, 2).map((x) => ({ title: x.title, note: x.detail })); const pr = recentPrs(d, addDays(t, -7)).at(-1); if (pr) out.unshift({ title: `New best: ${pr.name}`, note: `${pr.set.kg ? `${f.weight(pr.set.kg)} × ` : ''}${pr.set.reps ?? formatMinutes((pr.set.sec ?? 0) / 60)} on ${dateText(pr.day)}` }); const q = quietGroups(d, t); if (q[0]) out.push({ title: `${MUSCLE_GROUPS[q[0]].label} could use some attention`, note: 'It hasn’t had much direct work in the last two weeks.' }); return out.slice(0, 3); }, [d, t, f]);
  if (!list.length) return null;
  return <Card><Head title="Worth knowing" action={<More to="/progress/report">Weekly report</More>} /><List>{list.map((x) => <Row key={x.title} icon={Lightbulb} tone="sun" title={x.title} note={x.note} />)}</List></Card>;
}
function Along() { return <section><div className="mb-3 flex items-center justify-between"><h2>Follow along</h2><More to="/train/follow">See all</More></div><FollowRow /></section>; }
/** One exercise a day to get to know, from what this person can do with what they have. */
function Move() {
  const p = useProfile(); const t = useToday(); const lib = useLibrary(); const top = { beginner: 1, intermediate: 2, advanced: 3 }[p.experience];
  const e = useMemo(() => { const have = new Set(p.equipment); const l = lib.filter((x) => !x.custom && x.level <= top && x.steps.length > 1 && x.needs.every((n) => [n].flat().some((k) => have.has(k))) && !x.stress.some((j) => p.avoid.includes(j)) && cues(x.clip).length); let h = 11; for (const c of t) h = (h * 33 + c.charCodeAt(0)) >>> 0; return l[h % Math.max(1, l.length)]; }, [lib, p.equipment, p.avoid, top, t]);
  return e ? <Card><Row lead={<Thumb e={e} size={92} className="rounded-2xl!" />} title={<><span className="block text-[0.8125rem] font-normal text-ink2">Move of the day</span><span className="text-lg font-semibold">{e.name}</span></>} note={cues(e.clip)[0]!.text} to={`/train/exercise/${e.id}`} /></Card> : null;
}
function Coach() { return <Card><Head title="Ask your coach" /><div className="flex flex-wrap gap-2">{STARTERS.general!.slice(0, 3).map((q) => <Button key={q} size="sm" look="line" className="whitespace-normal text-left" to={`/coach?ask=${encodeURIComponent(q)}`}>{q}</Button>)}</div></Card>; }

const CARDS: Record<string, { name: string; tone?: Tone; el: () => ReactNode }> = { session: { name: 'Today’s plan', el: () => <Plan /> }, ready: { name: 'Readiness', el: () => <Ready /> }, along: { name: 'Follow along', el: () => <Along /> }, fuel: { name: 'Food and water', el: () => <Fuel /> }, week: { name: 'This week', el: () => <Week /> }, habits: { name: 'Habits', el: () => <Habits /> }, move: { name: 'Move of the day', el: () => <Move /> }, goals: { name: 'Goals', el: () => <Goal /> }, insight: { name: 'Worth knowing', el: () => <Insight /> }, coach: { name: 'Coach', el: () => <Coach /> } };
export function Today() {
  const s = useSettings(); const p = useProfile(); const t = useToday(); const wide = useMedia('(min-width: 64rem)'); const [edit, setEdit] = useState(false); const sync = syncState.use(); useAll('workouts');
  const order = [...s.cards.filter((c) => CARDS[c]), ...Object.keys(CARDS).filter((c) => !s.cards.includes(c))]; const shown = order.filter((c) => !s.hiddenCards.includes(c)); const hour = new Date().getHours();
  const move = (i: number, by: number) => { const o = [...order]; [o[i], o[i + by]] = [o[i + by]!, o[i]!]; setSettings({ cards: o }); };
  const cols = wide ? [shown.filter((_, i) => i % 2 === 0), shown.filter((_, i) => i % 2 === 1)] : [shown];
  return (
    <Page wide title={`${hour < 5 ? 'Still up' : hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening'}${p.name ? `, ${p.name}` : ''}`} sub={dateText(t, { weekday: 'long', day: 'numeric', month: 'long' })}
      action={<>{sync.state === 'offline' && <span title="Offline. Changes sync when you’re back." className="grid size-11 place-items-center text-ink3"><CloudOff size={19} aria-label="Offline" /></span>}<IconButton icon={SlidersHorizontal} label="Customise this screen" onClick={() => setEdit(true)} /><IconButton icon={Sparkles} label="Coach" to="/coach" className="lg:hidden" /><IconButton icon={Bell} label="Notifications" to="/you/notifications" className="hidden xs:grid" /><Me name={p.name} photo={p.photo} /></>}>
      {hasSample() && <div data-sample><Note icon={Eye} action={<Button size="sm" look="main" onClick={() => void dropSample()}>Start my own</Button>}>You’re looking at made-up sample data. Nothing here is synced or shared.</Note></div>}
      <Keep />
      <LookBack />
      <div className="grid items-start gap-4 lg:grid-cols-2">{cols.map((c, i) => <div key={i} className="grid min-w-0 gap-4">{c.map((id, j) => <div key={id} className="min-w-0 animate-rise empty:hidden" style={{ animationDelay: `${j * 45}ms` }}>{CARDS[id]!.el()}</div>)}</div>)}</div>
      <Sheet open={edit} onClose={() => setEdit(false)} title="Customise Today"><List>{order.map((id, i) => { const off = s.hiddenCards.includes(id); const n = CARDS[id]!.name; return <div key={id} className="flex min-h-13 items-center"><span className={off ? 'flex-1 text-ink3' : 'flex-1 font-medium'}>{n}</span><IconButton icon={ArrowUp} size={18} label={`Move ${n} up`} disabled={i === 0} onClick={() => move(i, -1)} /><IconButton icon={ArrowDown} size={18} label={`Move ${n} down`} disabled={i === order.length - 1} onClick={() => move(i, 1)} /><IconButton icon={off ? EyeOff : Eye} size={18} label={off ? `Show ${n}` : `Hide ${n}`} onClick={() => setSettings({ hiddenCards: off ? s.hiddenCards.filter((x) => x !== id) : [...s.hiddenCards, id] })} /></div>; })}</List></Sheet>
    </Page>
  );
}
const Me = ({ name, photo }: { name: string; photo: string | undefined }) => <Link to="/you" aria-label="You: profile, goals and settings" className="press grid size-11 place-items-center rounded-full lg:hidden"><Avatar name={name} photo={photo} size={38} /></Link>;
/** Offered once, after setup. Closing it is remembered on every device. */
/** Offers last month's recap in the first days of a new one. */
function useRecapOffer(): { span: string; name: string } | null { const d = useData(); const t = useToday(); return useMemo(() => { if (Number(t.slice(8)) > 7) return null; const day = addDays(startOfMonth(t), -1); const span = day.slice(0, 7); return recap(d, span, t).sessions >= 3 ? { span, name: fromDay(day).toLocaleDateString(undefined, { month: 'long' }) } : null; }, [d, t]); }
/** Last month in pictures, offered in the first week of a new one. */
function LookBack() { const o = useRecapOffer(); const s = useSettings(); if (!o || s.hiddenCards.includes(`recap-${o.span}`)) return null; return <Card className="flex items-center gap-3"><Link to={`/progress/recap?m=${o.span}`} className="press flex min-w-0 flex-1 items-center gap-3"><span className="grid size-12 shrink-0 place-items-center rounded-2xl text-black" style={{ background: 'var(--heat)' }}><Clapperboard size={22} aria-hidden /></span><span><span className="block font-semibold">Your {o.name} is ready</span><span className="block text-sm text-ink2">See what you did, and share it if you like</span></span></Link><IconButton icon={X} label="Hide this" onClick={() => setSettings({ hiddenCards: [...s.hiddenCards.filter((x) => !x.startsWith('recap-')), `recap-${o.span}`] })} /></Card>; }
function Keep() { const { me, ready } = session.use(); const s = useSettings(); if (!SERVER || !ready || me || hasSample() || s.hiddenCards.includes('account')) return null; return <Card className="flex flex-wrap items-center gap-x-4 gap-y-3"><div className="min-w-52 flex-1"><p className="font-semibold">Keep your progress safe</p><p className="text-sm text-ink2">Everything is on this device only. A free account backs it up.</p></div><div className="flex gap-1.5"><Button size="sm" look="main" to="/signup">Sign up</Button><Button size="sm" to="/login">Log in</Button><IconButton icon={X} size={18} label="Not now" onClick={() => setSettings({ hiddenCards: [...s.hiddenCards, 'account'] })} /></div></Card>; }
