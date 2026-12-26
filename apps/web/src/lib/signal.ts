import { useSyncExternalStore } from 'react';

/** A value that components can follow. */
export interface Signal<T> { get(): T; set(next: T | ((prev: T) => T)): void; on(fn: () => void): () => void; use(): T }
export function signal<T>(first: T): Signal<T> {
  let value = first;
  const fns = new Set<() => void>();
  const on = (fn: () => void) => { fns.add(fn); return () => { fns.delete(fn); }; };
  const get = () => value;
  return {
    get, on,
    set(next) { const v = typeof next === 'function' ? (next as (p: T) => T)(value) : next; if (Object.is(v, value)) return; value = v; [...fns].forEach((f) => f()); },
    use: () => useSyncExternalStore(on, get, get),
  };
}
