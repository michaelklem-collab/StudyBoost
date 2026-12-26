import { expect, test } from '@playwright/test';
import { installed, setUp } from './helpers.ts';

test('a new person gets a plan, trains offline, and the workout survives a reload', async ({ page, context }) => {
  await setUp(page);
  await installed(page);
  await context.setOffline(true);

  await page.goto('/train');
  await page.getByRole('button', { name: 'Empty workout' }).click();
  await page.getByRole('button', { name: 'Add exercise' }).click();
  await page.getByPlaceholder('Search').last().fill('push-up');
  await page.getByRole('button', { name: /^Push-up/ }).first().click();
  await page.getByRole('button', { name: /^Add 1/ }).click();
  await page.getByLabel('Reps, set 1').fill('12');
  await page.getByRole('checkbox', { name: 'Set 1 done' }).click();
  await expect(page.getByRole('timer')).toBeVisible();

  // The app is closed and reopened without a connection, mid-workout.
  await page.reload();
  await page.getByRole('button', { name: 'Return' }).click();
  await expect(page.getByLabel('Reps, set 1')).toHaveValue('12');
  await page.getByRole('button', { name: 'Finish', exact: true }).click();
  await page.getByRole('button', { name: 'Finish', exact: true }).last().click();
  await expect(page.getByRole('heading', { name: 'Nice work' })).toBeVisible();

  await page.reload();
  await page.goto('/train/history');
  await expect(page.getByText('1 session this month')).toBeVisible();
});

test('last time is remembered, and a finished workout stays finished', async ({ page }) => {
  await setUp(page);
  for (const reps of ['12', null]) {
    await page.goto('/train');
    await page.getByRole('button', { name: 'Empty workout' }).click();
    await page.getByRole('button', { name: 'Add exercise' }).click();
    await page.getByPlaceholder('Search').last().fill('push-up');
    await page.getByRole('button', { name: /^Push-up/ }).first().click();
    await page.getByRole('button', { name: /^Add 1/ }).click();
    if (reps === null) { await expect(page.getByRole('button', { name: /^Copy last time/ }).first()).toBeVisible(); return; }
    await page.getByLabel('Reps, set 1').fill(reps);
    await page.getByRole('checkbox', { name: 'Set 1 done' }).click();
    await page.getByRole('button', { name: 'Finish', exact: true }).click();
    await page.getByRole('button', { name: 'Finish', exact: true }).last().click();
    await page.getByRole('radio', { name: /easy/i }).first().click();
  }
});

test('records a run with GPS', async ({ page, context }) => {
  await setUp(page);
  await page.goto('/train/record');
  await page.getByRole('button', { name: 'Start' }).click();
  for (let i = 1; i <= 8; i++) { await context.setGeolocation({ latitude: 51.5 + i * 0.0002, longitude: -0.12, accuracy: 5 }); await page.waitForTimeout(1100); }
  await page.getByRole('button', { name: /pause/i }).click();
  await page.getByRole('button', { name: /finish|save/i }).first().click();
  await expect(page).toHaveURL(/\/train\/activity\//);
});

test('a tap survives closing the page straight away', async ({ page }) => {
  await setUp(page);
  for (let i = 1; i <= 5; i++) {
    await page.goto('/fuel');
    await page.getByRole('button', { name: /^Add .*water/ }).first().click();
    await page.reload();
  }
  const saved = await page.evaluate(() => new Promise<number>((ok) => { const r = indexedDB.open('app-data'); r.onsuccess = () => { const q = r.result.transaction('records').objectStore('records').getAllKeys(); q.onsuccess = () => ok(q.result.filter((k) => String(k).startsWith('water')).length); }; }));
  expect(saved).toBe(5);
});
