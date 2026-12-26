// Draws the app icons from the logo path in apps/web/src/ui/logo.tsx. Run after changing the logo.
import { readFileSync, writeFileSync } from 'node:fs';
import { chromium } from '@playwright/test';
const src = readFileSync(new URL('../apps/web/src/ui/logo.tsx', import.meta.url), 'utf8');
const path = / d="([^"]+)"/.exec(src)[1];
const stops = [...src.matchAll(/offset="([^"]+)" stopColor="([^"]+)"/g)].map(([, o, c]) => `<stop offset="${o}" stop-color="${c}"/>`).join('');
const out = new URL('../apps/web/public/icons/', import.meta.url);
const svg = ({ scale, radius, bg = '#0b0c0e', fill = 'url(#g)' }) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2=".25">${stops}</linearGradient></defs>${bg ? `<rect width="64" height="64" rx="${radius}" fill="${bg}"/>` : ''}<path fill="${fill}" transform="translate(32 32) scale(${scale}) translate(-32 -32)" d="${path}"/></svg>`;
writeFileSync(new URL('icon.svg', out), svg({ scale: 0.72, radius: 15 }));
const browser = await chromium.launch();
for (const [file, size, opt] of [['icon-192.png', 192, { scale: 0.72, radius: 15 }], ['icon-512.png', 512, { scale: 0.72, radius: 15 }], ['maskable-512.png', 512, { scale: 0.56, radius: 0 }], ['apple-touch-icon.png', 180, { scale: 0.66, radius: 0 }], ['badge-96.png', 96, { scale: 0.95, radius: 0, bg: '', fill: '#fff' }]]) {
  const page = await browser.newPage({ viewport: { width: size, height: size } });
  await page.setContent(`<style>*{margin:0}svg{display:block;width:${size}px}</style>${svg(opt)}`);
  await page.screenshot({ path: new URL(file, out).pathname, omitBackground: true });
}
await browser.close();
