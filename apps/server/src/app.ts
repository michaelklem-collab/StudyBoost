import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import compress from '@fastify/compress';
import cookie from '@fastify/cookie';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import serveStatic from '@fastify/static';
import { BRAND, LEGAL_PAGES, legalHtml, legalPage, type ApiError, type Config as PublicConfig } from '@tensile/core';
import Fastify, { type FastifyError, type FastifyInstance } from 'fastify';
import type { Config } from './config.ts';
import type { Ctx } from './context.ts';
import type { Db } from './db.ts';
import { Hub } from './hub.ts';
import { mailer, type Mailer } from './mail.ts';
import { Problem } from './problem.ts';
import { Pusher } from './push.ts';
import { aiRoutes } from './routes/ai.ts';
import { authRoutes, findUser } from './routes/auth.ts';
import { billingRoutes } from './routes/billing.ts';
import { calendarRoutes } from './routes/calendar.ts';
import { foodRoutes } from './routes/foods.ts';
import { pushRoutes } from './routes/push.ts';
import { socialRoutes } from './routes/social.ts';
import { syncRoutes } from './routes/sync.ts';

export const VERSION = '1.0.0';
export interface Options { now?: () => number; mail?: Mailer | null; logger?: boolean }

const findWeb = (config: Config): string | null => [config.WEB_DIR, fileURLToPath(new URL('../../web/dist', import.meta.url)), fileURLToPath(new URL('../public', import.meta.url))].find((d): d is string => Boolean(d) && existsSync(`${d}/index.html`)) ?? null;

/** Compares hosts the way browsers do, so a default port written out in full still matches. */
const sameHost = (origin: string, host: string): boolean => { const o = URL.parse(origin); return o !== null && URL.parse(`${o.protocol}//${host}`)?.host === o.host; };

export async function buildApp(config: Config, db: Db, options: Options = {}): Promise<FastifyInstance> {
  const app = Fastify({
    logger: options.logger === false ? false : { level: config.LOG_LEVEL, redact: ['req.headers.cookie', 'req.headers.authorization'], serializers: { req: (r) => ({ method: r.method, url: r.url?.replace(/(token=|calendar\/|invite=)[^&.]+/g, '$1…') }) } },
    trustProxy: config.TRUST_PROXY ? (_address: string, hop: number) => hop < config.TRUST_PROXY : false, bodyLimit: 128 * 1024, routerOptions: { maxParamLength: 200 },
  });
  const now = options.now ?? Date.now;
  const hub = new Hub(db);
  await hub.start();
  const push = await Pusher.create(config, db, now, app.log);
  const ctx: Ctx = { config, db, hub, push, now, mail: options.mail === undefined ? await mailer(config) : options.mail };
  app.addHook('onClose', async () => { hub.stop(); push.stop(); });
  app.addHook('preClose', async () => hub.stop());

  app.removeContentTypeParser('text/plain');
  await app.register(cookie);
  await app.register(helmet, {
    contentSecurityPolicy: { directives: {
      defaultSrc: ["'self'"], scriptSrc: ["'self'", "'wasm-unsafe-eval'"], styleSrc: ["'self'", "'unsafe-inline'"], imgSrc: ["'self'", 'data:', 'blob:', 'https://tile.openstreetmap.org'], fontSrc: ["'self'"], connectSrc: ["'self'"], mediaSrc: ["'self'", 'blob:'],
      workerSrc: ["'self'", 'blob:'], frameSrc: ['https://open.spotify.com', 'https://embed.music.apple.com', 'https://www.youtube-nocookie.com'], objectSrc: ["'none'"], baseUri: ["'self'"], formAction: ["'self'", 'https://checkout.stripe.com', 'https://billing.stripe.com'], frameAncestors: ["'none'"],
      upgradeInsecureRequests: config.APP_URL?.startsWith('https:') ? [] : null,
    } },
    crossOriginEmbedderPolicy: false, strictTransportSecurity: config.APP_URL?.startsWith('https:') ? { maxAge: 31_536_000 } : false, referrerPolicy: { policy: 'strict-origin-when-cross-origin' },
  });
  await app.register(compress, { threshold: 1024, encodings: ['br', 'gzip'], customTypes: /^text\/(?!event-stream)|(?:\+|\/)json(?:;|$)|(?:\+|\/)xml(?:;|$)|javascript|wasm|manifest|octet-stream/ }); // The last one is the 3D figure.
  app.addHook('onSend', async (_req, reply) => { void reply.header('permissions-policy', 'camera=(self), geolocation=(self), bluetooth=(self), screen-wake-lock=(self), microphone=(), payment=()'); });

  app.decorateRequest('user', null);
  app.decorateRequest('native', false);
  const nativeApps = new Set(config.NATIVE_ORIGINS);
  const allowed = new Set([...config.ALLOWED_ORIGINS, ...(config.APP_URL ? [new URL(config.APP_URL).origin] : [])]);
  app.addHook('onRequest', async (req, reply) => {
    if (!req.url.startsWith('/api/')) return;
    const { config: route } = req.routeOptions;
    req.native = nativeApps.has(req.headers.origin ?? '');
    if (req.native) {
      // Set on the raw response so that streamed answers carry it too. Cookies are never allowed across origins.
      reply.raw.setHeader('access-control-allow-origin', req.headers.origin!);
      void reply.header('vary', 'Origin');
      if (req.method === 'OPTIONS') return reply.headers({ 'access-control-allow-methods': 'GET, POST, PUT, DELETE', 'access-control-allow-headers': 'authorization, content-type', 'access-control-max-age': '600' }).code(204).send();
    }
    if (!['GET', 'HEAD', 'OPTIONS'].includes(req.method) && !route.external) {
      // Browsers always say where a request came from. Other sites must not act for a signed-in person.
      const { origin } = req.headers;
      const site = req.headers['sec-fetch-site'];
      const same = req.native || (origin ? allowed.has(origin) || sameHost(origin, req.host) : !site || site === 'same-origin' || site === 'none');
      if (!same) throw new Problem(403, 'wrong-origin', 'This request came from another site.');
    }
    req.user = await findUser(ctx, req);
    if (!req.user && !route.public && req.routeOptions.url) throw new Problem(401, 'signed-out', 'Please log in again.');
    return undefined;
  });
  await app.register(rateLimit, {
    global: true, max: 600, timeWindow: '1 minute', keyGenerator: (req) => req.user?.id ?? req.ip, allowList: (req) => !req.url.startsWith('/api/'),
    errorResponseBuilder: (_req, info) => new Problem(429, 'slow-down', `Too many tries. Wait ${info.after} and try again.`),
  });

  app.setErrorHandler((e: FastifyError | Problem, req, reply) => {
    const send = (status: number, body: ApiError) => reply.code(status).type('application/json').send(body);
    if (e instanceof Problem) return send(e.status, { error: e.code, message: e.message, ...(e.fields ? { fields: e.fields } : {}) });
    const status = 'statusCode' in e ? e.statusCode : undefined;
    if (status === 413) return send(413, { error: 'too-large', message: 'That’s too large to send.' });
    if (status && status < 500) return send(status, { error: 'bad-request', message: 'The server couldn’t read that request.' });
    req.log.error({ err: e }, 'request failed');
    return send(500, { error: 'server', message: 'Something went wrong on our side. Your data on this device is safe.' });
  });
  app.setNotFoundHandler((req, reply) => {
    const page = req.method === 'GET' && !req.url.startsWith('/api/') && !/\.\w{2,5}$/.test(req.url.split('?')[0]!);
    if (page && web) return reply.header('cache-control', 'no-cache').sendFile('index.html');
    return reply.code(404).type('application/json').send({ error: 'not-found', message: 'There’s nothing here.' } satisfies ApiError);
  });

  app.get('/api/health', { config: { public: true, rateLimit: false } }, async (_req, reply) => {
    try { await db.query('select 1 as ok'); return { ok: true, version: VERSION }; } catch { return reply.code(503).send({ ok: false }); }
  });
  app.get('/api/config', { config: { public: true } }, async (): Promise<PublicConfig> => ({
    features: { ai: config.ai, push: push.publicKey, billing: config.billing, email: ctx.mail !== null, usda: Boolean(config.USDA_API_KEY), offs: config.OFF_ENABLED }, minAge: config.MIN_AGE, version: VERSION,
  }));

  for (const routes of [authRoutes, syncRoutes, foodRoutes, aiRoutes, socialRoutes, pushRoutes, calendarRoutes, billingRoutes]) await routes(app, ctx);

  // Plain pages the app stores link to. They are built here so they work without the web app.
  for (const id of LEGAL_PAGES) app.get(`/${id}`, async (_req, reply) => reply.type('text/html; charset=utf-8').header('cache-control', 'public, max-age=3600').send(legalHtml(legalPage(id, { server: true, billing: config.billing, minAge: config.MIN_AGE }))));

  const web = findWeb(config);
  if (web) {
    await app.register(serveStatic, {
      root: web, wildcard: false, cacheControl: false, preCompressed: true,
      setHeaders: (res, path) => { res.header('cache-control', /\/assets\//.test(path) ? 'public, max-age=31536000, immutable' : 'no-cache'); },
    });
  } else app.log.warn(`No built web app found, so only the ${BRAND.name} API is available. Run "npm run build" first.`);
  if (config.NODE_ENV !== 'test') push.start();
  return app;
}
