import { describe, expect, it } from 'vitest';
import { EXERCISES, canDo, exerciseById, findExercises, needsLabel, substitutes } from '../src/exercises/index.ts';
import { EQUIPMENT, EQUIPMENT_PRESETS, type Equipment } from '../src/model/enums.ts';
import { CLIPS, type ClipId } from '../src/motion/clips.ts';
import { figure } from '../src/motion/player.ts';

describe('exercise library', () => {
  it('has at least 300 exercises with unique ids and names', () => {
    expect(EXERCISES.length).toBeGreaterThanOrEqual(300);
    expect(new Set(EXERCISES.map((e) => e.id)).size).toBe(EXERCISES.length);
    expect(new Set(EXERCISES.map((e) => e.name)).size).toBe(EXERCISES.length);
  });

  it('gives every exercise complete coaching content', () => {
    for (const e of EXERCISES) {
      expect(e.steps.length, e.id).toBeGreaterThanOrEqual(3);
      expect(e.mistakes.length, e.id).toBeGreaterThanOrEqual(2);
      expect(e.tips.length, e.id).toBeGreaterThanOrEqual(1);
      expect(e.easier.length, e.id).toBeGreaterThan(10);
      expect(e.primary.length, e.id).toBeGreaterThan(0);
      expect(e.safer.length, e.id).toBeGreaterThan(0);
      expect(e.goals.length, e.id).toBeGreaterThan(0);
    }
  });

  it('only points to alternatives that exist and are not harder', () => {
    for (const e of EXERCISES) for (const id of e.safer) {
      const s = exerciseById(id);
      expect(s, `${e.id} → ${id}`).toBeDefined();
      expect(s!.level, `${e.id} → ${id}`).toBeLessThanOrEqual(e.level);
    }
  });

  it('uses every animation and only animations that exist', () => {
    const used = new Set(EXERCISES.map((e) => e.clip));
    for (const id of used) expect(CLIPS).toHaveProperty(id);
    expect(Object.keys(CLIPS).filter((c) => !used.has(c as ClipId))).toEqual([]);
  });

  it('can train the main patterns with no equipment at all', () => {
    const none = new Set<Equipment>();
    for (const p of ['squat', 'lunge', 'hinge', 'bridge', 'press', 'overhead-press', 'core-stability', 'conditioning', 'cardio', 'mobility', 'stretch'] as const) {
      expect(EXERCISES.some((e) => e.pattern === p && canDo(e.needs, none)), p).toBe(true);
    }
  });

  it('makes every listed exercise possible with a full gym', () => {
    const all = new Set<Equipment>([...EQUIPMENT]);
    expect(EXERCISES.every((e) => canDo(e.needs, all))).toBe(true);
  });
});

describe('search', () => {
  const names = (text: string) => findExercises(EXERCISES, { text }).map((e) => e.id);
  it('puts the obvious match first', () => {
    expect(names('bench press')[0]).toBe('bench-press');
    expect(names('deadlift')[0]).toBe('deadlift');
    expect(names('squat')[0]).toMatch(/squat/);
    expect(names('push up')[0]).toBe('push-up');
  });
  it('matches aliases and plurals', () => {
    expect(names('rdl')).toContain('romanian-deadlift');
    expect(names('military press')).toContain('overhead-press');
    expect(names('lunges')).toContain('reverse-lunge');
  });
  it('combines filters', () => {
    const r = findExercises(EXERCISES, { groups: ['chest'], have: new Set<Equipment>(['dumbbell']), levels: [1] });
    expect(r.length).toBeGreaterThan(3);
    for (const e of r) {
      expect(e.level).toBe(1);
      expect(e.primary).toContain('chest');
      expect(canDo(e.needs, new Set<Equipment>(['dumbbell']))).toBe(true);
    }
  });
});

describe('substitutions', () => {
  it('respects available equipment and protected joints', () => {
    const home = new Set(EQUIPMENT_PRESETS.find((p) => p.id === 'home')!.items);
    for (const id of ['bench-press', 'lat-pulldown', 'back-squat', 'leg-press', 'deadlift', 'overhead-press', 'seated-cable-row', 'leg-extension', 'lying-leg-curl', 'triceps-pushdown']) {
      const subs = substitutes(exerciseById(id)!, EXERCISES, { have: home });
      expect(subs.length, id).toBeGreaterThan(0);
      for (const s of subs) expect(canDo(s.exercise.needs, home)).toBe(true);
    }
    for (const s of substitutes(exerciseById('back-squat')!, EXERCISES, { avoid: ['lower-back'] })) expect(s.exercise.stress).not.toContain('lower-back');
  });
  it('prefers the same movement pattern', () => {
    expect(substitutes(exerciseById('bench-press')!, EXERCISES)[0]!.exercise.pattern).toBe('press');
  });
});

describe('needsLabel', () => {
  it('reads naturally', () => {
    expect(needsLabel([])).toBe('No equipment');
    expect(needsLabel([['dumbbell', 'kettlebell']])).toBe('Dumbbells or kettlebell');
    expect(needsLabel(['barbell', 'bench', 'rack'])).toBe('Barbell, bench, squat rack');
  });
});

describe('demonstrations', () => {
  it('draws finite shapes for the whole movement of every clip', () => {
    for (const id of Object.keys(CLIPS) as ClipId[]) {
      const f = figure(id);
      expect(f.track.duration, id).toBeGreaterThan(0.3);
      const v = f.view(f.camera);
      expect(v.size, id).toBeGreaterThan(1);
      expect(v.size, id).toBeLessThan(4);
      for (let i = 0; i <= 8; i++) {
        const shapes = f.shapes((f.track.duration * i) / 8, f.camera);
        expect(shapes.length, id).toBeGreaterThan(30);
        for (const s of shapes) expect(s.d, id).not.toMatch(/NaN|Infinity|undefined/);
      }
    }
  });
  it('keeps feet out of the floor', () => {
    for (const id of Object.keys(CLIPS) as ClipId[]) {
      const f = figure(id);
      for (let i = 0; i <= 12; i++) {
        const { k } = f.track.pose((f.track.duration * i) / 12);
        for (const p of [...k.toe, ...k.heel, ...k.wrist, ...k.knee, k.head]) expect(p[1], `${id} @${i}`).toBeGreaterThan(-0.08);
      }
    }
  });
});
