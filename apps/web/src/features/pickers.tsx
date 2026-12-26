import { useDeferredValue, useMemo, useState } from 'react';
import { Check, Filter, Heart, Plus, SearchX } from 'lucide-react';
import { EQUIPMENT, EQUIPMENT_LABEL, findExercises, GOALS, GOAL_INFO, LEVEL_LABEL, MUSCLE_GROUPS, MUSCLE_GROUP_IDS, MUSCLE_LABEL, needsLabel, type Equipment, type Exercise, type Goal, type MuscleGroup } from '@tensile/core';
import { Button, Chip, Chips, cx, Empty, List, SearchBox } from '../ui/kit.tsx';
import { Sheet } from '../ui/sheet.tsx';
import { Thumb } from '../figure/demo.tsx';
import { useAll, useProfile } from '../lib/store.ts';
import { plural, useLibrary } from '../lib/use.ts';

const KINDS = { strength: 'Strength', cardio: 'Cardio', mobility: 'Mobility and stretching' } as const;
const kindOf = (e: Exercise): keyof typeof KINDS => (['cardio', 'conditioning'].includes(e.pattern) ? 'cardio' : ['mobility', 'stretch', 'release', 'breathing'].includes(e.pattern) ? 'mobility' : 'strength');
export interface Filters { text: string; groups: MuscleGroup[]; equipment: Equipment[]; levels: (1 | 2 | 3)[]; goals: Goal[]; kinds: (keyof typeof KINDS)[]; mine: boolean; fav: boolean }
export const NO_FILTERS: Filters = { text: '', groups: [], equipment: [], levels: [], goals: [], kinds: [], mine: false, fav: false };

export function useFiltered(f: Filters) {
  const lib = useLibrary(); const p = useProfile(); const pr = useAll('exercisePrefs'); const q = useDeferredValue(f);
  return useMemo(() => { const fav = new Set(pr.filter((x) => x.fav).map((x) => x.id)); return findExercises(lib, { text: q.text, groups: q.groups, equipment: q.equipment, levels: q.levels, goals: q.goals, ...(q.mine ? { have: new Set(p.equipment) } : {}) }).filter((e) => (!q.fav || fav.has(e.id)) && (!q.kinds.length || q.kinds.includes(kindOf(e)))); }, [lib, p.equipment, pr, q]);
}
export function FilterBar({ f, set, auto }: { f: Filters; set: (f: Filters) => void; auto?: boolean }) {
  const [open, setOpen] = useState(false); const more = f.equipment.length + f.levels.length + f.goals.length + f.kinds.length;
  return (
    <div className="grid gap-3">
      <SearchBox placeholder="Search exercises" value={f.text} onChange={(text) => set({ ...f, text })} {...(auto ? { auto } : {})} />
      <div className="no-bar bleed flex gap-2 overflow-x-auto py-0.5"><Chip icon={Filter} on={more > 0} onClick={() => setOpen(true)}>{more ? `Filters (${more})` : 'Filters'}</Chip><Chip on={f.mine} onClick={() => set({ ...f, mine: !f.mine })}>My equipment</Chip><Chip icon={Heart} on={f.fav} onClick={() => set({ ...f, fav: !f.fav })}>Favourites</Chip>{MUSCLE_GROUP_IDS.map((g) => <Chip key={g} on={f.groups.includes(g)} onClick={() => set({ ...f, groups: f.groups.includes(g) ? f.groups.filter((x) => x !== g) : [...f.groups, g] })}>{MUSCLE_GROUPS[g].label}</Chip>)}</div>
      <Sheet open={open} onClose={() => setOpen(false)} title="Filters" foot={<div className="flex gap-2"><Button wide onClick={() => set({ ...NO_FILTERS, text: f.text })}>Clear</Button><Button wide look="main" onClick={() => setOpen(false)}>Show results</Button></div>}>
        <div className="grid gap-6"><div><h3 className="mb-2.5">Type</h3><Chips label="Type" value={f.kinds} onChange={(kinds) => set({ ...f, kinds })} options={Object.entries(KINDS).map(([id, label]) => ({ id: id as keyof typeof KINDS, label }))} /></div><div><h3 className="mb-2.5">Difficulty</h3><Chips label="Difficulty" value={f.levels} onChange={(levels) => set({ ...f, levels })} options={([1, 2, 3] as const).map((id) => ({ id, label: LEVEL_LABEL[id] }))} /></div><div><h3 className="mb-2.5">Good for</h3><Chips label="Goal" value={f.goals} onChange={(goals) => set({ ...f, goals })} options={GOALS.filter((g) => g !== 'eating').map((id) => ({ id, label: GOAL_INFO[id].label }))} /></div><div><h3 className="mb-2.5">Equipment</h3><Chips label="Equipment" value={f.equipment} onChange={(equipment) => set({ ...f, equipment })} options={EQUIPMENT.map((id) => ({ id, label: EQUIPMENT_LABEL[id] }))} /></div></div>
      </Sheet>
    </div>
  );
}
export const ExerciseLine = ({ e }: { e: Exercise }) => <><Thumb e={e} size={56} /><span className="min-w-0 flex-1 text-left"><span className="block font-medium">{e.name}</span><span className="block truncate text-[0.8125rem] text-ink2">{e.primary.map((m) => MUSCLE_LABEL[m]).join(', ')}{needsLabel(e.needs) ? `, ${needsLabel(e.needs).toLowerCase()}` : ''}</span></span></>;
/** Long lists grow as you scroll, so the library opens instantly. */
export function Grow({ items, children }: { items: readonly Exercise[]; children: (e: Exercise) => React.ReactNode }) {
  const [n, setN] = useState(40);
  return <><List>{items.slice(0, n).map(children)}</List>{items.length > n && <div ref={(el) => { if (!el) return; const io = new IntersectionObserver(([x]) => { if (x?.isIntersecting) setN((k) => k + 60); }, { rootMargin: '600px' }); io.observe(el); return () => io.disconnect(); }} className="h-10" />}</>;
}
export function ExercisePicker({ open, onClose, onPick, one, title = 'Add exercises' }: { open: boolean; onClose: () => void; onPick: (ids: string[]) => void; one?: boolean; title?: string }) {
  const [f, set] = useState<Filters>({ ...NO_FILTERS, mine: true }); const [sel, setSel] = useState<string[]>([]); const list = useFiltered(f); const close = () => { setSel([]); set({ ...NO_FILTERS, mine: true }); onClose(); };
  return (
    <Sheet open={open} onClose={close} title={title} full {...(one ? {} : { foot: <Button look="main" size="lg" wide disabled={!sel.length} onClick={() => { onPick(sel); close(); }}>{sel.length ? `Add ${plural(sel.length, 'exercise')}` : 'Choose exercises'}</Button> })}>
      <div className="mx-auto max-w-2xl"><FilterBar f={f} set={set} /><p className="mt-3 text-[0.8125rem] text-ink3" aria-live="polite">{plural(list.length, 'exercise')}</p>
        <Grow items={list}>{(e) => { const on = sel.includes(e.id); return <button key={e.id} type="button" aria-pressed={one ? undefined : on} onClick={() => { if (one) { onPick([e.id]); close(); } else setSel(on ? sel.filter((x) => x !== e.id) : [...sel, e.id]); }} className="press flex w-full items-center gap-3 py-2.5"><ExerciseLine e={e} />{!one && <span className={cx('grid size-7 place-items-center rounded-full border', on ? 'border-ink bg-ink text-bg' : 'border-line2 text-ink3')}>{on ? <Check size={16} strokeWidth={3} aria-hidden /> : <Plus size={16} aria-hidden />}</span>}</button>; }}</Grow>
        {!list.length && <Empty icon={SearchX} title="Nothing matches" action={<><Button onClick={() => set({ ...NO_FILTERS, text: f.text })}>Clear filters</Button><Button to={`/train/exercise/new?name=${encodeURIComponent(f.text)}`}>Add your own</Button></>}>Try fewer filters, or a muscle instead of a name.</Empty>}</div>
    </Sheet>
  );
}
