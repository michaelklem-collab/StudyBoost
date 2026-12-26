import { dayRange, startOfWeek, weekdayIndex, type ChallengeKind, type GroupView, type PostBody, type SocialMe } from '@tensile/core';
import { DAILY_CAP } from '@tensile/core/api.ts';
import { get, post, putTo } from './api.ts';
import { weekPlan } from './plan.ts';
import { session, socialPing } from './session.ts';
import { signal } from './signal.ts';
import { hasSample, settings, watch } from './store.ts';
import { data, today } from './use.ts';
import { SERVER } from './where.ts';

export const social = signal<SocialMe | null>(null);
export const loadSocial = async () => { if (!session.get().me) { social.set(null); return null; } const s = await get<SocialMe>('/social/me'); social.set(s); return s; };
/** What one person adds to a group challenge on a day, counted from their own logs and capped. */
export function contribution(kind: ChallengeKind, day: string): number {
  const d = data(); const n = {
    sessions: () => d.workouts.filter((w) => w.day === day && w.endedAt).length + d.activities.filter((a) => a.day === day && a.sec >= 600).length,
    'active-minutes': () => d.workouts.filter((w) => w.day === day && w.endedAt).reduce((m, w) => m + Math.min(180, (w.endedAt! - w.startedAt) / 60_000), 0) + d.activities.filter((a) => a.day === day).reduce((m, a) => m + (a.movingSec ?? a.sec) / 60, 0),
    'calm-minutes': () => d.wellness.filter((w) => w.day === day).reduce((m, w) => m + w.sec / 60, 0),
    'good-nights': () => ((d.sleep.find((s) => s.day === day)?.minutes ?? 0) >= 420 ? 1 : 0),
    'produce-days': () => (d.foodLogs.filter((l) => l.day === day).reduce((g, l) => g + (l.produce ?? 0), 0) >= 400 ? 1 : 0),
  }[kind](); return Math.min(DAILY_CAP[kind], Math.round(n));
}
let sentWeek = ''; const sentDays = new Map<string, string>();
/** Keeps partners' view of the week and any group challenge up to date. Only counts leave the device, never details. */
export async function shareProgress() {
  if (!social.get()?.profile || hasSample()) return;
  const first = settings().firstDay; const wk = weekPlan(today(), first);
  const week = { week: startOfWeek(today(), first), planned: wk.filter((d) => d.items.length).map((d) => weekdayIndex(d.day)), done: wk.filter((d) => d.items.some((i) => i.done) || d.other.length || d.activities.length).map((d) => weekdayIndex(d.day)) };
  if (JSON.stringify(week) !== sentWeek) { await putTo('/social/week', week); sentWeek = JSON.stringify(week); }
  const { groups } = await get<{ groups: GroupView[] }>('/social/groups');
  for (const { challenge: c } of groups) { if (!c || c.start > today()) continue; const end = c.end < today() ? c.end : today(); const days = dayRange(c.start, end).slice(-31).map((day) => ({ day, value: contribution(c.kind, day) })); const key = JSON.stringify(days); if (sentDays.get(c.id) === key) continue; await putTo(`/social/challenges/${c.id}/mine`, { days }); sentDays.set(c.id, key); }
}
/** Posts on someone's behalf only when they switched that on in their community profile. */
export async function autoShare(body: PostBody) {
  const p = social.get()?.profile; if (!p || hasSample() || !(body.type === 'badge' ? p.shareAchievements : p.shareWorkouts)) return false;
  await post('/social/posts', { text: '', body }).catch(() => undefined); return true;
}
export function startSocial() {
  if (!SERVER) return; let t: ReturnType<typeof setTimeout>; let who = ''; const later = () => { clearTimeout(t); t = setTimeout(() => { shareProgress().catch(() => undefined); }, 6000); };
  const check = () => { const id = session.get().me?.id ?? ''; if (id === who) return; who = id; sentWeek = ''; sentDays.clear(); if (id) loadSocial().then(later).catch(() => undefined); else social.set(null); };
  check(); session.on(check); socialPing.on(() => { loadSocial().catch(() => undefined); }); watch(['workouts', 'activities', 'wellness', 'sleep', 'foodLogs', 'programs'], later);
}
