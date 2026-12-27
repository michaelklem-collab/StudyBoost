import { createHash, randomBytes, scrypt, timingSafeEqual, type ScryptOptions } from 'node:crypto';

const run = (password: string, salt: Buffer, size: number, o: ScryptOptions) => new Promise<Buffer>((ok, no) => { scrypt(password.normalize('NFKC'), salt, size, o, (e, key) => (e ? no(e) : ok(key))); });

/** Stored as `scrypt$logN$r$p$salt$key`, so the cost can go up later without breaking old passwords. */
export async function hashPassword(password: string, logN = 15): Promise<string> {
  const [r, p] = [8, 3];
  const salt = randomBytes(16);
  const key = await run(password, salt, 32, { N: 2 ** logN, r, p, maxmem: 256 * 2 ** logN * r });
  return ['scrypt', logN, r, p, salt.toString('base64url'), key.toString('base64url')].join('$');
}

export async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const [kind, logN, r, p, salt, key] = stored.split('$');
  if (kind !== 'scrypt' || !salt || !key) return false;
  const want = Buffer.from(key, 'base64url');
  const got = await run(password, Buffer.from(salt, 'base64url'), want.length, { N: 2 ** Number(logN), r: Number(r), p: Number(p), maxmem: 256 * 2 ** Number(logN) * Number(r) });
  return timingSafeEqual(want, got);
}

export const newToken = (bytes = 32): string => randomBytes(bytes).toString('base64url');
/** Only hashes of tokens are stored, so a copy of the database can't be used to sign in. */
export const hashToken = (token: string): string => createHash('sha256').update(token).digest('base64url');

/** Letters and digits that are hard to mix up when read aloud or copied by hand. */
const CLEAR = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
export const newCode = (length: number): string => { let s = ''; while (s.length < length) for (const n of randomBytes(length)) if (n < 248 && s.length < length) s += CLEAR[n % 31]; return s; };

/** A short label for the list of signed-in devices. The full browser string is not kept. */
export function deviceName(ua = '', app = false): string {
  const os = /iPhone/.test(ua) ? 'iPhone' : /iPad/.test(ua) ? 'iPad' : /Android/.test(ua) ? 'Android' : /Mac OS X/.test(ua) ? 'Mac' : /Windows/.test(ua) ? 'Windows' : /CrOS/.test(ua) ? 'ChromeOS' : /Linux/.test(ua) ? 'Linux' : '';
  if (app) return os ? `App on ${os}` : 'App';
  const browser = /Edg\//.test(ua) ? 'Edge' : /Firefox\/|FxiOS/.test(ua) ? 'Firefox' : /SamsungBrowser/.test(ua) ? 'Samsung Internet' : /Chrome\/|CriOS/.test(ua) ? 'Chrome' : /Safari\//.test(ua) ? 'Safari' : '';
  return browser && os ? `${browser} on ${os}` : browser || os || 'Unknown device';
}
