import type { Goal } from '../model/enums.ts';
import type { GoalRecord, Profile, Stored } from '../model/records.ts';
import { addDays, dayRange, daysBetween, startOfWeek, type Day } from '../model/dates.ts';
import { newId } from '../model/ids.ts';
import type { Data } from './data.ts';
import { habitStats, HABIT_IDEAS } from './habits.ts';
import { liftTrend } from './stats.ts';

export interface GoalPlan { summary: string; training: string[]; recovery: string[]; nutrition: string[]; sleep: string[]; habits: string[]; milestones: string[]; weeks: number }

/** The non-training half of a plan. The programme itself comes from the programme generator. */
export function goalPlan(goal: Goal, p: Pick<Profile, 'experience' | 'days' | 'minutes' | 'sleepMinutes'>, under18 = false): GoalPlan {
  const n = Math.max(1, p.days.length);
  const beginner = p.experience === 'beginner';
  const h = `${Math.floor(p.sleepMinutes / 60)}${p.sleepMinutes % 60 ? ` h ${p.sleepMinutes % 60} min` : ' hours'}`;
  const common = {
    recovery: [n >= 5 ? 'Keep at least one full rest day a week. Your plan has one built in.' : 'Rest days are part of the plan. A walk or some stretching is welcome, not required.', 'Give a muscle about two days before you train it hard again.'],
    sleep: [`Aim for ${h}. Same wake-up time every day helps more than anything else.`, 'After a short night, train lighter instead of skipping or pushing through.'],
  };
  const plans: Record<Goal, Omit<GoalPlan, 'recovery' | 'sleep' | 'weeks'> & Partial<GoalPlan>> = {
    muscle: {
      summary: 'Steady volume, a little more over time, and enough food to build with.',
      training: ['Work each main muscle about twice a week.', 'Finish most sets with one to three good reps left.', 'Add a rep first, then weight.'],
      nutrition: ['Eat enough. You cannot build out of nothing, so skip any idea of cutting while you grow.', 'Have 25–40 g of protein at three or four meals.', 'Eat some carbs around training. They fuel the sets that matter.'],
      habits: ['Protein with meals', 'Train or move', 'Sleep well'], milestones: ['Finish your first full week', 'Add weight or reps to five exercises', 'Complete four weeks', 'Beat a personal record on a main lift', 'Finish the whole block'],
    },
    strength: {
      summary: 'Practise the big lifts often, rest long, and let the weight come to you.',
      training: ['Start each session with the lift you care most about.', 'Rest two to three minutes between heavy sets.', under18 ? 'Keep every set clean and stop before your limit.' : 'Stay a rep or two away from failure on heavy sets.'],
      nutrition: ['Eat a proper meal two to three hours before heavy sessions.', 'Spread protein across the day.', 'Drink regularly. Strength drops when you are dehydrated.'],
      habits: ['Train or move', 'Protein with meals', 'Sleep well'], milestones: ['Settle on your working weights', 'Complete four weeks', 'Add 5% to one main lift', 'Finish your first lighter week', 'Add 10% to one main lift'],
    },
    endurance: {
      summary: 'Mostly easy, a little hard, and slightly further over time.',
      training: ['Keep about four in five sessions easy enough to talk.', 'Lengthen your longest session by no more than about 10% a week.', 'Two short strength sessions keep your joints happy.'],
      nutrition: ['Carbs are your main fuel. Have some with every meal.', 'For sessions over an hour, bring water and something with carbs.', 'Eat within a couple of hours of finishing.'],
      habits: ['Train or move', 'Drink enough water', 'Stretch for five minutes'], milestones: ['Three sessions in a week', 'Thirty minutes without stopping', 'Complete four weeks', 'Your longest distance yet', 'Finish the whole block'],
    },
    mobility: {
      summary: 'Short and frequent beats long and rare. Strengthen the range you gain.',
      training: ['Ten minutes on most days does more than an hour once a week.', 'Ease into stretches and breathe. Strong pulling is fine, pain is not.', 'Lift through your full range to keep what you gain.'],
      nutrition: ['No special diet needed. Eat regularly and get enough protein for your tissues.', 'Drink through the day.'],
      habits: ['Stretch for five minutes', 'Take movement breaks', 'Sleep well'], milestones: ['Five routines finished', 'A deep squat hold for 60 seconds', 'Complete four weeks', 'Ten routines finished', 'A stretch that used to be hard feels easy'],
    },
    active: {
      summary: 'Make moving normal. Small, regular and enjoyable wins.',
      training: [beginner ? 'Begin with sessions you could do again tomorrow.' : 'Keep the bar for “counts” low. Twenty minutes counts.', 'Mix strength, easy cardio and stretching.', 'Pick things you like. That is what lasts.'],
      nutrition: ['Eat regular meals, with something colourful on each plate.', 'Keep easy, filling food in the house for busy days.'],
      habits: ['Train or move', 'Walk after a meal', 'Drink enough water'], milestones: ['Your first three sessions', 'Two full weeks', 'Try a new activity', 'Active four weeks in a row', 'Eight weeks in'],
    },
    performance: {
      summary: 'Fast work fresh, strong work second, conditioning on its own day.',
      training: ['Do jumps, throws and sprints first, with full rest.', 'Keep heavy leg days away from match days.', 'Ease off in the two days before you compete.'],
      nutrition: ['Eat carbs the evening before and the morning of big days.', 'Refuel with carbs and protein soon after hard sessions.', 'Practise what you will eat on competition day.'],
      habits: ['Sleep well', 'Drink enough water', 'Stretch for five minutes'], milestones: ['Complete your first power session', 'Four weeks of training alongside your sport', 'A new best on a main lift', 'Finish your first lighter week', 'Finish the whole block'],
    },
    eating: {
      summary: 'Add good things before taking anything away. No banned foods.',
      training: ['Train moderately. It steadies appetite and energy.', 'Leave time to eat after sessions.'],
      nutrition: ['Eat regular meals so you never arrive starving.', 'Build a plate: protein, a grain or potato, two colours of veg, some healthy fat.', 'Plan three dinners a week and let the rest be flexible.'],
      habits: ['Five fruit and veg', 'Protein with meals', 'Drink enough water'], milestones: ['Plan your first week of meals', 'Cook three new recipes', 'Five fruit and veg on four days', 'Try ten new foods', 'Four weeks of planned dinners'],
    },
    recovery: {
      summary: 'Protect sleep, spread out hard days, and wind down on purpose.',
      training: ['Finish hard training at least two to three hours before bed.', 'Choose morning or daytime light and movement when you can.'],
      nutrition: ['Have your last coffee at least eight hours before bed.', 'A light snack before bed is fine if you are hungry.'],
      recovery: ['Do one breathing or stretching session on most evenings.', 'Check in each morning so hard days land when you are ready for them.'],
      habits: ['Phone away before bed', 'Sleep well', 'Morning check-in'], milestones: ['Log sleep for a week', 'Five nights at your goal', 'Ten breathing sessions', 'Four weeks of regular wake-up times', 'Average your sleep goal for a month'],
    },
  };
  return { ...common, weeks: 8, ...plans[goal] };
}

export const planHabits = (goal: Goal, plan: GoalPlan) => HABIT_IDEAS.filter((h) => plan.habits.includes(h.name));

export function newGoal(goal: Goal, measure: GoalRecord['measure'], title: string, plan: GoalPlan, today: Day, o: { weeks?: number; why?: string } = {}): GoalRecord {
  return { goal, title, ...(o.why ? { why: o.why.slice(0, 400) } : {}), startDay: today, targetDay: addDays(today, (o.weeks ?? plan.weeks) * 7), status: 'active', measure, milestones: plan.milestones.map((t) => ({ id: newId(), title: t })) };
}

/** The most reps, or the longest hold, in one set since a day. */
export const bestSet = (d: Pick<Data, 'workouts'>, ex: string, unit: 'reps' | 'sec', from: Day = ''): number => Math.max(0, ...d.workouts.filter((w) => w.endedAt && w.day >= from && w.source !== 'follow').flatMap((w) => w.exercises.filter((x) => x.ex === ex).flatMap((x) => x.sets.filter((s) => s.done && s.kind !== 'warmup').map((s) => s[unit] ?? 0))));

export interface GoalIdea { id: string; goal: Goal; title: string; note: string; measure: GoalRecord['measure']; weeks: number }
/** A few goals that can be measured from what gets logged, sized to where someone starts. None are about body weight or looks. */
export function goalIdeas(p: Pick<Profile, 'goals' | 'days' | 'experience' | 'sleepMinutes' | 'able' | 'careful' | 'avoid'>, units: 'metric' | 'imperial' = 'metric'): GoalIdea[] {
  const main = p.goals[0] ?? 'active'; const n = Math.max(1, p.days.length); const out: GoalIdea[] = []; const has = (...g: Goal[]) => p.goals.some((x) => g.includes(x));
  const { push, squat, steady } = p.able; const weeks = p.experience === 'beginner' ? 8 : 12;
  out.push({ id: 'sessions', goal: main, title: `Train ${n === 1 ? 'once' : n === 2 ? 'twice' : `${n} times`} a week for ${weeks} weeks`, note: 'Turning up is what makes everything else work', measure: { type: 'sessions', perWeek: n, weeks }, weeks });
  if (!p.careful && !p.avoid.some((j) => ['shoulder', 'wrist', 'elbow'].includes(j)) && (has('muscle', 'strength', 'performance', 'active') || push !== undefined)) {
    const from = Math.round(push ?? 0); const to = from < 1 ? 5 : from < 8 ? from + 7 : from < 20 ? from + 10 : from + 15;
    out.push({ id: 'push', goal: has('strength') ? 'strength' : has('muscle') ? 'muscle' : main, title: from < 1 ? 'Do five full push-ups' : `Do ${to} push-ups in a row`, note: from < 1 ? 'Your plan builds up to them from an easier version' : `You said about ${from} today`, measure: { type: 'best', ex: 'push-up', unit: 'reps', from, to }, weeks: from < 1 ? 12 : 8 });
  }
  if (has('endurance', 'active', 'performance') || (steady ?? 99) < 30) {
    const jog = has('endurance', 'performance') && !p.careful && !p.avoid.some((j) => ['knee', 'ankle', 'hip'].includes(j)); const m = units === 'metric' ? (jog && (steady ?? 0) >= 30 ? 10_000 : 5000) : jog && (steady ?? 0) >= 30 ? 9656 : 4828; const label = units === 'metric' ? `${m / 1000} km` : m > 5000 ? '6 miles' : '3 miles';
    out.push({ id: 'distance', goal: has('endurance') ? 'endurance' : main, title: `${jog ? 'Run' : 'Walk'} ${label} in one go`, note: jog ? 'Walking parts of it on the way there is fine' : 'Your longest walk so far counts every time', measure: { type: 'distance', activity: jog ? 'run' : 'walk', m }, weeks: jog ? 10 : 6 });
  }
  if (has('mobility', 'recovery', 'active', 'muscle') || squat !== undefined) out.push({ id: 'plank', goal: has('mobility') ? 'mobility' : main, title: 'Hold a plank for a minute', note: 'A strong middle helps with everything else', measure: { type: 'best', ex: 'plank', unit: 'sec', from: 0, to: 60 }, weeks: 6 });
  const h = Math.round((p.sleepMinutes / 60) * 2) / 2;
  out.push({ id: 'sleep', goal: 'recovery', title: `Sleep ${h} hours, five nights a week`, note: 'Rest is when training turns into progress', measure: { type: 'sleep', minutes: p.sleepMinutes, nights: 5, weeks: 6 }, weeks: 6 });
  const first = main === 'recovery' ? 'sleep' : main === 'endurance' ? 'distance' : main === 'strength' ? 'push' : 'sessions';
  return out.sort((a, b) => Number(b.id === first) - Number(a.id === first)).slice(0, 5);
}

export interface GoalProgress { value: number; target: number; share: number; text: string; pace?: string }
const r1 = (n: number) => Math.round(n * 10) / 10;

/** Progress measured from real logs. */
export function goalProgress(g: Stored<'goals'>, d: Data, today: Day, fmt: { weight: (kg: number) => string; distance: (m: number) => string }): GoalProgress {
  const m = g.measure;
  const span = g.targetDay ? Math.max(1, daysBetween(g.startDay, g.targetDay)) : 0;
  const time = span ? Math.min(1, Math.max(0, daysBetween(g.startDay, today) / span)) : 0;
  const pace = (share: number) => (!span || share >= 1 ? undefined : share >= time - 0.05 ? 'On pace' : time - share < 0.25 ? 'A little behind, which is fine' : 'Worth adjusting the date or the size of this one');
  if (m.type === 'lift') {
    const best = Math.max(m.from, ...liftTrend(d, m.ex).filter((p) => p.day >= g.startDay).map((p) => p.max));
    const share = Math.max(0, Math.min(1, (best - m.from) / Math.max(0.1, m.to - m.from)));
    return { value: r1(best), target: m.to, share, text: `${fmt.weight(best)} of ${fmt.weight(m.to)} estimated max`, pace: pace(share) };
  }
  if (m.type === 'sessions') {
    const need = m.perWeek * m.weeks;
    const n = [...d.workouts.filter((w) => w.endedAt), ...d.activities].filter((x) => x.day >= g.startDay && x.day <= today).length;
    return { value: n, target: need, share: Math.min(1, n / need), text: `${n} of ${need} sessions`, pace: pace(n / need) };
  }
  if (m.type === 'distance') {
    const best = Math.max(0, ...d.activities.filter((a) => a.type === m.activity && a.day >= g.startDay).map((a) => a.m ?? 0));
    return { value: best, target: m.m, share: Math.min(1, best / m.m), text: `Longest ${m.activity} ${fmt.distance(best)} of ${fmt.distance(m.m)}`, pace: pace(best / m.m) };
  }
  if (m.type === 'sleep') {
    let good = 0;
    for (let i = 0; i < m.weeks; i++) {
      const s = addDays(startOfWeek(g.startDay), i * 7);
      if (dayRange(s, addDays(s, 6)).filter((day) => (d.sleep.find((x) => x.day === day)?.minutes ?? 0) >= m.minutes).length >= m.nights) good++;
    }
    return { value: good, target: m.weeks, share: good / m.weeks, text: `${good} of ${m.weeks} weeks with ${m.nights} good nights`, pace: pace(good / m.weeks) };
  }
  if (m.type === 'best') {
    const best = Math.max(m.from, bestSet(d, m.ex, m.unit, g.startDay)); const share = Math.max(0, Math.min(1, (best - m.from) / Math.max(1, m.to - m.from)));
    const u = m.unit === 'reps' ? 'in a row' : 'seconds';
    return { value: best, target: m.to, share, text: best ? `Best so far ${best} of ${m.to} ${u}` : `${m.to} ${u} to reach`, pace: pace(share) };
  }
  if (m.type === 'habit') {
    const h = d.habits.find((x) => x.id === m.habitId);
    const weeks = h ? habitStats(h, today, d).weeks : 0;
    return { value: weeks, target: m.weeks, share: Math.min(1, weeks / m.weeks), text: h ? `${weeks} of ${m.weeks} weeks in a row` : 'This habit was removed', pace: pace(weeks / m.weeks) };
  }
  const done = g.milestones.filter((x) => x.doneDay).length;
  const n = Math.max(1, g.milestones.length);
  return { value: done, target: n, share: done / n, text: `${done} of ${n} steps`, pace: pace(done / n) };
}
