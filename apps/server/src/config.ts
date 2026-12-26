import { z } from 'zod';

const flag = z.enum(['true', 'false']).transform((v) => v === 'true');
const list = z.string().transform((v) => v.split(',').map((s) => s.trim()).filter(Boolean));

/** Every setting the server reads. Nothing is required to run it on one machine. */
const envSchema = z.object({
  NODE_ENV: z.string().default('development'),
  PORT: z.coerce.number().int().default(8080),
  HOST: z.string().default('0.0.0.0'),
  LOG_LEVEL: z.string().default('info'),
  /** The address people open, for links in emails, calendar feeds and payments. */
  APP_URL: z.url().transform((v) => v.replace(/\/+$/, '')).optional(),
  /** Extra origins allowed to send signed-in requests, for example a dev server. */
  ALLOWED_ORIGINS: list.default([]),
  /** Where the iPhone and Android apps load from. They sign in with a token instead of a cookie. */
  NATIVE_ORIGINS: list.default(['capacitor://localhost', 'https://localhost']),
  /** Set to the number of proxies in front of the server so rate limits see real addresses. */
  TRUST_PROXY: z.coerce.number().int().min(0).default(0),
  WEB_DIR: z.string().optional(),

  DATABASE_URL: z.string().optional(),
  DATABASE_SSL: flag.default(false),
  /** Where the built-in database keeps its files when DATABASE_URL is not set. */
  DATA_DIR: z.string().default('.data/db'),

  ANTHROPIC_API_KEY: z.string().optional(),
  ANTHROPIC_AUTH_TOKEN: z.string().optional(),
  ANTHROPIC_BASE_URL: z.string().optional(),
  /** Turn on when credentials come from an "ant auth login" profile instead of a key. */
  AI_ENABLED: flag.optional(),
  AI_MODEL: z.string().default('claude-opus-5-6'),
  AI_EFFORT: z.enum(['low', 'medium', 'high', 'xhigh', 'max']).default('medium'),
  AI_DAILY_FREE: z.coerce.number().int().default(20),
  AI_DAILY_PREMIUM: z.coerce.number().int().default(150),

  OFF_ENABLED: flag.default(true),
  OFF_API: z.string().default('https://world.openfoodfacts.org'),
  OFF_SEARCH: z.string().default('https://search.openfoodfacts.org'),
  /** Open Food Facts asks every app to identify itself. Add your own contact address here if you host this publicly. */
  FOOD_USER_AGENT: z.string().default('FitnessApp/1.0 (self-hosted)'),
  USDA_API_KEY: z.string().optional(),
  USDA_API: z.string().default('https://api.nal.usda.gov/fdc/v1'),

  VAPID_PUBLIC_KEY: z.string().optional(),
  VAPID_PRIVATE_KEY: z.string().optional(),
  VAPID_SUBJECT: z.string().optional(),

  STRIPE_SECRET_KEY: z.string().optional(),
  STRIPE_WEBHOOK_SECRET: z.string().optional(),
  STRIPE_PRICE_MONTHLY: z.string().optional(),
  STRIPE_PRICE_YEARLY: z.string().optional(),
  /** Or give the amounts, such as 7.99, and the server makes the prices in Stripe. */
  PRICE_MONTHLY: z.coerce.number().positive().optional(),
  PRICE_YEARLY: z.coerce.number().positive().optional(),
  CURRENCY: z.string().trim().toLowerCase().regex(/^[a-z]{3}$/, 'Use a three-letter code such as usd, eur or gbp.').default('usd'),
  STRIPE_API: z.string().optional(),

  SMTP_URL: z.string().optional(),
  MAIL_FROM: z.string().optional(),
  /** Where reports about posts are sent, if email is set up. */
  MODERATION_EMAIL: z.string().optional(),

  MIN_AGE: z.coerce.number().int().min(13).default(13),
  SCRYPT_LOG_N: z.coerce.number().int().min(10).max(20).default(15),
});

export type Config = z.infer<typeof envSchema> & { production: boolean; ai: boolean; billing: boolean; mail: boolean };

export function readConfig(env: Record<string, string | undefined> = process.env): Config {
  const filled = Object.fromEntries(Object.entries(env).filter(([, v]) => v !== undefined && v !== ''));
  const parsed = envSchema.safeParse(filled);
  if (!parsed.success) throw new Error(`These settings need fixing:\n${parsed.error.issues.map((i) => `  ${i.path.join('.')}: ${i.message}`).join('\n')}`);
  const c = parsed.data;
  const billing = Boolean(c.STRIPE_SECRET_KEY && c.APP_URL && (c.STRIPE_PRICE_MONTHLY || c.STRIPE_PRICE_YEARLY || c.PRICE_MONTHLY || c.PRICE_YEARLY));
  return {
    ...c, production: c.NODE_ENV === 'production', billing,
    ai: c.AI_ENABLED ?? Boolean(c.ANTHROPIC_API_KEY || c.ANTHROPIC_AUTH_TOKEN),
    mail: Boolean(c.SMTP_URL && c.MAIL_FROM && c.APP_URL),
  };
}
