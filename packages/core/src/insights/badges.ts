import { addDays, type Day } from '../model/dates.ts';
import { workoutVolume, prHistory } from '../training/sets.ts';
import type { Data } from './data.ts';
import { activeWeeks } from './stats.ts';

export interface BadgeInfo { id: string; name: string; detail: string; icon: string; group: 'Showing up' | 'Strength' | 'Endurance' | 'Wellbeing' | 'Exploring'; goal: number; count: (d: Data, today: Day) => number }

const lifts = (d: Data) => d.workouts.filter((w) => w.endedAt);
const total = (d: Data) => lifts(d).length + d.activities.length;

/** All of these reward showing up, learning and looking after yourself. None depend on body weight or on beating anyone. */
export const BADGES: readonly BadgeInfo[] = [
  { id: 'first', name: 'First session', detail: 'Log your first workout or activity', icon: 'flag', group: 'Showing up', goal: 1, count: total },
  { id: 'ten', name: 'Ten in', detail: 'Log 10 sessions', icon: 'flag', group: 'Showing up', goal: 10, count: total },
  { id: 'fifty', name: 'Fifty strong', detail: 'Log 50 sessions', icon: 'flag', group: 'Showing up', goal: 50, count: total },
  { id: 'hundred', name: 'One hundred', detail: 'Log 100 sessions', icon: 'flag', group: 'Showing up', goal: 100, count: total },
  { id: 'weeks-4', name: 'A month of showing up', detail: 'Be active 4 weeks in a row', icon: 'calendar', group: 'Showing up', goal: 4, count: activeWeeks },
  { id: 'weeks-12', name: 'A season of it', detail: 'Be active 12 weeks in a row', icon: 'calendar', group: 'Showing up', goal: 12, count: activeWeeks },
  { id: 'comeback', name: 'Welcome back', detail: 'Return after two weeks or more away', icon: 'undo', group: 'Showing up', goal: 1, count: (d) => { const days = [...new Set([...lifts(d), ...d.activities].map((x) => x.day))].sort(); return days.some((x, i) => i > 0 && addDays(days[i - 1]!, 14) <= x) ? 1 : 0; } },
  { id: 'pr-1', name: 'New best', detail: 'Beat a personal record', icon: 'trending-up', group: 'Strength', goal: 1, count: (d) => prHistory(d.workouts, d.find).length },
  { id: 'pr-25', name: 'Steady climber', detail: 'Beat 25 personal records', icon: 'trending-up', group: 'Strength', goal: 25, count: (d) => prHistory(d.workouts, d.find).length },
  { id: 'tonne-50', name: 'Fifty tonnes', detail: 'Lift 50,000 kg in total', icon: 'weight', group: 'Strength', goal: 50_000, count: (d) => Math.round(lifts(d).reduce((n, w) => n + workoutVolume(w, d.find), 0)) },
  { id: 'patterns', name: 'Whole body', detail: 'Squat, hinge, push, pull and brace in one week', icon: 'body', group: 'Strength', goal: 5, count: (d, today) => { const p = new Set(lifts(d).filter((w) => w.day > addDays(today, -7)).flatMap((w) => w.exercises.map((x) => d.find(x.ex)?.pattern))); return [['squat', 'lunge'], ['hinge', 'bridge'], ['press', 'incline-press', 'overhead-press', 'dip'], ['row', 'pulldown'], ['core-stability', 'core-flexion', 'core-rotation', 'carry']].filter((g) => g.some((x) => p.has(x as never))).length; } },
  { id: 'far-5', name: 'Five kilometres', detail: 'Cover 5 km in one go', icon: 'route', group: 'Endurance', goal: 5, count: (d) => Math.floor(Math.max(0, ...d.activities.filter((a) => a.type !== 'ride').map((a) => a.m ?? 0)) / 1000) },
  { id: 'far-100', name: 'Hundred kilometres', detail: 'Cover 100 km in total', icon: 'route', group: 'Endurance', goal: 100, count: (d) => Math.floor(d.activities.reduce((n, a) => n + (a.m ?? 0), 0) / 1000) },
  { id: 'hours-24', name: 'A full day of movement', detail: '24 hours of activity in total', icon: 'clock', group: 'Endurance', goal: 24, count: (d) => Math.floor(d.activities.reduce((n, a) => n + (a.movingSec ?? a.sec), 0) / 3600 + lifts(d).reduce((n, w) => n + (w.endedAt! - w.startedAt), 0) / 3_600_000) },
  { id: 'sleep-7', name: 'Well rested', detail: 'Reach your sleep goal on 7 nights', icon: 'moon', group: 'Wellbeing', goal: 7, count: (d) => d.sleep.filter((s) => s.minutes >= d.profile.sleepMinutes).length },
  { id: 'calm-5', name: 'Five calm minutes', detail: 'Finish 5 breathing or stretching sessions', icon: 'wind', group: 'Wellbeing', goal: 5, count: (d) => d.wellness.filter((w) => w.kind !== 'break').length },
  { id: 'checkin-14', name: 'In tune', detail: 'Check in on 14 days', icon: 'pulse', group: 'Wellbeing', goal: 14, count: (d) => d.checkins.length },
  { id: 'easy-day', name: 'Smart rest', detail: 'Take a lighter day when readiness is low', icon: 'leaf', group: 'Wellbeing', goal: 1, count: (d) => d.checkins.filter((c) => c.energy <= 2 && !d.workouts.some((w) => w.day === c.day && w.kind === 'strength')).length ? 1 : 0 },
  { id: 'moves-25', name: 'Curious mover', detail: 'Try 25 different exercises', icon: 'compass', group: 'Exploring', goal: 25, count: (d) => new Set(lifts(d).flatMap((w) => w.exercises.map((x) => x.ex))).size },
  { id: 'foods-40', name: 'Eat the rainbow', detail: 'Log 40 different foods', icon: 'apple', group: 'Exploring', goal: 40, count: (d) => new Set(d.foodLogs.map((l) => l.foodId ?? l.recipeId ?? l.name)).size },
  { id: 'cook-10', name: 'Home cook', detail: 'Make 10 different recipes', icon: 'chef', group: 'Exploring', goal: 10, count: (d) => new Set(d.foodLogs.map((l) => l.recipeId).filter(Boolean)).size },
];

export const earnedNow = (d: Data, today: Day): string[] => { const have = new Set(d.badges.map((b) => b.badge)); return BADGES.filter((b) => !have.has(b.id) && b.count(d, today) >= b.goal).map((b) => b.id); };
