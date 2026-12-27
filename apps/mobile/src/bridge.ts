import { SecureStorage } from '@aparajita/capacitor-secure-storage';
import { App } from '@capacitor/app';
import { Capacitor, CapacitorHttp, SystemBars, SystemBarsStyle } from '@capacitor/core';
import { Directory, Encoding, Filesystem } from '@capacitor/filesystem';
import { Geolocation } from '@capacitor/geolocation';
import { Haptics, ImpactStyle, NotificationType } from '@capacitor/haptics';
import { LocalNotifications } from '@capacitor/local-notifications';
import { Share } from '@capacitor/share';
import { SplashScreen } from '@capacitor/splash-screen';
import { BleClient, numberToUUID } from '@capacitor-community/bluetooth-le';
import { KeepAwake } from '@capacitor-community/keep-awake';

/**
 * What the iPhone and Android apps can do that a web page can't. The web app only loads this file in its native
 * build, and everything it needs from the phone goes through here.
 */
export type Permission = 'granted' | 'denied' | 'default';
export interface Notice { id: string; title: string; body: string; url: string; at?: number }
export interface Place { lat: number; lon: number; alt: number | null; acc: number; at: number; speed?: number | null }

const TOKEN = 'session';
const REST = 1;
const quiet = <T>(p: Promise<T>) => p.then(() => undefined, () => undefined);
const asPermission = (s: string): Permission => (s === 'granted' || s === 'denied' ? s : 'default');
/** The phone wants small whole numbers for notices, so ours are made from their names. 0 and 1 are kept free. */
const numberFor = (id: string) => { let h = 7; for (let i = 0; i < id.length; i++) h = (Math.imul(h, 31) + id.charCodeAt(i)) | 0; return (Math.abs(h) % 2_000_000_000) + 2; };
const base64 = async (b: Blob) => { const u = new Uint8Array(await b.arrayBuffer()); let s = ''; for (let i = 0; i < u.length; i += 32_768) s += String.fromCharCode(...u.subarray(i, i + 32_768)); return btoa(s); };
/** Asking for exact timing without permission makes Android open its settings, so it is only asked for once allowed. */
const toNative = (n: Notice, channelId: string, isExactNotification = false) => ({ isExactNotification, id: numberFor(n.id), title: n.title, body: n.body, channelId, extra: { url: n.url }, ...(n.at === undefined ? {} : { schedule: { at: new Date(n.at), allowWhileIdle: true } }) });
const cancelled = (e: unknown) => /cancell?ed|abort/i.test(`${(e as Error)?.name} ${(e as Error)?.message}`);

const exact = () => (Capacitor.getPlatform() === 'android' ? LocalNotifications.checkExactNotificationSetting().then((r) => r.exact_alarm === 'granted', () => false) : Promise.resolve(true));

let strap: string | undefined;
let resting: Promise<void> = Promise.resolve();

export const bridge = {
  platform: Capacitor.getPlatform() as 'ios' | 'android' | 'web',
  /** In a browser, two first calls at once would each make their own stand-in for the phone. One call first avoids that. */
  start: async () => { if (Capacitor.getPlatform() === 'web') await Promise.all([quiet(App.getState()), quiet(LocalNotifications.getPending())]); },
  ready: () => quiet(SplashScreen.hide()),
  /** Light or dark text in the status bar. */
  bars: (light: boolean) => quiet(SystemBars.setStyle({ style: light ? SystemBarsStyle.Light : SystemBarsStyle.Dark })),

  /** The sign-in token, in the iPhone's Keychain or encrypted by Android's Keystore. */
  token: {
    get: () => SecureStorage.getItem(TOKEN).catch(() => null),
    set: (value: string | null) => (value === null ? SecureStorage.removeItem(TOKEN).catch(() => undefined) : SecureStorage.setItem(TOKEN, value)),
  },

  haptic: (kind: 'tap' | 'done' | 'big') => quiet(kind === 'tap' ? Haptics.impact({ style: ImpactStyle.Light }) : kind === 'done' ? Haptics.notification({ type: NotificationType.Success }) : Haptics.vibrate({ duration: 500 })),
  awake: (on: boolean) => quiet(on ? KeepAwake.keepAwake() : KeepAwake.allowSleep()),

  /** Resolves to false when the person closes the share sheet. */
  share: async (text: string) => { try { await Share.share({ text }); return true; } catch (e) { if (cancelled(e)) return false; throw e; } },
  /** Phones have no downloads folder an app can write to, so files go through the share sheet: save, send or open. */
  saveFile: async (filename: string, blob: Blob) => {
    const { uri } = await Filesystem.writeFile({ path: filename, data: await base64(blob), directory: Directory.Cache });
    try { await Share.share({ files: [uri] }); } catch (e) { if (!cancelled(e)) throw e; }
  },

  /** A second copy of the person's logs, because a phone that runs low on space may clear web storage. */
  copy: {
    read: () => Filesystem.readFile({ path: 'copy.json', directory: Directory.Data, encoding: Encoding.UTF8 }).then((r) => String(r.data), () => null),
    /** Written beside the old copy first, so stopping half way never leaves a broken one. */
    write: async (text: string) => {
      await Filesystem.writeFile({ path: 'copy.new.json', data: text, directory: Directory.Data, encoding: Encoding.UTF8 });
      await quiet(Filesystem.deleteFile({ path: 'copy.json', directory: Directory.Data }));
      await Filesystem.rename({ from: 'copy.new.json', to: 'copy.json', directory: Directory.Data, toDirectory: Directory.Data });
    },
    /** What was being written when the app was last stopped, if that is all there is. */
    spare: () => Filesystem.readFile({ path: 'copy.new.json', directory: Directory.Data, encoding: Encoding.UTF8 }).then((r) => String(r.data), () => null),
    remove: () => Promise.all(['copy.json', 'copy.new.json'].map((path) => quiet(Filesystem.deleteFile({ path, directory: Directory.Data })))),
  },

  notices: {
    permission: () => LocalNotifications.checkPermissions().then((r) => asPermission(r.display), (): Permission => 'denied'),
    ask: () => LocalNotifications.requestPermissions().then((r) => asPermission(r.display), (): Permission => 'denied'),
    channels: async () => {
      if (Capacitor.getPlatform() !== 'android') return;
      await quiet(LocalNotifications.createChannel({ id: 'reminders', name: 'Reminders', importance: 3 }));
      await quiet(LocalNotifications.createChannel({ id: 'rest', name: 'Rest timer', importance: 4, vibration: true }));
    },
    show: (n: Notice) => quiet(LocalNotifications.schedule({ notifications: [toNative(n, 'reminders')] })),
    /** Makes the phone's list match ours. iPhones keep at most 64 waiting, so only the nearest are set. */
    plan: async (list: Notice[]) => {
      const next = list.slice(0, 60).map((n) => toNative(n, 'reminders'));
      const keep = new Set(next.map((n) => n.id));
      const { notifications } = await LocalNotifications.getPending();
      const stale = notifications.filter((n) => n.id !== REST && !keep.has(n.id)).map(({ id }) => ({ id }));
      if (stale.length) await LocalNotifications.cancel({ notifications: stale });
      if (next.length) await LocalNotifications.schedule({ notifications: next });
    },
    /** One at a time, so switching away and straight back can't leave an alert behind. */
    rest: (n: { title: string; body: string; at: number } | null) => (resting = resting.then(async () => quiet<unknown>(n ? LocalNotifications.schedule({ notifications: [{ ...toNative({ id: 'rest', url: '/train', ...n }, 'rest', await exact()), id: REST }] }) : LocalNotifications.cancel({ notifications: [{ id: REST }] })))),
    clear: async () => { const { notifications } = await LocalNotifications.getPending(); if (notifications.length) await LocalNotifications.cancel({ notifications: notifications.map(({ id }) => ({ id })) }); },
    onTap: (go: (url: string) => void) => void LocalNotifications.addListener('localNotificationActionPerformed', (e) => { const url = (e.notification.extra as { url?: string } | null)?.url; if (url?.startsWith('/')) go(url); }),
    /** Newer Android versions deliver timers a few minutes late unless the person allows exact ones. */
    exact,
    askExact: () => quiet(LocalNotifications.changeExactNotificationSetting()),
  },

  onActive: (fn: (active: boolean) => void): (() => void) => { const on = App.addListener('appStateChange', (s) => fn(s.isActive)); return () => void on.then((h) => h.remove()); },
  /** Android's back button or gesture. */
  onBack: (fn: () => void) => void App.addListener('backButton', fn),
  minimise: () => quiet(App.minimizeApp()),

  /** Follows the phone's position until the returned function is called. */
  follow: async (onPlace: (p: Place) => void, onProblem: (blocked: boolean) => void): Promise<() => void> => {
    try { const p = await Geolocation.requestPermissions({ permissions: ['location'] }); if (p.location === 'denied') { onProblem(true); return () => undefined; } } catch { onProblem(false); }
    // On iPhones a timeout ends the watch for good, so the plugin gets one that never comes and we keep our own. On Android
    // the interval has to be given, because it is otherwise as long as the timeout.
    let late: ReturnType<typeof setTimeout> | undefined; const wait = () => { clearTimeout(late); late = setTimeout(() => { onProblem(false); wait(); }, 20_000); };
    wait();
    const id = await Geolocation.watchPosition({ enableHighAccuracy: true, maximumAge: 0, timeout: 86_400_000, interval: 1000, minimumUpdateInterval: 1000 }, (p, e) => {
      if (p) { wait(); onPlace({ lat: p.coords.latitude, lon: p.coords.longitude, alt: p.coords.altitude ?? null, acc: p.coords.accuracy, at: p.timestamp, speed: p.coords.speed ?? null }); }
      else if (e) onProblem(['OS-PLUG-GLOC-0003', 'OS-PLUG-GLOC-0008'].includes((e as { code?: string }).code ?? ''));
    }).catch((e: unknown) => { clearTimeout(late); throw e; });
    return () => { clearTimeout(late); void quiet(Geolocation.clearWatch({ id })); };
  },

  /** A heart-rate monitor, through the standard Bluetooth service. */
  heart: {
    /** Asks which monitor to use. Resolves to null when the person closes the list. */
    pick: async (): Promise<{ id: string; name?: string } | null> => {
      await BleClient.initialize({ androidNeverForLocation: true });
      if (!(await BleClient.isEnabled())) throw new Error('Bluetooth is off. Switch it on and try again.');
      try { const d = await BleClient.requestDevice({ services: [numberToUUID(0x180d)] }); return { id: d.deviceId, ...(d.name ? { name: d.name } : {}) }; } catch (e) { if (cancelled(e)) return null; throw e; }
    },
    open: async (id: string, onValue: (v: DataView) => void, onLost: () => void) => {
      await BleClient.connect(id, onLost, { timeout: 12_000 });
      strap = id;
      await BleClient.startNotifications(id, numberToUUID(0x180d), numberToUUID(0x2a37), onValue);
    },
    close: async () => { const id = strap; strap = undefined; if (id) await quiet(BleClient.disconnect(id)); },
  },

  /** Fetches public JSON without the browser's cross-site rules. Used only for food lookups when there is no server. */
  json: async (url: string, userAgent: string): Promise<{ status: number; body: unknown }> => { const r = await CapacitorHttp.get({ url, headers: { accept: 'application/json', 'user-agent': userAgent }, connectTimeout: 8000, readTimeout: 8000 }); return { status: r.status, body: r.data }; },
};
export type Bridge = typeof bridge;
