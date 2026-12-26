import type { Change } from '@tensile/core/model/records.ts';
import { native } from './native.ts';
import { everything, hasOwnData, hasSample, load, onWipe, receive, watch } from './store.ts';

/**
 * In the phone apps, a second copy of the logs is kept as an ordinary app file. Phones that run low on space may
 * clear web storage, and without an account that would be the only copy. Photos are too large to be part of it.
 */
let turn: Promise<unknown> = Promise.resolve();
let timer: ReturnType<typeof setTimeout> | undefined; let dirty = false;
const inTurn = (work: () => Promise<unknown>) => (turn = turn.then(work).catch(() => undefined));
const write = () => { clearTimeout(timer); if (!native || !dirty || !hasOwnData() || hasSample()) return; dirty = false; const n = native; const text = JSON.stringify({ v: 1, records: everything() }); void inTurn(() => n.copy.write(text)); };

const parse = (text: string | null): Change[] | null => { if (!text) return null; try { const x = JSON.parse(text) as { v: number; records: Change[] }; return x.v === 1 && Array.isArray(x.records) && x.records.length ? x.records : null; } catch { return null; } };
/** Loads this device's data, falling back to the copy when web storage comes up empty. */
export async function loadData() {
  await load();
  if (!native) return;
  if (!hasOwnData() && !hasSample()) { const saved = parse(await native.copy.read()) ?? parse(await native.copy.spare()); if (saved) receive(saved); }
  watch(null, () => { dirty = true; clearTimeout(timer); timer = setTimeout(write, 15_000); });
  native.onActive((on) => { if (!on) write(); });
  onWipe(() => { clearTimeout(timer); dirty = false; const n = native!; return inTurn(() => n.copy.remove()); });
}
