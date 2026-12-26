import { GOAL_INFO, MUSCLE_GROUPS, MUSCLE_GROUP_IDS, type Goal, type Meal, type MuscleGroup } from '../model/enums.ts';
import { addDays, type Day } from '../model/dates.ts';
import { formatWeight } from '../model/units.ts';
import { EXERCISES, findExercises, levelFor, needsLabel, substitutes, type Exercise } from '../exercises/index.ts';
import type { Data } from '../insights/data.ts';
import { rangeStats, setsByGroup, topLifts } from '../insights/stats.ts';
import { ageOf, dailyTargets } from '../nutrition/targets.ts';
import { filterFrom, findRecipes, planDays, planMeals, type RecipeFilter } from '../nutrition/planner.ts';
import type { RecipeTag } from '../foods/recipes.ts';
import { totals } from '../nutrition/day.ts';
import { groupRecovery, muscleRecovery, readiness, READY } from '../training/recovery.ts';
import { sessionsOn } from '../training/program.ts';
import { quickSession } from '../training/session.ts';
import { ROUTINES } from '../wellness/routines.ts';
import { newId } from '../model/ids.ts';
import { ARTICLES } from '../wellness/learn.ts';
import type { Card } from './tools.ts';

export interface BuiltinReply { text: string; cards: Card[] }
const say = (text: string, ...cards: Card[]): BuiltinReply => ({ text, cards });
const list = (a: string[]) => (a.length < 2 ? a.join('') : `${a.slice(0, -1).join(', ')} and ${a.at(-1)}`);

const GROUP_WORDS: Record<MuscleGroup, RegExp> = {
  chest: /\b(chest|pecs?|push day)\b/, back: /\b(back|lats?|pull day)\b/, shoulders: /\b(shoulders?|delts?)\b/, arms: /\b(arms?|biceps?|triceps?)\b/, legs: /\b(legs?|quads?|hamstrings?|calves|lower body)\b/, glutes: /\b(glutes?|bum|hips)\b/, core: /\b(core|abs|abdominals)\b/,
};
const GOAL_WORDS: [RegExp, Goal][] = [[/muscle|bigger|hypertrophy|bulk/, 'muscle'], [/strong|strength|powerlift/, 'strength'], [/endurance|run|cardio|stamina|marathon|5k|10k/, 'endurance'], [/mobil|flexib|stiff/, 'mobility'], [/sport|athlet|explosive|faster/, 'performance'], [/active|fit\b|fitness|healthy/, 'active']];

/** Finds the exercise a sentence is about, preferring the longest name that appears in it. */
export function exerciseIn(text: string, lib: readonly Exercise[] = EXERCISES): Exercise | undefined {
  const norm = (s: string) => ` ${s.toLowerCase().replace(/[’']/g, '').replace(/[^a-z0-9]+/g, ' ').replace(/\b(\w{3,}?)(es|s)\b/g, '$1').trim()} `;
  const t = norm(text);
  let best: Exercise | undefined; let len = 0;
  for (const e of lib) for (const n of [e.name, ...e.aliases]) { const k = norm(n); if (t.includes(k) && (k.length > len || (k.length === len && e.staple && !best?.staple))) { best = e; len = k.length; } }
  if (best) return best;
  const common: [RegExp, string][] = [[/\bsquat/, 'back-squat'], [/\bbench\b/, 'bench-press'], [/\bdeadlift/, 'deadlift'], [/\brow(s|ing)?\b/, 'barbell-row'], [/\bpull ?ups?\b/, 'pull-up'], [/\bpush ?ups?\b/, 'push-up'], [/\blunge/, 'reverse-lunge'], [/\bcurl/, 'dumbbell-curl'], [/\brdl/, 'romanian-deadlift']];
  const id = common.find(([r]) => r.test(text.toLowerCase()))?.[1];
  return id ? lib.find((e) => e.id === id) : undefined;
}

/**
 * Answers common questions from rules and the person's own data. Works offline and is always labelled as
 * the built-in coach, never as AI.
 */
export function builtinCoach(question: string, d: Data, today: Day, now: number, lib: readonly Exercise[] = EXERCISES): BuiltinReply {
  const q = question.toLowerCase().replace(/[’]/g, '\'');
  const p = d.profile;
  const u = d.settings.units;
  const has = (r: RegExp) => r.test(q);
  const age = ageOf(p, Number(today.slice(0, 4)));

  if (has(/chest pain|faint|passed out|can'?t breathe|numb|heart attack|stroke|severe pain|can'?t (put|bear) weight/)) return say('Stop exercising and get medical help now. If you have chest pain, trouble breathing, numbness or you fainted, call your local emergency number. Training can wait.');
  if (has(/purg|throw(ing)? up (my|after|food)|laxative|starv|hate my body|binge|anorex|bulimi|not eat(ing)? (anything|for)|stop eating/)) return say('That sounds really hard, and you don’t have to sort it out alone. Please talk to someone you trust, or a doctor, about how things are with food and your body. If you’d like, you can hide all calorie numbers in Settings, under Food. I’m glad to help with sleep, gentle movement or anything else that feels manageable today.');
  if (has(/lose (weight|fat|\d+)|weight loss|cut(ting)? (weight|calories|fat)|crash diet|fat loss|burn (belly )?fat|slim/)) return say(`I don’t set weight-loss targets. What reliably improves how you feel and perform is training a few times a week, eating enough protein and plants, and sleeping well. ${age !== undefined && age < 18 ? 'You are still growing, so please don’t restrict food. ' : ''}If weight is a medical concern, a doctor or dietitian can make a plan that is right for you. Want to start with a programme or some filling meals?`);

  const ex = exerciseIn(q, lib);
  if (ex && has(/replac|swap|substitut|instead of|alternative|don'?t have|can'?t do|hurts? (my|when)|without/)) {
    const subs = substitutes(ex, lib, { have: new Set(p.equipment), maxLevel: levelFor(p.experience), avoid: p.avoid }, 4);
    return say(subs.length ? `In place of ${ex.name.toLowerCase()}, try ${list(subs.slice(0, 3).map((s) => `${s.exercise.name.toLowerCase()} (${s.why.toLowerCase().replace(/\.$/, '')})`))}. All of them fit the equipment in your profile.${has(/hurt|pain/) ? ' If it keeps hurting, have a physio or doctor look at it.' : ''}` : `I couldn’t find a close match with your equipment. ${ex.easier}`, ...subs.slice(0, 2).map((s): Card => ({ type: 'exercise', id: s.exercise.id })));
  }
  if (ex && has(/how (do|should|can)|form|technique|explain|teach|what is|show me|proper/)) return say(`${ex.steps[0]} ${ex.steps[1] ?? ''} The mistake to watch for: ${ex.mistakes[0]?.replace(/^./, (c) => c.toLowerCase())} You need ${needsLabel(ex.needs)?.toLowerCase() || 'no equipment'}. Open the card for the full demonstration.`, { type: 'exercise', id: ex.id });

  if (has(/meal plan|plan (my|some|the) meals|plan .*(meals|dinners)|what to eat (this|for the) week/)) {
    const n = has(/week/) ? 7 : Number(/(\d)\s*(-| )?day/.exec(q)?.[1] ?? (has(/three/) ? 3 : 3));
    const t = dailyTargets(p, d.settings, Number(today.slice(0, 4)));
    const plan = planMeals({ profile: p, targets: t, days: planDays(today, Math.min(7, Math.max(1, n))), seed: now % 1e6 });
    return say(`Here is a plan for ${n} days that fits your preferences and cooking time. Repeats are on purpose, so you cook less. Add it and I’ll build the grocery list too.`, { type: 'mealplan', entries: plan.entries, notes: plan.notes });
  }
  if (has(/recipe|dinner|lunch|breakfast|snack|meal|cook|eat (before|after)|what (should|can|do) i eat/)) {
    const meal: Meal | undefined = has(/breakfast/) ? 'breakfast' : has(/lunch/) ? 'lunch' : has(/snack/) ? 'snack' : has(/dinner|tea\b/) ? 'dinner' : undefined;
    const tags = [has(/protein/) && 'high-protein', has(/cheap|budget|low.cost/) && 'budget', has(/fibre|fiber/) && 'high-fibre', has(/before/) && 'before', has(/after/) && 'after'].filter(Boolean) as RecipeTag[];
    const quick = has(/quick|fast|busy|easy/) ? 15 : undefined;
    const base: RecipeFilter = { ...filterFrom(p), ...(meal ? { meal } : {}), ...(quick ? { maxMinutes: quick } : {}) };
    let found = findRecipes({ ...base, tags });
    if (!found.length) found = findRecipes(base);
    const sorted = found.map((r) => ({ r, s: (r.perServing.protein ?? 0) / 40 + ((now / 1000 + r.id.length * 7919) % 100) / 100 })).sort((a, b) => b.s - a.s).slice(0, 3).map((x) => x.r);
    if (!sorted.length) return say('Nothing in the recipe collection fits all your preferences. You could loosen the cooking time in your profile, or add your own recipe.');
    const why = has(/before/) ? 'Carbs that sit well, eaten two or three hours ahead.' : has(/after/) ? 'Protein to repair and carbs to refuel. Any time in the next couple of hours is fine.' : has(/protein/) ? 'Each has a solid serving of protein.' : 'These fit your preferences.';
    return say(`${why} They respect your diet and allergy settings.`, { type: 'recipes', ids: sorted.map((r) => r.id), why });
  }
  if (has(/protein|how much (water|fibre|fiber|should i drink)|calorie|macro|hydrat/)) {
    const t = dailyTargets(p, d.settings, Number(today.slice(0, 4)));
    const eaten = totals(d.foodLogs.filter((l) => l.day === today));
    if (has(/water|drink|hydrat/)) return say(`Around ${(t.water / 1000).toFixed(1)} litres a day is a reasonable guide for you, more when it is hot or you sweat a lot. Tea, coffee and milk count. Pale yellow urine is a better check than any number.`);
    return say(`${t.why[0]} That makes about ${t.protein} g a day.${eaten.protein ? ` You have had about ${Math.round(eaten.protein)} g so far today.` : ''} Spread over three or four meals, that is ${Math.round(t.protein / 4)} to ${Math.round(t.protein / 3)} g each time.${has(/calorie/) && t.kcal && d.settings.showCalories ? ` Your energy guide is about ${t.kcal} kcal, give or take 10%.` : ''}`);
  }
  if (has(/programme|program|training plan|workout plan|routine for .* week|split/)) {
    const goal = GOAL_WORDS.find(([r]) => r.test(q))?.[1] ?? p.goals[0] ?? 'active';
    return say(`I can build that from your profile: ${GOAL_INFO[goal].label.toLowerCase()}, ${p.days.length} days a week, about ${p.minutes} minutes each. Open Train and choose “Build a programme” to see it, change anything, and start.`);
  }
  if (has(/stretch|mobility|loosen|stiff|tight/)) {
    const r = has(/run/) ? 'after-run' : has(/desk|sitting|neck|office/) ? 'desk-reset' : has(/bed|sleep|evening/) ? 'wind-down' : has(/morning|wake/) ? 'wake-up' : has(/hip|hamstring|leg/) ? 'hips-hamstrings' : has(/back/) ? 'back-ease' : 'full-body';
    const routine = ROUTINES.find((x) => x.id === r)!;
    return say(`${routine.name}: ${routine.blurb} You’ll find it with a guided timer under Recover.`, { type: 'workout', name: routine.name, why: routine.blurb, kind: 'mobility', slots: routine.steps.map((s) => ({ id: newId(), ex: s.ex, target: { sets: 1, sec: s.sec, rest: 0 } })) });
  }
  const ready = readiness({ today, sleepGoal: p.sleepMinutes, sleep: d.sleep, checkins: d.checkins, metrics: d.metrics, workouts: d.workouts });
  const recovery = muscleRecovery({ workouts: d.workouts, activities: d.activities, checkin: d.checkins.find((c) => c.day === today), sleep: d.sleep, now, find: d.find });
  const groups = groupRecovery(recovery);
  const tired = MUSCLE_GROUP_IDS.filter((g) => groups[g] < READY).map((g) => MUSCLE_GROUPS[g].label.toLowerCase());

  if (has(/workout|session|train (today|now)|exercise(s)? for/) && has(/build|make|give|create|minute|\bmin\b|for (my )?(chest|back|legs|arms|shoulders|core|abs|glutes)/)) {
    const minutes = Number(/(\d{2,3})\s*-?\s*min/.exec(q)?.[1] ?? 0) || (has(/quick|short/) ? 20 : p.minutes);
    const want = MUSCLE_GROUP_IDS.filter((g) => GROUP_WORDS[g].test(q));
    const none = has(/no equipment|bodyweight|body weight|without equipment|hotel/);
    const s = quickSession({ profile: p, goal: p.goals[0] ?? 'active', minutes, groups: want, recovery, library: lib, prefs: {}, seed: now % 1e6, ...(none ? { equipment: [] } : {}), ...(age !== undefined ? { age } : {}) });
    return say(`${s.why} It should take about ${minutes} minutes.`, { type: 'workout', name: s.name, why: s.why, kind: 'strength', slots: s.slots });
  }
  if (has(/tired|fatigue|exhaust|rest (today|day)|should i (train|rest|work ?out)|recover|sore|ready|what should i do/)) {
    const plan = d.programs.find((x) => x.status === 'active');
    const next = plan ? sessionsOn(plan, today)[0]?.session : undefined;
    const lead = ready.score === null ? 'You haven’t logged sleep or a check-in today, so I can’t judge how ready you are.' : `Your readiness is ${ready.score} out of 100. ${ready.advice}`;
    const low = ready.parts.filter((x) => x.score < 55).map((x) => `${x.label.toLowerCase()} (${x.detail.toLowerCase()})`);
    return say([lead, low.length ? `What is pulling it down: ${list(low.slice(0, 2))}.` : '', next ? `Your plan has ${next.name.toLowerCase()} today${ready.score !== null && ready.score < 45 ? ', and you can make it lighter once you start' : ''}.` : 'Nothing is planned today, so a walk or a rest are both good choices.', tired.length ? `Your ${list(tired.slice(0, 3))} could use a bit longer.` : ''].filter(Boolean).join(' '));
  }
  if (has(/sleep|insomnia|bedtime|nap/)) { const a = ARTICLES.find((x) => x.id === 'sleep')!; const nights = d.sleep.filter((s) => s.day > addDays(today, -7)); return say(`${nights.length >= 3 ? `You averaged ${(nights.reduce((n, s) => n + s.minutes, 0) / nights.length / 60).toFixed(1)} hours over ${nights.length} nights. ` : ''}${a.body[1]} ${a.body[2]}`); }
  if (has(/progress|how am i doing|how('s| is) my (training|week|progress)|trend|getting stronger/)) {
    const week = rangeStats(d, addDays(today, -6), today);
    const lifts = topLifts(d, today, 3).filter((l) => l.trend);
    const up = lifts.filter((l) => l.trend!.change > 0.02);
    return say([`In the last seven days you did ${week.sessions + week.activities} ${week.sessions + week.activities === 1 ? 'session' : 'sessions'} and ${week.minutes} active minutes.`, up.length ? `${list(up.map((l) => l.name))} ${up.length === 1 ? 'is' : 'are'} trending up, with a best estimated max of ${formatWeight(up[0]!.best, u)} on ${up[0]!.name.toLowerCase()}.` : lifts.length ? 'Your main lifts are holding steady.' : 'Log a few more sessions and I can show you how your lifts are moving.', 'There is more detail under Progress.'].join(' '));
  }
  if (has(/enough|volume|sets/) && MUSCLE_GROUP_IDS.some((g) => GROUP_WORDS[g].test(q))) {
    const g = MUSCLE_GROUP_IDS.find((x) => GROUP_WORDS[x].test(q))!;
    const n = Math.round(setsByGroup(d, addDays(today, -6), today)[g]);
    return say(`Your ${MUSCLE_GROUPS[g].label.toLowerCase()} did about ${n} hard ${n === 1 ? 'set' : 'sets'} in the last seven days. ${n >= 10 ? 'That is plenty for most people.' : n >= 6 ? 'That is a fair amount. A set or two more would help if you feel fresh.' : 'Around ten a week works well for most people, so there is room to add some.'}`);
  }
  if (has(/habit|consisten|motivat|discipline|stick (to|with)/)) { const a = ARTICLES.find((x) => x.id === 'habits')!; return say(`${a.body[1]} ${a.body[2]}`, { type: 'habit', name: 'Stretch for five minutes', perWeek: 3, cue: 'Right after brushing your teeth', why: 'Small enough for a bad day.' }); }
  if (ex) return say(`${ex.name} works your ${list(ex.primary.map((m) => m.replace('-', ' ')))}. ${ex.tips[0] ?? ''}`, { type: 'exercise', id: ex.id });
  const hit = findExercises(lib, { text: question }).filter((e) => e.staple)[0];
  if (hit && question.trim().split(/\s+/).length <= 4) return say(`Did you mean ${hit.name.toLowerCase()}?`, { type: 'exercise', id: hit.id });
  const article = ARTICLES.find((a) => a.title.toLowerCase().split(/\W+/).filter((w) => w.length > 5).some((w) => q.includes(w)));
  if (article) return say(`${article.body[0]} ${article.takeaway}`);
  return say('I’m the built-in coach, so I work from set rules and can’t hold an open conversation. I can build a workout, explain an exercise, find a swap, suggest recipes, plan meals, check your readiness, or sum up your progress. Try “a 30 minute leg workout” or “how do I do a hip thrust?”');
}
