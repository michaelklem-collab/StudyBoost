import type { ActivityType } from '../model/enums.ts';

/** Reads the standard Bluetooth heart-rate measurement (characteristic 0x2A37). */
export function parseHeartRate(v: DataView): { bpm: number; contact?: boolean; rr: number[] } {
  const flags = v.getUint8(0);
  const wide = (flags & 1) === 1;
  let at = wide ? 3 : 2;
  const bpm = wide ? v.getUint16(1, true) : v.getUint8(1);
  const contact = flags & 4 ? (flags & 2) === 2 : undefined;
  if (flags & 8) at += 2;
  const rr: number[] = [];
  if (flags & 16) for (; at + 1 < v.byteLength; at += 2) rr.push(Math.round((v.getUint16(at, true) / 1024) * 1000));
  return { bpm, ...(contact === undefined ? {} : { contact }), rr };
}

/** Tanaka estimate. Individual maximums vary by 10 beats or more either way. */
export const estimatedMax = (age: number): number => Math.round(208 - 0.7 * age);

export interface Zone { n: 1 | 2 | 3 | 4 | 5; name: string; feel: string; lo: number; hi: number }
const Z = [['Very easy', 'Warm-up pace'], ['Easy', 'You can hold a conversation'], ['Steady', 'Short sentences only'], ['Hard', 'A few words at a time'], ['Very hard', 'Seconds, not minutes']] as const;
/** Five zones. Uses heart-rate reserve when a resting rate is known. */
export const zonesFor = (max: number, rest?: number): Zone[] => Z.map(([name, feel], i) => {
  const at = (f: number) => Math.round(rest ? rest + (max - rest) * f : max * f);
  const [a, b] = rest ? [0.3 + i * 0.14, 0.44 + i * 0.14] : [0.5 + i * 0.1, 0.6 + i * 0.1];
  return { n: (i + 1) as Zone['n'], name, feel, lo: at(a), hi: i === 4 ? max : at(b) - 1 };
});
export const zoneOf = (bpm: number, zones: readonly Zone[]): Zone | undefined => (bpm < zones[0]!.lo ? undefined : zones.findLast((z) => bpm >= z.lo));

/** Seconds in each zone from samples a fixed time apart. */
export const timeInZones = (hr: readonly number[], every: number, zones: readonly Zone[]): number[] => {
  const out = [0, 0, 0, 0, 0];
  for (const b of hr) { const z = b ? zoneOf(b, zones) : undefined; if (z) out[z.n - 1]! += every; }
  return out;
};

const MET: Record<ActivityType, number> = { run: 9.3, walk: 3.5, ride: 7, hike: 6, swim: 6.5, row: 6.5, elliptical: 5, stairs: 8, yoga: 2.8, sport: 6.5, other: 4.5 };
/** Rough active energy from published MET values. Shown only as an estimate. */
export const activeEnergy = (type: ActivityType, sec: number, kg: number, m?: number): number => {
  const h = sec / 3600;
  if (!h) return 0;
  const kmh = m ? m / 1000 / h : 0;
  const met = type === 'run' && kmh ? Math.max(5, kmh * 0.97) : type === 'walk' && kmh ? Math.max(2.5, 0.75 * kmh) : type === 'ride' && kmh ? Math.max(4, kmh * 0.36) : MET[type];
  return Math.round((met - 1) * kg * h);
};
