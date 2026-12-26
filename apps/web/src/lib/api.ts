import type { ApiError } from '@tensile/core/api.ts';
import { native } from './native.ts';
import { SERVER } from './where.ts';

export class ApiFail extends Error {
  constructor(readonly status: number, readonly code: string, message: string, readonly fields: Record<string, string> = {}) { super(message); }
  /** Nothing reached the server, so trying again later makes sense. */
  get offline() { return this.status === 0; }
}
export const offlineFail = () => new ApiFail(0, 'offline', navigator.onLine === false ? 'You’re offline. This part needs a connection.' : 'The server can’t be reached right now. Try again in a moment.');

/** The phone apps sign in with a token, because cookies don't cross from the app to the server. */
let token: string | null = null;
export const loadToken = async () => { token = (await native?.token.get()) ?? null; };
export const setToken = async (t: string | null) => { token = t; await native?.token.set(t).catch(() => undefined); };
/** The one place a request leaves for our server. */
export const send = (path: string, init: RequestInit = {}): Promise<Response> => fetch(`${__API__}/api${path}`, { ...init, credentials: __NATIVE__ ? 'omit' : 'same-origin', headers: { ...(init.headers as Record<string, string>), ...(token ? { authorization: `Bearer ${token}` } : {}) } });

type Method = 'GET' | 'POST' | 'PUT' | 'DELETE';
export async function call<T>(method: Method, path: string, body?: unknown, opts: { signal?: AbortSignal; timeout?: number } = {}): Promise<T> {
  if (!SERVER) throw new ApiFail(0, 'no-server', __PAGE__ ? 'This preview runs without a server.' : 'This part isn’t included in the app.');
  // Joined by hand because phones that are a few years old don't have AbortSignal.any.
  const stop = new AbortController();
  const end = () => stop.abort();
  const timer = setTimeout(end, opts.timeout ?? 30_000);
  opts.signal?.addEventListener('abort', end);
  if (opts.signal?.aborted) end();
  try { return await answer<T>(method, path, body, stop.signal); } catch (e) {
    if (opts.signal?.aborted) throw e;
    throw e instanceof ApiFail ? e : offlineFail();
  } finally { clearTimeout(timer); opts.signal?.removeEventListener('abort', end); }
}
async function answer<T>(method: Method, path: string, body: unknown, signal: AbortSignal): Promise<T> {
  const res = await send(path, { method, signal, ...(body === undefined ? {} : { headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }) });
  if (res.status === 204) return undefined as T;
  const type = res.headers.get('content-type') ?? '';
  if (!type.includes('json')) { if (res.ok) return (await res.text()) as T; throw new ApiFail(res.status === 502 || res.status === 503 || res.status === 504 ? 0 : res.status, 'server', 'The server had a problem. Try again in a moment.'); }
  if (res.ok) return (await res.json()) as T;
  const e = (await res.json().catch(() => null)) as ApiError | null;
  throw new ApiFail(res.status, e?.error ?? 'server', e?.message ?? 'Something went wrong. Try again in a moment.', e?.fields);
}
export const get = <T>(path: string, opts?: { signal?: AbortSignal }) => call<T>('GET', path, undefined, opts);
export const post = <T>(path: string, body: unknown = {}, opts?: { signal?: AbortSignal; timeout?: number }) => call<T>('POST', path, body, opts);
export const putTo = <T>(path: string, body: unknown = {}) => call<T>('PUT', path, body);
export const del = <T = void>(path: string) => call<T>('DELETE', path);
export const problemText = (e: unknown): string => (e instanceof Error && e.message ? e.message : 'Something went wrong. Try again.');
