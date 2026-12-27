import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Config } from './config.ts';
import type { Db } from './db.ts';
import type { Hub } from './hub.ts';
import type { Mailer } from './mail.ts';
import type { Pusher } from './push.ts';

export interface User { id: string; email: string; name: string; birthYear: number; createdAt: number; premiumUntil: number; recovery: boolean; session: string }

export interface Ctx {
  config: Config;
  db: Db;
  hub: Hub;
  mail: Mailer | null;
  push: Pusher;
  now: () => number;
}

declare module 'fastify' {
  interface FastifyRequest {
    /** Sent by the iPhone or Android app rather than a browser. */
    native: boolean;
    user: User | null;
  }
  interface FastifyContextConfig {
    /** Reachable without signing in. */
    public?: boolean;
    /** Called by another service, so it carries no browser origin. */
    external?: boolean;
  }
}

/** The signed-in person. Routes that are not marked public always have one. */
export const me = (req: FastifyRequest): User => req.user!;
export type Routes = (app: FastifyInstance, ctx: Ctx) => void | Promise<void>;

export const isPremium = (ctx: Ctx, u: { premiumUntil: number }): boolean => !ctx.config.billing || u.premiumUntil > ctx.now();
export const isMinor = (ctx: Ctx, u: { birthYear: number }): boolean => new Date(ctx.now()).getUTCFullYear() - u.birthYear <= 18;

/** Opens a server-sent event stream. */
export function stream(req: FastifyRequest, reply: FastifyReply): (data: unknown) => void {
  reply.hijack();
  const res = reply.raw;
  res.writeHead(200, { 'content-type': 'text/event-stream; charset=utf-8', 'cache-control': 'no-store, no-transform', 'x-accel-buffering': 'no', connection: 'keep-alive' });
  req.raw.socket.setNoDelay(true);
  return (data) => { if (!res.writableEnded) res.write(`data: ${JSON.stringify(data)}\n\n`); };
}
