import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: j24, random, ru', () => war('j24', 'random', 'ru'));
