import { writeFileSync } from 'node:fs';
import { chromium, expect, test } from '@playwright/test';
import { setUp } from './helpers.ts';

/** Draws an EAN-13 barcode as one frame of raw video for Chrome's pretend camera. */
function barcodeVideo(code: string, file: string) {
  const L = ['0001101', '0011001', '0010011', '0111101', '0100011', '0110001', '0101111', '0111011', '0110111', '0001011'];
  const flip = (s: string) => [...s].map((c) => (c === '1' ? '0' : '1')).join(''); const R = L.map(flip); const G = R.map((s) => [...s].reverse().join(''));
  const P = ['LLLLLL', 'LLGLGG', 'LLGGLG', 'LLGGGL', 'LGLLGG', 'LGGLLG', 'LGGGLL', 'LGLGLG', 'LGLGGL', 'LGGLGL'][Number(code[0])]!;
  const bits = `101${Array.from(code.slice(1, 7), (d, i) => (P[i] === 'L' ? L : G)[Number(d)]).join('')}01010${Array.from(code.slice(7), (d) => R[Number(d)]).join('')}101`;
  const w = 640; const h = 480; const y = Buffer.alloc(w * h, 235); const x0 = Math.floor((w - bits.length * 4) / 2);
  for (let r = 150; r < 330; r++) [...bits].forEach((b, i) => { if (b === '1') y.fill(16, r * w + x0 + i * 4, r * w + x0 + i * 4 + 4); });
  const frame = Buffer.concat([Buffer.from('FRAME\n'), y, Buffer.alloc((w * h) / 2, 128)]);
  writeFileSync(file, Buffer.concat([Buffer.from(`YUV4MPEG2 W${w} H${h} F10:1 Ip A1:1 C420jpeg\n`), ...Array.from({ length: 5 }, () => frame)]));
}

test('scans a barcode with the camera and logs it', async ({ baseURL }, info) => {
  const video = info.outputPath('barcode.y4m');
  barcodeVideo('3017620422003', video);
  const browser = await chromium.launch({ args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream', `--use-file-for-fake-video-capture=${video}`] });
  const page = await browser.newPage({ baseURL: baseURL!, viewport: { width: 412, height: 840 }, permissions: ['camera'] });
  await setUp(page);
  await page.goto('/fuel/add?mode=barcode&meal=breakfast');
  await expect(page.getByRole('heading', { name: 'Hazelnut spread' })).toBeVisible({ timeout: 20_000 });
  await page.getByRole('button', { name: 'Add to breakfast' }).click();
  await page.goto('/fuel');
  await expect(page.getByText('Hazelnut spread')).toBeVisible();
  await browser.close();
});

test('finds a food in the built-in table and logs a portion', async ({ page }) => {
  await setUp(page);
  await page.goto('/fuel/add?meal=lunch');
  await page.getByPlaceholder('Search foods').fill('banana');
  await page.getByRole('button', { name: /^Banana/ }).first().click();
  await page.getByRole('button', { name: 'Add to lunch' }).click();
  await page.goto('/fuel');
  await expect(page.getByText(/^Banana/).first()).toBeVisible();
});

test('plans a week of meals and turns it into a grocery list', async ({ page }) => {
  await setUp(page);
  await page.goto('/fuel/plan');
  await page.getByRole('button', { name: 'Make a plan' }).click();
  await page.getByRole('button', { name: /grocer|shop/i }).first().click();
  await page.goto('/fuel/groceries');
  await expect(page.getByRole('checkbox').first()).toBeVisible();
});

test('a food photo is recognised on the device, checked and kept in the diary', async ({ page }) => {
  await setUp(page);
  const sent: string[] = []; page.on('request', (r) => { if (r.method() !== 'GET') sent.push(r.url()); });
  await page.goto('/fuel');
  await page.getByRole('link', { name: 'Take a picture of your food' }).click();
  // A made-up pattern stands in for a plate. The app may be unsure of it, and then it has to ask.
  const picture = await page.evaluate(() => { const c = document.createElement('canvas'); c.width = c.height = 192; const g = c.getContext('2d')!; const d = g.createImageData(192, 192); for (let y = 0, i = 0; y < 192; y++) for (let x = 0; x < 192; x++) { d.data[i++] = (x * 7 + y * 3) % 256; d.data[i++] = (x * y) % 256; d.data[i++] = (y * 5) % 256; d.data[i++] = 255; } g.putImageData(d, 0, 0); return c.toDataURL('image/png').split(',')[1]!; });
  await page.getByLabel('Choose a photo').setInputFiles({ name: 'plate.png', mimeType: 'image/png', buffer: Buffer.from(picture, 'base64') });
  await expect(page.getByText(/Is it one of these|Couldn’t tell what that is|Counted as|Values from|No values for this dish/).first()).toBeVisible({ timeout: 20_000 });
  await page.getByRole('button', { name: /Something else|Pick the food yourself|Add another food/ }).first().click();
  await page.getByRole('dialog').getByRole('searchbox').fill('lasagna');
  await page.getByRole('dialog').getByRole('button', { name: /Lasagna with meat/ }).first().click();
  await expect(page.getByText('Values from Lasagna with meat')).toBeVisible();
  await page.getByRole('radio', { name: 'Large' }).last().click();
  await page.getByRole('button', { name: 'Looks right, save' }).click();
  await expect(page).toHaveURL(/\/fuel$/);
  await expect(page.getByText('Lasagna with meat').first()).toBeVisible();
  const photo = page.getByRole('img', { name: / photo$/ });
  await expect(photo).toBeVisible();
  await page.reload();
  await photo.click();
  await page.getByRole('button', { name: 'Delete this photo' }).click();
  await expect(photo).toHaveCount(0);
  expect(sent).toEqual([]);
});
