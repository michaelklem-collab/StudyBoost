import type { ServerResponse } from 'node:http';
import type { Db } from './db.ts';

export type HubEvent = 'sync' | 'social';
interface Line { res: ServerResponse; session: string }

/** Open event streams, by person. Events cross between servers through the database. */
export class Hub {
  private lines = new Map<string, Set<Line>>();
  private beat: NodeJS.Timeout;

  constructor(private db: Db) {
    this.beat = setInterval(() => { for (const set of this.lines.values()) for (const l of set) l.res.write(': still here\n\n'); }, 25_000);
    this.beat.unref();
  }

  async start(): Promise<void> {
    await this.db.listen((payload) => {
      const [event, user, data] = payload.split(' ');
      if (!user) return;
      if (event === 'close') { for (const l of this.lines.get(user) ?? []) if (!data || l.session === data) l.res.end(); return; }
      for (const l of this.lines.get(user) ?? []) l.res.write(`event: ${event}\ndata: ${data ?? ''}\n\n`);
    });
  }

  add(user: string, line: Line): void {
    const set = this.lines.get(user) ?? new Set<Line>();
    // A person rarely has more than a few devices open. Drop the oldest instead of growing without limit.
    if (set.size >= 12) { const [first] = set; first?.res.end(); if (first) set.delete(first); }
    set.add(line);
    this.lines.set(user, set);
    line.res.on('close', () => { set.delete(line); if (!set.size && this.lines.get(user) === set) this.lines.delete(user); });
  }

  send(event: HubEvent, user: string, data = ''): Promise<void> { return this.db.notify(`${event} ${user} ${data}`); }
  /** Ends the streams of one session, or of every session. */
  cut(user: string, session = ''): Promise<void> { return this.db.notify(`close ${user} ${session}`); }
  open(user: string): number { return this.lines.get(user)?.size ?? 0; }

  stop(): void {
    clearInterval(this.beat);
    for (const set of this.lines.values()) for (const l of set) l.res.end();
    this.lines.clear();
  }
}
