import { useEffect, useState } from 'react';
import { MUSCLE_LABEL, type Muscle } from '@tensile/core';
import { useProfile } from '../lib/store.ts';

/* Outlines from react-native-body-highlighter, © 2022 ELABBASSI Hicham, MIT. See THIRD_PARTY_NOTICES.md. */
type Paths = Record<'mf' | 'mb' | 'ff' | 'fb', [string, string][]>;
const BOX = { mf: '0 0 724 1448', mb: '724 0 724 1448', ff: '-50 -40 734 1538', fb: '756 0 774 1448' };
const FRONT: Record<string, Muscle[]> = { chest: ['chest'], obliques: ['obliques'], abs: ['abs'], biceps: ['biceps'], triceps: ['triceps'], neck: ['neck'], trapezius: ['traps'], deltoids: ['front-delts', 'side-delts'], adductors: ['adductors'], quadriceps: ['quads', 'hip-flexors'], calves: ['calves'], forearm: ['forearms'] };
const BACK: Record<string, Muscle[]> = { ...FRONT, deltoids: ['rear-delts', 'side-delts'], 'upper-back': ['lats', 'upper-back'], 'lower-back': ['lower-back'], gluteal: ['glutes', 'abductors'], hamstring: ['hamstrings'] };
let cache: Paths | undefined;
export const usePaths = () => { const [p, set] = useState(cache); useEffect(() => { if (!cache) void import('./paths.json').then((m) => { cache = m.default as unknown as Paths; set(cache); }); }, []); return p; };

/** Front and back views with each muscle shaded by `level` (0–1). */
export function BodyMap({ level, hue = 'train', height = 260, onPick, label }: { level: Partial<Record<Muscle, number>>; hue?: 'train' | 'recover'; height?: number; onPick?: (m: Muscle) => void; label: string }) {
  const paths = usePaths(); const f = useProfile().sex === 'female';
  if (!paths) return <div style={{ height }} />;
  return (
    <div role="img" aria-label={label} className="flex justify-center gap-2" style={{ height }}>
      {(['f', 'b'] as const).map((side) => { const key = `${f ? 'f' : 'm'}${side}` as keyof Paths; const map = side === 'f' ? FRONT : BACK; return (
        <svg key={side} viewBox={BOX[key]} className="h-full w-auto">{paths[key].map(([slug, d]) => { const ms = map[slug]; const n = ms ? Math.max(...ms.map((m) => level[m] ?? 0)) : 0; const best = ms?.reduce((a, b) => ((level[b] ?? 0) > (level[a] ?? 0) ? b : a)); return <path key={slug} d={d} fill={n > 0.02 ? `color-mix(in oklab, var(--${hue}) ${Math.round(25 + n * 75)}%, var(--body-off))` : ms ? 'var(--body-off)' : 'var(--body-base)'} stroke="var(--card)" strokeWidth="3" {...(onPick && best ? { onClick: () => onPick(best), style: { cursor: 'pointer' } } : {})}>{best && <title>{MUSCLE_LABEL[best]}</title>}</path>; })}</svg>); })}
    </div>
  );
}
