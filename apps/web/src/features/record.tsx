import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { Bike, Bluetooth, Footprints, Lock, MapPinOff, Mountain, Pause, Play, Satellite, SatelliteDish, Square, Timer, Volume2, VolumeX, Waves, type LucideIcon } from 'lucide-react';
import { ACTIVITY_LABEL, ACTIVITY_TYPES, estimatedMax, FIRST_5K, formatDuration, formatMinutes, GUIDES, guideById, guideSeconds, haversine, LEG, legAt, newId, next5k, RunCoach, simplify, toDay, zoneOf, zonesFor, type ActivityType, type RunTarget } from '@tensile/core';
import { Button, Card, Chip, Chips, cx, Field, Head, IconButton, Input, List, Meter, Note, NumInput, Page, Pill, Row, Stat, Toggle, Unit } from '../ui/kit.tsx';
import { confirmThat, Sheet, toast } from '../ui/sheet.tsx';
import { StreetMap } from '../ui/street-map.tsx';
import * as G from '../lib/gps.ts';
import { haptic, unlockSound } from '../lib/device.ts';
import { connectHeart, disconnectHeart, heart, heartSupported } from '../lib/heart.ts';
import { put, setSettings, useAll, useOne, useSettings } from '../lib/store.ts';
import { age, useFmt, useTick, useToday } from '../lib/use.ts';
import { hush, say } from '../lib/voice.ts';
import { dayName } from './bits.tsx';

const ROUTED: ActivityType[] = ['run', 'walk', 'ride', 'hike', 'other'];
const KINDS: [ActivityType, LucideIcon, string][] = [['run', Footprints, 'Run'], ['walk', Footprints, 'Walk'], ['ride', Bike, 'Ride'], ['hike', Mountain, 'Hike'], ['swim', Waves, 'Swim'], ['row', Waves, 'Row'], ['yoga', Timer, 'Yoga'], ['other', Timer, 'Something else']];
const phone = () => (__NATIVE__ ? 'app' : /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1) ? 'apple' : /Android/.test(navigator.userAgent) ? 'android' : 'computer');
/** What to tap to let the app see the location, for the device in hand. */
const Steps = ({ rough }: { rough?: boolean }) => {
  const l = { app: ['Open your phone’s settings and find this app', 'Choose Location, then While using the app', 'Switch on Precise location'], apple: ['Open the Settings app, then Privacy & Security, then Location Services, and make sure it is on', 'In the list, choose Safari Websites (or the browser you use), then While Using the App', 'Switch on Precise Location, and come back here'], android: ['Tap the icon to the left of the address, then Permissions, and allow Location', 'If the phone asks, choose Precise', 'Swipe down from the top of the screen and check that Location is on'], computer: ['Click the icon to the left of the address and allow Location', 'Check that location is on in your computer’s own privacy settings'] }[phone()];
  return <ol className="mt-2 grid list-decimal gap-1 pl-5 text-sm">{(rough ? l.filter((x) => /[Pp]recise/.test(x)) : l).map((x) => <li key={x}>{x}</li>)}</ol>;
};
/** Says how good the signal is, and what to do when there is none. */
function Signal({ onAsk }: { onAsk?: () => void }) {
  const h = G.here.use(); const rough = h.state === 'ok' && (h.acc ?? 0) > G.ROUGH; const good = h.state === 'ok' && (h.acc ?? 99) <= 30;
  if (h.state === 'off') return onAsk ? <Row icon={Satellite} title="Find me before I start" note="Your phone will ask to share your location" end={<Button size="sm" onClick={onAsk}>Turn on GPS</Button>} /> : null;
  if (h.state === 'blocked') return <Note tone="warn" icon={MapPinOff}><p className="font-semibold">Location is blocked, so your route and distance can’t be recorded.</p><Steps /></Note>;
  if (h.state === 'missing') return <Note tone="warn" icon={MapPinOff}>This browser can’t share a location, so only time is recorded.</Note>;
  if (rough) return <Note tone="warn" icon={MapPinOff}><p className="font-semibold">Your phone only shares roughly where you are, within {Math.round((h.acc ?? 0) / 100) / 10} km. That’s too vague to draw a route.</p>{phone() === 'computer' ? <p className="mt-1 text-sm">Computers have no GPS. Open this page on your phone to record a route.</p> : <Steps rough />}</Note>;
  return <div role="status" className="flex items-center gap-3"><span className={cx('grid size-10 shrink-0 place-items-center rounded-2xl', good ? 'bg-fuel/14 text-fuel-t' : 'bg-sun/14 text-sun-t')}><SatelliteDish size={20} aria-hidden className={h.state === 'looking' ? 'animate-pulse' : ''} /></span><div className="min-w-0"><p className="font-medium">{h.state === 'looking' ? 'Looking for GPS' : good ? 'GPS is ready' : 'GPS is weak, but it works'}</p><p className="text-[0.8125rem] text-ink2">{h.state === 'looking' ? (h.lost ? 'Check that location is switched on for your phone, and step outside.' : 'This can take half a minute. It’s quicker outside.') : `Within about ${Math.round(h.acc ?? 0)} m${good ? '' : '. It gets better in the open'}`}</p></div></div>;
}
const useGps = (on: boolean) => useEffect(() => (on ? G.locate() : undefined), [on]);

export function Record() { const t = G.track.use(); return t ? <Live t={t} /> : <Setup />; }

function Setup() {
  const [q] = useSearchParams(); const f = useFmt(); const s = useSettings(); const h = heart.use(); const at = G.here.use(); const past = useAll('activities'); const today = useToday();
  const race = useOne('activities', q.get('race') ?? undefined); const asked = guideById(q.get('guide') ?? undefined); const [type, setType] = useState<ActivityType>(race?.type ?? (asked?.id === 'brisk-walk' ? 'walk' : 'run'));
  const [gps, setGps] = useState(!__PAGE__); const [look, setLook] = useState(false); const [kind, setKind] = useState<RunTarget['kind']>(race?.line ? 'race' : asked ? 'guide' : 'free'); const [far, setFar] = useState(5); const [long, setLong] = useState(30); const [guide, setGuide] = useState(asked?.id ?? next5k(past).next?.id ?? 'easy-20'); const [foe, setFoe] = useState(race?.id ?? ''); const [pick, setPick] = useState(false);
  const routed = ROUTED.includes(type); const map = routed && gps && !__PAGE__; useGps(map && look); useEffect(() => { void G.alreadyAllowed().then((ok) => { if (ok) setLook(true); }); }, []);
  const old = useMemo(() => past.filter((a) => a.type === type && a.line && a.at && (a.m ?? 0) > 400).sort((a, b) => b.startedAt - a.startedAt).slice(0, 20), [past, type]); const g = guideById(guide); const rival = old.find((a) => a.id === foe) ?? old[0];
  const foot = type === 'run' || type === 'walk'; const kinds = [{ id: 'free', label: 'Just go' }, ...(map ? [{ id: 'distance', label: 'Distance' }] : []), { id: 'time', label: 'Time' }, ...(foot ? [{ id: 'guide', label: 'Guided' }] : []), ...(map && old.length ? [{ id: 'race', label: 'Race' }] : [])] as { id: RunTarget['kind']; label: string }[]; const now = kinds.some((k) => k.id === kind) ? kind : 'free';
  const go = () => { unlockSound(); const target: RunTarget = now === 'distance' ? { kind: 'distance', m: f.toM(far) } : now === 'time' ? { kind: 'time', sec: long * 60 } : now === 'guide' && g ? { kind: 'guide', id: g.id } : now === 'race' && rival ? { kind: 'race', id: rival.id } : { kind: 'free' }; if (s.run.voice && (map || now !== 'free') && now !== 'guide') say('Off you go.'); void G.begin(type, map, target); };
  return (
    <Page title="Record" back="/train" action={<Button size="sm" to="/train/running">My running</Button>}>
      <div className="bleed no-bar flex gap-2 overflow-x-auto" role="group" aria-label="Activity">{KINDS.map(([id, Icon, l]) => <Chip key={id} on={type === id} icon={Icon} onClick={() => setType(id)}>{l}</Chip>)}</div>
      {map && at.lat !== undefined && at.lon !== undefined && <Card pad={false} className="overflow-hidden"><StreetMap label="Where you are" line={[]} here={{ lat: at.lat, lon: at.lon, acc: at.acc }} className="h-52" /></Card>}
      <Card className="grid gap-4">
        {routed && (__PAGE__ ? <Note icon={MapPinOff}>This preview can’t read your location, so it records time only. The full app draws your route and works out pace.</Note> : <><Toggle title="Record my route" note="Uses GPS. The route is saved with your activity and shown only to you." on={gps} onChange={setGps} />{gps && <Signal onAsk={() => setLook(true)} />}</>)}
        {kinds.length > 1 && <div className="grid gap-3"><div role="group" aria-label="Goal" className="flex flex-wrap gap-2">{kinds.map((k) => <Chip key={k.id} on={now === k.id} onClick={() => setKind(k.id)}>{k.label}</Chip>)}</div>
          {now === 'distance' && <div className="flex flex-wrap items-center gap-2">{(f.u === 'metric' ? [1, 3, 5, 10] : [1, 2, 3.1, 6.2]).map((x) => <Chip key={x} on={far === x} onClick={() => setFar(x)}>{x} {f.distUnit}</Chip>)}<div className="w-32"><Unit unit={f.distUnit}><NumInput aria-label="Distance" min={0.1} max={300} value={far} onChange={(x) => x && setFar(x)} /></Unit></div></div>}
          {now === 'time' && <div className="flex flex-wrap items-center gap-2">{[15, 20, 30, 45].map((x) => <Chip key={x} on={long === x} onClick={() => setLong(x)}>{x} min</Chip>)}<div className="w-32"><Unit unit="min"><NumInput aria-label="Minutes" step={1} min={1} max={1000} value={long} onChange={(x) => x && setLong(x)} /></Unit></div></div>}
          {now === 'guide' && g && <Row icon={Volume2} tone="train" title={g.name} note={`${g.note}. ${formatMinutes(Math.round(guideSeconds(g) / 60))} in all`} end={<Button size="sm" onClick={() => setPick(true)}>Change</Button>} />}
          {now === 'race' && rival && <><Field label="Which one">{(a) => <select {...a} value={rival.id} onChange={(e) => setFoe(e.target.value)} className="min-h-12 w-full rounded-2xl border border-line2 bg-raise px-4">{old.map((x) => <option key={x.id} value={x.id}>{`${dayName(x.day, today)}, ${f.distance(x.m!)} in ${formatDuration(x.movingSec ?? x.sec)}`}</option>)}</select>}</Field><p className="text-sm text-ink2">You see where you were at each moment, and the voice says how far ahead or behind you are. Pick the same route for it to make sense.</p></>}</div>}
        <Button look="main" size="lg" wide icon={Play} onClick={go}>Start</Button>
        <List><Toggle title="Tell me how I’m doing" note={`Speaks your distance, time and pace every ${f.u === 'metric' ? 'kilometre' : 'mile'}, over your music`} on={s.run.voice} onChange={(voice) => setSettings({ run: { ...s.run, voice } })} />{map && (now === 'free' || now === 'distance' || now === 'time') && <Toggle title="Wait when I stop" note="The clock stops at crossings and starts again when you move" on={s.run.wait} onChange={(wait) => setSettings({ run: { ...s.run, wait } })} />}</List>
        {heartSupported() && <div>{h.state === 'off' ? <Button size="sm" look="ghost" icon={Bluetooth} onClick={() => { connectHeart().catch((e: Error) => toast(e.message, { bad: true })); }}>Connect heart-rate monitor</Button> : <Button size="sm" look="ghost" icon={Bluetooth} onClick={disconnectHeart}>{h.name}: {h.bpm ? `${h.bpm} bpm` : h.state}</Button>}</div>}
      </Card>
      {map && <Note icon={Lock}>{__NATIVE__ ? 'Recording pauses when the phone is locked, so the app keeps the screen on.' : 'Browsers stop GPS when the screen goes off, so the app keeps it on.'} To carry it in a pocket, press Pocket once you’ve started: the screen goes dark and ignores touches.</Note>}
      <Manual />
      <Sheet open={pick} onClose={() => setPick(false)} title="Guided sessions"><GuideList on={guide} onPick={(id) => { setGuide(id); setPick(false); }} /></Sheet>
    </Page>
  );
}
export function GuideList({ onPick, on }: { onPick: (id: string) => void; on?: string }) {
  const { did, next } = next5k(useAll('activities')); const [week, setWeek] = useState(String(guideById(on)?.week ?? next?.week ?? 1));
  return <div className="grid gap-5"><div><Head title="One-off sessions" /><List>{GUIDES.map((g) => <Row key={g.id} icon={g.id === 'brisk-walk' ? Footprints : Timer} tone="train" title={g.name} note={`${g.note}. ${formatMinutes(Math.round(guideSeconds(g) / 60))}`} onClick={() => onPick(g.id)} />)}</List></div>
    <div><Head title="First 5K" note="Three runs a week for eight weeks. Repeat a week whenever you like." /><Chips scroll label="Week" value={[week]} onChange={(v) => setWeek(v.at(-1) ?? week)} options={Array.from({ length: 8 }, (_, i) => ({ id: String(i + 1), label: `Week ${i + 1}` }))} /><List className="mt-2">{FIRST_5K.filter((g) => g.week === Number(week)).map((g) => <Row key={g.id} icon={Footprints} tone={did.has(g.id) ? 'fuel' : 'train'} title={`Run ${g.nth}`} note={`${g.note}. ${formatMinutes(Math.round(guideSeconds(g) / 60))}`} end={did.has(g.id) ? <Pill tone="fuel">Done</Pill> : next?.id === g.id ? <Pill tone="train">Next</Pill> : undefined} onClick={() => onPick(g.id)} />)}</List></div></div>;
}

function Live({ t }: { t: G.Track }) {
  useTick(1000); const h = heart.use(); const pos = G.here.use(); const f = useFmt(); const go = useNavigate(); const s = useSettings(); const a = age(); const [pocket, setPocket] = useState(false);
  const sec = G.clock(t); const { m } = G.totals(t); const still = G.still(t); const ride = t.type === 'ride'; const line = useMemo(() => simplify(t.fixes, 400), [t.fixes]); const zone = h.bpm ? zoneOf(h.bpm, zonesFor(s.heart.max ?? (a ? estimatedMax(a) : 190), s.heart.rest)) : undefined;
  const lately = useMemo(() => { const l = t.fixes; const end = l.at(-1); if (!end || l.length < 4) return null; let i = l.length - 1; let far = 0; while (i > 0 && end.t - l[i - 1]!.t < 30_000 && !l[i]!.cut) { far += haversine(l[i - 1]!, l[i]!); i--; } return { m: far, sec: (end.t - l[i]!.t) / 1000 }; }, [t.fixes]); const pace = !still && lately && lately.m > 8 && lately.sec > 5 ? (ride ? f.fromM(lately.m / (lately.sec / 3600)).toFixed(1) : f.pace(lately.m, lately.sec)) : '–';
  const g = t.target.kind === 'guide' ? guideById(t.target.id) : undefined; const leg = g && legAt(g.legs, sec); const foe = G.rival(t); const lead = foe && m > 20 ? Math.round(RunCoach.lead(foe, { sec, m })) : null;
  const goal = t.target.kind === 'distance' ? { v: m, max: t.target.m, left: f.distance(Math.max(0, t.target.m - m)) } : t.target.kind === 'time' ? { v: sec, max: t.target.sec, left: formatDuration(Math.max(0, t.target.sec - sec)) } : foe ? { v: m, max: foe.metres, left: f.distance(Math.max(0, foe.metres - m)) } : null;
  const stop = () => { hush(); const id = G.end(); if (id) void go(`/train/activity/${id}`, { replace: true }); else toast('Too short to save.'); };
  const trouble = t.gps && (pos.state !== 'ok' || (pos.acc ?? 0) > 100); const dist = f.fromM(m).toFixed(2); const unit = f.distUnit === 'km' ? 'Kilometres' : 'Miles';
  return (
    <Page title={g?.name ?? ACTIVITY_LABEL[t.type]} back="/train" action={<><IconButton icon={s.run.voice ? Volume2 : VolumeX} label={s.run.voice ? 'Turn the voice off' : 'Turn the voice on'} onClick={() => { hush(); setSettings({ run: { ...s.run, voice: !s.run.voice } }); }} />{t.gps && pos.state === 'ok' && <Pill icon={Satellite} tone={(pos.acc ?? 99) <= 30 ? 'fuel' : 'sun'}>GPS ±{Math.round(pos.acc ?? 0)} m</Pill>}</>}>
      {trouble && t.state === 'on' && <Card><Signal /><p className="mt-2 text-sm text-ink2">Your time is being recorded.</p></Card>}
      {leg && <Card className="text-center" aria-label="Now"><p className="font-semibold text-train-t">{LEG[leg.leg.kind].name}</p><div className="big tick mt-2 text-6xl">{formatDuration(Math.ceil(leg.left))}</div><div className="mt-4"><Meter label="This part" tone="train" value={leg.leg.sec - leg.left} max={leg.leg.sec} /></div><p className="mt-3 text-sm text-ink2">{g.legs[leg.i + 1] ? `Next: ${LEG[g.legs[leg.i + 1]!.kind].name.toLowerCase()}, ${formatDuration(g.legs[leg.i + 1]!.sec)}` : 'The last part'}</p></Card>}
      {g && !leg && <Note>That’s the whole session. Finish when you’re ready.</Note>}
      <Card className="text-center">{t.gps && <><div className="big tick text-7xl">{dist}</div><p className="mt-1.5 text-sm text-ink2">{unit}</p></>}
        <div className={cx('grid gap-5', t.gps && 'mt-6', t.gps ? (h.bpm ? 'grid-cols-3' : 'grid-cols-2') : h.bpm ? 'grid-cols-2' : '')}><div><div role="timer" className={cx('big tick', t.gps ? 'text-3xl' : 'text-7xl')}>{formatDuration(sec)}</div><p className="mt-1.5 text-[0.8125rem] text-ink2">Time</p></div>{t.gps && <Stat size="md" label={ride ? `${f.distUnit}/h now` : 'Pace now'} value={<span className="text-3xl">{pace}</span>} />}{h.bpm && <Stat label={zone ? `bpm, ${zone.name.toLowerCase()}` : 'bpm'} value={<span className="text-3xl">{h.bpm}</span>} />}</div>
        {(t.state === 'paused' || still) && <p className="mt-4 font-semibold text-sun-t">{t.state === 'paused' ? 'Paused' : 'The clock is waiting for you to move'}</p>}
        {goal && <div className="mt-5"><Meter label="Goal" tone="fuel" value={goal.v} max={goal.max} /><p className="mt-2 text-sm text-ink2">{goal.v >= goal.max ? 'Goal reached' : `${goal.left} to go`}</p></div>}
        {lead !== null && <p className={cx('mt-3 font-semibold', lead >= 0 ? 'text-fuel-t' : 'text-sun-t')}>{Math.abs(lead) < 3 ? 'Level with your earlier run' : `${formatDuration(Math.abs(lead))} ${lead > 0 ? 'ahead' : 'behind'}`}</p>}
      </Card>
      {t.gps && (line.length > 0 || pos.lat !== undefined) && <Card pad={false} className="overflow-hidden"><StreetMap label="Your route so far" line={line} here={pos.lat !== undefined && pos.lon !== undefined ? { lat: pos.lat, lon: pos.lon, acc: pos.acc } : line.at(-1)} other={foe?.placeAt(sec)} className="h-72" /></Card>}
      {t.gap && <Note tone="warn">Your phone stopped sending your location for {formatDuration(t.gap)}, most likely because the screen was off. That part is a straight line. Press Pocket instead of locking the phone.</Note>}
      <div className="grid grid-cols-2 gap-3"><Button size="lg" icon={t.state === 'paused' ? Play : Pause} onClick={() => { haptic('done'); G.pause(); }}>{t.state === 'paused' ? 'Resume' : 'Pause'}</Button><Button look="main" size="lg" icon={Square} onClick={stop}>Finish</Button></div>
      <div className="flex justify-center gap-2"><Button look="ghost" icon={Lock} onClick={() => setPocket(true)}>Pocket</Button><Button look="ghost" onClick={async () => { if (await confirmThat({ title: 'Discard this recording?', yes: 'Discard', danger: true })) { hush(); G.cancel(); } }}>Discard</Button></div>
      {pocket && <Pocket onOpen={() => setPocket(false)}>{t.gps && <p className="big tick text-6xl">{dist} <span className="text-2xl">{f.distUnit}</span></p>}<p className="big tick mt-4 text-4xl">{formatDuration(sec)}</p>{t.state === 'paused' && <p className="mt-3">Paused</p>}</Pocket>}
    </Page>
  );
}
/** A dark screen that ignores touches, so the phone can go in a pocket with its screen, and so its GPS, still on. */
function Pocket({ onOpen, children }: { onOpen: () => void; children: React.ReactNode }) {
  const [hold, setHold] = useState(false); const timer = useRef<ReturnType<typeof setTimeout>>(undefined); const btn = useRef<HTMLButtonElement>(null); useEffect(() => { btn.current?.focus(); return () => clearTimeout(timer.current); }, []);
  const down = () => { setHold(true); timer.current = setTimeout(() => { haptic('done'); onOpen(); }, 1200); }; const up = () => { setHold(false); clearTimeout(timer.current); };
  return <div role="dialog" aria-modal="true" aria-label="Pocket mode" className="fixed inset-0 z-50 flex touch-none flex-col items-center justify-center bg-black px-6 text-center text-[#8d9299] select-none" onContextMenu={(e) => e.preventDefault()}>{children}
    <button ref={btn} type="button" onPointerDown={down} onPointerUp={up} onPointerCancel={up} onPointerLeave={up} onClick={(e) => { if (e.detail === 0) onOpen(); }} className="relative mt-16 inline-flex min-h-14 items-center gap-2 overflow-hidden rounded-full border border-[#ffffff30] px-7 font-semibold"><span aria-hidden className="absolute inset-y-0 left-0 bg-[#ffffff30]" style={{ width: hold ? '100%' : 0, transition: hold ? 'width 1.2s linear' : 'width .2s' }} /><Lock size={18} aria-hidden className="relative" /><span className="relative">Hold to unlock</span></button></div>;
}
function Manual() {
  const [open, setOpen] = useState(false); const [x, set] = useState<{ type: ActivityType; min?: number; m?: number }>({ type: 'walk' }); const today = useToday(); const [day, setDay] = useState(today); const f = useFmt(); const go = useNavigate();
  if (!open) return <Button look="ghost" onClick={() => setOpen(true)}>Add a past activity by hand</Button>;
  return <Card className="grid gap-4"><Chips label="Activity" value={[x.type]} onChange={(v) => set({ ...x, type: v.at(-1) ?? x.type })} options={ACTIVITY_TYPES.map((id) => ({ id, label: ACTIVITY_LABEL[id] }))} /><div className="grid grid-cols-2 gap-3"><Field label="Time">{(a) => <Unit unit="min"><NumInput {...a} value={x.min} onChange={(min) => set({ ...x, min } as typeof x)} /></Unit>}</Field><Field label="Distance (optional)">{(a) => <Unit unit={f.distUnit}><NumInput {...a} value={x.m === undefined ? undefined : f.fromM(x.m)} onChange={(v) => set({ ...x, m: v === undefined ? undefined : f.toM(v) } as typeof x)} /></Unit>}</Field></div><Field label="Day">{(a) => <Input {...a} type="date" max={toDay()} value={day} onChange={(e) => e.target.value && setDay(e.target.value)} />}</Field><Button look="main" disabled={!x.min} onClick={() => { const id = newId(); const start = new Date(`${day}T12:00`).getTime(); put('activities', id, { type: x.type, day, startedAt: start, sec: Math.round(x.min! * 60), ...(x.m ? { m: x.m } : {}), source: 'manual' }); void go(`/train/activity/${id}`); }}>Save activity</Button></Card>;
}
