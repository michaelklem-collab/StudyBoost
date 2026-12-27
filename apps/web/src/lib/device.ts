import { native } from './native.ts';
import { settings } from './store.ts';

/** Small wrappers over what the phone or browser can do. Each one quietly does nothing where it isn't supported. */
export const haptic = (kind: 'tap' | 'done' | 'big' = 'tap') => { if (!settings().haptics) return; if (native) { void native.haptic(kind); return; } try { navigator.vibrate?.({ tap: 8, done: [12, 40, 18], big: [30, 60, 30, 60, 60] }[kind]); } catch { /* not allowed */ } };

let audio: AudioContext | undefined;
/** Browsers only allow sound after a tap, so this is called when a workout or timer starts. */
export const unlockSound = () => { try { audio ??= new AudioContext(); void audio.resume(); } catch { /* no sound */ } };
export function chime(kind: 'tick' | 'end' | 'win' = 'end') {
  if (!settings().sounds || !audio) return;
  const notes = { tick: [[660, 0]], end: [[784, 0], [1047, 0.14]], win: [[659, 0], [784, 0.11], [1047, 0.22], [1319, 0.33]] }[kind];
  for (const [hz, at] of notes as [number, number][]) {
    const o = audio.createOscillator(); const g = audio.createGain(); const t = audio.currentTime + at;
    o.type = 'triangle'; o.frequency.value = hz;
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(kind === 'tick' ? 0.08 : 0.2, t + 0.012); g.gain.exponentialRampToValueAtTime(0.0008, t + (kind === 'tick' ? 0.12 : 0.5));
    o.connect(g).connect(audio.destination); o.start(t); o.stop(t + 0.6);
  }
}

let lock: WakeLockSentinel | null = null; let wanting = 0;
const grab = async () => { if (wanting && !lock && document.visibilityState === 'visible') try { lock = await navigator.wakeLock.request('screen'); lock.addEventListener('release', () => { lock = null; }); } catch { lock = null; } };
/** Keeps the screen on until the returned function is called. */
export function keepAwake(): () => void {
  if (native && settings().keepAwake) { const n = native; if (!wanting++) void n.awake(true); return () => { if (--wanting <= 0) { wanting = 0; void n.awake(false); } }; }
  if (!settings().keepAwake || !('wakeLock' in navigator)) return () => undefined;
  wanting++; void grab(); document.addEventListener('visibilitychange', grab);
  return () => { if (--wanting <= 0) { wanting = 0; void lock?.release(); lock = null; document.removeEventListener('visibilitychange', grab); } };
}

interface ClaudeHost { use(name: string): Promise<unknown> }
export const claudeHost = (): ClaudeHost | undefined => (window as unknown as { claude?: ClaudeHost }).claude;
export async function saveFile(filename: string, content: string | Blob, type = 'text/plain') {
  const blob = typeof content === 'string' ? new Blob([content], { type }) : content;
  if (__PAGE__) {
    const d = (await claudeHost()?.use('downloads')) as { save(o: { filename: string; data: Blob }): Promise<unknown> } | null | undefined;
    if (!d) throw new Error('Saving files isn’t available in this preview.');
    await d.save({ filename, data: blob });
    return;
  }
  if (native) { await native.saveFile(filename, blob); return; }
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob); a.download = filename; a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 30_000);
}
/** Hands text to another app. Resolves to false when the person changes their mind. */
export const canShare = () => !__PAGE__ && (!!native || 'share' in navigator);
export async function shareText(text: string): Promise<boolean> {
  if (native) return native.share(text);
  try { await navigator.share({ text }); return true; } catch (e) { if ((e as Error).name === 'AbortError') return false; throw e; }
}
/** Hands a picture to another app, or saves it where that isn't possible. */
export async function sharePicture(name: string, blob: Blob): Promise<'shared' | 'saved' | 'no'> {
  const file = new File([blob], name, { type: blob.type });
  if (!native && !__PAGE__ && navigator.canShare?.({ files: [file] })) try { await navigator.share({ files: [file] }); return 'shared'; } catch (e) { if ((e as Error).name === 'AbortError') return 'no'; }
  await saveFile(name, blob); return native ? 'shared' : 'saved';
}
export async function copy(text: string) { try { await navigator.clipboard.writeText(text); return true; } catch { return false; } }

/** Shrinks a picture so it uploads quickly. Drawing it to a canvas also removes location and other hidden data. */
export async function shrink(file: Blob, max = 1400, quality = 0.84): Promise<Blob> {
  const img = await createImageBitmap(file, { imageOrientation: 'from-image' }).catch(() => { throw new Error('That picture couldn’t be opened. Try a JPEG or PNG.'); });
  const k = Math.min(1, max / Math.max(img.width, img.height));
  const c = document.createElement('canvas'); c.width = Math.round(img.width * k); c.height = Math.round(img.height * k);
  c.getContext('2d')!.drawImage(img, 0, 0, c.width, c.height); img.close();
  return new Promise((res, rej) => c.toBlob((b) => (b ? res(b) : rej(new Error('That picture couldn’t be read.'))), 'image/jpeg', quality));
}
/** A small square cut from the middle of a picture, as text that fits in a profile. */
export async function squarePicture(file: Blob, side = 256): Promise<string> {
  const img = await createImageBitmap(file, { imageOrientation: 'from-image' }).catch(() => { throw new Error('That picture couldn’t be opened. Try a JPEG or PNG.'); });
  const w = Math.min(img.width, img.height); const c = document.createElement('canvas'); c.width = c.height = side; const g = c.getContext('2d')!; g.imageSmoothingQuality = 'high'; g.fillStyle = '#fff'; g.fillRect(0, 0, side, side);
  g.drawImage(img, (img.width - w) / 2, (img.height - w) / 2, w, w, 0, 0, side, side); img.close();
  for (const q of [0.85, 0.7, 0.5]) { const url = c.toDataURL('image/jpeg', q); if (url.startsWith('data:image/jpeg') && url.length < 58_000) return url; }
  throw new Error('That picture couldn’t be made small enough. Try another.');
}
export const base64 = async (b: Blob) => { const u = new Uint8Array(await b.arrayBuffer()); let s = ''; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode(...u.subarray(i, i + 32768)); return btoa(s); };
