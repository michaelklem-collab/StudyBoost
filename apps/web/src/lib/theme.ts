import { native } from './native.ts';
import { signal } from './signal.ts';
import { settings, watch } from './store.ts';

export const mode = signal<'dark' | 'light'>(typeof document !== 'undefined' && document.documentElement.dataset.mode === 'light' ? 'light' : 'dark');
function apply() {
  const root = document.documentElement; const want = settings().theme;
  const light = want === 'light' || (want === 'system' && (root.dataset.theme ? root.dataset.theme === 'light' : matchMedia('(prefers-color-scheme: light)').matches));
  root.dataset.mode = light ? 'light' : 'dark'; mode.set(light ? 'light' : 'dark');
  try { localStorage.setItem('theme', want); } catch { /* storage is off */ }
  void native?.bars(light);
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', light ? '#f3f4f6' : '#0b0c0e');
}
export function startTheme() {
  apply(); watch(['settings'], apply);
  matchMedia('(prefers-color-scheme: light)').addEventListener('change', apply);
  new MutationObserver(apply).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
}
