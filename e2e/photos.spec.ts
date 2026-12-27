import { expect, test } from '@playwright/test';
import { sample } from './helpers.ts';

test.use({ launchOptions: { args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream'] }, permissions: ['camera'] });
test('progress photos are taken, compared and kept hidden, and never leave the device', async ({ page }) => {
  await sample(page);
  const sent: string[] = []; page.on('request', (r) => { if (r.method() !== 'GET') sent.push(r.url()); });
  await page.goto('/progress/photos');
  const take = async () => { await page.getByRole('button', { name: 'Open the camera' }).click(); await page.getByRole('button', { name: '5 s' }).click(); await page.getByRole('button', { name: '10 s' }).click(); await expect.poll(() => page.locator('video').evaluate((v: HTMLVideoElement) => v.videoWidth)).toBeGreaterThan(0); await page.getByRole('button', { name: 'Take the photo' }).click(); await expect(page.getByRole('dialog', { name: /photo$/ })).toHaveCount(0); };
  await take();
  await take();
  await expect(page.getByRole('heading', { name: 'Then and now' })).toBeVisible();
  await page.getByLabel('Slide between the two photos').fill('20');
  await page.getByRole('radio', { name: 'Side by side' }).click();
  // The other poses have their own row.
  await page.getByRole('radio', { name: 'Back', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Then and now' })).toHaveCount(0);
  await page.reload();
  await expect(page.getByText('2 photos hidden')).toBeVisible();
  await expect(page.locator('img[alt*="photo"]')).toHaveCount(0);
  await page.getByRole('button', { name: 'Show my photos' }).click();
  await page.getByRole('button', { name: /Front photo/ }).first().click();
  await page.getByRole('button', { name: 'Delete' }).click();
  await page.getByRole('button', { name: 'Delete' }).last().click();
  await expect(page.getByRole('heading', { name: 'Then and now' })).toHaveCount(0);
  expect(sent).toEqual([]);
});
