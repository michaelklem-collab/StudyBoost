import { describe, expect, it } from 'vitest';
import { EXERCISES } from '../src/index.ts';
import { CLIPS, type ClipId } from '../src/motion/clips.ts';
import { figure } from '../src/motion/player.ts';
import { actOf, cues, faults, VARY } from '../src/motion/teach.ts';
import { BONES, rig } from '../src/motion/body.ts';
import type { Skeleton } from '../src/motion/skeleton.ts';

const ids = Object.keys(CLIPS) as ClipId[];
const joints = (k: Skeleton) => [k.hip, k.neck, k.head, ...k.wrist, ...k.elbow, ...k.knee, ...k.ankle];

describe('teaching', () => {
  it('has one short cue for every part of every movement', () => {
    for (const id of ids) {
      const c = cues(id); const moves = figure(id).track.moves.length;
      expect(c.length, id).toBe(moves);
      for (const x of c) { expect(x.text.length, `${id}: ${x.text}`).toBeLessThan(42); expect(x.text, id).not.toMatch(/[<>~|]/); }
    }
  });
  it('names the part that is happening', () => {
    const f = figure('squat-back'); const [down, up] = f.track.moves;
    expect(f.now((down!.from + down!.to) / 2)).toMatchObject({ move: 0, cue: { breath: 'in' } });
    expect(f.now((up!.from + up!.to) / 2)).toMatchObject({ move: 1, cue: { text: 'Drive up', breath: 'out' } });
    expect(f.now(down!.to + 0.01).move).toBe(1);
  });
  it('draws the way to go for the part that moves most', () => {
    const line = figure('squat-back').paths(0, 0)[0]!; expect(line[0]![1]).toBeGreaterThan(line.at(-1)![1] + 0.3);
    const press = figure('overhead-press').paths(0, 0); expect(press).toHaveLength(2); expect(press[0]!.at(-1)![1]).toBeGreaterThan(press[0]![0]![1]);
    expect(figure('plank').paths(0, 0)).toEqual([]);
  });
  it('gives every written step something to act out', () => {
    for (const e of EXERCISES) { const n = cues(e.clip).length; e.steps.forEach((_, i) => { const a = actOf(e.clip, i, n); if (typeof a === 'number') expect(a, `${e.id} ${i}`).toBeLessThan(n); }); }
  });
  it('acts out mistakes that differ from the right way and stay on the floor', () => {
    let n = 0;
    for (const id of ids) for (const x of faults(id)) {
      const good = figure(id), bad = figure(id, undefined, { fault: x.id }); let far = 0; n++;
      expect(bad.track.duration).toBeCloseTo(good.track.duration, 5); expect(bad.view(good.camera)).toEqual(good.view(good.camera));
      for (let i = 0; i < 24; i++) { const t = (good.track.duration * i) / 24; const a = joints(good.track.pose(t).k), b = joints(bad.track.pose(t).k); b.forEach((p, j) => { expect(Number.isFinite(p[0] + p[1] + p[2]), `${id} ${x.id}`).toBe(true); expect(p[1], `${id} ${x.id}`).toBeGreaterThan(-0.02); far = Math.max(far, Math.hypot(p[0] - a[j]![0], p[1] - a[j]![1], p[2] - a[j]![2])); }); }
      expect(far, `${id} ${x.id}`).toBeGreaterThan(0.04);
    }
    expect(n).toBeGreaterThan(80);
  });
  it('poses the smooth body for every exercise without a broken bone', () => {
    const known = new Set(EXERCISES.map((e) => e.id)); for (const id of Object.keys(VARY)) expect(known.has(id), id).toBe(true);
    for (const e of EXERCISES) {
      const f = figure(e.clip, e.equip, { ex: e.id });
      for (let i = 0; i < 8; i++) { const { k, side } = f.track.pose((f.track.duration * i) / 8); const { bones } = rig(k, f.equipOn(side), f.track.clip.under); expect(bones.length).toBe(BONES * 12); expect(bones.every(Number.isFinite), e.id).toBe(true); expect(Math.min(...joints(k).map((p) => p[1])), e.id).toBeGreaterThan(-0.03); }
    }
  });
});
