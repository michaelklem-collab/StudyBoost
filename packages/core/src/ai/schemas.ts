import { z } from 'zod';

/** What the model returns for a photo of food. It names foods and sizes; nutrition always comes from the food database. */
export const foodPhotoSchema = z.object({
  food: z.boolean().describe('False when the picture has no food or drink in it.'),
  items: z.array(z.object({
    name: z.string().describe('Plain name a person would use, for example "Grilled chicken breast".'),
    search: z.string().describe('Two to four generic words to look up in a USDA food table, for example "chicken breast cooked". No brand names.'),
    grams_low: z.number().describe('Smallest plausible weight in grams.'),
    grams_likely: z.number().describe('Best estimate of the weight in grams.'),
    grams_high: z.number().describe('Largest plausible weight in grams.'),
    confidence: z.enum(['low', 'medium', 'high']).describe('How sure you are about what the food is.'),
    note: z.string().describe('What makes this uncertain, in under 12 words. Empty when nothing does.'),
  })).describe('Each distinct food, largest first. Split a mixed plate into its parts. At most 10.'),
  hidden: z.string().describe('Things a photo cannot show that would change the numbers, such as cooking oil, dressing or sugar. One short sentence, or empty.'),
});
export type FoodPhoto = z.infer<typeof foodPhotoSchema>;

/** What the model reads off a nutrition label. Missing values stay null. */
export const labelSchema = z.object({
  readable: z.boolean().describe('False when the picture is not a nutrition label or is too blurry to read.'),
  name: z.string().describe('Product name if it is visible, otherwise empty.'),
  brand: z.string().describe('Brand if it is visible, otherwise empty.'),
  basis: z.enum(['100g', '100ml', 'serving']).describe('Which column the values below come from. Prefer per 100 g or 100 ml when the label has it.'),
  serving_grams: z.number().nullable().describe('Weight or volume of one serving in g or ml, if printed.'),
  serving_label: z.string().describe('How the label describes one serving, for example "2 biscuits". Empty if not printed.'),
  kcal: z.number().nullable(), protein: z.number().nullable(), carbs: z.number().nullable(), fat: z.number().nullable(), fiber: z.number().nullable(), sugar: z.number().nullable(), saturated_fat: z.number().nullable(),
  sodium_mg: z.number().nullable().describe('Sodium in mg. If the label lists salt in grams, multiply by 400.'),
});
export type LabelScan = z.infer<typeof labelSchema>;

const jsonSchema = (s: z.ZodType) => { const { $schema: _, ...rest } = z.toJSONSchema(s, { target: 'draft-2020-12' }) as Record<string, unknown>; return rest; };
export const toJsonSchema = (s: z.ZodType): Record<string, unknown> => jsonSchema(s);
