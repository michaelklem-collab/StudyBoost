/** A few lines over IndexedDB. Everything is best effort: private windows and some browsers refuse storage. */
type StoreName = 'records' | 'outbox' | 'kv' | 'photos' | 'meals' | 'track';

let opening: Promise<IDBDatabase | null> | undefined;
const open = (): Promise<IDBDatabase | null> => (opening ??= new Promise((resolve) => {
  try {
    const r = indexedDB.open('app-data', 2);
    r.onupgradeneeded = (e) => {
      const db = r.result;
      if (e.oldVersion < 1) { db.createObjectStore('records'); db.createObjectStore('outbox'); db.createObjectStore('kv'); db.createObjectStore('photos'); db.createObjectStore('track', { autoIncrement: true }); }
      db.createObjectStore('meals');
    };
    r.onsuccess = () => {
      const db = r.result;
      // Another tab is upgrading or deleting the database, so let go of it.
      db.onversionchange = () => { db.close(); opening = undefined; };
      db.onclose = () => { opening = undefined; };
      resolve(db);
    };
    r.onerror = () => resolve(null);
    r.onblocked = () => resolve(null);
  } catch { resolve(null); }
}));

/** Runs one transaction. Resolves to undefined when storage is unavailable. */
export async function tx<T = void>(stores: StoreName[], mode: IDBTransactionMode, work: (get: (s: StoreName) => IDBObjectStore) => IDBRequest<T> | void): Promise<T | undefined> {
  const db = await open();
  if (!db) return undefined;
  return new Promise((resolve, reject) => {
    const t = db.transaction(stores, mode, { durability: 'relaxed' });
    const r = work((s) => t.objectStore(s));
    // Without this, the browser waits for another turn of the page to finish, and a page closed at once would lose the change.
    if (mode === 'readwrite') t.commit();
    t.oncomplete = () => resolve(r ? r.result : undefined);
    t.onerror = () => reject(t.error);
    t.onabort = () => reject(t.error ?? new Error('Storage is full or unavailable.'));
  });
}
export const available = async (): Promise<boolean> => (await open()) !== null;

export const kvGet = <T>(key: string): Promise<T | undefined> => tx<T>(['kv'], 'readonly', (s) => s('kv').get(key) as IDBRequest<T>).catch(() => undefined);
export const kvSet = (key: string, value: unknown): Promise<void> => tx(['kv'], 'readwrite', (s) => { if (value === undefined) s('kv').delete(key); else s('kv').put(value, key); }).then(() => undefined).catch(() => undefined);
