import { fromOff, OFF_FIELDS, type FoundFood } from '@tensile/core/foods/lookup.ts';
import { ApiFail, get, offlineFail } from './api.ts';
import { native } from './native.ts';
import { features } from './session.ts';
import { SERVER } from './where.ts';

/** Packaged foods. Our server asks for them where there is one. Otherwise the phone app asks Open Food Facts itself. */
export const canLookUp = () => (SERVER ? features().offs || features().usda : !!native);
const OFF = 'https://world.openfoodfacts.org'; const SEARCH = 'https://search.openfoodfacts.org';
const ask = async (url: string) => {
  // Open Food Facts asks every app to say what it is. This says nothing about the person.
  const r = await native!.json(url, `FitnessApp/${__VERSION__}`).catch(() => { throw offlineFail(); });
  if (r.status !== 200 && r.status !== 404) throw new ApiFail(r.status, 'food-service', r.status === 429 ? 'The food database is busy. Try again in a minute.' : 'The food database didn’t answer. Try again, or add the food yourself.');
  return (r.body ?? {}) as Record<string, unknown>;
};
export async function findBarcode(code: string): Promise<FoundFood> {
  if (SERVER) return (await get<{ food: FoundFood }>(`/foods/barcode/${code}`)).food;
  const c = code.replace(/\D/g, ''); const { product } = await ask(`${OFF}/api/v2/product/${c}.json?fields=${OFF_FIELDS}`);
  const food = product ? fromOff({ code: c, ...(product as object) }) : null;
  if (!food) throw new ApiFail(404, 'not-found', 'That product isn’t in the food database.');
  return food;
}
export async function findPackaged(words: string): Promise<FoundFood[]> {
  if (SERVER) return (await get<{ foods: FoundFood[] }>(`/foods/search?q=${encodeURIComponent(words)}`)).foods;
  const { hits } = await ask(`${SEARCH}/search?q=${encodeURIComponent(words.slice(0, 80))}&page_size=24&fields=${OFF_FIELDS}`);
  return (Array.isArray(hits) ? hits : []).map((h) => fromOff(h as Record<string, unknown>)).filter((f): f is FoundFood => f !== null);
}
