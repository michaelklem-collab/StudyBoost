import { z } from 'zod';
import { EQUIPMENT, EXPERIENCE, GOALS, MEALS, MUSCLE_GROUP_IDS, type Equipment, type MuscleGroup } from '../model/enums.ts';
import { profileSchema, type MealPlan, type Program, type Slot } from '../model/records.ts';
import { newId } from '../model/ids.ts';
import { addDays, type Day } from '../model/dates.ts';
import { canDo, EXERCISES, findExercises, levelFor, needsLabel, substitutes, type Exercise } from '../exercises/index.ts';
import { searchFoods } from '../foods/index.ts';
import { recipeById, type RecipeTag } from '../foods/recipes.ts';
import { filterFrom, findRecipes, planDays, planMeals } from '../nutrition/planner.ts';
import { dailyTargets } from '../nutrition/targets.ts';
import { generateProgram } from '../training/program.ts';
import { toJsonSchema } from './schemas.ts';

/** Something the coach suggests. Nothing is saved until the person taps to accept it. */
export type Card =
  | { type: 'workout'; name: string; why: string; kind: 'strength' | 'mobility' | 'conditioning'; slots: Slot[] }
  | { type: 'program'; program: Program }
  | { type: 'exercise'; id: string }
  | { type: 'recipes'; ids: string[]; why: string }
  | { type: 'mealplan'; entries: MealPlan['entries']; notes: string[] }
  | { type: 'habit'; name: string; perWeek: number; cue: string; why: string };

export const toolEnvSchema = z.object({ profile: profileSchema, today: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), showCalories: z.boolean().default(true) });
export interface ToolEnv extends z.infer<typeof toolEnvSchema> { library?: readonly Exercise[] }
export interface ToolResult { text: string; card?: Card; error?: boolean }

const brief = (e: Exercise) => `${e.id}: ${e.name} (${e.primary.join(', ')}; needs ${needsLabel(e.needs) || 'nothing'}; level ${e.level})`;
const def = <T extends z.ZodType>(name: string, description: string, input: T, run: (i: z.infer<T>, env: ToolEnv) => ToolResult) => ({ name, description, input, run: run as (i: unknown, env: ToolEnv) => ToolResult });
const lib = (env: ToolEnv) => env.library ?? EXERCISES;

export const TOOLS = [
  def('search_exercises', 'Search the app’s exercise library. Use it before naming exercises in a workout, because only library ids can be used. By default it returns exercises the person has the equipment for and that suit their level.',
    z.object({ query: z.string().max(80).describe('Free text such as "hamstrings" or "row". Empty for no text filter.'), groups: z.array(z.enum(MUSCLE_GROUP_IDS as [MuscleGroup, ...MuscleGroup[]])).max(7).describe('Muscle groups to include. Empty for any.'), any_equipment: z.boolean().describe('True to include exercises that need equipment they don’t have.') }),
    (i, env) => {
      const list = findExercises(lib(env), { text: i.query, groups: i.groups, ...(i.any_equipment ? {} : { have: new Set(env.profile.equipment) }) }).filter((e) => e.level <= Math.max(2, levelFor(env.profile.experience)) && !e.stress.some((j) => env.profile.avoid.includes(j)));
      return { text: list.length ? list.slice(0, 24).map(brief).join('\n') : 'No matches. Try a broader search.' };
    }),
  def('show_exercise', 'Show an exercise with its animated demonstration, steps and common mistakes. Use it when someone asks how to do an exercise. Returns the coaching notes for you to draw on.',
    z.object({ id: z.string().max(80).describe('An id from search_exercises.') }),
    (i, env) => {
      const e = lib(env).find((x) => x.id === i.id);
      if (!e) return { text: `There is no exercise with id "${i.id}". Use search_exercises first.`, error: true };
      return { card: { type: 'exercise', id: e.id }, text: `${brief(e)}\nSteps: ${e.steps.join(' ')}\nCommon mistakes: ${e.mistakes.join(' ')}\nTips: ${e.tips.join(' ')}\nEasier: ${e.easier}\nAlternatives they can do: ${substitutes(e, lib(env), { have: new Set(env.profile.equipment), maxLevel: levelFor(env.profile.experience), avoid: env.profile.avoid }, 4).map((s) => `${s.exercise.id} (${s.why})`).join('; ') || 'none'}` };
    }),
  def('propose_workout', 'Offer a single workout as a card they can start or save. Use library ids only. Also use it for mobility, stretching and conditioning sessions.',
    z.object({
      name: z.string().min(1).max(60), why: z.string().max(300).describe('One or two sentences on why this suits them today.'), kind: z.enum(['strength', 'mobility', 'conditioning']),
      exercises: z.array(z.object({ id: z.string().max(80), sets: z.number().int().min(1).max(8), reps_low: z.number().int().min(1).max(50).describe('Ignored for timed exercises.'), reps_high: z.number().int().min(1).max(50), seconds: z.number().int().min(0).max(5400).describe('For timed exercises. 0 for reps.'), rest_seconds: z.number().int().min(0).max(300), superset: z.string().max(1).describe('Same letter for exercises done back to back. Empty for none.') })).min(1).max(14),
    }),
    (i, env) => {
      const missing: string[] = [];
      const cant: string[] = [];
      const have = new Set<Equipment>(env.profile.equipment);
      const slots = i.exercises.flatMap((x): Slot[] => {
        const e = lib(env).find((y) => y.id === x.id);
        if (!e) { missing.push(x.id); return []; }
        if (!canDo(e.needs, have)) cant.push(e.name);
        const timed = ['time', 'weight-time', 'distance-time'].includes(e.track);
        return [{ id: newId(), ex: e.id, target: { sets: x.sets, rest: x.rest_seconds, ...(timed ? { sec: Math.max(10, x.seconds || 30) } : { reps: [Math.min(x.reps_low, x.reps_high), Math.max(x.reps_low, x.reps_high)] as [number, number], rir: 2 }) }, ...(x.superset ? { group: x.superset.toUpperCase() } : {}) }];
      });
      if (missing.length) return { text: `These ids are not in the library: ${missing.join(', ')}. Use search_exercises, then try again.`, error: true };
      if (cant.length) return { text: `They don’t have the equipment for ${cant.join(', ')}. Choose alternatives, then try again.`, error: true };
      return { text: 'The workout is now shown as a card. Don’t repeat its contents; add a sentence or two of guidance.', card: { type: 'workout', name: i.name, why: i.why, kind: i.kind, slots } };
    }),
  def('propose_program', 'Build a multi-week training programme as a card. The app’s planner picks exercises, sets and lighter weeks from these settings, respecting equipment and limitations.',
    z.object({ goal: z.enum(GOALS), weekdays: z.array(z.number().int().min(0).max(6)).min(1).max(7).describe('Training days, Monday is 0.'), minutes: z.number().int().min(15).max(120), weeks: z.number().int().min(4).max(16), experience: z.enum(EXPERIENCE), focus: z.array(z.enum(MUSCLE_GROUP_IDS as [MuscleGroup, ...MuscleGroup[]])).max(2).describe('Muscle groups to give extra attention. Usually empty.'), equipment: z.array(z.enum(EQUIPMENT)).max(28).describe('Leave empty to use what they have.') }),
    (i, env) => {
      const p = env.profile;
      const program = generateProgram({ goal: i.goal, days: i.weekdays, minutes: i.minutes, weeks: i.weeks, experience: i.experience, focus: i.focus, equipment: i.equipment.length ? i.equipment : p.equipment, avoid: p.avoid, startDay: env.today, library: lib(env), ...(p.birthYear ? { age: Number(env.today.slice(0, 4)) - p.birthYear } : {}) });
      const name = (id: string) => lib(env).find((e) => e.id === id)?.name ?? id;
      return { card: { type: 'program', program }, text: `The programme is shown as a card. Contents:\n${program.sessions.map((s) => `Day ${s.weekday} ${s.name}, ${s.minutes} min: ${s.slots.map((x) => name(x.ex)).join(', ')}`).join('\n')}\nReasons: ${program.why.join(' ')}` };
    }),
  def('search_foods', 'Look up typical nutrition for a food in the USDA table. Use it before quoting numbers for a food.',
    z.object({ query: z.string().min(1).max(80) }),
    (i, env) => ({ text: searchFoods(i.query, { limit: 6 }).map((f) => { const n = f.per100; const r = (x?: number) => (x === undefined ? 'unknown' : Math.round(x * 10) / 10); return `${f.name}, per 100 g: ${env.showCalories ? `${r(n.kcal)} kcal, ` : ''}protein ${r(n.protein)} g, carbs ${r(n.carbs)} g, fat ${r(n.fat)} g, fibre ${r(n.fiber)} g. Portions: ${f.portions.slice(0, 3).map((x) => `${x.label} = ${Math.round(x.grams)} g`).join(', ')}`; }).join('\n') || 'Nothing found.' })),
  def('suggest_recipes', 'Show one to four recipes as cards. Results already respect their diet, allergies and dislikes.',
    z.object({ meal: z.enum([...MEALS, 'any']), text: z.string().max(60).describe('Ingredient or dish to look for. Empty for any.'), max_minutes: z.number().int().min(5).max(120), tags: z.array(z.enum(['budget', 'high-protein', 'high-fibre', 'batch', 'no-cook', 'before', 'after'])).max(3), why: z.string().max(200) }),
    (i, env) => {
      const pool = findRecipes({ ...filterFrom(env.profile), ...(i.meal === 'any' ? {} : { meal: i.meal }), text: i.text, maxMinutes: i.max_minutes, tags: i.tags as RecipeTag[] });
      const list = (pool.length ? pool : findRecipes({ ...filterFrom(env.profile), ...(i.meal === 'any' ? {} : { meal: i.meal }), text: i.text })).sort((a, b) => (b.perServing.protein ?? 0) - (a.perServing.protein ?? 0)).slice(0, 4);
      if (!list.length) return { text: 'No recipe in the app fits that. Suggest something simple in words instead, checking it against their allergies.' };
      return { card: { type: 'recipes', ids: list.map((r) => r.id), why: i.why }, text: `Shown as cards:\n${list.map((r) => `${r.name}, ${r.minutes} min, ${Math.round(r.perServing.protein ?? 0)} g protein, ${Math.round(r.perServing.fiber ?? 0)} g fibre`).join('\n')}` };
    }),
  def('propose_meal_plan', 'Plan meals for several days as a card, with a grocery list they can create from it. Respects diet, allergies and dislikes.',
    z.object({ days: z.number().int().min(1).max(7), meals: z.array(z.enum(MEALS)).min(1).max(4), max_minutes: z.number().int().min(10).max(90), low_cost: z.boolean(), people: z.number().int().min(1).max(8) }),
    (i, env) => {
      const p = { ...env.profile, cookMinutes: i.max_minutes, budget: i.low_cost ? 'low' as const : env.profile.budget };
      const t = dailyTargets(p, { targets: { mode: 'auto' } }, Number(env.today.slice(0, 4)));
      const plan = planMeals({ profile: p, targets: t, days: planDays(addDays(env.today, 0) as Day, i.days), meals: i.meals, people: i.people, seed: Math.floor(Math.random() * 1e6) });
      return { card: { type: 'mealplan', entries: plan.entries, notes: plan.notes }, text: `Shown as a card:\n${plan.entries.map((e) => `${e.day} ${e.meal}: ${recipeById(e.recipeId)?.name}`).join('\n')}${plan.notes.length ? `\nNotes: ${plan.notes.join(' ')}` : ''}` };
    }),
  def('propose_habit', 'Offer one small habit as a card they can add.',
    z.object({ name: z.string().min(1).max(50), per_week: z.number().int().min(1).max(7), cue: z.string().max(100).describe('What it is attached to, for example "after brushing your teeth".'), why: z.string().max(160) }),
    (i) => ({ text: 'The habit is shown as a card they can add.', card: { type: 'habit', name: i.name, perWeek: i.per_week, cue: i.cue, why: i.why } })),
];
export type ToolName = (typeof TOOLS)[number]['name'];

/** Checks the input against its schema before running, so a malformed call becomes a message the model can fix. */
export function runTool(name: string, input: unknown, env: ToolEnv): ToolResult {
  const t = TOOLS.find((x) => x.name === name);
  if (!t) return { text: `There is no tool called ${name}.`, error: true };
  const parsed = t.input.safeParse(input);
  if (!parsed.success) return { text: `The input was not valid: ${parsed.error.issues.slice(0, 4).map((i) => `${i.path.join('.') || 'input'}: ${i.message}`).join('; ')}`, error: true };
  try { return t.run(parsed.data, env); } catch (e) { return { text: `That didn’t work: ${e instanceof Error ? e.message : 'unknown error'}`, error: true }; }
}
export const toolSpecs = () => TOOLS.map((t) => ({ name: t.name, description: t.description, inputSchema: toJsonSchema(t.input) }));
