import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { CAM_MOVES, camMoveFor, Counter, EXERCISES, type Seen } from '../src/index.ts';

/** Body points the camera model found in film of the app's own figure doing each exercise: twelve joints, each with its place in the picture, how clearly it was seen, and its place in the room. */
const JOINTS = [11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28];
const film = JSON.parse(readFileSync(new URL('./film.json', import.meta.url), 'utf8')) as Record<string, [number, number[] | null][]>;
const seen = (l: number[] | null): Seen | null => { if (!l) return null; const flat = Array.from({ length: 33 }, () => ({ x: 0, y: 0, z: 0, v: 0 })); const solid = flat.map((p) => ({ ...p })); JOINTS.forEach((j, i) => { const [x, y, v, a, b, c] = l.slice(i * 6, i * 6 + 6).map((n) => n / 1000) as [number, number, number, number, number, number]; flat[j] = { x, y, z: 0, v }; solid[j] = { x: a, y: b, z: c, v }; }); return { flat, solid }; };
const watch = (id: string, times = 1, change: (s: Seen) => Seen | null = (s) => s) => { const c = new Counter(camMoveFor(id)!); const said: string[] = []; const helped = new Set<string>(); const l = film[id]!; const len = l.at(-1)![0] + 100; for (let k = 0; k < times; k++) for (const [t, p] of l) { const s = seen(p); const o = c.see(s && change(s), (t + k * len) / 1000); if (o.say) said.push(o.say); if (o.help) helped.add(o.help); } return { c, said, helped }; };

describe('counting with the camera', () => {
  it('only offers exercises that exist', () => { for (const m of CAM_MOVES) for (const e of m.ex) expect(EXERCISES.some((x) => x.id === e), e).toBe(true); });
  it.each([['bodyweight-squat', 2], ['push-up', 2], ['dumbbell-curl', 2], ['dumbbell-shoulder-press', 2], ['dumbbell-lateral-raise', 2], ['glute-bridge', 2], ['reverse-lunge', 2], ['jumping-jack', 9]])('counts %s', (id, n) => { const { c, said } = watch(id); expect(said[0]).toBe('Go'); expect(c.n).toBe(n); });
  it('counts aloud, in order, without skipping', () => { const { said } = watch('bodyweight-squat', 3); expect(said.map((x) => x.split('.')[0])).toEqual(['Go', ...Array.from({ length: said.length - 1 }, (_, i) => String(i + 1))]); expect(said.length).toBeGreaterThan(7); });
  it('times a hold, and stops when the person gets up', () => {
    const { c, said } = watch('plank', 3); expect(c.n).toBeGreaterThan(18); expect(said).toContain('10 seconds'); const was = c.n;
    film['bodyweight-squat']!.forEach(([t, p]) => c.see(seen(p), 30 + t / 1000)); expect(c.n - was).toBeLessThanOrEqual(2);
  });
  it('asks for a deeper rep rather than counting half of one', () => {
    // The same squat, with the knees only going part of the way.
    const top = seen(film['bodyweight-squat']![17]![1])!; const { c, said } = watch('bodyweight-squat', 2, (s) => { const mix = (k: 'flat' | 'solid') => s[k].map((p, i) => ({ x: top[k][i]!.x + (p.x - top[k][i]!.x) * 0.5, y: top[k][i]!.y + (p.y - top[k][i]!.y) * 0.5, z: top[k][i]!.z + (p.z - top[k][i]!.z) * 0.5, v: p.v })); return { flat: mix('flat'), solid: mix('solid') }; });
    expect(c.n).toBeLessThan(2); expect(said.some((x) => x.includes('a little lower'))).toBe(true);
  });
  it('says what is wrong when it can’t see enough', () => { const { c, helped } = watch('bodyweight-squat', 1, (s) => ({ ...s, flat: s.flat.map((p, i) => (i > 24 ? { ...p, v: 0.1 } : p)) })); expect(c.n).toBe(0); expect([...helped].join()).toContain('Step back'); expect(new Counter(CAM_MOVES[0]!).see(null, 0).n).toBe(0); });
  it('tells someone lying down to stand up, and the other way round', () => { const c = new Counter(camMoveFor('push-up')!); let help = ''; for (const [t, p] of film['bodyweight-squat']!) help = c.see(seen(p), t / 1000).help ?? help; expect(help).toBe('Get into position, arms straight'); expect(c.n).toBe(0); });
});
