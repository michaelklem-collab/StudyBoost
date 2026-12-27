import { openNet, SIDE, type DishNet } from './dish-net.ts';

/** Names the dish in a photo, on this device. The photo is never sent anywhere. */
export interface Seen { name: string; p: number }
export interface Spot { /** Middle of the part to look at, and its width, as shares of the square photo. */ x: number; y: number; size: number }
interface Engine { names: string[]; run: (views: Uint8ClampedArray[]) => Promise<Float32Array[]> }

let engine: Promise<Engine> | undefined;
const load = async (): Promise<Engine> => {
  const r = await fetch(`${import.meta.env.BASE_URL}data/dishes.bin`).catch(() => null);
  if (!r?.ok) throw new Error('The dish recogniser hasn’t been downloaded yet. It needs a connection once (5 MB), then works offline.');
  const file = await r.arrayBuffer();
  try {
    const w = new Worker(new URL('./dishes.worker.ts', import.meta.url), { type: 'module' });
    const call = (m: object, move: Transferable[] = []) => new Promise<{ out?: Float32Array[]; names?: string[] }>((res, rej) => { w.onmessage = (e: MessageEvent<{ ok: boolean; why?: string }>) => (e.data.ok ? res(e.data as { out?: Float32Array[]; names?: string[] }) : rej(new Error(e.data.why))); w.onerror = () => rej(new Error('worker')); w.postMessage(m, move); });
    const { names } = await call({ file });
    let last: Promise<unknown> = Promise.resolve();
    return { names: names!, run: (views) => { const p = last.then(() => call({ views })).then((x) => x.out!); last = p.catch(() => undefined); return p; } };
  } catch {
    // Some browsers and embedded pages have no workers. It takes the same time here, the page just waits for it.
    const net: DishNet = openNet(file);
    return { names: net.names, run: async (views) => views.map(net.run) };
  }
};
export const readyDishes = () => (engine ??= load().catch((e) => { engine = undefined; throw e; }));

const view = (photo: ImageBitmap, s: Spot, k: number) => {
  const c = document.createElement('canvas'); c.width = c.height = SIDE; const g = c.getContext('2d', { willReadFrequently: true })!;
  const full = Math.min(photo.width, photo.height); const w = Math.min(full, full * s.size * k); const put = (at: number, all: number) => Math.min(Math.max((all - full) / 2 + at * full - w / 2, (all - full) / 2), (all + full) / 2 - w);
  g.imageSmoothingQuality = 'high'; g.drawImage(photo, put(s.x, photo.width), put(s.y, photo.height), w, w, 0, 0, SIDE, SIDE);
  return g.getImageData(0, 0, SIDE, SIDE).data;
};
const noAlpha = (d: Uint8ClampedArray) => { const o = new Uint8ClampedArray((d.length / 4) * 3); for (let i = 0, j = 0; i < d.length; i += 4) { o[j++] = d[i]!; o[j++] = d[i + 1]!; o[j++] = d[i + 2]!; } return o; };
/** The likeliest dishes, best first. It looks twice, once a little closer, because one look is easily fooled by the table around a plate. */
export async function seeDish(file: Blob, spot: Spot = { x: 0.5, y: 0.5, size: 1 }): Promise<Seen[]> {
  const photo = await createImageBitmap(file, { imageOrientation: 'from-image' }).catch(() => { throw new Error('That picture couldn’t be opened. Try a JPEG or PNG.'); });
  const views = [1, 0.78].map((k) => noAlpha(view(photo, spot, k))); photo.close();
  const { names, run } = await readyDishes(); const [a, b] = await run(views);
  return names.map((name, i) => ({ name, p: (a![i]! + b![i]!) / 2 })).filter((x) => x.name).sort((x, y) => y.p - x.p).slice(0, 5);
}
