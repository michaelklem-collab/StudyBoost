import { existsSync } from 'node:fs';
import { buildApp } from './app.ts';
import { readConfig } from './config.ts';
import { openDb } from './db.ts';

if (existsSync('.env')) process.loadEnvFile('.env');

const config = readConfig();
const db = await openDb(config);
const app = await buildApp(config, db);
await app.listen({ port: config.PORT, host: config.HOST });
app.log.info(`Database: ${db.kind}. AI: ${config.ai ? 'on' : 'off, using the built-in coach'}. Payments: ${config.billing ? 'on' : config.STRIPE_SECRET_KEY ? 'off, because PRICE_MONTHLY, PRICE_YEARLY or APP_URL is missing' : 'off, everything unlocked'}. Email: ${config.mail ? 'on' : 'off'}.`);
if (config.production && !config.APP_URL?.startsWith('https:')) app.log.warn('APP_URL is not an https address. Cameras, notifications and secure cookies need https outside localhost.');

let stopping = false;
const stop = async (signal: string) => {
  if (stopping) return;
  stopping = true;
  app.log.info(`${signal} received, finishing open requests.`);
  setTimeout(() => process.exit(1), 10_000).unref();
  await app.close();
  await db.close();
  process.exit(0);
};
for (const s of ['SIGINT', 'SIGTERM'] as const) process.on(s, () => void stop(s));
