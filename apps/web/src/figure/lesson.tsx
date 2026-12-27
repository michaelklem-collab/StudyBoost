import { useEffect, useState } from 'react';
import { Check, ChevronLeft, ChevronRight, Play, Square, Volume2, VolumeX, X } from 'lucide-react';
import type { Exercise } from '@tensile/core';
import { actOf, cues, faults, type Fault } from '@tensile/core/motion/teach.ts';
import { Button, Card, Chip, cx, IconButton, Segmented } from '../ui/kit.tsx';
import { setSettings, useSettings } from '../lib/store.ts';
import { hush, say } from '../lib/voice.ts';
import { Demo, Half } from './demo.tsx';

type Tab = 'watch' | 'steps' | 'wrong';
/** Learn a movement: watch it with cues, go through it one step at a time, or see the usual mistakes next to the right way. */
export function Lesson({ e }: { e: Exercise }) {
  const bad = faults(e.clip); const [tab, setTab] = useState<Tab>('watch'); useEffect(() => { setTab('watch'); }, [e.id]);
  return <Card pad={false} className="stage overflow-hidden" aria-label="How to do it">
    <div className="p-3 pb-0"><Segmented label="Lesson" value={tab} onChange={setTab} options={[{ id: 'watch' as Tab, label: 'Watch' }, ...(e.steps.length ? [{ id: 'steps' as Tab, label: 'Step by step' }] : []), ...(bad.length ? [{ id: 'wrong' as Tab, label: 'Mistakes' }] : [])]} /></div>
    {tab === 'watch' ? <Demo key={e.id} e={e} className="h-[min(29rem,64dvh)]" /> : tab === 'steps' ? <Steps key={e.id} e={e} /> : <Mistakes key={e.id} e={e} bad={bad} />}
  </Card>;
}
function Steps({ e }: { e: Exercise }) {
  const [at, setAt] = useState(0); const [auto, setAuto] = useState(false); const { voice } = useSettings(); const last = e.steps.length - 1; const n = cues(e.clip).length;
  useEffect(() => { if (!auto) return hush; say(`${at === 0 ? `${e.name}. ` : ''}${e.steps[at]!}`, () => { if (at < last) setAt(at + 1); else setAuto(false); }, !voice); return hush; }, [auto, at, voice, e, last]);
  const go = (i: number) => { setAuto(false); setAt(Math.max(0, Math.min(last, i))); };
  return <div>
    <Demo e={e} act={actOf(e.clip, at, n)} className="h-[min(23rem,44dvh)]" />
    <div className="p-4 pt-3 sm:p-5 sm:pt-3">
      <div className="flex items-center gap-1.5">{e.steps.map((_, i) => <button key={i} type="button" aria-label={`Step ${i + 1}`} aria-current={i === at ? 'step' : undefined} onClick={() => go(i)} className="press flex h-8 flex-1 items-center"><span className={cx('h-1.5 w-full rounded-full transition-colors', i <= at ? 'bg-train' : 'bg-well')} /></button>)}<IconButton icon={voice ? Volume2 : VolumeX} label={voice ? 'Turn the voice off' : 'Turn the voice on'} className="-my-2 -mr-2" onClick={() => setSettings({ voice: !voice })} /></div>
      <div className="mt-2 flex min-h-24 gap-4" aria-live="polite"><span className="big text-5xl text-train-t" aria-hidden>{at + 1}</span><p key={at} className="cue text-lg leading-snug font-medium text-pretty"><span className="sr-only">Step {at + 1}. </span>{e.steps[at]}</p></div>
      <div className="mt-3 flex items-center gap-2"><IconButton icon={ChevronLeft} label="Previous step" look="soft" disabled={at === 0} onClick={() => go(at - 1)} /><Button look={auto ? 'soft' : 'main'} icon={auto ? Square : Play} className="min-w-0 flex-1" onClick={() => { if (!auto && at === last) setAt(0); setAuto(!auto); }}>{auto ? 'Stop' : 'Talk me through it'}</Button><IconButton icon={ChevronRight} label="Next step" look="soft" disabled={at === last} onClick={() => go(at + 1)} /></div>
    </div>
  </div>;
}
function Mistakes({ e, bad }: { e: Exercise; bad: readonly Fault[] }) {
  const [id, setId] = useState(bad[0]!.id); const f = bad.find((x) => x.id === id) ?? bad[0]!;
  return <div className="p-3 sm:p-4">
    {bad.length > 1 && <div role="group" aria-label="Mistake" className="mb-3 flex flex-wrap gap-2">{bad.map((x) => <Chip key={x.id} on={x.id === f.id} onClick={() => setId(x.id)}>{x.wrong}</Chip>)}</div>}
    <div className="grid grid-cols-2 gap-3">{[true, false].map((wrong) => <div key={String(wrong)} className="min-w-0"><div className={cx('overflow-hidden rounded-2xl border-2', wrong ? 'border-crit/70' : 'border-good/70')}><Half key={f.id} e={e} fault={f} wrong={wrong} className="aspect-[3/4] sm:aspect-[7/8]" /></div><p className="mt-2.5 flex gap-2 leading-snug font-medium">{wrong ? <X size={19} strokeWidth={3} className="mt-px shrink-0 text-crit-t" aria-label="Wrong" /> : <Check size={19} strokeWidth={3} className="mt-px shrink-0 text-good-t" aria-label="Right" />}{wrong ? f.wrong : f.right}</p></div>)}</div>
  </div>;
}
