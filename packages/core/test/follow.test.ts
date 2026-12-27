import { describe, expect, it } from 'vitest';
import { beatSeconds, EXERCISES, exerciseById, FOLLOW, followWorkout, gentler, JOINTS, ownPlan, paced, performances, timeline, workoutSchema } from '../src/index.ts';

const find = (id: string) => exerciseById(id);
describe('follow-along sessions', () => {
  it('uses real exercises that need only the kit it says', () => {
    expect(new Set(FOLLOW.map((p) => p.id)).size).toBe(FOLLOW.length);
    for (const p of FOLLOW) for (const id of [...p.warm.map((x) => x.ex), ...p.moves, ...p.cool.map((x) => x.ex)]) {
      const e = find(id); expect(e, `${p.id}: ${id}`).toBeDefined();
      for (const n of e!.needs) expect([n].flat(), `${p.id}: ${id}`).toContain(p.kit ?? 'nothing');
      if (p.quiet) expect(['jumping-jack', 'high-knees', 'jump-squat', 'skater-hop', 'burpee'], p.id).not.toContain(id);
    }
  });
  it('lays out warm-up, rounds and cool-down', () => {
    for (const p of FOLLOW) {
      const b = timeline(p, find); expect(b.filter((x) => x.kind === 'work')).toHaveLength(p.moves.length * p.rounds); const min = beatSeconds(b) / 60; expect(min, p.id).toBeGreaterThan(3); expect(min, p.id).toBeLessThan(35);
      expect(b[0]!.kind).toBe('warm'); expect(b.at(-1)!.kind).toBe('cool'); b.forEach((x, i) => { if (x.kind === 'rest') { expect(b[i + 1]!.ex).toBe(x.ex); expect(b[i + 1]!.kind).not.toBe('rest'); } });
    }
    const bare = timeline(FOLLOW[1]!, find, { warm: false, cool: false, rounds: 1, pace: 'easy' }); expect(bare[0]).toMatchObject({ kind: 'rest', round: 1, of: 1 }); expect(bare.at(-1)!.kind).toBe('work');
  });
  it('changes the work and the rest with the pace', () => {
    expect(paced({ work: 40, rest: 20 }, 'easy')).toEqual({ work: 30, rest: 30 }); expect(paced({ work: 40, rest: 20 }, 'push')).toEqual({ work: 50, rest: 15 }); expect(paced({ work: 30, rest: 8 }, 'push').rest).toBe(8);
  });
  it('replaces moves that load a joint to go easy on', () => {
    for (const p of FOLLOW) for (const j of JOINTS) for (const [from, to] of gentler(p.moves, find, EXERCISES, [j], p.kit)) { expect(find(from)!.stress).toContain(j); expect(find(to)!.stress, `${from} to ${to}`).not.toContain(j); expect(p.moves).not.toContain(to); }
    expect(gentler(FOLLOW[1]!.moves, find, EXERCISES, [], undefined).size).toBe(0); expect(gentler(['push-up', 'bodyweight-squat'], find, EXERCISES, ['wrist'], undefined).has('push-up')).toBe(true);
  });
  it('logs only the turns that were done and leaves lifting suggestions alone', () => {
    let n = 0; const w = followWorkout('Test', 'full', [{ ex: 'push-up', sec: 40, kind: 'work', at: 5 }, { ex: 'push-up', sec: 3, kind: 'work', at: 6 }, { ex: 'arm-circle', sec: 20, kind: 'warm', at: 1 }, { ex: 'push-up', sec: 38.4, kind: 'work', at: 9 }], find, { day: '2026-12-27', startedAt: 1, endedAt: 99, newId: () => `i${n++}` });
    expect(workoutSchema.parse(w).exercises).toMatchObject([{ ex: 'push-up', name: 'Push-up', sets: [{ sec: 40, done: true }, { sec: 38 }] }]); expect(performances('push-up', [{ ...w, id: 'x' }])).toEqual([]);
  });
  it('turns a saved session into a plan', () => { const p = ownPlan({ id: 'a', name: 'Mine', work: 30, rest: 10, pause: 30, rounds: 2, moves: ['plank'], warm: false, cool: false }); expect(timeline(p, find).map((x) => x.sec)).toEqual([12, 30, 30, 30]); });
});
