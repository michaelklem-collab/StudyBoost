import {
  builtinCoach, coachContext, COACH_RULES, dataBlock, EXPLAIN_PROMPT, foodPhotoSchema, labelSchema, LABEL_PROMPT, PHOTO_PROMPT, REPORT_PROMPT, runTool, toJsonSchema, toolSpecs, type Card, type ChatEvent, type FoodPhoto, type LabelScan, type ToolEnv,
} from '@tensile/core';
import { ApiFail, offlineFail, post, send } from './api.ts';
import { base64, claudeHost, shrink } from './device.ts';
import { features, session } from './session.ts';
import { signal } from './signal.ts';
import { setSettings, settings } from './store.ts';
import { data, library, today } from './use.ts';
import { SERVER } from './where.ts';

/**
 * One interface, three engines. The server's Claude connection when it is set up, Claude through the page host in
 * the preview build, and otherwise the built-in coach, which is rules and is always labelled that way.
 */
export type Engine = 'claude' | 'builtin';
type Sample = ((input: { role: 'user' | 'assistant'; content: string }[] | string, o?: object) => Promise<{ text: string; truncated: boolean }>) & { json(input: string, o?: object): Promise<unknown>; limits(): Promise<{ images?: object; tools?: object }> };
export const pageAi = signal<{ sample: Sample; images: boolean; tools: boolean } | null>(null);
export async function findPageAi() {
  if (!__PAGE__) return;
  const sample = (await claudeHost()?.use('sample').catch(() => null)) as Sample | null | undefined;
  if (!sample) return;
  const l = await sample.limits().catch(() => null);
  pageAi.set({ sample, images: !!l?.images, tools: !!l?.tools });
}
/** Why AI is or isn't available right now, in words the interface can show. */
export interface AiState { ready: boolean; photos: boolean; reason: string; fix?: 'sign-in' | 'consent' | undefined }
export const aiState = (): AiState => {
  if (__PAGE__) return pageAi.get() ? { ready: true, photos: pageAi.get()!.images, reason: '' } : { ready: false, photos: false, reason: 'Claude isn’t available in this view, so the built-in coach answers.' };
  if (!SERVER) return { ready: false, photos: false, reason: 'This is the built-in coach. It works from your own logs, on your phone.' };
  if (!features().ai) return { ready: false, photos: false, reason: 'AI isn’t set up on this server yet, so the built-in coach answers.' };
  if (!session.get().me) return { ready: false, photos: false, reason: 'Sign in to use the AI coach.', fix: 'sign-in' };
  return { ready: true, photos: true, reason: '' };
};
export const useAi = (): AiState => { session.use(); pageAi.use(); return aiState(); };
export const agreed = () => settings().ai.consentAt !== undefined;
export const agree = (d: Partial<ReturnType<typeof settings>['ai']> = {}) => setSettings({ ai: { ...settings().ai, ...d, consentAt: Date.now() } });

const env = (): ToolEnv => { const p = data().profile; return { profile: { ...p, name: '' }, today: today(), showCalories: settings().showCalories }; };
const context = () => coachContext(data(), today(), Date.now());
const pageError = (e: unknown) => {
  const { code } = (e ?? {}) as { code?: string };
  if (code === 'cancelled') return new ApiFail(0, 'cancelled', '');
  const say: Record<string, string> = { not_granted: 'Claude wasn’t allowed for this page, so only the built-in coach can answer.', sampling_disabled: 'Claude isn’t available for this account.', rate_limited: 'You’ve reached a Claude usage limit. Try again later.', session_expired: 'Sign in to Claude again to carry on.', refused: 'Claude declined to answer that. Try asking in a different way.', image_rejected: 'That picture couldn’t be used. Try a JPEG or PNG.', invalid_json: 'The answer came back garbled. Try again.' };
  if (code === 'not_granted' || code === 'sampling_disabled') pageAi.set(null);
  return new ApiFail(502, code ?? 'ai-down', say[code ?? ''] ?? 'Claude couldn’t answer just now. Try again.');
};

export interface AskOptions { messages: { role: 'user' | 'coach'; text: string }[]; task?: 'chat' | 'report' | 'explain'; facts?: string; signal?: AbortSignal; onText?: (whole: string) => void; onTool?: (name: string) => void; onCard?: (c: Card) => void }
export interface Answer { text: string; cards: Card[]; engine: Engine; truncated?: boolean }
export async function ask(o: AskOptions): Promise<Answer> {
  const task = o.task ?? 'chat';
  const cards: Card[] = [];
  const card = (c: Card) => { cards.push(c); o.onCard?.(c); };
  const ctx = o.facts ?? context();
  const page = pageAi.get();
  if (page) {
    const lead = `${COACH_RULES}\n\n${task === 'report' ? `${REPORT_PROMPT}\n\n` : task === 'explain' ? `${EXPLAIN_PROMPT}\n\n` : ''}${dataBlock(ctx)}`;
    const tools = task === 'chat' && page.tools ? toolSpecs().map((t) => ({ ...t, execute: (input: unknown) => { o.onTool?.(t.name); const r = runTool(t.name, input, { ...env(), library: library() }); if (r.card) card(r.card); if (r.error) throw new Error(r.text); return r.text; } })) : undefined;
    try {
      const r = await page.sample([{ role: 'user', content: lead }, ...o.messages.map((m) => ({ role: m.role === 'coach' ? 'assistant' as const : 'user' as const, content: m.text || '…' }))], { cache: false, onText: (u: { text: string }) => o.onText?.(u.text), ...(o.signal ? { signal: o.signal } : {}), ...(tools ? { tools } : {}) });
      return { text: r.text, cards, engine: 'claude', truncated: r.truncated };
    } catch (e) { throw pageError(e); }
  }
  if (!SERVER || !aiState().ready) throw new ApiFail(501, 'ai-off', aiState().reason);
  let res: Response;
  try { res = await send('/ai/chat', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ messages: o.messages.slice(-30), context: ctx.slice(0, 10_000), env: env(), task }), ...(o.signal ? { signal: o.signal } : {}) }); } catch (e) { if (o.signal?.aborted) throw new ApiFail(0, 'cancelled', ''); throw e instanceof ApiFail ? e : offlineFail(); }
  if (!res.ok || !res.body) { const e = (await res.json().catch(() => null)) as { error?: string; message?: string } | null; throw new ApiFail(res.status, e?.error ?? 'ai-down', e?.message ?? 'The coach couldn’t answer just now. Try again.'); }
  const reader = res.body.pipeThrough(new TextDecoderStream()).getReader();
  let buf = ''; let text = ''; let ended = false; let truncated = false;
  try {
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      buf += value;
      const parts = buf.split('\n\n'); buf = parts.pop()!;
      for (const part of parts) for (const line of part.split('\n')) if (line.startsWith('data:')) {
        const ev = JSON.parse(line.slice(5)) as ChatEvent;
        if (ev.type === 'text') { text += ev.text; o.onText?.(text); } else if (ev.type === 'tool') o.onTool?.(ev.name); else if (ev.type === 'card') card(ev.card as Card); else if (ev.type === 'done') { ended = true; truncated = !!ev.truncated; } else throw new ApiFail(502, ev.code, ev.message);
      }
    }
  } catch (e) { if (o.signal?.aborted) throw new ApiFail(0, 'cancelled', ''); if (e instanceof ApiFail) throw e; throw offlineFail(); }
  if (!ended && !text && !cards.length) throw offlineFail();
  return { text, cards, engine: 'claude', truncated };
}
export const askBuiltin = (question: string): Answer => { const r = builtinCoach(question, data(), today(), Date.now(), library()); return { ...r, engine: 'builtin' }; };

async function look<T>(kind: 'photo' | 'label', file: Blob, prompt: string, schema: { parse(v: unknown): T }, body: object): Promise<T> {
  const image = await shrink(file);
  const page = pageAi.get();
  if (page) {
    let raw: unknown;
    try { raw = await page.sample.json(`${prompt}\n\nReply with only one JSON object matching this JSON Schema:\n${JSON.stringify(toJsonSchema((kind === 'photo' ? foodPhotoSchema : labelSchema)))}`, { images: image }); } catch (e) { throw pageError(e); }
    try { return schema.parse(raw); } catch { throw new ApiFail(502, 'ai-unreadable', 'The answer came back garbled. Try again, or add the food by hand.'); }
  }
  return schema.parse(await post(`/ai/${kind}`, { image: { media: 'image/jpeg', data: await base64(image) }, ...body }, { timeout: 90_000 }));
}
export const readPhoto = (file: Blob, hint = ''): Promise<FoodPhoto> => look('photo', file, `${PHOTO_PROMPT}${hint ? `\n\nThe person adds: ${hint}` : ''}`, foodPhotoSchema, { hint });
export const readLabel = (file: Blob): Promise<LabelScan> => look('label', file, LABEL_PROMPT, labelSchema, {});
