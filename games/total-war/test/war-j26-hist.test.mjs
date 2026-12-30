import test from 'node:test';
import { war } from './helpers.mjs';

test('a whole war stays sound: j26, hist, ru', () => war('j26', 'hist', 'ru'));
