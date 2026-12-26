import type { ApiError } from '@tensile/core/api.ts';

export class ApiFail extends Error {
  constructor(readonly status: number, readonly code: string, message: string, readonly fields: Record<string, string> = {}) { super(message); }
  /** Nothing reached the server, so trying again later makes sense. */
  get offline() { return this.status === 0; }
}
export const offlineFail = () => new ApiFail(0, 'offline', navigator.onLine === false ? 'You’re offline. This part needs a connection.' : 'The server can’t be reached right now. Try again in a moment.');

export async function call<T>(method: 'GET' | 'POST' | 'PUT' | 'DELETE', path: string, body?: unknown, opts: { signal?: AbortSignal; timeout?: number } = {}): Promise<T> {
  if (__PAGE__) throw new ApiFail(0, 'no-server', 'This preview runs without a server.');
  let res: Response;
  try {
    const limit = AbortSignal.timeout(opts.timeout ?? 30_000);
    res = await fetch(`/api${path}`, { method, credentials: 'same-origin', signal: opts.signal ? AbortSignal.any([opts.signal, limit]) : limit, ...(body === undefined ? {} : { headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }) });
  } catch (e) {
    if (opts.signal?.aborted) throw e;
    throw offlineFail();
  }
  if (res.status === 204) return undefined as T;
  const type = res.headers.get('content-type') ?? '';
  if (!type.includes('json')) { if (res.ok) return (await res.text()) as T; throw new ApiFail(res.status === 502 || res.status === 503 || res.status === 504 ? 0 : res.status, 'server', 'The server had a problem. Try again in a moment.'); }
  const data = (await res.json().catch(() => null)) as unknown;
  if (!res.ok) { const e = data as ApiError | null; throw new ApiFail(res.status, e?.error ?? 'server', e?.message ?? 'Something went wrong. Try again in a moment.', e?.fields); }
  return data as T;
}
export const get = <T>(path: string, opts?: { signal?: AbortSignal }) => call<T>('GET', path, undefined, opts);
export const post = <T>(path: string, body: unknown = {}, opts?: { signal?: AbortSignal; timeout?: number }) => call<T>('POST', path, body, opts);
export const putTo = <T>(path: string, body: unknown = {}) => call<T>('PUT', path, body);
export const del = <T = void>(path: string) => call<T>('DELETE', path);
export const problemText = (e: unknown): string => (e instanceof Error && e.message ? e.message : 'Something went wrong. Try again.');
