/** Calendar days are local `YYYY-MM-DD` strings. Never derive them from toISOString(). */
export type Day = string;

const pad = (n: number) => String(n).padStart(2, '0');

export const toDay = (d: Date | number = new Date()): Day => {
  const x = typeof d === 'number' ? new Date(d) : d;
  return `${x.getFullYear()}-${pad(x.getMonth() + 1)}-${pad(x.getDate())}`;
};

export const fromDay = (day: Day): Date => {
  const [y, m, d] = day.split('-').map(Number);
  return new Date(y!, m! - 1, d!);
};

export const addDays = (day: Day, n: number): Day => {
  const d = fromDay(day);
  d.setDate(d.getDate() + n);
  return toDay(d);
};

export const daysBetween = (a: Day, b: Day): number => {
  const [ay, am, ad] = a.split('-').map(Number);
  const [by, bm, bd] = b.split('-').map(Number);
  return Math.round((Date.UTC(by!, bm! - 1, bd!) - Date.UTC(ay!, am! - 1, ad!)) / 86_400_000);
};

/** 0 = Monday … 6 = Sunday. */
export const weekdayIndex = (day: Day): number => (fromDay(day).getDay() + 6) % 7;

export const startOfWeek = (day: Day, firstDay: 0 | 6 = 0): Day => {
  const back = (weekdayIndex(day) - firstDay + 7) % 7;
  return addDays(day, -back);
};

export const startOfMonth = (day: Day): Day => `${day.slice(0, 7)}-01`;

export const dayRange = (from: Day, to: Day): Day[] => {
  const n = daysBetween(from, to);
  return n < 0 ? [] : Array.from({ length: n + 1 }, (_, i) => addDays(from, i));
};

export const WEEKDAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'] as const;
export const WEEKDAYS_SHORT = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'] as const;

export const formatDuration = (sec: number): string => {
  const s = Math.max(0, Math.round(sec));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  return h ? `${h}:${pad(m)}:${pad(s % 60)}` : `${m}:${pad(s % 60)}`;
};

/** "1 h 5 min", "45 min" */
export const formatMinutes = (min: number): string => {
  const m = Math.round(min);
  if (m < 60) return `${m} min`;
  const rest = m % 60;
  return rest ? `${Math.floor(m / 60)} h ${rest} min` : `${Math.floor(m / 60)} h`;
};
