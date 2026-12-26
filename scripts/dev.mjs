/** Runs the API and the web app together, and stops both when either one stops. */
import { spawn } from 'node:child_process';

const jobs = [
  ['api', ['run', 'dev', '-w', '@tensile/server'], { PORT: process.env.PORT ?? '8080', ALLOWED_ORIGINS: 'http://localhost:5173,http://127.0.0.1:5173' }],
  ['web', ['run', 'dev', '-w', '@tensile/web'], {}],
].map(([name, args, env]) => {
  const p = spawn('npm', args, { env: { ...process.env, ...env }, stdio: ['inherit', 'pipe', 'pipe'], shell: process.platform === 'win32' });
  for (const s of [p.stdout, p.stderr]) s.on('data', (d) => process.stdout.write(String(d).replace(/^(?=.)/gm, `${name} | `)));
  return p;
});
const stop = (code) => { for (const j of jobs) j.kill('SIGTERM'); process.exitCode = code; };
for (const j of jobs) j.on('exit', (code) => stop(code ?? 0));
for (const s of ['SIGINT', 'SIGTERM']) process.on(s, () => stop(0));
