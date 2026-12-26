import wasm from 'zxing-wasm/reader/zxing_reader.wasm?url';

type Detector = { detect(src: CanvasImageSource | Blob): Promise<{ rawValue: string }[]> };
let ready: Promise<Detector> | undefined;
/** The browser's own reader where there is one, otherwise ZXing running on this device. No picture leaves it. */
const detector = () => (ready ??= (async () => {
  const formats = ['ean_13', 'ean_8', 'upc_a', 'upc_e'] as const;
  const native = (window as unknown as { BarcodeDetector?: { new (o: object): Detector; getSupportedFormats(): Promise<string[]> } }).BarcodeDetector;
  if (native) try { if ((await native.getSupportedFormats()).includes('ean_13')) return new native({ formats }); } catch { /* use ours */ }
  const m = await import('barcode-detector/ponyfill');
  m.prepareZXingModule({ overrides: { locateFile: (path: string, prefix: string) => (path.endsWith('.wasm') ? wasm : prefix + path) } });
  return new m.BarcodeDetector({ formats: [...formats] }) as Detector;
})().catch((e: unknown) => { ready = undefined; throw e; }));
export const readCode = async (src: CanvasImageSource | Blob) => (await (await detector()).detect(src))[0]?.rawValue;

/** Watches a camera feed until it sees the same valid code twice. */
export async function scan(video: HTMLVideoElement, onCode: (code: string) => void, valid: (c: string) => boolean): Promise<() => void> {
  if (!navigator.mediaDevices) throw new Error('This browser can’t open the camera here.');
  const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: { ideal: 'environment' }, width: { ideal: 1280 }, height: { ideal: 720 } }, audio: false });
  let on = true; let last = ''; const stop = () => { on = false; for (const t of stream.getTracks()) t.stop(); video.srcObject = null; };
  try { video.srcObject = stream; await video.play(); await detector(); } catch (e) { stop(); throw e; }
  const look = async () => { if (!on) return; try { if (video.readyState >= 2) { const c = await readCode(video); if (c && valid(c)) { if (c === last) { stop(); onCode(c); return; } last = c; } } } catch { /* try the next frame */ } setTimeout(() => void look(), 140); };
  void look(); return stop;
}
/** Retail codes carry a check digit, which catches misreads. */
export const validCode = (c: string) => /^(\d{8}|\d{12,14})$/.test(c) && [...c.slice(0, -1)].reverse().reduce((s, d, i) => s + Number(d) * (i % 2 ? 1 : 3), Number(c.at(-1))) % 10 === 0;
