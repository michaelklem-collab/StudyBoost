import { addDays, dayRange, toDay, weekdayIndex, type Day } from '../model/dates.ts';
import { isWork, prHistory, type PrEvent } from '../training/sets.ts';
import type { Data } from './data.ts';
import { calendarHeat, rangeStats, type HeatCell } from './stats.ts';

/** What someone did in a month or a year, for looking back on. It never says who did better, or that it should have been more. */
export interface Recap {
  from: Day; to: Day; days: number; sessions: number; minutes: number; sets: number; volume: number; distance: number; rest: number; cells: HeatCell[];
  /** The weekday with most sessions, 0 for Monday, when one stands out. */
  weekday?: number; longest?: { id: string; kind: 'workouts' | 'activities'; name: string; minutes: number; day: Day }; move?: { ex: string; name: string; sets: number }; route?: { id: string; m: number; type: string; line: string; day: Day }; bests: PrEvent[]; habits: number; sleep?: number;
}
/** `span` is a month, such as 2026-12, or a year, such as 2026. */
export function recap(d: Data, span: string, today: Day = toDay()): Recap {
  const year = span.length === 4; const from = year ? `${span}-01-01` : `${span}-01`; const end = year ? `${span}-12-31` : addDays(`${addDays(from, 32).slice(0, 7)}-01`, -1); const to = end > today ? today : end;
  const inside = (x: { day: Day }) => x.day >= from && x.day <= to; const w = d.workouts.filter((x) => x.endedAt && inside(x)); const a = d.activities.filter(inside); const s = rangeStats(d, from, to); const cells = calendarHeat(d, from, to); const total = dayRange(from, to).length;
  const by = Array.from({ length: 7 }, (_, i) => cells.filter((c) => c.sessions && weekdayIndex(c.day) === i).length); const most = Math.max(...by);
  const all = [...w.map((x) => ({ id: x.id, kind: 'workouts' as const, name: x.name, minutes: (x.endedAt! - x.startedAt) / 60_000, day: x.day })), ...a.map((x) => ({ id: x.id, kind: 'activities' as const, name: x.name ?? '', minutes: (x.movingSec ?? x.sec) / 60, day: x.day }))].filter((x) => x.minutes < 600).sort((x, y) => y.minutes - x.minutes);
  const moves = new Map<string, { ex: string; name: string; sets: number }>(); for (const x of w) for (const e of x.exercises) { const n = e.sets.filter((s) => s.done && isWork(s)).length; if (!n) continue; const c = moves.get(e.ex) ?? { ex: e.ex, name: e.name, sets: 0 }; c.sets += n; moves.set(e.ex, c); }
  const routes = a.filter((x) => x.line && x.m).sort((x, y) => y.m! - x.m!); const seen = new Set<string>(); const bests = prHistory(d.workouts, d.find).filter(inside).reverse().filter((p) => !seen.has(p.ex) && seen.add(p.ex)); const slept = d.sleep.filter(inside);
  const top = [...moves.values()].sort((x, y) => y.sets - x.sets)[0]; const night = slept.length >= (year ? 30 : 7) ? slept.reduce((n, x) => n + x.minutes, 0) / slept.length : undefined;
  return { from, to, days: s.days, sessions: s.sessions + s.activities, minutes: s.minutes, sets: s.sets, volume: s.volume, distance: s.distance, rest: total - s.days, cells, bests, habits: d.habitLogs.filter(inside).length,
    ...(most >= 3 && by.filter((n) => n === most).length === 1 ? { weekday: by.indexOf(most) } : {}), ...(all[0] ? { longest: all[0] } : {}), ...(top ? { move: top } : {}), ...(routes[0] ? { route: { id: routes[0].id, m: routes[0].m!, type: routes[0].type, line: routes[0].line!, day: routes[0].day } } : {}), ...(night ? { sleep: night } : {}) };
}
