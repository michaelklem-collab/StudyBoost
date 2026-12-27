import { describe, expect, it } from 'vitest';
import {
  addDays, bestSet, COLLECTIONS, dayTasks, defaultProfile, defaultSettings, EQUIPMENT_PRESETS, exerciseById, followFor, generateProgram, goalIdeas, goalPlan, goalProgress, GOALS, newGoal, parseRecord, restRoutine, routineById, slotBeats, startOfWeek, warmupFor, cooldownFor,
  type Data, type PlanInput, type Profile, type Stored,
} from '../src/index.ts';

const MONDAY = '2026-06-01';
const input = (o: Partial<PlanInput> = {}): PlanInput => ({ goal: 'muscle', experience: 'beginner', days: [0, 2, 4], minutes: 45, equipment: [], avoid: [], startDay: MONDAY, ...o });
const exs = (o: Partial<PlanInput>) => generateProgram(input(o)).sessions.flatMap((s) => s.slots.map((x) => ({ ...x, e: exerciseById(x.ex)! })));
const data = (p: Partial<Profile> = {}, o: Partial<Data> = {}): Data => ({
  profile: { ...defaultProfile(), birthYear: 1990, ...p }, settings: defaultSettings(), workouts: [], activities: [], foodLogs: [], water: [], sleep: [], checkins: [], habits: [], habitLogs: [], goals: [], metrics: [], wellness: [], programs: [], badges: [], find: exerciseById, ...o,
});
const active = (o: Partial<PlanInput> = {}): Stored<'programs'> => ({ ...generateProgram(input(o)), id: 'p1' });

describe('answers that shape the programme', () => {
  it('fits push-ups to what someone can do', () => {
    const push = (n: number) => exs({ able: { push: n } }).filter((x) => /push-up/.test(x.ex) && x.e.pattern === 'press');
    expect(push(0).map((x) => x.ex)).toContain('wall-push-up'); expect(push(0).map((x) => x.ex)).not.toContain('push-up');
    expect(push(4).map((x) => x.ex)).toContain('knee-push-up'); expect(push(4).map((x) => x.ex)).not.toContain('push-up');
    const twelve = push(12).find((x) => x.ex === 'push-up')!; expect(twelve.target.reps![0]).toBeGreaterThanOrEqual(5); expect(twelve.target.reps![1]).toBeLessThanOrEqual(10);
    expect(push(30).some((x) => ['knee-push-up', 'wall-push-up'].includes(x.ex))).toBe(false);
  });
  it('gives chosen areas more sets', () => {
    const sets = (o: Partial<PlanInput>) => exs({ equipment: EQUIPMENT_PRESETS.at(-1)!.items, minutes: 60, ...o }).filter((x) => x.e.primary.includes('biceps') || x.e.primary.includes('triceps')).reduce((n, x) => n + x.target.sets, 0);
    expect(sets({ focus: ['arms'] })).toBeGreaterThan(sets({}));
    expect(generateProgram(input({ focus: ['arms'] })).why.join(' ')).toContain('Your arms get extra sets');
  });
  it('starts lighter after a break, and not for people already training', () => {
    expect(generateProgram(input({ lately: 0 })).phases[0]).toMatchObject({ label: 'Ease in', sets: -1 });
    expect(generateProgram(input({ lately: 3 })).phases[0]!.label).toBe('Settle in');
    expect(generateProgram(input({ lately: 3, hurdle: 'energy' })).phases[1]!.label).toBe('Ease in');
  });
  it('stays gentle when asked to, for every goal', () => {
    for (const goal of GOALS) for (const days of [[0], [0, 2, 4], [0, 1, 2, 3, 4, 5]]) {
      const p = generateProgram(input({ goal, days, experience: 'advanced', careful: true, likes: ['cardio'], equipment: EQUIPMENT_PRESETS.at(-1)!.items }));
      for (const s of p.sessions) for (const x of s.slots) { const e = exerciseById(x.ex)!; expect(['power', 'conditioning']).not.toContain(e.pattern); expect(e.id).not.toBe('sprint-intervals'); if (x.target.rir !== undefined) expect(x.target.rir).toBeGreaterThanOrEqual(3); }
      expect(p.why.join(' ')).toContain('Check with your doctor');
    }
  });
  it('never gives a gentle plan very low reps, or an intermediate the hardest body-weight moves', () => {
    for (const goal of GOALS) for (const x of exs({ goal, careful: true, equipment: EQUIPMENT_PRESETS.at(-1)!.items })) if (x.target.reps && x.e.track === 'weight-reps') expect(x.target.reps[0]).toBeGreaterThanOrEqual(8);
    expect(exs({ experience: 'intermediate', able: { push: 35, squat: 60 } }).filter((x) => x.e.level === 3)).toEqual([]);
  });
  it('keeps to the time someone has, and ends each day differently', () => {
    for (const minutes of [30, 45, 60]) for (const s of generateProgram(input({ minutes, likes: ['cardio', 'stretching'] })).sessions) expect(s.minutes).toBeLessThanOrEqual(minutes + 5);
    const last = generateProgram(input({ likes: ['stretching'] })).sessions.map((s) => s.slots.at(-1)!.ex); expect(new Set(last).size).toBe(last.length);
  });
  it('pairs small exercises when time is short, and repeats less when someone gets bored', () => {
    const kit = EQUIPMENT_PRESETS.at(-1)!.items;
    expect(exs({ hurdle: 'time', equipment: kit, minutes: 60 }).some((x) => x.group)).toBe(true); expect(exs({ equipment: kit, minutes: 60 }).some((x) => x.group)).toBe(false);
    const repeats = (o: Partial<PlanInput>) => { const l = exs({ equipment: kit, minutes: 60, days: [0, 1, 3, 4], experience: 'intermediate', ...o }).map((x) => x.ex); return l.length - new Set(l).size; };
    expect(repeats({ hurdle: 'bored' })).toBeLessThanOrEqual(repeats({}));
  });
  it('starts easy cardio near what someone can keep up', () => {
    const walk = generateProgram(input({ goal: 'endurance', able: { steady: 10 } })).sessions.find((s) => s.name === 'Easy cardio')!.slots[0]!;
    expect(walk.ex).toBe('walk'); expect(walk.target.sec).toBeLessThanOrEqual(900);
  });
  it('always makes a valid programme, whatever the answers', () => {
    let n = 0;
    for (const goal of GOALS) for (const kit of EQUIPMENT_PRESETS) for (const hurdle of [undefined, 'time', 'bored'] as const) for (const [push, minutes, days] of [[0, 15, [0, 3]], [12, 40, [0, 2, 4]], [40, 75, [0, 1, 2, 3, 4]]] as const) {
      const p = generateProgram(input({ goal, equipment: kit.items, able: { push, squat: push * 2, steady: push * 2 }, likes: ['stretching', 'cardio', 'bodyweight'], focus: ['core', 'glutes'], minutes, days: [...days], seed: ++n, ...(hurdle ? { hurdle } : {}) }));
      expect(() => parseRecord('programs', p)).not.toThrow(); for (const s of p.sessions) { expect(s.slots.length).toBeGreaterThan(0); expect(new Set(s.slots.map((x) => x.ex)).size).toBe(s.slots.length); expect(s.minutes, `${goal} ${minutes} ${s.name}`).toBeLessThanOrEqual(minutes + 15); }
    }
  });
});

describe('the plan for a day', () => {
  it('has exactly one main thing every day, with or without a programme', () => {
    for (const programs of [[], [active()]]) for (let i = 0; i < 21; i++) {
      const day = addDays(MONDAY, i); const l = dayTasks(data({}, { programs }), day, addDays(MONDAY, 30));
      expect(l.filter((x) => x.main)).toHaveLength(1); expect(new Set(l.map((x) => x.id)).size).toBe(l.length); for (const x of l) { if (x.kind === 'routine') expect(routineById(x.ref!)).toBeTruthy(); if (x.ex) expect(exerciseById(x.ex)).toBeTruthy(); }
    }
  });
  it('puts the session on training days and easy movement on rest days', () => {
    const d = data({}, { programs: [active()] });
    expect(dayTasks(d, MONDAY, MONDAY).find((x) => x.main)!.kind).toBe('session'); expect(dayTasks(d, addDays(MONDAY, 1), MONDAY).find((x) => x.main)!.kind).toBe('routine');
    expect(dayTasks(d, addDays(MONDAY, 1), MONDAY).some((x) => x.kind === 'checkin' || x.kind === 'water')).toBe(false);
  });
  it('ticks itself from what was logged', () => {
    const p = active(); const s = p.sessions[0]!; const at = Date.parse('2026-06-01T10:00:00Z');
    const w = { id: 'w1', ...parseRecord('workouts', { name: s.name, day: MONDAY, startedAt: at, endedAt: at + 1000, exercises: [], programId: 'p1', sessionId: s.id }) };
    const d = data({}, { programs: [p], workouts: [w], checkins: [{ id: MONDAY, day: MONDAY, energy: 3, soreness: 1, stress: 1, sore: [] }], wellness: [{ id: 'a', day: MONDAY, at, kind: 'stretch', routine: 'full-body', sec: 300 }] });
    const l = dayTasks(d, MONDAY, MONDAY); expect(l.filter((x) => x.done).map((x) => x.id)).toEqual(['checkin', `session-${s.id}`, 'evening']); expect(l.find((x) => x.main)!.ref).toBe('w1');
  });
  it('never picks a routine that loads a joint someone is careful with', () => {
    for (const j of ['knee', 'lower-back', 'shoulder', 'hip', 'neck', 'wrist'] as const) for (let i = 0; i < 14; i++) { const d = data({ avoid: [j] }, { programs: [active({ avoid: [j] })] }); expect(routineById(restRoutine(d, addDays(MONDAY, i)))!.avoid ?? []).not.toContain(j); }
  });
  it('changes the follow-along session from day to day, within level and kit', () => {
    const d = data({ experience: 'beginner' }); const l = Array.from({ length: 6 }, (_, i) => followFor(d, addDays(MONDAY, i))); expect(new Set(l.map((x) => x.id)).size).toBeGreaterThan(3); expect(l.every((x) => x.level === 1 && !x.kit)).toBe(true);
  });
  it('turns warm-ups and cool-downs into timed parts', () => {
    const b = [...slotBeats(warmupFor(['squat', 'press']), 'warm'), ...slotBeats(cooldownFor(['quads', 'chest']), 'cool')]; expect(b.every((x) => x.sec >= 5 && x.sec <= 120)).toBe(true); expect(b[1]!.kind).toBe('warm');
  });
});

describe('goals to choose from', () => {
  it('suggests goals that can be measured and fit the schema, never about weight or looks', () => {
    for (const g of GOALS) for (const push of [undefined, 0, 6, 30]) {
      const l = goalIdeas({ ...defaultProfile(), goals: [g], able: push === undefined ? {} : { push, steady: push } }); expect(l.length).toBeGreaterThan(1);
      for (const x of l) { expect(() => COLLECTIONS.goals.parse(newGoal(x.goal, x.measure, x.title, goalPlan(x.goal, defaultProfile()), MONDAY, { weeks: x.weeks, why: 'For me' }))).not.toThrow(); expect(x.title).not.toMatch(/weigh|slim|fat|kilo(?!m)|lose|body/i); }
    }
  });
  it('leaves out push-ups for sore shoulders, and running for a gentle plan', () => {
    expect(goalIdeas({ ...defaultProfile(), goals: ['muscle'], avoid: ['shoulder'] }).some((x) => x.id === 'push')).toBe(false);
    expect(goalIdeas({ ...defaultProfile(), goals: ['endurance'], careful: true }).find((x) => x.id === 'distance')!.title).toMatch(/^Walk/);
  });
  it('measures the best single set', () => {
    const at = Date.parse('2026-06-03T10:00:00Z'); const set = (reps: number) => ({ id: `s${reps}`, kind: 'work', done: true, reps });
    const w = { id: 'w', ...parseRecord('workouts', { name: 'x', day: '2026-06-03', startedAt: at, endedAt: at + 1, exercises: [{ id: 'x', ex: 'push-up', name: 'Push-up', sets: [set(9), set(11)] }] }) };
    const d = data({}, { workouts: [w] }); expect(bestSet(d, 'push-up', 'reps')).toBe(11);
    const g = { id: 'g', ...newGoal('muscle', { type: 'best', ex: 'push-up', unit: 'reps', from: 6, to: 16 }, 'x', goalPlan('muscle', defaultProfile()), MONDAY) };
    expect(goalProgress(g, d, '2026-06-04', { weight: String, distance: String })).toMatchObject({ value: 11, share: 0.5 }); expect(startOfWeek(MONDAY)).toBe(MONDAY);
  });
});
