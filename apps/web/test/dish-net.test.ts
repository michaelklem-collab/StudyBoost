import { readFileSync } from 'node:fs';
import { expect, it } from 'vitest';
import { openNet, SIDE } from '../src/lib/dish-net.ts';

it('gives the same answer as the original model', () => {
  const f = readFileSync(new URL('../public/data/dishes.bin', import.meta.url)); const net = openNet(f.buffer.slice(f.byteOffset, f.byteOffset + f.byteLength) as ArrayBuffer);
  const rgb = new Uint8Array(SIDE * SIDE * 3); for (let y = 0, i = 0; y < SIDE; y++) for (let x = 0; x < SIDE; x++) { rgb[i++] = (x * 7 + y * 3) % 256; rgb[i++] = (x * y) % 256; rgb[i++] = (y * 5) % 256; }
  const p = net.run(rgb); const top = [...p.keys()].sort((a, b) => p[b]! - p[a]!);
  // Reference numbers from running the original with its own library on the same picture.
  expect(net.names[top[0]!]).toBe('Sorbetes'); expect(Math.abs(p[top[0]!]! - 0.21)).toBeLessThan(0.12);
  expect(net.names).toHaveLength(p.length); expect(p.reduce((a, b) => a + b, 0)).toBeCloseTo(1, 1);
}, 20_000);
