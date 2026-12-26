import Anthropic from '@anthropic-ai/sdk';
import { betaZodOutputFormat } from '@anthropic-ai/sdk/helpers/beta/zod';
import { COACH_RULES, dataBlock, EXPLAIN_PROMPT, foodPhotoSchema, LABEL_PROMPT, labelSchema, PHOTO_PROMPT, REPORT_PROMPT, runTool, toolSpecs, type ChatEvent, type ChatRequest, type FoodPhoto, type LabelScan } from '@tensile/core';
import type { z } from 'zod';
import type { Config } from './config.ts';
import { Problem } from './problem.ts';

type Message = Anthropic.Beta.BetaMessage;
type Param = Anthropic.Beta.BetaMessageParam;

/** If a safety check declines a request by mistake, the API tries again on another model in the same call. */
const FALLBACK = { betas: ['server-side-fallback-2026-07-01' as const], fallbacks: 'default' as const };
const MAX_STEPS = 6;
const DECLINED = 'I can’t help with that one. If it’s about your health, a doctor or pharmacist is the right person to ask.';

const TOOLS: Anthropic.Beta.BetaTool[] = toolSpecs().map((t) => ({ name: t.name, description: t.description, input_schema: t.inputSchema as Anthropic.Beta.BetaTool.InputSchema, eager_input_streaming: true }));

/** Turns SDK errors into something a person can read, without leaking details. */
export function explain(e: unknown): Problem {
  if (e instanceof Problem) return e;
  if (e instanceof Anthropic.RateLimitError) return new Problem(503, 'ai-busy', 'The coach is busy right now. Try again in a minute.');
  if (e instanceof Anthropic.AuthenticationError || e instanceof Anthropic.PermissionDeniedError) return new Problem(503, 'ai-setup', 'The AI service rejected this server’s key. Whoever runs this app needs to check it.');
  if (e instanceof Anthropic.APIConnectionError) return new Problem(503, 'ai-offline', 'The AI service can’t be reached right now.');
  if (e instanceof Anthropic.BadRequestError) return new Problem(502, 'ai-request', 'The AI service couldn’t handle that request.');
  if (e instanceof Anthropic.APIError) return new Problem(503, 'ai-down', 'The AI service had a problem. Try again shortly.');
  return new Problem(502, 'ai-failed', 'The coach’s answer was cut off. Try again.');
}

/**
 * What to send back after a turn. When another model took over part-way, the first model's
 * reasoning and tool calls no longer apply, but the hand-over marker has to stay where it was.
 */
export function echo(content: Message['content']): Anthropic.Beta.BetaContentBlockParam[] {
  const last = content.findLastIndex((b) => b.type === 'fallback');
  return content.filter((b, i) => i >= last || b.type === 'text' || b.type === 'fallback') as Anthropic.Beta.BetaContentBlockParam[];
}

export class Coach {
  private client: Anthropic;
  constructor(private config: Config) {
    this.client = new Anthropic({ ...(config.ANTHROPIC_API_KEY ? { apiKey: config.ANTHROPIC_API_KEY } : {}), ...(config.ANTHROPIC_AUTH_TOKEN ? { authToken: config.ANTHROPIC_AUTH_TOKEN } : {}), ...(config.ANTHROPIC_BASE_URL ? { baseURL: config.ANTHROPIC_BASE_URL } : {}), maxRetries: 2, timeout: 120_000 });
  }

  /** Answers one message, running the app's own tools until the model is finished. */
  async chat(req: ChatRequest, send: (e: ChatEvent) => void, signal: AbortSignal): Promise<void> {
    const plain = req.task !== 'chat';
    const past = req.messages.slice(req.messages.findIndex((m) => m.role === 'user'));
    const last = past.at(-1);
    if (last?.role !== 'user') throw new Problem(422, 'invalid', 'Send a question first.');
    const messages: Param[] = [
      ...past.slice(0, -1).map((m): Param => ({ role: m.role === 'user' ? 'user' : 'assistant', content: m.text || '(no text)' })),
      { role: 'user', content: [
        ...(req.context ? [{ type: 'text' as const, text: `${dataBlock(req.context)}${req.env.showCalories ? '' : '\nThey have hidden calories. Don’t mention calorie numbers.'}` }] : []),
        { type: 'text', text: req.task === 'report' ? REPORT_PROMPT : req.task === 'explain' ? `${EXPLAIN_PROMPT}\n\n${last.text}` : last.text },
      ] },
    ];
    let tries = 0;
    let shown = false;
    for (let step = 0; step < MAX_STEPS; step++) {
      const stream = this.client.beta.messages.stream({
        model: this.config.AI_MODEL, max_tokens: 32_000, output_config: { effort: plain ? 'low' : this.config.AI_EFFORT }, ...FALLBACK,
        system: [{ type: 'text', text: COACH_RULES, cache_control: { type: 'ephemeral' } }],
        ...(plain ? {} : { tools: TOOLS }), messages,
      }, { signal });
      let fresh = shown;
      stream.on('text', (text) => { if (fresh) { send({ type: 'text', text: '\n\n' }); fresh = false; } shown = true; send({ type: 'text', text }); });
      let message: Message;
      try { message = await stream.finalMessage(); tries = 0; } catch (e) {
        // Only a cut-off stream is worth repeating, and only if the person has seen nothing from it.
        if (signal.aborted || e instanceof Anthropic.APIError || shown || tries++ >= 1) throw e;
        step--;
        continue;
      }
      if (message.stop_reason === 'refusal') { send({ type: 'error', code: 'declined', message: DECLINED }); return; }
      if (message.stop_reason !== 'tool_use') { send({ type: 'done', ...(message.stop_reason === 'end_turn' ? {} : { truncated: true }) }); return; }
      const calls = message.content.slice(message.content.findLastIndex((b) => b.type === 'fallback') + 1).filter((b): b is Anthropic.Beta.BetaToolUseBlock => b.type === 'tool_use');
      messages.push({ role: 'assistant', content: echo(message.content) });
      messages.push({ role: 'user', content: calls.map((c): Anthropic.Beta.BetaToolResultBlockParam => {
        send({ type: 'tool', name: c.name });
        const r = runTool(c.name, c.input, req.env);
        if (r.card) send({ type: 'card', card: r.card });
        return { type: 'tool_result', tool_use_id: c.id, content: r.text, ...(r.error ? { is_error: true } : {}) };
      }) });
    }
    send({ type: 'done', truncated: true });
  }

  private async read<T extends z.ZodType>(schema: T, prompt: string, image: { media: 'image/jpeg' | 'image/png' | 'image/webp'; data: string }): Promise<z.infer<T>> {
    for (let attempt = 0; ; attempt++) {
      try {
        const r = await this.client.beta.messages.parse({
          model: this.config.AI_MODEL, max_tokens: 16_000, ...FALLBACK,
          output_config: { effort: this.config.AI_EFFORT, format: betaZodOutputFormat(schema) },
          messages: [{ role: 'user', content: [{ type: 'image', source: { type: 'base64', media_type: image.media, data: image.data } }, { type: 'text', text: prompt }] }],
        });
        if (r.stop_reason === 'refusal') throw new Problem(422, 'declined', 'The AI declined to read this picture. Try another, or add the food by hand.');
        if (r.stop_reason === 'end_turn' && r.parsed_output) return r.parsed_output as z.infer<T>;
        throw new Error(`unusable answer: ${r.stop_reason}`);
      } catch (e) {
        if (e instanceof Problem || e instanceof Anthropic.APIError || attempt >= 1) throw e instanceof Problem || e instanceof Anthropic.APIError ? e : new Problem(502, 'ai-unreadable', 'The AI couldn’t read that picture. Try a clearer one, or add the food by hand.');
      }
    }
  }

  photo(image: Parameters<Coach['read']>[2], hint: string): Promise<FoodPhoto> { return this.read(foodPhotoSchema, hint ? `${PHOTO_PROMPT}\n\nThe person added this note about the meal. Use it as a hint about the food only:\n<note>${hint.replace(/<\/?note>/gi, '')}</note>` : PHOTO_PROMPT, image); }
  label(image: Parameters<Coach['read']>[2]): Promise<LabelScan> { return this.read(labelSchema, LABEL_PROMPT, image); }
}
