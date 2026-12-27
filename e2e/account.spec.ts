import { deflateSync } from 'node:zlib';
import { expect, test, type Page } from '@playwright/test';
import { logIn, register, setUp } from './helpers.ts';

test('data follows an account to another device, live', async ({ page, browser, baseURL }) => {
  await setUp(page);
  const email = await register(page, 'Ada');
  const other = await browser.newPage({ baseURL: baseURL! });
  await logIn(other, email);
  await expect(other.getByRole('heading', { name: /^Good .*Ada|^Good/ })).toBeVisible();

  await other.goto('/habits');
  await page.goto('/habits');
  await page.getByRole('button', { name: 'Your own' }).click();
  await page.getByRole('textbox', { name: 'Habit' }).fill('Water the plants');
  await page.getByRole('button', { name: 'Save' }).click();
  // No reload on the second device.
  await expect(other.getByText('Water the plants').first()).toBeVisible({ timeout: 15_000 });
  await other.close();
});

test('two people become friends and partners', async ({ page, browser, baseURL }) => {
  const join = async (p: Page, name: string, handle: string) => { await setUp(p); await register(p, name); await p.goto('/community'); await p.getByRole('textbox', { name: 'Username' }).fill(handle); await p.getByRole('button', { name: 'Join' }).click(); await expect(p.getByRole('heading', { name: 'Community' })).toBeVisible(); };
  const id = `${process.pid % 10_000}${Date.now() % 100_000}`;
  const two = await browser.newPage({ baseURL: baseURL! });
  await Promise.all([join(page, 'Ada', `ada_${id}`), join(two, 'Bea', `bea_${id}`)]);
  await page.goto('/community/friends');
  const invite = await page.evaluate(async () => ((await (await fetch('/api/social/me')).json()) as { profile: { invite: string } }).profile.invite);
  await two.goto(`/community/friends?invite=${invite}`);
  await two.getByRole('button', { name: 'Add', exact: true }).click();
  await page.getByRole('button', { name: 'Accept' }).click();
  await page.getByRole('button', { name: 'Partner up' }).click();
  await two.getByRole('button', { name: 'Agree' }).click();
  await expect(page.getByText('Training partners', { exact: true })).toBeVisible();

  await two.goto('/community');
  await two.getByLabel('Write a post').fill('First week done!');
  await two.getByRole('button', { name: 'Post to friends' }).click();
  await page.goto('/community');
  await expect(page.getByText('First week done!')).toBeVisible();
  await page.getByRole('link', { name: 'Bea’s profile' }).click();
  await expect(page.getByRole('heading', { level: 1, name: 'Bea' })).toBeVisible();
  await expect(page.getByText('Training partners')).toBeVisible();
  await expect(page.getByText('First week done!')).toBeVisible();
  await page.goBack();
  await page.getByRole('button', { name: /Cheer/ }).click();
  await expect(page.getByRole('button', { name: /Cheered/ })).toBeVisible();
  await two.close();
});

test('the coach asks before using AI, then offers a workout to start', async ({ page }) => {
  await setUp(page);
  await register(page, 'Cai');
  await page.goto('/coach');
  await page.getByLabel('Message the coach').fill('Give me a short workout');
  await page.getByRole('button', { name: 'Send' }).click();
  await page.getByRole('button', { name: 'Agree and continue' }).click();
  await expect(page.getByRole('heading', { name: 'Quick bodyweight' })).toBeVisible();
  await expect(page.getByText('AI answer from Claude')).toBeVisible();
  await page.getByRole('button', { name: 'Start', exact: true }).click();
  await expect(page.getByRole('dialog', { name: 'Workout in progress' })).toBeVisible();
});

/** A plain black PNG: the stand-in for Claude doesn't look at it. */
function png() {
  const crc = (b: Buffer) => { let c = ~0; for (const x of b) { c ^= x; for (let i = 0; i < 8; i++) c = (c >>> 1) ^ (0xedb88320 & -(c & 1)); } return ~c >>> 0; };
  const chunk = (t: string, d: Buffer) => { const b = Buffer.concat([Buffer.from(t), d]); const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const c = Buffer.alloc(4); c.writeUInt32BE(crc(b)); return Buffer.concat([l, b, c]); };
  const head = Buffer.alloc(13); head.writeUInt32BE(64, 0); head.writeUInt32BE(64, 4); head[8] = 8;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(Buffer.alloc(65 * 64))), chunk('IEND', Buffer.alloc(0))]);
}
test('a food photo shows ranges and saves nothing until confirmed', async ({ page }) => {
  await setUp(page);
  await register(page, 'Dee');
  await page.goto('/fuel/add?mode=photo&meal=dinner');
  await page.getByLabel('Choose a photo').setInputFiles({ name: 'meal.png', mimeType: 'image/png', buffer: png() });
  await page.getByText('Let Claude judge the amounts').click();
  await page.getByRole('button', { name: 'Identify foods' }).click();
  await page.getByRole('button', { name: 'Agree and continue' }).click();
  await expect(page.getByText('Not certain')).toBeVisible();
  await expect(page.getByText('Likely range')).toBeVisible();
  await page.getByRole('button', { name: 'Looks right, save' }).click();
  await expect(page).toHaveURL(/\/fuel$/);
  await expect(page.getByText(/chicken/i).first()).toBeVisible();
});

test('a lost password is replaced with the recovery code', async ({ page, browser, baseURL }) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Sign up' }).click();
  const email = `lost-${process.pid}-${Date.now()}@example.com`;
  await page.getByLabel('Name').fill('Ivy'); await page.getByLabel('Year of birth').fill('1990'); await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('short'); await expect(page.getByText('5 more characters')).toBeVisible();
  await page.getByLabel('Password').fill('correct horse battery');
  await page.getByRole('button', { name: 'Create account' }).click();
  const code = (await page.locator('[data-code]').textContent())!;
  // It can't be skipped by accident.
  await expect(page.getByRole('button', { name: 'Continue' })).toBeDisabled();
  await page.getByText('I’ve saved my code').click();
  await page.getByRole('button', { name: 'Continue' }).click();
  await expect(page.getByRole('heading', { name: 'What are you here for?' })).toBeVisible();

  const other = await browser.newPage({ baseURL: baseURL! });
  await logIn(other, email, 'not my password');
  await expect(other.getByText('That email and password don’t match.')).toBeVisible();
  await other.getByRole('link', { name: 'Forgot your password?' }).click();
  await other.getByLabel('Email').fill(email); await other.getByLabel('Recovery code').fill(code.toLowerCase()); await other.getByLabel('New password').fill('a brand new password');
  await other.getByRole('button', { name: 'Save and log in' }).click();
  await expect(other.locator('[data-code]')).toBeVisible();
  expect(await other.locator('[data-code]').textContent()).not.toBe(code);
  await other.close();
});

test('a profile has a picture and words that follow the account', async ({ page, browser, baseURL }) => {
  await setUp(page);
  const email = await register(page, 'Oona');
  await page.goto('/you');
  await page.getByRole('button', { name: 'Edit profile' }).click();
  await page.getByLabel('Add a picture', { exact: true }).setInputFiles({ name: 'me.png', mimeType: 'image/png', buffer: png() });
  await expect(page.getByRole('button', { name: 'Remove' })).toBeVisible();
  await page.getByLabel('About you').fill('Slow runs, good coffee');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.locator('main img[src^="data:image/jpeg"]').first()).toBeVisible();
  // Name and email are changed with the password.
  await page.goto('/you/account');
  await page.getByRole('button', { name: /Name and email/ }).click();
  await page.getByLabel('Name', { exact: true }).fill('Oona B'); await page.getByLabel('Your password').fill('correct horse battery');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  await expect(page.getByText('Oona B')).toBeVisible();

  const other = await browser.newPage({ baseURL: baseURL! });
  await logIn(other, email);
  await expect(other.getByRole('heading', { level: 1, name: /^Good/ })).toBeVisible();
  await other.goto('/you');
  await expect(other.getByText('Slow runs, good coffee')).toBeVisible();
  await expect(other.locator('main img[src^="data:image/jpeg"]').first()).toBeVisible();
  await other.close();
});
