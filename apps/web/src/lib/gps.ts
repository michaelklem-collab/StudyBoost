import { acceptFix, newId, summarise, TOP_SPEED, type ActivityType, type Fix } from '@tensile/core';
import { toActivity } from '@tensile/core/import/tracks.ts';
import { keepAwake } from './device.ts';
import { heart } from './heart.ts';
import { kvGet, kvSet, tx } from './idb.ts';
import { trackClear } from './session.ts';
import { native, type Place } from './native.ts';
import { signal } from './signal.ts';
import { put } from './store.ts';
import { SETTINGS_PLACE } from './where.ts';

/** Records a route. Points are written to disk as they arrive, so a crash mid-run can be recovered. */
export interface Track { type: ActivityType; startedAt: number; state: 'waiting' | 'on' | 'paused'; fixes: Fix[]; /** Paused milliseconds so far. */ held: number; pausedAt?: number; acc?: number; error?: string; gps: boolean }
export const track = signal<Track | null>(null);
let watching: number | undefined; let unfollow: Promise<() => void> | undefined; let wake: (() => void) | undefined;
const save = (t: Track | null) => kvSet('track', t ? { ...t, fixes: [] } : undefined);

export const elapsed = (t: Track) => Math.max(0, ((t.pausedAt ?? Date.now()) - t.startedAt - t.held) / 1000);
function listen() {
  if (native) { unfollow = native.follow(place, problem); unfollow.catch(() => problem(false)); return; }
  if (!('geolocation' in navigator)) { track.set((t) => t && { ...t, gps: false, state: 'on', error: 'This device has no location sensor, so only time is recorded.' }); return; }
  watching = navigator.geolocation.watchPosition((p) => place({ lat: p.coords.latitude, lon: p.coords.longitude, alt: p.coords.altitude, acc: p.coords.accuracy, at: p.timestamp }), (e) => problem(e.code === 1), { enableHighAccuracy: true, maximumAge: 0, timeout: 20_000 });
}
function place(p: Place) {
  const t = track.get(); if (!t || t.state === 'paused') return;
  const bpm = heart.get();
  const f: Fix = { lat: p.lat, lon: p.lon, t: p.at - t.held, alt: p.alt, acc: p.acc, ...(bpm.bpm && Date.now() - (bpm.at ?? 0) < 8000 ? { hr: bpm.bpm } : {}) };
  const ok = acceptFix(t.fixes.at(-1), f, TOP_SPEED[t.type]);
  track.set({ ...t, state: 'on', gps: true, acc: p.acc, error: undefined as never, fixes: ok ? [...t.fixes, f] : t.fixes });
  if (ok) void tx(['track'], 'readwrite', (s) => { s('track').add(f); }).catch(() => undefined);
}
const problem = (blocked: boolean) => track.set((t) => t && { ...t, state: t.state === 'waiting' ? 'on' : t.state, gps: t.fixes.length > 0, error: blocked ? `Location is blocked, so only time is recorded. You can allow it in ${SETTINGS_PLACE}.` : 'Looking for a GPS signal. Time is still being recorded.' });
export async function begin(type: ActivityType, gps: boolean) {
  await trackClear();
  const t: Track = { type, startedAt: Date.now(), state: gps ? 'waiting' : 'on', fixes: [], held: 0, gps };
  track.set(t); void save(t); wake = keepAwake();
  if (gps) listen();
}
export const pause = () => track.set((t) => { if (!t) return t; const n = t.state === 'paused' ? { ...t, state: 'on' as const, held: t.held + Date.now() - (t.pausedAt ?? Date.now()) } : { ...t, state: 'paused' as const, pausedAt: Date.now() }; if (n.state === 'on') delete (n as Track).pausedAt; void save(n); return n; });
const stop = () => { if (watching !== undefined) navigator.geolocation.clearWatch(watching); watching = undefined; void unfollow?.then((f) => f(), () => undefined); unfollow = undefined; wake?.(); wake = undefined; };
export const liveStats = (t: Track) => { const s = summarise(t.fixes); return { ...s, sec: elapsed(t) }; };
export function end(): string | null {
  const t = track.get(); if (!t) return null;
  stop();
  const sec = Math.round(elapsed(t));
  const id = newId();
  if (sec >= 5) put('activities', id, toActivity({ type: t.type, fixes: t.fixes, startedAt: t.startedAt, sec, ...(t.fixes.length > 1 ? {} : { movingSec: sec }), source: t.fixes.length > 1 ? 'gps' : 'timer' }));
  track.set(null); void save(null); void trackClear();
  return sec >= 5 ? id : null;
}
export const cancel = () => { stop(); track.set(null); void save(null); void trackClear(); };
/** Picks up a recording that was interrupted. */
export async function recover() {
  const t = await kvGet<Track>('track');
  if (!t || track.get()) return;
  const fixes = (await tx<Fix[]>(['track'], 'readonly', (s) => s('track').getAll() as IDBRequest<Fix[]>).catch(() => [])) ?? [];
  const lastSeen = fixes.at(-1)?.t;
  track.set({ ...t, fixes, state: 'paused', pausedAt: t.pausedAt ?? (lastSeen ? lastSeen + t.held : Date.now()) });
  if (t.gps) listen();
}
