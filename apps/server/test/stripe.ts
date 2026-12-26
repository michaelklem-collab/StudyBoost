import type { IncomingMessage, ServerResponse } from 'node:http';

interface Obj { id: string; [k: string]: any }
interface Req { method?: string | undefined; url?: string | undefined; body: string }
/** A stand-in for Stripe that remembers what it was asked to make. Paying on its checkout page is one button and no card. */
export function fakeStripe(o: { now?: () => number; origin?: () => string } = {}) {
  const now = o.now ?? Date.now;
  const store: Record<string, Obj[]> = { prices: [], products: [], customers: [], webhook_endpoints: [], subscriptions: [], 'checkout/sessions': [], 'billing_portal/configurations': [] };
  let n = 0;
  const pay = (session: string): string | null => {
    const s = store['checkout/sessions']!.find((x) => x.id === session && x.status === 'open'); if (!s) return null;
    s.status = 'complete';
    const price = store.prices!.find((p) => p.id === s['line_items[0][price]'])!;
    const days = price.recurring.interval === 'year' ? 365 : 30;
    store.subscriptions!.push({ id: `sub_${++n}`, object: 'subscription', customer: s.customer, status: 'active', cancel_at_period_end: false, cancel_at: null, items: { data: [{ current_period_end: Math.floor(now() / 1000) + days * 86_400 }] } });
    return s.success_url as string;
  };
  const handle = (req: Req, res: ServerResponse<IncomingMessage>): boolean => {
    const at = new URL(req.url ?? '/', 'http://x'); const path = at.pathname.replace(/^\/v1\//, '');
    const json = (body: unknown, status = 200) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(body)); return true; };
    if (at.pathname.startsWith('/pay/')) {
      const id = at.pathname.slice(5);
      if (req.method === 'POST') { const to = pay(id); res.writeHead(to ? 303 : 410, to ? { location: to } : {}); res.end(); return true; }
      const s = store['checkout/sessions']!.find((x) => x.id === id);
      res.writeHead(200, { 'content-type': 'text/html' }); res.end(`<h1>Stand-in checkout</h1><form method="post"><button>Pay</button></form><a href="${s?.cancel_url}">Back</a>`); return true;
    }
    const kind = Object.keys(store).find((k) => path === k || path.startsWith(`${k}/`));
    if (path === 'billing_portal/sessions') return json({ id: 'bps', url: 'https://billing.stripe.com/x' });
    if (!kind) return false;
    const list = store[kind]!; const [id, action] = path.slice(kind.length + 1).split('/');
    const form = Object.fromEntries(new URLSearchParams(req.body)); const q = at.searchParams;
    if (id) {
      const it = list.find((x) => x.id === id);
      if (!it) return json({ error: { type: 'invalid_request_error', code: 'resource_missing', message: `No such ${kind}` } }, 404);
      if (action === 'expire') { it.status = 'expired'; return json(it); }
      if (req.method === 'DELETE') { if (kind === 'subscriptions') it.status = 'canceled'; else list.splice(list.indexOf(it), 1); return json(it); }
      return json(it);
    }
    if (req.method === 'GET') {
      if (kind === 'subscriptions' && !store.customers!.some((c) => c.id === q.get('customer'))) return json({ error: { type: 'invalid_request_error', code: 'resource_missing', message: 'No such customer' } }, 404);
      const want = (x: Obj) => (!q.get('customer') || x.customer === q.get('customer')) && (!q.get('lookup_keys[0]') || x.lookup_key === q.get('lookup_keys[0]')) && (!q.get('status') || q.get('status') === 'all' || x.status === q.get('status'));
      return json({ object: 'list', data: list.filter(want), has_more: false });
    }
    const it: Obj = { ...form, id: form.id ?? `${kind.replace(/\W/g, '_')}_${++n}` };
    if (kind === 'prices') { for (const x of list) if (x.lookup_key === form.lookup_key) delete x.lookup_key; Object.assign(it, { unit_amount: Number(form.unit_amount), recurring: { interval: form['recurring[interval]'] } }); }
    if (kind === 'webhook_endpoints') Object.assign(it, { secret: `whsec_${n}`, metadata: { madeBy: form['metadata[madeBy]'] } });
    if (kind === 'checkout/sessions') Object.assign(it, { status: 'open', url: `${o.origin?.() ?? 'https://checkout.stripe.com'}/pay/${it.id}` });
    list.push(it);
    // Real Stripe shows a webhook's secret only once, when it is made.
    if (kind === 'webhook_endpoints') list[list.length - 1] = { ...it, secret: undefined };
    return json(it);
  };
  return { store, pay, handle };
}
