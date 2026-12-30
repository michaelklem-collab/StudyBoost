import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: j24, hist, ua', () => war('j24', 'hist', 'ua'));
