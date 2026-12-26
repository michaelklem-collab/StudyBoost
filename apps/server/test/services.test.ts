import { execFileSync } from 'node:child_process';
import { createECDH, randomBytes } from 'node:crypto';
import { mkdtempSync, readFileSync } from 'node:fs';
import https from 'node:https';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { defaultProfile, generateProgram, settingsSchema } from '@tensile/core';
import { fromFdc, fromOff } from '@tensile/core/foods/lookup.ts';
import { fake, json, start, type Fake, type Running } from './helpers.ts';
import { fakeStripe } from './stripe.ts';

const nutella = { code: '3017620422003', product_name: 'Nutella', brands: 'Nutella,Ferrero', serving_size: '15 g', serving_quantity: '15', categories_tags: ['en:breakfasts', 'en:spreads', 'en:sweet-spreads', 'en:chocolate-spreads'], allergens_tags: ['en:milk', 'en:nuts', 'en:soybeans'], nutriments: { 'energy-kcal_100g': 539, proteins_100g: 6.3, carbohydrates_100g: 57.5, fat_100g: 30.9, sugars_100g: 56.3, 'saturated-fat_100g': 10.6, sodium_100g: 0.0428, 'vitamin-c_100g': 9999 } };
const bar = { fdcId: 123, description: 'PEANUT BUTTER PROTEIN BAR', brandName: 'ACME', gtinUpc: '00012345678905', servingSize: 60, servingSizeUnit: 'g', householdServingFullText: '1 BAR', foodNutrients: [{ nutrientId: 1008, value: 383 }, { nutrientId: 1003, value: 33.3 }, { nutrientId: 1093, value: 400 }, { nutrientId: 1110, value: 100 }] };

describe('food databases', () => {
  let s: Running; let off: Fake; let down = false;
  beforeAll(async () => {
    off = await fake((req, res) => {
      if (down) return json(res, {}, 500);
      if (req.url.startsWith('/api/v2/product/3017620422003')) return json(res, { status: 1, product: nutella });
      if (req.url.startsWith('/api/v2/product/')) return json(res, { status: 0 }, 404);
      if (req.url.startsWith('/search')) return json(res, { hits: [nutella, { code: '1', product_name: 'No data', nutriments: {} }] });
      if (req.url.startsWith('/fdc/foods/search')) return json(res, { foods: [bar] });
      return json(res, {}, 404);
    });
    s = await start({ OFF_ENABLED: 'true', OFF_API: off.url, OFF_SEARCH: off.url, USDA_API: `${off.url}/fdc`, USDA_API_KEY: 'k' });
  });
  afterAll(async () => { await s.close(); await off.close(); });

  it('reads a barcode without an account, converts units and drops impossible values', async () => {
    const r = await s.guest().get('/api/foods/barcode/3017620422003');
    expect(r.body.food).toMatchObject({ id: 'off:3017620422003', name: 'Nutella', brand: 'Nutella', per100: { kcal: 539, sodium: 42.8, fat: 30.9 }, flags: ['milk', 'tree-nut', 'soy'], portions: [{ label: '1 serving', grams: 15 }, { label: '100 g', grams: 100 }] });
    expect(r.body.food.per100.vitC).toBeUndefined();
    expect(off.requests[0]!.headers['user-agent']).toBe('FitnessApp/1.0 (self-hosted)');
  });
  it('remembers answers, falls back to USDA, and keeps working from memory when the service is down', async () => {
    const before = off.requests.length;
    await s.guest().get('/api/foods/barcode/3017620422003');
    expect(off.requests.length).toBe(before);
    expect((await s.guest().get('/api/foods/barcode/012345678905')).body.food).toMatchObject({ id: 'fdc:123', name: 'Peanut Butter Protein Bar', brand: 'Acme', per100: { protein: 33.3, vitD: 2.5 }, portions: [{ label: '1 bar', grams: 60 }, { label: '100 g', grams: 100 }] });
    expect((await s.guest().get('/api/foods/barcode/99999999')).body.error).toBe('not-found');
    expect((await s.guest().get('/api/foods/barcode/12')).body.error).toBe('bad-barcode');
    s.clock.t += 30 * 86_400_000; down = true;
    expect((await s.guest().get('/api/foods/barcode/3017620422003')).body.food.name).toBe('Nutella');
    expect((await s.guest().get('/api/foods/barcode/88888888')).status).toBe(502);
    expect((await s.guest().get('/api/foods/search?q=new')).status).toBe(503);
    down = false;
  });
  it('searches both sources and merges them', async () => {
    const r = await s.guest().get('/api/foods/search?q=%20Peanut%20%20Butter');
    expect(r.body).toMatchObject({ partial: false, foods: [{ id: 'off:3017620422003' }, { id: 'fdc:123' }] });
    expect((await s.guest().get('/api/foods/search?q=a')).status).toBe(422);
  });
  it('ignores entries it can’t use', () => { expect(fromOff({ code: '1', nutriments: { 'energy-kcal_100g': 1 } })).toBeNull(); expect(fromFdc({ fdcId: 1, description: 'x', foodNutrients: [] })).toBeNull(); expect(fromOff({ code: '5', product_name: 'Salted', nutriments: { energy_100g: 418.4, salt_100g: 1 } })!.per100).toEqual({ kcal: 100, sodium: 400 }); });
});

describe('calendar', () => {
  it('serves the plan at a private address that can be turned off', async () => {
    const s = await start();
    const c = await s.person();
    const p = generateProgram({ goal: 'strength', experience: 'beginner', days: [0, 2, 4], minutes: 45, equipment: ['dumbbell', 'bench'], avoid: [], startDay: '2026-03-09', seed: 1 });
    await c.post('/api/sync', { cursor: 0, changes: [{ c: 'programs', id: 'p1', t: 1, d: p }, { c: 'settings', id: 'me', t: 1, d: settingsSchema.parse({ notices: { workout: { on: true, at: '07:15' } } }) }] });
    expect((await c.get('/api/calendar')).body.url).toBeNull();
    const { url } = (await c.post('/api/calendar')).body;
    const path = new URL(url).pathname;
    const r = await s.guest().get(path);
    expect(r.headers['content-type']).toMatch(/text\/calendar/);
    expect(r.text.match(/BEGIN:VEVENT/g)!.length).toBeGreaterThan(20);
    expect(r.text).toContain('DTSTART:20260313T071500');
    const { url: next } = (await c.post('/api/calendar')).body;
    expect((await s.guest().get(path)).status).toBe(404);
    await c.del('/api/calendar');
    expect((await s.guest().get(new URL(next).pathname)).status).toBe(404);
    await s.close();
  });
});

describe('notifications', () => {
  it('delivers an encrypted reminder once, at its time, and forgets dead devices', async () => {
    // web-push insists on https, so give it a real certificate.
    const dir = mkdtempSync(join(tmpdir(), 'push-'));
    execFileSync('openssl', ['req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes', '-keyout', join(dir, 'k'), '-out', join(dir, 'c'), '-days', '1', '-subj', '/CN=localhost', '-addext', 'subjectAltName=IP:127.0.0.1'], { stdio: 'ignore' });
    const [key, cert] = [readFileSync(join(dir, 'k')), readFileSync(join(dir, 'c'))];
    https.globalAgent.options.ca = cert;
    const service = await fake((req, res) => { res.writeHead(req.url === '/gone' ? 410 : 201); res.end(); }, (l) => https.createServer({ key, cert }, l) as never);
    const url = service.url.replace('http:', 'https:');
    const s = await start();
    const c = await s.person();
    const device = createECDH('prime256v1'); device.generateKeys();
    const auth = randomBytes(16);
    const keys = { p256dh: device.getPublicKey('base64url'), auth: auth.toString('base64url') };
    for (const path of ['/ok', '/gone']) expect((await c.post('/api/push/subscribe', { endpoint: url + path, keys, zone: 'Europe/London' })).status).toBe(200);
    const at = s.clock.t + 60_000;
    const r = { id: 'workout-1', kind: 'workout', title: 'Upper body today', body: 'About 45 minutes.', at, url: '/train' };
    expect((await c.put('/api/push/reminders', { reminders: [r, r, { ...r, id: 'past', at: 5 }] })).body.scheduled).toBe(1);
    expect((await c.put('/api/push/reminders', { reminders: [{ ...r, url: 'https://evil.example' }] })).status).toBe(422);
    const { Pusher } = await import('../src/push.ts');
    const { readConfig } = await import('../src/config.ts');
    const log = { info() {}, warn() {} };
    const pusher = await Pusher.create(readConfig({}), s.db, () => s.clock.t, log);
    expect(pusher.publicKey).toBe((await c.get('/api/config')).body.features.push);
    expect(await pusher.tick()).toBe(0);
    s.clock.t = at + 1000;
    const [a, b] = await Promise.all([pusher.tick(), pusher.tick()]);
    expect(a + b).toBe(1);
    const got = service.requests.find((x) => x.url === '/ok')!;
    expect(got.headers).toMatchObject({ 'content-encoding': 'aes128gcm', ttl: '3600' });
    expect(got.headers.authorization).toMatch(/^vapid t=/);
    expect(got.body).not.toContain('Upper body');
    const { default: ece } = await import('http_ece');
    const plain = ece.decrypt(Buffer.from(got.body, 'latin1'), { version: 'aes128gcm', privateKey: device, authSecret: auth.toString('base64url') });
    expect(JSON.parse(String(plain))).toEqual({ title: r.title, body: r.body, url: '/train', tag: 'workout-1', kind: 'workout' });
    expect(await s.db.query('select endpoint from push_subscriptions')).toEqual([{ endpoint: `${url}/ok` }]);
    await s.close(); await service.close();
  });
  it('refuses made-up push addresses in production', async () => {
    const s = await start({ NODE_ENV: 'production' });
    const c = await s.person();
    const keys = { p256dh: 'a', auth: 'b' };
    for (const endpoint of ['http://169.254.169.254/x', 'https://127.0.0.1/x', 'https://localhost/x', 'https://[::1]/x', 'https://intranet/x']) expect((await c.post('/api/push/subscribe', { endpoint, keys, zone: 'UTC' })).status, endpoint).toBe(422);
    expect((await c.post('/api/push/subscribe', { endpoint: 'https://fcm.googleapis.com/fcm/send/abc', keys, zone: 'UTC' })).status).toBe(200);
    await s.close();
  });
});

describe('payments', () => {
  it('is free and unlocked until payments are set up', async () => {
    const s = await start();
    const c = await s.person();
    expect((await c.get('/api/billing')).body).toEqual({ enabled: false, premium: true, plans: [], renews: null, ends: false, manage: false });
    expect((await s.guest().get('/api/billing/plans')).body).toEqual({ enabled: false, plans: [], ai: null });
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.error).toBe('billing-off');
    await s.close();
  });

  /** A server with payments on, against the stand-in. */
  const shop = async (env: Record<string, string> = {}) => {
    let clock = () => Date.now();
    const bank = fakeStripe({ now: () => clock() });
    const api = await fake((req, res) => { if (!bank.handle(req, res)) json(res, { error: { message: 'x' } }, 404); });
    const s = await start({ STRIPE_SECRET_KEY: 'sk_test_x', PRICE_MONTHLY: '7.99', PRICE_YEARLY: '59.9', STRIPE_API: api.url, APP_URL: 'https://fit.example/', ...env });
    clock = () => s.clock.t;
    const { default: Stripe } = await import('stripe');
    const hook = async (id: string, type: string, object: object, secret: string) => {
      const payload = JSON.stringify({ id, object: 'event', type, data: { object } });
      return s.guest().send('POST', '/api/billing/webhook', payload, { 'content-type': 'application/json', origin: '', 'stripe-signature': Stripe.webhooks.generateTestHeaderString({ payload, secret }) });
    };
    return { ...s, s, bank, api, hook, end: async () => { await s.close(); await api.close(); } };
  };
  const premium = async (c: { get: (u: string) => Promise<{ body: any }> }) => (await c.get('/api/auth/me')).body.me.premium as boolean;

  it('makes the prices and the webhook from one key, once', async () => {
    const x = await shop();
    const plans = [{ id: 'monthly', amount: 799, currency: 'usd', interval: 'month' }, { id: 'yearly', amount: 5990, currency: 'usd', interval: 'year' }];
    // Visitors see the prices before they have an account.
    expect((await x.s.guest().get('/api/billing/plans')).body).toEqual({ enabled: true, plans, ai: null });
    const c = await x.s.person();
    expect((await c.get('/api/billing')).body).toMatchObject({ enabled: true, premium: false, plans, renews: null, manage: false });
    expect(x.bank.store.products).toHaveLength(1);
    expect(x.bank.store.prices).toHaveLength(2);
    expect(x.bank.store.webhook_endpoints!.map((h) => h.url)).toEqual(['https://fit.example/api/billing/webhook']);
    await x.end();
  });

  it('replaces a price when the amount changes, and never guesses at the smallest unit', async () => {
    const x = await shop({ PRICE_MONTHLY: '900', PRICE_YEARLY: '', CURRENCY: 'JPY' });
    x.bank.store.prices!.push({ id: 'old', lookup_key: 'premium_monthly', unit_amount: 700, currency: 'jpy', recurring: { interval: 'month' } });
    expect((await x.s.guest().get('/api/billing/plans')).body.plans).toEqual([{ id: 'monthly', amount: 900, currency: 'jpy', interval: 'month' }]);
    const c = await x.s.person();
    expect((await c.post('/api/billing/checkout', { plan: 'yearly' })).status).toBe(422);
    await x.end();
  });

  it('unlocks on return from paying, and from a signed message', async () => {
    const x = await shop({ STRIPE_WEBHOOK_SECRET: 'whsec_test' });
    const c = await x.s.person();
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.url).toMatch(/checkout/);
    // A second tab closes the first checkout, so nobody pays twice.
    expect((await c.post('/api/billing/checkout', { plan: 'yearly' })).body.url).toMatch(/checkout/);
    const [first, second] = x.bank.store['checkout/sessions']!;
    expect([first!.status, second!.status, second!.mode]).toEqual(['expired', 'open', 'subscription']);
    expect(second!.success_url).toBe('https://fit.example/you/premium?paid=1');
    expect((await c.post('/api/billing/check')).body).toEqual({ premium: false });
    x.bank.pay(second!.id);
    expect((await c.post('/api/billing/check')).body).toEqual({ premium: true });
    expect((await c.get('/api/billing')).body).toMatchObject({ premium: true, ends: false, manage: true });
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.error).toBe('already-premium');
    expect((await c.post('/api/billing/portal')).body.url).toMatch(/billing/);
    expect(x.bank.store['billing_portal/configurations']).toHaveLength(1);

    const d = await x.s.person();
    await d.post('/api/billing/checkout', { plan: 'monthly' });
    x.bank.pay(x.bank.store['checkout/sessions']!.at(-1)!.id);
    const sub = x.bank.store.subscriptions!.at(-1)!;
    expect((await x.hook('evt_0', 'customer.subscription.created', sub, 'whsec_wrong')).status).toBe(400);
    expect(await premium(d)).toBe(false);
    // The copy in the message is out of date. What Stripe says now is what counts.
    expect((await x.hook('evt_1', 'customer.subscription.created', { ...sub, status: 'incomplete' }, 'whsec_test')).status).toBe(200);
    expect(await premium(d)).toBe(true);
    expect((await x.hook('evt_1', 'customer.subscription.created', sub, 'whsec_test')).body.repeat).toBe(true);
    x.s.clock.t += 33 * 86_400_000; expect(await premium(d)).toBe(false); x.s.clock.t -= 33 * 86_400_000;
    sub.cancel_at_period_end = true;
    await x.hook('evt_2', 'customer.subscription.updated', sub, 'whsec_test');
    expect((await d.get('/api/billing')).body).toMatchObject({ premium: true, ends: true });
    sub.status = 'canceled';
    await x.hook('evt_3', 'customer.subscription.deleted', sub, 'whsec_test');
    expect(await premium(d)).toBe(false);
    expect((await d.post('/api/billing/checkout', { plan: 'monthly' })).status).toBe(200);
    await x.end();
  });

  it('stops charging when the account is deleted', async () => {
    const x = await shop();
    const c = await x.s.person();
    await c.post('/api/billing/checkout', { plan: 'yearly' });
    x.bank.pay(x.bank.store['checkout/sessions']![0]!.id);
    await c.post('/api/billing/check');
    expect((await c.post('/api/auth/delete', { password: 'correct horse battery' })).status).toBe(200);
    expect(x.bank.store.subscriptions![0]!.status).toBe('canceled');
    await x.end();
  });

  it('forgets a test-mode customer, and says so plainly when Stripe is down', async () => {
    const x = await shop();
    const c = await x.s.person();
    await c.post('/api/billing/checkout', { plan: 'monthly' });
    x.bank.pay(x.bank.store['checkout/sessions']![0]!.id);
    await c.post('/api/billing/check');
    for (const k of ['customers', 'subscriptions', 'checkout/sessions']) x.bank.store[k]!.length = 0;
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).status).toBe(200);
    expect(await premium(c)).toBe(false);
    await x.end();
    const y = await shop({ STRIPE_API: 'http://127.0.0.1:9' });
    const r = await y.s.guest().get('/api/billing/plans');
    expect([r.status, r.body.error]).toEqual([502, 'payments-down']);
    expect((await y.s.guest().get('/api/health')).body.ok).toBe(true);
    await y.end();
  });
});

it('keeps a stable profile default', () => { expect(defaultProfile().goals).toEqual(['active']); });
