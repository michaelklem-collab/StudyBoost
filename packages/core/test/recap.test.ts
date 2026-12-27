import { describe, expect, it } from 'vitest';
import { exerciseById, recap, type Data } from '../src/index.ts';

const at = (day: string) => new Date(`${day}T10:00`).getTime();
const w = (id: string, day: string, kg: number, min = 40) => ({ id, name: 'Legs', day, startedAt: at(day), endedAt: at(day) + min * 60_000, kind: 'strength', source: 'app', exercises: [{ id: 'x', ex: 'back-squat', name: 'Back squat', sets: [{ id: 'a', kind: 'warmup', kg: 20, reps: 5, done: true }, { id: 'b', kind: 'work', kg, reps: 5, done: true }, { id: 'c', kind: 'work', kg, reps: 5, done: false }] }] });
const data = { workouts: [w('1', '2026-11-30', 60), w('2', '2026-12-01', 70), w('3', '2026-12-08', 80, 65), w('4', '2026-12-15', 75)], activities: [{ id: 'r', type: 'run', day: '2026-12-05', startedAt: at('2026-12-05'), sec: 1800, m: 5000, line: 'abc', source: 'gps' }], sleep: [], habitLogs: [], find: exerciseById } as unknown as Data;
describe('looking back on a month', () => {
  it('adds up what was done, and leaves out what was not', () => {
    const r = recap(data, '2026-12', '2026-12-27'); expect(r).toMatchObject({ days: 4, sessions: 4, rest: 23, distance: 5000, weekday: 1, move: { ex: 'back-squat', sets: 3 }, longest: { id: '3' }, route: { id: 'r', m: 5000 } }); expect(r.cells).toHaveLength(27); expect(r.sleep).toBeUndefined(); expect(r.bests.map((b) => b.ex)).toEqual(['back-squat']);
  });
  it('covers a year, and an empty month', () => { expect(recap(data, '2026', '2026-12-27').sessions).toBe(5); const r = recap(data, '2026-02', '2026-12-27'); expect(r).toMatchObject({ days: 0, sessions: 0, rest: 28 }); expect(r.longest).toBeUndefined(); expect(r.to).toBe('2026-02-28'); });
});
