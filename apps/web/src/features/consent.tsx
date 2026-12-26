import { useState } from 'react';
import { Sparkles } from 'lucide-react';
import { Button, List, Note, Toggle } from '../ui/kit.tsx';
import { Sheet } from '../ui/sheet.tsx';
import { signal } from '../lib/signal.ts';
import { agree, agreed, useAi } from '../lib/ai.ts';
import { settings } from '../lib/store.ts';

const ask = signal<((ok: boolean) => void) | null>(null);
/** Resolves true once the person has agreed to send data to Claude. Asked once, changeable in Privacy. */
export const consent = (): Promise<boolean> => (agreed() ? Promise.resolve(true) : new Promise((done) => ask.set(() => done)));
export function ConsentSheet() {
  const fn = ask.use(); const [s, set] = useState(() => settings().ai); const end = (ok: boolean) => { if (ok) agree(s); fn?.(ok); ask.set(null); };
  return <Sheet open={!!fn} onClose={() => end(false)} title="Before you use AI" foot={<div className="grid gap-2"><Button look="main" size="lg" wide onClick={() => end(true)}>Agree and continue</Button><Button look="ghost" wide onClick={() => end(false)}>Not now</Button></div>}><div className="grid gap-4"><p className="flex gap-3"><Sparkles className="mt-0.5 shrink-0 text-sun-t" size={20} aria-hidden /><span>AI answers come from Claude, made by Anthropic. To answer well, it’s sent a short summary of what you choose here, plus what you type and any food photo you pick.</span></p><AiShares value={s} onChange={set} /><Note>Your name, email, progress photos, notes and location are never included. AI can be wrong, so check anything important. It isn’t medical advice.</Note></div></Sheet>;
}
type Ai = ReturnType<typeof settings>['ai'];
export const AiShares = ({ value, onChange }: { value: Ai; onChange: (a: Ai) => void }) => <List>{([['training', 'Training', 'Recent sessions, records and your programme'], ['nutrition', 'Food', 'Daily totals and what you’ve eaten lately'], ['recovery', 'Recovery', 'Sleep, check-ins, heart rate if you log it'], ['profile', 'About you', 'Age range, experience, goals, equipment, diet and allergies']] as const).map(([k, t, n]) => <Toggle key={k} title={t} note={n} on={value[k]} onChange={(on) => onChange({ ...value, [k]: on })} />)}</List>;
export const AiOff = () => { const a = useAi(); if (a.ready) return null; return <Note icon={Sparkles} action={a.fix === 'sign-in' ? <Button size="sm" to="/you/account">Sign in</Button> : undefined}>{a.reason}</Note>; };
