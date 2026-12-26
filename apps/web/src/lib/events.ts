import { send } from './api.ts';

/** Named events from the server. Browsers have EventSource for this, but it can't carry the phone apps' sign-in token. */
export type Listen = (name: string, data: string) => void;
export function openEvents(on: Listen): () => void {
  if (!__NATIVE__) {
    if (typeof EventSource === 'undefined') return () => undefined;
    const es = new EventSource('/api/events');
    for (const name of ['hello', 'sync', 'social']) es.addEventListener(name, (e) => on(name, (e as MessageEvent<string>).data));
    return () => es.close();
  }
  let done = false; let stop = new AbortController();
  void (async () => {
    for (let wait = 4000; !done; wait = Math.min(120_000, wait * 2)) {
      stop = new AbortController();
      // The server says something every 25 seconds, so a longer silence means the connection has died.
      let quiet: ReturnType<typeof setTimeout> | undefined; const alive = () => { clearTimeout(quiet); quiet = setTimeout(() => stop.abort(), 70_000); };
      try {
        alive();
        const res = await send('/events', { signal: stop.signal });
        if (res.status === 401) return;
        if (!res.ok || !res.body) throw new Error('no stream');
        const reader = res.body.getReader(); const dec = new TextDecoder(); let buf = '';
        for (;;) { const { value, done: end } = await reader.read(); if (end) break; alive(); wait = 4000; buf += dec.decode(value, { stream: true }); const parts = buf.split('\n\n'); buf = parts.pop()!; for (const p of parts) { const e = readEvent(p); if (e) on(e.name, e.data); } }
      } catch { /* Lost the connection. Try again below. */ } finally { clearTimeout(quiet); }
      if (!done) await new Promise((r) => setTimeout(r, wait));
    }
  })();
  return () => { done = true; stop.abort(); };
}
export function readEvent(text: string): { name: string; data: string } | null {
  let name = 'message'; const data: string[] = [];
  for (const line of text.split('\n')) if (line.startsWith('event:')) name = line.slice(6).trim(); else if (line.startsWith('data:')) data.push(line.slice(5).replace(/^ /, ''));
  return data.length ? { name, data: data.join('\n') } : null;
}
