import { BRAND } from '../brand.ts';
import type { Program } from '../model/records.ts';
import { addDays, type Day } from '../model/dates.ts';
import { phaseOn, sessionsOn } from '../training/program.ts';

export interface CalendarEvent { uid: string; day: Day; time?: string; minutes?: number; title: string; detail?: string; alarm?: number }

const esc = (s: string) => s.replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/,/g, '\\,').replace(/\r?\n/g, '\\n');
/** Lines longer than 75 bytes must be folded, without splitting a character. */
const fold = (line: string): string => {
  const enc = new TextEncoder();
  let out = ''; let n = 0;
  for (const ch of line) { const w = enc.encode(ch).length; if (n + w > 74) { out += '\r\n '; n = 1; } out += ch; n += w; }
  return out;
};
const plus = (time: string, minutes: number) => { const [h, m] = time.split(':').map(Number) as [number, number]; const t = h * 60 + m + minutes; return { over: Math.floor(t / 1440), at: `${String(Math.floor((t % 1440) / 60)).padStart(2, '0')}${String(t % 60).padStart(2, '0')}00` }; };

/** Times are left without a zone, so a 6 pm session stays at 6 pm wherever the calendar is opened. */
export function toIcs(events: readonly CalendarEvent[], opts: { name: string; now: Date }): string {
  const stamp = opts.now.toISOString().replace(/[-:]|\.\d{3}/g, '');
  const lines = ['BEGIN:VCALENDAR', 'VERSION:2.0', `PRODID:-//${BRAND.name}//Training plan//EN`, 'CALSCALE:GREGORIAN', 'METHOD:PUBLISH', `X-WR-CALNAME:${esc(opts.name)}`, 'REFRESH-INTERVAL;VALUE=DURATION:PT6H', 'X-PUBLISHED-TTL:PT6H'];
  for (const e of events) {
    const d = e.day.replace(/-/g, '');
    lines.push('BEGIN:VEVENT', `UID:${e.uid}@tensile`, `DTSTAMP:${stamp}`);
    if (e.time) { const end = plus(e.time, e.minutes ?? 45); lines.push(`DTSTART:${d}T${e.time.replace(':', '')}00`, `DTEND:${addDays(e.day, end.over).replace(/-/g, '')}T${end.at}`); }
    else lines.push(`DTSTART;VALUE=DATE:${d}`, `DTEND;VALUE=DATE:${addDays(e.day, 1).replace(/-/g, '')}`, 'TRANSP:TRANSPARENT');
    lines.push(`SUMMARY:${esc(e.title)}`);
    if (e.detail) lines.push(`DESCRIPTION:${esc(e.detail)}`);
    if (e.alarm && e.time) lines.push('BEGIN:VALARM', 'ACTION:DISPLAY', `DESCRIPTION:${esc(e.title)}`, `TRIGGER:-PT${e.alarm}M`, 'END:VALARM');
    lines.push('END:VEVENT');
  }
  lines.push('END:VCALENDAR');
  return `${lines.map(fold).join('\r\n')}\r\n`;
}

/** Upcoming programme sessions as calendar events. */
export function programEvents(p: Program & { id: string }, from: Day, days: number, opts: { time?: string; name: (ex: string) => string }): CalendarEvent[] {
  return Array.from({ length: days }, (_, i) => addDays(from, i)).flatMap((day) => sessionsOn(p, day).map(({ session, from: planned }): CalendarEvent => {
    const phase = phaseOn(p, day);
    return { uid: `${p.id}-${session.id}-${planned}`, day, ...(opts.time ? { time: opts.time, alarm: 30 } : {}), minutes: session.minutes, title: session.name, detail: [`${session.focus}. About ${session.minutes} minutes.`, phase ? `${phase.label}: ${phase.note}` : '', '', ...session.slots.map((s) => `${opts.name(s.ex)}: ${s.target.sets} × ${s.target.reps ? (s.target.reps[0] === s.target.reps[1] ? s.target.reps[0] : `${s.target.reps[0]}–${s.target.reps[1]}`) : `${s.target.sec} s`}`)].join('\n').trim() };
  }));
}
