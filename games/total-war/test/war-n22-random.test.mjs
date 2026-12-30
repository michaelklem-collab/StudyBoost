import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: n22, random, ua', () => war('n22', 'random', 'ua'));
