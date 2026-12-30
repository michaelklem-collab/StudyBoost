import test from 'node:test';
import { wars } from './helpers.mjs';

test('whole wars from the y22 start stay sound', () => wars('y22'));
