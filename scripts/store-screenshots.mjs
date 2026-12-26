// Takes the store screenshots from the phone build, filled with the app's own made-up sample data. Run npm run app:sync first.
// With the word "site" after it, takes the four pictures on the website's front page instead.
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join } from 'node:path';
import { chromium } from '@playwright/test';

const dir = new URL('../apps/web/dist-native/', import.meta.url).pathname; const out = new URL('../apps/mobile/store/screenshots/', import.meta.url).pathname;
if (!existsSync(join(dir, 'index.html'))) throw new Error('Run npm run app:sync first.');
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.wasm': 'application/wasm', '.woff2': 'font/woff2', '.json': 'application/json' };
const web = createServer((req, res) => {
  const path = join(dir, new URL(req.url, 'http://x').pathname); const file = path.startsWith(dir) && existsSync(path) && statSync(path).isFile() ? path : join(dir, 'index.html');
  res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' }).end(readFileSync(file));
});
await new Promise((ok) => web.listen(0, '127.0.0.1', ok));
const base = `http://localhost:${web.address().port}`;
/** The sizes the stores ask for: Apple's 6.9-inch iPhone and 13-inch iPad, and Google's phone and tablet. */
const site = process.argv[2] === 'site';
const DEVICES = site ? [['site', 390, 800, 2]] : [['iphone-6.9', 440, 956, 3], ['ipad-13', 1032, 1376, 2], ['android-phone', 432, 864, 2.5], ['android-tablet', 800, 1280, 2]];
const SCREENS = site ? [['train', '/train'], ['fuel', '/fuel'], ['recover', '/recover'], ['progress', '/progress']] : [['1-today', '/'], ['2-train', '/train'], ['3-exercise', '/train/exercise/back-squat'], ['4-fuel', '/fuel'], ['5-recover', '/recover'], ['6-progress', '/progress'], ['7-habits', '/habits']];
const browser = await chromium.launch();
await Promise.all([0, 1].map(async (half) => {
  for (const [name, width, height, deviceScaleFactor] of DEVICES.filter((_, i) => i % 2 === half)) {
    const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor, hasTouch: true, isMobile: true, colorScheme: 'dark' });
    // Room for the status bar, which these pictures don't have.
    await page.addInitScript(() => addEventListener('DOMContentLoaded', () => document.documentElement.style.setProperty('--sat', '28px')));
    await page.goto(base);
    await page.getByRole('button', { name: 'Explore with sample data' }).click();
    const banner = page.getByText('made-up sample data').first(); await banner.waitFor();
    mkdirSync(site ? new URL('../apps/web/src/assets/site/', import.meta.url) : join(out, name), { recursive: true });
    for (const [file, path] of SCREENS) {
      await page.goto(base + path);
      await page.locator('h1').first().waitFor();
      if (await banner.count()) await page.addStyleTag({ content: '[data-sample]{display:none!important}' });
      await page.waitForTimeout(1300);
      if (!site) { await page.screenshot({ path: join(out, name, `${file}.png`) }); continue; }
      const png = (await page.screenshot()).toString('base64');
      const webp = await page.evaluate(async (data) => { const i = new Image(); i.src = `data:image/png;base64,${data}`; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; c.getContext('2d').drawImage(i, 0, 0); return c.toDataURL('image/webp', 0.82).split(',')[1]; }, png);
      writeFileSync(new URL(`../apps/web/src/assets/site/${file}.webp`, import.meta.url), Buffer.from(webp, 'base64'));
    }
    await page.close();
  }
}));
await browser.close(); web.close();
console.log(site ? 'Saved to apps/web/src/assets/site' : `Saved to ${out}`);
