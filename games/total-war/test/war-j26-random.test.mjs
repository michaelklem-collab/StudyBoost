import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: j26, random, ua', () => war('j26', 'random', 'ua'));
