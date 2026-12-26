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
