import type { Config, Features, Me } from '@tensile/core/api.ts';
import type { SyncResponse } from '@tensile/core/model/records.ts';
import { ApiFail, get, loadToken, post, setToken } from './api.ts';
import { openEvents } from './events.ts';
import { kvGet, kvSet, tx } from './idb.ts';
import { signal } from './signal.ts';
import { native } from './native.ts';
import * as store from './store.ts';
import { SERVER } from './where.ts';

/** Who is logged in, what the server offers, and keeping this device up to date with the account. */
export interface Session { ready: boolean; me: Me | null; config: Config | null; /** The account this device's data belongs to, even when logged out by the server. */ owner: string | null; expired: boolean }
export const session = signal<Session>({ ready: false, me: null, config: null, owner: null, expired: false });
export interface SyncState { state: 'off' | 'idle' | 'busy' | 'offline' | 'error'; pending: number; at?: number; rejected: { c: string; id: string; reason: string }[]; message?: string }
export const syncState = signal<SyncState>({ state: 'off', pending: 0, rejected: [] });
/** Things the server announced that aren't records: a new comment, a friend request. */
export const socialPing = signal(0);

const NONE: Features = { ai: false, push: null, billing: false, email: false, usda: false, offs: false };
export const features = (s: Session = session.get()): Features => s.config?.features ?? NONE;
export const useFeatures = () => features(session.use());
/** The stores only allow subscriptions sold through them, so the phone apps lock nothing and sell nothing. */

let cursor = 0;
let running: Promise<void> | undefined;
let again = false;
let timer: ReturnType<typeof setTimeout> | undefined;
let wait = 0;
let events: (() => void) | undefined;

export async function boot() {
  const [me, config, owner, cur] = await Promise.all([kvGet<Me>('me'), kvGet<Config>('config'), kvGet<string>('owner'), kvGet<number>('cursor')]);
  cursor = cur ?? 0;
  session.set({ ready: true, me: me ?? null, config: config ?? null, owner: owner ?? null, expired: false });
  if (!SERVER) return;
  // iPhones keep secure storage when an app is removed. A token without its data is left over from before.
  if (native) { if (owner) await loadToken(); else await setToken(null).catch(() => undefined); native.onActive((on) => { if (on) { wait = 0; void refresh(); } }); }
  store.onEdit(() => { syncState.set((s) => ({ ...s, pending: store.pending() })); soon(700); });
  addEventListener('online', () => { wait = 0; void refresh(); });
  addEventListener('offline', () => syncState.set((s) => (s.state === 'off' ? s : { ...s, state: 'offline' })));
  if (!native) document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible') { wait = 0; void refresh(); } });
  await refresh();
}

/** Asks the server who we are. A lost connection changes nothing. */
export async function refresh() {
  if (!SERVER) return;
  try {
    const [config, { me }] = await Promise.all([get<Config>('/config'), get<{ me: Me | null }>('/auth/me')]);
    void kvSet('config', config);
    session.set((s) => ({ ...s, config, me, expired: !me && s.owner !== null }));
    void kvSet('me', me ?? undefined);
    if (me) follow(); else unfollow();
    syncState.set((s) => ({ ...s, state: me ? s.state === 'off' ? 'idle' : s.state : 'off', pending: store.pending() }));
    if (me) await sync();
  } catch { syncState.set((s) => (session.get().me ? { ...s, state: 'offline', pending: store.pending() } : s)); if (session.get().me) soon(); }
}

function soon(ms?: number) {
  if (!session.get().me) return;
  if (ms === undefined) { wait = Math.min(120_000, wait ? wait * 2 : 3000); ms = wait * (0.8 + Math.random() * 0.4); }
  clearTimeout(timer);
  timer = setTimeout(() => void sync(), ms);
}

const round = async (changes: ReturnType<typeof store.queued>) => {
  const sentAt = Date.now();
  const r = await post<SyncResponse>('/sync', { cursor, changes }, { timeout: 45_000 });
  store.setSkew(Math.abs(r.now - (sentAt + Date.now()) / 2) > 2000 ? Math.round(r.now - (sentAt + Date.now()) / 2) : 0);
  store.acknowledge(changes);
  store.receive(r.changes);
  if (r.cursor !== cursor) { cursor = r.cursor; void kvSet('cursor', cursor); }
  if (r.rejected.length) syncState.set((s) => ({ ...s, rejected: [...s.rejected, ...r.rejected].slice(-50) }));
  return r.more;
};
const loop = async () => {
  syncState.set((s) => ({ ...s, state: 'busy' }));
  try {
    for (let i = 0; i < 400; i++) {
      const changes = store.queued(400, 3_000_000);
      const more = await round(changes);
      if (!more && !store.queued(1, 1).length) break;
    }
    wait = 0;
    syncState.set((s) => ({ ...s, state: 'idle', pending: store.pending(), at: Date.now(), message: undefined }));
  } catch (e) {
    const fail = e instanceof ApiFail ? e : null;
    if (fail?.status === 401) { session.set((s) => ({ ...s, me: null, expired: true })); unfollow(); syncState.set((s) => ({ ...s, state: 'off' })); void kvSet('me', undefined); return; }
    syncState.set((s) => ({ ...s, state: fail && !fail.offline ? 'error' : 'offline', pending: store.pending(), message: fail?.message }));
    soon();
  }
};
/** Sends what is waiting and fetches what is new. Only one tab does this at a time. */
export function sync(): Promise<void> {
  if (!SERVER || !session.get().me) return Promise.resolve();
  if (running) { again = true; return running; }
  running = (navigator.locks ? navigator.locks.request('sync', loop) : loop()).finally(() => { running = undefined; if (again) { again = false; soon(50); } });
  return running;
}

function follow() {
  events ??= openEvents((name, data) => {
    if (name === 'hello') void sync();
    else if (name === 'social') socialPing.set((n) => n + 1);
    else if (data === 'account') void refresh();
    else if (Number(data) > cursor) void sync();
  });
}
function unfollow() { events?.(); events = undefined; }

const claim = async (me: Me) => { await Promise.all([kvSet('owner', me.id), kvSet('me', me)]); session.set((s) => ({ ...s, me, owner: me.id, expired: false })); syncState.set((s) => ({ ...s, state: 'idle', rejected: [] })); };

interface Entry { me: Me; /** Only sent to the phone apps. */ token?: string }
interface WithCode extends Entry { recovery: string }
/** A recovery code that has just been made and still has to be shown. The server only keeps its hash. */
export const newRecovery = signal<string | null>(null);
export async function register(input: { email: string; password: string; name: string; birthYear: number }) {
  const { me, token, recovery } = await post<WithCode>('/auth/register', input);
  newRecovery.set(recovery);
  await setToken(token ?? null);
  if (store.hasSample()) await store.dropSample();
  store.setProfile({ birthYear: input.birthYear, ...(store.profile().name ? {} : { name: input.name }) });
  cursor = 0;
  store.queueAll();
  await claim(me);
  follow();
  await sync();
}
/** What to do with guest data that is already on this device when signing in to an existing account. */
export async function login(input: { email: string; password: string }, guest: 'merge' | 'discard') { await enter(await post<Entry>('/auth/login', input), guest); }
/** Chooses a new password with the recovery code, and signs in. The code is replaced by a new one. */
export async function recover(input: { email: string; code: string; password: string }, guest: 'merge' | 'discard') { const e = await post<WithCode>('/auth/recover', input); newRecovery.set(e.recovery); await enter(e, guest); }
async function enter({ me, token }: Entry, guest: 'merge' | 'discard') {
  const before = session.get().owner;
  await setToken(token ?? null);
  if (store.hasSample()) await store.dropSample();
  if ((before && before !== me.id) || (!before && guest === 'discard')) await store.clear();
  if (before !== me.id) {
    cursor = 0;
    await kvSet('cursor', 0);
    // The account's own profile and settings win over what was set up as a guest.
    if (!before && guest === 'merge') await adopt();
  }
  await claim(me);
  follow();
  await sync();
}
async function adopt() {
  const mine = store.everything().filter((x) => x.c !== 'profile' && x.c !== 'settings');
  const own = store.everything().filter((x) => x.c === 'profile' || x.c === 'settings');
  await store.clear({ photos: true });
  const taken = new Set<string>();
  for (let more = true; more;) {
    const r = await post<SyncResponse>('/sync', { cursor, changes: [] });
    store.receive(r.changes);
    r.changes.forEach((c) => taken.add(c.c));
    cursor = r.cursor; more = r.more;
  }
  store.receive([...mine, ...own.filter((x) => !taken.has(x.c))]);
  store.queueAll();
}
/** Signs out and takes the account's data off this device. */
export async function logout() {
  await sync().catch(() => undefined);
  await post('/auth/logout').catch(() => undefined);
  await forget();
}
export async function forget() {
  unfollow();
  await setToken(null).catch(() => undefined);
  const config = session.get().config;
  await store.clear();
  cursor = 0;
  if (config) await kvSet('config', config);
  session.set((s) => ({ ...s, me: null, owner: null, expired: false }));
  syncState.set({ state: 'off', pending: 0, rejected: [] });
}
export const setMe = (me: Me) => { void kvSet('me', me); session.set((s) => ({ ...s, me })); };
export const trackClear = () => tx(['track'], 'readwrite', (s) => { s('track').clear(); }).catch(() => undefined);
