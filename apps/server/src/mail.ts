import type { Config } from './config.ts';

export interface Mail { to: string; subject: string; text: string }
export type Mailer = (m: Mail) => Promise<void>;

export async function mailer(config: Config): Promise<Mailer | null> {
  if (!config.mail) return null;
  const { createTransport } = await import('nodemailer');
  const transport = createTransport(config.SMTP_URL!);
  return async (m) => { await transport.sendMail({ from: config.MAIL_FROM, ...m }); };
}
