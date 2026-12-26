import { createHash } from 'node:crypto';
import { BRAND, type Billing, type Plan, type Shop } from '@tensile/core';
import type Stripe from 'stripe';
import { z } from 'zod';
import { isPremium, me, type Ctx, type Routes } from '../context.ts';
import { check, Problem } from '../problem.ts';

/** One client per running server. */
const clients = new WeakMap<Ctx, Promise<Stripe>>();
function stripe(ctx: Ctx): Promise<Stripe> {
  if (!ctx.config.billing) throw new Problem(501, 'billing-off', 'Payments aren’t set up on this server, so everything is unlocked for free.');
  let c = clients.get(ctx);
  if (!c) {
    const at = ctx.config.STRIPE_API ? new URL(ctx.config.STRIPE_API) : undefined;
    c = import('stripe').then(({ default: S }) => new S(ctx.config.STRIPE_SECRET_KEY!, { maxNetworkRetries: 2, timeout: 15_000, ...(at ? { host: at.hostname, port: at.port, protocol: at.protocol.replace(':', '') as 'http' | 'https' } : {}) }));
    clients.set(ctx, c);
  }
  return c;
}
const missing = (e: unknown): boolean => (e as { code?: string }).code === 'resource_missing';
/** Stripe counts in the smallest unit: cents for dollars, whole yen for yen. */
const smallest = (amount: number, currency: string): number => Math.round(amount * 10 ** (['isk', 'ugx'].includes(currency) ? 2 : new Intl.NumberFormat('en', { style: 'currency', currency }).resolvedOptions().maximumFractionDigits!));

/** Uses the prices named in the settings, or makes them in Stripe from the amounts. A changed amount makes a new price, and people who already pay keep theirs. */
async function price(ctx: Ctx, s: Stripe, id: Plan['id']): Promise<Stripe.Price | null> {
  const { STRIPE_PRICE_MONTHLY, STRIPE_PRICE_YEARLY, PRICE_MONTHLY, PRICE_YEARLY, CURRENCY } = ctx.config;
  const [ref, amount, interval] = id === 'monthly' ? [STRIPE_PRICE_MONTHLY, PRICE_MONTHLY, 'month' as const] : [STRIPE_PRICE_YEARLY, PRICE_YEARLY, 'year' as const];
  if (ref) return s.prices.retrieve(ref);
  if (!amount) return null;
  const want = smallest(amount, CURRENCY); const lookup_key = `premium_${id}`;
  const [now] = (await s.prices.list({ lookup_keys: [lookup_key], active: true, limit: 1 })).data;
  if (now && now.unit_amount === want && now.currency === CURRENCY && now.recurring?.interval === interval) return now;
  await s.products.retrieve('premium').catch((e) => { if (!missing(e)) throw e; return s.products.create({ id: 'premium', name: `${BRAND.name} Premium` }, { idempotencyKey: 'product-premium' }); });
  return s.prices.create({ product: 'premium', unit_amount: want, currency: CURRENCY, recurring: { interval }, lookup_key, transfer_lookup_key: true });
}

/** The secret Stripe signs its messages with. Without one in the settings, the server registers its own address with Stripe once and keeps the secret in the database. */
async function hookSecret(ctx: Ctx, s: Stripe): Promise<string | null> {
  const { STRIPE_WEBHOOK_SECRET, STRIPE_SECRET_KEY, APP_URL } = ctx.config;
  if (STRIPE_WEBHOOK_SECRET) return STRIPE_WEBHOOK_SECRET;
  // Stripe only calls public https addresses. Elsewhere, payments are confirmed when the person comes back from paying.
  if (!APP_URL?.startsWith('https:')) return null;
  const url = `${APP_URL}/api/billing/webhook`; const name = `stripe-${createHash('sha256').update(`${STRIPE_SECRET_KEY} ${url}`).digest('hex').slice(0, 24)}`;
  const saved = async () => (await ctx.db.query('select value from app_secrets where name = $1', [name]))[0]?.value as string | undefined;
  const old = await saved();
  if (old) return old;
  const mine = (await s.webhookEndpoints.list({ limit: 100 })).data.filter((h) => h.url === url && h.metadata?.madeBy === 'server');
  const made = await s.webhookEndpoints.create({ url, metadata: { madeBy: 'server' }, enabled_events: ['customer.subscription.created', 'customer.subscription.updated', 'customer.subscription.deleted'] });
  await ctx.db.query('insert into app_secrets (name, value) values ($1, $2) on conflict (name) do nothing', [name, made.secret!]);
  const kept = (await saved())!;
  // Clear out ones whose secret was lost with an old database, or ours if another copy of the server got there first.
  for (const h of kept === made.secret ? mine : [made]) await s.webhookEndpoints.del(h.id).catch(() => undefined);
  return kept;
}

interface Till { s: Stripe; secret: string | null; prices: Map<Plan['id'], Stripe.Price>; plans: Plan[]; at: number }
const tills = new WeakMap<Ctx, Promise<Till>>();
/** Everything needed to take a payment. Nothing is sold until all of it works. */
async function till(ctx: Ctx): Promise<Till> {
  const s = await stripe(ctx);
  const open = async (): Promise<Till> => {
    // One after the other: both prices belong to the same product, which the first may have to make.
    const secret = await hookSecret(ctx, s); const monthly = await price(ctx, s, 'monthly'); const yearly = await price(ctx, s, 'yearly');
    const prices = new Map(([['monthly', monthly], ['yearly', yearly]] as const).filter((x): x is [Plan['id'], Stripe.Price] => !!x[1]));
    return { s, secret, prices, plans: [...prices].map(([id, p]) => ({ id, amount: p.unit_amount ?? 0, currency: p.currency, interval: p.recurring?.interval ?? 'month' })), at: ctx.now() };
  };
  const last = await tills.get(ctx)?.catch(() => undefined);
  if (last && ctx.now() - last.at < 3_600_000) return last;
  const next = open(); tills.set(ctx, next);
  try { return await next; } catch (e) {
    if (last) { tills.set(ctx, Promise.resolve(last)); return last; }
    tills.delete(ctx); throw e;
  }
}
const down = (e: unknown): never => { if (e instanceof Problem) throw e; throw Object.assign(new Problem(502, 'payments-down', 'Payments aren’t available right now, and nothing was charged. Try again in a few minutes.'), { cause: e }); };

/** Paid until the end of the period, plus a day so a slow renewal doesn't lock anyone out. */
const paidUntil = (s: Stripe.Subscription): number => (['active', 'trialing', 'past_due'].includes(s.status) ? (Math.max(0, ...s.items.data.map((i) => i.current_period_end)) + 86_400) * 1000 : 0);

/** Asks Stripe what a customer has paid for and saves that. Messages can arrive late or out of order, so they only ever trigger this. */
async function readCustomer(ctx: Ctx, customer: string): Promise<void> {
  const s = await stripe(ctx);
  const subs = await s.subscriptions.list({ customer, status: 'all', limit: 20 }).then((l) => l.data).catch((e) => { if (missing(e)) return null; throw e; });
  // A customer from Stripe's test mode doesn't exist in live mode.
  if (!subs) { await ctx.db.query('update users set stripe_customer = null, stripe_subscription = null, premium_until = 0 where stripe_customer = $1', [customer]); return; }
  const best = subs.map((x) => ({ x, until: paidUntil(x) })).sort((a, b) => b.until - a.until)[0];
  const until = best?.until ?? 0;
  const rows = await ctx.db.query('update users set premium_until = $2, stripe_subscription = $3, premium_ends = $4 where stripe_customer = $1 returning id', [customer, until, until ? best!.x.id : null, until > 0 && (best!.x.cancel_at_period_end || best!.x.cancel_at != null)]);
  if (rows[0]) await ctx.hub.send('sync', rows[0].id as string, 'account');
}

export async function cancelSubscription(ctx: Ctx, user: string): Promise<void> {
  const [u] = await ctx.db.query('select stripe_subscription from users where id = $1', [user]);
  if (!ctx.config.billing || !u?.stripe_subscription) return;
  try { await (await stripe(ctx)).subscriptions.cancel(u.stripe_subscription as string); } catch (e) {
    if (missing(e)) return;
    throw new Problem(502, 'billing-failed', 'Your subscription couldn’t be cancelled, so nothing was deleted. Try again in a moment.');
  }
}

const few = { rateLimit: { max: 10, timeWindow: '10 minutes' } };
export const billingRoutes: Routes = (app, ctx) => {
  const { db, config } = ctx;
  if (config.billing) app.addHook('onListen', () => { till(ctx).then((t) => app.log.info(`Payments are ready: ${t.plans.map((p) => `${p.amount} ${p.currency} a ${p.interval}`).join(', ')}.${t.secret ? '' : ' Renewals and cancellations need an https APP_URL to be noticed.'}`)).catch((err) => app.log.error({ err }, 'Stripe could not be set up, so nobody can pay yet. Check STRIPE_SECRET_KEY.')); });

  /** Real prices from Stripe, so the site never shows a number that isn't what people pay. Open to visitors who have no account yet. */
  app.get('/api/billing/plans', { config: { public: true } }, async (): Promise<Shop> => ({ enabled: config.billing, plans: config.billing ? (await till(ctx).catch(down)).plans : [], ai: config.ai ? { free: config.AI_DAILY_FREE, premium: config.AI_DAILY_PREMIUM } : null }));

  app.get('/api/billing', async (req): Promise<Billing> => {
    if (!config.billing) return { enabled: false, premium: true, plans: [], renews: null, ends: false, manage: false };
    const { plans } = await till(ctx).catch(down);
    const [row] = await db.query('select premium_until, premium_ends, stripe_customer, stripe_subscription from users where id = $1', [me(req).id]);
    // The saved time includes a day's grace, which isn't part of what was paid for.
    return { enabled: true, premium: isPremium(ctx, { premiumUntil: row!.premium_until }), plans, renews: row!.premium_until ? row!.premium_until - 86_400_000 : null, ends: Boolean(row!.premium_ends), manage: Boolean(row!.stripe_customer) };
  });

  /** Called when someone comes back from paying, so they never have to wait for Stripe's message. */
  app.post('/api/billing/check', { config: { rateLimit: { max: 30, timeWindow: '10 minutes' } } }, async (req) => {
    const [row] = await db.query('select stripe_customer from users where id = $1', [me(req).id]);
    if (config.billing && row?.stripe_customer) await readCustomer(ctx, row.stripe_customer as string).catch(down);
    const [now] = await db.query('select premium_until from users where id = $1', [me(req).id]);
    return { premium: isPremium(ctx, { premiumUntil: now!.premium_until }) };
  });

  app.post('/api/billing/checkout', { config: few }, async (req) => {
    const { plan } = check(z.object({ plan: z.enum(['monthly', 'yearly']) }), req.body);
    try {
      const { s, prices } = await till(ctx);
      const price = prices.get(plan)?.id;
      if (!price) throw new Problem(422, 'invalid', 'That plan isn’t available.');
      const u = me(req);
      const read = async () => (await db.query('select stripe_customer, stripe_subscription from users where id = $1', [u.id]))[0]!;
      let row = await read();
      if (row.stripe_customer) { await readCustomer(ctx, row.stripe_customer as string); row = await read(); }
      if (row.stripe_subscription) throw new Problem(409, 'already-premium', 'You already have a subscription. You can change it under Manage.');
      let customer = row.stripe_customer as string | null;
      if (customer) {
        // Close a checkout left open in another tab, so nobody can pay twice.
        for (const x of (await s.checkout.sessions.list({ customer, status: 'open', limit: 10 })).data) await s.checkout.sessions.expire(x.id).catch(() => undefined);
      } else {
        customer = (await s.customers.create({ email: u.email, metadata: { user: u.id } }, { idempotencyKey: `customer-${u.id}` })).id;
        await db.query('update users set stripe_customer = $2 where id = $1', [u.id, customer]);
      }
      const session = await s.checkout.sessions.create({ mode: 'subscription', customer, client_reference_id: u.id, line_items: [{ price, quantity: 1 }], allow_promotion_codes: true, success_url: `${config.APP_URL}/you/premium?paid=1`, cancel_url: `${config.APP_URL}/you/premium` });
      return { url: session.url };
    } catch (e) { req.log.error({ err: e }, 'checkout failed'); return down(e); }
  });

  app.post('/api/billing/portal', { config: few }, async (req) => {
    try {
      const s = await stripe(ctx);
      const [row] = await db.query('select stripe_customer from users where id = $1', [me(req).id]);
      if (!row?.stripe_customer) throw new Problem(409, 'no-subscription', 'There’s no subscription to manage yet.');
      // Stripe refuses to open this page until someone has chosen what it offers, so choose once.
      const [setup] = (await s.billingPortal.configurations.list({ active: true, limit: 1 })).data;
      const configuration = (setup ?? await s.billingPortal.configurations.create({ business_profile: { privacy_policy_url: `${config.APP_URL}/privacy`, terms_of_service_url: `${config.APP_URL}/terms` }, features: { payment_method_update: { enabled: true }, invoice_history: { enabled: true }, subscription_cancel: { enabled: true, mode: 'at_period_end' } } })).id;
      return { url: (await s.billingPortal.sessions.create({ customer: row.stripe_customer as string, configuration, return_url: `${config.APP_URL}/you/premium` })).url };
    } catch (e) { req.log.error({ err: e }, 'portal failed'); return down(e); }
  });

  // Stripe signs the exact bytes it sends, so this one route reads the body untouched.
  void app.register(async (raw) => {
    raw.removeAllContentTypeParsers();
    raw.addContentTypeParser('*', { parseAs: 'buffer' }, (_req, body, done) => { done(null, body); });
    raw.post('/api/billing/webhook', { config: { public: true, external: true } }, async (req) => {
      const { s, secret } = await till(ctx).catch(down);
      let event: Stripe.Event;
      try { event = s.webhooks.constructEvent(req.body as Buffer, String(req.headers['stripe-signature'] ?? ''), secret ?? ''); } catch { throw new Problem(400, 'bad-signature', 'Signature check failed.'); }
      if ((await db.query('select id from stripe_events where id = $1', [event.id])).length) return { received: true, repeat: true };
      if (event.type.startsWith('customer.subscription.')) {
        const { customer } = event.data.object as Stripe.Subscription;
        await readCustomer(ctx, typeof customer === 'string' ? customer : customer.id);
      }
      await db.query('insert into stripe_events (id, at) values ($1, $2) on conflict do nothing', [event.id, ctx.now()]);
      return { received: true };
    });
  });
};
