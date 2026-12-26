import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router';
import { Bluetooth, MapPinOff, Pause, Play, Satellite, Square } from 'lucide-react';
import { ACTIVITY_LABEL, ACTIVITY_TYPES, estimatedMax, formatDuration, newId, simplify, toDay, zoneOf, zonesFor, type ActivityType } from '@tensile/core';
import { Button, Card, Chips, Field, Input, Note, NumInput, Page, Pick, Pill, Stat, Toggle, Unit } from '../ui/kit.tsx';
import { confirmThat, toast } from '../ui/sheet.tsx';
import { RouteMap } from './route-map.tsx';
import * as G from '../lib/gps.ts';
import { connectHeart, disconnectHeart, heart, heartSupported } from '../lib/heart.ts';
import { put, useSettings } from '../lib/store.ts';
import { age, useFmt, useTick, useToday } from '../lib/use.ts';

const GPS: ActivityType[] = ['run', 'walk', 'ride', 'hike'];
export function Record() {
  const t = G.track.use(); const h = heart.use(); const f = useFmt(); const go = useNavigate(); const [type, setType] = useState<ActivityType>('run'); const [gps, setGps] = useState(!__PAGE__); useTick(1000, !!t); const s = useSettings(); const a = age();
  const st = t ? G.liveStats(t) : null; const recent = useMemo(() => t?.fixes.slice(-60) ?? [], [t?.fixes]); const line = useMemo(() => simplify(t?.fixes ?? [], 400), [t?.fixes]); const zone = h.bpm ? zoneOf(h.bpm, zonesFor(s.heart.max ?? (a ? estimatedMax(a) : 190), s.heart.rest)) : undefined;
  const lately = recent.length > 5 ? (() => { const from = recent.find((x) => x.t > recent.at(-1)!.t - 30_000)!; const i = recent.indexOf(from); const seg = recent.slice(i); let m = 0; for (let k = 1; k < seg.length; k++) { const dy = (seg[k]!.lat - seg[k - 1]!.lat) * 111_320; const dx = (seg[k]!.lon - seg[k - 1]!.lon) * 111_320 * Math.cos((seg[k]!.lat * Math.PI) / 180); m += Math.hypot(dx, dy); } return { m, sec: (seg.at(-1)!.t - seg[0]!.t) / 1000 }; })() : null;
  const stop = () => { const id = G.end(); if (id) void go(`/train/activity/${id}`, { replace: true }); else toast('Too short to save.'); };
  if (!t || !st) return (
    <Page title="Record" back="/train"><Card><div role="radiogroup" aria-label="Activity" className="grid grid-cols-2 gap-2.5">{(['run', 'walk', 'ride', 'hike', 'swim', 'row', 'yoga', 'other'] as ActivityType[]).map((x) => <Pick key={x} on={type === x} title={x === 'other' ? 'Something else' : ACTIVITY_LABEL[x]} onClick={() => setType(x)} />)}</div>
      {GPS.includes(type) && (__PAGE__ ? <div className="mt-4"><Note icon={MapPinOff}>This preview can’t read your location, so it records time only. The full app draws your route and works out pace.</Note></div> : <div className="mt-3"><Toggle title="Record my route" note="Uses GPS. The route is saved with your activity and shown only to you." on={gps} onChange={setGps} /></div>)}
      {heartSupported() && <div className="mt-2">{h.state === 'off' ? <Button size="sm" look="ghost" icon={Bluetooth} onClick={() => { connectHeart().catch((e: Error) => toast(e.message, { bad: true })); }}>Connect heart-rate monitor</Button> : <Button size="sm" look="ghost" icon={Bluetooth} onClick={disconnectHeart}>{h.name}: {h.bpm ? `${h.bpm} bpm` : h.state}</Button>}</div>}
      <Button look="main" size="lg" wide className="mt-4" icon={Play} onClick={() => void G.begin(type, gps && GPS.includes(type) && !__PAGE__)}>Start</Button></Card>
      {gps && !__PAGE__ && <Note>Keep this screen open while recording. {__NATIVE__ ? 'Route recording pauses when the phone is locked, so the app keeps the screen on.' : 'Browsers stop location updates when the screen locks, so the app keeps it on.'}</Note>}<Manual /></Page>
  );
  const speed = t.type === 'ride';
  return (
    <Page title={ACTIVITY_LABEL[t.type]} action={t.gps || t.state === 'waiting' ? <Pill icon={Satellite} tone={t.state === 'on' && (t.acc ?? 99) < 25 ? 'fuel' : 'sun'}>{t.state === 'waiting' ? 'Finding GPS' : `GPS ±${Math.round(t.acc ?? 0)} m`}</Pill> : undefined}>
      {t.error && <Note tone="warn">{t.error}</Note>}
      <Card className="text-center"><div role="timer" className="big tick text-7xl">{formatDuration(st.sec)}</div>{t.state === 'paused' && <p className="mt-3 font-semibold text-sun-t">Paused</p>}<div className="mt-7 grid grid-cols-2 gap-5">{t.fixes.length > 1 && <><Stat size="lg" label={f.distUnit === 'km' ? 'Kilometres' : 'Miles'} value={f.fromM(st.m).toFixed(2)} /><Stat size="lg" label={speed ? `Speed, ${f.distUnit}/h` : 'Pace now'} value={lately && lately.m > 8 ? (speed ? f.fromM(lately.m / (lately.sec / 3600)).toFixed(1) : f.pace(lately.m, lately.sec)) : '–'} /></>}{h.bpm && <Stat size="lg" label={zone ? `bpm, ${zone.name.toLowerCase()}` : 'bpm'} value={h.bpm} />}</div></Card>
      {line.length > 2 && <Card pad={false} className="overflow-hidden"><RouteMap pts={line} className="h-56 w-full" /></Card>}
      <div className="grid grid-cols-2 gap-3"><Button size="lg" icon={t.state === 'paused' ? Play : Pause} onClick={G.pause}>{t.state === 'paused' ? 'Resume' : 'Pause'}</Button><Button look="main" size="lg" icon={Square} onClick={stop}>Finish</Button></div>
      <Button look="ghost" onClick={async () => { if (await confirmThat({ title: 'Discard this recording?', yes: 'Discard', danger: true })) G.cancel(); }}>Discard</Button>
    </Page>
  );
}
function Manual() {
  const [open, setOpen] = useState(false); const [x, set] = useState<{ type: ActivityType; min?: number; m?: number }>({ type: 'walk' }); const today = useToday(); const [day, setDay] = useState(today); const f = useFmt(); const go = useNavigate(); useEffect(() => undefined, []);
  if (!open) return <Button look="ghost" onClick={() => setOpen(true)}>Add a past activity by hand</Button>;
  return <Card className="grid gap-4"><Chips label="Activity" value={[x.type]} onChange={(v) => set({ ...x, type: v.at(-1) ?? x.type })} options={ACTIVITY_TYPES.map((id) => ({ id, label: ACTIVITY_LABEL[id] }))} /><div className="grid grid-cols-2 gap-3"><Field label="Time">{(a) => <Unit unit="min"><NumInput {...a} value={x.min} onChange={(min) => set({ ...x, min } as typeof x)} /></Unit>}</Field><Field label="Distance (optional)">{(a) => <Unit unit={f.distUnit}><NumInput {...a} value={x.m === undefined ? undefined : f.fromM(x.m)} onChange={(v) => set({ ...x, m: v === undefined ? undefined : f.toM(v) } as typeof x)} /></Unit>}</Field></div><Field label="Day">{(a) => <Input {...a} type="date" max={toDay()} value={day} onChange={(e) => e.target.value && setDay(e.target.value)} />}</Field><Button look="main" disabled={!x.min} onClick={() => { const id = newId(); const start = new Date(`${day}T12:00`).getTime(); put('activities', id, { type: x.type, day, startedAt: start, sec: Math.round(x.min! * 60), ...(x.m ? { m: x.m } : {}), source: 'manual' }); void go(`/train/activity/${id}`); }}>Save activity</Button></Card>;
}
