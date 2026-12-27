import { settings } from '../lib/store.ts';
import type { Look } from './solid.ts';

export const SKIN = ['#efc7ab', '#dba583', '#bd8763', '#96633f', '#6d4429', '#4a2d1c'] as const;
export const HAIR = ['#14100e', '#2b201a', '#5d3b22', '#a87b42', '#7d3a1d', '#a7a29b'] as const;
/** The people who take turns when nobody has been chosen: build, skin, hair. */
const CAST: readonly (readonly [number, number, number])[] = [[0, 2, 1], [1, 4, 0], [0, 0, 3], [1, 1, 2], [0, 5, 0], [1, 3, 0], [1, 0, 4], [0, 3, 0]];
const hash = (s: string) => { let h = 7; for (const c of s) h = (h * 31 + c.charCodeAt(0)) >>> 0; return h; };
export function lookFor(id: string, f = settings().figure): Look {
  const [build, skin, hair] = f.who === 'mix' ? CAST[hash(id) % CAST.length]! : [f.who === 'b' ? 1 : 0, f.skin, f.hair];
  return { build, skin: SKIN[skin]!, hair: HAIR[hair]!, bun: build === 1 };
}
