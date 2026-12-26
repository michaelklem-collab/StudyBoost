import type { Habit, Stored } from '../model/records.ts';
import { addDays, dayRange, startOfWeek, type Day } from '../model/dates.ts';
import { dailyTargets } from '../nutrition/targets.ts';
import { plateBalance, totals } from '../nutrition/day.ts';
import type { Data } from './data.ts';

export interface HabitDay { value: number; target: number; done: boolean }

/** Reads a habit's value for a day. Automatic habits come straight from other logs. */
export function habitOn(h: Stored<'habits'>, day: Day, d: Data): HabitDay {
  const mark = (value: number, target: number): HabitDay => ({ value, target, done: value >= target });
  if (h.kind !== 'auto') return mark(d.habitLogs.find((l) => l.habitId === h.id && l.day === day)?.value ?? 0, h.kind === 'check' ? 1 : h.target);
  switch (h.auto) {
    case 'workout': return mark(d.workouts.filter((w) => w.day === day && w.endedAt).length + d.activities.filter((a) => a.day === day).length, 1);
    case 'active': return mark(Math.round((d.workouts.filter((w) => w.day === day && w.endedAt).reduce((n, w) => n + (w.endedAt! - w.startedAt) / 60_000, 0) + d.activities.filter((a) => a.day === day).reduce((n, a) => n + (a.movingSec ?? a.sec) / 60, 0))), h.target || 30);
    case 'water': return mark(d.water.filter((w) => w.day === day).reduce((n, w) => n + w.ml, 0), h.target > 1 ? h.target : dailyTargets(d.profile, d.settings, Number(day.slice(0, 4))).water);
    case 'sleep': return mark(d.sleep.find((s) => s.day === day)?.minutes ?? 0, h.target > 1 ? h.target : d.profile.sleepMinutes);
    case 'protein': return mark(Math.round(totals(d.foodLogs.filter((l) => l.day === day)).protein ?? 0), h.target > 1 ? h.target : Math.round(dailyTargets(d.profile, d.settings, Number(day.slice(0, 4))).protein * 0.9));
    case 'produce': { const p = plateBalance(d.foodLogs.filter((l) => l.day === day), { protein: 1, fiber: 1 }).parts[0]!; return mark(Math.round(p.progress * 5 * 10) / 10, h.target > 1 ? h.target : 5); }
    case 'mobility': return mark(d.wellness.filter((w) => w.day === day && w.kind !== 'break').length + d.workouts.filter((w) => w.day === day && w.kind === 'mobility' && w.endedAt).length, 1);
    case 'checkin': return mark(d.checkins.some((c) => c.day === day) ? 1 : 0, 1);
    default: return mark(0, 1);
  }
}

export interface HabitStats {
  /** Times done this week, against the weekly aim. */
  week: number; aim: number;
  /** Share of the aim met over four weeks, 0–1. Missing a day dents it a little; it never resets. */
  consistency: number;
  /** Whole weeks in a row that met the aim. */
  weeks: number;
  last28: boolean[];
}

export function habitStats(h: Stored<'habits'>, today: Day, d: Data, firstDay: 0 | 6 = 0): HabitStats {
  const doneOn = (day: Day) => day >= h.createdDay && habitOn(h, day, d).done;
  const monday = startOfWeek(today, firstDay);
  const count = (start: Day) => dayRange(start, addDays(start, 6)).filter((x) => x <= today && doneOn(x)).length;
  const week = count(monday);
  const last28 = dayRange(addDays(today, -27), today).map(doneOn);
  const age = Math.min(28, Math.max(1, dayRange(h.createdDay > addDays(today, -27) ? h.createdDay : addDays(today, -27), today).length));
  let weeks = week >= h.perWeek ? 1 : 0;
  for (let i = 1; i < 104; i++) { const s = addDays(monday, -7 * i); if (addDays(s, 6) < h.createdDay || count(s) < h.perWeek) break; weeks++; }
  return { week, aim: h.perWeek, consistency: Math.min(1, last28.filter(Boolean).length / Math.max(1, (age / 7) * h.perWeek)), weeks, last28 };
}

export const HABIT_IDEAS: { name: string; icon: string; kind: Habit['kind']; auto?: Habit['auto']; target?: number; unit?: string; perWeek: number; cue: string; why: string }[] = [
  { name: 'Train or move', icon: 'dumbbell', kind: 'auto', auto: 'workout', perWeek: 3, cue: 'Lay out your kit the night before.', why: 'Ticks itself when you log a workout or activity.' },
  { name: 'Drink enough water', icon: 'droplet', kind: 'auto', auto: 'water', perWeek: 5, cue: 'Keep a full bottle where you work.', why: 'Ticks itself from your water log.' },
  { name: 'Sleep well', icon: 'moon', kind: 'auto', auto: 'sleep', perWeek: 5, cue: 'Set an alarm to start winding down.', why: 'Ticks itself when you log enough sleep.' },
  { name: 'Protein with meals', icon: 'egg', kind: 'auto', auto: 'protein', perWeek: 5, cue: 'Decide your protein first, then build the plate.', why: 'Ticks itself from your food diary.' },
  { name: 'Five fruit and veg', icon: 'apple', kind: 'auto', auto: 'produce', perWeek: 5, cue: 'Add one to a meal you already eat.', why: 'Ticks itself from your food diary.' },
  { name: 'Morning check-in', icon: 'sun', kind: 'auto', auto: 'checkin', perWeek: 5, cue: 'While the kettle boils.', why: 'Helps the app suggest how hard to go.' },
  { name: 'Stretch for five minutes', icon: 'stretch', kind: 'auto', auto: 'mobility', perWeek: 3, cue: 'Right after brushing your teeth.', why: 'Ticks itself when you finish a routine.' },
  { name: 'Walk after a meal', icon: 'footprints', kind: 'check', perWeek: 4, cue: 'Shoes by the door. Ten minutes is enough.', why: 'Good for digestion, mood and blood sugar.' },
  { name: 'Phone away before bed', icon: 'phone-off', kind: 'check', perWeek: 5, cue: 'Charge it in another room.', why: 'An easier wind-down for most people.' },
  { name: 'Get outside', icon: 'tree', kind: 'check', perWeek: 5, cue: 'Take your first drink of the day outdoors.', why: 'Morning light helps set your body clock.' },
  { name: 'Take movement breaks', icon: 'timer', kind: 'count', target: 4, unit: 'breaks', perWeek: 5, cue: 'Stand up whenever a call ends.', why: 'Breaks up long spells of sitting.' },
  { name: 'Read or unwind', icon: 'book', kind: 'count', target: 15, unit: 'minutes', perWeek: 4, cue: 'Leave the book on your pillow.', why: 'A calm end to the day.' },
];

/** A kind, specific nudge. No guilt, and always something small enough to do now. */
export function habitNudge(h: Stored<'habits'>, s: HabitStats, today: HabitDay): string {
  if (today.done) return s.week >= s.aim ? 'Done, and that is your week met. Anything more is a bonus.' : 'Done for today.';
  if (s.week >= s.aim) return 'You already met your aim this week.';
  if (s.consistency >= 0.8) return h.cue || 'You are in a good rhythm. Same time, same place.';
  if (s.consistency < 0.35 && s.last28.some(Boolean)) return h.perWeek > 2 ? `Life happens. Try aiming for ${Math.max(1, h.perWeek - 2)} days a week for a while, then build up.` : 'Life happens. Pick the smallest version and do that today.';
  return h.cue || 'Attach it to something you already do every day.';
}
