import { GOAL_INFO, HURDLE_INFO, JOINT_LABEL, LIKE_LABEL, DIET_LABEL, ALLERGEN_LABEL, EQUIPMENT_LABEL, MUSCLE_GROUPS, ACTIVITY_LABEL } from '../model/enums.ts';
import { addDays, dayRange, WEEKDAYS_SHORT, weekdayIndex, type Day } from '../model/dates.ts';
import { formatDistance, formatWeight } from '../model/units.ts';
import { ageOf, dailyTargets } from '../nutrition/targets.ts';
import { nutritionWeek } from '../nutrition/day.ts';
import { groupRecovery, muscleRecovery, readiness } from '../training/recovery.ts';
import { phaseOn, programWeek, sessionsOn } from '../training/program.ts';
import { workoutSets } from '../training/sets.ts';
import type { Data } from '../insights/data.ts';
import { activeWeeks, rangeStats, recentPrs, setsByGroup, topLifts } from '../insights/stats.ts';
import { habitStats } from '../insights/habits.ts';

export interface Shares { training: boolean; nutrition: boolean; recovery: boolean; profile: boolean }

/**
 * The facts the coach gets to see, as short plain lines. Only the areas the person switched on are
 * included, and never their name, email, photos, notes or location.
 */
export function coachContext(d: Data, today: Day, now: number, share: Shares = d.settings.ai): string {
  const u = d.settings.units;
  const p = d.profile;
  const out: string[] = [`Today: ${WEEKDAYS_SHORT[weekdayIndex(today)]} ${today}. Units: ${u}.`];
  const age = ageOf(p, Number(today.slice(0, 4)));
  if (age !== undefined && age < 18) out.push('Under 18: yes.');
  if (share.profile) {
    out.push(`Goals: ${p.goals.map((g) => GOAL_INFO[g].label).join(', ')}. Experience: ${p.experience}. Trains ${p.days.length} days a week for about ${p.minutes} minutes.`);
    out.push(`Equipment: ${p.equipment.length ? p.equipment.map((e) => EQUIPMENT_LABEL[e]).join(', ') : 'none, body weight only'}.`);
    if (p.avoid.length) out.push(`Go easy on: ${p.avoid.map((j) => JOINT_LABEL[j]).join(', ')}.`);
    if (p.careful) out.push('They asked for a gentle plan for health reasons they have not given. Suggest nothing hard, and point to their doctor for anything medical.');
    if (p.focus.length) out.push(`Wants extra work on: ${p.focus.map((g) => MUSCLE_GROUPS[g].label.toLowerCase()).join(', ')}.`);
    if (p.likes.length) out.push(`Likes: ${p.likes.map((x) => LIKE_LABEL[x].toLowerCase()).join(', ')}.`);
    if (p.hurdle) out.push(`What gets in the way: ${HURDLE_INFO[p.hurdle].label.toLowerCase()}.`);
    if (age !== undefined && age >= 18) out.push(`Age ${age}.`);
  }
  if (share.nutrition) {
    const t = dailyTargets(p, d.settings, Number(today.slice(0, 4)));
    out.push(`Eats: ${DIET_LABEL[p.diet]}.${p.allergens.length ? ` Allergies (never suggest): ${p.allergens.map((a) => ALLERGEN_LABEL[a]).join(', ')}.` : ''}${p.dislikes.length ? ` Dislikes: ${p.dislikes.join(', ')}.` : ''}${p.budget === 'low' ? ' Prefers low-cost meals.' : ''} Cooks for up to ${p.cookMinutes} minutes.`);
    out.push(`Daily guides: protein ${t.protein} g, fibre ${t.fiber} g, water ${t.water} ml${t.kcal && d.settings.showCalories ? `, energy ${t.kcal} kcal` : ''}.${d.settings.showCalories ? '' : ' They have hidden calories. Do not mention calorie numbers.'}`);
    const w = nutritionWeek(d.foodLogs, dayRange(addDays(today, -6), today), t);
    if (w.days) out.push(`Food diary, last 7 days: ${w.days} days logged, averaging ${Math.round(w.avg.protein ?? 0)} g protein and ${Math.round(w.avg.fiber ?? 0)} g fibre. Five fruit and veg on ${w.produceDays} days.`);
    const eaten = d.foodLogs.filter((l) => l.day === today);
    if (eaten.length) out.push(`Eaten today: ${eaten.map((l) => l.name).slice(0, 14).join(', ')}. Protein so far ${Math.round(eaten.reduce((n, l) => n + (l.n.protein ?? 0), 0))} g.`);
  }
  if (share.training) {
    const week = rangeStats(d, addDays(today, -6), today);
    out.push(`Last 7 days: ${week.sessions} workouts, ${week.activities} activities, ${week.minutes} minutes, ${week.sets} sets. Active ${activeWeeks(d, today)} weeks in a row.`);
    const plan = d.programs.find((x) => x.status === 'active');
    if (plan) {
      const w = programWeek(plan, today);
      const ph = phaseOn(plan, today);
      out.push(`Programme: ${plan.name}${w ? `, week ${w} of ${plan.weeks}${ph ? ` (${ph.label})` : ''}` : ''}.`);
      const coming = Array.from({ length: 4 }, (_, i) => addDays(today, i)).flatMap((day) => sessionsOn(plan, day).map((s) => `${day === today ? 'today' : WEEKDAYS_SHORT[weekdayIndex(day)]}: ${s.session.name} (${s.session.slots.map((x) => d.find(x.ex)?.name ?? x.ex).join(', ')})`));
      if (coming.length) out.push(`Coming up: ${coming.join('; ')}.`);
    }
    const recent = d.workouts.filter((w) => w.endedAt).sort((a, b) => b.startedAt - a.startedAt).slice(0, 5);
    for (const w of recent) out.push(`${w.day} ${w.name}: ${w.exercises.slice(0, 8).map((x) => { const best = x.sets.filter((s) => s.done && s.kind !== 'warmup').sort((a, b) => (b.kg ?? 0) - (a.kg ?? 0) || (b.reps ?? 0) - (a.reps ?? 0))[0]; return `${x.name} ${x.sets.filter((s) => s.done && s.kind !== 'warmup').length} sets${best ? `, best ${best.kg ? `${formatWeight(best.kg, u)} × ` : ''}${best.reps ?? `${best.sec ?? 0} s`}` : ''}`; }).join('; ')}${w.feel ? `. Felt ${w.feel === 'right' ? 'about right' : `too ${w.feel}`}` : ''}. ${workoutSets(w)} sets.`);
    for (const a of [...d.activities].sort((x, y) => y.startedAt - x.startedAt).slice(0, 3)) out.push(`${a.day} ${ACTIVITY_LABEL[a.type]}: ${Math.round((a.movingSec ?? a.sec) / 60)} minutes${a.m ? `, ${formatDistance(a.m, u)}` : ''}${a.avgHr ? `, average heart rate ${a.avgHr}` : ''}.`);
    const lifts = topLifts(d, today, 5);
    if (lifts.length) out.push(`Main lifts, estimated max: ${lifts.map((l) => `${l.name} ${formatWeight(l.best, u)}${l.trend ? ` (${l.trend.change > 0.02 ? 'rising' : l.trend.change < -0.02 ? 'falling' : 'level'} over 12 weeks)` : ''}`).join('; ')}.`);
    const prs = recentPrs(d, addDays(today, -28)).slice(0, 5);
    if (prs.length) out.push(`Recent bests: ${prs.map((x) => `${x.name} on ${x.day}`).join(', ')}.`);
    const g = setsByGroup(d, addDays(today, -6), today);
    if (week.sets) out.push(`Hard sets this week: ${Object.entries(g).map(([k, n]) => `${MUSCLE_GROUPS[k as keyof typeof MUSCLE_GROUPS].label.toLowerCase()} ${Math.round(n)}`).join(', ')}.`);
  }
  if (share.recovery) {
    const r = readiness({ today, sleepGoal: p.sleepMinutes, sleep: d.sleep, checkins: d.checkins, metrics: d.metrics, workouts: d.workouts });
    out.push(r.score === null ? 'Readiness: nothing logged today.' : `Readiness today ${r.score}/100 (${r.label}): ${r.parts.map((x) => `${x.label} ${x.detail}`).join('; ')}.`);
    const nights = d.sleep.filter((s) => s.day > addDays(today, -7));
    if (nights.length) out.push(`Sleep, last ${nights.length} logged nights: ${(nights.reduce((n, s) => n + s.minutes, 0) / nights.length / 60).toFixed(1)} hours on average. Goal ${(p.sleepMinutes / 60).toFixed(1)}.`);
    if (share.training) {
      const rec = groupRecovery(muscleRecovery({ workouts: d.workouts, activities: d.activities, checkin: d.checkins.find((c) => c.day === today), sleep: d.sleep, now, find: d.find }));
      out.push(`Estimated muscle recovery: ${Object.entries(rec).map(([k, n]) => `${MUSCLE_GROUPS[k as keyof typeof MUSCLE_GROUPS].label.toLowerCase()} ${n}%`).join(', ')}.`);
    }
    const habits = d.habits.filter((h) => !h.archived);
    if (habits.length) out.push(`Habits this week: ${habits.map((h) => { const s = habitStats(h, today, d); return `${h.name} ${s.week}/${s.aim}`; }).join(', ')}.`);
  }
  return out.join('\n').slice(0, 9000);
}
