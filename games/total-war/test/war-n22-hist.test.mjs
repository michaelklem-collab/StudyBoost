import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: n22, hist, ru', () => war('n22', 'hist', 'ru'));
