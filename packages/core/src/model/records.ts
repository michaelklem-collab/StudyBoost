import { z } from 'zod';
import { ACTIVITY_TYPES, ALLERGENS, DAY_TIMES, DIETS, EQUIPMENT, EXPERIENCE, GOALS, HURDLES, JOINTS, LIKES, MEALS, MUSCLE_GROUP_IDS, MUSCLES } from './enums.ts';
import { NUTRIENT_KEYS } from '../foods/nutrients.ts';

/** Everything a person records, validated the same way in the browser and on the server. */

const id = z.string().min(1).max(80).regex(/^[\w:.\-|]+$/);
const text = (max: number) => z.string().max(max);
const day = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);
const ms = z.number().int().nonnegative();
const num = (min: number, max: number) => z.number().min(min).max(max);
const five = z.number().int().min(1).max(5);
const time = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);

export const nutritionSchema = z.partialRecord(z.enum(NUTRIENT_KEYS), z.number().min(0).max(1_000_000));

export const profileSchema = z.object({
  name: text(60).default(''),
  /** A small square picture. It goes to the person's own devices and nobody else's. */
  photo: z.string().max(60_000).regex(/^data:image\/jpeg;base64,[A-Za-z0-9+/=]+$/).optional(),
  about: text(160).default(''),
  birthYear: z.number().int().min(1900).max(2100).optional(),
  /** Only used in the energy estimate. */
  sex: z.enum(['female', 'male', 'unspecified']).default('unspecified'),
  heightCm: num(90, 250).optional(),
  weightKg: num(25, 400).optional(),
  experience: z.enum(EXPERIENCE).default('beginner'),
  goals: z.array(z.enum(GOALS)).max(8).default(['active']),
  days: z.array(z.number().int().min(0).max(6)).max(7).default([0, 2, 4]),
  minutes: z.number().int().min(10).max(180).default(45),
  equipment: z.array(z.enum(EQUIPMENT)).max(40).default([]),
  avoid: z.array(z.enum(JOINTS)).max(8).default([]),
  /** Muscle groups to give a little more work. */
  focus: z.array(z.enum(MUSCLE_GROUP_IDS)).max(7).default([]),
  likes: z.array(z.enum(LIKES)).max(5).default([]),
  hurdle: z.enum(HURDLES).optional(),
  /** When training usually fits. */
  when: z.enum(DAY_TIMES).optional(),
  /** Sessions a week over the last month, before the plan began. */
  lately: num(0, 7).optional(),
  /** Rough starting points: push-ups and squats in one go, and minutes of steady movement. */
  able: z.object({ push: num(0, 200).optional(), squat: num(0, 500).optional(), steady: num(0, 300).optional() }).default({}),
  /** Asked for a gentler plan for health reasons. The reason itself is never asked for or kept. */
  careful: z.boolean().default(false),
  /** How active days are apart from training. */
  activity: z.enum(['low', 'light', 'moderate', 'high']).default('light'),
  diet: z.enum(DIETS).default('everything'),
  allergens: z.array(z.enum(ALLERGENS)).max(9).default([]),
  dislikes: z.array(text(60)).max(40).default([]),
  budget: z.enum(['low', 'any']).default('any'),
  cookMinutes: z.number().int().min(5).max(120).default(40),
  sleepMinutes: z.number().int().min(300).max(720).default(480),
  bedtime: time.default('22:45'),
  onboardedAt: ms.optional(),
});
export type Profile = z.infer<typeof profileSchema>;

export const NOTICE_KINDS = ['workout', 'rest', 'water', 'habits', 'weekly', 'recovery', 'breaks', 'bedtime', 'social'] as const;
export type NoticeKind = (typeof NOTICE_KINDS)[number];

export const settingsSchema = z.object({
  units: z.enum(['metric', 'imperial']).default('metric'),
  theme: z.enum(['dark', 'light', 'system']).default('dark'),
  firstDay: z.union([z.literal(0), z.literal(6)]).default(0),
  /** Default rest in seconds for main, supporting and small lifts. */
  rest: z.tuple([num(15, 600), num(15, 600), num(15, 600)]).default([150, 90, 60]),
  autoRest: z.boolean().default(true),
  sounds: z.boolean().default(true),
  haptics: z.boolean().default(true),
  keepAwake: z.boolean().default(true),
  /** Spoken cues in guided workouts and step-by-step demonstrations. */
  voice: z.boolean().default(true),
  /** Who demonstrates: a different person for each exercise, or one the person puts together. */
  figure: z.object({ who: z.enum(['mix', 'a', 'b']).default('mix'), skin: num(0, 5).default(2), hair: num(0, 5).default(1) }).prefault({}),
  askEffort: z.boolean().default(true),
  /** Shows a workout one move at a time with the figure, instead of as a list. */
  guide: z.boolean().default(true),
  /** Spoken updates while a route is recorded, whether the clock waits when someone stops, and the street map, which is asked about first because its pictures come from another site. */
  run: z.object({ voice: z.boolean().default(true), wait: z.boolean().default(false), streets: z.enum(['ask', 'on', 'off']).default('ask') }).prefault({}),
  /** Days between reminders to take a progress photo. 0 is off. */
  photoDays: num(0, 90).default(0),
  /** When off, food screens show balance and variety with no calorie numbers. */
  showCalories: z.boolean().default(true),
  targets: z.object({
    mode: z.enum(['auto', 'custom']).default('auto'),
    kcal: num(800, 8000).optional(), protein: num(20, 400).optional(), carbs: num(20, 1200).optional(),
    fat: num(20, 400).optional(), fiber: num(10, 100).optional(), water: num(500, 8000).optional(),
  }).prefault({}),
  cards: z.array(text(30)).max(30).default([]),
  hiddenCards: z.array(text(30)).max(30).default([]),
  bar: z.object({ kg: num(0, 60).default(20), plates: z.array(num(0.1, 60)).max(14).default([25, 20, 15, 10, 5, 2.5, 1.25]) }).prefault({}),
  heart: z.object({ max: num(100, 240).optional(), rest: num(30, 120).optional() }).prefault({}),
  notices: z.partialRecord(z.enum(NOTICE_KINDS), z.object({ on: z.boolean(), at: time.optional(), every: num(30, 480).optional(), from: time.optional(), to: time.optional() })).default({}),
  quiet: z.object({ on: z.boolean().default(true), from: time.default('21:30'), to: time.default('07:30') }).prefault({}),
  ai: z.object({
    consentAt: ms.optional(),
    training: z.boolean().default(true), nutrition: z.boolean().default(true), recovery: z.boolean().default(true), profile: z.boolean().default(true),
  }).prefault({}),
  showWeight: z.boolean().default(false),
  music: z.array(z.object({ name: text(80), url: z.url().max(400) })).max(20).default([]),
});
export type Settings = z.infer<typeof settingsSchema>;

export const SET_KINDS = ['work', 'warmup', 'drop', 'failure'] as const;
export type SetKind = (typeof SET_KINDS)[number];

export const setSchema = z.object({
  id, kind: z.enum(SET_KINDS).default('work'),
  kg: num(0, 1500).optional(), reps: z.number().int().min(0).max(1000).optional(), sec: num(0, 86_400).optional(), m: num(0, 1_000_000).optional(),
  /** Reps in reserve: how many more could have been done. */
  rir: num(0, 10).optional(),
  done: z.boolean().default(false), at: ms.optional(),
});
export type SetEntry = z.infer<typeof setSchema>;

export const targetSchema = z.object({
  sets: z.number().int().min(1).max(20),
  reps: z.tuple([z.number().int().min(1).max(200), z.number().int().min(1).max(200)]).optional(),
  sec: num(5, 14_400).optional(), m: num(10, 500_000).optional(), rir: num(0, 6).optional(), rest: num(0, 900).optional(),
  warmups: z.number().int().min(0).max(5).optional(),
});
export type Target = z.infer<typeof targetSchema>;

const slotSchema = z.object({
  id, ex: id, target: targetSchema,
  /** Exercises sharing a letter are done back to back. */
  group: text(8).optional(), why: text(300).optional(), note: text(500).optional(),
});
export type Slot = z.infer<typeof slotSchema>;

export const workoutExerciseSchema = z.object({
  id, ex: id, name: text(80), note: text(1000).optional(), group: text(8).optional(), target: targetSchema.optional(),
  why: text(300).optional(), sets: z.array(setSchema).max(60),
});
export type WorkoutExercise = z.infer<typeof workoutExerciseSchema>;

export const workoutSchema = z.object({
  name: text(100), day, startedAt: ms, endedAt: ms.optional(), exercises: z.array(workoutExerciseSchema).max(60),
  note: text(4000).optional(), feel: z.enum(['easy', 'right', 'hard']).optional(),
  templateId: id.optional(), programId: id.optional(), sessionId: id.optional(), kind: z.enum(['strength', 'mobility', 'conditioning']).default('strength'),
  hr: z.object({ avg: num(20, 260), max: num(20, 260), curve: z.array(num(0, 260)).max(400).optional() }).optional(),
  source: text(20).default('app'),
});
export type Workout = z.infer<typeof workoutSchema>;

export const templateSchema = z.object({
  name: text(100), note: text(1000).optional(), slots: z.array(slotSchema).max(60), order: z.number().optional(), source: text(20).default('mine'),
});
export type Template = z.infer<typeof templateSchema>;

export const programSchema = z.object({
  name: text(100), goal: z.enum(GOALS), startDay: day, weeks: z.number().int().min(1).max(52), status: z.enum(['active', 'paused', 'done']),
  sessions: z.array(z.object({ id, name: text(60), focus: text(160), weekday: z.number().int().min(0).max(6), slots: z.array(slotSchema).max(30), minutes: num(5, 240) })).max(7),
  phases: z.array(z.object({ week: z.number().int().min(1).max(52), label: text(40), sets: num(-3, 3), rir: num(0, 5), note: text(300) })).max(52),
  why: z.array(text(400)).max(14), log: z.array(z.object({ day, text: text(300) })).max(60).default([]),
  /** Sessions moved to a different date: original day → new day, or "skip". */
  moves: z.record(day, z.union([day, z.literal('skip')])).default({}),
});
export type Program = z.infer<typeof programSchema>;
export type ProgramSession = Program['sessions'][number];

export const activitySchema = z.object({
  type: z.enum(ACTIVITY_TYPES), name: text(100).optional(), day, startedAt: ms, sec: num(0, 1_000_000), movingSec: num(0, 1_000_000).optional(),
  m: num(0, 2_000_000).optional(), up: num(0, 30_000).optional(), avgHr: num(20, 260).optional(), maxHr: num(20, 260).optional(), kcal: num(0, 30_000).optional(),
  /** Encoded polyline (precision 5) and matching seconds, altitude and heart rate. */
  line: text(20_000).optional(), at: z.array(num(0, 1_000_000)).max(1500).optional(), alt: z.array(num(-500, 9000)).max(1500).optional(), hr: z.array(num(0, 260)).max(1500).optional(),
  /** The guided session it followed. */ guide: text(40).optional(),
  feel: z.enum(['easy', 'right', 'hard']).optional(), note: text(2000).optional(), source: text(20).default('manual'), ext: text(120).optional(),
});
export type Activity = z.infer<typeof activitySchema>;

const portionSchema = z.object({ label: text(60), grams: num(0.1, 20_000) });
export const foodSchema = z.object({
  name: text(140), brand: text(100).optional(), group: text(12), per100: nutritionSchema, portions: z.array(portionSchema).max(20),
  source: z.enum(['usda', 'off', 'usda-branded', 'custom', 'recipe', 'ai']), barcode: text(20).optional(), flags: z.array(text(20)).max(20).optional(), note: text(300).optional(), aliases: z.array(text(60)).max(20).optional(),
});
export type FoodRecord = z.infer<typeof foodSchema>;

export const foodLogSchema = z.object({
  day, meal: z.enum(MEALS), at: ms, name: text(140), foodId: text(200).optional(), recipeId: id.optional(), group: text(12).optional(),
  grams: num(0, 20_000), label: text(80).optional(), qty: num(0, 1000).optional(), n: nutritionSchema,
  /** Grams of fruit and vegetables, for foods and recipes where that is known. */
  produce: num(0, 20_000).optional(),
  source: z.enum(['search', 'barcode', 'photo', 'label', 'manual', 'recipe', 'meal', 'import']).default('search'),
  /** For photo estimates: the plausible range, kept so the diary stays honest. */
  range: z.object({ lo: num(0, 20_000), hi: num(0, 20_000), confidence: z.enum(['low', 'medium', 'high']) }).optional(),
});
export type FoodLog = z.infer<typeof foodLogSchema>;

const mealItemSchema = z.object({ name: text(140), foodId: text(200).optional(), group: text(12).optional(), grams: num(0, 20_000), label: text(80).optional(), qty: num(0, 1000).optional(), n: nutritionSchema, produce: num(0, 20_000).optional() });
export type MealItem = z.infer<typeof mealItemSchema>;
export const savedMealSchema = z.object({ name: text(100), items: z.array(mealItemSchema).max(40) });
export type SavedMeal = z.infer<typeof savedMealSchema>;

export const customRecipeSchema = z.object({
  name: text(100), meals: z.array(z.enum(MEALS)).max(4), minutes: num(0, 1440), servings: num(1, 50), items: z.array(mealItemSchema).max(60), steps: z.array(text(600)).max(30), note: text(1000).optional(),
});
export type CustomRecipe = z.infer<typeof customRecipeSchema>;

export const waterSchema = z.object({ day, ml: num(0, 10_000), at: ms });
export const sleepSchema = z.object({
  day, minutes: num(0, 1440), bed: time.optional(), wake: time.optional(), quality: five.optional(), source: text(20).default('manual'),
});
export type Sleep = z.infer<typeof sleepSchema>;
export const checkinSchema = z.object({
  day, energy: five, soreness: five, stress: five, sore: z.array(z.enum(MUSCLE_GROUP_IDS as [string, ...string[]])).max(8).default([]), note: text(500).optional(),
});
export type Checkin = z.infer<typeof checkinSchema>;

export const AUTO_HABITS = ['workout', 'water', 'sleep', 'protein', 'produce', 'mobility', 'checkin', 'active'] as const;
export const habitSchema = z.object({
  name: text(60), icon: text(30), kind: z.enum(['check', 'count', 'auto']), auto: z.enum(AUTO_HABITS).optional(), target: num(1, 10_000).default(1), unit: text(20).optional(),
  perWeek: z.number().int().min(1).max(7).default(5), createdDay: day, order: z.number().default(0), archived: z.boolean().default(false), remindAt: time.optional(), cue: text(120).optional(),
});
export type Habit = z.infer<typeof habitSchema>;
export const habitLogSchema = z.object({ habitId: id, day, value: num(0, 100_000) });
export type HabitLog = z.infer<typeof habitLogSchema>;

export const goalSchema = z.object({
  goal: z.enum(GOALS), title: text(100), why: text(400).optional(), startDay: day, targetDay: day.optional(), status: z.enum(['active', 'done', 'paused']).default('active'),
  measure: z.discriminatedUnion('type', [
    z.object({ type: z.literal('lift'), ex: id, from: num(0, 1500), to: num(0, 1500) }),
    z.object({ type: z.literal('sessions'), perWeek: num(1, 14), weeks: num(1, 52) }),
    z.object({ type: z.literal('distance'), activity: z.enum(ACTIVITY_TYPES), m: num(100, 1_000_000) }),
    z.object({ type: z.literal('sleep'), minutes: num(300, 720), nights: num(1, 7), weeks: num(1, 52) }),
    z.object({ type: z.literal('habit'), habitId: id, weeks: num(1, 52) }),
    /** The most reps, or the longest hold, in one set. */
    z.object({ type: z.literal('best'), ex: id, unit: z.enum(['reps', 'sec']), from: num(0, 5000), to: num(1, 5000) }),
    z.object({ type: z.literal('steps') }),
  ]),
  milestones: z.array(z.object({ id, title: text(140), doneDay: day.optional() })).max(12).default([]),
});
export type GoalRecord = z.infer<typeof goalSchema>;

export const METRICS = ['restingHr', 'hrv', 'weight', 'steps'] as const;
export const metricSchema = z.object({ kind: z.enum(METRICS), day, value: num(0, 200_000), source: text(20).default('manual') });
export type Metric = z.infer<typeof metricSchema>;

export const mealPlanSchema = z.object({ entries: z.array(z.object({ id, day, meal: z.enum(MEALS), recipeId: id, servings: num(0.25, 20), logged: z.boolean().optional() })).max(60), note: text(500).optional() });
export type MealPlan = z.infer<typeof mealPlanSchema>;
export const grocerySchema = z.object({ name: text(100), food: id.optional(), grams: num(0, 100_000).optional(), label: text(80).optional(), aisle: text(30), checked: z.boolean().default(false), custom: z.boolean().default(false) });
export type Grocery = z.infer<typeof grocerySchema>;

export const wellnessSchema = z.object({ day, at: ms, kind: z.enum(['breathing', 'mobility', 'stretch', 'break']), routine: text(60), sec: num(0, 36_000) });
export type Wellness = z.infer<typeof wellnessSchema>;

export const coachThreadSchema = z.object({
  title: text(100), startedAt: ms,
  messages: z.array(z.object({ id, role: z.enum(['user', 'coach']), text: text(12_000), at: ms, cards: z.array(z.record(z.string(), z.unknown())).max(8).optional(), engine: text(20).optional(), error: z.boolean().optional() })).max(200),
});
export type CoachThread = z.infer<typeof coachThreadSchema>;

export const exercisePrefSchema = z.object({ fav: z.boolean().optional(), hidden: z.boolean().optional(), note: text(1000).optional(), rest: num(0, 900).optional() });
export type ExercisePref = z.infer<typeof exercisePrefSchema>;
export const customExerciseSchema = z.object({
  name: text(80), pattern: text(24), track: z.enum(['weight-reps', 'reps', 'bodyweight', 'assisted', 'time', 'weight-time', 'distance-time']), needs: z.array(z.enum(EQUIPMENT)).max(6),
  primary: z.array(z.enum(MUSCLES)).min(1).max(6), secondary: z.array(z.enum(MUSCLES)).max(8).default([]), note: text(1000).optional(), unilateral: z.boolean().default(false),
});
export type CustomExercise = z.infer<typeof customExerciseSchema>;

export const badgeSchema = z.object({ badge: text(40), day, value: z.number().optional() });
export type Badge = z.infer<typeof badgeSchema>;

/** A follow-along session someone made. */
export const followSchema = z.object({ name: text(100), work: num(10, 300), rest: num(0, 180), pause: num(0, 300), rounds: z.number().int().min(1).max(12), moves: z.array(id).min(1).max(20), warm: z.boolean().default(true), cool: z.boolean().default(true) });
export type FollowRecord = z.infer<typeof followSchema>;

export const COLLECTIONS = {
  profile: profileSchema, settings: settingsSchema, workouts: workoutSchema, templates: templateSchema, programs: programSchema, activities: activitySchema,
  foods: foodSchema, foodLogs: foodLogSchema, savedMeals: savedMealSchema, recipes: customRecipeSchema, water: waterSchema, sleep: sleepSchema, checkins: checkinSchema,
  habits: habitSchema, habitLogs: habitLogSchema, goals: goalSchema, metrics: metricSchema, mealPlans: mealPlanSchema, groceries: grocerySchema, wellness: wellnessSchema,
  coachThreads: coachThreadSchema, exercisePrefs: exercisePrefSchema, customExercises: customExerciseSchema, badges: badgeSchema, follows: followSchema,
} as const;
export type CollectionName = keyof typeof COLLECTIONS;
export const COLLECTION_NAMES = Object.keys(COLLECTIONS) as CollectionName[];
export type RecordOf<C extends CollectionName> = z.infer<(typeof COLLECTIONS)[C]>;
/** A record as the app holds it. */
export type Stored<C extends CollectionName> = RecordOf<C> & { id: string };

/** The one record in `profile` and `settings`. */
export const ME = 'me';

export const changeSchema = z.object({
  c: z.enum(COLLECTION_NAMES as [CollectionName, ...CollectionName[]]),
  id,
  /** When it was last edited, by the device that edited it. Later edits win. */
  t: ms,
  /** The record, or null when it was deleted. */
  d: z.unknown().nullable(),
});
export interface Change { c: CollectionName; id: string; t: number; d: unknown }
export const syncRequestSchema = z.object({ cursor: z.number().int().nonnegative(), changes: z.array(changeSchema).max(500) });
export interface SyncResponse {
  cursor: number; more: boolean; changes: Change[]; rejected: { c: string; id: string; reason: string }[];
  /** The server's clock, so a device with a wrong clock can correct the times it writes. */
  now: number;
}
/** Largest record the server accepts, in characters of JSON. */
export const MAX_RECORD = 120_000;

export const parseRecord = <C extends CollectionName>(c: C, d: unknown): RecordOf<C> => COLLECTIONS[c].parse(d) as RecordOf<C>;
export const defaultProfile = (): Profile => profileSchema.parse({});
export const defaultSettings = (): Settings => settingsSchema.parse({});
