import type { NoticeKind, Settings } from '../model/records.ts';
import type { Reminder } from '../api.ts';
import { addDays, fromDay, startOfWeek, weekdayIndex, type Day } from '../model/dates.ts';
import { phaseOn, sessionsOn } from '../training/program.ts';
import type { Data } from './data.ts';
import { habitOn, habitStats } from './habits.ts';

export interface NoticeInfo { label: string; detail: string; on: boolean; at?: string; every?: number; from?: string; to?: string }
/** Defaults lean quiet: only a few are on until someone asks for more. */
export const NOTICE_INFO: Record<NoticeKind, NoticeInfo> = {
  workout: { label: 'Upcoming workouts', detail: 'On days you have a session planned', on: true, at: '16:30' },
  recovery: { label: 'Recovery days', detail: 'After three training days in a row', on: true, at: '09:00' },
  weekly: { label: 'Weekly summary', detail: 'When your week in review is ready', on: true, at: '09:30' },
  habits: { label: 'Habits still open', detail: 'One gentle evening nudge', on: false, at: '19:30' },
  water: { label: 'Water', detail: 'Stops once you reach your guide', on: false, every: 120, from: '09:00', to: '19:00' },
  breaks: { label: 'Movement breaks', detail: 'Weekday reminders to stand and stretch', on: false, every: 90, from: '09:00', to: '17:00' },
  bedtime: { label: 'Wind down', detail: '45 minutes before your bedtime', on: false },
  rest: { label: 'Rest timer', detail: 'When a rest ends during a workout', on: true },
  social: { label: 'Friends and groups', detail: 'Requests, comments and group milestones', on: false },
};
export const noticeSetting = (s: Settings, k: NoticeKind): NoticeInfo => ({ ...NOTICE_INFO[k], ...s.notices[k] });

const mins = (t: string) => { const [h, m] = t.split(':').map(Number) as [number, number]; return h * 60 + m; };
const at = (day: Day, minutes: number) => fromDay(day).setHours(0, minutes, 0, 0);
/** Whether a minute of the day falls inside quiet hours. */
export const quietAt = (q: Settings['quiet'], minute: number): boolean => { if (!q.on) return false; const [a, b] = [mins(q.from), mins(q.to)]; return a > b ? minute >= a || minute < b : minute >= a && minute < b; };

/** The next few days of reminders, worked out from the plan and what is already done. */
export function planReminders(d: Data, today: Day, now: number, days = 7): Reminder[] {
  const out: Reminder[] = [];
  const s = d.settings;
  const add = (kind: NoticeKind, day: Day, minute: number, title: string, body: string, url: string, force = false) => {
    const t = at(day, minute);
    if (t <= now || (!force && quietAt(s.quiet, ((minute % 1440) + 1440) % 1440))) return;
    out.push({ id: `${kind}-${day}-${minute}`, kind, title, body, at: t, url });
  };
  const plan = d.programs.find((p) => p.status === 'active');
  const trained = (day: Day) => d.workouts.some((w) => w.day === day && w.endedAt && w.kind !== 'mobility');
  for (let i = 0; i < days; i++) {
    const day = addDays(today, i);
    const cfg = (k: NoticeKind) => noticeSetting(s, k);
    const sessions = plan ? sessionsOn(plan, day) : [];
    if (cfg('workout').on && sessions.length && !trained(day)) {
      const { session } = sessions[0]!;
      const phase = phaseOn(plan!, day);
      add('workout', day, mins(cfg('workout').at!), `${session.name} today`, `About ${session.minutes} minutes. ${phase && phase.sets < 0 ? 'It’s a lighter week, so take it easy.' : session.focus + '.'}`, '/train');
    }
    if (cfg('recovery').on && i < 2 && !sessions.length && [1, 2, 3].every((n) => trained(addDays(day, -n)))) add('recovery', day, mins(cfg('recovery').at!), 'Good day to recover', 'You trained three days running. A walk, some stretching or nothing at all are all fine.', '/recover');
    if (cfg('weekly').on && day === startOfWeek(day, s.firstDay)) add('weekly', day, mins(cfg('weekly').at!), 'Your week in review', 'See what went well and one thing to try next.', '/progress/report');
    if (cfg('habits').on) {
      const open = d.habits.filter((h) => !h.archived && !h.remindAt && (i > 0 || !habitOn(h, day, d).done) && (i > 0 || habitStats(h, today, d, s.firstDay).week < h.perWeek));
      if (open.length) add('habits', day, mins(cfg('habits').at!), open.length === 1 ? open[0]!.name : 'A small win before bed?', open.length === 1 ? open[0]!.cue || 'Even a tiny version counts.' : `${open.slice(0, 2).map((h) => h.name).join(', ')}${open.length > 2 ? ` and ${open.length - 2} more` : ''}. Pick the easiest.`, '/habits');
    }
    for (const h of d.habits) if (h.remindAt && !h.archived && (i > 0 || !habitOn(h, day, d).done)) add('habits', day, mins(h.remindAt), h.name, h.cue || 'Even a tiny version counts.', '/habits', true);
    const water = cfg('water');
    if (water.on) {
      const total = i === 0 ? d.water.filter((w) => w.day === day).reduce((n, w) => n + w.ml, 0) : 0;
      if (total < 2000) for (let m = mins(water.from!) + water.every!; m <= mins(water.to!); m += water.every!) add('water', day, m, 'Time for some water', 'A few sips is enough.', '/fuel');
    }
    const br = cfg('breaks');
    if (br.on && weekdayIndex(day) < 5) for (let m = mins(br.from!) + br.every!; m <= mins(br.to!); m += br.every!) add('breaks', day, m, 'Stand up for a minute', 'Roll your shoulders, look out of a window, walk to the kitchen.', '/recover');
    if (cfg('bedtime').on) add('bedtime', day, mins(d.profile.bedtime) - 45, 'Start winding down', 'Dim the lights and put the phone somewhere else.', '/recover', true);
  }
  return out.sort((a, b) => a.at - b.at).slice(0, 180);
}
