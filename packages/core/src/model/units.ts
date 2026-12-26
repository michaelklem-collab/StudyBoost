export type Units = 'metric' | 'imperial';

export const KG_PER_LB = 0.45359237;
export const M_PER_MI = 1609.344;
export const ML_PER_FLOZ = 29.5735295625;

const round = (n: number, step: number) => Math.round(n / step) * step;
const trim = (n: number, dp = 2) => Number(n.toFixed(dp));

/** Everything is stored in SI. These convert at the edges only. */
export const kgToDisplay = (kg: number, u: Units) => trim(u === 'metric' ? kg : kg / KG_PER_LB, u === 'metric' ? 2 : 1);
export const displayToKg = (v: number, u: Units) => (u === 'metric' ? v : v * KG_PER_LB);
export const weightUnit = (u: Units) => (u === 'metric' ? 'kg' : 'lb');
export const formatWeight = (kg: number, u: Units, withUnit = true) => {
  const v = kgToDisplay(kg, u);
  const s = v >= 1000 ? Math.round(v).toLocaleString('en-US') : String(trim(v, v % 1 && v < 100 ? 2 : 1));
  return withUnit ? `${s} ${weightUnit(u)}` : s;
};

/** Totals such as session volume: compact above 10,000. */
export const formatVolume = (kg: number, u: Units) => {
  const v = kgToDisplay(kg, u);
  const s = v >= 100_000 ? `${Math.round(v / 1000)}K` : v >= 10_000 ? `${(v / 1000).toFixed(1)}K` : Math.round(v).toLocaleString('en-US');
  return `${s} ${weightUnit(u)}`;
};

export const distanceUnit = (u: Units) => (u === 'metric' ? 'km' : 'mi');
export const metersToDisplay = (m: number, u: Units) => m / (u === 'metric' ? 1000 : M_PER_MI);
export const displayToMeters = (v: number, u: Units) => v * (u === 'metric' ? 1000 : M_PER_MI);
export const formatDistance = (m: number, u: Units) => {
  const v = metersToDisplay(m, u);
  return `${v < 10 ? v.toFixed(2) : v.toFixed(1)} ${distanceUnit(u)}`;
};

/** Pace per km or mile from metres and seconds. */
export const formatPace = (m: number, sec: number, u: Units) => {
  if (m <= 0 || sec <= 0) return '–';
  const per = sec / metersToDisplay(m, u);
  if (!Number.isFinite(per) || per > 5999) return '–';
  const s = Math.round(per);
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')} /${distanceUnit(u)}`;
};
export const formatSpeed = (m: number, sec: number, u: Units) =>
  sec > 0 ? `${((metersToDisplay(m, u) / sec) * 3600).toFixed(1)} ${u === 'metric' ? 'km/h' : 'mph'}` : '–';

export const formatWater = (ml: number, u: Units) =>
  u === 'metric' ? (ml >= 1000 ? `${trim(ml / 1000, 2)} L` : `${Math.round(ml)} ml`) : `${Math.round(ml / ML_PER_FLOZ)} fl oz`;

export const formatHeight = (cm: number, u: Units) => {
  if (u === 'metric') return `${Math.round(cm)} cm`;
  const inches = Math.round(cm / 2.54);
  return `${Math.floor(inches / 12)}′${inches % 12}″`;
};

/** Smallest sensible jump for each kind of load, in the user's own unit system. */
export const loadStepKg = (kind: 'bar' | 'dumbbell' | 'stack' | 'kettlebell' | 'body', u: Units): number => {
  const metric = { bar: 2.5, dumbbell: 2, stack: 5, kettlebell: 4, body: 2.5 }[kind];
  const lb = { bar: 5, dumbbell: 5, stack: 10, kettlebell: 9, body: 5 }[kind];
  return u === 'metric' ? metric : lb * KG_PER_LB;
};
export const roundLoad = (kg: number, stepKg: number) => Math.max(0, trim(round(kg, stepKg), 4));
