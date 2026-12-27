import { decodeLine, Follower, guideById, haversine, newId, Pacer, RunCoach, summarise, TOP_SPEED, type ActivityType, type Fix, type RunTarget, type Stored } from '@tensile/core';
import { toActivity } from '@tensile/core/import/tracks.ts';
import { chime, haptic, keepAwake } from './device.ts';
import { heart } from './heart.ts';
import { kvGet, kvSet, tx } from './idb.ts';
import { trackClear } from './session.ts';
import { native, type Place } from './native.ts';
import { signal } from './signal.ts';
import { all, put, settings } from './store.ts';
import { say } from './voice.ts';

/** Where the phone says it is. It is shared by the page before a recording and the recording itself, so one is never waiting while the other has it. */
export interface Here { state: 'off' | 'looking' | 'ok' | 'blocked' | 'missing'; lat?: number; lon?: number; acc?: number; at?: number; /** The device said it can't find its position, which usually means location is switched off. */ lost?: boolean }
export const here = signal<Here>({ state: 'off' });
/** Readings vaguer than this mean the phone only shares roughly where it is. */
export const ROUGH = 500;
let users = 0; let watching: number | undefined; let unfollow: Promise<() => void> | undefined; let beat: ReturnType<typeof setInterval> | undefined; let heard = 0; let tries = 0; let allowed: PermissionStatus | undefined;

function listen() {
  if (native) { unfollow = native.follow(place, (blocked) => (blocked ? blockedNow() : lost())); unfollow.catch(lost); return; }
  // Exact first. If nothing comes for a while, every third try settles for a rougher position from Wi-Fi and phone masts.
  watching = navigator.geolocation.watchPosition((p) => place({ lat: p.coords.latitude, lon: p.coords.longitude, alt: p.coords.altitude, acc: p.coords.accuracy, at: p.timestamp, speed: p.coords.speed }), (e) => { if (e.code === 1) blockedNow(); else if (e.code === 2) lost(); }, { enableHighAccuracy: tries % 3 !== 2, maximumAge: 0, timeout: 30_000 });
}
const drop = () => { if (watching !== undefined) navigator.geolocation.clearWatch(watching); watching = undefined; void unfollow?.then((f) => f(), () => undefined); unfollow = undefined; };
const blockedNow = () => here.set((h) => ({ ...h, state: 'blocked' }));
const lost = () => here.set((h) => (h.state === 'blocked' || (h.at && Date.now() - heard < 10_000) ? h : { ...h, state: 'looking', lost: true }));
const again = () => { drop(); heard = Date.now(); listen(); };
/** Phones stop sending positions when the screen goes off, and some never start again by themselves. */
const seen = () => { if (document.visibilityState === 'visible' && users) { tries = 0; if (here.get().state === 'blocked') here.set({ state: 'looking' }); again(); } };
const check = () => { if (document.visibilityState !== 'visible' || here.get().state === 'blocked' || Date.now() - heard < 12_000) return; tries++; /* A phone that isn't moving may say nothing for a while, so one quiet spell is no reason to worry anyone. */ if (Date.now() - (here.get().at ?? 0) > 25_000) here.set((h) => ({ ...h, state: 'looking' })); if (native) heard = Date.now(); else again(); };
/** Starts looking for the phone's position, and keeps at it until the returned function is called. */
export function locate(): () => void {
  if (!native && !('geolocation' in navigator)) { here.set({ state: 'missing' }); return () => undefined; }
  if (!users++) {
    tries = 0; here.set({ state: 'looking' }); again(); beat = setInterval(check, 3000); document.addEventListener('visibilitychange', seen);
    void navigator.permissions?.query({ name: 'geolocation' }).then((p) => { allowed = p; p.onchange = () => { if (users && p.state !== 'denied') seen(); }; }).catch(() => undefined);
  }
  let on = true; return () => { if (!on) return; on = false; if (--users) return; drop(); clearInterval(beat); document.removeEventListener('visibilitychange', seen); if (allowed) allowed.onchange = null; here.set({ state: 'off' }); };
}
/** Whether looking for a position would go ahead without the browser asking first. */
export const alreadyAllowed = async () => { try { return !native && (await navigator.permissions.query({ name: 'geolocation' })).state === 'granted'; } catch { return false; } };

/** Records a route. Points are written to disk as they arrive, so a crash mid-run can be recovered. */
export interface Track { type: ActivityType; startedAt: number; state: 'on' | 'paused'; fixes: Fix[]; /** Paused milliseconds so far. */ held: number; pausedAt?: number; gps: boolean; target: RunTarget; /** The clock waits while the person stands still. */ wait: boolean; /** Seconds without a position, for instance with the screen off. */ gap?: number }
export const track = signal<Track | null>(null);
let follower: Follower | undefined; let coach: RunCoach | undefined; let turn: ReturnType<typeof setInterval> | undefined; let release: (() => void) | undefined; let wake: (() => void) | undefined; let shown = 0;
const save = (t: Track | null) => kvSet('track', t ? { ...t, fixes: [] } : undefined);

export const elapsed = (t: Track) => Math.max(0, ((t.pausedAt ?? Date.now()) - t.startedAt - t.held) / 1000);
let sums: { of: Fix[]; s: ReturnType<typeof summarise> } | undefined;
export const totals = (t: Track) => { if (sums?.of !== t.fixes) sums = { of: t.fixes, s: summarise(t.fixes) }; return sums.s; };
/** The time to show. When the clock waits for stops, it only counts moving, and never runs backwards. */
export function clock(t: Track): number {
  const all = elapsed(t); if (!t.wait || !t.fixes.length) return all;
  const now = Date.now() - t.held; const s = Math.max(0, (t.fixes[0]!.t - t.startedAt) / 1000) + totals(t).movingSec + (t.state === 'on' ? Math.min(4, Math.max(0, (now - t.fixes.at(-1)!.t) / 1000)) : 0); shown = Math.min(all, Math.max(shown, s)); return shown;
}
export const still = (t: Track) => t.wait && t.state === 'on' && t.fixes.length > 0 && Date.now() - t.held - t.fixes.at(-1)!.t > 8000;
/** The earlier run someone is racing, ready to be asked where it was at any moment. */
export function pacerOf(a: Stored<'activities'> | undefined): Pacer | undefined { if (!a?.line || !a.at) return undefined; const pts = decodeLine(a.line); return pts.length > 1 && pts.length === a.at.length ? new Pacer(pts, a.at, a.m) : undefined; }
let rivalOf: { id: string; p: Pacer | undefined } | undefined;
export const rival = (t: Track) => { if (t.target.kind !== 'race') return undefined; const { id } = t.target; if (rivalOf?.id !== id) rivalOf = { id, p: pacerOf(all('activities').find((a) => a.id === id)) }; return rivalOf.p; };

function place(p: Place) {
  heard = Date.now(); tries = 0; here.set({ state: 'ok', lat: p.lat, lon: p.lon, acc: p.acc, at: heard });
  const t = track.get(); if (!t?.gps || t.state === 'paused' || !follower) return;
  // Some browsers give the time in other units or from another starting point.
  const at = Math.abs(p.at - heard) < 10_000 ? p.at : heard; const bpm = heart.get(); const before = follower.raw.at(-1); const had = follower.raw.length;
  const f = { lat: p.lat, lon: p.lon, t: at - t.held, alt: p.alt, acc: p.acc, speed: p.speed ?? null, ...(bpm.bpm && Date.now() - (bpm.at ?? 0) < 8000 ? { hr: bpm.bpm } : {}) };
  if (follower.add(f) !== 'kept') return;
  const { fixes, raw } = follower; const last = raw.at(-1)!; const hole = before && last.t - before.t > 25_000 && haversine(before, last) > 30 ? Math.round((last.t - before.t) / 1000) : 0;
  track.set({ ...t, fixes, ...(hole ? { gap: (t.gap ?? 0) + hole } : {}) });
  // The readings are kept as they came, so a recording that was interrupted can be evened out again. Usually one is added. When the start turns out to have been wrong, or several are believed at once, all are written again.
  const one = raw.length === had + 1; void tx(['track'], 'readwrite', (s) => { if (one) s('track').add(last); else { s('track').clear(); for (const x of raw) s('track').add(x); } }).catch(() => undefined);
}
function speak() {
  const t = track.get(); if (!t || t.state !== 'on' || !coach) return;
  const x = coach.tick({ sec: clock(t), m: totals(t).m }); if (!x) return;
  if (x.bell) { chime('end'); haptic('done'); } if (settings().run.voice) say(x.text);
}
function run(t: Track, from?: { sec: number; m: number }) {
  follower ??= new Follower(TOP_SPEED[t.type] ?? 28); coach = new RunCoach(t.target, settings().units, { pace: t.gps, rival: rival(t), ...(from ? { from } : {}) });
  wake ??= keepAwake(); clearInterval(turn); turn = setInterval(speak, 1000); if (t.gps) release ??= locate();
}
export async function begin(type: ActivityType, gps: boolean, target: RunTarget = { kind: 'free' }) {
  if (track.get()) return;
  const t: Track = { type, startedAt: Date.now(), state: 'on', fixes: [], held: 0, gps, target, wait: gps && settings().run.wait && target.kind !== 'guide' && target.kind !== 'race' };
  shown = 0; track.set(t); run(t); await trackClear().catch(() => undefined); void save(t);
}
export const pause = () => {
  track.set((t) => { if (!t) return t; const n: Track = t.state === 'paused' ? { ...t, state: 'on', held: t.held + Date.now() - (t.pausedAt ?? Date.now()) } : { ...t, state: 'paused', pausedAt: Date.now() }; if (n.state === 'on') delete n.pausedAt; void save(n); return n; });
  const t = track.get(); if (t?.state === 'on') { wake ??= keepAwake(); if (t.gps) release ??= locate(); }
};
const stop = () => { clearInterval(turn); release?.(); release = undefined; wake?.(); wake = undefined; follower = undefined; coach = undefined; };
export function end(): string | null {
  const t = track.get(); if (!t) return null;
  const sec = Math.round(elapsed(t)); const moving = Math.round(clock(t)); const id = newId(); const far = t.fixes.length > 1; stop();
  const g = t.target.kind === 'guide' ? guideById(t.target.id) : undefined;
  if (sec >= 5) put('activities', id, { ...toActivity({ type: t.type, ...(g ? { name: g.name } : {}), fixes: t.fixes, startedAt: t.startedAt, sec, ...(far ? (t.wait ? { movingSec: moving } : {}) : { movingSec: sec }), source: far ? 'gps' : 'timer' }), ...(g ? { guide: g.id } : {}) });
  track.set(null); void save(null); void trackClear();
  return sec >= 5 ? id : null;
}
export const cancel = () => { stop(); track.set(null); void save(null); void trackClear(); };
/** Picks up a recording that was interrupted. */
export async function recover() {
  const k = await kvGet<Track>('track');
  if (!k || track.get()) return;
  const t: Track = { ...k, target: k.target ?? { kind: 'free' }, wait: k.wait ?? false };
  const raw = (await tx<Fix[]>(['track'], 'readonly', (s) => s('track').getAll() as IDBRequest<Fix[]>).catch(() => [])) ?? [];
  follower = new Follower(TOP_SPEED[t.type] ?? 28, raw); const { fixes } = follower; const lastSeen = raw.at(-1)?.t; const back: Track = { ...t, fixes, state: 'paused', pausedAt: t.pausedAt ?? (lastSeen ? lastSeen + t.held : Date.now()) };
  shown = 0; track.set(back); run(back, { sec: Math.max(1, clock(back)), m: totals(back).m });
}
