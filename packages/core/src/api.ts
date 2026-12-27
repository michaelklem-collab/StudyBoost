import { z } from 'zod';
import { toolEnvSchema } from './ai/tools.ts';
import { foodPhotoSchema, labelSchema } from './ai/schemas.ts';
import { foodSchema, targetSchema } from './model/records.ts';

/** Request and response shapes shared by the app and the server. */
export const emailSchema = z.string().trim().toLowerCase().max(200).pipe(z.email('Enter a valid email address.'));
export const passwordSchema = z.string().min(10, 'Use at least 10 characters.').max(200, 'Use at most 200 characters.');
export const registerSchema = z.object({ email: emailSchema, password: passwordSchema, name: z.string().trim().min(1, 'Enter a name.').max(60), birthYear: z.number().int().min(1900).max(2100) });
export const loginSchema = z.object({ email: emailSchema, password: z.string().min(1).max(200) });
export const forgotSchema = z.object({ email: emailSchema });
export const resetSchema = z.object({ token: z.string().min(20).max(200), password: passwordSchema });
export const changePasswordSchema = z.object({ current: z.string().min(1).max(200), next: passwordSchema });
export const confirmSchema = z.object({ password: z.string().min(1).max(200) });
/** The code shown when an account is made. It is the way back in without a password, and works once. */
export const recoverSchema = z.object({ email: emailSchema, code: z.string().max(60).transform((c) => c.toUpperCase().replace(/[^A-Z0-9]/g, '')).pipe(z.string().length(16, 'A recovery code has 16 letters and numbers.')), password: passwordSchema });
export const detailsSchema = z.object({ email: emailSchema, name: z.string().trim().min(1, 'Enter a name.').max(60), password: z.string().min(1).max(200) });

export interface Me { id: string; email: string; name: string; premium: boolean; createdAt: number; /** Whether a recovery code has been made. */ recovery: boolean }
export interface Features {
  /** What this server has been set up to do. The app hides or labels anything that is off. */
  ai: boolean; push: string | null; billing: boolean; email: boolean; usda: boolean; offs: boolean;
}
/** A paid plan as Stripe has it. Amounts are in the currency's smallest unit. */
export interface Plan { id: 'monthly' | 'yearly'; amount: number; currency: string; interval: string }
/** What a visitor sees before signing up. */
export interface Shop { enabled: boolean; plans: Plan[]; /** AI requests a day, free and paid. */ ai: { free: number; premium: number } | null }
export interface Billing { enabled: boolean; premium: boolean; plans: Plan[]; /** When the paid time runs out or renews. */ renews: number | null; ends: boolean; manage: boolean }
export interface Config { features: Features; minAge: number; version: string }
export interface SessionInfo { id: string; device: string; createdAt: number; lastSeen: number; current: boolean }
export interface ApiError { error: string; message: string; fields?: Record<string, string> }

export const VISIBILITY = ['private', 'friends', 'group'] as const;
export const socialProfileSchema = z.object({
  handle: z.string().trim().toLowerCase().regex(/^[a-z0-9_]{3,20}$/, 'Use 3 to 20 letters, numbers or underscores.'), name: z.string().trim().min(1).max(40), bio: z.string().trim().max(160).default(''),
  /** Off by default. When on, people can find this handle by searching for it exactly. */
  findable: z.boolean().default(false), shareWorkouts: z.boolean().default(false), shareAchievements: z.boolean().default(false), requests: z.enum(['anyone', 'nobody']).default('anyone'),
});
export type SocialProfile = z.infer<typeof socialProfileSchema>;

const sharedWorkout = z.object({ type: z.literal('workout'), name: z.string().max(100), minutes: z.number().min(0).max(1000), sets: z.number().min(0).max(1000), exercises: z.array(z.object({ ex: z.string().max(80), name: z.string().max(80), target: targetSchema })).max(40) });
const sharedActivity = z.object({ type: z.literal('activity'), kind: z.string().max(20), name: z.string().max(100), minutes: z.number().min(0).max(10_000), m: z.number().min(0).max(2_000_000).optional() });
const sharedBadge = z.object({ type: z.literal('badge'), badge: z.string().max(40) });
const sharedTemplate = z.object({ type: z.literal('template'), name: z.string().max(100), slots: z.array(z.object({ ex: z.string().max(80), name: z.string().max(80), target: targetSchema, group: z.string().max(8).optional() })).max(40) });
export const postBodySchema = z.discriminatedUnion('type', [z.object({ type: z.literal('note') }), sharedWorkout, sharedActivity, sharedBadge, sharedTemplate]);
export type PostBody = z.infer<typeof postBodySchema>;
export const postSchema = z.object({ text: z.string().trim().max(500).default(''), body: postBodySchema, groupId: z.string().max(60).optional() }).refine((p) => p.text || p.body.type !== 'note', { message: 'Write something first.', path: ['text'] });
export const commentSchema = z.object({ text: z.string().trim().min(1).max(300) });
export const groupSchema = z.object({ name: z.string().trim().min(2).max(50), about: z.string().trim().max(200).default('') });
export const CHALLENGE_KINDS = { sessions: 'sessions', 'active-minutes': 'active minutes', 'calm-minutes': 'minutes of stretching or breathing', 'good-nights': 'full nights of sleep', 'produce-days': 'days with five fruit and veg' } as const;
export type ChallengeKind = keyof typeof CHALLENGE_KINDS;
/** Group challenges add everyone's effort together. There is no ranking. */
export const challengeSchema = z.object({ kind: z.enum(Object.keys(CHALLENGE_KINDS) as [ChallengeKind, ...ChallengeKind[]]), target: z.number().int().min(1).max(100_000), days: z.number().int().min(3).max(31) });
export const contributionSchema = z.object({ day: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), value: z.number().min(0).max(1440) });
/** The most one person can add in a day, so nobody is pushed to overdo it. */
export const DAILY_CAP: Record<ChallengeKind, number> = { sessions: 2, 'active-minutes': 90, 'calm-minutes': 40, 'good-nights': 1, 'produce-days': 1 };
export const reportSchema = z.object({ kind: z.enum(['post', 'comment', 'person']), id: z.string().max(80), reason: z.enum(['unkind', 'body-comments', 'harmful-advice', 'spam', 'other']), note: z.string().trim().max(500).default('') });

const weekday = z.number().int().min(0).max(6);
/** What training partners see of each other: which days are planned and done this week, and nothing else. */
export const partnerWeekSchema = z.object({ week: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), planned: z.array(weekday).max(7), done: z.array(weekday).max(7) });
export type PartnerWeek = z.infer<typeof partnerWeekSchema>;
/** Community posts stay on training, habits and encouragement. */
export const BODY_TALK = /\b(lost|lose|losing|dropped|down|gained)\s+\d+([.,]\d+)?\s?(kg|kilos?|lbs?|pounds?|stone)\b|\bgoal weight\b|\bbody ?fat\b|\bskinny\b|\bfatt(y|ies|er)\b|\bfat ?(ass|so)\b|\bthigh gap\b|\bbikini body\b|\bcalorie deficit\b/i;
export const BODY_TALK_NOTE = 'Community posts stay on training, habits and encouragement. Please leave out body weight and shape.';

export interface Person { id: string; handle: string; name: string }
export interface FriendView extends Person {
  bio: string; since?: number; state: 'friend' | 'incoming' | 'outgoing' | 'none' | 'blocked';
  /** Training partners: whether each side has said yes, and their week once both have. */
  partner?: { mine: boolean; theirs: boolean; week?: PartnerWeek };
}
/** What someone sees on another person's page. */
export interface PersonView { person: FriendView; joined: number; groups: { id: string; name: string }[] }
export interface SocialMe { profile: (SocialProfile & { invite: string }) | null; requests: number; unseen: number; minor: boolean }
export interface InboxItem { kind: 'kudos' | 'comment' | 'friend'; who: Person; at: number; postId?: string; text?: string; seen: boolean }
export interface PostView { id: string; author: Person; text: string; body: PostBody; at: number; kudos: number; mine: boolean; given: boolean; comments: number; group?: { id: string; name: string } }
export interface CommentView { id: string; author: Person; text: string; at: number; mine: boolean }
export interface ChallengeView { id: string; kind: ChallengeKind; target: number; total: number; people: number; start: string; end: string; mine: number }
export interface GroupView { id: string; name: string; about: string; members: number; role: 'owner' | 'member' | null; code?: string; challenge?: ChallengeView }

export const chatRequestSchema = z.object({
  messages: z.array(z.object({ role: z.enum(['user', 'coach']), text: z.string().max(12_000) })).min(1).max(40), context: z.string().max(10_000).default(''), env: toolEnvSchema,
  task: z.enum(['chat', 'report', 'explain']).default('chat'),
});
export type ChatRequest = z.infer<typeof chatRequestSchema>;
/** Server-sent events while the coach is answering. */
export type ChatEvent = { type: 'text'; text: string } | { type: 'tool'; name: string } | { type: 'card'; card: unknown } | { type: 'done'; truncated?: boolean } | { type: 'error'; code: string; message: string };
const image = z.object({ media: z.enum(['image/jpeg', 'image/png', 'image/webp']), data: z.string().min(100).max(7_000_000).regex(/^[A-Za-z0-9+/=]+$/) });
export const photoRequestSchema = z.object({ image, hint: z.string().trim().max(200).default('') });
export const labelRequestSchema = z.object({ image });
export { foodPhotoSchema, labelSchema };
export const foodsResponseSchema = z.object({ foods: z.array(foodSchema.extend({ id: z.string() })), source: z.string() });

export const pushSchema = z.object({ endpoint: z.url().max(1000), keys: z.object({ p256dh: z.string().max(300), auth: z.string().max(100) }), zone: z.string().max(60) });
/** One scheduled reminder the server should send at a local time. */
export const reminderSchema = z.object({ id: z.string().max(80), kind: z.string().max(20), title: z.string().max(80), body: z.string().max(200), at: z.number().int(), url: z.string().max(200).regex(/^\/[\w\-/?=&]*$/).default('/') });
export const remindersSchema = z.object({ reminders: z.array(reminderSchema).max(200) });
export type Reminder = z.infer<typeof reminderSchema>;
