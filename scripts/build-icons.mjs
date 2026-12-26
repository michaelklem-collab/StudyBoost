// Draws the web, iPhone, Android and store icons from the logo path in apps/web/src/ui/logo.tsx. Run after changing the logo.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { chromium } from '@playwright/test';
const src = readFileSync(new URL('../apps/web/src/ui/logo.tsx', import.meta.url), 'utf8');
const path = / d="([^"]+)"/.exec(src)[1];
const stops = [...src.matchAll(/offset="([^"]+)" stopColor="([^"]+)"/g)].map(([, o, c]) => `<stop offset="${o}" stop-color="${c}"/>`).join('');
const out = new URL('../apps/web/public/icons/', import.meta.url);
const svg = ({ scale, radius, bg = '#0b0c0e', fill = 'url(#g)' }) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2=".25">${stops}</linearGradient></defs>${bg ? `<rect width="64" height="64" rx="${radius}" fill="${bg}"/>` : ''}<path fill="${fill}" transform="translate(32 32) scale(${scale}) translate(-32 -32)" d="${path}"/></svg>`;
writeFileSync(new URL('icon.svg', out), svg({ scale: 0.72, radius: 15 }));
const mobile = new URL('../apps/mobile/', import.meta.url); const res = 'android/app/src/main/res/'; const ios = 'ios/App/App/Assets.xcassets/';
const put = (file, text) => { mkdirSync(new URL('.', new URL(file, mobile)), { recursive: true }); writeFileSync(new URL(file, mobile), text); };

// Android draws its icons from vectors: the launcher icon in full colour, the one-colour themed version, and the notification mark.
const vector = (dp, scale, fill) => `<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt" android:width="${dp}dp" android:height="${dp}dp" android:viewportWidth="64" android:viewportHeight="64">
    <group android:pivotX="32" android:pivotY="32" android:scaleX="${scale}" android:scaleY="${scale}">
        <path android:pathData="${path}"${fill ? ` android:fillColor="${fill}" />` : `>
            <aapt:attr name="android:fillColor">
                <gradient android:type="linear" android:startX="6" android:startY="10" android:endX="58" android:endY="21">
${[...src.matchAll(/offset="([^"]+)" stopColor="([^"]+)"/g)].map(([, o, c]) => `                    <item android:offset="${Number(o)}" android:color="${c}" />`).join('\n')}
                </gradient>
            </aapt:attr>
        </path>`}
    </group>
</vector>
`;
put(`${res}drawable/ic_launcher_foreground.xml`, vector(108, 0.44));
put(`${res}drawable/ic_launcher_monochrome.xml`, vector(108, 0.44, '#FFFFFFFF'));
put(`${res}drawable/ic_stat_notify.xml`, vector(24, 0.9, '#FFFFFFFF'));

const browser = await chromium.launch();
const draw = async (file, width, height, html, clear) => {
  mkdirSync(new URL('.', file), { recursive: true });
  const page = await browser.newPage({ viewport: { width, height } });
  await page.setContent(`<style>*{margin:0;box-sizing:border-box}svg{display:block}</style>${html}`);
  await page.screenshot({ path: file.pathname, omitBackground: clear });
  await page.close();
};
const icon = (file, size, opt, clear = true) => draw(file, size, size, `<style>svg{width:${size}px}</style>${svg(opt)}`, clear);
const clear = { radius: 0, bg: '' };
for (const [file, size, opt] of [['icon-192.png', 192, { scale: 0.72, radius: 15 }], ['icon-512.png', 512, { scale: 0.72, radius: 15 }], ['maskable-512.png', 512, { scale: 0.56, radius: 0 }], ['apple-touch-icon.png', 180, { scale: 0.66, radius: 0 }], ['badge-96.png', 96, { scale: 0.95, ...clear, fill: '#fff' }]]) await icon(new URL(file, out), size, opt);
// Android 7, which has no adaptive icons.
for (const [name, size] of [['mdpi', 48], ['hdpi', 72], ['xhdpi', 96], ['xxhdpi', 144], ['xxxhdpi', 192]]) {
  await icon(new URL(`${res}mipmap-${name}/ic_launcher.png`, mobile), size, { scale: 0.68, radius: 14 });
  await icon(new URL(`${res}mipmap-${name}/ic_launcher_round.png`, mobile), size, { scale: 0.6, radius: 32 });
}
// The App Store refuses icons with a transparent layer, so these have none.
await icon(new URL(`${ios}AppIcon.appiconset/AppIcon-512@2x.png`, mobile), 1024, { scale: 0.62, radius: 0 }, false);
for (const [suffix, size] of [['', 180], ['@2x', 360], ['@3x', 540]]) await icon(new URL(`${ios}Splash.imageset/splash${suffix}.png`, mobile), size, { scale: 0.8, ...clear });
await icon(new URL('store/images/play-icon-512.png', mobile), 512, { scale: 0.62, radius: 0 }, false);
await draw(new URL('store/images/play-feature-1024x500.png', mobile), 1024, 500, `<div style="width:1024px;height:500px;background:#0b0c0e;color:#f4f4f2;font:600 58px/1.08 system-ui,sans-serif;display:flex;align-items:center;gap:56px;padding:0 80px"><div style="width:210px;flex:none">${svg({ scale: 1, ...clear })}</div><div style="letter-spacing:-.03em">Training, food<br>and recovery<br>in one place</div></div>`, false);
await browser.close();
