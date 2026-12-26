import { noticeSetting, quietAt, settingsSchema, type Reminder } from '@tensile/core';
import { generateVAPIDKeys, sendNotification } from 'web-push';
import type { Config } from './config.ts';
import type { Db } from './db.ts';

interface Log { info: (o: object, m: string) => void; warn: (o: object, m: string) => void }
export interface Note { title: string; body: string; url: string; tag: string; kind: string }
interface Sub { endpoint: string; p256dh: string; auth: string; zone: string }

/** Reminders older than this are dropped rather than arriving late. */
const LATE = 15 * 60_000;

const minuteIn = (zone: string, now: number): number => {
  try {
    const p = new Intl.DateTimeFormat('en-GB', { timeZone: zone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).formatToParts(now);
    const get = (t: string) => Number(p.find((x) => x.type === t)?.value ?? 0);
    return get('hour') * 60 + get('minute');
  } catch { return 720; }
};

/** Sends notifications through the browser's own push service. */
export class Pusher {
  private timer: NodeJS.Timeout | undefined;
  private constructor(readonly publicKey: string, private privateKey: string, private subject: string, private db: Db, private now: () => number, private log: Log) {}

  /** Uses the keys from the settings, or makes a pair once and keeps it in the database. */
  static async create(config: Config, db: Db, now: () => number, log: Log): Promise<Pusher> {
    let keys = { publicKey: config.VAPID_PUBLIC_KEY ?? '', privateKey: config.VAPID_PRIVATE_KEY ?? '' };
    if (!keys.publicKey || !keys.privateKey) {
      const fresh = generateVAPIDKeys();
      await db.query('insert into app_secrets (name, value) values ($1, $2) on conflict (name) do nothing', ['vapid', JSON.stringify(fresh)]);
      const [row] = await db.query('select value from app_secrets where name = $1', ['vapid']);
      keys = JSON.parse(row!.value as string) as typeof keys;
    }
    const subject = config.VAPID_SUBJECT ?? (config.APP_URL?.startsWith('https:') ? config.APP_URL : 'https://localhost');
    return new Pusher(keys.publicKey, keys.privateKey, subject, db, now, log);
  }

  async send(user: string, note: Note, allow: (s: Sub) => boolean = () => true): Promise<number> {
    const subs = (await this.db.query<Sub>('select endpoint, p256dh, auth, zone from push_subscriptions where user_id = $1', [user])).filter(allow);
    const sent = await Promise.all(subs.map(async (s) => {
      try {
        await sendNotification({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }, JSON.stringify(note), { vapidDetails: { subject: this.subject, publicKey: this.publicKey, privateKey: this.privateKey }, TTL: 3600, urgency: 'normal', timeout: 10_000 });
        return 1;
      } catch (e) {
        const status = (e as { statusCode?: number }).statusCode;
        // The browser has unsubscribed, so stop trying.
        if (status === 404 || status === 410) await this.db.query('delete from push_subscriptions where endpoint = $1', [s.endpoint]);
        else this.log.warn({ status, cause: (e as Error).message }, 'push failed');
        return 0;
      }
    }));
    return sent.reduce<number>((a, b) => a + b, 0);
  }

  /** Something a friend did. Only sent if the person asked for these, and never in quiet hours. */
  async social(user: string, title: string, body: string, url: string): Promise<void> {
    const [row] = await this.db.query('select data from records where user_id = $1 and collection = $2 and id = $3', [user, 'settings', 'me']);
    const parsed = settingsSchema.safeParse(row?.data ?? {});
    if (!parsed.success || !noticeSetting(parsed.data, 'social').on) return;
    await this.send(user, { title, body, url, tag: 'social', kind: 'social' }, (s) => !quietAt(parsed.data.quiet, minuteIn(s.zone, this.now())));
  }

  /** Sends whatever is due. Taking rows out first means two servers never send the same one. */
  async tick(): Promise<number> {
    const now = this.now();
    const due = await this.db.query<Reminder & { user_id: string }>('delete from reminders where at <= $1 returning user_id, id, kind, title, body, at, url', [now]);
    const fresh = due.filter((r) => now - r.at < LATE);
    const sent = await Promise.all(fresh.map((r) => this.send(r.user_id, { title: r.title, body: r.body, url: r.url, tag: r.id, kind: r.kind })));
    return sent.reduce((a, b) => a + b, 0);
  }

  start(): void {
    this.timer = setInterval(() => { this.tick().catch((e: Error) => this.log.warn({ cause: e.message }, 'reminders failed')); }, 20_000);
    this.timer.unref();
  }
  stop(): void { clearInterval(this.timer); }
}
