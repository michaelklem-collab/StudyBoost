import { createHash } from 'node:crypto';
import { copyFileSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { brotliCompressSync, constants } from 'node:zlib';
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

/** The body tracker behind the camera counter. Its engine is served from here, and the part that reports usage to Google is taken out. */
const pose = (): Plugin => ({
  name: 'pose',
  config() { const from = join(dirname(createRequire(import.meta.url).resolve('@mediapipe/tasks-vision')), 'wasm'); for (const x of ['js', 'wasm']) copyFileSync(join(from, `vision_wasm_internal.${x}`), join(here, 'public/pose', `vision.${x}`)); },
  transform(code, id) {
    if (!/@mediapipe[\\/]tasks-vision[\\/]vision_bundle/.test(id)) return null;
    const out = code.replace('flush(t,e){if(this.error)', 'flush(t,e){this.j=[];t?.();return;if(this.error)').replace('https://odml.pa.googleapis.com/v1/log', '');
    if (out === code || !out.includes('flush(t,e){this.j=[];') || /https:\/\/[^"]*googleapis\.com|sendBeacon/.test(out)) throw new Error('The body tracker changed. Check that it reports nothing before updating it.');
    return { code: out, map: null };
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
      // Squeezed once here rather than by the server each time someone asks for them.
      for (const f of files(out)) if (/\.(wasm|task|bin|js)$/.test(f) && statSync(f).size > 200_000) writeFileSync(`${f}.br`, brotliCompressSync(readFileSync(f), { params: { [constants.BROTLI_PARAM_QUALITY]: 9, [constants.BROTLI_PARAM_SIZE_HINT]: statSync(f).size } }));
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
    plugins: [brand(page, native, api), pose(), react(), tailwind(), ...(page || native ? [] : [offline()])],
    define: { __PAGE__: JSON.stringify(page), __NATIVE__: JSON.stringify(native), __API__: JSON.stringify(api), __VERSION__: JSON.stringify(native ? APP_VERSION : VERSION) },
    build: { outDir: page ? 'dist-page' : native ? 'dist-native' : 'dist', target: 'es2022', assetsInlineLimit: 2048, chunkSizeWarningLimit: 900, sourcemap: false, modulePreload: { polyfill: false },
      // The preview page is published as a handful of files, so it isn't split.
      ...(page ? { rolldownOptions: { output: { codeSplitting: false, entryFileNames: 'assets/app.js', assetFileNames: 'assets/[name][extname]' } } } : {}) },
    optimizeDeps: { exclude: ['@mediapipe/tasks-vision'] },
    worker: { format: 'es' as const },
    server: { port: 5173, proxy: { '/api': { target: process.env.API_URL ?? 'http://localhost:8080' } } },
    preview: { port: 4173 },
  };
});
