import { describe, expect, it } from 'vitest';
import {
  addDays, adjustSession, cooldownFor, e1rm, EQUIPMENT_PRESETS, EXERCISES, exerciseById, EXPERIENCE, generateProgram, GOALS, groupSets, muscleRecovery, muscleSets, newId, pairAccessories, phaseOn, platesFor, prHistory,
  programWeek, prsFor, quickSession, readiness, recordsOf, sessionsOn, slotForWeek, suggest, warmupFor, warmupSets, type Equipment, type Joint, type SetEntry, type Stored, type Workout, weekdayIndex, canDo, slotMinutes, lighterWeekSigns,
} from '../src/index.ts';

const find = exerciseById;
const set = (kg: number, reps: number, o: Partial<SetEntry> = {}): SetEntry => ({ id: newId(), kind: 'work', done: true, kg, reps, ...o });
const wk = (day: string, ex: string, sets: SetEntry[], o: Partial<Workout> = {}): Stored<'workouts'> => ({ id: newId(), name: 'W', day, startedAt: Date.parse(`${day}T18:00:00`), endedAt: Date.parse(`${day}T19:00:00`), kind: 'strength', source: 'app', exercises: [{ id: newId(), ex, name: ex, sets }], ...o });
const perf = (day: string, sets: SetEntry[]) => ({ day, at: Date.parse(`${day}T18:00:00`), workoutId: 'x', sets });
const kit = (id: string) => EQUIPMENT_PRESETS.find((x) => x.id === id)!.items;

describe('strength maths', () => {
  it('estimates a max and refuses to guess from high reps', () => {
    expect(e1rm(100, 1)).toBe(100);
    expect(e1rm(100, 5)).toBeCloseTo(116.7, 1);
    expect(e1rm(100, 5, 2)).toBeCloseTo(123.3, 1);
    expect(e1rm(60, 20)).toBe(0);
    expect(e1rm(0, 5)).toBe(0);
  });
  it('works out plates per side and says what is left over', () => {
    expect(platesFor(100, 20, [25, 20, 15, 10, 5, 2.5, 1.25])).toEqual({ side: [25, 15], over: 0 });
    expect(platesFor(61, 20, [20, 10, 5, 2.5, 1.25])).toEqual({ side: [20], over: 1 });
    expect(platesFor(15, 20, [20]).over).toBe(-5);
  });
  it('ramps up to heavy sets and skips the ramp for light ones', () => {
    expect(warmupSets(100, 2.5, 20).map((s) => s.kg)).toEqual([40, 60, 80]);
    expect(warmupSets(22.5, 2.5, 20)).toEqual([]);
  });
});

describe('personal records', () => {
  const squat = 'back-squat';
  it('treats the first session as a baseline', () => {
    expect(prHistory([wk('2026-01-01', squat, [set(100, 5)])], find)).toEqual([]);
  });
  it('finds weight, estimate and rep records', () => {
    const before = recordsOf([perf('2026-01-01', [set(100, 5), set(90, 8)])], 'weight-reps');
    expect(prsFor(set(105, 3), before, 'weight-reps')).toContain('weight');
    expect(prsFor(set(100, 7), before, 'weight-reps')).toContain('estimate');
    expect(prsFor(set(90, 8), before, 'weight-reps')).toEqual([]);
    expect(prsFor(set(120, 5, { kind: 'warmup' }), before, 'weight-reps')).toEqual([]);
    expect(prsFor(set(120, 5, { done: false }), before, 'weight-reps')).toEqual([]);
  });
  it('counts less assistance as better', () => {
    const before = recordsOf([perf('2026-01-01', [set(30, 8)])], 'assisted');
    expect(prsFor(set(25, 6), before, 'assisted')).toEqual(['weight']);
    expect(prsFor(set(40, 12), before, 'assisted')).toEqual([]);
  });
  it('lists one best record per exercise per session, in order', () => {
    const h = prHistory([wk('2026-01-08', squat, [set(105, 5), set(107.5, 5)]), wk('2026-01-01', squat, [set(100, 5)])], find);
    expect(h).toHaveLength(1);
    expect(h[0]).toMatchObject({ day: '2026-01-08', kind: 'weight', set: { kg: 107.5 } });
  });
});

describe('what to lift next', () => {
  const bench = find('bench-press')!;
  const ctx = { units: 'metric' as const, today: '2026-02-10' };
  const target = { sets: 3, reps: [8, 12] as [number, number], rir: 2 };
  it('never invents a first weight', () => {
    const s = suggest(bench, target, [], ctx);
    expect(s.kind).toBe('first');
    expect(s.kg).toBeUndefined();
  });
  it('adds weight only when every set reached the top with something left', () => {
    expect(suggest(bench, target, [perf('2026-02-07', [set(60, 12, { rir: 2 }), set(60, 12, { rir: 1 }), set(60, 12, { rir: 1 })])], ctx)).toMatchObject({ kind: 'up', kg: 62.5, reps: 8 });
    expect(suggest(bench, target, [perf('2026-02-07', [set(60, 12, { rir: 0 }), set(60, 12, { rir: 0 }), set(60, 12, { rir: 0 })])], ctx)).toMatchObject({ kind: 'hold', kg: 60 });
    expect(suggest(bench, target, [perf('2026-02-07', [set(60, 12), set(60, 10), set(60, 9)])], ctx)).toMatchObject({ kind: 'reps', kg: 60, reps: 10 });
  });
  it('eases back in after a break, and backs off after two misses', () => {
    expect(suggest(bench, target, [perf('2026-01-05', [set(60, 12)])], ctx)).toMatchObject({ kind: 'return' });
    const felt = (feel: 'easy' | 'hard', ...reps: number[]) => [{ ...perf('2026-02-07', reps.map((r) => set(60, r, { rir: 2 }))), feel }];
    expect(suggest(bench, target, felt('hard', 12, 12, 12), ctx)).toMatchObject({ kind: 'hold', kg: 60 });
    expect(suggest(bench, target, felt('hard', 8, 7, 6), ctx)).toMatchObject({ kind: 'down', kg: 57.5 });
    expect(suggest(bench, target, felt('easy', 12, 11, 11), ctx)).toMatchObject({ kind: 'up' });
    expect(suggest(bench, target, felt('easy', 9, 8, 8), ctx)).toMatchObject({ kind: 'reps', kg: 60 });
    expect(suggest(bench, target, [perf('2026-01-05', [set(60, 12)])], ctx).kg!).toBeLessThan(60);
    expect(suggest(bench, target, [perf('2026-02-07', [set(60, 6), set(60, 5)]), perf('2026-02-03', [set(60, 7), set(60, 6)])], ctx)).toMatchObject({ kind: 'down', kg: 55 });
  });
  it('goes lighter on tired days and in lighter weeks', () => {
    const past = [perf('2026-02-07', [set(60, 12, { rir: 2 }), set(60, 12, { rir: 2 }), set(60, 12, { rir: 2 })])];
    expect(suggest(bench, target, past, { ...ctx, readiness: 30 }).kg!).toBeLessThan(60);
    expect(suggest(bench, target, past, { ...ctx, light: true }).kg!).toBeLessThan(60);
  });
  it('builds reps before a jump that is too big for a small lift', () => {
    const raise = find('dumbbell-lateral-raise')!;
    const s = suggest(raise, { sets: 3, reps: [10, 15] }, [perf('2026-02-07', [set(6, 15, { rir: 2 }), set(6, 15, { rir: 2 }), set(6, 15, { rir: 2 })])], ctx);
    expect(s).toMatchObject({ kind: 'reps', kg: 6, reps: 17 });
  });
  it('suggests something sensible for every exercise, with a reason', () => {
    for (const e of EXERCISES) for (const past of [[], [perf('2026-02-07', [set(20, 10, { sec: 30, m: 2000 }), set(20, 10, { sec: 30, m: 2000 })])]]) {
      const s = suggest(e, e.track.includes('time') ? { sets: 2, sec: 30 } : target, past, ctx);
      expect(s.why.length, e.id).toBeGreaterThan(10);
      expect(s.why, e.id).not.toMatch(/NaN|undefined|Infinity/);
      for (const v of [s.kg, s.reps, s.sec]) if (v !== undefined) expect(Number.isFinite(v) && v >= 0, e.id).toBe(true);
    }
  });
});

describe('programmes', () => {
  const weekdays = [[2], [0, 3], [0, 2, 4], [0, 1, 3, 4], [0, 1, 2, 3, 4], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5, 6]];
  it('respects equipment, level, limits and time for every combination', () => {
    let n = 0;
    for (const goal of GOALS) for (const experience of EXPERIENCE) for (const kitId of ['none', 'home', 'garage', 'gym']) for (const days of weekdays) for (const avoid of [[], ['knee', 'shoulder'], ['lower-back']] as Joint[][]) {
      const minutes = [25, 45, 70][n++ % 3]!;
      const p = generateProgram({ goal, experience, days, minutes, equipment: kit(kitId), avoid, startDay: '2026-03-02' });
      const tag = `${goal} ${experience} ${kitId} ${days.length}d ${avoid.join('+')} ${minutes}m`;
      expect(p.sessions.length, tag).toBe(days.length);
      const have = new Set<Equipment>(kit(kitId));
      for (const s of p.sessions) {
        expect(s.slots.length, `${tag} ${s.name}`).toBeGreaterThan(1);
        expect(new Set(s.slots.map((x) => x.ex)).size, `${tag} ${s.name} repeats`).toBe(s.slots.length);
        expect(s.minutes, `${tag} ${s.name}`).toBeLessThanOrEqual(minutes + 15);
        for (const slot of s.slots) {
          const e = find(slot.ex)!;
          expect(canDo(e.needs, have), `${tag} ${e.id}`).toBe(true);
          expect(e.level, `${tag} ${e.id}`).toBeLessThanOrEqual({ beginner: 1, intermediate: 2, advanced: 3 }[experience] + (s.name === 'Intervals' ? 1 : 0));
          for (const j of avoid) expect(e.stress, `${tag} ${e.id}`).not.toContain(j);
          expect(!!slot.target.reps !== !!slot.target.sec, `${tag} ${e.id} target`).toBe(true);
          if (e.track.includes('time')) expect(slot.target.sec, `${tag} ${e.id}`).toBeGreaterThan(0);
        }
      }
      expect(p.why.join(' ')).not.toMatch(/undefined|NaN/);
    }
  });
  it('keeps under-18s away from low-rep work', () => {
    const p = generateProgram({ goal: 'strength', experience: 'advanced', days: [0, 2, 4], minutes: 60, equipment: kit('gym'), avoid: [], startDay: '2026-03-02', age: 15 });
    for (const s of p.sessions.flatMap((x) => x.slots)) if (s.target.reps && find(s.ex)!.pattern !== 'power') expect(s.target.reps[0]).toBeGreaterThanOrEqual(6);
  });
  it('places sessions on the right days, and moves or skips them', () => {
    const p = generateProgram({ goal: 'muscle', experience: 'beginner', days: [0, 2, 4], minutes: 45, equipment: kit('gym'), avoid: [], startDay: '2026-03-04', weeks: 6 });
    expect(p.startDay).toBe('2026-03-02');
    expect(sessionsOn(p, '2026-03-04')).toHaveLength(1);
    expect(sessionsOn(p, '2026-03-05')).toHaveLength(0);
    p.moves['2026-03-04'] = '2026-03-05';
    expect(sessionsOn(p, '2026-03-04')).toHaveLength(0);
    expect(sessionsOn(p, '2026-03-05')).toMatchObject([{ from: '2026-03-04' }]);
    p.moves['2026-03-06'] = 'skip';
    expect(sessionsOn(p, '2026-03-06')).toHaveLength(0);
    expect(programWeek(p, '2026-03-01')).toBe(0);
    expect(programWeek(p, addDays('2026-03-02', 41))).toBe(6);
    expect(programWeek(p, addDays('2026-03-02', 42))).toBe(0);
    expect(phaseOn(p, addDays('2026-03-02', 36))?.label).toBe('Lighter week');
  });
  it('starts next week when every training day this week has passed', () => {
    expect(generateProgram({ goal: 'active', experience: 'beginner', days: [0, 1], minutes: 30, equipment: [], avoid: [], startDay: '2026-03-06' }).startDay).toBe('2026-03-09');
  });
  it('applies the lighter week to sets and effort', () => {
    const slot = { id: 'a', ex: 'back-squat', target: { sets: 3, reps: [6, 10] as [number, number], rir: 2 } };
    expect(slotForWeek(slot, { week: 4, label: 'Lighter week', sets: -1, rir: 4, note: '' }, 1).target).toMatchObject({ sets: 2, rir: 4 });
  });
});

describe('one-off sessions', () => {
  const profile = { experience: 'intermediate' as const, equipment: kit('gym'), avoid: [], minutes: 45 };
  it('steers around tired muscles unless asked', () => {
    const now = Date.parse('2026-03-05T18:00:00');
    const rec = muscleRecovery({ workouts: [wk('2026-03-05', 'back-squat', Array.from({ length: 8 }, () => set(100, 8, { rir: 1 })), { endedAt: now - 3_600_000 })], activities: [], now, find });
    expect(rec.quads.fresh).toBeLessThan(60);
    expect(rec.chest.fresh).toBe(100);
    const s = quickSession({ profile, goal: 'muscle', recovery: rec, seed: 2 });
    expect(s.slots.some((x) => find(x.ex)!.primary.includes('quads'))).toBe(false);
    expect(s.why).toMatch(/legs/);
    expect(quickSession({ profile, goal: 'muscle', recovery: rec, groups: ['legs'], seed: 2 }).why).toMatch(/lighter/);
  });
  it('fits the time it is given', () => {
    for (const minutes of [15, 20, 30, 45, 60, 90]) for (let seed = 0; seed < 12; seed++) {
      const s = quickSession({ profile, goal: 'muscle', minutes, seed });
      expect(s.slots.length).toBeGreaterThan(1);
      expect(s.slots.reduce((n, x) => n + slotMinutes(x, find(x.ex)!.unilateral), 0), `${minutes} ${seed}`).toBeLessThanOrEqual(Math.max(minutes + 4, 22));
    }
  });
  it('builds warm-ups and cooldowns from real exercises', () => {
    for (const s of [...warmupFor(['squat', 'press', 'hinge', 'overhead-press']), ...cooldownFor(['quads', 'chest', 'lats', 'calves', 'glutes'])]) expect(find(s.ex), s.ex).toBeTruthy();
    expect(cooldownFor(['quads']).at(-1)!.ex).toBe('seated-breathing');
  });
  it('never touches finished sets when a session is adjusted', () => {
    const list = ['back-squat', 'bench-press', 'dumbbell-curl', 'triceps-pushdown'].map((ex, i) => ({ id: `x${i}`, ex, name: find(ex)!.name, target: { sets: 3, reps: [8, 12] as [number, number], rest: 90 }, sets: [set(50, 10, { id: `d${i}`, done: i === 0 }), set(50, 10, { id: `o${i}`, done: false }), set(50, 10, { id: `p${i}`, done: false })] }));
    const short = adjustSession(list, 'short', find, { minutes: 10 });
    expect(short.exercises.map((x) => x.ex)).toContain('back-squat');
    expect(short.exercises.length).toBeLessThan(4);
    for (const kind of ['short', 'tired', 'hard', 'easy'] as const) {
      const r = adjustSession(list, kind, find, { minutes: 10, stepKg: () => 2.5 });
      expect(r.exercises[0]!.sets.find((s) => s.id === 'd0')).toMatchObject({ kg: 50, reps: 10, done: true });
      expect(r.summary.length).toBeGreaterThan(0);
    }
    expect(adjustSession(list, 'tired', find, { stepKg: () => 2.5 }).exercises[1]!.sets.at(-1)!.kg).toBe(45);
    expect(adjustSession(list, 'easy', find).exercises[1]!.sets).toHaveLength(4);
  });
  it('pairs small exercises that do not compete', () => {
    const slots = ['bench-press', 'dumbbell-curl', 'triceps-pushdown', 'dumbbell-lateral-raise'].map((ex) => ({ id: ex, ex, target: { sets: 3, reps: [10, 15] as [number, number] } }));
    expect(pairAccessories(slots, find).map((s) => s.group)).toEqual([undefined, 'A', 'A', undefined]);
  });
});

describe('volume and recovery', () => {
  it('counts assisting muscles as half and ignores easy and warm-up sets', () => {
    const per = muscleSets([wk('2026-03-01', 'bench-press', [set(40, 10, { kind: 'warmup' }), set(80, 8), set(80, 8, { rir: 7 }), set(80, 8, { rir: 2 })])], find);
    expect(per.chest).toBe(2);
    expect(per.triceps).toBe(1);
    expect(groupSets(per)).toMatchObject({ chest: 2, arms: 1, legs: 0 });
  });
  it('recovers over time, slower after short nights', () => {
    const w = [wk('2026-03-01', 'deadlift', Array.from({ length: 6 }, () => set(120, 5, { rir: 1 })))];
    const at = (h: number, sleep: { day: string; minutes: number; source: string }[] = []) => muscleRecovery({ workouts: w, activities: [], now: Date.parse('2026-03-01T19:00:00') + h * 3_600_000, find, sleep }).hamstrings;
    expect(at(1).fresh).toBeLessThan(at(24).fresh);
    expect(at(24).fresh).toBeLessThan(at(72).fresh);
    expect(at(24, [{ day: '2026-03-02', minutes: 300, source: 'manual' }]).fresh).toBeLessThan(at(24).fresh);
    expect(at(1).readyIn).toBeGreaterThan(at(24).readyIn);
    expect(at(24 * 8).fresh).toBeGreaterThan(97);
  });
  it('gives no readiness score without anything to base it on', () => {
    const r = readiness({ today: '2026-03-02', sleepGoal: 480, sleep: [], checkins: [], metrics: [], workouts: [] });
    expect(r.score).toBeNull();
    expect(r.missing.length).toBe(2);
  });
  it('scores a good morning above a bad one and shows its working', () => {
    const base = { today: '2026-03-02', sleepGoal: 480, metrics: [], workouts: [] };
    const good = readiness({ ...base, sleep: [{ day: '2026-03-02', minutes: 490, quality: 4, source: 'm' }], checkins: [{ day: '2026-03-02', energy: 5, soreness: 1, stress: 1, sore: [] }] });
    const bad = readiness({ ...base, sleep: [{ day: '2026-03-02', minutes: 280, quality: 1, source: 'm' }], checkins: [{ day: '2026-03-02', energy: 1, soreness: 5, stress: 5, sore: [] }] });
    expect(good.score!).toBeGreaterThanOrEqual(90);
    expect(bad.score!).toBeLessThan(25);
    expect(good.parts.map((p) => p.id)).toEqual(['sleep', 'energy', 'soreness', 'stress']);
  });
  it('spots when a lighter week would help', () => {
    const days = Array.from({ length: 7 }, (_, i) => addDays('2026-03-10', -i));
    expect(lighterWeekSigns({ today: '2026-03-10', sleepGoal: 480, workouts: [], sleep: days.map((day) => ({ day, minutes: 340, source: 'm' })), checkins: days.map((day) => ({ day, energy: 2, soreness: 4, stress: 3, sore: [] })) })).toHaveLength(3);
  });
  it('knows its weekdays', () => { expect(weekdayIndex('2026-03-02')).toBe(0); });
});
