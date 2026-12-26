// Writes the privacy policy, terms, data-deletion and support pages as plain files to host anywhere, such as GitHub Pages.
// An app with its own server doesn't need this: the server has the same pages at /privacy, /terms, /delete-account and /support.
import { mkdirSync, writeFileSync } from 'node:fs';
import { loadEnv } from 'vite';
import { BRAND, LEGAL_PAGES, legalHtml, legalPage } from '../packages/core/src/index.ts';

const out = new URL('../dist-legal/', import.meta.url);
const web = new URL('../apps/web', import.meta.url).pathname;
const server = Boolean((process.env.VITE_API_URL ?? loadEnv('native', web, 'VITE_').VITE_API_URL ?? '').trim());
if (!BRAND.publisher || !BRAND.contact) console.warn('Set publisher and contact in packages/core/src/brand.ts before putting these pages online.');
mkdirSync(out, { recursive: true });
for (const id of LEGAL_PAGES) writeFileSync(new URL(`${id}.html`, out), legalHtml(legalPage(id, { server }), (to) => `${to}.html`));
writeFileSync(new URL('index.html', out), legalHtml(legalPage('support', { server }), (to) => `${to}.html`));
console.log(`Wrote ${LEGAL_PAGES.length + 1} pages to dist-legal, for an app ${server ? 'with' : 'without'} a server.`);
