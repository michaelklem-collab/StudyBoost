import { expect, type Page } from '@playwright/test';

/** Goes through setup the way a new person would, choosing no equipment and three days. */
export async function setUp(page: Page) {
  await page.goto('/');
  await page.getByRole('button', { name: 'Get started' }).click();
  await page.getByText('Build muscle', { exact: true }).click();
  await next(page);
  await page.getByLabel('Year of birth').fill('1990');
  await next(page);
  await next(page);
  await next(page);
  await page.getByText('No equipment', { exact: true }).click();
  for (let i = 0; i < 6; i++) await next(page);
  await page.getByRole('button', { name: 'Start this plan' }).click();
  await expect(page.getByRole('heading', { name: /^Good (morning|afternoon|evening)/ })).toBeVisible();
}
export const next = (page: Page) => page.getByRole('button', { name: 'Continue' }).click();
export async function sample(page: Page) {
  await page.goto('/');
  await page.getByRole('button', { name: 'Explore with sample data' }).click();
  await expect(page.getByText('made-up sample data')).toBeVisible();
}
let n = 0;
export async function register(page: Page, name: string) {
  const email = `${name.toLowerCase()}-${process.pid}-${++n}-${Date.now()}@example.com`;
  await page.goto('/you/account');
  await page.getByLabel('Name').fill(name);
  await page.getByLabel('Year of birth').fill('1990');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('correct horse battery');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page.getByText('Account made')).toBeVisible();
  return email;
}
/** Waits until the service worker controls the page and every file is stored. */
export async function installed(page: Page) {
  await page.evaluate(async () => { await navigator.serviceWorker.ready; });
  await page.reload();
  await page.waitForFunction(() => !!navigator.serviceWorker.controller);
}
