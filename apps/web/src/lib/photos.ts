import { newId, type Day } from '@tensile/core';
import { useEffect, useState } from 'react';
import { shrink } from './device.ts';
import { tx } from './idb.ts';
import { signal } from './signal.ts';

export const POSES = ['front', 'side', 'back'] as const;
export type Pose = (typeof POSES)[number];
export const POSE_LABEL: Record<Pose, string> = { front: 'Front', side: 'Side', back: 'Back' };
/** Progress photos stay in this browser. They are never uploaded, synced or shown to the coach. */
export interface Photo { id: string; day: Day; blob: Blob; note: string; pose?: Pose }
export const photosChanged = signal(0);
export const photos = async (): Promise<Photo[]> => ((await tx<Photo[]>(['photos'], 'readonly', (s) => s('photos').getAll() as IDBRequest<Photo[]>).catch(() => [])) ?? []).sort((a, b) => b.day.localeCompare(a.day) || b.id.localeCompare(a.id));
/** The photos, newest first, or undefined until they have been read. */
export const usePhotos = (): Photo[] | undefined => { const n = photosChanged.use(); const [l, set] = useState<Photo[]>(); useEffect(() => { let on = true; void photos().then((x) => { if (on) set(x); }); return () => { on = false; }; }, [n]); return l; };
export async function addPhoto(file: Blob, day: Day, pose?: Pose, note = '') {
  const p: Photo = { id: newId(), day, note, ...(pose ? { pose } : {}), blob: await shrink(file, 1600, 0.88) };
  if ((await tx(['photos'], 'readwrite', (s) => { s('photos').put(p, p.id); return s('photos').count() as unknown as IDBRequest<void>; })) === undefined) throw new Error('This browser won’t let the app keep photos. Private windows often block storage.');
  photosChanged.set((n) => n + 1);
}
export async function changePhoto(p: Photo) { await tx(['photos'], 'readwrite', (s) => { s('photos').put(p, p.id); }); photosChanged.set((n) => n + 1); }
export async function dropPhoto(id: string) { await tx(['photos'], 'readwrite', (s) => { s('photos').delete(id); }); photosChanged.set((n) => n + 1); }
