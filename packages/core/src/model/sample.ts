import type { Change, CollectionName, Profile, RecordOf } from './records.ts';
import { ME, parseRecord } from './records.ts';
import { addDays, daysBetween, fromDay, startOfWeek, weekdayIndex, type Day } from './dates.ts';
import { EQUIPMENT_PRESETS } from './enums.ts';
import { roundLoad } from './units.ts';
import { exerciseById } from '../exercises/index.ts';
import { recipeById, RECIPES } from '../foods/recipes.ts';
import { commonFood, scale } from '../foods/index.ts';
import { produceIn } from '../nutrition/day.ts';
import { generateProgram, phaseOn, sessionsOn, slotForWeek } from '../training/program.ts';
import { e1rm, loadFor } from '../training/sets.ts';
import { encodeLine } from '../body/geo.ts';
import { HABIT_IDEAS } from '../insights/habits.ts';
import { goalPlan, newGoal } from '../insights/goals.ts';
import { earnedNow } from '../insights/badges.ts';
import type { Data } from '../insights/data.ts';

/** Every sample record's id starts with this, which is how they are all removed again. */
export const SAMPLE = 'sample-';

const rng = (seed: number) => () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };

const START: Record<string, number> = { squat: 62, hinge: 78, lunge: 14, press: 50, 'incline-press': 40, 'overhead-press': 30, row: 45, pulldown: 50, bridge: 70, 'side-delt': 6, 'rear-delt': 8, curl: 10, triceps: 20, calf: 30, 'knee-extension': 35, 'knee-flexion': 32, 'core-rotation': 15, fly: 14, dip: 0 };

/** Twelve weeks of a plausible, imperfect training life: missed days, a cold, short nights and steady progress. */
export function sampleData(today: Day, now: number): Change[] {
  const rand = rng(20_260_101);
  const jitter = (n: number) => (rand() * 2 - 1) * n;
  const out: Change[] = [];
  let k = 0;
  const put = <C extends CollectionName>(c: C, d: unknown, id = `${SAMPLE}${c}-${++k}`) => { out.push({ c, id, t: now, d: parseRecord(c, d) as RecordOf<C> }); return id; };
  const profile: Partial<Profile> = { name: 'Sam', birthYear: Number(today.slice(0, 4)) - 31, sex: 'unspecified', heightCm: 174, weightKg: 72, experience: 'intermediate', goals: ['muscle', 'strength'], days: [0, 1, 3, 4], minutes: 55, equipment: EQUIPMENT_PRESETS.find((x) => x.id === 'gym')!.items, activity: 'light', cookMinutes: 35, sleepMinutes: 480, when: 'evening', likes: ['weights'], lately: 4, able: { push: 20, steady: 30 }, onboardedAt: now };
  put('profile', profile, ME);

  const start = addDays(startOfWeek(today), -77);
  const program = generateProgram({ goal: 'muscle', experience: 'intermediate', days: [0, 1, 3, 4], minutes: 55, equipment: profile.equipment!, avoid: [], startDay: start, weeks: 16, seed: 3 });
  put('programs', { ...program, name: 'Build muscle: 4 days a week', log: [{ day: start, text: 'Programme started.' }] });
  const at = (day: Day, h: number, m = 0) => fromDay(day).setHours(h, m, 0, 0);
  const max = new Map<string, number>();
  const slept = new Map<Day, number>();
  const total = daysBetween(start, today);

  for (let i = 0; i <= total; i++) {
    const day = addDays(start, i);
    const wd = weekdayIndex(day);
    const cold = i >= 38 && i <= 42;
    const minutes = Math.round(462 + (wd >= 5 ? 38 : 0) + jitter(48) - (rand() < 0.13 ? 85 : 0) - (cold ? 25 : 0));
    slept.set(day, minutes);
    if (rand() < 0.93 || day === today) put('sleep', { day, minutes, bed: rand() < 0.5 ? '22:50' : '23:20', wake: '07:05', quality: minutes > 465 ? 4 : minutes < 400 ? 2 : 3 });
    if (rand() < 0.86 || day === today) put('checkins', { day, energy: Math.max(1, Math.min(5, Math.round(3.4 + (minutes - 455) / 65 + jitter(0.7) - (cold ? 1.4 : 0)))), soreness: Math.max(1, Math.min(5, Math.round(2.1 + (wd === 1 || wd === 4 ? 0.7 : 0) + jitter(0.8)))), stress: Math.max(1, Math.min(5, Math.round(2.4 + (wd < 5 ? 0.4 : -0.5) + jitter(0.8)))), sore: [] });
    if (rand() < 0.9) put('metrics', { kind: 'restingHr', day, value: Math.round(58 - i / 30 + jitter(1.8) + (cold ? 7 : 0)) });

    for (const { session } of sessionsOn({ ...program, status: 'active' }, day)) {
      if (cold || rand() < 0.1 || day === today) continue;
      const phase = phaseOn(program, day);
      const begin = at(day, 18, Math.round(10 + rand() * 25));
      let clock = begin + 6 * 60_000;
      const tired = minutes < 390;
      const exercises = session.slots.slice(0, rand() < 0.15 ? -1 : undefined).map((s) => {
        const e = exerciseById(s.ex)!;
        const slot = slotForWeek(s, phase, e.tier);
        const [lo, hi] = slot.target.reps ?? [8, 12];
        const m0 = max.get(e.id) ?? e1rm(START[e.pattern] ?? 20, 10, 2) * (0.96 + rand() * 0.1);
        const grown = m0 * (1 + (tired ? 0.001 : 0.0075) + jitter(0.004));
        max.set(e.id, grown);
        const step = e.load === 'bar' ? 2.5 : e.load === 'stack' ? 2.5 : 2;
        const load = roundLoad(loadFor(grown, Math.round((lo + hi) / 2), phase && phase.sets < 0 ? 5 : 2), step);
        const sets = Array.from({ length: slot.target.sets }, (_, n) => {
          clock += ((slot.target.rest ?? 90) + 42) * 1000;
          const rir = Math.max(0, Math.min(5, Math.round((phase?.rir ?? 2) + 1 - n * 0.5 + jitter(0.4))));
          const base = { id: `${SAMPLE}s${++k}`, kind: 'work' as const, done: true, at: clock };
          if (slot.target.sec) return { ...base, sec: slot.target.sec };
          if (e.track === 'reps') return { ...base, reps: Math.max(5, Math.round(10 + i / 20 - n)), rir };
          if (e.track === 'bodyweight') return { ...base, kg: 0, reps: Math.max(4, Math.round(6 + i / 22 - n * 0.8 + jitter(0.5))), rir };
          return { ...base, kg: load, reps: Math.max(lo - 1, Math.min(hi, Math.round((lo + hi) / 2 + (30 * (grown / load - 1) - (lo + hi) / 2 - 2) * 0.6 - n * 0.6 + jitter(0.6)))), rir };
        });
        const warm = slot.target.warmups && load > 30 ? [{ id: `${SAMPLE}s${++k}`, kind: 'warmup' as const, done: true, at: clock, kg: roundLoad(load * 0.5, 2.5), reps: 8 }] : [];
        return { id: `${SAMPLE}x${++k}`, ex: e.id, name: e.name, target: slot.target, sets: [...warm, ...sets] };
      });
      put('workouts', { name: session.name, day, startedAt: begin, endedAt: clock + 120_000, exercises, feel: tired ? 'hard' : rand() < 0.75 ? 'right' : rand() < 0.5 ? 'easy' : 'hard', programId: undefined, sessionId: session.id, kind: 'strength', source: 'sample' });
    }
    // An easy run most weekends, on a made-up loop in open water so it matches no real street.
    if (wd === 5 && !cold && rand() < 0.8) {
      const km = 3.6 + i / 28 + jitter(0.5);
      const n = 90;
      const pts = Array.from({ length: n }, (_, j) => { const a = (j / (n - 1)) * 2 * Math.PI; const r = (km * 1000) / 6.9; return { lat: (r * Math.sin(a) * (1 + 0.12 * Math.sin(3 * a))) / 110_540, lon: -30 + (r * 1.15 * Math.cos(a) * (1 + 0.09 * Math.cos(5 * a))) / 111_320 }; });
      const sec = Math.round(km * (372 - i * 0.35));
      put('activities', { type: 'run', name: 'Saturday run', day, startedAt: at(day, 9, 20), sec: sec + 40, movingSec: sec, m: Math.round(km * 1000), up: Math.round(18 + jitter(8)), avgHr: Math.round(146 + jitter(4)), maxHr: Math.round(166 + jitter(4)), line: encodeLine(pts), at: pts.map((_, j) => Math.round((j / (n - 1)) * sec)), alt: pts.map((_, j) => Math.round(12 + 6 * Math.sin((j / n) * 7))), hr: pts.map((_, j) => Math.round(134 + 24 * (1 - Math.exp(-j / 14)) + 4 * Math.sin(j / 5))), feel: 'right', source: 'sample' });
    }
    if ((wd === 2 || wd === 6) && rand() < 0.55) put('wellness', { day, at: at(day, 21), kind: rand() < 0.5 ? 'stretch' : 'breathing', routine: rand() < 0.5 ? 'hips-hamstrings' : 'longer-exhale', sec: 420 });
    // The last three weeks of eating.
    if (i > total - 21) {
      const late = day === today;
      for (const [meal, h] of [['breakfast', 8], ['lunch', 13], ['dinner', 19]] as const) {
        if (late && meal !== 'breakfast') continue;
        if (!late && rand() < 0.1) continue;
        const pool = RECIPES.filter((r) => r.meals.includes(meal) && r.minutes <= 40);
        const r = recipeById(pool[Math.floor(rand() * pool.length)]!.id)!;
        const grams = r.ingredients.reduce((s, x) => s + x.grams, 0) / r.servings;
        put('foodLogs', { day, meal, at: at(day, h, Math.round(rand() * 40)), name: r.name, recipeId: r.id, grams: Math.round(grams), label: '1 serving', qty: 1, n: r.perServing, produce: Math.round(produceIn(r.ingredients) / r.servings), source: 'recipe' });
      }
      for (const [id, g, label, p] of [['banana', 118, '1 medium', 0.5], ['almonds', 28, '1 oz (23 nuts)', 0.35], ['greek-yogurt', 170, '1 container', 0.45], ['apple', 182, '1 medium', 0.4]] as const) {
        const f = commonFood(id)!;
        if (rand() < p && !late) put('foodLogs', { day, meal: 'snack', at: at(day, 16), name: f.name, foodId: f.id, group: f.group, grams: g, label, qty: 1, n: scale(f.per100, g / 100), source: 'search' });
      }
      const cups = late ? 2 : 5 + Math.round(rand() * 4);
      for (let c = 0; c < cups; c++) put('water', { day, ml: 250, at: at(day, 8 + c * 1.6) });
    }
  }
  [0, 2, 3].forEach((n, order) => put('habits', { ...HABIT_IDEAS[n]!, why: undefined, createdDay: start, order, target: 1 }));
  const walk = put('habits', { name: 'Walk after dinner', icon: 'footprints', kind: 'check', perWeek: 4, createdDay: addDays(today, -40), order: 4, target: 1, cue: 'Shoes by the door.' });
  for (let i = 40; i > 0; i--) if (rand() < 0.62) put('habitLogs', { habitId: walk, day: addDays(today, -i), value: 1 }, `${SAMPLE}hl-${i}`);
  const main = program.sessions.flatMap((s) => s.slots).find((s) => exerciseById(s.ex)?.pattern === 'squat')?.ex ?? 'back-squat';
  const first = Math.round(e1rm(START.squat!, 10, 2));
  put('goals', { ...newGoal('strength', { type: 'lift', ex: main, from: first, to: roundLoad(first * 1.25, 2.5) }, `Stronger ${exerciseById(main)!.name.toLowerCase()}`, goalPlan('strength', profile as Profile), start), why: 'To carry anything without thinking about it', targetDay: addDays(start, 112) });
  put('goals', newGoal('recovery', { type: 'sleep', minutes: 450, nights: 5, weeks: 8 }, 'Five good nights a week', goalPlan('recovery', profile as Profile), addDays(today, -28)));
  const of = <T>(c: CollectionName) => out.filter((x) => x.c === c).map((x) => ({ ...(x.d as object), id: x.id })) as T;
  const all = Object.fromEntries((['workouts', 'activities', 'foodLogs', 'sleep', 'checkins', 'wellness', 'habits', 'habitLogs', 'goals', 'water', 'programs', 'metrics', 'customExercises', 'recipes', 'badges'] as const).map((c) => [c, of(c)]));
  for (const badge of earnedNow({ ...all, profile, find: exerciseById } as unknown as Data, today)) put('badges', { badge, day: today });
  return out;
}
