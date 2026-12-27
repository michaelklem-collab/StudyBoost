import AxeBuilder from '@axe-core/playwright';
import { expect, test, type Page } from '@playwright/test';

const fits = (page: Page) => page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);

test('the front page is accessible and fits', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  await page.waitForTimeout(500);
  const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa']).analyze();
  expect(r.violations.map((v) => `${v.id}: ${v.nodes.slice(0, 4).map((n) => `${n.target.join(' ')} ${n.any[0]?.message ?? ''}`).join(' | ')}`)).toEqual([]);
  expect(await fits(page)).toBeLessThanOrEqual(0);
  expect(await page.evaluate(() => [...document.images].filter((i) => { i.loading = 'eager'; return i.complete && !i.naturalWidth; }).length)).toBe(0);
});

test('the front page shows how a suggestion changes', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByText('62.5 kg for 8')).toBeVisible();
  await page.getByRole('radio', { name: 'Hard' }).click();
  await expect(page.getByText('Last session felt too hard')).toBeVisible();
  await page.getByRole('button', { name: 'Make my plan' }).click();
  await expect(page.getByRole('heading', { name: 'What are you here for?' })).toBeVisible();
});

test('nothing on the site is for sale', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  await expect(page.getByText(/premium|pricing|subscribe|per month/i)).toHaveCount(0);
});

test('a visitor can try a session from the front page', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Try two minutes now' }).click();
  await expect(page.getByRole('timer')).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Bodyweight squat' })).toBeVisible();
  await page.getByRole('button', { name: 'Skip' }).click();
  await expect(page.getByText('Two-minute taster')).toBeVisible();
  await page.getByRole('button', { name: 'Stop' }).click();
  await page.getByRole('button', { name: /^Strong legs/ }).click();
  await expect(page.getByRole('heading', { name: 'March in place' })).toBeVisible();
  await page.getByRole('button', { name: 'Stop' }).click();
  await expect(page.getByRole('button', { name: 'Get started' })).toBeVisible();
});
