import { createRoot } from 'react-dom/client';
import './styles.css';
import { loadData } from './lib/backup.ts';
import { native, startNative } from './lib/native.ts';
import { boot } from './lib/session.ts';
import { resume } from './lib/live.ts';
import { recover } from './lib/gps.ts';
import { findPageAi } from './lib/ai.ts';
import { startNotices } from './lib/notify.ts';
import { startTheme } from './lib/theme.ts';
import { startSocial } from './lib/social.ts';
import { App } from './app.tsx';

// A new version was deployed while this page was open, and its old files are gone.
if (!__NATIVE__) addEventListener('vite:preloadError', (e) => { const t = Number(sessionStorage.getItem('reloaded') ?? 0); if (Date.now() - t > 20_000) { e.preventDefault(); sessionStorage.setItem('reloaded', String(Date.now())); location.reload(); } });

await startNative();
await loadData();
startTheme();
await Promise.all([resume(), recover()]);
createRoot(document.getElementById('root')!).render(<App />);
void boot();
void findPageAi();
void startNotices();
startSocial();
void native?.ready();
