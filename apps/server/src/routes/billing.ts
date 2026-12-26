import type Stripe from 'stripe';
import { z } from 'zod';
import { isPremium, me, type Ctx, type Routes } from '../context.ts';
import { check, Problem } from '../problem.ts';

let client: Stripe | undefined;
async function stripe(ctx: Ctx): Promise<Stripe> {
  if (!ctx.config.billing) throw new Problem(501, 'billing-off', 'Payments aren’t set up on this server, so everything is unlocked for free.');
  if (!client) {
    const { default: S } = await import('stripe');
    const at = ctx.config.STRIPE_API ? new URL(ctx.config.STRIPE_API) : undefined;
    client = new S(ctx.config.STRIPE_SECRET_KEY!, { maxNetworkRetries: 2, timeout: 15_000, ...(at ? { host: at.hostname, port: at.port, protocol: at.protocol.replace(':', '') as 'http' | 'https' } : {}) });
  }
  return client;
}
/** For tests, which start several servers with different settings. */
export const resetStripe = (): void => { client = undefined; };

/** Paid until the end of the period, plus a day so a slow renewal doesn't lock anyone out. */
const paidUntil = (s: Stripe.Subscription): number => (['active', 'trialing', 'past_due'].includes(s.status) ? (Math.max(0, ...s.items.data.map((i) => i.current_period_end)) + 86_400) * 1000 : 0);

async function save(ctx: Ctx, s: Stripe.Subscription): Promise<void> {
  const customer = typeof s.customer === 'string' ? s.customer : s.customer.id;
  const until = paidUntil(s);
  const rows = await ctx.db.query('update users set premium_until = $2, stripe_subscription = $3 where stripe_customer = $1 returning id', [customer, until, until ? s.id : null]);
  if (rows[0]) await ctx.hub.send('sync', rows[0].id as string, 'account');
}

export async function cancelSubscription(ctx: Ctx, user: string): Promise<void> {
  const [u] = await ctx.db.query('select stripe_subscription from users where id = $1', [user]);
  if (!ctx.config.billing || !u?.stripe_subscription) return;
  try { await (await stripe(ctx)).subscriptions.cancel(u.stripe_subscription as string); } catch (e) {
    if ((e as { code?: string }).code === 'resource_missing') return;
    throw new Problem(502, 'billing-failed', 'Your subscription couldn’t be cancelled, so nothing was deleted. Try again in a moment.');
  }
}

export const billingRoutes: Routes = (app, ctx) => {
  const { db, config } = ctx;
  const PRICES = { monthly: config.STRIPE_PRICE_MONTHLY, yearly: config.STRIPE_PRICE_YEARLY };
  let plans: { at: number; list: { id: string; amount: number; currency: string; interval: string }[] } | undefined;

  /** Real prices from Stripe, so the app never shows a number that isn't what people pay. */
  app.get('/api/billing', async (req) => {
    const u = me(req);
    if (!config.billing) return { enabled: false, premium: true, plans: [], renews: null, manage: false };
    if (!plans || ctx.now() - plans.at > 3_600_000) {
      const s = await stripe(ctx);
      const list = await Promise.all(Object.entries(PRICES).filter(([, p]) => p).map(async ([id, p]) => { const price = await s.prices.retrieve(p!); return { id, amount: price.unit_amount ?? 0, currency: price.currency, interval: price.recurring?.interval ?? 'month' }; }));
      plans = { at: ctx.now(), list };
    }
    const [row] = await db.query('select premium_until, stripe_customer, stripe_subscription from users where id = $1', [u.id]);
    return { enabled: true, premium: isPremium(ctx, { premiumUntil: row!.premium_until }), plans: plans.list, renews: row!.premium_until || null, manage: Boolean(row!.stripe_customer) };
  });

  app.post('/api/billing/checkout', { config: { rateLimit: { max: 10, timeWindow: '10 minutes' } } }, async (req) => {
    const { plan } = check(z.object({ plan: z.enum(['monthly', 'yearly']) }), req.body);
    const price = PRICES[plan];
    const s = await stripe(ctx);
    if (!price) throw new Problem(422, 'invalid', 'That plan isn’t available.');
    const u = me(req);
    const [row] = await db.query('select stripe_customer, stripe_subscription from users where id = $1', [u.id]);
    if (row?.stripe_subscription) throw new Problem(409, 'already-premium', 'You already have a subscription. You can change it under Manage.');
    let customer = row?.stripe_customer as string | null;
    if (!customer) {
      customer = (await s.customers.create({ email: u.email, metadata: { user: u.id } }, { idempotencyKey: `customer-${u.id}` })).id;
      await db.query('update users set stripe_customer = $2 where id = $1', [u.id, customer]);
    }
    const session = await s.checkout.sessions.create({ mode: 'subscription', customer, client_reference_id: u.id, line_items: [{ price, quantity: 1 }], allow_promotion_codes: true, success_url: `${config.APP_URL}/you/premium?paid=1`, cancel_url: `${config.APP_URL}/you/premium` });
    return { url: session.url };
  });

  app.post('/api/billing/portal', async (req) => {
    const s = await stripe(ctx);
    const [row] = await db.query('select stripe_customer from users where id = $1', [me(req).id]);
    if (!row?.stripe_customer) throw new Problem(409, 'no-subscription', 'There’s no subscription to manage yet.');
    return { url: (await s.billingPortal.sessions.create({ customer: row.stripe_customer, return_url: `${config.APP_URL}/you/premium` })).url };
  });

  // Stripe signs the exact bytes it sends, so this one route reads the body untouched.
  void app.register(async (raw) => {
    raw.removeAllContentTypeParsers();
    raw.addContentTypeParser('*', { parseAs: 'buffer' }, (_req, body, done) => { done(null, body); });
    raw.post('/api/billing/webhook', { config: { public: true, external: true } }, async (req) => {
      const s = await stripe(ctx);
      let event: Stripe.Event;
      try { event = s.webhooks.constructEvent(req.body as Buffer, String(req.headers['stripe-signature'] ?? ''), config.STRIPE_WEBHOOK_SECRET!); } catch { throw new Problem(400, 'bad-signature', 'Signature check failed.'); }
      if ((await db.query('select id from stripe_events where id = $1', [event.id])).length) return { received: true, repeat: true };
      if (event.type.startsWith('customer.subscription.')) {
        // Events can arrive out of order, so read the current state instead of trusting the copy.
        const id = (event.data.object as Stripe.Subscription).id;
        const current = event.type === 'customer.subscription.deleted' ? { ...(event.data.object as Stripe.Subscription), status: 'canceled' as const } : await s.subscriptions.retrieve(id);
        await save(ctx, current);
      }
      await db.query('insert into stripe_events (id, at) values ($1, $2) on conflict do nothing', [event.id, ctx.now()]);
      return { received: true };
    });
  });
};
