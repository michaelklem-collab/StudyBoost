import { expect, test } from '@playwright/test';
import { installed, setUp } from './helpers.ts';

test('a new person gets a plan, trains offline, and the workout survives a reload', async ({ page, context }) => {
  await setUp(page);
  await installed(page);
  await context.setOffline(true);

  await page.goto('/train');
  await page.getByRole('button', { name: 'Log sets' }).click();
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
    await page.getByRole('button', { name: 'Log sets' }).click();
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
  await setUp(page); const asked: string[] = []; await page.route('https://tile.openstreetmap.org/**', (r) => { asked.push(r.request().url()); return r.fulfill({ contentType: 'image/svg+xml', body: '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><rect width="256" height="256" fill="#eee"/></svg>' }); });
  await page.goto('/train/record');
  await expect(page.getByText('GPS is ready')).toBeVisible(); expect(asked).toEqual([]); await page.getByRole('button', { name: /Show streets/ }).click(); await expect.poll(() => asked.length).toBeGreaterThan(0);
  await page.getByRole('button', { name: 'Start', exact: true }).click();
  for (let i = 1; i <= 8; i++) { await context.setGeolocation({ latitude: 51.5 + i * 0.0002, longitude: -0.12, accuracy: 5 }); await page.waitForTimeout(1100); }
  await page.getByRole('button', { name: /pause/i }).click();
  await page.getByRole('button', { name: /finish|save/i }).first().click();
  await expect(page).toHaveURL(/\/train\/activity\//); await expect(page.getByRole('button', { name: 'Replay the route' })).toBeVisible();
  await page.getByRole('button', { name: 'Share', exact: true }).first().click(); await expect(page.getByRole('img', { name: /Picture to share/ })).toBeVisible();
});

test('explains what to do when location is blocked, and picks up when it comes back', async ({ page, context }) => {
  await context.clearPermissions(); await setUp(page); await page.goto('/train/record');
  await page.getByRole('button', { name: 'Turn on GPS' }).click(); await expect(page.getByText(/Location is blocked/)).toBeVisible();
  await context.grantPermissions(['geolocation']); await page.evaluate(() => document.dispatchEvent(new Event('visibilitychange'))); await expect(page.getByText('GPS is ready')).toBeVisible();
  await context.setGeolocation({ latitude: 51.5, longitude: -0.12, accuracy: 3000 }); await expect(page.getByText(/only shares roughly where you are/)).toBeVisible();
});

test('leads the first 5K run by voice, and keeps going in a pocket', async ({ page }) => {
  await page.addInitScript(() => { const said: string[] = ((window as unknown as { said: string[] }).said = []); speechSynthesis.speak = (u) => { said.push(u.text); }; });
  await setUp(page); await page.goto('/train/running'); await page.getByRole('link', { name: /Start week 1/ }).click(); await page.getByRole('button', { name: 'Start', exact: true }).click();
  await expect.poll(() => page.evaluate(() => (window as unknown as { said: string[] }).said.join(' '))).toContain('warm up for 5 minutes'); await expect(page.getByText('Next: run, 1:00')).toBeVisible();
  await page.getByRole('button', { name: 'Pocket' }).click(); const lock = page.getByRole('button', { name: 'Hold to unlock' }); await lock.click(); await expect(lock).toBeVisible();
  const b = (await lock.boundingBox())!; await page.mouse.move(b.x + 30, b.y + 20); await page.mouse.down(); await expect(lock).toBeHidden(); await page.mouse.up();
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

test('the camera counter opens its body tracker and talks to nobody else', async ({ page, baseURL }) => {
  const away: string[] = []; page.on('request', (r) => { if (/^https?:/.test(r.url()) && !r.url().startsWith(baseURL!)) away.push(r.url()); });
  await page.addInitScript(() => { navigator.mediaDevices.getUserMedia = async () => { const c = document.createElement('canvas'); c.width = 320; c.height = 480; const g = c.getContext('2d')!; setInterval(() => { g.fillStyle = `hsl(30 20% ${60 + Math.random()}%)`; g.fillRect(0, 0, 320, 480); }, 50); return c.captureStream(20); }; });
  await setUp(page); await page.goto('/train/exercise/push-up'); await page.getByRole('link', { name: /Count reps with the camera/ }).click(); await page.getByRole('button', { name: 'Start the camera' }).click();
  await expect(page.getByText('Step into the picture')).toBeVisible({ timeout: 40_000 }); for (let i = 0; i < 3; i++) await page.getByRole('button', { name: 'One more' }).click();
  await page.getByRole('button', { name: 'Done' }).click(); await page.getByRole('button', { name: 'Save workout' }).click(); await expect(page).toHaveURL(/\/train\/workout\//); expect(away).toEqual([]);
});
