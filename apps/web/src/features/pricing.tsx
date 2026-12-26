import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router';
import { Check, Crown, Lock } from 'lucide-react';
import type { Plan, Shop } from '@tensile/core';
import { Button, cx, Note, Segmented } from '../ui/kit.tsx';
import { get, post, problemText } from '../lib/api.ts';
import { session } from '../lib/session.ts';
import { SERVER } from '../lib/where.ts';

/** Stripe counts in the smallest unit, which isn't always a hundredth. */
export function money(amount: number, currency: string): string {
  const f = new Intl.NumberFormat(undefined, { style: 'currency', currency }); const digits = ['isk', 'ugx'].includes(currency) ? 2 : f.resolvedOptions().maximumFractionDigits!;
  const value = amount / 10 ** digits; return Number.isInteger(value) ? new Intl.NumberFormat(undefined, { style: 'currency', currency, minimumFractionDigits: 0 }).format(value) : f.format(value);
}
type State = { is: 'loading' | 'off' | 'down' } | { is: 'open'; shop: Shop };
/** What is for sale here. Never a price that Stripe hasn't confirmed. */
export function useShop(): State {
  const [s, set] = useState<State>({ is: SERVER ? 'loading' : 'off' });
  useEffect(() => { if (SERVER) get<Shop>('/billing/plans').then((shop) => set(shop.enabled && shop.plans.length ? { is: 'open', shop } : { is: 'off' })).catch(() => set({ is: session.get().config?.features.billing === false ? 'off' : 'down' })); }, []);
  return s;
}
/** Sends someone to pay on Stripe's own page, by way of an account if they don't have one yet. */
export function useCheckout() {
  const { me } = session.use(); const go = useNavigate(); const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  const pay = async (plan: Plan['id']) => {
    if (!me) { void go(`/you/account?plan=${plan}`); return; }
    setBusy(true); setErr('');
    try { location.assign((await post<{ url: string }>('/billing/checkout', { plan })).url); } catch (e) { setErr(problemText(e)); setBusy(false); }
  };
  return { pay, busy, err };
}
export const extras = (ai: Shop['ai']) => [...(ai ? [`${ai.premium} AI requests a day instead of ${ai.free}: coach, meal photos and labels`, 'A weekly report written for you by Claude'] : []), 'Trends over six months and a year'];
const FREE = ['Programmes that adapt to your results', '326 exercises with moving demonstrations', 'Food, water, sleep and habit logging', '69 recipes, a week planner and a grocery list', 'Goals, records and the weekly report', __PAGE__ ? 'Your data is yours to export' : 'Works offline, and your data is yours to export'];

const Tick = ({ children, dark }: { children: string; dark?: boolean }) => <li className="flex gap-3"><Check size={19} strokeWidth={2.6} className={cx('mt-0.5', dark ? 'opacity-70' : 'text-fuel-t')} aria-hidden />{children}</li>;
/** Choosing a plan and paying for it. The button says exactly what will be charged. */
export function Buy({ shop, className }: { shop: Shop; className?: string }) {
  const [id, setId] = useState<Plan['id']>(shop.plans.some((p) => p.id === 'yearly') ? 'yearly' : 'monthly'); const { pay, busy, err } = useCheckout();
  const plan = shop.plans.find((p) => p.id === id) ?? shop.plans[0]!; const month = shop.plans.find((p) => p.id === 'monthly'); const year = shop.plans.find((p) => p.id === 'yearly');
  const saved = month && year && month.currency === year.currency ? Math.floor((1 - year.amount / (month.amount * 12)) * 100) : 0;
  return <div className={cx('grid gap-4', className)}>
    {month && year && <Segmented label="How often to pay" value={plan.id} onChange={setId} options={[{ id: 'monthly', label: 'Monthly' }, { id: 'yearly', label: saved > 0 ? `Yearly, ${saved}% less` : 'Yearly' }]} />}
    <p><span className="big text-5xl">{money(plan.amount, plan.currency)}</span> <span className="text-ink2">a {plan.interval}</span></p>
    <Button look="main" size="lg" wide busy={busy} onClick={() => void pay(plan.id)}>Get Premium</Button>
    {err && <Note tone="bad">{err}</Note>}
    <p className="flex gap-2 text-[0.8125rem] text-ink2"><Lock size={15} className="mt-0.5" aria-hidden /><span>You pay on Stripe’s secure page, and we never see your card. Renews every {plan.interval}. Cancel any time.</span></p>
  </div>;
}
export function Pricing({ start }: { start: () => void }) {
  const s = useShop(); const { me } = session.use();
  return <div className="grid gap-4 md:grid-cols-2">
    <section aria-label="Free plan" className="face flex flex-col gap-6 rounded-[1.75rem] p-6 sm:p-8"><div><h3 className="text-2xl">Free</h3><p className="mt-2 text-ink2">Everything you need to train, eat and recover well. It stays free.</p></div><ul className="grid gap-3">{FREE.map((x) => <Tick key={x}>{x}</Tick>)}</ul><Button look="soft" size="lg" className="mt-auto" onClick={start}>Start free</Button></section>
    <section aria-label="Premium plan" className="relative flex flex-col gap-6 overflow-hidden rounded-[1.75rem] bg-raise p-6 shadow-lift sm:p-8"><div className="absolute inset-x-0 top-0 h-2" style={{ background: 'var(--heat)' }} /><div><h3 className="flex items-center gap-2 text-2xl">Premium <Crown size={22} className="text-sun-t" aria-hidden /></h3><p className="mt-2 text-ink2">Everything in Free, and more from your coach.</p></div>
      <ul className="grid gap-3">{(s.is === 'open' ? extras(s.shop.ai) : ['A larger daily allowance for the AI coach, meal photos and labels', 'A weekly report written for you by Claude', 'Trends over six months and a year']).map((x) => <Tick key={x}>{x}</Tick>)}</ul>
      <div className="mt-auto">{s.is === 'open' ? (me?.premium ? <Button size="lg" wide to="/you/premium">You have Premium</Button> : <Buy shop={s.shop} />) : s.is === 'loading' ? <p className="text-ink3">Loading prices…</p> : s.is === 'down' ? <Note>Prices couldn’t be loaded just now. Everything free still works, so start there and upgrade later.</Note> : <Note><strong className="text-ink">Not on sale yet.</strong> Until it is, nothing is locked.</Note>}</div></section>
  </div>;
}
