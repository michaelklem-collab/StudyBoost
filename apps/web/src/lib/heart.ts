import { parseHeartRate } from '@tensile/core';
import { signal } from './signal.ts';

/** Any chest strap or watch that broadcasts the standard Bluetooth heart-rate service. */
export interface Heart { state: 'off' | 'connecting' | 'on' | 'lost'; bpm?: number; name?: string; at?: number }
export const heart = signal<Heart>({ state: 'off' });
export const heartSupported = () => !__PAGE__ && 'bluetooth' in navigator;
let device: BluetoothDevice | undefined; let stopped = false;

const read = (e: Event) => { const v = (e.target as BluetoothRemoteGATTCharacteristic).value; if (!v) return; const { bpm, contact } = parseHeartRate(v); if (bpm > 25 && contact !== false) heart.set((h) => ({ ...h, state: 'on', bpm, at: Date.now() })); };
async function open() {
  const gatt = await device!.gatt!.connect();
  const c = await (await gatt.getPrimaryService('heart_rate')).getCharacteristic('heart_rate_measurement');
  c.addEventListener('characteristicvaluechanged', read);
  await c.startNotifications();
  heart.set((h) => ({ ...h, state: 'on' }));
}
export async function connectHeart() {
  stopped = false;
  try {
    device = await navigator.bluetooth.requestDevice({ filters: [{ services: ['heart_rate'] }] });
  } catch (e) { if ((e as Error).name === 'NotFoundError') return; throw new Error('Bluetooth isn’t available. Check that it’s switched on and allowed for this site.'); }
  heart.set({ state: 'connecting', name: device.name ?? 'Heart-rate monitor' });
  device.addEventListener('gattserverdisconnected', () => void retry());
  try { await open(); } catch { heart.set({ state: 'off' }); throw new Error('Couldn’t connect. Make sure the monitor is on and not connected to another app.'); }
}
async function retry() {
  if (stopped) return;
  heart.set((h) => ({ state: 'lost', ...(h.name ? { name: h.name } : {}) }));
  for (const ms of [1000, 3000, 8000, 20_000, 40_000]) { await new Promise((r) => setTimeout(r, ms)); if (stopped) return; try { await open(); return; } catch { /* try again */ } }
  heart.set({ state: 'off' });
}
export const disconnectHeart = () => { stopped = true; device?.gatt?.disconnect(); heart.set({ state: 'off' }); };
