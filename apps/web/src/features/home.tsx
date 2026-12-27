import { useMemo, useState, type ReactNode } from 'react';
import { Link } from 'react-router';
import { ArrowRight, Play, Plus, TrendingDown, TrendingUp, type LucideIcon } from 'lucide-react';
import { BRAND, EXERCISES, FOLLOW, followById, suggest, timeline, type Beat, type Performance } from '@tensile/core';
import { Button, cx, Segmented, type Tone } from '../ui/kit.tsx';
import { toast } from '../ui/sheet.tsx';
import { Wordmark } from '../ui/logo.tsx';
import { Demo } from '../figure/demo.tsx';
import { Lesson } from '../figure/lesson.tsx';
import { session } from '../lib/session.ts';
import { SERVER } from '../lib/where.ts';
import { find, today } from '../lib/use.ts';
import { unlockSound } from '../lib/device.ts';
import { Player } from './player.tsx';
import { FollowTile } from './posters.tsx';
import fuel from '../assets/site/fuel.webp';
import progress from '../assets/site/progress.webp';
import recover from '../assets/site/recover.webp';
import train from '../assets/site/train.webp';

const MOVES = [['back-squat', 'Squat'], ['kettlebell-swing', 'Swing'], ['pull-up', 'Pull-up'], ['push-up', 'Push-up']] as const;
const PANELS = [
  { name: 'Train', img: train, bg: '#f0713c', title: 'Walk in knowing what to do', text: 'A plan for every day, built from your goal, your kit and what you can do now. The figure leads each set, and the plan changes when you miss a session, sleep badly or get stronger.' },
  { name: 'Fuel', img: fuel, bg: '#23b394', title: 'Eat with a plan, not a rulebook', text: 'Take a picture of your plate and it names the dish. Plus 6,900 foods, 69 recipes and a week planner that writes the grocery list.' },
  { name: 'Recover', img: recover, bg: '#8f9df8', title: 'Know when to ease off', text: 'Sleep, soreness and stress add up to one readiness score, and you can see exactly how it was worked out.' },
  { name: 'Progress', img: progress, bg: '#e0ab3a', title: 'See what is changing', text: 'Strength trends, records, a weekly report, and progress photos that never leave your device. Nobody is ranked against anybody.' },
];
const wide = 'mx-auto w-full max-w-[77.5rem] px-5 sm:px-8';
const jump = (id: string) => document.getElementById(id)?.scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });

/** The same rule the training engine uses, open for anyone to try. */
function Reason() {
  const [reps, setReps] = useState<'8' | '10' | '12'>('12'); const [feel, setFeel] = useState<'easy' | 'right' | 'hard'>('right');
  const s = useMemo(() => { const n = Number(reps); const day = today(); const past = [{ day, at: 0, workoutId: 'x', feel, sets: [n, n, n].map((r) => ({ kg: 60, reps: r, rir: 2, done: true })) }] as unknown as Performance[]; return suggest(find('bench-press')!, { sets: 3, reps: [8, 12], rir: 2 } as Parameters<typeof suggest>[1], past, { units: 'metric', today: day }); }, [reps, feel]);
  const Icon: LucideIcon = s.kind === 'down' ? TrendingDown : TrendingUp;
  return <div className="face grid gap-6 rounded-[1.75rem] p-6 sm:p-8">
    <div><h3 className="text-lg">Bench press, last time</h3><p className="mt-1 text-ink2">Three sets at 60 kg. The plan asks for 8 to 12 reps.</p></div>
    <div className="grid gap-4 sm:grid-cols-2"><div><p className="mb-2 text-sm font-medium">You did</p><Segmented label="Reps last time" value={reps} onChange={setReps} options={[{ id: '8', label: '8 reps' }, { id: '10', label: '10' }, { id: '12', label: '12' }]} /></div><div><p className="mb-2 text-sm font-medium">It felt</p><Segmented label="How it felt" value={feel} onChange={setFeel} options={[{ id: 'easy', label: 'Easy' }, { id: 'right', label: 'Right' }, { id: 'hard', label: 'Hard' }]} /></div></div>
    <div aria-live="polite" className="rounded-2xl bg-train p-5 text-[#0b0c0e]"><p className="text-sm font-semibold">Today</p><p className="big mt-2 flex items-center gap-3 text-4xl"><Icon size={32} aria-hidden />{s.kg} kg for {s.reps}</p><p className="mt-3 text-base font-medium">{s.why}</p></div>
  </div>;
}
const Ask = ({ q, children }: { q: string; children: ReactNode }) => <details className="group border-t border-line2 py-1"><summary className="flex min-h-14 list-none items-center gap-4 text-lg font-semibold [&::-webkit-details-marker]:hidden"><span className="flex-1">{q}</span><Plus size={22} className="transition-transform group-open:rotate-45" aria-hidden /></summary><p className="max-w-[65ch] pb-5 text-base text-ink2">{children}</p></details>;

const HUES: Record<string, Tone> = { 'back-squat': 'train', 'kettlebell-swing': 'habit', 'pull-up': 'water', 'push-up': 'sun' };
const SHOWN = ['full-body-anywhere', 'quiet-cardio', 'strong-legs', 'core-circuit', 'boxing-rounds', 'glutes-on-the-mat', 'dumbbell-full-body', 'wake-up-flow'];
const TASTE = { work: 20, rest: 10, pause: 10, rounds: 1, warm: [], moves: ['bodyweight-squat', 'reverse-lunge', 'push-up', 'plank'], cool: [] };
const big = 'text-[clamp(2.1rem,4.6vw,3.6rem)] leading-[1.02]!'; const wideType = { fontStretch: '120%' };
/** The website's front page: what people see before they start. */
export function Home({ start, explore, busy }: { start: () => void; explore: () => void; busy: boolean }) {
  const [move, setMove] = useState<string>('back-squat'); const ex = find(move)!; const { me } = session.use(); const [learn, setLearn] = useState<string>('push-up');
  // Anyone can try a session from here. It is not saved, because there is nobody to save it for yet.
  const [run, setRun] = useState<{ title: string; beats: Beat[] } | null>(null); const go = (title: string, p: Parameters<typeof timeline>[0]) => { unlockSound(); setRun({ title, beats: timeline(p, find) }); };
  const top = 'press min-h-11 items-center rounded-full px-3.5 font-medium text-ink2 hov:text-ink';
  return <div className="text-base">
    <header className="sticky top-0 z-30 border-b border-line bg-bg/80 pt-[var(--sat)] backdrop-blur-xl"><div className={cx(wide, 'flex min-h-16 items-center gap-1')}>
      <button type="button" onClick={() => scrollTo({ top: 0, behavior: 'smooth' })} aria-label={`${BRAND.name}, back to the top`} className="press mr-auto flex min-h-11 items-center"><Wordmark className="text-[1.35rem]" /></button>
      <nav aria-label="Site" className="flex items-center">{([['along', 'Follow along'], ['learn', 'Learn a move'], ['features', 'What it does'], ['questions', 'Questions']] as const).map(([id, l]) => <button key={id} type="button" className={cx(top, 'hidden md:inline-flex')} onClick={() => jump(id)}>{l}</button>)}{SERVER && <Link to={me ? '/you/account' : '/login'} className="press inline-flex min-h-11 items-center rounded-full px-3.5 font-medium whitespace-nowrap text-ink2 hov:text-ink">{me ? 'My account' : 'Log in'}</Link>}</nav>
      <div className="ml-1">{SERVER && !me ? <Button look="main" size="sm" to="/signup">Sign up</Button> : <Button look="main" size="sm" onClick={start}>Start</Button>}</div></div></header>
    <main id="main">
      <div className="relative overflow-hidden"><div aria-hidden className="absolute inset-0 transition-colors duration-700" style={{ background: `radial-gradient(60% 75% at 72% 45%, color-mix(in oklab, var(--${HUES[move]}) 58%, var(--bg)), color-mix(in oklab, var(--${HUES[move]}) 12%, var(--bg)) 70%, var(--bg))`, maskImage: 'linear-gradient(#000 72%, #0000)' }} />
        <div className={cx(wide, 'relative grid items-center gap-2 pt-10 pb-10 lg:min-h-[min(50rem,calc(100dvh-4rem))] lg:grid-cols-[1.05fr_1fr] lg:gap-10 lg:py-6')}>
          <div className="animate-rise"><h1 className="text-[clamp(2.9rem,7.2vw,5.6rem)] leading-[0.96]!" style={wideType}>Press start. Move with it.</h1>
            <p className="mt-6 max-w-[34rem] text-lg text-ink2">A 3D coach does every exercise with you, says what’s next and counts you through. Your plan, your food and your rest live in the same place.</p>
            <div className="mt-8 flex flex-wrap gap-3"><Button look="main" size="lg" onClick={start}>Get started <ArrowRight size={18} aria-hidden /></Button><Button size="lg" icon={Play} onClick={() => go('Two-minute taster', TASTE)}>Try two minutes now</Button></div>
            <p className="mt-5 text-sm text-ink2">Free, and no account needed. {__PAGE__ ? 'What you enter stays in this browser.' : 'Your data stays on this device unless you sign up to sync it.'} <button type="button" disabled={busy} onClick={explore} className="press min-h-8 font-semibold text-ink underline underline-offset-4">Explore with sample data</button></p></div>
          <figure className="min-w-0"><Demo e={ex} className="h-[min(29rem,108vw)] lg:h-[min(40rem,68dvh)]" />
            <figcaption className="mt-3"><Segmented label="Exercise to show" value={move} onChange={setMove} options={MOVES.map(([id, label]) => ({ id, label }))} /></figcaption></figure>
        </div></div>
      <section id="along" className={cx(wide, 'scroll-mt-20 py-12 lg:py-20')}><div className="grid gap-5 lg:grid-cols-[1.2fr_1fr] lg:items-end lg:gap-16"><h2 className={big} style={wideType}>Pick one and start</h2><p className="text-lg text-ink2">{FOLLOW.length} sessions, from a four-minute desk break to a full workout. Tap one to do it right now, or make your own once you’re in.</p></div>
        <div className="mt-8 grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4 lg:grid-cols-4">{SHOWN.map((id) => followById(id)!).map((p) => <FollowTile key={p.id} p={p} onPick={(x) => go(x.name, x)} />)}</div></section>
      <section id="learn" className={cx(wide, 'grid scroll-mt-20 items-center gap-8 py-12 lg:grid-cols-2 lg:gap-16 lg:py-20')}><div><h2 className={big} style={wideType}>Never guess at your form</h2><p className="mt-5 max-w-[34rem] text-lg text-ink2">All {EXERCISES.length} exercises move, and you can turn them to see any side. Go through one a step at a time with the voice. Many also show the usual mistakes next to the right way.</p><div className="mt-6"><Segmented label="Exercise to learn" value={learn} onChange={setLearn} options={[{ id: 'push-up', label: 'Push-up' }, { id: 'deadlift', label: 'Deadlift' }, { id: 'back-squat', label: 'Squat' }]} /></div></div><Lesson e={find(learn)!} /></section>
      <section id="features" className={cx(wide, 'scroll-mt-20 py-12 lg:py-20')}><h2 className={cx(big, 'max-w-[18ch]')} style={wideType}>One place for the whole week</h2>
        <div className="mt-8 grid gap-4 md:grid-cols-2">{PANELS.map((p) => <article key={p.name} className="grid overflow-hidden rounded-[1.75rem] text-[#0b0c0e] sm:grid-cols-[1.1fr_1fr] md:grid-cols-1 lg:grid-cols-[1.1fr_1fr]" style={{ background: p.bg }}><div className="p-6 sm:p-8"><h3 className="text-[1.7rem] leading-[1.08]!">{p.title}</h3><p className="mt-3 font-medium">{p.text}</p></div><div className="h-80 px-8 sm:h-[25rem] sm:pt-8 sm:pl-0 md:px-8 md:pt-0 lg:pt-8 lg:pl-0"><img src={p.img} width={780} height={1600} loading="lazy" alt={`The ${p.name} screen, filled with sample data`} className="mx-auto w-full max-w-72 rounded-t-[1.6rem] border-[5px] border-b-0 border-[#0b0c0e] shadow-[0_24px_60px_-20px_#0009]" /></div></article>)}</div></section>
      <section className={cx(wide, 'grid items-center gap-8 py-12 lg:grid-cols-2 lg:gap-16 lg:py-20')}><div><h2 className={big} style={wideType}>It tells you why</h2><p className="mt-5 max-w-[34rem] text-lg text-ink2">Change what happened last time and watch the suggestion change with it. This is the same rule that runs in your workouts, not a mock-up.</p></div><Reason /></section>
      <section id="questions" className={cx(wide, 'grid scroll-mt-20 gap-6 py-12 lg:grid-cols-[1fr_1.6fr] lg:gap-16 lg:py-20')}><h2 className={big} style={wideType}>Questions</h2><div className="border-b border-line2">
        <Ask q="What happens to my data?">{SERVER ? 'It is saved on your device. If you make an account, it is also kept on our server so your other devices stay in step. There are no ads and no trackers, and nothing is sold. You can export or delete all of it yourself.' : 'It is saved in this browser and nowhere else. There are no ads and no trackers. You can export or delete all of it yourself.'}</Ask>
        <Ask q="What does it cost?">Nothing. Everything here is free to use, and nothing is locked.</Ask>
        {SERVER && <Ask q="Do I need an account?">No. Everything works without one and stays on your device. Sign up when you want a backup, a second device or friends to train with.</Ask>}
        <Ask q="How do food photos work?">Take a picture and the app names the dish on your own device, without sending the photo anywhere. You check it, choose how much you had, and it goes in your diary. It can’t weigh food or spot allergens.</Ask>
        <Ask q="Do I need equipment?">No. Tell it what you have, even if that’s nothing, and it only suggests exercises you can do.</Ask>
        <Ask q="Does it work with my watch?">Not live. You can bring in an Apple Health export, GPX, TCX and FIT files from most watches, and your history from Strong or Hevy. A Bluetooth heart-rate strap connects directly in Chrome and Edge.</Ask>
        {!__PAGE__ && <Ask q="Can I have it on my phone?">Yes. Open this site in your phone’s browser and choose Add to Home Screen. It opens like an app and works without a connection.</Ask>}
        <Ask q="Is it safe for me?">It gives general information and is not a medical device. If you are pregnant, injured or have a health condition, ask a doctor before starting something new.</Ask></div></section>
      <section className={cx(wide, 'pb-14 lg:pb-24')}><div className="grid items-center gap-6 overflow-hidden rounded-[2rem] bg-[#f0713c] p-7 text-[#0b0c0e] sm:p-12 lg:grid-cols-[1.4fr_auto]"><h2 className={big} style={wideType}>Your first session can be today</h2><button type="button" onClick={start} className="press inline-flex min-h-14 items-center justify-center gap-2 rounded-full bg-[#0b0c0e] px-8 text-lg font-semibold text-white">Make my plan <ArrowRight size={20} aria-hidden /></button></div></section>
    </main>
    <footer className="border-t border-line bg-raise pb-[var(--sab)]"><div className={cx(wide, 'flex flex-wrap items-center gap-x-8 gap-y-4 py-10')}><div className="mr-auto"><Wordmark className="text-2xl" /><p className="mt-2 text-ink2">{BRAND.tagline}</p></div>{[['privacy', 'Privacy'], ['terms', 'Terms'], ['delete-account', 'Delete my data'], ['support', 'Support']].map(([id, l]) => <Link key={id} to={`/${id}`} className="press inline-flex min-h-11 items-center text-ink2 hov:text-ink">{l}</Link>)}</div></footer>
    {run && <Player title={run.title} beats={run.beats} plain counts={() => true} onClose={() => setRun(null)} onEnd={() => { setRun(null); toast('Nice work. Get started and the next one is saved for you.'); }} />}
  </div>;
}
