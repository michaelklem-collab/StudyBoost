import { useMemo } from 'react';
import { Link } from 'react-router';
import { beatSeconds, FOLLOW, LEVEL_LABEL, timeline, type Beat, type FollowFocus, type FollowPlan } from '@tensile/core';
import { cx, glow, type Tone } from '../ui/kit.tsx';
import { Thumb } from '../figure/demo.tsx';
import { useProfile } from '../lib/store.ts';
import { find, plural } from '../lib/use.ts';

export const minutes = (b: readonly Beat[]) => Math.max(1, Math.round(beatSeconds(b) / 60));
export const FOCUS_HUE: Record<FollowFocus, Tone> = { full: 'sun', lower: 'habit', upper: 'water', core: 'fuel', cardio: 'train', gentle: 'recover' };
/** A session as a poster: the figure, the name, how long it takes. */
export function FollowTile({ p, className, own, onPick }: { p: FollowPlan; className?: string; own?: boolean; onPick?: (p: FollowPlan) => void }) {
  const cls = cx('press group relative flex flex-col overflow-hidden rounded-3xl text-left shadow-card', className); const body = <>
    <span className="grid h-36 place-items-center overflow-hidden sm:h-40"><Thumb e={find(p.face ?? p.moves[0]!)} size={152} className="rounded-none! bg-transparent! transition-transform duration-500 group-hover:scale-105" /></span>
    <span className="flex flex-1 flex-col px-3.5 pt-1 pb-3.5"><span className="text-[1.0625rem] leading-tight font-bold" style={{ fontStretch: '110%' }}>{p.name}</span><span className="mt-1 text-[0.8125rem] font-medium text-ink/85"><span className="num">{minutes(timeline(p, find))} min</span>{own ? `, ${plural(p.moves.length, 'move')}` : `, ${LEVEL_LABEL[p.level].toLowerCase()}`}{p.kit ? ', dumbbells' : ''}</span></span></>;
  return onPick ? <button type="button" onClick={() => onPick(p)} className={cls} style={glow(FOCUS_HUE[p.focus])}>{body}</button> : <Link to={`/train/follow/${p.id}`} className={cls} style={glow(FOCUS_HUE[p.focus])}>{body}</Link>;
}
/** A few sessions that suit this person: their level, their kit, and today's hour. */
export function useFollowPicks(n = 6): FollowPlan[] {
  const p = useProfile(); const level = { beginner: 1, intermediate: 2, advanced: 3 }[p.experience]; const late = new Date().getHours() >= 20;
  return useMemo(() => FOLLOW.filter((x) => x.level <= level && (!x.kit || p.equipment.includes(x.kit))).map((x) => ({ x, at: Math.abs(x.level - level) * 2 + (x.focus === 'gentle' ? (late ? -5 : 2) : 0) + (Math.abs(minutes(timeline(x, find)) - p.minutes) > 25 ? 1 : 0) })).sort((a, b) => a.at - b.at).slice(0, n).map((x) => x.x), [level, late, n, p.equipment, p.minutes]);
}
export function FollowRow({ n, className }: { n?: number; className?: string }) { const picks = useFollowPicks(n); return <div className={cx('no-bar bleed flex gap-3 overflow-x-auto pb-1', className)}>{picks.map((x) => <FollowTile key={x.id} p={x} className="w-40 shrink-0 sm:w-44" />)}</div>; }
