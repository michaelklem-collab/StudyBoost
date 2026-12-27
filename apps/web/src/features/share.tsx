import { useEffect, useState } from 'react';
import { formatDistance, formatMinutes, type GroupView, type PostBody } from '@tensile/core';
import { Area, Button, Field, Note, Select } from '../ui/kit.tsx';
import { Sheet, toast } from '../ui/sheet.tsx';
import { canShare, copy, shareText } from '../lib/device.ts';
import { get, post, problemText } from '../lib/api.ts';
import { session } from '../lib/session.ts';
import { settings } from '../lib/store.ts';
import { SERVER } from '../lib/where.ts';
import type { CardArt } from '../lib/card.ts';
import { Picture } from './picture.tsx';

export const bodyText = (b: PostBody): string => b.type === 'workout' ? `${b.name}: ${b.sets} sets in ${formatMinutes(b.minutes)}` : b.type === 'activity' ? `${b.name}: ${formatMinutes(b.minutes)}${b.m ? `, ${formatDistance(b.m, settings().units)}` : ''}` : b.type === 'template' ? `Workout: ${b.name}` : '';
/** Nothing is posted until this form is sent. It never includes weights lifted, photos, routes or notes. */
export function ShareSheet({ open, onClose, body, art }: { open: boolean; onClose: () => void; body: PostBody; /** A picture for other apps. */ art?: CardArt }) {
  const { me } = session.use(); const [text, setText] = useState(''); const [groups, setGroups] = useState<GroupView[]>([]); const [to, setTo] = useState(''); const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  useEffect(() => { if (open && me) get<{ groups: GroupView[] }>('/social/groups').then((r) => setGroups(r.groups)).catch(() => undefined); }, [open, me]);
  const send = async () => { setBusy(true); setErr(''); try { await post('/social/posts', { text, body, ...(to ? { groupId: to } : {}) }); toast('Shared'); setText(''); onClose(); } catch (e) { setErr(problemText(e)); } finally { setBusy(false); } };
  const plain = [bodyText(body), 'exercises' in body ? body.exercises.map((x) => x.name).join(', ') : ''].filter(Boolean).join('\n');
  return <Sheet open={open} onClose={onClose} title="Share"><div className="grid gap-4">{art && open && <><Picture art={art} file="training.png" small /><p className="text-center text-xs text-ink3">{art.route && art.route.length > 1 ? 'Shows the shape of your route without a map. ' : ''}Weights are never in the picture.</p></>}<div className="rounded-2xl bg-well p-4"><p className="font-semibold">{bodyText(body)}</p>{'exercises' in body && <p className="mt-1 text-sm text-ink2">{body.exercises.map((x) => x.name).join(', ')}</p>}</div>
    {me ? <><Field label="Say something (optional)">{(a) => <Area {...a} maxLength={500} value={text} onChange={(e) => setText(e.target.value)} />}</Field><Field label="Who sees it">{(a) => <Select id={a.id} value={to} onChange={setTo} options={[{ id: '', label: 'My friends' }, ...groups.map((g) => ({ id: g.id, label: g.name }))]} />}</Field>{err && <Note tone="bad">{err}</Note>}<Button look="main" size="lg" busy={busy} onClick={() => void send()}>Share</Button></> : <Note>{SERVER ? 'Log in to share with friends inside the app, or send a summary somewhere else.' : __PAGE__ ? 'Sharing with friends needs the full app. You can still copy a summary.' : 'Send a summary to anyone you like.'}</Note>}
    <Button onClick={async () => { if (canShare()) try { await shareText(plain); return; } catch { /* Copy it instead. */ } toast((await copy(plain)) ? 'Copied' : 'Copying was blocked.'); }}>{canShare() ? (me ? 'Share another way' : 'Share') : 'Copy as text'}</Button><p className="text-xs text-ink3">Weights, routes, notes and photos are never included in a post.</p></div></Sheet>;
}
