// Says what is still missing before the apps can go to the stores. Exits with an error if anything is.
import { existsSync, readFileSync } from 'node:fs';
import { loadEnv } from 'vite';
import { BRAND } from '../packages/core/src/brand.ts';

const at = (p) => new URL(`../${p}`, import.meta.url);
const app = JSON.parse(readFileSync(at('apps/mobile/app.json'), 'utf8'));
const api = (process.env.VITE_API_URL ?? loadEnv('native', at('apps/web').pathname, 'VITE_').VITE_API_URL ?? '').trim();
const built = at('apps/web/dist-native/index.html'); const inside = at('apps/mobile/android/app/src/main/assets/public/index.html');
const stop = []; const know = [];
if (!BRAND.publisher) stop.push('Set publisher in packages/core/src/brand.ts to the person or company the apps are released by. The privacy policy names them.');
if (!BRAND.contact) stop.push('Set contact in packages/core/src/brand.ts to a support address people can write to. It is public.');
if (app.id === 'app.tensile.fitness') stop.push('Choose your own id in apps/mobile/app.json, such as com.yourname.app, or confirm this one by adding "confirmed": true there. It can never change after the first upload.');
if (app.confirmed && stop.at(-1)?.startsWith('Choose your own id')) stop.pop();
if (!existsSync(built) || !existsSync(inside)) stop.push('Run npm run app:sync first.');
else if (readFileSync(built, 'utf8') !== readFileSync(inside, 'utf8')) stop.push('The app projects hold an older build. Run npm run app:sync.');
if (api.startsWith('http:')) stop.push('VITE_API_URL points at a server without https.');
if (api) { know.push(`With a server: ${api}. Accounts, sync, community and AI are in the app. Apple and Google will need a demo account to review it.`); know.push('Someone has to read community reports within 24 hours. Set MODERATION_EMAIL on the server.'); }
else know.push('Without a server: everything stays on the phone. No accounts, sync, community or Claude.');
console.log(`${BRAND.name} ${app.version} (${process.env.BUILD_NUMBER || app.build}), ${app.id}\n`);
for (const k of know) console.log(`  ${k}`);
if (stop.length) { console.log(`\nBefore you upload:`); for (const s of stop) console.log(`  - ${s}`); process.exit(1); }
console.log('\nNothing is missing here. docs/release.md has the steps in the store consoles.');
