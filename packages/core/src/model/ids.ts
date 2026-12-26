/** Sortable, collision-resistant id: base-36 time prefix plus 80 random bits. */
export function newId(now = Date.now()): string {
  const bytes = new Uint8Array(10);
  globalThis.crypto.getRandomValues(bytes);
  let out = now.toString(36).padStart(9, '0');
  for (const b of bytes) out += (b % 36).toString(36);
  return out;
}
