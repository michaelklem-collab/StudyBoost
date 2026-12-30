import test from 'node:test';
import { wars } from './helpers.mjs';

test('whole wars from the n22 start stay sound', () => wars('n22'));
