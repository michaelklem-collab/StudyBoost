import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import tailwind from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import { build as esbuild } from 'esbuild';
import { defineConfig, type Plugin } from 'vite';
import { BRAND } from '../../packages/core/src/brand.ts';

const here = fileURLToPath(new URL('.', import.meta.url));
const VERSION = (JSON.parse(readFileSync(join(here, 'package.json'), 'utf8')) as { version: string }).version;

/** Puts the product name into the page and the web manifest, so it lives in one place. */
const brand = (page: boolean): Plugin => ({
  name: 'brand',
  transformIndexHtml: {
    order: 'pre',
    handler: (html) => html
      .replaceAll('%BASE%', page ? './' : '/').replaceAll('%NAME%', BRAND.name).replaceAll('%TAGLINE%', BRAND.tagline).replaceAll('%DESCRIPTION%', BRAND.description)
      .replace(/<!-- app -->([\s\S]*?)<!-- \/app -->/g, page ? '' : '$1').replace(/<!-- page -->([\s\S]*?)<!-- \/page -->/g, page ? '$1' : ''),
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
  return {
    root: here,
    base: page ? './' : '/',
    plugins: [brand(page), react(), tailwind(), ...(page ? [] : [offline()])],
    define: { __PAGE__: JSON.stringify(page), __VERSION__: JSON.stringify(VERSION) },
    build: { outDir: page ? 'dist-page' : 'dist', target: 'es2022', assetsInlineLimit: 2048, chunkSizeWarningLimit: 900, sourcemap: false, modulePreload: { polyfill: false },
      // The preview page is published as a handful of files, so it isn't split.
      ...(page ? { rolldownOptions: { output: { codeSplitting: false, entryFileNames: 'assets/app.js', assetFileNames: 'assets/[name][extname]' } } } : {}) },
    worker: { format: 'es' as const },
    server: { port: 5173, proxy: { '/api': { target: process.env.API_URL ?? 'http://localhost:8080' } } },
    preview: { port: 4173 },
  };
});
