/// <reference lib="webworker" />
/** Keeps the whole app on the device so it opens without a connection. API calls always go to the network. */
declare const __FILES__: { url: string; rev: string }[];
declare const __BUILD__: string;
const sw = self as unknown as ServiceWorkerGlobalScope;
const CACHE = `app-${__BUILD__}`;
/** Large files most people never need. They are kept from the first time they are used. */
const LATER = new Set(['/data/dishes.bin', '/pose/pose.task', '/pose/vision.js', '/pose/vision.wasm']);

sw.addEventListener('install', (e) => e.waitUntil((async () => {
  const cache = await caches.open(CACHE);
  // Unchanged files are copied from the last version, so an update downloads only what changed.
  const old = await Promise.all((await caches.keys()).filter((k) => k.startsWith('app-') && k !== CACHE).map((k) => caches.open(k)));
  await Promise.all(__FILES__.map(async ({ url, rev }) => {
    const key = `${url}?rev=${rev}`;
    for (const o of old) { const hit = await o.match(key); if (hit) { await cache.put(key, hit); return; } }
    if (LATER.has(url)) return;
    const r = await fetch(url, { cache: 'no-cache' }); if (!r.ok) throw new Error(url);
    await cache.put(key, r);
  }));
})()));
sw.addEventListener('activate', (e) => e.waitUntil((async () => { for (const k of await caches.keys()) if (k.startsWith('app-') && k !== CACHE) await caches.delete(k); await sw.clients.claim(); })()));
sw.addEventListener('message', (e) => { if (e.data === 'update') void sw.skipWaiting(); });

const REV = new Map(__FILES__.map((f) => [f.url, f.rev]));
sw.addEventListener('fetch', (e) => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin || u.pathname.startsWith('/api/')) return;
  const path = REV.has(u.pathname) ? u.pathname : e.request.mode === 'navigate' ? '/' : undefined;
  if (path === undefined) return;
  e.respondWith((async () => {
    const cache = await caches.open(CACHE); const key = `${path}?rev=${REV.get(path)}`;
    const hit = await cache.match(key); if (hit) return hit;
    const r = await fetch(e.request);
    if (r.ok && LATER.has(path)) await cache.put(key, r.clone()).catch(() => undefined);
    return r;
  })());
});

sw.addEventListener('push', (e) => {
  let m: { title?: string; body?: string; url?: string; tag?: string } = {};
  try { m = e.data?.json() ?? {}; } catch { /* not ours */ }
  e.waitUntil(sw.registration.showNotification(m.title ?? 'Reminder', { body: m.body ?? '', tag: m.tag ?? 'reminder', data: { url: m.url ?? '/' }, icon: '/icons/icon-192.png', badge: '/icons/badge-96.png' }));
});
sw.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const url = new URL((e.notification.data as { url?: string } | null)?.url ?? '/', location.origin);
  if (url.origin !== location.origin) return;
  e.waitUntil((async () => { const open = (await sw.clients.matchAll({ type: 'window', includeUncontrolled: true }))[0]; if (open) { await open.focus(); open.postMessage({ go: url.pathname + url.search }); } else await sw.clients.openWindow(url.href); })());
});
