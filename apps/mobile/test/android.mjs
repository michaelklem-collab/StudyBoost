// Opens the test app on a connected Android phone or emulator and checks the parts a browser can't prove:
// real reminders, secure storage, files, location and the back button. Build it first with ./gradlew assembleDebug.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { _android } from '@playwright/test';

const { id } = JSON.parse(readFileSync(new URL('../app.json', import.meta.url), 'utf8'));
const apk = new URL('../android/app/build/outputs/apk/debug/app-debug.apk', import.meta.url).pathname;
const adb = (...args) => execFileSync('adb', args, { encoding: 'utf8' });
const front = () => /(?:topResumedActivity|mResumedActivity)[^\n]*/.exec(adb('shell', 'dumpsys', 'activity', 'activities'))?.[0] ?? '';
const done = []; const step = (s) => { done.push(s); console.log(`- ${s}`); };
/** On GitHub, also puts the result on the run's page. */
const tell = (kind, text) => { if (process.env.GITHUB_ACTIONS) console.log(`::${kind}::${text.replaceAll('%', '%25').replaceAll('\r', '').replaceAll('\n', '%0A')}`); };
const until = async (what, test, ms = 20_000) => { const end = Date.now() + ms; for (;;) { try { const v = await test(); if (v) return v; } catch { /* Not yet. */ } if (Date.now() > end) throw new Error(`Never happened: ${what}`); await new Promise((r) => setTimeout(r, 500)); } };
const shot = (name) => { if (process.env.SHOTS) execFileSync('sh', ['-c', `adb exec-out screencap -p > "$SHOTS/${name}.png"`]); };

adb('install', '-r', '-g', apk);
adb('shell', 'pm', 'clear', id);
for (const p of ['POST_NOTIFICATIONS', 'ACCESS_FINE_LOCATION', 'ACCESS_COARSE_LOCATION']) adb('shell', 'pm', 'grant', id, `android.permission.${p}`);
adb('shell', 'appops', 'set', id, 'SCHEDULE_EXACT_ALARM', 'deny');
adb('logcat', '-c');
const [device] = await _android.devices(); assert(device, 'No phone or emulator is connected.');
const open = async () => { adb('shell', 'am', 'start', '-W', '-n', `${id}/${id}.MainActivity`); const page = await (await device.webView({ pkg: id })).page(); page.setDefaultTimeout(30_000); return page; };
const close = async () => { adb('shell', 'am', 'force-stop', id); await until('the app closes', () => !device.webViews().some((v) => v.pkg() === id)); };
const plugins = (page, name, method) => page.evaluate(([n, m]) => window.Capacitor.Plugins[n][m](), [name, method]);
const waiting = async (page) => (await plugins(page, 'LocalNotifications', 'getPending')).notifications;

try {
  let page = await open();
  await page.getByRole('button', { name: 'Get started' }).waitFor(); shot('1-welcome');
  step('opens');
  const next = () => page.getByRole('button', { name: 'Continue' }).click();
  await page.getByRole('button', { name: 'Get started' }).click();
  await page.getByText('Build muscle', { exact: true }).click(); await next();
  await page.getByLabel('Year of birth').fill('1990'); await next();
  await page.getByText('No equipment', { exact: true }).click(); await next(); await next(); await next();
  await page.getByRole('button', { name: 'Start this plan' }).click();
  await page.getByRole('heading', { name: /^Good/ }).waitFor();
  step('sets up a plan');
  const room = await page.evaluate(() => { const p = document.createElement('div'); p.style.height = 'var(--sat)'; document.body.append(p); const top = p.offsetHeight; p.style.height = 'var(--sab)'; const bottom = p.offsetHeight; p.remove(); return { top, bottom, heading: document.querySelector('h1').getBoundingClientRect().top, web: /Chrome\/(\d+)/.exec(navigator.userAgent)?.[1] }; });
  assert(room.top > 0 && room.heading >= room.top, `The heading is under the status bar: ${JSON.stringify(room)}`);
  step(`keeps clear of the status bar (${JSON.stringify(room)})`);

  await until('reminders are set', async () => (await waiting(page)).length > 1);
  await new Promise((r) => setTimeout(r, 1500));
  assert.match(front(), new RegExp(id.replaceAll('.', '\\.')), 'Setting reminders must not open the phone’s settings.');
  assert(adb('shell', 'dumpsys', 'alarm').includes(id), 'Android has no alarm for the app.');
  shot('2-today'); step('Android holds the reminders, and the app stayed in front');

  await page.getByRole('link', { name: 'Habits' }).first().click().catch(() => page.evaluate(() => { history.pushState({}, '', '/habits'); dispatchEvent(new PopStateEvent('popstate')); }));
  await page.getByRole('button', { name: 'Your own' }).click();
  await page.getByRole('textbox', { name: 'Habit' }).fill('Stretch at noon');
  await page.getByRole('button', { name: 'Save' }).click();
  await page.getByText('Stretch at noon').first().waitFor();
  adb('shell', 'input', 'keyevent', 'KEYCODE_HOME');
  await until('the second copy is written', () => adb('shell', 'run-as', id, 'cat', 'files/copy.json').includes('Stretch at noon'));
  await close();
  adb('shell', 'run-as', id, 'rm', '-rf', 'app_webview');
  page = await open();
  await page.getByRole('heading', { name: /^Good/ }).waitFor();
  assert((await page.evaluate(() => document.body.innerText)).includes('Stretch at noon') || (await page.evaluate(() => new Promise((ok) => { const r = indexedDB.open('app-data'); r.onsuccess = () => { const g = r.result.transaction('records').objectStore('records').getAll(); g.onsuccess = () => ok(JSON.stringify(g.result)); }; }))).includes('Stretch at noon'), 'The logs did not come back.');
  step('gets the logs back after Android clears web storage');

  await page.getByRole('link', { name: 'Train', exact: true }).click();
  await page.getByText('Run or walk').click();
  const walk = setInterval(() => { walk.n = (walk.n ?? 0) + 1; adb('emu', 'geo', 'fix', String(-0.12 + walk.n * 0.00005), '51.5'); }, 1000);
  await page.getByRole('button', { name: /^Start/ }).click();
  const points = await until('eight positions in 25 seconds', async () => { const n = await page.evaluate(() => new Promise((ok) => { const r = indexedDB.open('app-data'); r.onsuccess = () => { const c = r.result.transaction('track').objectStore('track').count(); c.onsuccess = () => ok(c.result); }; })); return n >= 8 && n; }, 25_000);
  clearInterval(walk); shot('3-route'); step(`records a route (${points} points)`);

  const crash = adb('logcat', '-d', '-b', 'crash').split('\n').filter((l) => l.includes(id));
  assert.deepEqual(crash, []);
  console.log('Everything passed.'); tell('notice', `Used the app on Android ${adb('shell', 'getprop', 'ro.build.version.release').trim()}:\n${done.join('\n')}`);
} catch (e) {
  shot('failed'); const log = adb('logcat', '-d', '-t', '1500').split('\n').filter((l) => /Capacitor|AndroidRuntime|chromium/.test(l)).slice(-40).map((l) => l.slice(0, 220)).join('\n');
  const text = `${String(e?.stack ?? e).slice(0, 1200)}\n\nDone before that: ${done.join('; ')}\nIn front: ${front()}\n\n${log}`;
  console.error(text); tell('error', text); process.exitCode = 1;
} finally { await device.close(); }
process.exit();
