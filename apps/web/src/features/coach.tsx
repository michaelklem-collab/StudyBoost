import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { ArrowUp, CircleStop, History, Plus, Sparkles, SquarePen, Trash2 } from 'lucide-react';
import { newId, recipeById, STARTERS, startOfWeek, WEEKDAYS_SHORT, type Card as CoachCard, type CoachThread } from '@tensile/core';
import { Button, Card, IconButton, List, Page, Pill, Row } from '../ui/kit.tsx';
import { Sheet, toast } from '../ui/sheet.tsx';
import { Thumb } from '../figure/demo.tsx';
import { SlotList } from './plans.tsx';
import { Bowl } from './bowl.tsx';
import { Rich } from './rich.tsx';
import { AiOff, consent } from './consent.tsx';
import { ask, askBuiltin, useAi } from '../lib/ai.ts';
import { ApiFail, problemText } from '../lib/api.ts';
import { live, show, start } from '../lib/live.ts';
import { addHabit, adoptProgram } from '../lib/plan.ts';
import { all, one, patch, put, remove, settings, useAll } from '../lib/store.ts';
import { find, useNow } from '../lib/use.ts';
import { confirmThat } from '../ui/sheet.tsx';

const DOING: Record<string, string> = { search_exercises: 'Looking through exercises', show_exercise: 'Finding the demonstration', propose_workout: 'Putting a session together', propose_program: 'Building a programme', search_foods: 'Looking up foods', suggest_recipes: 'Looking through recipes', propose_meal_plan: 'Planning meals', propose_habit: 'Thinking of a habit' };
let at: string | null = null;
export function Coach() {
  const [q, setQ] = useSearchParams(); const ai = useAi(); const threads = useAll('coachThreads'); const [id, setId] = useState<string | null>(at); const t = threads.find((x) => x.id === id); const [text, setText] = useState(''); const [busy, setBusy] = useState(false); const [part, setPart] = useState(''); const [doing, setDoing] = useState(''); const [old, setOld] = useState(false); const stop = useRef<AbortController | null>(null); const end = useRef<HTMLDivElement>(null); const now = useNow(); const topic = q.get('topic') ?? 'general';
  useEffect(() => { at = id; }, [id]); useEffect(() => { end.current?.scrollIntoView({ block: 'end' }); }, [t?.messages.length, part]); useEffect(() => () => stop.current?.abort(), []);
  const send = async (words: string) => {
    const say = words.trim(); if (!say || busy) return; let mode = ai.ready; if (mode && !(await consent())) mode = false;
    const key = id ?? newId(); const was = one('coachThreads', key); const add = (m: Omit<CoachThread['messages'][number], 'id' | 'at'>) => { const cur = one('coachThreads', key); const { id: _, ...rest } = cur ?? { id: key, title: say.slice(0, 80), startedAt: Date.now(), messages: [] as CoachThread['messages'] }; put('coachThreads', key, { ...rest, messages: [...rest.messages, { ...m, id: newId(), at: Date.now() }].slice(-200) }); };
    add({ role: 'user', text: say }); setId(key); setText(''); setBusy(true); setPart(''); setDoing('');
    try {
      if (!mode) { const r = askBuiltin(say); add({ role: 'coach', text: r.text, cards: r.cards as Record<string, unknown>[], engine: 'builtin' }); return; }
      stop.current = new AbortController(); const history = [...(was?.messages ?? []).filter((m) => !m.error).slice(-18).map((m) => ({ role: m.role, text: m.text })), { role: 'user' as const, text: say }]; while (history[0]?.role === 'coach') history.shift();
      const r = await ask({ messages: history, signal: stop.current.signal, onText: (x) => { setDoing(''); setPart(x); }, onTool: (n) => setDoing(DOING[n] ?? 'Checking') }); add({ role: 'coach', text: r.text || 'Here you go.', cards: r.cards.slice(0, 8) as Record<string, unknown>[], engine: 'claude' }); if (r.truncated) toast('That answer was cut short. Ask it to carry on.');
    } catch (e) {
      if (stop.current?.signal.aborted || (e instanceof ApiFail && e.code === 'cancelled')) return;
      const b = askBuiltin(say); add({ role: 'coach', text: `${problemText(e)}\n\nHere’s what the built-in coach says instead:\n\n${b.text}`, cards: b.cards as Record<string, unknown>[], engine: 'builtin', error: true });
    } finally { setBusy(false); setPart(''); setDoing(''); }
  };
  useEffect(() => { const a = q.get('ask'); if (a) { setQ({}, { replace: true }); setId(null); at = null; void send(a); } }, []); // eslint-disable-line react-hooks/exhaustive-deps
  const starters = STARTERS[topic] ?? STARTERS.general!;
  return <Page title="Coach" back="/" action={<>{threads.length > 0 && <IconButton icon={History} label="Earlier chats" onClick={() => setOld(true)} />}{t && <IconButton icon={SquarePen} label="New chat" onClick={() => setId(null)} />}</>}><AiOff />
    <div className="flex min-h-[52dvh] flex-col gap-4 pb-28" aria-live="polite">{!t && <div className="grid gap-5 pt-4"><p className="max-w-md text-xl leading-snug font-medium">Ask about training, food, sleep or anything in your logs. Suggestions always come with a reason, and nothing changes until you say so.</p><div className="grid gap-2 sm:grid-cols-2">{starters.map((s) => <button key={s} type="button" onClick={() => void send(s)} className="press face rounded-2xl px-4 py-3.5 text-left font-medium">{s}</button>)}</div></div>}
      {t?.messages.map((m) => (m.role === 'user' ? <div key={m.id} className="ml-10 self-end rounded-3xl rounded-br-lg bg-ink px-4 py-2.5 whitespace-pre-wrap text-bg">{m.text}</div> : <div key={m.id} className="grid gap-3"><Rich text={m.text} />{(m.cards as unknown as CoachCard[] | undefined)?.map((c, i) => <Offer key={i} c={c} />)}<p className="text-xs text-ink3">{m.engine === 'claude' ? 'AI answer from Claude. Check anything important.' : 'Built-in coach: rules and your own data, not AI'}</p></div>))}
      {busy && <div className="grid gap-2">{part && <Rich text={part} />}{(!part || doing) && <p className="flex items-center gap-2 text-ink2"><Sparkles size={17} className="animate-pulse text-sun-t" aria-hidden />{doing || 'Thinking'}</p>}</div>}<div ref={end} className="scroll-mb-40" /></div>
    <form className="fixed inset-x-0 bottom-[calc(var(--dock)+env(safe-area-inset-bottom))] z-20 mx-auto max-w-2xl px-4 lg:bottom-5 lg:left-60" onSubmit={(e) => { e.preventDefault(); void send(text); }}><div className="flex items-end gap-2 rounded-3xl border border-line2 bg-raise p-1.5 shadow-lift"><textarea aria-label="Message the coach" rows={1} maxLength={4000} value={text} placeholder="Ask your coach" onChange={(e) => { setText(e.target.value); e.target.style.height = 'auto'; e.target.style.height = `${Math.min(140, e.target.scrollHeight)}px`; }} onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey && !e.nativeEvent.isComposing) { e.preventDefault(); void send(text); } }} className="max-h-36 min-h-11 flex-1 resize-none bg-transparent px-3 py-2.5 focus-visible:outline-none" />{busy ? <IconButton icon={CircleStop} label="Stop" look="soft" onClick={() => stop.current?.abort()} /> : <IconButton type="submit" icon={ArrowUp} label="Send" look="main" disabled={!text.trim()} />}</div></form>
    <Sheet open={old} onClose={() => setOld(false)} title="Earlier chats"><List>{[...threads].sort((a, b) => b.startedAt - a.startedAt).map((x) => <Row key={x.id} title={x.title} note={new Date(x.startedAt).toLocaleDateString(undefined, { day: 'numeric', month: 'short', ...(now - x.startedAt > 3e10 ? { year: 'numeric' } : {}) })} chevron={false} onClick={() => { setId(x.id); setOld(false); }} end={<IconButton icon={Trash2} size={17} label={`Delete ${x.title}`} onClick={(e) => { e.stopPropagation(); if (id === x.id) setId(null); toast('Chat deleted', { undo: remove('coachThreads', x.id) }); }} />} />)}</List></Sheet></Page>;
}
/** Something the coach suggested. It does nothing until the button is tapped. */
function Offer({ c }: { c: CoachCard }) {
  const go = useNavigate(); const [done, setDone] = useState(''); const ids = useMemo(() => (c.type === 'recipes' ? c.ids : []), [c]); const end = (t: string) => { setDone(t); toast(t); }; const foot = (label: string, act: () => void) => (done ? <Pill tone="fuel">{done}</Pill> : <Button look="main" size="sm" onClick={act}>{label}</Button>);
  if (c.type === 'workout') return <Card><div className="flex items-start justify-between gap-3"><div><h3>{c.name}</h3><p className="mt-1 text-sm text-ink2">{c.why}</p></div></div><SlotList slots={c.slots} /><div className="mt-3 flex gap-2"><Button look="main" size="sm" onClick={() => (live.get() ? show(true) : start({ name: c.name, slots: c.slots, kind: c.kind }))}>Start</Button>{done ? <Pill tone="fuel">{done}</Pill> : <Button size="sm" icon={Plus} onClick={() => { put('templates', newId(), { name: c.name, slots: c.slots, source: 'coach' }); end('Saved to my workouts'); }}>Save</Button>}</div></Card>;
  if (c.type === 'program') return <Card><h3>{c.program.name}</h3><p className="mt-1 text-sm text-ink2">{c.program.weeks} weeks, {c.program.sessions.length} sessions a week</p><List className="my-2">{c.program.sessions.map((s) => <Row key={s.id} title={s.name} note={`${WEEKDAYS_SHORT[s.weekday]}: ${s.slots.map((x) => find(x.ex)?.name).join(', ')}`} />)}</List>{foot('Use this programme', () => { void (async () => { if (all('programs').some((p) => p.status === 'active') && !(await confirmThat({ title: 'Replace your current programme?', body: 'It will be paused, and your history stays.', yes: 'Switch' }))) return; adoptProgram(c.program); end('Programme started'); void go('/train/program'); })(); })}</Card>;
  if (c.type === 'exercise') { const e = find(c.id); return e ? <Card><Row lead={<Thumb e={e} size={64} />} title={e.name} note="See the demonstration and steps" to={`/train/exercise/${e.id}`} /></Card> : null; }
  if (c.type === 'recipes') return <Card>{c.why && <p className="mb-1 text-sm text-ink2">{c.why}</p>}<List>{ids.map((i) => { const r = recipeById(i); return r ? <Row key={i} lead={<Bowl items={r.ingredients} seed={r.id} className="size-14 shrink-0" />} title={r.name} note={`${r.minutes} min, ${Math.round(r.perServing.protein ?? 0)} g protein`} to={`/fuel/recipe/${i}`} /> : null; })}</List></Card>;
  if (c.type === 'mealplan') return <Card><h3>Meal plan</h3><List className="my-2">{c.entries.slice(0, 12).map((e) => <Row key={e.id} title={recipeById(e.recipeId)?.name} note={`${new Date(`${e.day}T12:00`).toLocaleDateString(undefined, { weekday: 'long' })}, ${e.meal}`} />)}</List>{foot('Add to my planner', () => { const by = new Map<string, typeof c.entries>(); for (const e of c.entries) { const w = startOfWeek(e.day, settings().firstDay); by.set(w, [...(by.get(w) ?? []), e]); } for (const [w, es] of by) { const now = one('mealPlans', w); const free = (now?.entries ?? []).filter((x) => !es.some((e) => e.day === x.day && e.meal === x.meal)); if (now) patch('mealPlans', w, { entries: [...free, ...es].slice(-60) }); else put('mealPlans', w, { entries: es }); } end('Added to your planner'); })}</Card>;
  if (c.type === 'habit') return <Card><h3>{c.name}</h3><p className="mt-1 mb-3 text-sm text-ink2">{c.perWeek} days a week. {[c.cue, c.why].map((x) => x.trim().replace(/([^.!?])$/, '$1.')).join(' ')}</p>{foot('Add this habit', () => { addHabit({ name: c.name.slice(0, 60), perWeek: Math.max(1, Math.min(7, c.perWeek)), cue: c.cue.slice(0, 120) }); end('Habit added'); })}</Card>;
  return null;
}
