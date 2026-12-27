import { useMemo } from 'react';
import { useNavigate } from 'react-router';
import { Flag, Footprints, Play, Route as RouteIcon, Trophy } from 'lucide-react';
import { FIRST_5K, forecast, formatDuration, formatMinutes, guideSeconds, next5k, runBests, weeklyStats } from '@tensile/core';
import { Button, Card, Empty, Head, List, Meter, Page, Row, Stat } from '../ui/kit.tsx';
import { BarChart, ChartCard } from '../charts/charts.tsx';
import { pacerOf } from '../lib/gps.ts';
import { useAll, useSettings } from '../lib/store.ts';
import { useData, useFmt, useToday } from '../lib/use.ts';
import { dateText, dayName, Hero } from './bits.tsx';
import { GuideList } from './record.tsx';
import { ActivityLine } from './train.tsx';

/** Everything about running in one place: the next guided run, bests, likely finish times and past routes. */
export function Running() {
  const acts = useAll('activities'); const d = useData(); const t = useToday(); const f = useFmt(); const s = useSettings(); const go = useNavigate(); const { did, next } = next5k(acts);
  const runs = useMemo(() => acts.filter((a) => a.type === 'run').sort((a, b) => b.startedAt - a.startedAt), [acts]); const bests = useMemo(() => runBests(runs.flatMap((a) => { const pacer = pacerOf(a); return pacer ? [{ id: a.id, day: a.day, m: a.m, pacer }] : []; })), [runs]);
  const lately = useMemo(() => { const from = Date.now() - 90 * 864e5; return forecast(runBests(runs.filter((a) => a.startedAt > from).flatMap((a) => { const pacer = pacerOf(a); return pacer ? [{ id: a.id, day: a.day, m: a.m, pacer }] : []; }))); }, [runs]); const weeks = useMemo(() => weeklyStats({ ...d, activities: runs }, t, 12, s.firstDay), [d, runs, t, s.firstDay]); const month = runs.filter((a) => a.day.slice(0, 7) === t.slice(0, 7)); const long = runs.reduce((n, a) => Math.max(n, a.m ?? 0), 0);
  return <Page title="Running" back="/train" wide action={<Button size="sm" look="main" icon={Play} to="/train/record">Record</Button>}>
    <div className="grid items-start gap-4 lg:grid-cols-2 [&>*]:min-w-0"><div className="grid min-w-0 gap-4">
      {next && <Card pad={false} className="overflow-hidden"><Hero hue="train" moves={['outdoor-run', 'high-knees', 'jumping-jack']} title={did.size ? `Week ${next.week}, run ${next.nth}` : 'Your first 5K'} note={did.size ? next.note : 'From one minute of running to thirty, in eight weeks. A voice tells you when to run and when to walk.'} /><div className="grid gap-3 px-4 pb-4 sm:px-5">{did.size > 0 && <Meter label="First 5K" tone="train" value={did.size} max={FIRST_5K.length} />}<Button look="main" size="lg" icon={Play} to={`/train/record?guide=${next.id}`}>{did.size ? 'Start this run' : 'Start week 1'}, {formatMinutes(Math.round(guideSeconds(next) / 60))}</Button></div></Card>}
      {!next && <Card><Row icon={Flag} tone="fuel" title="First 5K finished" note="All 24 runs done. The sessions below are a good next step." /></Card>}
      <Card><GuideList onPick={(id) => void go(`/train/record?guide=${id}`)} /></Card></div>
      <div className="grid min-w-0 gap-4">{runs.length > 0 && <Card><div className="grid grid-cols-3 gap-4"><Stat value={f.distance(month.reduce((n, a) => n + (a.m ?? 0), 0))} label="this month" /><Stat value={month.length} label="runs this month" /><Stat value={f.distance(long)} label="longest" /></div></Card>}
        {runs.length > 1 && <ChartCard title="Distance each week" table={{ cols: ['Week of', 'Distance'], rows: [...weeks].reverse().map((w) => [dateText(w.start), f.distance(w.distance)]) }}><BarChart label="Distance each week" hue="train" bars={weeks.map((w) => ({ label: dateText(w.start), full: `Week of ${dateText(w.start)}`, value: w.distance }))} fy={f.distance} /></ChartCard>}
        <Card><Head title="Your fastest" note="Found anywhere inside your recorded runs" />{bests.length ? <List>{bests.map((b) => <Row key={b.name} icon={Trophy} tone="sun" title={b.name} note={`${f.pace(b.m, b.sec)}, ${dayName(b.day, t).replace(/^(Today|Yesterday)$/, (w) => w.toLowerCase())}`} end={<span className="tick font-semibold">{formatDuration(Math.round(b.sec))}</span>} to={`/train/activity/${b.id}`} />)}</List> : <p className="text-ink2">Record a run of a kilometre or more, or bring your history from Strava or Garmin.</p>}</Card>
        {lately.length > 0 && <Card><Head title="What you could run now" note="A rough guess from your last three months" /><List>{lately.map((x) => <Row key={x.name} title={x.name} note={x.from.m === x.m ? 'You’ve done this' : `From your ${x.from.name} time`} end={<span className="tick font-semibold">{x.from.m === x.m ? '' : 'about '}{formatDuration(Math.round(x.sec / (x.sec > 3600 ? 60 : 5)) * (x.sec > 3600 ? 60 : 5))}</span>} />)}</List><p className="mt-2 text-xs text-ink3">Long distances also need long training runs, which this can’t see.</p></Card>}
        <Card><Head title="Recent runs" />{runs.length ? <List>{runs.slice(0, 6).map((a) => <ActivityLine key={a.id} a={a} f={f} today={t} />)}</List> : <Empty icon={runs.length ? RouteIcon : Footprints} title="No runs yet" action={<Button to="/you/integrations">Import runs</Button>}>Your routes, splits and best times will be here.</Empty>}</Card></div></div>
  </Page>;
}
