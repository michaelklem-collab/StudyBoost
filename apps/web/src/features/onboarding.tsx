import { lazy, Suspense, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router';
import { ArrowRight, BatteryCharging, Check, ChevronLeft, Dumbbell, Footprints, Gauge, HeartPulse, Salad, StretchHorizontal, Trophy, type LucideIcon } from 'lucide-react';
import { ALLERGENS, ALLERGEN_LABEL, BRAND, DAY_TIME_INFO, DIETS, DIET_LABEL, EQUIPMENT, EQUIPMENT_LABEL, EQUIPMENT_PRESETS, EXPERIENCE, GOALS, GOAL_INFO, goalIdeas, goalPlan, planHabits, WEEKDAYS, WEEKDAYS_SHORT, type Goal, type Profile } from '@tensile/core';
import { sampleData } from '@tensile/core/model/sample.ts';
import { Button, Card, Chips, cx, Field, IconButton, Input, List, Note, NumInput, Pick, Segmented, Slider, Toggle, Unit, Why } from '../ui/kit.tsx';
import { Wordmark } from '../ui/logo.tsx';
import { Thumb } from '../figure/demo.tsx';
import { addSample, profile, setProfile, setSettings, settings, useSettings } from '../lib/store.ts';
import { askPermission, permission } from '../lib/notify.ts';
import { session } from '../lib/session.ts';
import { Careful, Enjoy, Everyday, Focus, Hurdles, Joints, Lately, Sleep, Starting, When } from './answers.tsx';
import { adoptProgram, buildProgram, habitFrom, startGoal } from '../lib/plan.ts';
import { SERVER } from '../lib/where.ts';
import { find, fmtFor, plural, today, year } from '../lib/use.ts';

export const GOAL_ICON: Record<Goal, LucideIcon> = { muscle: Dumbbell, strength: Trophy, endurance: HeartPulse, mobility: StretchHorizontal, active: Footprints, performance: Gauge, eating: Salad, recovery: BatteryCharging };
export const LEVEL_NOTE = { beginner: 'New to it, or coming back after a long break', intermediate: 'Training regularly for six months or more', advanced: 'Years of consistent, structured training' };
export const HeightWeight = ({ p, set }: { p: Partial<Profile>; set: (d: Partial<Profile>) => void }) => {
  const u = useSettings().units; const f = fmtFor(u); const inches = p.heightCm ? p.heightCm / 2.54 : undefined;
  return <div className={cx('grid gap-3', u === 'metric' ? 'grid-cols-2' : 'grid-cols-[3fr_2fr]')}>
    {u === 'metric' ? <Field label="Height">{(a) => <Unit unit="cm"><NumInput {...a} value={p.heightCm} onChange={(v) => set({ heightCm: v })} /></Unit>}</Field>
      : <Field label="Height">{(a) => <div className="grid grid-cols-2 gap-1.5 [&_input]:pr-8 [&_input]:pl-3 [&_input+span]:right-3"><Unit unit="ft"><NumInput {...a} step={1} value={inches === undefined ? undefined : Math.floor(Math.round(inches) / 12)} onChange={(v) => set({ heightCm: v === undefined ? undefined : (v * 12 + ((inches ?? 0) % 12)) * 2.54 })} /></Unit><Unit unit="in"><NumInput aria-label="Inches" step={1} value={inches === undefined ? undefined : Math.round(inches) % 12} onChange={(v) => set({ heightCm: ((Math.floor((inches ?? 0) / 12) * 12) + (v ?? 0)) * 2.54 })} /></Unit></div>}</Field>}
    <Field label="Weight">{(a) => <Unit unit={f.kgUnit}><NumInput {...a} value={p.weightKg === undefined ? undefined : Math.round(f.fromKg(p.weightKg) * 10) / 10} onChange={(v) => set({ weightKg: v === undefined ? undefined : f.toKg(v) })} /></Unit>}</Field>
  </div>;
};
/** Drops half-typed or implausible numbers rather than refusing to continue. */
export const sane = (p: Partial<Profile>): Partial<Profile> => ({ ...p, heightCm: p.heightCm && p.heightCm >= 90 && p.heightCm <= 250 ? Math.round(p.heightCm * 10) / 10 : undefined, weightKg: p.weightKg && p.weightKg >= 25 && p.weightKg <= 400 ? Math.round(p.weightKg * 100) / 100 : undefined });

/** Visitors to the website get a front page. The phone apps open straight into a short welcome. */
const Home = __NATIVE__ ? null : lazy(() => import('./home.tsx').then((m) => ({ default: m.Home })));

const LAST = 11;
export function Onboarding() {
  const [q] = useSearchParams(); const [step, setStep] = useState(q.has('start') ? 1 : 0); const [p, setP] = useState<Profile>(() => ({ ...profile(), goals: [], equipment: [] })); const set = (d: Partial<Profile>) => setP((x) => ({ ...x, ...d })); const ask = { p, set };
  const [kit, setKit] = useState<string>(''); const [seed, setSeed] = useState(1); const [skip, setSkip] = useState<string[]>([]); const u = useSettings().units; const minAge = session.use().config?.minAge ?? 13; const [busy, setBusy] = useState(false); const [aims, setAims] = useState<string[] | null>(null); const [why, setWhy] = useState(''); const [snap, setSnap] = useState(false);
  const old = p.birthYear === undefined ? undefined : year() - p.birthYear; const young = old !== undefined && old < minAge; const minor = old !== undefined && old < 18;
  const goal = p.goals[0] ?? 'active'; const ready = [true, p.goals.length > 0, old !== undefined && !young && old < 110, true, true, kit !== '', p.days.length > 0, true, true, true, true, true][step]!;
  const program = useMemo(() => (step === LAST ? buildProgram({ ...p, ...sane(p) }, goal, { seed }) : null), [step, seed]); // eslint-disable-line react-hooks/exhaustive-deps
  const habits = useMemo(() => planHabits(goal, goalPlan(goal, p, minor)).slice(0, 3), [goal, p, minor]);
  const ideas = useMemo(() => goalIdeas(p, u), [p, u]); const picked = ideas.filter((x) => (aims ?? [ideas[0]!.id]).includes(x.id));
  const done = (withPlan: boolean) => {
    setProfile({ ...p, ...sane(p), onboardedAt: Date.now() });
    const at = DAY_TIME_INFO[p.when ?? 'evening'].at; const forget = p.hurdle === 'forget';
    setSettings({ ...(p.hurdle === 'unsure' ? { guide: true, voice: true } : {}), ...(snap && !minor ? { photoDays: 28 } : {}), ...(forget || p.when ? { notices: { ...settings().notices, workout: { ...settings().notices.workout, on: true, at } } } : {}) });
    if (withPlan && program) adoptProgram(program);
    habits.filter((h) => !skip.includes(h.name)).forEach(habitFrom);
    picked.forEach((x, i) => startGoal(x.goal, x.measure, x.title, { weeks: x.weeks, ...(why.trim() && !i ? { why: why.trim() } : {}) }));
    if (forget && permission() === 'default') void askPermission();
  };
  const explore = () => { setBusy(true); void addSample(sampleData(today(), Date.now())); }; const start = () => { setStep(1); scrollTo(0, 0); };
  if (step === 0 && Home) return <Suspense fallback={<div className="boot" role="status" aria-label="Loading" />}><Home start={start} explore={explore} busy={busy} /></Suspense>;
  if (step === 0) return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col justify-between px-6 pt-[max(3rem,var(--sat))] pb-[max(2rem,var(--sab))]">
      <Wordmark className="text-2xl" />
      <div className="grid animate-rise gap-5 py-10">
        <div className="flex gap-2 overflow-hidden" aria-hidden>{['back-squat', 'pull-up', 'kettlebell-swing'].map((id) => <Thumb key={id} e={find(id)} size={112} className="rounded-3xl" />)}</div>
        <h1 className="text-[2.6rem]">Train, eat and rest with a plan that <span className="heat-text">explains itself</span></h1>
        <p className="text-lg text-ink2">Answer a few questions and get a programme you can start today. Change anything, any time.</p>
      </div>
      <div className="grid gap-2.5"><Button look="main" size="lg" onClick={start}>Get started <ArrowRight size={18} aria-hidden /></Button>
        <Button size="lg" busy={busy} onClick={explore}>Explore with sample data</Button>
        {SERVER && <div className="grid grid-cols-2 gap-2"><Button to="/login">Log in</Button><Button to="/signup">Sign up</Button></div>}
        <p className="mt-1 text-center text-xs text-ink3">No account needed. {SERVER ? 'Your data stays on this device unless you sign up to sync it.' : 'Your data stays on this phone.'}</p></div>
    </main>
  );
  const titles = ['', 'What are you here for?', 'A little about you', 'How active are you now?', 'What can you do today?', 'What can you train with?', 'When do you want to train?', 'What makes it work for you?', 'Let’s keep it safe', 'How do you eat?', 'What do you want to reach?', 'Here’s your plan'];
  const notes = ['', 'Choose up to three. The first one shapes your programme.', 'This sets your starting point. You can change it later.', 'So the first week isn’t too much, or too little.', 'A rough guess is fine. Skip anything you don’t know.', 'Exercises are only suggested when you have the kit.', 'Start with what you can keep up on a busy week.', 'Your plan bends around this. Skip what doesn’t fit.', 'Tell us what to leave out.', 'Recipes and meal plans will always respect this.', 'Pick up to three. Your progress fills in from what you log.', program ? `${program.weeks} weeks, ${plural(program.sessions.length, 'session')} a week` : ''];
  return (
    <main className="mx-auto flex min-h-dvh max-w-xl flex-col px-5 pt-[max(0.75rem,var(--sat))]">
      <div className="flex items-center gap-3 py-2"><IconButton icon={ChevronLeft} size={24} className="-ml-2.5" label="Back" onClick={() => setStep(step - 1)} /><div role="progressbar" aria-label="Setup" aria-valuenow={step} aria-valuemin={0} aria-valuemax={LAST} className="h-1.5 flex-1 overflow-hidden rounded-full bg-well"><div className="h-full rounded-full bg-ink transition-[width] duration-500" style={{ width: `${(step / LAST) * 100}%` }} /></div><span className="num w-11 text-right text-sm text-ink3">{step}/{LAST}</span></div>
      <div key={step} className="flex-1 animate-rise pt-4 pb-32">
        <h1>{titles[step]}</h1><p className="mt-1.5 mb-6 text-ink2">{notes[step]}</p>
        {step === 1 && <div className="grid gap-2.5 sm:grid-cols-2">{GOALS.map((g) => <Pick key={g} multi icon={GOAL_ICON[g]} on={p.goals.includes(g)} title={`${GOAL_INFO[g].label}${p.goals[0] === g && p.goals.length > 1 ? ' (main)' : ''}`} note={GOAL_INFO[g].blurb} onClick={() => set({ goals: p.goals.includes(g) ? p.goals.filter((x) => x !== g) : p.goals.length < 3 ? [...p.goals, g] : p.goals })} />)}</div>}
        {step === 2 && <div className="grid gap-5">
          <div className="grid grid-cols-2 gap-3"><Field label="First name (optional)">{(a) => <Input {...a} autoComplete="given-name" maxLength={40} value={p.name} onChange={(e) => set({ name: e.target.value })} />}</Field><Field label="Year of birth">{(a) => <NumInput {...a} step={1} maxLength={4} placeholder="e.g. 1994" value={p.birthYear && p.birthYear > 1900 ? p.birthYear : undefined} onChange={(v) => set({ birthYear: v && v > 1900 && v <= year() ? v : undefined })} />}</Field></div>
          {young && <Note tone="warn">You need to be at least {minAge} to use {BRAND.name}.</Note>}
          <Segmented label="Units" value={u} onChange={(units) => setSettings({ units })} options={[{ id: 'metric', label: 'Kilograms, kilometres' }, { id: 'imperial', label: 'Pounds, miles' }]} />
          {(old === undefined || old >= 18) && <><HeightWeight p={p} set={set} /><Segmented label="Sex, for the energy estimate" value={p.sex} onChange={(sex) => set({ sex })} options={[{ id: 'female', label: 'Female' }, { id: 'male', label: 'Male' }, { id: 'unspecified', label: 'Rather not say' }]} /><p className="-mt-2 text-[0.8125rem] text-ink3">Optional. Only used to estimate energy and protein guides. There are no weight targets here.</p></>}
        </div>}
        {step === 3 && <div className="grid gap-7"><div role="radiogroup" aria-label="Experience" className="grid gap-2.5">{EXPERIENCE.map((x) => <Pick key={x} on={p.experience === x} title={x[0]!.toUpperCase() + x.slice(1)} note={LEVEL_NOTE[x]} onClick={() => set({ experience: x })} />)}</div><Lately {...ask} /><Everyday {...ask} /></div>}
        {step === 4 && <Starting {...ask} />}
        {step === 5 && <div className="grid gap-3"><div role="radiogroup" aria-label="Equipment" className="grid gap-2.5">{EQUIPMENT_PRESETS.map((x) => <Pick key={x.id} on={kit === x.id} title={x.label} note={x.blurb} onClick={() => { setKit(x.id); set({ equipment: x.items }); }} />)}</div>{kit && <Why title="Fine-tune the list"><Chips label="Equipment" value={p.equipment} onChange={(equipment) => set({ equipment })} options={EQUIPMENT.map((id) => ({ id, label: EQUIPMENT_LABEL[id] }))} /></Why>}</div>}
        {step === 6 && <div className="grid gap-7">
          <div role="group" aria-label="Training days" className="grid grid-cols-7 gap-1.5">{WEEKDAYS_SHORT.map((d, i) => <button key={d} type="button" aria-pressed={p.days.includes(i)} onClick={() => set({ days: p.days.includes(i) ? p.days.filter((x) => x !== i) : [...p.days, i].sort() })} className={cx('press grid aspect-[4/5] place-items-center rounded-2xl text-sm font-semibold', p.days.includes(i) ? 'bg-ink text-bg' : 'bg-well text-ink2')}><span aria-hidden>{d}</span><span className="sr-only">{WEEKDAYS[i]}</span></button>)}</div>
          {p.days.length > 5 && <Note>Six or seven days leaves little room to recover. Most people make better progress on three to five.</Note>}
          <div><div className="mb-1 flex items-baseline justify-between"><span className="font-medium">Time per session</span><span className="big text-2xl">{p.minutes} min</span></div><Slider label="Minutes per session" min={15} max={100} step={5} value={p.minutes} onChange={(minutes) => set({ minutes })} text={`${p.minutes} minutes`} /></div>
          <When {...ask} />
        </div>}
        {step === 7 && <div className="grid gap-7"><Enjoy {...ask} /><Focus {...ask} /><Hurdles {...ask} /></div>}
        {step === 8 && <div className="grid gap-7"><Joints {...ask} /><Careful {...ask} /><Sleep {...ask} /></div>}
        {step === 9 && <div className="grid gap-7"><div role="radiogroup" aria-label="Way of eating" className="grid grid-cols-2 gap-2.5">{DIETS.map((x) => <Pick key={x} on={p.diet === x} title={DIET_LABEL[x]} onClick={() => set({ diet: x })} />)}</div><div><p className="mb-2 font-medium">Allergies</p><Chips label="Allergies" value={p.allergens} onChange={(allergens) => set({ allergens })} options={ALLERGENS.map((id) => ({ id, label: ALLERGEN_LABEL[id] }))} /></div><div><p className="mb-2 font-medium">Food budget</p><Segmented label="Food budget" value={p.budget} onChange={(budget) => set({ budget })} options={[{ id: 'any', label: 'No preference' }, { id: 'low', label: 'Keep it low-cost' }]} /></div></div>}
        {step === 10 && <div className="grid gap-7"><div className="grid gap-2.5">{ideas.map((x) => { const on = picked.includes(x); return <Pick key={x.id} multi on={on} title={x.title} note={`${x.note}. ${x.measure.type === 'sessions' ? '' : `Give it ${x.weeks} weeks.`}`.trim()} onClick={() => { const now = picked.map((y) => y.id); setAims(on ? now.filter((y) => y !== x.id) : now.length < 3 ? [...now, x.id] : now); }} />; })}</div>
          {picked.length > 0 && <Field label="Why does this matter to you? (optional)" note="You’ll see it next to your goal on the days it’s hard to start">{(a) => <Input {...a} maxLength={200} value={why} placeholder="To keep up with my kids" onChange={(e) => setWhy(e.target.value)} />}</Field>}
          {!minor && <List><Toggle title="Keep progress photos" note="A reminder every 4 weeks. Photos stay on this device and nobody else sees them" on={snap} onChange={setSnap} /></List>}</div>}
        {step === 11 && program && <div className="grid gap-3">
          {program.sessions.map((s) => <Card key={s.id} className="flex items-center gap-3.5"><div className="w-11 text-center"><div className="text-sm font-semibold text-train-t">{WEEKDAYS_SHORT[s.weekday]}</div><div className="num text-xs text-ink3">{s.minutes} min</div></div><div className="min-w-0 flex-1"><h2 className="text-base">{s.name}</h2><p className="truncate text-[0.8125rem] text-ink2">{s.slots.map((x) => find(x.ex)?.name).join(', ')}</p></div><div className="hidden gap-1 xs:flex">{s.slots.slice(0, 2).map((x) => <Thumb key={x.id} e={find(x.ex)} size={44} />)}</div></Card>)}
          <Card><h2 className="mb-3 text-base">What your answers changed</h2><ul className="grid gap-2 text-sm text-ink2">{program.why.map((w) => <li key={w} className="flex gap-2.5"><Check size={17} className="mt-0.5 shrink-0 text-train-t" aria-hidden />{w}</li>)}</ul></Card>
          <Button look="line" onClick={() => setSeed(seed + 1)}>Show me different exercises</Button>
          {habits.length > 0 && <div className="mt-4"><p className="mb-2.5 font-medium">Small habits to go with it</p><div className="grid gap-2">{habits.map((h) => <Pick key={h.name} multi on={!skip.includes(h.name)} title={h.name} note={h.why} onClick={() => setSkip(skip.includes(h.name) ? skip.filter((x) => x !== h.name) : [...skip, h.name])} />)}</div></div>}
        </div>}
      </div>
      <div className="fixed inset-x-0 bottom-0 bg-linear-to-t from-bg via-bg/95 to-transparent pt-8 pb-[max(1.25rem,var(--sab))]"><div className="mx-auto grid max-w-xl gap-1 px-5">{step < LAST ? <Button look="main" size="lg" disabled={!ready} onClick={() => { setStep(step + 1); scrollTo(0, 0); }}>Continue</Button> : <><Button look="main" size="lg" onClick={() => done(true)}>Start this plan</Button><Button look="ghost" onClick={() => done(false)}>Skip the plan for now</Button></>}</div></div>
    </main>
  );
}
