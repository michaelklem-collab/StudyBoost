import test from 'node:test';
import { wars } from './helpers.mjs';

test('whole wars from the j24 start stay sound', () => wars('j24'));
