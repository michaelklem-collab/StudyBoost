import { addDays, earnedNow, generateProgram, goalPlan, newGoal, newId, ME, planHabits, programWeek, sessionsOn, startOfWeek, dayRange, type Day, type GoalRecord, type Goal, type Habit, type Profile, type Program, type Stored, type FoodLog, type MealItem, type Recipe, scale, produceIn, type Meal, type Food, isProduce, type CustomRecipe } from '@tensile/core';
import { all, commit, one, patch, profile, put, remove } from './store.ts';
import { age, data, isMinor, library, prefs, today } from './use.ts';

/* Programmes */
export const buildProgram = (p: Profile, goal: Goal, o: { days?: number[]; minutes?: number; weeks?: number; seed?: number; startDay?: Day; focus?: Parameters<typeof generateProgram>[0]['focus'] } = {}): Program => { const a = age(); return generateProgram({ goal, experience: p.experience, days: o.days ?? p.days, minutes: o.minutes ?? p.minutes, equipment: p.equipment, avoid: p.avoid, startDay: o.startDay ?? today(), library: library(), prefs: prefs(), ...(o.weeks ? { weeks: o.weeks } : {}), ...(o.seed !== undefined ? { seed: o.seed } : {}), focus: o.focus ?? p.focus, likes: p.likes, able: p.able, careful: p.careful, ...(p.hurdle ? { hurdle: p.hurdle } : {}), ...(p.lately !== undefined ? { lately: p.lately } : {}), ...(a !== undefined ? { age: a } : {}) }); };
/** Makes a programme the active one. The previous one is kept, paused. */
export function adoptProgram(p: Program): string {
  const id = newId();
  commit([...all('programs').filter((x) => x.status === 'active').map(({ id: old, ...d }) => ({ c: 'programs' as const, id: old, d: { ...d, status: 'paused' } })), { c: 'programs', id, d: { ...p, status: 'active', log: [{ day: today(), text: 'Programme started.' }] } }]);
  return id;
}
export const logged = (p: Stored<'programs'>, text: string): Program['log'] => [...p.log, { day: today(), text }].slice(-60);
export const moveSession = (p: Stored<'programs'>, from: Day, to: Day | 'skip', text: string) => { const before = p.moves; patch('programs', p.id, { moves: { ...p.moves, [from]: to }, log: logged(p, text) }); return () => patch('programs', p.id, { moves: before }); };
export interface PlanDay { day: Day; items: { session: Program['sessions'][number]; from: Day; done?: Stored<'workouts'> | undefined }[]; other: Stored<'workouts'>[]; activities: Stored<'activities'>[] }
export function weekPlan(day: Day, firstDay: 0 | 6): PlanDay[] {
  const d = data(); const p = d.programs.find((x) => x.status === 'active'); const a = startOfWeek(day, firstDay);
  return dayRange(a, addDays(a, 6)).map((x) => dayPlan(x, p));
}
export function dayPlan(day: Day, p = data().programs.find((x) => x.status === 'active')): PlanDay {
  const d = data(); const done = d.workouts.filter((w) => w.day === day && w.endedAt);
  const items = p && programWeek(p, day) ? sessionsOn(p, day).map((s) => ({ ...s, done: done.find((w) => w.sessionId === s.session.id && w.programId === p.id) })) : [];
  return { day, items, other: done.filter((w) => !items.some((i) => i.done === w)), activities: d.activities.filter((x) => x.day === day) };
}

/* Goals and habits */
export function startGoal(goal: Goal, measure: GoalRecord['measure'], title: string, o: { weeks?: number; why?: string } = {}) { const id = newId(); put('goals', id, newGoal(goal, measure, title, goalPlan(goal, profile(), isMinor()), today(), o)); return id; }
export type HabitIdea = ReturnType<typeof planHabits>[number];
export function addHabit(h: Pick<Habit, 'name' | 'perWeek'> & Partial<Omit<Habit, 'createdDay'>>) { const id = newId(); put('habits', id, { icon: 'sparkles', kind: 'check', target: 1, archived: false, order: all('habits').length, ...h, createdDay: today() }); return id; }
export const habitFrom = (h: HabitIdea) => addHabit({ name: h.name, icon: h.icon, kind: h.kind, perWeek: h.perWeek, cue: h.cue, ...(h.auto ? { auto: h.auto } : {}), ...(h.target ? { target: h.target } : {}), ...(h.unit ? { unit: h.unit } : {}) });
export const logHabit = (h: Stored<'habits'>, day: Day, value: number) => { const id = `${h.id}|${day}`; if (value <= 0) remove('habitLogs', id); else put('habitLogs', id, { habitId: h.id, day, value }); };
/** Records any achievement reached since last time, and returns the new ones. */
export function award(): string[] { const d = data(); const have = new Set(d.badges.map((b) => b.badge)); const fresh = earnedNow(d, today()).filter((b) => !have.has(b)); if (fresh.length) commit(fresh.map((b) => ({ c: 'badges', id: b, d: { badge: b, day: today() } }))); return fresh; }

/* Food */
export const itemOf = (f: Food, grams: number, label?: string, qty?: number): MealItem => ({ name: f.name.slice(0, 140), ...(f.id ? { foodId: f.id.slice(0, 200) } : {}), group: f.group, grams: Math.round(grams * 10) / 10, ...(label ? { label: label.slice(0, 60) } : {}), ...(qty !== undefined ? { qty } : {}), n: scale(f.per100, grams / 100), ...(isProduce(f.group) ? { produce: grams } : {}) });
export function logFood(day: Day, meal: Meal, items: readonly MealItem[], source: FoodLog['source'], extra: Partial<FoodLog>[] = []) {
  const now = Date.now(); const ids = items.map(() => newId());
  commit(items.map((x, i) => ({ c: 'foodLogs', id: ids[i]!, d: { ...x, day, meal, at: now + i, source, ...extra[i] } })));
  return () => commit(ids.map((id) => ({ c: 'foodLogs', id, d: null })));
}
export const recipeItem = (r: Recipe, servings: number): MealItem => { const g = r.ingredients.reduce((n, i) => n + i.grams, 0) / r.servings; return { name: r.name, grams: Math.round(g * servings), label: servings === 1 ? '1 serving' : `${servings} servings`, qty: servings, n: scale(r.perServing, servings), produce: Math.round((produceIn(r.ingredients) / r.servings) * servings) }; };
export const customItem = (r: CustomRecipe, servings: number): MealItem => { const k = servings / r.servings; const n: Record<string, number> = {}; for (const i of r.items) for (const [key, v] of Object.entries(i.n)) n[key] = (n[key] ?? 0) + v * k; return { name: r.name, grams: Math.round(r.items.reduce((s, i) => s + i.grams, 0) * k), label: servings === 1 ? '1 serving' : `${servings} servings`, qty: servings, n: n as MealItem['n'], produce: Math.round(r.items.reduce((s, i) => s + (i.produce ?? 0), 0) * k) }; };
export const mealNow = (): Meal => { const h = new Date().getHours(); return h < 11 ? 'breakfast' : h < 15 ? 'lunch' : h < 17 ? 'snack' : h < 22 ? 'dinner' : 'snack'; };
export const addWater = (ml: number, day = today()) => { const id = newId(); put('water', id, { day, ml, at: Date.now() }); return () => { remove('water', id); }; };
export const setAt = (day: Day, c: 'sleep' | 'checkins') => one(c, day);
export { ME };
