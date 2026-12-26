import type { Routes } from '../context.ts';
import { FoodLookup } from '../foods.ts';
import { Problem } from '../problem.ts';

export const foodRoutes: Routes = (app, ctx) => {
  const lookup = new FoodLookup(ctx.config, ctx.db, ctx.now);
  const limit = { rateLimit: { max: 60, timeWindow: '1 minute' } };

  // Open to people without an account too, because logging food doesn't need one.
  app.get<{ Params: { code: string } }>('/api/foods/barcode/:code', { config: { public: true, ...limit } }, async (req) => {
    const food = await lookup.barcode(req.params.code);
    if (!food) throw new Problem(404, 'not-found', 'That barcode isn’t in the database yet.');
    return { food };
  });

  app.get<{ Querystring: { q?: string } }>('/api/foods/search', { config: { public: true, ...limit } }, async (req) => {
    const q = String(req.query.q ?? '');
    if (q.trim().length < 2) throw new Problem(422, 'too-short', 'Type at least two letters.');
    return lookup.search(q);
  });
};
