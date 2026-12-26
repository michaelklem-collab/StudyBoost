import AxeBuilder from '@axe-core/playwright';
import { expect, test, type Page } from '@playwright/test';
import { next } from './helpers.ts';

const fits = (page: Page) => page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
const shopUrl = (baseURL: string | undefined) => { const u = new URL(baseURL!); u.port = String(Number(u.port) + 3); return u.origin; };

test('the front page is accessible and fits', async ({ page, baseURL }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  // With payments on, so the prices are checked too.
  await page.goto(shopUrl(baseURL));
  await expect(page.getByRole('button', { name: 'Get Premium' })).toBeVisible();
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
  await page.getByRole('button', { name: 'Start free' }).click();
  await expect(page.getByRole('heading', { name: 'What are you here for?' })).toBeVisible();
});

test('nothing is sold where payments are off', async ({ page }) => {
  await page.goto('/pricing');
  await expect(page.getByRole('heading', { name: 'Free to use.' })).toBeInViewport();
  await expect(page.getByText('Not on sale yet.')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Get Premium' })).toHaveCount(0);
});

test('a visitor picks a plan, makes an account, pays, and gets Premium', async ({ page, baseURL }) => {
  const shop = shopUrl(baseURL);
  await page.goto(`${shop}/pricing`);
  await expect(page.getByText('$59.99')).toBeVisible();
  await page.getByRole('radio', { name: 'Monthly' }).click();
  await expect(page.getByText('$7.99')).toBeVisible();
  await page.getByRole('button', { name: 'Get Premium' }).click();
  await page.getByLabel('Name').fill('Eve');
  await page.getByLabel('Year of birth').fill('1990');
  await page.getByLabel('Email').fill(`eve-${process.pid}-${Date.now()}@example.com`);
  await page.getByLabel('Password').fill('correct horse battery');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page.getByRole('heading', { name: 'Stand-in checkout' })).toBeVisible();
  // Changing their mind brings them back to the plans, not round in a circle.
  await page.getByRole('link', { name: 'Back' }).click();
  await expect(page.getByText('$59.99')).toBeVisible();
  await page.getByRole('radio', { name: 'Monthly' }).click();
  await page.getByRole('button', { name: 'Get Premium' }).click();
  await page.getByRole('button', { name: 'Pay' }).click();
  await expect(page.getByRole('heading', { name: 'You have Premium' })).toBeVisible();
  await expect(page.getByText('Renews on')).toBeVisible();
  await expect(page.getByText('0 of 150')).toBeVisible();
  await page.getByRole('link', { name: 'Set up your plan' }).click();
  await page.getByText('Build muscle', { exact: true }).click();
  await next(page);
  await expect(page.getByRole('heading', { name: 'A little about you' })).toBeVisible();
});
