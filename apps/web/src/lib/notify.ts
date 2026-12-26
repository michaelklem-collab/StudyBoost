import { noticeSetting, planReminders, quietAt, toDay, type NoticeKind } from '@tensile/core';
import { post, putTo } from './api.ts';
import { features, session } from './session.ts';
import { settings, watch } from './store.ts';
import { data } from './use.ts';

/** Reminders show from this device while the app is open, and arrive as push messages when it is closed and push is on. */
export const canNotify = () => !__PAGE__ && 'Notification' in window;
export const permission = () => (canNotify() ? Notification.permission : 'denied');
export const askPermission = async () => (canNotify() ? Notification.requestPermission() : 'denied');

export function notifyNow(kind: NoticeKind, title: string, body: string, url: string, tag: string) {
  if (permission() !== 'granted' || !noticeSetting(settings(), kind).on) return;
  void navigator.serviceWorker?.getRegistration().then((r) => { if (r) return r.showNotification(title, { body, tag, data: { url }, icon: '/icons/icon-192.png', badge: '/icons/badge-96.png' }); new Notification(title, { body, tag }); return undefined; }).catch(() => undefined);
}

let timers: ReturnType<typeof setTimeout>[] = [];
let sent = '';
function plan() {
  timers.forEach(clearTimeout); timers = [];
  if (permission() !== 'granted') return;
  const now = Date.now();
  const list = planReminders(data(), toDay(now), now);
  for (const r of list) if (r.at - now < 20 * 3_600_000) timers.push(setTimeout(() => { const d = new Date(); if (r.kind !== 'habits' && quietAt(settings().quiet, d.getHours() * 60 + d.getMinutes())) return; notifyNow(r.kind as NoticeKind, r.title, r.body, r.url, r.id); }, r.at - now));
  if (session.get().me && pushOn.on) { const key = JSON.stringify(list); if (key !== sent) { sent = key; putTo('/push/reminders', { reminders: list.slice(0, 200) }).catch(() => { sent = ''; }); } }
}
const pushOn = { on: false };
let queued: ReturnType<typeof setTimeout> | undefined;
export const replan = () => { clearTimeout(queued); queued = setTimeout(plan, 1500); };
export async function startNotices() {
  if (!canNotify()) return;
  const sub = await subscription();
  pushOn.on = !!sub;
  watch(null, replan); session.on(replan); setInterval(replan, 3_600_000); replan();
}
export const pushSupported = () => !__PAGE__ && 'serviceWorker' in navigator && 'PushManager' in window;
export const subscription = async () => (pushSupported() ? (await navigator.serviceWorker.getRegistration())?.pushManager.getSubscription() ?? null : null);
const bytes = (s: string) => Uint8Array.from(atob(s.replaceAll('-', '+').replaceAll('_', '/')), (c) => c.charCodeAt(0));
export async function enablePush() {
  const key = features().push;
  if (!key) throw new Error('This server doesn’t send push messages.');
  if (!session.get().me) throw new Error('Sign in first, so the server knows where to send them.');
  if ((await askPermission()) !== 'granted') throw new Error('Notifications are blocked. Allow them for this site in your browser settings.');
  const reg = await navigator.serviceWorker.ready;
  const sub = (await reg.pushManager.getSubscription()) ?? (await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) }));
  const j = sub.toJSON();
  await post('/push/subscribe', { endpoint: sub.endpoint, keys: j.keys, zone: Intl.DateTimeFormat().resolvedOptions().timeZone });
  pushOn.on = true; sent = ''; replan();
}
export async function disablePush() {
  const sub = await subscription();
  if (sub) { await post('/push/unsubscribe', { endpoint: sub.endpoint }).catch(() => undefined); await sub.unsubscribe(); }
  pushOn.on = false;
}
