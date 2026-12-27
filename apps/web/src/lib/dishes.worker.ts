import { openNet, type DishNet } from './dish-net.ts';

let net: DishNet | undefined;
self.onmessage = (e: MessageEvent<{ file?: ArrayBuffer; views?: Uint8ClampedArray[] }>) => {
  try {
    if (e.data.file) net = openNet(e.data.file);
    self.postMessage({ ok: true, ...(e.data.views ? { out: e.data.views.map((v) => net!.run(v)) } : {}), ...(e.data.file ? { names: net!.names } : {}) });
  } catch (err) { self.postMessage({ ok: false, why: err instanceof Error ? err.message : '' }); }
};
