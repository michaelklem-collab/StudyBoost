import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { Check, CircleCheck, Lightbulb, Lock, Minus, Play, Plus, ScanEye, SwitchCamera, Trash2, Volume2, VolumeX, X } from 'lucide-react';
import { BONES, CAM_MOVES, camMove, camMoveFor, Counter, formatDuration, newId, type CamMove, type Seen, type SetEntry } from '@tensile/core';
import { Button, Card, Chip, cx, Head, IconButton, List, Note, NumInput, Page, Row, Stat, Toggle, Unit } from '../ui/kit.tsx';
import { Sheet, toast } from '../ui/sheet.tsx';
import { Demo, Thumb } from '../figure/demo.tsx';
import { chime, haptic, keepAwake, unlockSound } from '../lib/device.ts';
import { tracker } from '../lib/pose.ts';
import { put } from '../lib/store.ts';
import { find, plural, today, useMedia } from '../lib/use.ts';
import { hush, say } from '../lib/voice.ts';

export interface Tip { text: string; n: number }
/** The camera with a line figure over it, counting aloud. The picture is looked at here and thrown away. */
export function RepCam({ move, aim, onDone, onClose }: { move: CamMove; /** Reps or seconds to stop at. */ aim?: number | undefined; onDone: (n: number, tips: Tip[], clean: number) => void; onClose: () => void }) {
  const video = useRef<HTMLVideoElement>(null); const paint = useRef<HTMLCanvasElement>(null); const [side, setSide] = useState<'user' | 'environment'>('user'); const [err, setErr] = useState(''); const [load, setLoad] = useState(0); const [live, setLive] = useState(false); const [loud, setLoud] = useState(true); const [fix, setFix] = useState(0);
  const [at, setAt] = useState<{ n: number; stage: string; help?: string | undefined; tip?: string | undefined }>({ n: 0, stage: 'find' }); const bar = useRef<HTMLDivElement>(null); const box = useRef(new Counter(move)); const aloud = useRef(loud); aloud.current = loud; const ended = useRef(false); const hold = move.kind === 'hold'; const n = Math.max(0, at.n + fix);
  const end = () => { if (ended.current) return; ended.current = true; hush(); onDone(n, [...box.current.slips.values()].sort((a, b) => b.n - a.n), Math.min(n, box.current.clean)); }; const finish = useRef(end); finish.current = end;
  useEffect(() => keepAwake(), []); useEffect(() => () => hush(), []);
  useEffect(() => { let on = true; let stream: MediaStream | undefined; setLive(false); void (async () => { try { if (!navigator.mediaDevices) throw new Error(); stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: { ideal: side }, width: { ideal: 640 }, height: { ideal: 640 }, frameRate: { ideal: 30 } }, audio: false }); if (!on) { stream.getTracks().forEach((t) => t.stop()); return; } const v = video.current!; v.srcObject = stream; await v.play(); setErr(''); setLive(true); } catch { if (on) setErr('The camera couldn’t be opened. Allow it for this site in your browser’s settings, then try again.'); } })(); return () => { on = false; stream?.getTracks().forEach((t) => t.stop()); }; }, [side]);
  useEffect(() => {
    if (!live) return undefined; let on = true; let timer: ReturnType<typeof setTimeout>; let tipAt = 0; let tip: string | undefined;
    tracker((x) => on && setLoad(x)).then((look) => { if (!on) return; setLoad(1); const go = () => {
      if (!on) return; const v = video.current; const start = performance.now();
      if (v && v.readyState >= 2 && v.videoWidth && !document.hidden) {
        let seen: Seen | null = null; try { seen = look(v); } catch { /* One bad picture is no reason to stop. */ }
        const r = box.current.see(seen, start / 1000); draw(paint.current, v, seen, r.stage === 'go');
        if (r.say) { if (aloud.current) say(r.say); else if (r.hit) chime('tick'); } if (r.hit) haptic(); if (r.slip) { tip = r.help ?? r.say; tipAt = start; } if (tip && start - tipAt > 6000) tip = undefined;
        if (bar.current) bar.current.style.transform = `scaleY(${r.p})`; const help = r.slip ? undefined : r.help; setAt((o) => (o.n === r.n && o.stage === r.stage && o.help === help && o.tip === tip ? o : { n: r.n, stage: r.stage, help, tip }));
      }
      // Rests as long as it works, so the phone stays cool.
      const took = performance.now() - start; timer = setTimeout(go, Math.max(12, Math.min(120, Math.max(took, 60 - took))));
    }; go(); }).catch((e: Error) => { if (on) setErr(e.message); });
    return () => { on = false; clearTimeout(timer); };
  }, [live]);
  const past = useRef(false); useEffect(() => { if (!aim || n < aim || past.current) return undefined; past.current = true; chime('win'); haptic('big'); const t = setTimeout(() => { if (aloud.current) say(hold ? 'Time. Well held.' : 'That’s your set. Well done.'); }, 700); const u = setTimeout(() => finish.current(), 2600); return () => { clearTimeout(t); clearTimeout(u); }; }, [n, aim, hold]);
  const msg = err ? '' : !live ? 'Opening the camera' : load < 1 ? `Getting ready. ${Math.round(load * 100)}%` : at.tip ?? at.help ?? '';
  return <Sheet open onClose={onClose} full bare label={`${move.name} with the camera`}><div className="relative flex h-full flex-col overflow-hidden bg-black text-white">
    <video ref={video} playsInline muted className={cx('absolute inset-0 h-full w-full object-contain', side === 'user' && '-scale-x-100')} /><canvas ref={paint} aria-hidden className={cx('absolute inset-0 h-full w-full object-contain', side === 'user' && '-scale-x-100')} /><div aria-hidden className="absolute inset-x-0 top-0 h-28 bg-linear-to-b from-black/75 to-transparent" /><div aria-hidden className="absolute inset-x-0 bottom-0 h-80 bg-linear-to-t from-black/90 to-transparent [@media(max-height:30rem)]:hidden" />
    <header className="relative flex items-center gap-1 px-2 pt-[max(0.5rem,var(--sat))]"><IconButton icon={X} label="Close the camera" onClick={onClose} /><p className="flex-1 truncate text-center font-semibold">{move.name}</p><IconButton icon={loud ? Volume2 : VolumeX} label={loud ? 'Turn the voice off' : 'Turn the voice on'} onClick={() => { hush(); setLoud(!loud); }} /><IconButton icon={SwitchCamera} label="Switch camera" onClick={() => setSide(side === 'user' ? 'environment' : 'user')} /></header>
    <div className="relative grid min-h-0 flex-1 place-items-center px-6">{err && <Note tone="warn">{err}</Note>}{live && load < 1 && !err && <div className="w-full max-w-64"><div className="h-2 overflow-hidden rounded-full bg-white/25"><div className="h-full rounded-full bg-white transition-[width]" style={{ width: `${load * 100}%` }} /></div><p className="mt-3 text-center text-sm">Loading the body tracker. It’s about 8 MB, and only needed the first time.</p></div>}</div>
    {!hold && <div aria-hidden className="absolute top-1/4 right-4 [@media(max-height:30rem)]:right-56 h-2/5 w-2.5 overflow-hidden rounded-full bg-white/25"><div ref={bar} className="h-full w-full origin-bottom rounded-full bg-white" style={{ transform: 'scaleY(0)' }} /></div>}
    <div className="relative grid justify-items-center gap-2 px-5 pb-[max(1.25rem,var(--sab))] text-center [@media(max-height:30rem)]:absolute [@media(max-height:30rem)]:inset-y-0 [@media(max-height:30rem)]:right-0 [@media(max-height:30rem)]:w-52 [@media(max-height:30rem)]:content-end [@media(max-height:30rem)]:bg-black/60 [@media(max-height:30rem)]:px-3 [@media(max-height:30rem)]:pt-14"><p role="status" className={cx('min-h-7 text-xl font-semibold text-balance', at.tip && 'text-[#ffd27a]')}>{msg}</p>
      <div className="flex items-center gap-5 [@media(max-height:30rem)]:gap-1">{!hold && <IconButton icon={Minus} label="One fewer" className="size-12! bg-white/14! text-white!" disabled={n <= 0} onClick={() => setFix(fix - 1)} />}<div role="timer" aria-label={hold ? `${n} seconds held` : `${n} reps`} className="big tick min-w-32 text-[6.5rem] leading-none [@media(max-height:30rem)]:min-w-16 [@media(max-height:30rem)]:text-6xl">{hold && n >= 60 ? formatDuration(n) : n}</div>{!hold && <IconButton icon={Plus} label="One more" className="size-12! bg-white/14! text-white!" onClick={() => setFix(fix + 1)} />}</div>
      <p className="text-sm text-white/80">{hold ? 'seconds' : move.turns ? 'steps' : 'reps'}{aim ? `, aiming for ${aim}` : ''}</p><button type="button" onClick={end} className="press mt-2 min-h-13 w-full max-w-sm rounded-full bg-white px-6 text-lg font-semibold text-black">Done</button></div>
  </div></Sheet>;
}
function draw(c: HTMLCanvasElement | null, v: HTMLVideoElement, s: Seen | null, go: boolean) {
  if (!c) return; if (c.width !== v.videoWidth || c.height !== v.videoHeight) { c.width = v.videoWidth; c.height = v.videoHeight; } const g = c.getContext('2d')!; g.clearRect(0, 0, c.width, c.height); if (!s) return;
  const h = c.height; const w = Math.max(3, h / 110); g.lineCap = 'round'; const col = go ? '#ff8a5c' : '#ffffffb0'; for (const [a, b] of BONES) { const p = s.flat[a]!; const q = s.flat[b]!; if (Math.min(p.v, q.v) < 0.4) continue; g.beginPath(); g.moveTo(p.x * h, p.y * h); g.lineTo(q.x * h, q.y * h); g.lineWidth = w * 2.2; g.strokeStyle = '#00000059'; g.stroke(); g.lineWidth = w; g.strokeStyle = col; g.stroke(); }
  for (let i = 11; i < 29; i++) { if (i > 16 && i < 23) continue; const p = s.flat[i]!; if (p.v < 0.4) continue; g.beginPath(); g.arc(p.x * h, p.y * h, w * 1.25, 0, 7); g.fillStyle = '#fff'; g.fill(); }
}

interface Did { id: string; ex: string; n: number; tips: Tip[]; clean: number }
export function CameraPage() {
  const [q] = useSearchParams(); const go = useNavigate(); const asked = q.get('ex') ?? ''; const [id, setId] = useState((camMoveFor(asked) ?? CAM_MOVES[0]!).id); const m = camMove(id)!; const [ex, setEx] = useState(m.ex.includes(asked) ? asked : m.ex[0]!); const e = find(ex)!; const [on, setOn] = useState(false); const [aim, setAim] = useState<number | undefined>(); const [free, setFree] = useState(false); const [did, setDid] = useState<Did[]>([]); const [from] = useState(Date.now()); const wide = useMedia('(min-width: 64rem)');
  const hold = m.kind === 'hold'; const goal = free ? undefined : aim ?? (hold ? 30 : m.quick ? 30 : 10); const last = did.at(-1); const seen = useMemo(() => { const x = new Map<string, Did[]>(); for (const d of did) x.set(d.ex, [...(x.get(d.ex) ?? []), d]); return [...x]; }, [did]);
  if (__PAGE__) return <Page title="Camera counter" back="/train"><Note icon={ScanEye}>This preview can’t use the camera. The full app can.</Note></Page>;
  const save = () => { const wid = newId(); put('workouts', wid, { name: seen.length === 1 ? find(seen[0]![0])!.name : 'Camera session', day: today(), startedAt: from, endedAt: Date.now(), kind: 'strength', source: 'app', exercises: seen.map(([x, l]) => { const one = find(x)!; const timed = one.track === 'time' || one.track === 'weight-time'; const cam = camMoveFor(x)!; return { id: newId(), ex: x, name: one.name, sets: l.map((d): SetEntry => ({ id: newId(), kind: 'work', done: true, at: Date.now(), ...(timed && cam.kind === 'hold' ? { sec: d.n } : timed ? { sec: Math.max(5, Math.round(d.n * 0.5)) } : { reps: one.unilateral ? Math.ceil(d.n / 2) : d.n }) })) }; }) }); haptic('done'); toast('Workout saved'); void go(`/train/workout/${wid}`, { replace: true }); };
  return <Page title="Camera counter" back="/train">
    {last && <Card className="grid gap-4"><Head title={last.n ? 'Set done' : 'Nothing counted'} note={find(last.ex)!.name} icon={CircleCheck} />{last.n > 0 && <div className="grid grid-cols-2 gap-4"><Stat value={hold ? formatDuration(last.n) : last.n} label={hold ? 'held' : 'counted'} />{!hold && last.clean > 0 && <Stat value={last.clean} label="without a tip" />}</div>}{last.tips.length > 0 ? <List>{last.tips.slice(0, 3).map((t) => <Row key={t.text} icon={Lightbulb} tone="sun" title={t.text} note={hold ? plural(t.n, 'time') : `Seen in ${plural(t.n, 'rep')}`} />)}</List> : last.n > 0 && <p className="text-ink2">Nothing stood out in how you moved.</p>}</Card>}
    {did.some((d) => d.n > 0) && <Card><List>{did.filter((d) => d.n > 0).map((d) => <Row key={d.id} lead={<Thumb e={find(d.ex)!} />} title={find(d.ex)!.name} note={camMoveFor(d.ex)!.kind === 'hold' ? formatDuration(d.n) : `${d.n} ${camMoveFor(d.ex)!.turns ? 'steps' : 'reps'}`} end={<IconButton icon={Trash2} label="Remove this set" onClick={() => setDid(did.filter((x) => x.id !== d.id))} />} />)}</List><Button className="mt-3" look="main" wide icon={Check} onClick={save}>Save workout</Button></Card>}
    <div className="bleed no-bar flex gap-2 overflow-x-auto" role="group" aria-label="Exercise">{CAM_MOVES.map((x) => <Chip key={x.id} on={x.id === id} onClick={() => { setId(x.id); setEx(x.ex[0]!); setAim(undefined); }}>{x.name}</Chip>)}</div>
    <Card className="grid gap-4"><Demo key={e.id} e={e} plain className="h-64" /><div><h2 className="text-xl">{e.name}</h2><p className="mt-1 text-ink2">{m.place} Make sure all of you is in the picture.</p></div>
      {m.ex.length > 1 && <label className="grid gap-1.5 text-sm"><span className="font-medium">Which kind</span><select value={ex} onChange={(x) => setEx(x.target.value)} className="min-h-12 rounded-2xl border border-line2 bg-well px-4 text-base">{m.ex.map((x) => <option key={x} value={x}>{find(x)?.name}</option>)}</select></label>}
      <div className="grid gap-2"><Toggle title={hold ? 'Stop at a time' : 'Stop at a number'} on={!free} onChange={(x) => setFree(!x)} />{!free && <div className="w-36"><Unit unit={hold ? 's' : m.turns ? 'steps' : 'reps'}><NumInput aria-label={hold ? 'Seconds to hold' : 'Reps to do'} step={1} min={1} max={hold ? 600 : 300} value={goal} onChange={(x) => setAim(x && x > 0 ? Math.round(x) : undefined)} /></Unit></div>}</div>
      <Button look="main" size="lg" wide icon={Play} onClick={() => { unlockSound(); say('Get into position.'); setOn(true); }}>{did.length ? 'Next set' : 'Start the camera'}</Button></Card>
    <Note icon={Lock}>The camera picture stays on your {wide ? 'device' : 'phone'}. It’s looked at there and never recorded, saved or sent.</Note>
    <p className="text-sm text-ink2">It can miss a rep in poor light or loose clothes, so you can correct the number before you save. Its tips are general and can’t replace a coach. Stop if something hurts.</p>
    {on && <RepCam move={m} aim={goal} onClose={() => setOn(false)} onDone={(n, tips, clean) => { setOn(false); setDid((d) => [...d, { id: newId(), ex, n, tips, clean }]); scrollTo({ top: 0 }); }} />}
  </Page>;
}
