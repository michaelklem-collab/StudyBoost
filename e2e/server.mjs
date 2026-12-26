// Starts the real server with a throwaway database, plus local stand-ins for Claude and Open Food Facts.
import { execFile, spawn } from 'node:child_process';
import { existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join } from 'node:path';
import { promisify } from 'node:util';
import { fakeStripe } from '../apps/server/test/stripe.ts';

const port = Number(process.env.PORT ?? 8099);
const outside = createServer((req, res) => {
  const parts = [];
  req.on('data', (c) => parts.push(c));
  req.on('end', () => {
    const json = (body, status = 200) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(body)); };
    if (req.url.startsWith('/api/v2/product/3017620422003')) return json({ status: 1, code: '3017620422003', product: { code: '3017620422003', product_name: 'Hazelnut spread', brands: 'Test Brand', serving_size: '15 g', serving_quantity: 15, nutriments: { 'energy-kcal_100g': 539, proteins_100g: 6.3, carbohydrates_100g: 57.5, fat_100g: 30.9 } } });
    if (!req.url.startsWith('/v1/messages')) return json({ status: 0 }, 404);
    const body = JSON.parse(Buffer.concat(parts).toString());
    if (!body.stream) return json({ id: 'msg', type: 'message', role: 'assistant', model: 'test', stop_reason: 'end_turn', stop_sequence: null, usage: { input_tokens: 1, output_tokens: 1 }, content: [{ type: 'text', text: JSON.stringify({ food: true, hidden: 'Oil on the chicken.', items: [{ name: 'Grilled chicken', search: 'chicken breast roasted', grams_low: 90, grams_likely: 130, grams_high: 180, confidence: 'high', note: '' }, { name: 'Rice', search: 'white rice cooked', grams_low: 110, grams_likely: 160, grams_high: 230, confidence: 'medium', note: 'Depth is hidden' }] }) }] });
    const last = body.messages.at(-1).content;
    const answered = Array.isArray(last) && last.some((b) => b.type === 'tool_result');
    const asks = JSON.stringify(last).includes('workout');
    res.writeHead(200, { 'content-type': 'text/event-stream' });
    const ev = (type, d) => res.write(`event: ${type}\ndata: ${JSON.stringify({ type, ...d })}\n\n`);
    ev('message_start', { message: { id: 'msg', type: 'message', role: 'assistant', model: 'test', content: [], stop_reason: null, stop_sequence: null, usage: { input_tokens: 1, output_tokens: 1 } } });
    if (asks && !answered) {
      ev('content_block_start', { index: 0, content_block: { type: 'tool_use', id: 'toolu_1', name: 'propose_workout', input: {} } });
      ev('content_block_delta', { index: 0, delta: { type: 'input_json_delta', partial_json: JSON.stringify({ name: 'Quick bodyweight', why: 'Short, and needs no kit.', kind: 'strength', exercises: [{ id: 'push-up', sets: 2, reps_low: 8, reps_high: 12, seconds: 0, rest_seconds: 60, superset: '' }, { id: 'bodyweight-squat', sets: 2, reps_low: 10, reps_high: 15, seconds: 0, rest_seconds: 60, superset: '' }] }) } });
    } else {
      ev('content_block_start', { index: 0, content_block: { type: 'text', text: '' } });
      for (const t of ['Two rounds ', 'is **plenty** ', 'today.']) ev('content_block_delta', { index: 0, delta: { type: 'text_delta', text: t } });
    }
    ev('content_block_stop', { index: 0 });
    ev('message_delta', { delta: { stop_reason: asks && !answered ? 'tool_use' : 'end_turn', stop_sequence: null }, usage: { output_tokens: 5 } });
    ev('message_stop', {});
    res.end();
  });
});
await new Promise((ok) => outside.listen(0, '127.0.0.1', ok));
const url = `http://127.0.0.1:${outside.address().port}`;
Object.assign(process.env, { PORT: String(port), HOST: '127.0.0.1', APP_URL: `http://localhost:${port}`, DATA_DIR: 'memory://', DATABASE_URL: '', LOG_LEVEL: 'warn', SCRYPT_LOG_N: '10', ANTHROPIC_API_KEY: 'stand-in', ANTHROPIC_BASE_URL: url, OFF_ENABLED: 'true', OFF_API: url, OFF_SEARCH: url, STRIPE_SECRET_KEY: '', SMTP_URL: '', USDA_API_KEY: '' });
// The iPhone and Android builds, served the way the phone serves them: from their own origin, one of them with no server at all.
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.wasm': 'application/wasm', '.woff2': 'font/woff2' };
const root = new URL('..', import.meta.url).pathname;
for (const [name, at, api] of [['online', port + 1, `http://localhost:${port}`], ['offline', port + 2, '']]) {
  const dir = join(root, 'node_modules/.cache', `native-${name}`);
  await promisify(execFile)(process.execPath, [join(root, 'node_modules/vite/bin/vite.js'), 'build', '--mode', 'native', '--outDir', dir, '--emptyOutDir', '--logLevel', 'error'], { cwd: join(root, 'apps/web'), env: { ...process.env, VITE_API_URL: api } });
  const web = createServer((req, res) => {
    const path = join(dir, new URL(req.url, 'http://x').pathname); const file = path.startsWith(dir) && existsSync(path) && statSync(path).isFile() ? path : join(dir, 'index.html');
    res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream' }).end(readFileSync(file));
  });
  await new Promise((ok) => web.listen(at, '127.0.0.1', ok));
}
// A second copy with payments switched on, against a stand-in for Stripe whose checkout page is one button.
const bank = fakeStripe({ origin: () => bankUrl });
const till = createServer((req, res) => { const parts = []; req.on('data', (c) => parts.push(c)); req.on('end', () => { if (!bank.handle({ method: req.method, url: req.url, body: Buffer.concat(parts).toString() }, res)) res.writeHead(404).end('{}'); }); });
await new Promise((ok) => till.listen(0, '127.0.0.1', ok));
const bankUrl = `http://127.0.0.1:${till.address().port}`;
const shop = spawn(process.execPath, [join(root, 'apps/server/dist/server.mjs')], { stdio: 'inherit', env: { ...process.env, PORT: String(port + 3), APP_URL: `http://localhost:${port + 3}`, STRIPE_SECRET_KEY: 'sk_test_x', STRIPE_API: bankUrl, PRICE_MONTHLY: '7.99', PRICE_YEARLY: '59.99' } });
process.on('exit', () => shop.kill());
process.env.NATIVE_ORIGINS = `http://localhost:${port + 1},http://localhost:${port + 2}`;
await import('../apps/server/dist/server.mjs');
