import { useId, useLayoutEffect, useRef, useState, type ButtonHTMLAttributes, type InputHTMLAttributes, type ReactNode, type Ref, type TextareaHTMLAttributes } from 'react';
import { Link, useLocation, useNavigate } from 'react-router';
import { Check, ChevronLeft, ChevronRight, Minus, Plus, Search, X, type LucideIcon } from 'lucide-react';
import { haptic } from '../lib/device.ts';

export type Tone = 'train' | 'fuel' | 'recover' | 'habit' | 'sun' | 'water';
export const cx = (...c: (string | false | null | undefined)[]) => c.filter(Boolean).join(' ');
/** Spelled out so the stylesheet includes every class. */
export const TEXT: Record<Tone, string> = { train: 'text-train-t', fuel: 'text-fuel-t', recover: 'text-recover-t', habit: 'text-habit-t', sun: 'text-sun-t', water: 'text-water-t' };
/** A soft coloured light behind a figure. */
export const glow = (hue: Tone) => ({ background: `radial-gradient(95% 85% at 50% 30%, color-mix(in oklab, var(--${hue}) 52%, var(--card)), color-mix(in oklab, var(--${hue}) 17%, var(--card)) 78%)` });
export const WASH: Record<Tone, string> = { train: 'bg-train/14 text-train-t', fuel: 'bg-fuel/14 text-fuel-t', recover: 'bg-recover/14 text-recover-t', habit: 'bg-habit/14 text-habit-t', sun: 'bg-sun/14 text-sun-t', water: 'bg-water/14 text-water-t' };
export const FILL: Record<Tone, string> = { train: 'bg-train', fuel: 'bg-fuel', recover: 'bg-recover', habit: 'bg-habit', sun: 'bg-sun', water: 'bg-water' };

/* Buttons */
type Look = 'main' | 'soft' | 'line' | 'ghost' | 'danger';
const LOOK: Record<Look, string> = {
  main: 'bg-cta text-cta-ink hov:opacity-90', soft: 'bg-well text-ink hov:bg-line2', line: 'border border-line2 text-ink hov:bg-well', ghost: 'text-ink2 hov:bg-well hov:text-ink', danger: 'bg-crit/14 text-crit-t hov:bg-crit/22',
};
interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> { look?: Look; size?: 'sm' | 'md' | 'lg'; icon?: LucideIcon; busy?: boolean; wide?: boolean; to?: string; ref?: Ref<HTMLButtonElement> }
export function Button({ look = 'soft', size = 'md', icon: Icon, busy, wide, to, className, children, disabled, ...rest }: ButtonProps) {
  const cls = cx('press inline-flex select-none items-center justify-center gap-2 rounded-full font-semibold whitespace-nowrap disabled:opacity-45', { sm: 'min-h-9 px-3.5 text-[0.8125rem]', md: 'min-h-11 px-5 text-[0.9375rem]', lg: 'min-h-13 px-7 text-base' }[size], LOOK[look], wide && 'w-full', className);
  const inner = <>{busy ? <Spinner /> : Icon && <Icon size={size === 'sm' ? 16 : 18} aria-hidden />}{children}</>;
  if (to !== undefined && !disabled) return <Link to={to} className={cls} aria-label={rest['aria-label']}>{inner}</Link>;
  return <button type="button" {...rest} disabled={disabled || busy} aria-busy={busy || undefined} className={cls}>{inner}</button>;
}
export function IconButton({ icon: Icon, label, look = 'ghost', to, className, size = 20, ...rest }: { icon: LucideIcon; label: string; look?: Look; to?: string; size?: number } & ButtonHTMLAttributes<HTMLButtonElement>) {
  const cls = cx('press grid size-11 shrink-0 place-items-center rounded-full disabled:opacity-40', LOOK[look], className);
  if (to !== undefined) return <Link to={to} aria-label={label} title={label} className={cls}><Icon size={size} aria-hidden /></Link>;
  return <button type="button" {...rest} aria-label={label} title={label} className={cls}><Icon size={size} aria-hidden /></button>;
}
export const Spinner = ({ size = 18 }: { size?: number }) => <span role="status" aria-label="Working" className="inline-block shrink-0 animate-spin rounded-full border-2 border-current border-t-transparent opacity-70" style={{ width: size, height: size }} />;

/* Layout */
export function Page({ title, sub, back, action, wide, children }: { title: string; sub?: ReactNode; /** Where the back arrow goes when there is no history. */ back?: string; action?: ReactNode; wide?: boolean; children: ReactNode }) {
  const go = useNavigate(); const at = useLocation();
  useLayoutEffect(() => { document.title = title; }, [title]);
  return (
    <div className={cx('mx-auto w-full px-4 pb-10 sm:px-6 lg:px-8', wide ? 'max-w-[84rem]' : 'max-w-3xl')}>
      <header className={cx('flex min-h-16 items-center gap-2 pt-[var(--sat)]', !!sub && 'py-2')}>
        {back !== undefined && <IconButton icon={ChevronLeft} label="Back" className="-ml-3" size={24} onClick={() => { if (at.key !== 'default') void go(-1); else void go(back, { replace: true }); }} />}
        <div className="min-w-0 flex-1 py-2"><h1 className={back !== undefined ? 'text-[1.5rem]' : cx(title.length > 13 ? 'text-[1.75rem]' : 'text-[2.1rem]', 'sm:text-[2.6rem]')} style={{ fontStretch: '118%' }}>{title}</h1>{sub && <p className="mt-0.5 text-sm text-ink2">{sub}</p>}</div>
        <div className="flex shrink-0 items-center gap-1">{action}</div>
      </header>
      <div className="grid gap-4 pt-1 [&>*]:min-w-0">{children}</div>
    </div>
  );
}
export const Card = ({ children, className, pad = true, as: As = 'section', ...rest }: { children: ReactNode; className?: string; pad?: boolean; as?: 'section' | 'div' | 'article' | 'li' } & { 'aria-label'?: string; id?: string }) => <As {...rest} className={cx('face relative min-w-0 rounded-3xl', pad && 'p-4 sm:p-5', className)}>{children}</As>;
export const Head = ({ title, note, action, icon: Icon, tone }: { title: ReactNode; note?: ReactNode; action?: ReactNode; icon?: LucideIcon; tone?: Tone }) => (
  <div className="mb-3 flex items-center gap-3 last:mb-0">
    {Icon && <span className={cx('grid size-9 shrink-0 place-items-center rounded-xl', tone ? WASH[tone] : 'bg-well text-ink2')}><Icon size={18} aria-hidden /></span>}
    <div className="min-w-0 flex-1"><h2 className="text-[1.0625rem]">{title}</h2>{note && <p className="text-[0.8125rem] text-ink2">{note}</p>}</div>{action}
  </div>
);
export const More = ({ to, children = 'See all' }: { to: string; children?: ReactNode }) => <Link to={to} className="press -my-2 -mr-2 inline-flex min-h-10 shrink-0 items-center gap-0.5 rounded-full px-2 text-sm font-medium text-ink2 hov:text-ink">{children}<ChevronRight size={16} aria-hidden /></Link>;
/** A line in a list. Becomes a link or a button when it leads somewhere. */
export function Row({ icon: Icon, tone, lead, title, note, end, to, href, onClick, chevron = true, disabled }: { icon?: LucideIcon; tone?: Tone; lead?: ReactNode; title: ReactNode; note?: ReactNode; end?: ReactNode; to?: string; href?: string; onClick?: () => void; chevron?: boolean; disabled?: boolean }) {
  const body = <>
    {lead ?? (Icon && <span className={cx('grid size-10 shrink-0 place-items-center rounded-xl', tone ? WASH[tone] : 'bg-well text-ink2')}><Icon size={19} aria-hidden /></span>)}
    <span className="min-w-0 flex-1"><span className="block font-medium">{title}</span>{note && <span className="block text-[0.8125rem] leading-snug text-ink2">{note}</span>}</span>
    {end}{(to !== undefined || href || onClick) && chevron && <ChevronRight size={18} className="text-ink3" aria-hidden />}
  </>;
  const cls = 'flex min-h-14 w-full items-center gap-3 py-2 text-left';
  if (to !== undefined) return <Link to={to} className={cx(cls, 'press')}>{body}</Link>;
  if (href) return <a href={href} target="_blank" rel="noreferrer" className={cx(cls, 'press')}>{body}</a>;
  if (onClick) return <button type="button" disabled={disabled} onClick={onClick} className={cx(cls, 'press disabled:opacity-50')}>{body}</button>;
  return <div className={cls}>{body}</div>;
}
export const List = ({ children, className }: { children: ReactNode; className?: string }) => <div className={cx('divide-y divide-line', className)}>{children}</div>;
export const Pill = ({ children, tone, icon: Icon }: { children: ReactNode; tone?: Tone; icon?: LucideIcon }) => <span className={cx('inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-xs font-medium whitespace-nowrap', tone ? WASH[tone] : 'bg-well text-ink2')}>{Icon && <Icon size={13} aria-hidden />}{children}</span>;
export const Stat = ({ label, value, note, size = 'md' }: { label: ReactNode; value: ReactNode; note?: ReactNode; size?: 'md' | 'lg' }) => <div className="min-w-0"><div className={cx('big', size === 'lg' ? 'text-4xl' : 'text-2xl')}>{value}</div><div className="mt-1.5 text-[0.8125rem] text-ink2">{label}</div>{note && <div className="text-xs text-ink3">{note}</div>}</div>;
export const Empty = ({ icon: Icon, title, children, action }: { icon?: LucideIcon; title: string; children?: ReactNode; action?: ReactNode }) => (
  <div className="flex flex-col items-center px-4 py-8 text-center">{Icon && <span className="mb-3 grid size-12 place-items-center rounded-2xl bg-well text-ink2"><Icon size={22} aria-hidden /></span>}<h3>{title}</h3>{children && <p className="mt-1.5 max-w-sm text-sm text-ink2">{children}</p>}{action && <div className="mt-4 flex flex-wrap justify-center gap-2">{action}</div>}</div>
);
export const Note = ({ children, tone = 'plain', icon: Icon, action }: { children: ReactNode; tone?: 'plain' | 'warn' | 'bad'; icon?: LucideIcon; action?: ReactNode }) => (
  <div role={tone === 'bad' ? 'alert' : undefined} className={cx('flex items-start gap-3 rounded-2xl p-3.5 text-sm', { plain: 'bg-well text-ink2', warn: 'bg-warn/12 text-ink', bad: 'bg-crit/12 text-ink' }[tone])}>{Icon && <Icon size={18} className={cx('mt-px', tone === 'warn' && 'text-sun-t', tone === 'bad' && 'text-crit-t')} aria-hidden />}<div className="min-w-0 flex-1">{children}</div>{action}</div>
);

/* Choosing */
export function Segmented<T extends string>({ value, onChange, options, label }: { value: T; onChange: (v: T) => void; options: readonly { id: T; label: string }[]; label: string }) {
  return (
    <div role="radiogroup" aria-label={label} className="no-bar flex min-w-0 overflow-x-auto rounded-full bg-well p-1" onKeyDown={(e) => { const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0; if (!d) return; e.preventDefault(); const i = (options.findIndex((o) => o.id === value) + d + options.length) % options.length; onChange(options[i]!.id); (e.currentTarget.children[i] as HTMLElement).focus(); }}>
      {options.map((o) => <button key={o.id} type="button" role="radio" aria-checked={o.id === value} tabIndex={o.id === value ? 0 : -1} onClick={() => { haptic(); onChange(o.id); }} className={cx('press min-h-9 flex-1 rounded-full px-3.5 text-sm font-medium whitespace-nowrap', o.id === value ? 'bg-ink text-bg' : 'text-ink2')}>{o.label}</button>)}
    </div>
  );
}
export const Chip = ({ on, onClick, children, icon: Icon, label }: { on?: boolean; onClick: () => void; children: ReactNode; icon?: LucideIcon; label?: string }) => <button type="button" aria-pressed={on} aria-label={label} onClick={() => { haptic(); onClick(); }} className={cx('press inline-flex min-h-10 items-center gap-1.5 rounded-full border px-3.5 text-sm font-medium whitespace-nowrap', on ? 'border-ink bg-ink text-bg' : 'border-line2 text-ink2 hov:text-ink')}>{Icon && <Icon size={16} aria-hidden />}{children}</button>;
export function Chips<T extends string | number>({ options, value, onChange, label, scroll }: { options: readonly { id: T; label: string }[]; value: readonly T[]; onChange: (v: T[]) => void; label: string; scroll?: boolean }) {
  return <div role="group" aria-label={label} className={cx('flex gap-2', scroll ? 'no-bar bleed overflow-x-auto py-0.5' : 'flex-wrap')}>{options.map((o) => <Chip key={o.id} on={value.includes(o.id)} onClick={() => onChange(value.includes(o.id) ? value.filter((x) => x !== o.id) : [...value, o.id])}>{o.label}</Chip>)}</div>;
}
/** One big tappable answer. */
export const Pick = ({ on, onClick, title, note, icon: Icon, multi }: { on: boolean; onClick: () => void; title: string; note?: string; icon?: LucideIcon; multi?: boolean }) => (
  <button type="button" role={multi ? 'checkbox' : 'radio'} aria-checked={on} onClick={() => { haptic(); onClick(); }} className={cx('press flex min-h-16 w-full items-center gap-3 rounded-2xl border p-3.5 text-left', on ? 'border-ink bg-well' : 'border-line2 hov:bg-raise')}>
    {Icon && <Icon size={21} className={on ? 'text-ink' : 'text-ink2'} aria-hidden />}
    <span className="min-w-0 flex-1"><span className="block font-semibold">{title}</span>{note && <span className="block text-[0.8125rem] text-ink2">{note}</span>}</span>
    <span className={cx('grid size-6 shrink-0 place-items-center border', multi ? 'rounded-lg' : 'rounded-full', on ? 'border-ink bg-ink text-bg' : 'border-line2')}>{on && <Check size={15} strokeWidth={3} aria-hidden />}</span>
  </button>
);
export function Toggle({ on, onChange, title, note, disabled }: { on: boolean; onChange: (on: boolean) => void; title: ReactNode; note?: ReactNode; disabled?: boolean }) {
  const id = useId();
  return (
    <label className={cx('flex min-h-14 items-center gap-4 py-2', disabled ? 'opacity-50' : 'cursor-pointer')}>
      <span className="min-w-0 flex-1"><span id={id} className="block font-medium">{title}</span>{note && <span id={`${id}n`} className="block text-[0.8125rem] leading-snug text-ink2">{note}</span>}</span>
      <button type="button" role="switch" aria-checked={on} aria-labelledby={id} aria-describedby={note ? `${id}n` : undefined} disabled={disabled} onClick={() => { haptic(); onChange(!on); }} className="press relative grid h-11 w-13 shrink-0 place-items-center">
        <span className={cx('h-7 w-12 rounded-full border transition-colors', on ? 'border-ink bg-ink' : 'border-line2 bg-well')}><span className={cx('block size-5.5 translate-y-px rounded-full transition-transform duration-200', on ? 'translate-x-5.5 bg-bg' : 'translate-x-0.5 bg-ink2')} /></span>
      </button>
    </label>
  );
}

/* Typing */
const BOX = 'min-h-12 w-full rounded-2xl border border-line2 bg-raise px-4 py-2.5 transition-colors focus:border-ink focus-visible:outline-none aria-invalid:border-crit';
export function Field({ label, note, error, children }: { label: string; note?: ReactNode; error?: string | undefined; children: (p: { id: string; 'aria-invalid'?: true; 'aria-describedby'?: string }) => ReactNode }) {
  const id = useId();
  return <div><label htmlFor={id} className="mb-1.5 block text-sm font-medium text-ink2">{label}</label>{children({ id, ...(error ? { 'aria-invalid': true as const } : {}), ...(error || note ? { 'aria-describedby': `${id}d` } : {}) })}{(error || note) && <p id={`${id}d`} className={cx('mt-1.5 text-[0.8125rem]', error ? 'text-crit-t' : 'text-ink3')}>{error ?? note}</p>}</div>;
}
export const Input = ({ className, ...p }: InputHTMLAttributes<HTMLInputElement> & { ref?: Ref<HTMLInputElement> }) => <input {...p} className={cx(BOX, className)} />;
export const Area = ({ className, ...p }: TextareaHTMLAttributes<HTMLTextAreaElement> & { ref?: Ref<HTMLTextAreaElement> }) => <textarea rows={3} {...p} className={cx(BOX, 'resize-none', className)} />;
export const Select = ({ value, onChange, options, ...p }: { value: string; onChange: (v: string) => void; options: readonly { id: string; label: string }[]; id?: string; 'aria-label'?: string }) => <select {...p} value={value} onChange={(e) => onChange(e.target.value)} className={cx(BOX, 'appearance-none bg-[length:1rem] bg-[right_1rem_center] bg-no-repeat pr-10')} style={{ backgroundImage: 'url("data:image/svg+xml,%3Csvg xmlns=\'http://www.w3.org/2000/svg\' viewBox=\'0 0 24 24\' fill=\'none\' stroke=\'%238a919b\' stroke-width=\'2.5\'%3E%3Cpath d=\'m6 9 6 6 6-6\'/%3E%3C/svg%3E")' }}>{options.map((o) => <option key={o.id} value={o.id}>{o.label}</option>)}</select>;
/** Keeps what was typed until it is a real number, and accepts a decimal comma. */
export function NumInput({ value, onChange, step, className, bare, ...p }: { value: number | undefined; onChange: (v: number | undefined) => void; step?: 'any' | number; bare?: boolean } & Omit<InputHTMLAttributes<HTMLInputElement>, 'value' | 'onChange' | 'type' | 'step'>) {
  const [text, setText] = useState<string | null>(null);
  const shown = text ?? (value === undefined ? '' : String(value));
  return <input {...p} type="text" inputMode={step === 1 ? 'numeric' : 'decimal'} autoComplete="off" value={shown} onFocus={(e) => { setText(shown); e.currentTarget.select(); }} onBlur={() => setText(null)} onChange={(e) => { const t = e.target.value.replace(',', '.').replace(/[^\d.]/g, ''); setText(t); const n = parseFloat(t); onChange(t === '' || Number.isNaN(n) ? undefined : step === 1 ? Math.round(n) : n); }} className={cx(!bare && BOX, 'num', className)} />;
}
export const Unit = ({ children, unit }: { children: ReactNode; unit: string }) => <div className="relative [&>input]:pr-14">{children}<span className="pointer-events-none absolute inset-y-0 right-4 grid place-items-center text-sm text-ink3">{unit}</span></div>;
export function Stepper({ value, onChange, min = 0, max = 999, step = 1, label, show }: { value: number; onChange: (v: number) => void; min?: number; max?: number; step?: number; label: string; show?: (v: number) => string }) {
  const set = (v: number) => { haptic(); onChange(Math.min(max, Math.max(min, Math.round(v * 100) / 100))); };
  return <div role="group" aria-label={label} className="inline-flex items-center rounded-full bg-well"><IconButton icon={Minus} size={18} label={`Less ${label.toLowerCase()}`} disabled={value <= min} onClick={() => set(value - step)} /><output className="num min-w-14 text-center font-semibold" aria-live="polite">{show ? show(value) : value}</output><IconButton icon={Plus} size={18} label={`More ${label.toLowerCase()}`} disabled={value >= max} onClick={() => set(value + step)} /></div>;
}
export const Slider = ({ value, onChange, min, max, step = 1, label, text, tone }: { value: number; onChange: (v: number) => void; min: number; max: number; step?: number; label: string; text?: string; tone?: Tone }) => <input type="range" className="slide" aria-label={label} aria-valuetext={text} min={min} max={max} step={step} value={value} onChange={(e) => onChange(Number(e.target.value))} style={{ '--fill': `${((value - min) / (max - min)) * 100}%`, ...(tone ? { '--tone': `var(--${tone})` } : {}) } as React.CSSProperties} />;
export function SearchBox({ value, onChange, placeholder, auto }: { value: string; onChange: (v: string) => void; placeholder: string; auto?: boolean }) {
  const ref = useRef<HTMLInputElement>(null);
  return <div className="relative"><Search size={18} className="pointer-events-none absolute top-1/2 left-4 -translate-y-1/2 text-ink3" aria-hidden /><input ref={ref} type="search" enterKeyHint="search" aria-label={placeholder} placeholder={placeholder} value={value} autoFocus={auto} onChange={(e) => onChange(e.target.value)} className={cx(BOX, 'rounded-full pr-11 pl-11 [&::-webkit-search-cancel-button]:hidden')} />{value && <IconButton icon={X} size={18} label="Clear" className="absolute top-1/2 right-0.5 -translate-y-1/2" onClick={() => { onChange(''); ref.current?.focus(); }} />}</div>;
}
/** 1–5 with words, used in the daily check-in. */
export const Five = ({ label, words, value, onChange, tone }: { label: string; words: readonly string[]; value: number | undefined; onChange: (v: number) => void; tone: Tone }) => (
  <div><div className="mb-2 flex justify-between text-sm"><span className="font-medium">{label}</span><span className="text-ink2">{value ? words[value - 1] : ''}</span></div>
    <div role="radiogroup" aria-label={label} className="flex gap-1.5">{words.map((w, i) => <button key={w} type="button" role="radio" aria-checked={value === i + 1} aria-label={w} title={w} onClick={() => { haptic(); onChange(i + 1); }} className={cx('press num h-11 flex-1 rounded-xl text-sm font-semibold', value === i + 1 ? cx(FILL[tone], 'text-black') : 'bg-well text-ink2')}>{i + 1}</button>)}</div>{!value && <div className="mt-1 flex justify-between text-xs text-ink3" aria-hidden><span>{words[0]}</span><span>{words.at(-1)}</span></div>}</div>
);
export const Meter = ({ value, max, tone, label, thin }: { value: number; max: number; tone: Tone; label: string; thin?: boolean }) => <div role="meter" aria-label={label} aria-valuemin={0} aria-valuemax={Math.round(max)} aria-valuenow={Math.round(Math.min(value, max))} aria-valuetext={`${Math.round(value)} of ${Math.round(max)}`} className={cx('overflow-hidden rounded-full bg-well', thin ? 'h-1.5' : 'h-2')}><div className={cx('h-full rounded-full transition-[width] duration-500 ease-out', FILL[tone])} style={{ width: `${Math.min(100, (value / Math.max(1, max)) * 100)}%` }} /></div>;
/** A short explanation, folded away until wanted. */
export const Why = ({ title = 'Why this?', children }: { title?: string; children: ReactNode }) => <details className="group rounded-2xl bg-well/60"><summary className="flex min-h-11 list-none items-center gap-2 px-3.5 text-sm font-medium text-ink2 [&::-webkit-details-marker]:hidden"><ChevronRight size={16} className="transition-transform group-open:rotate-90" aria-hidden />{title}</summary><div className="space-y-2 px-3.5 pb-3.5 text-sm text-ink2">{children}</div></details>;
