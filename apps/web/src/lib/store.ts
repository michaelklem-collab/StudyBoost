import { useCallback, useSyncExternalStore } from 'react';
import { COLLECTION_NAMES, defaultProfile, defaultSettings, ME, parseRecord, type Change, type CollectionName, type Profile, type RecordOf, type Settings, type Stored } from '@tensile/core/model/records.ts';
import { SAMPLE } from '@tensile/core/model/sample.ts';
import { available, kvGet, kvSet, tx } from './idb.ts';

/**
 * Every record lives in memory and is mirrored to IndexedDB, so the app never waits for a network or a disk.
 * Edits are queued in the outbox until the server confirms them. The last edit to a record wins.
 */
type Key = string;
const keyOf = (c: CollectionName, id: string): Key => `${c}/${id}`;
const split = (k: Key): [CollectionName, string] => { const i = k.indexOf('/'); return [k.slice(0, i) as CollectionName, k.slice(i + 1)]; };

const rows = new Map(COLLECTION_NAMES.map((c) => [c, new Map<string, Stored<CollectionName>>()]));
/** When each record was last edited, including deleted ones. */
const times = new Map<Key, number>();
const outbox = new Map<Key, number>();
const lists = new Map<CollectionName, readonly Stored<CollectionName>[]>();
const versions = new Map<CollectionName, number>();
const watchers = new Set<{ cs: ReadonlySet<CollectionName> | null; fn: () => void }>();
const edits = new Set<() => void>();
const tab = Math.random().toString(36).slice(2);
const channel = typeof BroadcastChannel === 'undefined' ? null : new BroadcastChannel('app-data');

export const status = { persistent: true };
let skew = 0;
let last = 0;
/** Edit times follow the server's clock when it is known and never go backwards on one device. */
const stamp = () => (last = Math.max(Math.round(Date.now() + skew), last + 1));
export const setSkew = (ms: number) => { skew = ms; void kvSet('skew', ms); };

const announce = (cs: ReadonlySet<CollectionName>) => {
  for (const c of cs) { lists.delete(c); versions.set(c, (versions.get(c) ?? 0) + 1); }
  for (const w of [...watchers]) if (!w.cs || [...cs].some((c) => w.cs!.has(c))) w.fn();
};
const place = (ch: Change) => {
  times.set(keyOf(ch.c, ch.id), ch.t);
  if (ch.d === null) rows.get(ch.c)!.delete(ch.id);
  else rows.get(ch.c)!.set(ch.id, { ...(ch.d as RecordOf<CollectionName>), id: ch.id });
};
const save = (changes: readonly Change[], queue: boolean) => tx(['records', 'outbox'], 'readwrite', (s) => {
  for (const ch of changes) {
    const k = keyOf(ch.c, ch.id);
    s('records').put({ t: ch.t, d: ch.d }, k);
    if (queue) s('outbox').put(ch.t, k);
  }
}).catch(() => { status.persistent = false; announce(new Set(['settings'])); });

let loading: Promise<void> | undefined;
/** Reads everything from disk. Called once, before the first render. */
export const load = (): Promise<void> => (loading ??= (async () => {
  if (!(await available())) { status.persistent = false; return; }
  const read = async <T,>(store: 'records' | 'outbox'): Promise<[string, T][]> => {
    const [keys, values] = await Promise.all([tx<IDBValidKey[]>([store], 'readonly', (s) => s(store).getAllKeys()), tx<T[]>([store], 'readonly', (s) => s(store).getAll())]);
    return (keys ?? []).map((k, i) => [String(k), values![i]!]);
  };
  const [saved, queued, s] = await Promise.all([read<{ t: number; d: unknown }>('records'), read<number>('outbox'), kvGet<number>('skew')]);
  skew = s ?? 0;
  for (const [k, { t, d }] of saved) {
    const [c, id] = split(k);
    if (!rows.has(c)) continue;
    // Filling in defaults here means records from older versions never need special cases.
    try { place({ c, id, t, d: d === null ? null : parseRecord(c, d) }); last = Math.max(last, t); } catch { /* Unreadable record: leave it on disk and skip it. */ }
  }
  for (const [k, t] of queued) outbox.set(k, t);
  announce(new Set(COLLECTION_NAMES));
})().catch(() => { status.persistent = false; }));

channel?.addEventListener('message', (e: MessageEvent<{ from: string; changes?: Change[]; sent?: [Key, number][]; queued?: boolean; cleared?: boolean }>) => {
  const m = e.data;
  if (m.from === tab) return;
  if (m.cleared) { location.reload(); return; }
  if (m.sent) for (const [k, t] of m.sent) if (outbox.get(k) === t) outbox.delete(k);
  if (m.changes) {
    const newer = m.changes.filter((ch) => ch.t >= (times.get(keyOf(ch.c, ch.id)) ?? 0));
    newer.forEach((ch) => { place(ch); if (m.queued) outbox.set(keyOf(ch.c, ch.id), ch.t); });
    announce(new Set(newer.map((ch) => ch.c)));
  }
  edits.forEach((f) => f());
});

/** Saves several edits at once. Throws if a record isn't valid, before anything changes. */
export function commit(edit: readonly { c: CollectionName; id: string; d: unknown }[]) {
  if (!edit.length) return;
  const changes = edit.map((e): Change => ({ c: e.c, id: e.id, t: stamp(), d: e.d === null ? null : parseRecord(e.c, e.d) }));
  for (const ch of changes) { place(ch); outbox.set(keyOf(ch.c, ch.id), ch.t); }
  announce(new Set(changes.map((x) => x.c)));
  void save(changes, true);
  channel?.postMessage({ from: tab, changes, queued: true });
  edits.forEach((f) => f());
}
export const put = <C extends CollectionName>(c: C, id: string, d: RecordOf<C>) => commit([{ c, id, d }]);
export const patch = <C extends CollectionName>(c: C, id: string, d: Partial<RecordOf<C>>) => { const now = one(c, id); if (now) commit([{ c, id, d: { ...now, ...d } }]); };
/** Deletes a record and returns a function that puts it back. */
export const remove = <C extends CollectionName>(c: C, id: string): (() => void) => {
  const before = one(c, id);
  commit([{ c, id, d: null }]);
  return () => { if (before) commit([{ c, id, d: before }]); };
};

export const one = <C extends CollectionName>(c: C, id: string): Stored<C> | undefined => rows.get(c)!.get(id) as Stored<C> | undefined;
export const all = <C extends CollectionName>(c: C): readonly Stored<C>[] => {
  let l = lists.get(c);
  if (!l) lists.set(c, (l = [...rows.get(c)!.values()]));
  return l as readonly Stored<C>[];
};
const PROFILE: Stored<'profile'> = { ...defaultProfile(), id: ME };
/** Miles, pounds and Sunday weeks where people expect them. */
const guessed = (): Settings => {
  const s = defaultSettings();
  const region = typeof navigator === 'undefined' ? '' : (navigator.language.split('-')[1] ?? '').toUpperCase();
  return { ...s, ...(['US', 'LR', 'MM'].includes(region) ? { units: 'imperial' as const, bar: { kg: 20.41, plates: [20.41, 15.88, 11.34, 4.54, 2.27, 1.13] } } : {}), ...(['US', 'CA', 'MX', 'BR', 'JP', 'KR', 'IN', 'IL', 'ZA'].includes(region) ? { firstDay: 6 as const } : {}) };
};
const SETTINGS: Stored<'settings'> = { ...guessed(), id: ME };
export const profile = (): Profile => one('profile', ME) ?? PROFILE;
export const settings = (): Settings => one('settings', ME) ?? SETTINGS;
const bare = <T extends object>(r: T): Omit<T, 'id'> => { const { id: _, ...rest } = r as T & { id?: string }; return rest as Omit<T, 'id'>; };
export const setProfile = (d: Partial<Profile>) => commit([{ c: 'profile', id: ME, d: { ...bare(profile()), ...d } }]);
export const setSettings = (d: Partial<Settings>) => commit([{ c: 'settings', id: ME, d: { ...bare(settings()), ...d } }]);

/* Reading from components */
export const watch = (cs: readonly CollectionName[] | null, fn: () => void) => { const w = { cs: cs && new Set(cs), fn }; watchers.add(w); return () => { watchers.delete(w); }; };
export const version = (c: CollectionName) => versions.get(c) ?? 0;
export const useAll = <C extends CollectionName>(c: C): readonly Stored<C>[] => useSyncExternalStore(useCallback((f) => watch([c], f), [c]), () => all(c));
export const useOne = <C extends CollectionName>(c: C, id: string | undefined): Stored<C> | undefined => useSyncExternalStore(useCallback((f) => watch([c], f), [c]), () => (id === undefined ? undefined : one(c, id)));
export const useProfile = (): Profile => useOne('profile', ME) ?? PROFILE;
export const useSettings = (): Settings => useOne('settings', ME) ?? SETTINGS;

/* For the sync engine */
export const onEdit = (f: () => void) => { edits.add(f); return () => { edits.delete(f); }; };
export const pending = () => [...outbox.keys()].filter((k) => !split(k)[1].startsWith(SAMPLE)).length;
export const queued = (max: number, maxChars: number): Change[] => {
  const out: Change[] = [];
  let size = 0;
  for (const [k, t] of outbox) {
    const [c, id] = split(k);
    if (id.startsWith(SAMPLE)) continue;
    const row = one(c, id);
    const ch: Change = { c, id, t, d: row ? bare(row) : null };
    size += JSON.stringify(ch).length;
    if (out.length && (out.length >= max || size > maxChars)) break;
    out.push(ch);
  }
  return out;
};
export function acknowledge(sent: readonly Change[]) {
  const done = sent.map((ch): [Key, number] => [keyOf(ch.c, ch.id), ch.t]).filter(([k, t]) => outbox.get(k) === t);
  done.forEach(([k]) => outbox.delete(k));
  void tx(['outbox'], 'readwrite', (s) => done.forEach(([k]) => s('outbox').delete(k))).catch(() => undefined);
  channel?.postMessage({ from: tab, sent: done });
}
/** Takes edits made elsewhere, unless there is a newer one here that is still waiting to go up. */
export function receive(changes: readonly Change[]) {
  const good: Change[] = [];
  for (const ch of changes) {
    const k = keyOf(ch.c, ch.id);
    if (!rows.has(ch.c) || (times.get(k) ?? -1) >= ch.t) continue;
    try { good.push({ ...ch, d: ch.d === null ? null : parseRecord(ch.c, ch.d) }); outbox.delete(k); } catch { /* Written by a newer version of the app. */ }
  }
  if (!good.length) return;
  good.forEach(place);
  announce(new Set(good.map((x) => x.c)));
  void save(good, false);
  void tx(['outbox'], 'readwrite', (s) => good.forEach((ch) => s('outbox').delete(keyOf(ch.c, ch.id)))).catch(() => undefined);
  channel?.postMessage({ from: tab, changes: good });
}
/** Queues every record on this device for upload, for when a guest makes an account. */
export function queueAll() {
  for (const [c, m] of rows) for (const id of m.keys()) { const k = keyOf(c, id); if (!id.startsWith(SAMPLE)) outbox.set(k, times.get(k) ?? stamp()); }
  const list = [...outbox];
  void tx(['outbox'], 'readwrite', (s) => list.forEach(([k, t]) => s('outbox').put(t, k))).catch(() => undefined);
  edits.forEach((f) => f());
}
/** True when there is something here worth keeping. */
export const hasOwnData = () => profile().onboardedAt !== undefined && COLLECTION_NAMES.some((c) => c !== 'settings' && [...rows.get(c)!.keys()].some((id) => !id.startsWith(SAMPLE)));
export const everything = (): Change[] => [...rows].flatMap(([c, m]) => [...m.values()].map((r): Change => ({ c, id: r.id, t: times.get(keyOf(c, r.id)) ?? 0, d: bare(r) })));

/* Sample data stays on this device: it is never queued for the account. */
export const hasSample = () => COLLECTION_NAMES.some((c) => [...rows.get(c)!.keys()].some((id) => id.startsWith(SAMPLE)));
export async function addSample(changes: readonly Change[]) {
  await kvSet('own-profile', one('profile', ME) ?? null);
  await save(changes, false);
  changes.forEach(place);
  announce(new Set(changes.map((x) => x.c)));
  channel?.postMessage({ from: tab, changes });
}
/** Takes every sample record out again and puts the person's own profile back. */
export async function dropSample() {
  const gone = [...rows].flatMap(([c, m]) => [...m.keys()].filter((id) => id.startsWith(SAMPLE)).map((id): Change => ({ c, id, t: 0, d: null })));
  gone.forEach((ch) => { rows.get(ch.c)!.delete(ch.id); times.delete(keyOf(ch.c, ch.id)); outbox.delete(keyOf(ch.c, ch.id)); });
  announce(new Set(gone.map((x) => x.c)));
  await tx(['records', 'outbox'], 'readwrite', (s) => gone.forEach((ch) => { s('records').delete(keyOf(ch.c, ch.id)); s('outbox').delete(keyOf(ch.c, ch.id)); })).catch(() => undefined);
  const own = await kvGet<Stored<'profile'> | null>('own-profile');
  commit([{ c: 'profile', id: ME, d: own ? bare(own) : null }]);
  await kvSet('own-profile', undefined);
}

const wipes = new Set<() => Promise<unknown>>();
/** For anything that keeps its own copy of the logs. Wiping waits for it. */
export const onWipe = (f: () => Promise<unknown>) => { wipes.add(f); };
/** Wipes this device. */
export async function clear(keep: { photos?: boolean } = {}) {
  // Other copies go first. If the app is closed half way, what is left is still here to be deleted, not hidden in a copy that comes back.
  await Promise.all([...wipes].map((f) => f()));
  await tx(['records', 'outbox', 'kv', 'photos', 'meals', 'track'], 'readwrite', (s) => { s('records').clear(); s('outbox').clear(); s('kv').clear(); s('track').clear(); if (!keep.photos) { s('photos').clear(); s('meals').clear(); } }).catch(() => undefined);
  // The screens change only now, so nobody is told their data is gone before it is.
  for (const m of rows.values()) m.clear();
  times.clear(); outbox.clear(); last = 0;
  announce(new Set(COLLECTION_NAMES));
  channel?.postMessage({ from: tab, cleared: true });
}
