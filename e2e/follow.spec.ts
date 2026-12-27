import { expect, test } from '@playwright/test';
import { sample, setUp } from './helpers.ts';

test('a follow-along session runs by itself and lands in the log', async ({ page }) => {
  await setUp(page);
  await page.clock.install();
  await page.goto('/train/follow');
  await page.getByRole('link', { name: /^Desk break/ }).click();
  await page.getByRole('button', { name: 'Start' }).click();
  await expect(page.getByRole('heading', { name: 'March in place' })).toBeVisible();
  await page.clock.fastForward(31_000);
  await expect(page.getByText('Rest. Up next')).toBeVisible();
  // One-sided moves change over half way.
  await page.clock.fastForward(13_000);
  await expect(page.getByText(/^Right side/)).toBeVisible();
  await page.clock.fastForward(16_000);
  await expect(page.getByText(/^Left side/)).toBeVisible();
  // Pausing stops the clock.
  await page.getByRole('button', { name: 'Pause' }).click();
  const left = await page.getByRole('timer').textContent();
  await page.clock.fastForward(20_000);
  await expect(page.getByRole('timer')).toHaveText(left!);
  await page.getByRole('button', { name: 'Carry on' }).click();
  await page.clock.fastForward(300_000);
  await expect(page.getByRole('heading', { name: 'Nice work' })).toBeVisible();
  await expect(page.getByText('Wall slide').first()).toBeVisible();
});

test('someone makes their own session, stops early and keeps what they did', async ({ page }) => {
  await sample(page);
  await page.clock.install();
  await page.goto('/train/follow/edit/new');
  await page.getByLabel('Name').fill('My ten');
  await page.getByRole('button', { name: 'Add moves' }).click();
  await page.getByPlaceholder('Search').last().fill('plank');
  await page.getByRole('button', { name: /^Plank/ }).first().click();
  await page.getByRole('button', { name: /^Add 1/ }).click();
  await page.getByRole('switch', { name: 'Start with a warm-up' }).click();
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'My ten' })).toBeVisible();
  await page.getByRole('button', { name: 'Start' }).click();
  await page.clock.fastForward(13_000);
  await expect(page.getByText('Round 1 of 3')).toBeVisible();
  await page.clock.fastForward(15_000);
  await page.getByRole('button', { name: 'Stop' }).click();
  await page.getByRole('button', { name: 'Save and stop' }).click();
  await expect(page.getByRole('heading', { name: 'Nice work' })).toBeVisible();
  await page.goto('/train/follow');
  await expect(page.getByRole('link', { name: /^My ten/ })).toBeVisible();
});

test('the interval timer counts rounds and can go in the log', async ({ page }) => {
  await sample(page);
  await page.clock.install();
  await page.goto('/train/timer');
  await page.getByRole('button', { name: /^Tabata/ }).click();
  await expect(page.getByText('3:50')).toBeVisible();
  await page.getByRole('button', { name: 'Start' }).click();
  await page.clock.fastForward(9_000);
  await expect(page.getByText('Round 1 of 8')).toBeVisible();
  await page.clock.fastForward(240_000);
  await page.getByRole('button', { name: 'Add it' }).click();
  await expect(page.getByText('Added to your log')).toBeVisible();
});

test('a stretching routine uses the same player', async ({ page }) => {
  await sample(page);
  await page.clock.install();
  await page.goto('/recover/routine/full-body');
  await page.getByRole('button', { name: /^Start/ }).click();
  await expect(page.getByRole('timer')).toBeVisible();
  await page.clock.fastForward(3_600_000);
  await expect(page.getByText(/logged$/)).toBeVisible();
});
