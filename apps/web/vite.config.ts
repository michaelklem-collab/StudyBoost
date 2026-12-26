import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import tailwind from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import { build as esbuild } from 'esbuild';
import { defineConfig, loadEnv, type Plugin } from 'vite';
import { BRAND } from '../../packages/core/src/brand.ts';

const here = fileURLToPath(new URL('.', import.meta.url));
const VERSION = (JSON.parse(readFileSync(join(here, 'package.json'), 'utf8')) as { version: string }).version;
const APP_VERSION = (JSON.parse(readFileSync(join(here, '../mobile/app.json'), 'utf8')) as { version: string }).version;

/** Puts the product name into the page and the web manifest, so it lives in one place. */
const brand = (page: boolean, native: boolean, api: string): Plugin => ({
  name: 'brand',
  transformIndexHtml: {
    order: 'pre',
    handler: (html) => html
      .replaceAll('%BASE%', page ? './' : '/').replaceAll('%TITLE%', page || native ? BRAND.name : `${BRAND.name} workout, food and recovery planner`).replaceAll('%NAME%', BRAND.name).replaceAll('%TAGLINE%', BRAND.tagline).replaceAll('%DESCRIPTION%', BRAND.description)
      .replace(/<!-- app -->([\s\S]*?)<!-- \/app -->/g, page || native ? '' : '$1').replace(/<!-- page -->([\s\S]*?)<!-- \/page -->/g, page ? '$1' : '')
      // The website gets its policy as a header. Inside the phone apps there is no server to send one.
      .replace(/<!-- native -->([\s\S]*?)<!-- \/native -->/g, native ? '$1' : '').replace('%CONNECT%', ["'self' capacitor://localhost data:", api].filter(Boolean).join(' ')),
  },
});

const files = (dir: string): string[] => readdirSync(dir, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? files(join(dir, e.name)) : [join(dir, e.name)]));

/** Writes the manifest and a service worker that knows exactly which files belong to this build. */
const offline = (): Plugin => {
  let out = '';
  return {
    name: 'offline',
    apply: 'build',
    configResolved(c) { out = join(c.root, c.build.outDir); },
    async closeBundle() {
      const icon = (size: number, purpose: string, file: string) => ({ src: file, sizes: `${size}x${size}`, type: 'image/png', purpose });
      writeFileSync(join(out, 'manifest.webmanifest'), JSON.stringify({
        id: '/', name: BRAND.name, short_name: BRAND.name, description: BRAND.description, start_url: '/', scope: '/', display: 'standalone', orientation: 'any', background_color: '#0b0c0e', theme_color: '#0b0c0e', categories: ['health', 'fitness', 'lifestyle'],
        icons: [icon(192, 'any', '/icons/icon-192.png'), icon(512, 'any', '/icons/icon-512.png'), icon(512, 'maskable', '/icons/maskable-512.png')],
        shortcuts: [{ name: 'Start a workout', url: '/train' }, { name: 'Log food', url: '/fuel/add' }, { name: 'Check in', url: '/recover' }],
      }));
      const all = files(out).filter((f) => !/\.map$|sw\.js$/.test(f)).map((f) => ({ url: `/${relative(out, f).replaceAll('\\', '/')}`, rev: createHash('sha256').update(readFileSync(f)).digest('hex').slice(0, 12) }));
      const list = all.map((f) => (f.url === '/index.html' ? { ...f, url: '/' } : f)).sort((a, b) => a.url.localeCompare(b.url));
      const id = createHash('sha256').update(JSON.stringify(list)).digest('hex').slice(0, 12);
      await esbuild({ entryPoints: [join(here, 'src/sw.ts')], outfile: join(out, 'sw.js'), bundle: true, minify: true, format: 'iife', target: 'es2022', define: { __FILES__: JSON.stringify(list), __BUILD__: JSON.stringify(id) } });
    },
  };
};

export default defineConfig(({ mode }) => {
  const page = mode === 'page';
  const native = mode === 'native';
  const env = loadEnv(mode, here, 'VITE_');
  const api = native ? (env.VITE_API_URL ?? '').replace(/\/+$/, '') : '';
  if (api && !api.startsWith('https://') && !/^http:\/\/(localhost|127\.0\.0\.1)(:|$)/.test(api)) throw new Error('VITE_API_URL has to start with https://. Phones block anything else.');
  return {
    root: here,
    base: page ? './' : '/',
    plugins: [brand(page, native, api), react(), tailwind(), ...(page || native ? [] : [offline()])],
    define: { __PAGE__: JSON.stringify(page), __NATIVE__: JSON.stringify(native), __API__: JSON.stringify(api), __VERSION__: JSON.stringify(native ? APP_VERSION : VERSION) },
    build: { outDir: page ? 'dist-page' : native ? 'dist-native' : 'dist', target: 'es2022', assetsInlineLimit: 2048, chunkSizeWarningLimit: 900, sourcemap: false, modulePreload: { polyfill: false },
      // The preview page is published as a handful of files, so it isn't split.
      ...(page ? { rolldownOptions: { output: { codeSplitting: false, entryFileNames: 'assets/app.js', assetFileNames: 'assets/[name][extname]' } } } : {}) },
    worker: { format: 'es' as const },
    server: { port: 5173, proxy: { '/api': { target: process.env.API_URL ?? 'http://localhost:8080' } } },
    preview: { port: 4173 },
  };
});
