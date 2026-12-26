import type { z } from 'zod';

/** An expected failure with a message that is safe and useful to show. */
export class Problem extends Error {
  constructor(readonly status: number, readonly code: string, message: string, readonly fields?: Record<string, string>) { super(message); }
}

export function check<T extends z.ZodType>(schema: T, input: unknown): z.infer<T> {
  const r = schema.safeParse(input);
  if (r.success) return r.data;
  const fields: Record<string, string> = {};
  for (const i of r.error.issues) fields[i.path.join('.') || 'form'] ??= i.message;
  throw new Problem(422, 'invalid', Object.values(fields)[0] ?? 'Check what you entered.', fields);
}
