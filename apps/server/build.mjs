import { rm } from 'node:fs/promises';
import { build } from 'esbuild';

await rm('dist', { recursive: true, force: true });
// Our own code becomes one file. Packages stay in node_modules, because several load files of their own at run time.
await build({
  entryPoints: ['src/main.ts'], outfile: 'dist/server.mjs', bundle: true, platform: 'node', format: 'esm', target: 'node22', sourcemap: true, logLevel: 'info',
  plugins: [{ name: 'keep-packages', setup(b) { b.onResolve({ filter: /^[^./]/ }, (a) => (a.path.startsWith('@tensile/') || a.kind === 'entry-point' ? undefined : { path: a.path, external: true })); } }],
});
