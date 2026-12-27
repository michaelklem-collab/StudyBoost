import { newId, type Day, type Meal } from '@tensile/core';
import { useEffect, useState } from 'react';
import { shrink } from './device.ts';
import { tx } from './idb.ts';
import { signal } from './signal.ts';

/** Pictures of meals, kept on this device only, next to the foods that were logged from them. */
export interface MealPhoto { id: string; day: Day; meal: Meal; logs: string[]; blob: Blob }
const changed = signal(0);
const bump = () => changed.set((n) => n + 1);
const save = async (p: MealPhoto) => { await tx(['meals'], 'readwrite', (s) => { s('meals').put(p, p.id); }); bump(); };
export async function keepMeal(file: Blob, day: Day, meal: Meal, logs: string[]) { const p: MealPhoto = { id: newId(), day, meal, logs, blob: await shrink(file, 1100, 0.82) }; await save(p); return p; }
/** Takes a picture away and hands back a way to undo it. */
export async function dropMeal(p: MealPhoto) { await tx(['meals'], 'readwrite', (s) => { s('meals').delete(p.id); }); bump(); return () => void save(p); }
export const useMeals = (day?: Day): MealPhoto[] => {
  const n = changed.use(); const [l, set] = useState<MealPhoto[]>([]);
  useEffect(() => { let on = true; void tx<MealPhoto[]>(['meals'], 'readonly', (s) => s('meals').getAll() as IDBRequest<MealPhoto[]>).catch(() => []).then((x) => { if (on) set((x ?? []).filter((p) => !day || p.day === day)); }); return () => { on = false; }; }, [n, day]);
  return l;
};
export const usePicture = (blob: Blob | undefined) => { const [url, set] = useState(''); useEffect(() => { if (!blob) { set(''); return undefined; } const u = URL.createObjectURL(blob); set(u); return () => URL.revokeObjectURL(u); }, [blob]); return url; };
