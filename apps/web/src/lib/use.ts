import { useEffect, useMemo, useState, useSyncExternalStore } from 'react';
import {
  ageOf, dailyTargets, EXERCISES, exerciseById, formatDistance, formatPace, formatVolume, formatWater, formatWeight, kgToDisplay, displayToKg, weightUnit, distanceUnit, metersToDisplay, displayToMeters, toDay,
  type CollectionName, type CustomExercise, type Data, type Day, type Equipment, type Exercise, type FoodTable, type LoadKind, type Pattern, type Prefs, type Units,
} from '@tensile/core';
import { all, one, profile, settings, useAll, useProfile, useSettings, version, watch } from './store.ts';
import { signal } from './signal.ts';

/* Time */
const clock = signal(Date.now());
if (typeof document !== 'undefined') { setInterval(() => clock.set(Date.now()), 30_000); document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible') clock.set(Date.now()); }); }
const todayNow = () => toDay(clock.get());
export const useToday = (): Day => useSyncExternalStore(clock.on, todayNow);
/** The time, refreshed about twice a minute. */
export const useNow = () => clock.use();
export const today = () => toDay(Date.now());
/** Re-renders every `ms` while `on`. */
export function useTick(ms: number, on = true) { const [, set] = useState(0); useEffect(() => { if (!on) return; const t = setInterval(() => set((n) => n + 1), ms); return () => clearInterval(t); }, [ms, on]); return Date.now(); }
export function useMedia(q: string) { return useSyncExternalStore((f) => { const m = matchMedia(q); m.addEventListener('change', f); return () => m.removeEventListener('change', f); }, () => matchMedia(q).matches); }
export const useCalm = () => useMedia('(prefers-reduced-motion: reduce)');

/* Exercises: the library plus the person's own */
const LOAD: [Equipment, LoadKind][] = [['barbell', 'bar'], ['ez-bar', 'bar'], ['trap-bar', 'bar'], ['smith', 'bar'], ['dumbbell', 'dumbbell'], ['kettlebell', 'kettlebell'], ['cable', 'stack'], ['machine', 'stack']];
const twin = (p: string) => EXERCISES.find((e) => e.pattern === p && e.staple) ?? EXERCISES.find((e) => e.pattern === p) ?? EXERCISES[0]!;
export const fromCustom = (c: CustomExercise & { id: string }): Exercise => {
  const like = twin(c.pattern);
  return {
    id: c.id, name: c.name, aliases: [], pattern: like.pattern as Pattern, track: c.track, load: LOAD.find(([k]) => c.needs.includes(k))?.[1] ?? 'body', needs: c.needs, primary: c.primary, secondary: c.secondary, level: 1, tier: like.tier, unilateral: c.unilateral, bodyShare: 0,
    steps: c.note ? [c.note] : [], mistakes: [], tips: [], easier: '', safer: [], stress: [], goals: like.goals, clip: like.clip, staple: false, custom: true,
  };
};
let libKey = -1; let lib: readonly Exercise[] = EXERCISES; let customs = new Map<string, Exercise>();
export const library = (): readonly Exercise[] => {
  const v = version('customExercises');
  if (v !== libKey) { libKey = v; const mine = all('customExercises').map(fromCustom); customs = new Map(mine.map((e) => [e.id, e])); lib = mine.length ? [...EXERCISES, ...mine] : EXERCISES; }
  return lib;
};
export const find = (id: string): Exercise | undefined => { library(); return exerciseById(id) ?? customs.get(id); };
export const useLibrary = () => { useAll('customExercises'); return library(); };
export const prefs = (): Prefs => { const p = all('exercisePrefs'); return { favourites: new Set(p.filter((x) => x.fav).map((x) => x.id)), hidden: new Set(p.filter((x) => x.hidden).map((x) => x.id)), known: new Set(all('workouts').flatMap((w) => w.exercises.map((x) => x.ex))) }; };

/* Everything the insight engines read, as one stable object */
const PARTS: CollectionName[] = ['profile', 'settings', 'workouts', 'activities', 'foodLogs', 'water', 'sleep', 'checkins', 'habits', 'habitLogs', 'goals', 'metrics', 'wellness', 'programs', 'badges', 'customExercises'];
let snapKey = ''; let snap: Data | undefined;
export const data = (): Data => {
  const key = PARTS.map(version).join();
  if (!snap || key !== snapKey) {
    snapKey = key;
    snap = { profile: profile(), settings: settings(), workouts: all('workouts'), activities: all('activities'), foodLogs: all('foodLogs'), water: all('water'), sleep: all('sleep'), checkins: all('checkins'), habits: all('habits'), habitLogs: all('habitLogs'), goals: all('goals'), metrics: all('metrics'), wellness: all('wellness'), programs: all('programs'), badges: all('badges'), find };
  }
  return snap;
};
const watchData = (f: () => void) => watch(PARTS, f);
export const useData = (): Data => useSyncExternalStore(watchData, data);
export const year = () => new Date().getFullYear();
export const age = () => ageOf(profile(), year());
export const isMinor = () => { const a = age(); return a !== undefined && a < 18; };
export const useTargets = () => { const p = useProfile(); const s = useSettings(); return useMemo(() => dailyTargets(p, s, year()), [p, s]); };
export const activeProgram = () => all('programs').find((p) => p.status === 'active');
export const useProgram = () => useAll('programs').find((p) => p.status === 'active');
export const waterOn = (day: Day) => all('water').filter((w) => w.day === day).reduce((n, w) => n + w.ml, 0);
export const has = (id: string) => one('exercisePrefs', id)?.fav === true;

/* Units */
export const fmtFor = (u: Units) => ({
  u, weight: (kg: number) => formatWeight(kg, u), volume: (kg: number) => formatVolume(kg, u), distance: (m: number) => formatDistance(m, u), pace: (m: number, s: number) => formatPace(m, s, u), water: (ml: number) => formatWater(ml, u),
  kgUnit: weightUnit(u), distUnit: distanceUnit(u), fromKg: (kg: number) => Math.round(kgToDisplay(kg, u) * 100) / 100, toKg: (v: number) => displayToKg(v, u), fromM: (m: number) => Math.round(metersToDisplay(m, u) * 100) / 100, toM: (v: number) => displayToMeters(v, u),
});
export type Fmt = ReturnType<typeof fmtFor>;
const FMT = { metric: fmtFor('metric'), imperial: fmtFor('imperial') };
export const useFmt = (): Fmt => FMT[useSettings().units];
export const fmt = (): Fmt => FMT[settings().units];

/* The big food table, fetched the first time someone searches */
const foods = signal<FoodTable | null>(null);
let getting: Promise<void> | undefined;
export const loadFoods = () => (getting ??= fetch(`${import.meta.env.BASE_URL}data/foods.json`).then(async (r) => { if (!r.ok) throw new Error(); foods.set((await r.json()) as FoodTable); }).catch(() => { getting = undefined; }));
export const useFoodTable = () => { useEffect(() => { void loadFoods(); }, []); return foods.use(); };
export const foodTable = () => foods.get();
export const plural = (n: number, one: string, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
export const cap = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);
