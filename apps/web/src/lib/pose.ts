import type { PoseLandmarker } from '@mediapipe/tasks-vision';
import type { Seen } from '@tensile/core';

/** Finds a person in a picture, on the device. The files are fetched once, from this app's own server, and kept. */
const PARTS = [['/pose/vision.wasm', 13_800_000], ['/pose/pose.task', 5_800_000], ['/pose/vision.js', 345_000]] as const;
let ready: Promise<PoseLandmarker> | undefined;
async function open(tell: (share: number) => void) {
  const all = PARTS.reduce((n, [, size]) => n + size, 0); const got = PARTS.map(() => 0);
  const files = await Promise.all(PARTS.map(async ([url], i) => {
    const r = await fetch(url); if (!r.ok || !r.body) throw new Error('The body tracker couldn’t be loaded. Check your connection and try again.');
    const read = r.body.getReader(); const parts: Uint8Array[] = []; for (;;) { const { done, value } = await read.read(); if (done) break; parts.push(value); got[i]! += value.length; tell(Math.min(0.99, got.reduce((a, b) => a + b, 0) / all)); }
    return i === 1 ? new Uint8Array(await new Blob(parts as BlobPart[]).arrayBuffer()) : undefined;
  }));
  const { PoseLandmarker } = await import('@mediapipe/tasks-vision');
  const p = await PoseLandmarker.createFromOptions({ wasmLoaderPath: '/pose/vision.js', wasmBinaryPath: '/pose/vision.wasm' }, { baseOptions: { modelAssetBuffer: files[1]!, delegate: 'CPU' }, runningMode: 'VIDEO', numPoses: 1, minPoseDetectionConfidence: 0.5, minTrackingConfidence: 0.5 });
  tell(1); return p;
}
export function tracker(tell: (share: number) => void): Promise<(v: HTMLVideoElement) => Seen | null> {
  ready ??= open(tell).catch((e: unknown) => { ready = undefined; throw e; });
  // Times have to go up for as long as it lives, also when the camera is opened again.
  return ready.then((p) => (v) => { const r = p.detectForVideo(v, performance.now()); const a = r.landmarks[0]; const b = r.worldLandmarks[0]; const wide = v.videoWidth / Math.max(1, v.videoHeight); return a && b ? { flat: a.map((q) => ({ x: q.x * wide, y: q.y, z: 0, v: q.visibility })), solid: b.map((q) => ({ x: q.x, y: q.y, z: q.z, v: q.visibility })) } : null; });
}
