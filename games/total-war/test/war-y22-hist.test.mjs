import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: y22, hist, ua', () => war('y22', 'hist', 'ua'));
