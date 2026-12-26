import { fromFdc, fromOff, OFF_FIELDS, str, type FoundFood } from '@tensile/core/foods/lookup.ts';
import type { Config } from './config.ts';
import type { Db } from './db.ts';
import { Problem } from './problem.ts';

/** Keeps us inside the limits these free services ask for. */
class Budget {
  private left: number;
  private at = 0;
  constructor(private perMinute: number) { this.left = perMinute; }
  take(now: number): boolean {
    this.left = Math.min(this.perMinute, this.left + ((now - this.at) / 60_000) * this.perMinute);
    this.at = now;
    if (this.left < 1) return false;
    this.left -= 1;
    return true;
  }
}

type Json = Record<string, unknown>;
const DAY = 86_400_000;

export class FoodLookup {
  private products = new Budget(90);
  private searches = new Budget(9);
  private usda = new Budget(15);
  constructor(private config: Config, private db: Db, private now: () => number) {}

  private async get(url: string): Promise<{ status: number; body: Json }> {
    const res = await fetch(url, { headers: { 'user-agent': this.config.FOOD_USER_AGENT, accept: 'application/json' }, signal: AbortSignal.timeout(8000), redirect: 'follow' });
    const body = res.headers.get('content-type')?.includes('json') ? ((await res.json()) as Json) : {};
    return { status: res.status, body };
  }

  private async cached<T>(key: string, ttl: number, load: () => Promise<T>): Promise<T> {
    const [hit] = await this.db.query('select data, fetched_at from food_cache where key = $1', [key]);
    if (hit && this.now() - hit.fetched_at < ttl) return hit.data.v as T;
    try {
      const v = await load();
      await this.db.query('insert into food_cache (key, data, fetched_at) values ($1, $2::jsonb, $3) on conflict (key) do update set data = excluded.data, fetched_at = excluded.fetched_at', [key, JSON.stringify({ v }), this.now()]);
      return v;
    } catch (e) {
      // An old answer is better than none when the service is down.
      if (hit) return hit.data.v as T;
      throw e;
    }
  }

  async barcode(input: string): Promise<FoundFood | null> {
    const code = input.replace(/\D/g, '');
    if (code.length < 8 || code.length > 14) throw new Problem(422, 'bad-barcode', 'That doesn’t look like a product barcode.');
    return this.cached(`code:${code}`, 14 * DAY, async () => {
      let asked = false;
      if (this.config.OFF_ENABLED) {
        if (!this.products.take(this.now())) throw new Problem(503, 'busy', 'The food database is busy. Try again in a minute.');
        const r = await this.get(`${this.config.OFF_API}/api/v2/product/${code}.json?fields=${OFF_FIELDS}`);
        if (r.status !== 200 && r.status !== 404) throw new Problem(502, 'food-service', 'The food database didn’t answer. Try again, or add the food yourself.');
        asked = true;
        const food = r.body.product ? fromOff({ code, ...(r.body.product as Json) }) : null;
        if (food) return food;
      }
      if (this.config.USDA_API_KEY && this.usda.take(this.now())) {
        const r = await this.get(`${this.config.USDA_API}/foods/search?api_key=${encodeURIComponent(this.config.USDA_API_KEY)}&dataType=Branded&pageSize=5&query=${code}`);
        asked = true;
        const bare = code.replace(/^0+/, '');
        const match = ((r.body.foods ?? []) as Json[]).find((f) => str(f.gtinUpc).replace(/^0+/, '') === bare);
        const food = match ? fromFdc(match) : null;
        if (food) return food;
      }
      if (!asked) throw new Problem(501, 'foods-off', 'Barcode lookup is turned off on this server.');
      return null;
    });
  }

  /** Packaged foods by name. Each source can fail on its own without hiding the other. */
  async search(text: string): Promise<{ foods: FoundFood[]; partial: boolean }> {
    const q = text.trim().toLowerCase().replace(/\s+/g, ' ').slice(0, 80);
    const jobs: Promise<FoundFood[]>[] = [];
    if (this.config.OFF_ENABLED) {
      jobs.push(this.cached(`off:${q}`, 3 * DAY, async () => {
        if (!this.searches.take(this.now())) throw new Problem(503, 'busy', 'busy');
        const r = await this.get(`${this.config.OFF_SEARCH}/search?q=${encodeURIComponent(q)}&page_size=24&fields=${OFF_FIELDS}`);
        if (r.status !== 200) throw new Problem(502, 'food-service', 'unavailable');
        return ((r.body.hits ?? []) as Json[]).map(fromOff).filter((f): f is FoundFood => f !== null);
      }));
    }
    if (this.config.USDA_API_KEY) {
      jobs.push(this.cached(`fdc:${q}`, 7 * DAY, async () => {
        if (!this.usda.take(this.now())) throw new Problem(503, 'busy', 'busy');
        const r = await this.get(`${this.config.USDA_API}/foods/search?api_key=${encodeURIComponent(this.config.USDA_API_KEY!)}&dataType=Branded&pageSize=20&query=${encodeURIComponent(q)}`);
        if (r.status !== 200) throw new Problem(502, 'food-service', 'unavailable');
        return ((r.body.foods ?? []) as Json[]).map(fromFdc).filter((f): f is FoundFood => f !== null);
      }));
    }
    if (!jobs.length) throw new Problem(501, 'foods-off', 'Packaged food search is turned off on this server.');
    const done = await Promise.allSettled(jobs);
    if (done.every((d) => d.status === 'rejected')) throw new Problem(503, 'food-service', 'The packaged food database isn’t answering right now. You can still use the built-in foods or add your own.');
    const seen = new Set<string>();
    const foods = done.flatMap((d) => (d.status === 'fulfilled' ? d.value : [])).filter((f) => { const k = f.barcode?.replace(/^0+/, '') || `${f.name}|${f.brand}`.toLowerCase(); if (seen.has(k)) return false; seen.add(k); return true; });
    return { foods: foods.slice(0, 40), partial: done.some((d) => d.status === 'rejected') };
  }
}
