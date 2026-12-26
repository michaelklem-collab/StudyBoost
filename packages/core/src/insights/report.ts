import { MUSCLE_GROUPS } from '../model/enums.ts';
import { addDays, dayRange, startOfWeek, type Day } from '../model/dates.ts';
import { formatDistance, formatVolume, formatWeight } from '../model/units.ts';
import { nutritionWeek } from '../nutrition/day.ts';
import { dailyTargets } from '../nutrition/targets.ts';
import { lighterWeekSigns } from '../training/recovery.ts';
import { PR_LABEL } from '../training/sets.ts';
import type { Data } from './data.ts';
import { habitStats } from './habits.ts';
import { patterns, quietGroups, rangeStats, recentPrs, setsByGroup, topLifts, type Finding } from './stats.ts';

export interface ReportLine { text: string; kind: 'win' | 'pattern' | 'next' }
export interface WeeklyReport {
  start: Day; end: Day; headline: string; summary: string;
  stats: { label: string; value: string; note?: string }[];
  wins: string[]; patterns: Finding[]; next: { text: string; why: string }[];
  empty: boolean;
}

const plural = (n: number, one: string, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
const hm = (min: number) => `${Math.floor(min / 60)} h${Math.round(min % 60) ? ` ${Math.round(min % 60)} min` : ''}`;
const mean = (a: number[]) => a.reduce((x, y) => x + y, 0) / Math.max(1, a.length);

/** A week in plain language, written from the person's own logs. Every sentence can be traced to a number. */
export function weeklyReport(d: Data, start: Day, today: Day): WeeklyReport {
  const end = addDays(start, 6);
  const u = d.settings.units;
  const now = rangeStats(d, start, end);
  const before = rangeStats(d, addDays(start, -7), addDays(start, -1));
  const usual = [1, 2, 3, 4].map((i) => rangeStats(d, addDays(start, -7 * i), addDays(start, -7 * i + 6)));
  const total = now.sessions + now.activities;
  const usualTotal = mean(usual.map((x) => x.sessions + x.activities));
  const days = dayRange(start, end);
  const sleep = d.sleep.filter((s) => s.day >= start && s.day <= end);
  const checks = d.checkins.filter((c) => c.day >= start && c.day <= end);
  const targets = dailyTargets(d.profile, d.settings, Number(start.slice(0, 4)));
  const food = nutritionWeek(d.foodLogs, days, targets);
  const prs = recentPrs(d, start).filter((p) => p.day <= end);
  const done = today > end;
  const plan = d.profile.days.length;

  const stats: WeeklyReport['stats'] = [
    { label: 'Sessions', value: String(total), note: before.sessions + before.activities ? `${before.sessions + before.activities} the week before` : undefined },
    { label: 'Active time', value: now.minutes ? hm(now.minutes) : '0 min', note: before.minutes ? `${hm(before.minutes)} before` : undefined },
  ];
  if (now.volume) stats.push({ label: 'Lifted', value: formatVolume(now.volume, u), note: plural(now.sets, 'set') });
  if (now.distance) stats.push({ label: 'Distance', value: formatDistance(now.distance, u) });
  if (sleep.length) stats.push({ label: 'Sleep', value: hm(mean(sleep.map((s) => s.minutes))), note: `${plural(sleep.length, 'night')} logged` });
  if (food.days) stats.push({ label: 'Protein', value: `${Math.round(food.avg.protein ?? 0)} g a day`, note: `${plural(food.days, 'day')} logged` });

  const wins: string[] = [];
  for (const p of prs.slice(0, 3)) wins.push(`${p.name}: ${PR_LABEL[p.kind].toLowerCase()}, ${p.set.kg ? `${formatWeight(p.set.kg, u)} × ${p.set.reps ?? 1}` : p.set.reps ? `${p.set.reps} reps` : `${p.set.sec} seconds`}.`);
  if (total >= plan && plan) wins.push(`You met your plan of ${plural(plan, 'session')}.`);
  else if (total && total > usualTotal + 0.5) wins.push(`${plural(total, 'session')}, up from your usual ${usualTotal.toFixed(usualTotal % 1 ? 1 : 0)}.`);
  const goodNights = sleep.filter((s) => s.minutes >= d.profile.sleepMinutes).length;
  if (goodNights >= 4) wins.push(`${goodNights} nights at or above your sleep goal.`);
  if (food.days >= 3 && food.proteinDays >= Math.ceil(food.days * 0.6)) wins.push(`Enough protein on ${food.proteinDays} of ${food.days} logged days.`);
  if (food.days >= 3 && food.produceDays >= Math.ceil(food.days * 0.6)) wins.push(`Five portions of fruit, veg and beans on ${food.produceDays} of ${food.days} logged days.`);
  for (const h of d.habits.filter((x) => !x.archived)) { const s = habitStats(h, end < today ? end : today, d, d.settings.firstDay); if (s.week >= s.aim && wins.length < 6) wins.push(`${h.name}: ${s.week} of ${s.aim} days${s.weeks > 1 ? `, ${s.weeks} weeks running` : ''}.`); }
  const calm = d.wellness.filter((w) => w.day >= start && w.day <= end && w.kind !== 'break').length;
  if (calm >= 2 && wins.length < 6) wins.push(`${plural(calm, 'recovery session')} done.`);

  const next: WeeklyReport['next'] = [];
  const signs = lighterWeekSigns({ today: end < today ? end : today, sleep: d.sleep, checkins: d.checkins, workouts: d.workouts, sleepGoal: d.profile.sleepMinutes });
  if (signs.length >= 2) next.push({ text: 'Make the coming week a lighter one.', why: signs.join(' ') });
  if (sleep.length >= 3 && mean(sleep.map((s) => s.minutes)) < d.profile.sleepMinutes * 0.88) next.push({ text: 'Move bedtime twenty minutes earlier, just on weeknights.', why: `You averaged ${hm(mean(sleep.map((s) => s.minutes)))}, and your goal is ${hm(d.profile.sleepMinutes)}.` });
  const quiet = quietGroups(d, end < today ? end : today);
  if (quiet.length) next.push({ text: `Add one ${MUSCLE_GROUPS[quiet[0]!].label.toLowerCase()} exercise to a session you already do.`, why: `${MUSCLE_GROUPS[quiet[0]!].label} got much less work than everything else over the last four weeks.` });
  if (food.days >= 3 && food.fibreDays < food.days / 2) next.push({ text: 'Add beans, oats or berries to one meal a day.', why: `Fibre reached your guide on ${food.fibreDays} of ${food.days} logged days.` });
  if (food.days >= 3 && food.proteinDays < food.days / 2) next.push({ text: 'Put some protein in breakfast.', why: `You averaged ${Math.round(food.avg.protein ?? 0)} g a day against a guide of ${targets.protein} g, and mornings are the easiest place to add it.` });
  if (done && total && total < plan) next.push({ text: plan > 2 ? `Plan ${Math.max(2, Math.min(plan, total + 1))} sessions next week and see how it feels.` : 'Pick one day and time for your next session now.', why: `You fitted in ${plural(total, 'session')} of ${plan}. A plan that matches real life is easier to keep.` });
  if (!next.length && total) next.push({ text: 'Keep doing what you are doing.', why: 'Nothing here needs fixing. Consistency is the hard part and you have it.' });

  const lifts = topLifts(d, end < today ? end : today, 4).filter((l) => l.sessions >= 4 && l.trend);
  const found = patterns(d, end < today ? end : today);
  const up = lifts.filter((l) => l.trend!.change > 0.02).sort((a, b) => b.trend!.change - a.trend!.change)[0];
  if (up) found.unshift({ id: 'lift-up', tone: 'good', n: up.sessions, title: `${up.name} is climbing`, detail: `Your estimated max is up about ${Math.round(up.trend!.change * 100)}% over ${up.sessions} sessions.` });
  const flat = lifts.find((l) => Math.abs(l.trend!.change) <= 0.01 && l.sessions >= 6);
  if (flat) found.push({ id: 'lift-flat', tone: 'note', n: flat.sessions, title: `${flat.name} has levelled off`, detail: `About the same for ${flat.sessions} sessions. A different rep range or a close variation for a few weeks often gets things moving.` });

  const empty = !total && !sleep.length && !food.days && !checks.length;
  const groups = Object.entries(setsByGroup(d, start, end)).filter(([, n]) => n > 0).length;
  const headline = empty ? 'A quiet week' : prs.length >= 3 ? `${prs.length} new personal bests` : total >= plan && plan ? 'You did what you set out to do' : total > usualTotal + 0.5 ? 'More than your usual week' : total ? 'You kept it going' : 'A week for recovery';
  const summary = empty ? 'Nothing was logged this week. That is fine. Start with whatever is easiest.'
    : [total ? `${plural(total, 'session')} and ${hm(now.minutes)} of movement${groups >= 5 ? ', covering your whole body' : ''}.` : 'No training logged, so your body had time to recover.', sleep.length >= 3 ? `Sleep averaged ${hm(mean(sleep.map((s) => s.minutes)))}.` : '', checks.length >= 3 ? `Energy averaged ${mean(checks.map((c) => c.energy)).toFixed(1)} out of 5.` : ''].filter(Boolean).join(' ');
  return { start, end, headline, summary, stats, wins: wins.slice(0, 6), patterns: found.slice(0, 4), next: next.slice(0, 3), empty };
}

/** The most recent full week, or this one if it has only just begun. */
export const reportWeek = (today: Day, firstDay: 0 | 6 = 0): Day => addDays(startOfWeek(today, firstDay), -7);
