import { useMemo } from 'react';
import { formatDuration, followWorkout, gentler, newId, timeline, workoutSets, type Beat, type FollowPlan, type Routine } from '@tensile/core';

import { toast } from '../ui/sheet.tsx';
import { chime, haptic } from '../lib/device.ts';
import { autoShare } from '../lib/social.ts';
import { profile, put, remove } from '../lib/store.ts';
import { find, library, today } from '../lib/use.ts';
import { Player, type Turn } from './player.tsx';

const spent = (d: Turn[]) => Math.round(d.reduce((n, x) => n + x.sec, 0));
/** A stretching or mobility routine, played with the figure and kept in the log. */
export function RunRoutine({ r, onDone, onClose }: { r: Routine; onDone?: () => void; onClose: () => void }) {
  const beats = useMemo(() => r.steps.flatMap((s): Beat[] => { const sides = !!find(s.ex)?.unilateral; return [{ kind: 'rest', ex: s.ex, sec: 6, sides }, { kind: 'cool', ex: s.ex, sec: s.sec, sides }]; }), [r]);
  const end = (d: Turn[]) => { const sec = spent(d); const id = newId(); put('wellness', id, { day: today(), at: Date.now(), kind: r.kind === 'stretch' ? 'stretch' : 'mobility', routine: r.id, sec }); chime('win'); toast(`${formatDuration(sec)} of ${r.name.toLowerCase()} logged`, { undo: () => remove('wellness', id) }); onClose(); onDone?.(); };
  return <Player title={r.name} beats={beats} counts={(d) => spent(d) > 20} onEnd={end} onClose={onClose} />;
}
/** Keeps a finished follow-along session and says which workout it became. */
export function saveFollow(name: string, focus: Parameters<typeof followWorkout>[1], done: Turn[], startedAt: number): string {
  const w = followWorkout(name, focus, done, find, { day: today(), startedAt, endedAt: Date.now(), newId }); const key = newId(); put('workouts', key, w); chime('win'); haptic('big');
  void autoShare({ type: 'workout', name: w.name, minutes: Math.min(1000, Math.round((w.endedAt! - w.startedAt) / 60_000)), sets: workoutSets(w), exercises: [] }); return key;
}
/** A follow-along session as it comes, with gentler moves where someone asked to go easy. */
export function RunFollow({ plan, onDone, onClose }: { plan: FollowPlan; onDone: (workout: string) => void; onClose: () => void }) {
  const beats = useMemo(() => { const swaps = gentler([...plan.warm.map((x) => x.ex), ...plan.moves], find, library(), profile().avoid, plan.kit); return timeline(plan, find, { pace: profile().careful ? 'easy' : 'normal', swap: (x) => swaps.get(x) ?? x }); }, [plan]);
  return <Player title={plan.name} beats={beats} counts={(d) => d.some((x) => x.kind === 'work')} onEnd={(d, at) => { const id = saveFollow(plan.name, plan.focus, d, at); onClose(); onDone(id); }} onClose={onClose} />;
}
