import { randomBytes } from 'node:crypto';
import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import type { AddressInfo } from 'node:net';
import type { FastifyInstance, InjectOptions } from 'fastify';
import { buildApp, type Options } from '../src/app.ts';
import { readConfig } from '../src/config.ts';
import { openDb, type Db } from '../src/db.ts';

/** Set TEST_DATABASE_URL to run the same tests on a real Postgres server. */
const PG = process.env.TEST_DATABASE_URL;

export interface Running { app: FastifyInstance; db: Db; clock: { t: number }; close: () => Promise<void>; person: (name?: string, birthYear?: number) => Promise<Client>; guest: () => Client }

export async function start(env: Record<string, string> = {}, options: Options = {}): Promise<Running> {
  let url: string | undefined;
  let drop = async () => {};
  if (PG) {
    const { default: pg } = await import('pg');
    const name = `test_${randomBytes(6).toString('hex')}`;
    const admin = new pg.Client({ connectionString: PG });
    await admin.connect();
    await admin.query(`create database ${name}`);
    const u = new URL(PG); u.pathname = `/${name}`; url = u.toString();
    drop = async () => { await admin.query(`drop database ${name} with (force)`); await admin.end(); };
  }
  const clock = { t: Date.parse('2026-03-12T10:00:00Z') };
  const config = readConfig({ NODE_ENV: 'test', LOG_LEVEL: 'silent', DATA_DIR: 'memory://', SCRYPT_LOG_N: '10', OFF_ENABLED: 'false', ...(url ? { DATABASE_URL: url } : {}), ...env });
  const db = await openDb(config);
  const app = await buildApp(config, db, { now: () => clock.t, logger: false, ...options });
  await app.ready();
  let n = 0;
  const guest = () => new Client(app, `10.0.${Math.floor(++n / 250)}.${(n % 250) + 1}`);
  return {
    app, db, clock, guest,
    async person(name = `Person ${n + 1}`, birthYear = 1990) {
      const c = guest();
      const r = await c.post('/api/auth/register', { email: `p${n}@example.com`, password: 'correct horse battery', name, birthYear });
      if (r.status !== 200) throw new Error(`could not register: ${JSON.stringify(r.body)}`);
      c.id = r.body.me.id;
      c.email = r.body.me.email;
      return c;
    },
    async close() { await app.close(); await db.close(); await drop(); },
  };
}

// oxlint-disable-next-line typescript/no-explicit-any
export interface Reply { status: number; body: any; headers: Record<string, unknown>; text: string }
/** One browser: it keeps its cookies and sends the headers a browser would. */
export class Client {
  id = '';
  email = '';
  cookies: Record<string, string> = {};
  constructor(private app: FastifyInstance, readonly ip: string) {}

  async send(method: string, url: string, body?: unknown, headers: Record<string, string> = {}): Promise<Reply> {
    const r = await this.app.inject({ method: method as InjectOptions['method'], url, remoteAddress: this.ip, cookies: this.cookies, headers: { 'user-agent': 'Mozilla/5.0 (iPhone) CriOS/140 Safari/604', ...(method === 'GET' ? {} : { origin: 'http://localhost:80', host: 'localhost:80' }), ...headers }, ...(body === undefined ? {} : { payload: body as object }) } as InjectOptions);
    for (const c of r.cookies) { if (c.value && (c.maxAge === undefined || c.maxAge > 0)) this.cookies[c.name] = c.value; else delete this.cookies[c.name]; }
    let json: unknown = null;
    try { json = r.json(); } catch { /* not JSON */ }
    return { status: r.statusCode, body: json, headers: r.headers, text: r.body };
  }
  get(url: string) { return this.send('GET', url); }
  post(url: string, body: unknown = {}) { return this.send('POST', url, body); }
  put(url: string, body: unknown = {}) { return this.send('PUT', url, body); }
  del(url: string) { return this.send('DELETE', url); }
  cookie(): string { return Object.entries(this.cookies).map(([k, v]) => `${k}=${encodeURIComponent(v)}`).join('; '); }
}

export interface Fake { url: string; requests: { method: string; url: string; headers: IncomingMessage['headers']; body: string }[]; close: () => Promise<void> }
/** A stand-in for an outside service. */
export async function fake(handle: (req: Fake['requests'][number], res: ServerResponse) => void | Promise<void>, make: (l: (req: IncomingMessage, res: ServerResponse) => void) => Server = createServer): Promise<Fake> {
  const requests: Fake['requests'] = [];
  const server = make((req, res) => {
    const parts: Buffer[] = [];
    req.on('data', (c: Buffer) => parts.push(c));
    req.on('end', () => { const r = { method: req.method!, url: req.url!, headers: req.headers, body: Buffer.concat(parts).toString('latin1') }; requests.push(r); void handle(r, res); });
  });
  await new Promise<void>((ok) => { server.listen(0, '127.0.0.1', ok); });
  return { url: `http://127.0.0.1:${(server.address() as AddressInfo).port}`, requests, close: () => new Promise((ok) => { server.closeAllConnections(); server.close(() => ok()); }) };
}
export const json = (res: ServerResponse, body: unknown, status = 200): void => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(body)); };
