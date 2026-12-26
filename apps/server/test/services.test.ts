import { execFileSync } from 'node:child_process';
import { createECDH, randomBytes } from 'node:crypto';
import { mkdtempSync, readFileSync } from 'node:fs';
import https from 'node:https';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { defaultProfile, generateProgram, settingsSchema } from '@tensile/core';
import { resetStripe } from '../src/routes/billing.ts';
import { fromFdc, fromOff } from '@tensile/core/foods/lookup.ts';
import { fake, json, start, type Fake, type Running } from './helpers.ts';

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
    expect((await c.get('/api/billing')).body).toEqual({ enabled: false, premium: true, plans: [], renews: null, manage: false });
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.error).toBe('billing-off');
    await s.close();
  });

  it('unlocks from a signed webhook, and cancels when the account goes', async () => {
    resetStripe();
    let sub = { id: 'sub_1', object: 'subscription', customer: 'cus_1', status: 'active', items: { data: [{ current_period_end: 0 }] } };
    let cancelled = 0;
    const api = await fake((req, res) => {
      if (req.url.startsWith('/v1/prices/')) return json(res, { id: 'price_m', unit_amount: 799, currency: 'usd', recurring: { interval: 'month' } });
      if (req.url === '/v1/customers') return json(res, { id: 'cus_1' });
      if (req.url === '/v1/checkout/sessions') return json(res, { id: 'cs', url: 'https://checkout.stripe.com/x' });
      if (req.url === '/v1/billing_portal/sessions') return json(res, { url: 'https://billing.stripe.com/x' });
      if (req.url.startsWith('/v1/subscriptions/') && req.method === 'DELETE') { cancelled++; return json(res, { ...sub, status: 'canceled' }); }
      if (req.url.startsWith('/v1/subscriptions/')) return json(res, sub);
      return json(res, { error: { message: 'x' } }, 404);
    });
    const secret = 'whsec_test';
    const s = await start({ STRIPE_SECRET_KEY: 'sk_test_x', STRIPE_WEBHOOK_SECRET: secret, STRIPE_PRICE_MONTHLY: 'price_m', STRIPE_API: api.url, APP_URL: 'http://localhost' });
    const c = await s.person();
    const { default: Stripe } = await import('stripe');
    const hook = async (id: string, type: string, object: object, sign = secret) => {
      const payload = JSON.stringify({ id, object: 'event', type, data: { object } });
      return s.guest().send('POST', '/api/billing/webhook', payload, { 'content-type': 'application/json', origin: '', 'stripe-signature': Stripe.webhooks.generateTestHeaderString({ payload, secret: sign }) });
    };
    sub = { ...sub, items: { data: [{ current_period_end: Math.floor(s.clock.t / 1000) + 30 * 86_400 }] } };
    expect((await c.get('/api/billing')).body).toMatchObject({ enabled: true, premium: false, plans: [{ id: 'monthly', amount: 799, currency: 'usd', interval: 'month' }], manage: false });
    expect((await c.post('/api/billing/checkout', { plan: 'yearly' })).status).toBe(422);
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.url).toMatch(/checkout/);
    expect(api.requests.find((r) => r.url === '/v1/checkout/sessions')!.body).toContain('mode=subscription');
    expect((await hook('evt_0', 'customer.subscription.created', sub, 'whsec_wrong')).status).toBe(400);
    expect((await c.get('/api/auth/me')).body.me.premium).toBe(false);
    expect((await hook('evt_1', 'customer.subscription.created', { ...sub, status: 'incomplete' })).status).toBe(200);
    expect((await c.get('/api/auth/me')).body.me.premium).toBe(true);
    expect((await hook('evt_1', 'customer.subscription.created', sub)).body.repeat).toBe(true);
    expect((await c.post('/api/billing/checkout', { plan: 'monthly' })).body.error).toBe('already-premium');
    expect((await c.post('/api/billing/portal')).body.url).toMatch(/billing/);
    s.clock.t += 33 * 86_400_000;
    expect((await c.get('/api/auth/me')).body.me.premium).toBe(false);
    s.clock.t -= 33 * 86_400_000;
    expect((await c.post('/api/auth/delete', { password: 'correct horse battery' })).status).toBe(200);
    expect(cancelled).toBe(1);
    const d = await s.person();
    await d.post('/api/billing/checkout', { plan: 'monthly' });
    await hook('evt_2', 'customer.subscription.updated', sub);
    expect((await d.get('/api/auth/me')).body.me.premium).toBe(true);
    await hook('evt_3', 'customer.subscription.deleted', sub);
    expect((await d.get('/api/auth/me')).body.me.premium).toBe(false);
    await s.close(); await api.close(); resetStripe();
  });
});

it('keeps a stable profile default', () => { expect(defaultProfile().goals).toEqual(['active']); });
