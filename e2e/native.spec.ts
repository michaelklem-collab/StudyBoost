import { expect, test, type Page } from '@playwright/test';
import { register, setUp } from './helpers.ts';

/** The iPhone and Android builds in a browser. The phone's own features are stood in for by Capacitor's web versions. */
const PORT = Number(process.env.E2E_PORT ?? 8099);
const ONLINE = `http://localhost:${PORT + 1}`; const OFFLINE = `http://localhost:${PORT + 2}`;
interface Phone { Capacitor: { Plugins: { App: { notifyListeners(e: string, d: object): void }; LocalNotifications: { getPending(): Promise<{ notifications: { id: number; title: string; schedule: { at: string } }[] }> } } } }
const back = (page: Page) => page.evaluate(() => (window as unknown as Phone).Capacitor.Plugins.App.notifyListeners('backButton', { canGoBack: true }));
const leave = (page: Page, hidden: boolean) => page.evaluate((h) => { Object.defineProperty(document, 'hidden', { value: h, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); }, hidden);
const problems = (page: Page) => { const list: string[] = []; page.on('pageerror', (e) => list.push(e.message)); page.on('console', (m) => { if (/Content Security Policy/.test(m.text())) list.push(m.text()); }); return list; };

test.describe('with a server', () => {
  test.use({ baseURL: ONLINE });
  test('signs in with a token and stays in step with the website', async ({ page, browser }) => {
    const bad = problems(page);
    await setUp(page);
    const email = await register(page, 'Nia');
    expect(await page.context().cookies(`http://localhost:${PORT}`)).toEqual([]);

    const web = await browser.newPage({ baseURL: `http://localhost:${PORT}` });
    await web.goto('/you/account');
    await web.getByRole('button', { name: 'I already have an account' }).click();
    await web.getByLabel('Email').fill(email);
    await web.getByLabel('Password').fill('correct horse battery');
    await web.getByRole('button', { name: 'Sign in' }).click();
    await expect(web.getByRole('heading', { name: /^Good/ })).toBeVisible();
    await page.goto('/habits');
    await web.goto('/habits');
    await web.getByRole('button', { name: 'Your own' }).click();
    await web.getByRole('textbox', { name: 'Habit' }).fill('Read ten pages');
    await web.getByRole('button', { name: 'Save' }).click();
    // Arrives through the open connection, without a reload.
    await expect(page.getByText('Read ten pages').first()).toBeVisible({ timeout: 15_000 });
    await web.close();

    await page.goto('/you/account');
    await expect(page.getByText(email)).toBeVisible();
    await page.goto('/you');
    await expect(page.getByText('Community', { exact: true })).toBeVisible();
    await expect(page.getByText('Premium', { exact: true })).toHaveCount(0);
    await page.goto('/you/account');
    await page.getByText('Sign out', { exact: true }).first().click();
    await page.getByRole('dialog').getByRole('button', { name: 'Sign out' }).click();
    await expect(page.getByRole('button', { name: 'Get started' })).toBeVisible();
    expect(bad).toEqual([]);
  });

  test('streams an answer from the coach', async ({ page }) => {
    await setUp(page);
    await register(page, 'Omar');
    await page.goto('/coach');
    await page.getByRole('textbox').fill('How many rounds today?');
    await page.getByRole('button', { name: 'Send' }).click();
    await page.getByRole('button', { name: 'Agree and continue' }).click();
    await expect(page.getByText('Two rounds is plenty today.')).toBeVisible();
  });
});

test.describe('without a server', () => {
  test.use({ baseURL: OFFLINE });
  test('offers only what works on its own', async ({ page }) => {
    const bad = problems(page); const calls: string[] = [];
    page.on('request', (r) => { if (!r.url().startsWith(OFFLINE) && r.url().startsWith('http')) calls.push(r.url()); });
    await page.goto('/');
    await expect(page.getByText('I already have an account')).toHaveCount(0);
    await setUp(page);
    await page.goto('/you');
    for (const name of ['Community', 'Premium', 'Back up and sync']) await expect(page.getByText(name, { exact: true })).toHaveCount(0);
    await page.goto('/fuel/add');
    await expect(page.getByRole('button', { name: 'Barcode' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Photo' })).toHaveCount(0);
    await page.goto('/you/privacy');
    await page.getByText('Privacy policy').click();
    await expect(page.getByText('There are no accounts.', { exact: false })).toBeVisible();
    expect(calls).toEqual([]);
    expect(bad).toEqual([]);
  });

  test('back closes what is open, then goes back a page', async ({ page }) => {
    await setUp(page);
    await page.goto('/you');
    await page.getByText('Integrations', { exact: true }).click();
    await page.getByText('Planned workouts in your calendar').click();
    await expect(page.getByRole('dialog', { name: 'Calendar' })).toBeVisible();
    await back(page);
    await expect(page.getByRole('dialog', { name: 'Calendar' })).toBeHidden();
    await expect(page).toHaveURL(/integrations/);
    await back(page);
    await expect(page).toHaveURL(/\/you$/);
  });

  test('hands reminders to the phone', async ({ page }) => {
    // Browsers without a screen always refuse notifications, so permission is stood in for here.
    await page.addInitScript(() => { window.Notification = class { static permission = 'granted'; static requestPermission = async () => 'granted'; } as unknown as typeof Notification; });
    await setUp(page);
    const pending = () => page.evaluate(async () => (await (window as unknown as Phone).Capacitor.Plugins.LocalNotifications.getPending()).notifications);
    await expect.poll(async () => (await pending()).length).toBeGreaterThan(1);
    const list = await pending();
    // One number per reminder, or the phone would drop some of them.
    expect(new Set(list.map((n) => n.id)).size).toBe(new Set(list.map((n) => `${n.title} ${n.schedule.at}`)).size);
    for (const n of list) expect(Date.parse(n.schedule.at)).toBeGreaterThan(Date.now());
    // Switching one kind off takes its reminders back.
    await page.goto('/you/notifications');
    await page.getByRole('switch', { name: 'Upcoming workouts' }).click();
    await expect.poll(async () => (await pending()).some((n) => n.title.endsWith(' today'))).toBe(false);
  });

  test('asks the phone for a position every second, and never lets it give up', async ({ page }) => {
    await setUp(page);
    await page.evaluate(() => { const w = window as unknown as { asked: unknown[] }; w.asked = []; const g = navigator.geolocation; const real = g.watchPosition.bind(g); g.watchPosition = (ok, no, o) => { w.asked.push(o); return real(ok, no, o); }; });
    await page.getByRole('link', { name: 'Train', exact: true }).click();
    await page.getByText('Run or walk').click();
    await page.getByRole('button', { name: /^Start/ }).click();
    await expect.poll(() => page.evaluate(() => (window as unknown as { asked: { interval: number; timeout: number }[] }).asked[0])).toMatchObject({ interval: 1000, timeout: 86_400_000 });
  });

  test('gets the logs back when the phone clears web storage', async ({ page }) => {
    await setUp(page);
    await page.goto('/habits');
    await page.getByRole('button', { name: 'Your own' }).click();
    await page.getByRole('textbox', { name: 'Habit' }).fill('Stretch at noon');
    await page.getByRole('button', { name: 'Save' }).click();
    await expect(page.getByText('Stretch at noon').first()).toBeVisible();
    await leave(page, true);
    await page.waitForTimeout(500);
    await page.goto(`${OFFLINE}/theme.js`);
    await page.evaluate(() => new Promise((ok, no) => { const r = indexedDB.deleteDatabase('app-data'); r.onsuccess = ok; r.onerror = no; r.onblocked = no; }));
    await page.goto('/habits');
    await expect(page.getByText('Stretch at noon').first()).toBeVisible();

    // Deleting everything also deletes the copy.
    await page.goto('/you/privacy');
    await page.getByText('Delete everything on this device').click();
    await page.getByRole('button', { name: 'Delete everything', exact: true }).click();
    await expect(page.getByRole('button', { name: 'Get started' })).toBeVisible();
    await page.reload();
    await expect(page.getByRole('button', { name: 'Get started' })).toBeVisible();
  });

  test.describe('food database', () => {
    // On a phone this request is made by the phone itself, outside the page's rules.
    test.use({ bypassCSP: true });
    test('looks a barcode up straight from the phone', async ({ page }) => {
      await page.route('https://world.openfoodfacts.org/**', (r) => r.fulfill({ json: { product: { code: '3017620422003', product_name: 'Hazelnut spread', brands: 'Test Brand', nutriments: { 'energy-kcal_100g': 539, proteins_100g: 6.3 } } }, headers: { 'access-control-allow-origin': '*' } }));
      await setUp(page);
      await page.goto('/fuel/add?mode=barcode');
      await page.getByLabel('Or type the number').fill('3017620422003');
      await page.getByRole('button', { name: 'Look up' }).click();
      await expect(page.getByText('Hazelnut spread').first()).toBeVisible();
    });
  });
});

test('the moving figure stays inside its frame on a tablet', async ({ browser }) => {
  const page = await browser.newPage({ baseURL: OFFLINE, viewport: { width: 1032, height: 1376 } });
  await setUp(page);
  await page.goto('/train/exercise/back-squat');
  const frame = page.getByRole('img', { name: /Moving demonstration/ }); await expect(frame).toBeVisible();
  await page.waitForTimeout(800);
  const [out, inner] = [(await frame.boundingBox())!, (await frame.locator('canvas').boundingBox())!];
  expect(inner.height).toBeLessThanOrEqual(out.height + 1);
  expect(inner.y).toBeGreaterThanOrEqual(out.y - 1);
  await page.close();
});
