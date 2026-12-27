import {
  adjustSession, formatDuration, loadStepKg, newId, pairAccessories, performances, phaseOn, prsFor, recordsOf, readiness, slotForWeek, suggest, toDay, warmupSets, type AdjustKind, type Exercise, type Program, type ProgramSession, type SetEntry, type Slot, type Target, type Workout, type WorkoutExercise,
} from '@tensile/core';
import { chime, haptic, unlockSound } from './device.ts';
import { kvGet, kvSet } from './idb.ts';
import { signal } from './signal.ts';
import { all, one, profile, put, settings } from './store.ts';
import { data, find, library, today } from './use.ts';
import { native } from './native.ts';
import { notifyNow, restAlert, restText } from './notify.ts';

/** The workout in progress. It is saved to this device after every change, so closing the app loses nothing. */
export interface Rest { from: number; until: number; label: string }
export interface Live { id: string; w: Workout; rest?: Rest | undefined; /** Whether its screen is showing. */ open: boolean; hr?: number[]; light?: boolean; /** One move at a time with the figure, rather than the list. */ guide?: boolean; /** The warm-up is done or skipped. */ warmed?: boolean }
export const live = signal<Live | null>(null);

// Every change is stored at once: phones close background apps without warning.
live.on(() => { void kvSet('live', live.get() ?? undefined); });
export const resume = async () => { native?.onActive((on) => restAlert(on ? undefined : live.get()?.rest)); restAlert(); const l = await kvGet<Live>('live'); if (l && one('workouts', l.id)?.endedAt) { void kvSet('live', undefined); return; } if (l && !live.get()) { live.set({ ...l, open: false, rest: l.rest && l.rest.until > Date.now() ? l.rest : undefined }); schedule(); } };
const edit = (fn: (l: Live) => Live) => live.set((l) => (l ? fn(l) : l));
const editEx = (id: string, fn: (x: WorkoutExercise) => WorkoutExercise) => edit((l) => ({ ...l, w: { ...l.w, exercises: l.w.exercises.map((x) => (x.id === id ? fn(x) : x)) } }));

export const readyScore = () => { const p = profile(); return readiness({ today: today(), sleepGoal: p.sleepMinutes, sleep: all('sleep'), checkins: all('checkins'), metrics: all('metrics'), workouts: all('workouts') }).score; };
export const step = (e: Exercise) => loadStepKg(e.load, settings().units);
export const nextFor = (e: Exercise, target: Target, light = false) => suggest(e, target, performances(e.id, all('workouts')), { units: settings().units, today: today(), readiness: readyScore(), light });

/** Fills in sets from last time, so most of them can be logged with one tap. */
export function exerciseFrom(slot: Slot, opts: { light?: boolean; ramp?: boolean } = {}): WorkoutExercise {
  const e = find(slot.ex);
  const t = slot.target;
  const base = { id: newId(), ex: slot.ex, name: e?.name ?? slot.ex, target: t, ...(slot.group ? { group: slot.group } : {}), ...(slot.note ? { note: slot.note } : {}), ...(slot.why ? { why: slot.why } : {}) };
  if (!e) return { ...base, sets: Array.from({ length: t.sets }, () => ({ id: newId(), kind: 'work' as const, done: false })) };
  const s = nextFor(e, t, opts.light);
  const work = Array.from({ length: t.sets }, (): SetEntry => ({ id: newId(), kind: 'work', done: false, ...(s.kg !== undefined ? { kg: s.kg } : {}), ...(s.reps !== undefined ? { reps: s.reps } : {}), ...(s.sec !== undefined ? { sec: s.sec } : {}), ...(s.m !== undefined ? { m: s.m } : {}) }));
  const bar = e.load === 'bar' ? settings().bar.kg : undefined;
  const ramp = opts.ramp && s.kg && e.tier === 1 ? warmupSets(s.kg, step(e), bar).map((x): SetEntry => ({ id: newId(), kind: 'warmup', done: false, ...x })) : [];
  return { ...base, why: s.why, sets: [...ramp, ...work] };
}
export interface StartOptions { name: string; slots: readonly Slot[]; kind?: Workout['kind']; templateId?: string; programId?: string; sessionId?: string; light?: boolean }
export function start(o: StartOptions) {
  unlockSound(); haptic('done');
  const now = Date.now();
  const { slots, light, ...rest } = o;
  live.set({ id: newId(), open: true, light: !!light, guide: settings().guide && slots.length > 0, w: { kind: 'strength', source: 'app', ...rest, day: toDay(now), startedAt: now, exercises: slots.map((s, i) => exerciseFrom(s, { light: !!light, ramp: i < 2 })) } });
}
export const slotsToday = (p: Program, s: ProgramSession, day = today()) => { const ph = phaseOn(p, day); return { slots: s.slots.map((x) => slotForWeek(x, ph, find(x.ex)?.tier ?? 3)), light: !!ph && ph.sets < 0 }; };
export const startSession = (p: Program & { id: string }, s: ProgramSession) => start({ name: s.name, ...slotsToday(p, s), programId: p.id, sessionId: s.id, kind: p.goal === 'mobility' ? 'mobility' : p.goal === 'endurance' && s.slots.every((x) => x.target.sec) ? 'conditioning' : 'strength' });
export const show = (open: boolean) => edit((l) => ({ ...l, open }));
export const guide = (on: boolean) => edit((l) => ({ ...l, guide: on }));
export const warmed = () => edit((l) => ({ ...l, warmed: true }));

/* Rest */
let restTimer: ReturnType<typeof setTimeout> | undefined; let tick: ReturnType<typeof setTimeout> | undefined;
function schedule() {
  clearTimeout(restTimer); clearTimeout(tick);
  const r = live.get()?.rest;
  if (!r) return;
  const left = r.until - Date.now();
  if (left > 3500) tick = setTimeout(() => chime('tick'), left - 3000);
  restTimer = setTimeout(() => { const now = live.get()?.rest; if (!now || now.until > Date.now() + 250) return; if (Date.now() - now.until < 5000) { chime('end'); haptic('big'); } if (!native && document.visibilityState === 'hidden') { const t = restText(now.label); notifyNow('rest', t.title, t.body, '/train', 'rest'); } edit((l) => ({ ...l, rest: undefined })); }, Math.max(0, left));
}
export const setRest = (sec: number, label = '') => { const now = Date.now(); edit((l) => ({ ...l, rest: sec > 0 ? { from: now, until: now + sec * 1000, label } : undefined })); schedule(); };
export const addRest = (sec: number) => { const r = live.get()?.rest; if (r) { const until = r.until + sec * 1000; if (until <= Date.now()) setRest(0); else { edit((l) => ({ ...l, rest: { ...r, until } })); schedule(); } } };
export const restFor = (x: WorkoutExercise) => { const e = find(x.ex); return x.target?.rest ?? one('exercisePrefs', x.ex)?.rest ?? settings().rest[(e?.tier ?? 2) - 1]!; };

/* Sets */
const nextOpen = (l: Live) => { for (const x of l.w.exercises) for (const s of x.sets) if (!s.done) return { x, s }; return undefined; };
/** What to do next, taking turns inside a superset. */
export const nextUp = (l: Live, after?: string) => {
  const from = after ? l.w.exercises.find((x) => x.id === after) : undefined;
  if (from) {
    const crew = from.group ? l.w.exercises.filter((x) => x.group === from.group) : [from];
    const left = crew.filter((x) => x.sets.some((s) => !s.done)).sort((a, b) => a.sets.filter((s) => s.done).length / a.sets.length - b.sets.filter((s) => s.done).length / b.sets.length || crew.indexOf(a) - crew.indexOf(b));
    if (left[0]) return { x: left[0], s: left[0].sets.find((s) => !s.done)! };
  }
  return nextOpen(l);
};
export const setPatch = (xid: string, sid: string, d: Partial<SetEntry>) => editEx(xid, (x) => ({ ...x, sets: x.sets.map((s) => (s.id === sid ? { ...s, ...d } : s)) }));
/** Marks a set done, starts the rest, and says which records it beat. */
export function complete(xid: string, sid: string): ReturnType<typeof prsFor> {
  const l = live.get(); const x = l?.w.exercises.find((y) => y.id === xid); const s = x?.sets.find((y) => y.id === sid);
  if (!l || !x || !s) return [];
  if (s.done) { setPatch(xid, sid, { done: false }); return []; }
  haptic('tap');
  const i = x.sets.indexOf(s);
  // A changed weight carries down to the sets still to come.
  editEx(xid, (y) => ({ ...y, sets: y.sets.map((z, j) => (z.id === sid ? { ...z, done: true, at: Date.now() } : j > i && !z.done && z.kind === s.kind && s.kg !== undefined && z.kg === (x.sets[i + 1]?.kg) && z.kind === 'work' ? { ...z, kg: s.kg } : z)) }));
  const now = live.get()!;
  const next = nextUp(now, xid);
  const fresh = now.w.exercises.find((y) => y.id === xid)!;
  const turn = next && next.x.id !== xid && next.x.group && next.x.group === fresh.group;
  const chained = fresh.sets[i + 1]?.kind === 'drop' && !fresh.sets[i + 1]!.done;
  if (next && settings().autoRest && !turn && !chained) setRest(s.kind === 'warmup' ? Math.min(45, restFor(x)) : restFor(x), next.x.name); else setRest(0);
  const e = find(x.ex);
  if (!e || s.kind === 'warmup') return [];
  const past = performances(x.ex, all('workouts'), l.id);
  const mine = { day: l.w.day, at: l.w.startedAt, workoutId: l.id, sets: x.sets.filter((y) => y.done) };
  return past.length ? prsFor({ ...s, done: true }, recordsOf([mine, ...past], e.track), e.track) : [];
}
export const addSet = (xid: string, kind: SetEntry['kind'] = 'work') => editEx(xid, (x) => {
  const last = x.sets.at(-1);
  const e = find(x.ex);
  const copy: SetEntry = { ...(last ?? {}), id: newId(), kind, done: false, at: undefined, rir: undefined } as SetEntry;
  if (kind === 'drop' && last?.kg && e) copy.kg = Math.max(0, Math.round((last.kg * 0.8) / step(e)) * step(e));
  if (kind === 'warmup') { const at = x.sets.filter((s) => s.kind === 'warmup').length; return { ...x, sets: [...x.sets.slice(0, at), { ...copy, kg: last?.kg && e ? Math.round((last.kg * 0.6) / step(e)) * step(e) : undefined }, ...x.sets.slice(at)] }; }
  return { ...x, sets: [...x.sets, copy] };
});
export const dropSet = (xid: string, sid: string) => editEx(xid, (x) => ({ ...x, sets: x.sets.filter((s) => s.id !== sid) }));

/* Exercises */
const DEFAULT: Target = { sets: 3, reps: [8, 12], rir: 2 };
export const defaultTarget = (e: Exercise): Target => (e.track === 'distance-time' ? { sets: 1, sec: 1200 } : e.track === 'time' || e.track === 'weight-time' ? { sets: e.tier === 3 && ['stretch', 'mobility', 'release', 'breathing'].includes(e.pattern) ? 1 : 3, sec: 30 } : DEFAULT);
export const addExercises = (ids: readonly string[]) => edit((l) => ({ ...l, w: { ...l.w, exercises: [...l.w.exercises, ...ids.map((ex) => exerciseFrom({ id: newId(), ex, target: defaultTarget(find(ex)!) }))] } }));
export const dropExercise = (xid: string) => { const before = live.get()?.w.exercises; edit((l) => ({ ...l, w: { ...l.w, exercises: l.w.exercises.filter((x) => x.id !== xid) } })); return () => { if (before) edit((l) => ({ ...l, w: { ...l.w, exercises: before } })); }; };
export const moveExercise = (xid: string, by: -1 | 1) => edit((l) => { const xs = [...l.w.exercises]; const i = xs.findIndex((x) => x.id === xid); const j = i + by; if (j < 0 || j >= xs.length) return l; [xs[i], xs[j]] = [xs[j]!, xs[i]!]; return { ...l, w: { ...l.w, exercises: xs } }; });
export const swapExercise = (xid: string, to: string) => edit((l) => ({ ...l, w: { ...l.w, exercises: l.w.exercises.flatMap((x) => {
  if (x.id !== xid) return [x];
  const done = x.sets.filter((s) => s.done);
  const e = find(to)!; const was = find(x.ex);
  const target = was && ['time', 'weight-time', 'distance-time'].includes(was.track) === ['time', 'weight-time', 'distance-time'].includes(e.track) && x.target ? x.target : defaultTarget(e);
  const fresh = exerciseFrom({ id: newId(), ex: to, target: { ...target, sets: Math.max(1, target.sets - done.filter((s) => s.kind !== 'warmup').length) }, ...(x.group ? { group: x.group } : {}) });
  return done.length ? [{ ...x, sets: done }, fresh] : [fresh];
}) } }));
/** Links an exercise with the next one, or unlinks it. */
export const linkNext = (xid: string) => edit((l) => {
  const xs = [...l.w.exercises]; const i = xs.findIndex((x) => x.id === xid); const a = xs[i]; const b = xs[i + 1];
  if (!a || !b) return l;
  if (a.group && a.group === b.group) { const rest = xs.filter((x) => x.group === a.group); const cut = rest.length <= 2 ? rest : [a]; return { ...l, w: { ...l.w, exercises: xs.map((x) => { if (!cut.includes(x)) return x; const { group: _, ...y } = x; return y; }) } }; }
  const g = a.group ?? b.group ?? 'ABCDEFGH'.split('').find((c) => !xs.some((x) => x.group === c)) ?? newId().slice(-4);
  return { ...l, w: { ...l.w, exercises: xs.map((x) => (x === a || x === b ? { ...x, group: g } : x)) } };
});
export const noteExercise = (xid: string, note: string) => editEx(xid, (x) => ({ ...x, note }));
export const renameLive = (name: string) => edit((l) => ({ ...l, w: { ...l.w, name } }));
export function adjust(kind: AdjustKind, minutes?: number) {
  const l = live.get(); if (!l) return { summary: [] as string[], undo: () => undefined };
  const before = l.w.exercises;
  const r = adjustSession(before, kind, find, { ...(minutes ? { minutes } : {}), stepKg: step });
  edit((x) => ({ ...x, w: { ...x.w, exercises: r.exercises } }));
  return { summary: r.summary, undo: () => edit((x) => ({ ...x, w: { ...x.w, exercises: before } })) };
}
export const addHeart = (bpm: number) => edit((l) => ({ ...l, hr: [...(l.hr ?? []), bpm] }));
export const paired = (slots: readonly Slot[]) => pairAccessories(slots, find);

/** Keeps the finished sets, saves the workout, and closes the live screen. */
export function finish(): (Workout & { id: string }) | null {
  const l = live.get(); if (!l) return null;
  const exercises = l.w.exercises.map((x) => ({ ...x, sets: x.sets.filter((s) => s.done) })).filter((x) => x.sets.length);
  if (!exercises.length) return null;
  const hr = l.hr?.length ? { avg: Math.round(l.hr.reduce((a, b) => a + b, 0) / l.hr.length), max: Math.max(...l.hr), curve: thin(l.hr, 200) } : undefined;
  const w: Workout = { ...l.w, exercises, endedAt: Date.now(), ...(hr ? { hr } : {}) };
  put('workouts', l.id, w);
  setRest(0); live.set(null); haptic('big'); chime('win');
  return { ...w, id: l.id };
}
export const discard = () => { const l = live.get(); setRest(0); live.set(null); return () => live.set(l); };
export const thin = (a: readonly number[], n: number) => (a.length <= n ? [...a] : Array.from({ length: n }, (_, i) => a[Math.floor((i * a.length) / n)]!));
/** "60 kg × 8", "45 s", "5.2 km in 28:10" */
export const setText = (s: SetEntry, f: { weight(kg: number): string; distance(m: number): string }) => {
  if (s.m) return `${f.distance(s.m)}${s.sec ? ` in ${formatDuration(s.sec)}` : ''}`;
  if (s.sec !== undefined) return `${s.kg ? `${f.weight(s.kg)} × ` : ''}${formatDuration(s.sec)}`;
  return `${s.kg ? `${f.weight(s.kg)} × ` : ''}${s.reps ?? 0}`;
};
export const slotsFrom = (w: Workout): Slot[] => w.exercises.map((x) => { const work = x.sets.filter((s) => s.kind !== 'warmup'); const reps = work.flatMap((s) => (s.reps ? [s.reps] : [])); return { id: newId(), ex: x.ex, target: x.target ?? { sets: Math.max(1, Math.min(20, work.length)), ...(reps.length ? { reps: [Math.max(1, Math.min(...reps)), Math.max(...reps)] as [number, number] } : { sec: Math.max(5, work[0]?.sec ?? 30) }) }, ...(x.group ? { group: x.group } : {}) }; });
export { data, library };
