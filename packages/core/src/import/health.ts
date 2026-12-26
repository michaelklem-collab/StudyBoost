import type { ActivityType } from '../model/enums.ts';
import type { Activity, Metric, Sleep } from '../model/records.ts';

/** Reads Apple Health's export.xml a piece at a time, because it is often hundreds of megabytes. */
export interface HealthImport { sleep: Sleep[]; metrics: Metric[]; activities: Activity[]; records: number }

const WORKOUT: Record<string, ActivityType> = { Running: 'run', Walking: 'walk', Cycling: 'ride', Hiking: 'hike', Swimming: 'swim', Rowing: 'row', Elliptical: 'elliptical', StairClimbing: 'stairs', Stairs: 'stairs', Yoga: 'yoga', Pilates: 'yoga', Soccer: 'sport', Basketball: 'sport', Tennis: 'sport', Badminton: 'sport', Hockey: 'sport', Rugby: 'sport', Volleyball: 'sport' };
const get = (tag: string, k: string) => { const i = tag.indexOf(` ${k}="`); if (i < 0) return undefined; const a = i + k.length + 3; return tag.slice(a, tag.indexOf('"', a)); };
/** "2024-03-15 07:12:33 +0100": the wall-clock time where it happened, as minutes, plus the exact instant. */
const when = (s?: string) => { const m = /^(\d{4})-(\d\d)-(\d\d) (\d\d):(\d\d):(\d\d) ([+-])(\d\d)(\d\d)$/.exec(s ?? ''); if (!m) return undefined; const wall = Date.UTC(+m[1]!, +m[2]! - 1, +m[3]!, +m[4]!, +m[5]!, +m[6]!); return { wall, at: wall - (m[7] === '-' ? -1 : 1) * (+m[8]! * 60 + +m[9]!) * 60_000 }; };
const dayOf = (wall: number) => new Date(wall).toISOString().slice(0, 10);
const clock = (wall: number) => new Date(wall).toISOString().slice(11, 16);

export function healthReader(opts: { since?: string; weight?: boolean } = {}) {
  let buf = '';
  let records = 0;
  const nights = new Map<string, [number, number][]>();
  const steps = new Map<string, Map<string, number>>();
  const daily = { restingHr: new Map<string, number[]>(), hrv: new Map<string, number[]>(), weight: new Map<string, number[]>() };
  const activities: Activity[] = [];
  let open: Activity | null = null;
  const put = (m: Map<string, number[]>, day: string, v: number) => { const l = m.get(day); if (l) l.push(v); else m.set(day, [v]); };
  const since = opts.since ?? '0000';

  const handle = (tag: string) => {
    if (tag.startsWith('<Record ')) {
      const type = get(tag, 'type');
      if (!type) return;
      const end = when(get(tag, 'endDate'));
      if (!end) return;
      const day = dayOf(end.wall);
      if (day < since) return;
      const value = get(tag, 'value') ?? '';
      if (type === 'HKCategoryTypeIdentifierSleepAnalysis') {
        if (!value.includes('Asleep')) return;
        const start = when(get(tag, 'startDate'));
        if (!start) return;
        // Anything that ends after six in the evening belongs to the next morning.
        const night = dayOf(end.wall + 6 * 3_600_000);
        const l = nights.get(night) ?? [];
        l.push([start.wall, end.wall]); nights.set(night, l); records++;
      } else if (type === 'HKQuantityTypeIdentifierStepCount') {
        const src = get(tag, 'sourceName') ?? '';
        const m = steps.get(day) ?? new Map<string, number>();
        m.set(src, (m.get(src) ?? 0) + (Number(value) || 0)); steps.set(day, m); records++;
      } else if (type === 'HKQuantityTypeIdentifierRestingHeartRate') { put(daily.restingHr, day, Number(value)); records++; }
      else if (type === 'HKQuantityTypeIdentifierHeartRateVariabilitySDNN') { put(daily.hrv, day, Number(value)); records++; }
      else if (type === 'HKQuantityTypeIdentifierBodyMass' && opts.weight) { put(daily.weight, day, Number(value) * (/lb/.test(get(tag, 'unit') ?? '') ? 0.45359237 : 1)); records++; }
    } else if (tag.startsWith('<Workout ')) {
      const start = when(get(tag, 'startDate')); const end = when(get(tag, 'endDate'));
      const kind = (get(tag, 'workoutActivityType') ?? '').replace('HKWorkoutActivityType', '');
      if (!start || !end || dayOf(start.wall) < since) return;
      const unit = get(tag, 'durationUnit');
      const sec = Number(get(tag, 'duration') ?? NaN) * (unit === 'hr' ? 3600 : unit === 's' ? 1 : 60);
      open = { type: WORKOUT[kind] ?? 'other', name: kind.replace(/([a-z])([A-Z])/g, '$1 $2').replace(/^./, (c) => c.toUpperCase()), day: dayOf(start.wall), startedAt: start.at, sec: Math.round((end.at - start.at) / 1000), movingSec: Math.round(Number.isFinite(sec) ? sec : (end.at - start.at) / 1000), source: 'apple-health', ext: `ah:${start.at}` };
      const d = Number(get(tag, 'totalDistance') ?? NaN); if (d) open.m = Math.round(d * (get(tag, 'totalDistanceUnit') === 'mi' ? 1609.344 : 1000));
      activities.push(open); records++;
      if (tag.endsWith('/>')) open = null;
    } else if (tag.startsWith('<WorkoutStatistics ') && open) {
      const type = get(tag, 'type') ?? ''; const sum = Number(get(tag, 'sum') ?? NaN);
      if (type.includes('Distance') && sum) { const u = get(tag, 'unit'); open.m = Math.round(sum * (u === 'mi' ? 1609.344 : u === 'm' ? 1 : u === 'yd' ? 0.9144 : 1000)); }
      if (type.endsWith('ActiveEnergyBurned') && sum) open.kcal = Math.round(sum / (/kJ/i.test(get(tag, 'unit') ?? '') ? 4.184 : 1));
      if (type.endsWith('HeartRate')) { const a = Math.round(Number(get(tag, 'average') ?? NaN)); const x = Math.round(Number(get(tag, 'maximum') ?? NaN)); if (a) open.avgHr = a; if (x) open.maxHr = x; }
    } else if (tag === '</Workout>') open = null;
  };

  return {
    push(chunk: string) {
      buf += chunk;
      let from = 0;
      for (;;) {
        const a = buf.indexOf('<', from);
        if (a < 0) { buf = ''; return; }
        // Attribute values can contain ">" only when escaped, so the next one closes the tag.
        const b = buf.indexOf('>', a);
        if (b < 0) { buf = buf.slice(a); return; }
        const c = buf.charCodeAt(a + 1);
        if (c === 82 || c === 87 || c === 47) handle(buf.slice(a, b + 1));
        from = b + 1;
      }
    },
    finish(): HealthImport {
      const sleep: Sleep[] = [];
      for (const [day, list] of nights) {
        list.sort((x, y) => x[0] - y[0]);
        // Watches and phones often record the same night, so overlaps are merged, not added.
        const spans: [number, number][] = [];
        for (const [a, b] of list) { const l = spans.at(-1); if (l && a <= l[1]) l[1] = Math.max(l[1], b); else spans.push([a, b]); }
        const minutes = Math.round(spans.reduce((n, [a, b]) => n + (b - a), 0) / 60_000);
        if (minutes >= 60 && minutes <= 1200) sleep.push({ day, minutes, bed: clock(spans[0]![0]), wake: clock(spans.at(-1)![1]), source: 'apple-health' });
      }
      const metrics: Metric[] = [];
      for (const kind of ['restingHr', 'hrv', 'weight'] as const) for (const [day, l] of daily[kind]) { const ok = l.filter((x) => x > 0); if (ok.length) metrics.push({ kind, day, value: Math.round((ok.reduce((a, b) => a + b, 0) / ok.length) * 10) / 10, source: 'apple-health' }); }
      // Phone and watch both count steps, so take the busiest source instead of adding them.
      for (const [day, m] of steps) metrics.push({ kind: 'steps', day, value: Math.round(Math.max(...m.values())), source: 'apple-health' });
      return { sleep, metrics, activities: activities.filter((a) => a.sec >= 60 && a.sec < 200_000), records };
    },
  };
}
