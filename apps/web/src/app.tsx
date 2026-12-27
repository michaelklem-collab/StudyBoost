import { Component, lazy, Suspense, useEffect, useState, type ReactNode } from 'react';
import { createBrowserRouter, createMemoryRouter, Link, NavLink, Outlet, ScrollRestoration, useLocation, useNavigate, useRouteError, type RouteObject } from 'react-router';
import { RouterProvider } from 'react-router/dom';
import { Activity, Apple, Dumbbell, Moon, Pause, Sparkles, Sun, Timer, TrendingUp, type LucideIcon } from 'lucide-react';
import { BADGES, BRAND, formatDuration, LEGAL_PAGES } from '@tensile/core';
import { Button, cx, Empty } from './ui/kit.tsx';
import { Avatar } from './ui/avatar.tsx';
import { Confirm, toast, Toasts } from './ui/sheet.tsx';
import { Wordmark } from './ui/logo.tsx';
import { live, show } from './lib/live.ts';
import { native } from './lib/native.ts';
import { elapsed, track } from './lib/gps.ts';
import { award } from './lib/plan.ts';
import { autoShare } from './lib/social.ts';
import { session, syncState } from './lib/session.ts';
import { hasSample, status, useProfile, watch } from './lib/store.ts';
import { useTick } from './lib/use.ts';
import { SERVER } from './lib/where.ts';
import { ConsentSheet } from './features/consent.tsx';
import { Today } from './features/today.tsx';
import { Onboarding } from './features/onboarding.tsx';

const LiveScreen = lazy(() => import('./features/live.tsx').then((m) => ({ default: m.LiveScreen })));
const NAV: { to: string; label: string; icon: LucideIcon; on: string; wash: string }[] = [
  { to: '/', label: 'Today', icon: Sun, on: 'text-ink', wash: 'bg-ink/12' }, { to: '/train', label: 'Train', icon: Dumbbell, on: 'text-train-t', wash: 'bg-train/20' }, { to: '/fuel', label: 'Fuel', icon: Apple, on: 'text-fuel-t', wash: 'bg-fuel/20' }, { to: '/recover', label: 'Recover', icon: Moon, on: 'text-recover-t', wash: 'bg-recover/22' }, { to: '/progress', label: 'Progress', icon: TrendingUp, on: 'text-sun-t', wash: 'bg-sun/22' },
];
const SIDE: { to: string; label: string; icon: LucideIcon }[] = [{ to: '/coach', label: 'Coach', icon: Sparkles }];
/** Who this is, at the foot of the side menu. */
function Me() {
  const p = useProfile(); const { me } = session.use();
  return <div className="mt-3 grid gap-2 border-t border-line pt-3"><NavLink to="/you" className={({ isActive }) => cx('press flex min-h-13 items-center gap-3 rounded-xl px-2.5', isActive ? 'bg-well' : '')}><Avatar name={p.name || 'You'} photo={p.photo} size={36} /><span className="min-w-0 flex-1"><span className="block truncate font-semibold">{p.name || 'You'}</span><span className="block truncate text-xs text-ink2">{me ? 'Profile and account' : 'Profile'}</span></span></NavLink>{SERVER && !me && <div className="grid grid-cols-2 gap-1.5"><Button size="sm" to="/login">Log in</Button><Button size="sm" look="main" to="/signup">Sign up</Button></div>}</div>;
}

function NowBar() {
  const l = live.use(); const t = track.use(); const at = useLocation().pathname; const go = useNavigate(); useTick(1000, !!l || !!t);
  if (l && !l.open) { const rest = l.rest ? Math.max(0, Math.ceil((l.rest.until - Date.now()) / 1000)) : 0; return <button type="button" onClick={() => show(true)} className="press flex w-full animate-rise items-center gap-3 rounded-2xl bg-ink px-4 py-3 text-left text-bg shadow-lift"><Dumbbell size={19} aria-hidden /><span className="min-w-0 flex-1 truncate font-semibold">{l.w.name}</span><span className="tick text-sm">{rest ? `Rest ${formatDuration(rest)}` : formatDuration((Date.now() - l.w.startedAt) / 1000)}</span></button>; }
  if (t && at !== '/train/record') return <button type="button" onClick={() => void go('/train/record')} className="press flex w-full animate-rise items-center gap-3 rounded-2xl bg-ink px-4 py-3 text-left text-bg shadow-lift">{t.state === 'paused' ? <Pause size={19} aria-hidden /> : <Activity size={19} aria-hidden />}<span className="flex-1 font-semibold">{t.state === 'paused' ? 'Recording paused' : 'Recording'}</span><span className="num text-sm">{formatDuration(elapsed(t))}</span></button>;
  return null;
}
function Shell() {
  const p = useProfile(); const l = live.use(); const path = useLocation().pathname;
  if (!p.onboardedAt && !path.startsWith('/reset') && !path.startsWith('/you/account') && !(LEGAL_PAGES as readonly string[]).includes(path.slice(1))) return <Onboarding />;
  const hue = ['train', 'fuel', 'recover'].find((x) => path.startsWith(`/${x}`)) ?? (/^\/(progress|goals)/.test(path) ? 'sun' : path.startsWith('/habits') ? 'habit' : 'train');
  return (
    <div className="relative isolate lg:pl-56">
      <div aria-hidden className="absolute inset-x-0 top-0 -z-10 h-[34rem] transition-colors" style={{ background: `radial-gradient(64rem 25rem at 50% -10rem, color-mix(in oklab, var(--${hue}) 38%, transparent), transparent)` }} />
      <a href="#main" className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-50 focus:rounded-xl focus:bg-ink focus:px-4 focus:py-2 focus:text-bg">Skip to content</a>
      <nav aria-label="Main" className="fixed inset-y-0 left-0 z-30 hidden w-56 flex-col border-r border-line bg-bg/80 px-3 py-5 lg:flex">
        <Link to="/" aria-label={BRAND.name} className="mb-7 flex min-h-9 items-center px-3"><Wordmark className="text-2xl" /></Link>
        <div className="grid gap-1">{[...NAV, ...SIDE.map((s) => ({ ...s, on: 'text-ink' }))].map((n) => <NavLink key={n.to} to={n.to} end={n.to === '/'} className={({ isActive }) => cx('press flex min-h-11 items-center gap-3 rounded-xl px-3 font-medium', isActive ? 'bg-well text-ink' : 'text-ink2 hov:text-ink')}>{({ isActive }) => <><n.icon size={20} className={isActive ? n.on : ''} aria-hidden />{n.label}</>}</NavLink>)}</div>
        <div className="mt-auto"><NowBar /><Me /></div>
      </nav>
      <main id="main" tabIndex={-1} className="pb-[calc(var(--dock)+1rem+var(--sab))] outline-none lg:pb-10"><Suspense fallback={<div className="boot" role="status" aria-label="Loading" />}><Outlet /></Suspense></main>
      <div className="fixed inset-x-0 bottom-0 z-30 lg:hidden">
        <div data-now className="px-3 pb-2 empty:hidden"><NowBar /></div>
        <nav aria-label="Main" className="safe-b border-t border-line bg-bg/88 backdrop-blur-xl"><div className="mx-auto flex max-w-xl">{NAV.map((n) => <NavLink key={n.to} to={n.to} end={n.to === '/'} className={({ isActive }) => cx('press flex min-h-16 flex-1 flex-col items-center justify-center gap-0.5 text-[0.6875rem] font-medium', isActive ? 'text-ink' : 'text-ink3')}>{({ isActive }) => <><span className={cx('grid h-8 w-14 place-items-center rounded-full transition-colors', isActive && n.wash)}><n.icon size={22} strokeWidth={isActive ? 2.4 : 2} className={isActive ? n.on : ''} aria-hidden /></span>{n.label}</>}</NavLink>)}</div></nav>
      </div>
      {l && <Suspense><LiveScreen /></Suspense>}
      <ScrollRestoration /><Watch />
    </div>
  );
}
/** Android's back button: close what is on top, then go back a page, then leave the app running in the background. */
function goBack() {
  const top = [...document.querySelectorAll<HTMLDialogElement>('dialog[open]')].at(-1);
  if (top) top.dispatchEvent(new Event('cancel', { cancelable: true }));
  else if ((history.state as { idx?: number } | null)?.idx) history.back();
  else if (location.pathname !== '/') void router.navigate('/', { replace: true });
  else void native?.minimise();
}
/** Work that belongs to the whole app: achievements, warnings, links from notifications. */
function Watch() {
  const go = useNavigate(); const s = syncState.use(); const { expired } = session.use();
  useEffect(() => {
    let t: ReturnType<typeof setTimeout>;
    const check = () => { clearTimeout(t); t = setTimeout(() => { if (hasSample()) return; const fresh = award(); for (const badge of fresh.slice(0, 2)) void autoShare({ type: 'badge', badge }); if (fresh.length) toast(fresh.length > 2 ? `${fresh.length} new achievements` : `Achievement: ${fresh.map((b) => BADGES.find((x) => x.id === b)?.name).join(', ')}`); }, 1500); };
    check(); return watch(['workouts', 'activities', 'foodLogs', 'sleep', 'checkins', 'wellness', 'habitLogs', 'goals', 'water'], check);
  }, []);
  useEffect(() => { const on = (e: MessageEvent<{ go?: string }>) => { if (e.data?.go?.startsWith('/')) void go(e.data.go); }; navigator.serviceWorker?.addEventListener('message', on); return () => navigator.serviceWorker?.removeEventListener('message', on); }, [go]);
  useEffect(() => { if (!status.persistent) toast('This device isn’t saving data. Entries will be lost when you close the app.', { bad: true }); }, []);
  useEffect(() => { if (expired) toast('You’ve been logged out. Log in again to keep syncing.', { bad: true }); }, [expired]);
  useEffect(() => { if (s.rejected.length) toast(`Couldn’t sync ${s.rejected.length} ${s.rejected.length === 1 ? 'item' : 'items'}. They’re still on this device.`, { bad: true }); }, [s.rejected.length]);
  return null;
}
const Broken = () => { const e = useRouteError(); console.error(e); return <Crash />; };
const Crash = () => <Empty icon={Timer} title="Something went wrong on this screen" action={<><Button look="main" onClick={() => location.reload()}>Reload</Button><Button onClick={() => { location.href = __PAGE__ ? '.' : '/'; }}>Go to Today</Button></>}>Your data is safe on this device. Reloading usually fixes it.</Empty>;
class Guard extends Component<{ children: ReactNode }, { bad: boolean }> { override state = { bad: false }; static getDerivedStateFromError() { return { bad: true }; } override render() { return this.state.bad ? <Crash /> : this.props.children; } }

const page = (path: string, get: () => Promise<Record<string, unknown>>, name: string): RouteObject => { const C = lazy(() => get().then((m) => ({ default: m[name] as React.ComponentType }))); return { path, element: <C /> }; };
const train = () => import('./features/train.tsx'); const lib = () => import('./features/library.tsx'); const hist = () => import('./features/history.tsx'); const plans = () => import('./features/plans.tsx');
const follow = () => import('./features/follow.tsx'); const fuel = () => import('./features/fuel.tsx'); const add = () => import('./features/food-add.tsx'); const cook = () => import('./features/recipes.tsx'); const rec = () => import('./features/recover.tsx');
const prog = () => import('./features/progress.tsx'); const you = () => import('./features/you.tsx'); const acct = () => import('./features/account.tsx'); const soc = () => import('./features/community.tsx'); const goals = () => import('./features/goals.tsx'); const integ = () => import('./features/integrations.tsx');
const door = (path: string, name: string): RouteObject => ({ element: <Suspense fallback={<div className="boot" role="status" aria-label="Loading" />}><Outlet /></Suspense>, errorElement: <Broken />, children: [page(path, acct, name)] });
const routes: RouteObject[] = [door('/login', 'LogIn'), door('/signup', 'SignUp'), door('/forgot', 'Forgot'), { element: <Shell />, errorElement: <Broken />, children: [
  { path: '/', element: <Today /> },
  page('/plan', () => import('./features/day.tsx'), 'MyPlan'),
  page('/coach', () => import('./features/coach.tsx'), 'Coach'),
  page('/train', train, 'Train'), page('/train/record', () => import('./features/record.tsx'), 'Record'), page('/train/camera', () => import('./features/camera.tsx'), 'CameraPage'), page('/train/running', () => import('./features/running.tsx'), 'Running'), page('/train/library', lib, 'Library'), page('/train/exercise/new', lib, 'NewExercise'), page('/train/exercise/:id', lib, 'ExercisePage'),
  page('/train/follow', follow, 'Follow'), page('/train/follow/edit/:id', follow, 'FollowEdit'), page('/train/follow/:id', follow, 'FollowPage'),
  page('/train/timer', () => import('./features/timer.tsx'), 'TimerPage'), page('/train/program', plans, 'ProgramPage'), page('/train/program/new', plans, 'ProgramNew'), page('/train/quick', plans, 'Quick'), page('/train/template/:id', plans, 'TemplatePage'),
  page('/train/history', hist, 'History'), page('/train/workout/:id', hist, 'WorkoutPage'), page('/train/activity/:id', hist, 'ActivityPage'),
  page('/fuel', fuel, 'Fuel'), page('/fuel/nutrients', fuel, 'Nutrients'), page('/fuel/add', add, 'FoodAdd'), page('/fuel/recipes', cook, 'Recipes'), page('/fuel/recipe/new', cook, 'RecipeNew'), page('/fuel/recipe/:id', cook, 'RecipePage'), page('/fuel/plan', cook, 'MealPlanner'), page('/fuel/groceries', cook, 'Groceries'),
  page('/recover', rec, 'Recover'), page('/recover/routine/:id', rec, 'RoutinePage'), page('/recover/breathe/:id', rec, 'Breathe'), page('/learn', rec, 'Learn'), page('/learn/:id', rec, 'ArticlePage'),
  page('/progress', prog, 'Progress'), page('/progress/report', prog, 'Report'), page('/progress/recap', () => import('./features/recap.tsx'), 'RecapPage'), page('/progress/photos', () => import('./features/photos.tsx'), 'Photos'), page('/progress/badges', prog, 'Badges'),
  page('/goals', goals, 'Goals'), page('/habits', goals, 'Habits'),
  page('/you', you, 'You'), page('/you/profile', you, 'ProfilePage'), page('/you/settings', you, 'SettingsPage'), page('/you/notifications', you, 'Notifications'), page('/you/privacy', you, 'Privacy'), page('/you/integrations', integ, 'Integrations'), page('/you/account', acct, 'Account'), page('/reset', acct, 'Reset'),
  ...LEGAL_PAGES.map((id) => page(`/${id}`, () => import('./features/legal.tsx'), 'Legal')), page('/community', soc, 'Community'), page('/community/friends', soc, 'Friends'), page('/community/groups/:id', soc, 'GroupPage'), page('/community/people/:id', soc, 'PersonPage'),
  { path: '*', element: <Empty title="Nothing here" action={<Button to="/" look="main">Go to Today</Button>}>That page doesn’t exist, or it has moved.</Empty> },
] }];
const router = __PAGE__ ? createMemoryRouter(routes) : createBrowserRouter(routes);

export function App() {
  const [fresh, setFresh] = useState<ServiceWorker | null>(null);
  useEffect(() => { native?.notices.onTap((url) => void router.navigate(url)); native?.onBack(goBack); }, []);
  useEffect(() => {
    if (__PAGE__ || __NATIVE__ || !import.meta.env.PROD || !('serviceWorker' in navigator)) return;
    let had = !!navigator.serviceWorker.controller;
    navigator.serviceWorker.addEventListener('controllerchange', () => { if (had) location.reload(); had = true; });
    void navigator.serviceWorker.register('/sw.js').then((r) => { const see = (w: ServiceWorker | null) => { if (!w) return; const on = () => { if (w.state === 'installed' && navigator.serviceWorker.controller) setFresh(w); }; w.addEventListener('statechange', on); on(); }; see(r.waiting ?? r.installing); r.addEventListener('updatefound', () => see(r.installing)); setInterval(() => void r.update().catch(() => undefined), 3_600_000); }).catch(() => undefined);
  }, []);
  return <Guard><RouterProvider router={router} />{fresh && <div className="fixed inset-x-0 top-[max(0.75rem,var(--sat))] z-50 flex justify-center px-4"><div className="flex animate-pop items-center gap-3 rounded-2xl bg-ink py-2 pr-2 pl-4 text-sm font-medium text-bg shadow-lift">A new version is ready.<button type="button" className="press min-h-9 rounded-xl bg-bg/12 px-3 font-semibold" onClick={() => fresh.postMessage('update')}>Update</button></div></div>}<ConsentSheet /><Confirm /><Toasts /></Guard>;
}
