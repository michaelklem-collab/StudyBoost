/**
 * Counts reps and spots common slips from the 33 body points that a camera model finds in a picture.
 * It knows nothing about cameras or pictures, so it can be tested with recorded points.
 */
export interface Pt { x: number; y: number; z: number; v: number }
/** `flat` is the place in the picture, both axes in the same unit. `solid` is the place in the room in metres, less exact but seen from any side. */
export interface Seen { flat: readonly Pt[]; solid: readonly Pt[] }
type Joint = 'shoulder' | 'elbow' | 'wrist' | 'hip' | 'knee' | 'ankle';
const AT: Record<Joint, number> = { shoulder: 11, elbow: 13, wrist: 15, hip: 23, knee: 25, ankle: 27 };
/** Lines between points, for drawing the figure over the picture. */
export const BONES: readonly [number, number][] = [[11, 12], [11, 13], [13, 15], [12, 14], [14, 16], [11, 23], [12, 24], [23, 24], [23, 25], [25, 27], [24, 26], [26, 28], [27, 31], [28, 32]];
const corner = (a: Pt, b: Pt, c: Pt, solid: boolean) => { const p = [a.x - b.x, a.y - b.y, solid ? a.z - b.z : 0]; const q = [c.x - b.x, c.y - b.y, solid ? c.z - b.z : 0]; const d = Math.hypot(p[0]!, p[1]!, p[2]!) * Math.hypot(q[0]!, q[1]!, q[2]!); return d ? (Math.acos(Math.max(-1, Math.min(1, (p[0]! * q[0]! + p[1]! * q[1]! + p[2]! * q[2]!) / d))) * 180) / Math.PI : 180; };

export class Body {
  s: Seen;
  constructor(s: Seen) { this.s = s; }
  see(j: Joint, side: 0 | 1) { return this.s.flat[AT[j] + side]!.v; }
  /** Leans on whichever side the camera sees better. */
  private both(js: readonly Joint[], f: (side: 0 | 1) => number) { const w = ([0, 1] as const).map((k) => Math.min(...js.map((j) => this.see(j, k))) ** 4 + 1e-6); return (f(0) * w[0]! + f(1) * w[1]!) / (w[0]! + w[1]!); }
  /** How far a joint is bent, as the angle between its two bones. A picture hides bending towards the camera and the room points play it down, so the smaller one is right. */
  bend(a: Joint, b: Joint, c: Joint, side?: 0 | 1) { const f = (k: 0 | 1) => Math.min(...(['flat', 'solid'] as const).map((w) => corner(this.s[w][AT[a] + k]!, this.s[w][AT[b] + k]!, this.s[w][AT[c] + k]!, w === 'solid'))); return side === undefined ? this.both([a, b, c], f) : f(side); }
  /** The upper arm's angle from the body: 0 hanging down, 180 straight up. */
  arm(to: 'elbow' | 'wrist' = 'wrist') { return this.both(['hip', 'shoulder', to], (k) => (corner(this.s.flat[AT.hip + k]!, this.s.flat[AT.shoulder + k]!, this.s.flat[AT[to] + k]!, false) + corner(this.s.solid[AT.hip + k]!, this.s.solid[AT.shoulder + k]!, this.s.solid[AT[to] + k]!, true)) / 2); }
  private mid(j: Joint) { const a = this.s.flat[AT[j]]!; const b = this.s.flat[AT[j] + 1]!; return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }; }
  /** The body's angle from upright: 0 standing, 90 lying. */
  lean() { const a = this.mid('shoulder'); const b = this.mid('hip'); return (Math.atan2(Math.abs(a.x - b.x), b.y - a.y) * 180) / Math.PI; }
  /** How far the hips hang below (more than 0) or stick up above the line from shoulders to ankles, as a share of its length. */
  sag(low: 'ankle' | 'knee' = 'ankle') { const s = this.mid('shoulder'); const h = this.mid('hip'); const a = this.mid(low); const len = Math.hypot(a.x - s.x, a.y - s.y); if (len < 0.05) return 0; const t = Math.max(0, Math.min(1, ((h.x - s.x) * (a.x - s.x) + (h.y - s.y) * (a.y - s.y)) / len ** 2)); return (h.y - (s.y + (a.y - s.y) * t)) / len; }
  /** Distance between the knees compared with the ankles, which only means something from the front. */
  knees() { const f = this.s.flat; const wide = Math.abs(f[11]!.x - f[12]!.x); const tall = Math.hypot(this.mid('shoulder').x - this.mid('hip').x, this.mid('shoulder').y - this.mid('hip').y); const ankles = Math.abs(f[27]!.x - f[28]!.x); return wide < tall * 0.5 || ankles < tall * 0.35 ? undefined : Math.abs(f[25]!.x - f[26]!.x) / ankles; }
}

interface Rep { /** How far the rep went: 1 is a full one. */ peak: number; /** Seconds going, and coming back. */ go: number; back: number; min: Record<string, number>; max: Record<string, number> }
interface Slip { id: string; text: string; bad: (r: Rep) => boolean }
export interface CamMove {
  id: string; name: string; /** Exercises it fits, the first being the usual one. */ ex: readonly string[]; kind: 'reps' | 'hold'; /** Where to put the phone. */ place: string; view: 'side' | 'front' | 'angle'; floor?: boolean; need: readonly Joint[];
  /** The angle that shows how far along a rep is, and its values at the start and at the full end. For a hold, whether the position is right. */
  angle?: (b: Body, side?: 0 | 1) => number; from?: number; to?: number; /** Left and right take turns, and each one counts. */ turns?: boolean; quick?: boolean; right?: (b: Body) => string | null; short?: string; watch?: Record<string, (b: Body) => number | undefined>; slips?: readonly Slip[];
}
const knee = (b: Body) => b.bend('hip', 'knee', 'ankle'); const hip = (b: Body, k?: 0 | 1) => b.bend('shoulder', 'hip', 'knee', k); const elbow = (b: Body) => b.bend('shoulder', 'elbow', 'wrist');
const fast = (text: string, sec = 0.3): Slip => ({ id: 'fast', text, bad: (r) => r.go < sec });
const line = (low: 'ankle' | 'knee' = 'ankle') => ({ sag: (b: Body) => b.sag(low) }); const LINE: Slip[] = [{ id: 'sag', text: 'Lift your hips. Make one straight line.', bad: (r) => (r.max.sag ?? 0) > 0.1 }, { id: 'pike', text: 'Lower your hips a little.', bad: (r) => (r.min.sag ?? 0) < -0.17 }];
const straight = (low: 'ankle' | 'knee' = 'ankle') => (b: Body) => { const s = b.sag(low); return b.lean() < 50 ? 'Get into position' : s > 0.11 ? 'Lift your hips' : s < -0.19 ? 'Lower your hips' : null; };
const FLOOR = 'Stand your phone on its long side on the floor, two or three steps away, so it sees you from the side.'; const STAND = 'Prop your phone at about hip height, three steps away. Turn half sideways to it.'; const FRONT = 'Prop your phone at about hip height, two or three steps away, and face it.';

export const CAM_MOVES: readonly CamMove[] = [
  { id: 'squat', name: 'Squat', ex: ['bodyweight-squat', 'goblet-squat', 'dumbbell-squat', 'heels-up-goblet-squat', 'box-squat-bodyweight', 'band-squat', 'kettlebell-front-squat', 'back-squat', 'front-squat', 'sumo-squat'], kind: 'reps', place: STAND, view: 'angle', need: ['shoulder', 'hip', 'knee', 'ankle'], angle: knee, from: 160, to: 105, short: 'Go a little lower if you can.', watch: { lean: (b) => b.lean(), knees: (b) => (knee(b) < 125 ? b.knees() : undefined) }, slips: [{ id: 'knees', text: 'Push your knees out over your toes.', bad: (r) => (r.min.knees ?? 1) < 0.72 }, { id: 'chest', text: 'Lift your chest.', bad: (r) => (r.max.lean ?? 0) > 58 }, fast('Slower on the way down.')] },
  { id: 'push-up', name: 'Push-up', ex: ['push-up', 'wide-push-up', 'diamond-push-up', 'decline-push-up', 'incline-push-up'], kind: 'reps', place: FLOOR, view: 'side', floor: true, need: ['shoulder', 'elbow', 'wrist', 'hip'], angle: elbow, from: 142, to: 85, short: 'Lower your chest a bit more.', watch: line(), slips: [...LINE, fast('Slower on the way down.', 0.25)] },
  { id: 'knee-push-up', name: 'Knee push-up', ex: ['knee-push-up'], kind: 'reps', place: FLOOR, view: 'side', floor: true, need: ['shoulder', 'elbow', 'wrist', 'hip'], angle: elbow, from: 142, to: 98, short: 'Lower your chest a bit more.', watch: line('knee'), slips: [...LINE, fast('Slower on the way down.', 0.25)] },
  { id: 'lunge', name: 'Lunge', ex: ['reverse-lunge', 'forward-lunge', 'walking-lunge', 'split-squat', 'dumbbell-split-squat', 'bulgarian-split-squat-bodyweight', 'bulgarian-split-squat'], kind: 'reps', place: STAND, view: 'angle', need: ['shoulder', 'hip', 'knee', 'ankle'], angle: (b) => (b.bend('hip', 'knee', 'ankle', 0) + b.bend('hip', 'knee', 'ankle', 1)) / 2, from: 155, to: 105, short: 'Drop your back knee closer to the floor.', watch: { lean: (b) => b.lean() }, slips: [{ id: 'chest', text: 'Keep your chest up.', bad: (r) => (r.max.lean ?? 0) > 40 }] },
  { id: 'hinge', name: 'Romanian deadlift', ex: ['dumbbell-romanian-deadlift', 'romanian-deadlift', 'stiff-leg-deadlift', 'band-good-morning'], kind: 'reps', place: STAND.replace('Turn half sideways', 'Turn sideways'), view: 'side', need: ['shoulder', 'hip', 'knee'], angle: (b) => hip(b), from: 155, to: 105, short: 'Push your hips further back.', watch: { knee }, slips: [{ id: 'squat', text: 'Bend from the hips and keep your knees softer.', bad: (r) => (r.min.knee ?? 180) < 100 }, fast('Slower on the way down.')] },
  { id: 'bridge', name: 'Glute bridge', ex: ['glute-bridge', 'banded-glute-bridge', 'dumbbell-hip-thrust'], kind: 'reps', place: FLOOR, view: 'side', floor: true, need: ['shoulder', 'hip', 'knee'], angle: (b) => hip(b), from: 122, to: 158, short: 'Push your hips a little higher.', slips: [fast('Slower. Hold for a moment at the top.', 0.25)] },
  { id: 'sit-up', name: 'Sit-up', ex: ['sit-up'], kind: 'reps', place: FLOOR, view: 'side', floor: true, need: ['shoulder', 'hip', 'knee'], angle: (b) => hip(b), from: 100, to: 50, short: 'Come up a bit further.', slips: [fast('Slower, without a swing.', 0.25)] },
  { id: 'press', name: 'Shoulder press', ex: ['dumbbell-shoulder-press', 'overhead-press', 'seated-dumbbell-press', 'arnold-press', 'band-overhead-press', 'kettlebell-press'], kind: 'reps', place: FRONT, view: 'front', need: ['shoulder', 'elbow', 'wrist', 'hip'], angle: (b) => b.arm(), from: 75, to: 148, short: 'Press all the way up.', watch: { lean: (b) => b.lean() }, slips: [{ id: 'lean', text: 'Stand tall. Squeeze your stomach and don’t lean back.', bad: (r) => (r.max.lean ?? 0) > 20 }] },
  { id: 'curl', name: 'Biceps curl', ex: ['dumbbell-curl', 'hammer-curl', 'barbell-curl', 'band-curl', 'ez-bar-curl', 'reverse-curl'], kind: 'reps', place: STAND, view: 'angle', need: ['shoulder', 'elbow', 'wrist', 'hip'], angle: elbow, from: 142, to: 70, short: 'Curl all the way up.', watch: { arm: (b) => b.arm('elbow'), lean: (b) => b.lean() }, slips: [{ id: 'elbow', text: 'Keep your elbows by your sides.', bad: (r) => (r.max.arm ?? 0) > 50 }, { id: 'swing', text: 'Don’t swing your body.', bad: (r) => (r.max.lean ?? 0) - (r.min.lean ?? 0) > 16 }] },
  { id: 'raise', name: 'Lateral raise', ex: ['dumbbell-lateral-raise', 'band-lateral-raise'], kind: 'reps', place: FRONT, view: 'front', need: ['shoulder', 'elbow', 'wrist', 'hip'], angle: (b) => b.arm(), from: 25, to: 82, short: 'Lift up to shoulder height.', slips: [{ id: 'high', text: 'Stop at shoulder height.', bad: (r) => r.peak > 1.6 }, fast('Slower, without a swing.', 0.25)] },
  { id: 'jack', name: 'Jumping jack', ex: ['jumping-jack'], kind: 'reps', quick: true, place: FRONT, view: 'front', need: ['shoulder', 'wrist', 'hip'], angle: (b) => b.arm(), from: 35, to: 135, short: 'Bring your arms all the way up.' },
  { id: 'high-knees', name: 'High knees', ex: ['high-knees', 'march-in-place'], kind: 'reps', quick: true, turns: true, place: STAND, view: 'angle', need: ['shoulder', 'hip', 'knee'], angle: hip, from: 150, to: 105, short: 'Lift your knees higher.' },
  { id: 'plank', name: 'Plank', ex: ['plank', 'high-plank', 'shoulder-tap'], kind: 'hold', place: FLOOR, view: 'side', floor: true, need: ['shoulder', 'hip', 'knee'], right: straight() },
  { id: 'wall-sit', name: 'Wall sit', ex: ['wall-sit'], kind: 'hold', place: STAND.replace('Turn half sideways', 'Sit sideways'), view: 'side', need: ['shoulder', 'hip', 'knee', 'ankle'], right: (b) => { const k = knee(b); return k > 150 || b.lean() > 45 ? 'Get into position' : k > 122 ? 'Slide down a little' : k < 68 ? 'Slide up a little' : null; } },
];
export const camMove = (id: string | undefined) => CAM_MOVES.find((m) => m.id === id);
export const camMoveFor = (ex: string) => CAM_MOVES.find((m) => m.ex.includes(ex));

/** One arm, leg or whole body going there and back. It follows the person's own highs and lows, so a stiff joint or an odd angle doesn't stop the count. */
class Swing {
  p = 0; private at = 'rest' as 'rest' | 'go'; private low = 0; private high = 0; private from = 0; private top = 0; private min: Record<string, number> = {}; private max: Record<string, number> = {}; private quick: boolean; private last = 0; private fresh = true;
  constructor(quick: boolean) { this.quick = quick; }
  step(p: number, t: number, seen: Record<string, number | undefined>): (Rep & { full: boolean }) | null {
    const k = this.fresh ? 1 : 1 - Math.exp(-(t - this.last) / (this.quick ? 0.03 : 0.07)); this.p += (p - this.p) * k; this.last = t; const v = this.p; if (this.fresh) { this.fresh = false; this.low = v; this.from = t; }
    if (this.at === 'rest') { if (v <= this.low) { this.low = v; this.from = t; } else if (v < 0.25) this.from = t; if (v > Math.max(0.4, this.low + 0.3)) { this.at = 'go'; this.high = v; this.top = t; this.min = {}; this.max = {}; } }
    if (this.at === 'go') {
      for (const [n, x] of Object.entries(seen)) if (x !== undefined) { this.min[n] = Math.min(this.min[n] ?? x, x); this.max[n] = Math.max(this.max[n] ?? x, x); }
      if (v > this.high) { this.high = v; if (v < 0.95) this.top = t; }
      if (v < this.high - 0.42 && v < 0.5) { const r = { peak: this.high, go: this.top - this.from, back: t - this.top, min: this.min, max: this.max }; this.at = 'rest'; this.low = v; const sec = t - this.from; this.from = t; if (sec < (this.quick ? 0.2 : 0.6)) return null; return { ...r, full: r.peak >= 0.72 }; }
    }
    return null;
  }
  get resting() { return this.at === 'rest' && this.p < 0.35; }
}
export interface Told { /** Reps so far, or whole seconds held. */ n: number; /** 0 at the start of a rep, 1 at the end. */ p: number; stage: 'find' | 'place' | 'go'; /** What to say aloud now, if anything. */ say?: string; /** A tip about form in it. */ slip?: boolean; /** What to show while it can't count. */ help?: string; /** Counted something just now. */ hit?: boolean }

export class Counter {
  n = 0; /** Tips given, and how often. */ slips = new Map<string, { text: string; n: number }>(); clean = 0; private m: CamMove; private swings: Swing[]; private stage: Told['stage'] = 'find'; private since = 0; private gone = 0; private t = -1; private held = 0; private told = -9; private bad: { text: string; from: number } | undefined;
  constructor(m: CamMove) { this.m = m; this.swings = (m.turns ? [0, 1] : [0]).map(() => new Swing(!!m.quick)); }
  /** Give it every picture's points, or nothing when nobody was found. `t` is in seconds. */
  see(s: Seen | null, t: number): Told {
    const m = this.m; const dt = this.t < 0 ? 0 : Math.min(0.5, t - this.t); this.t = t; const b = s && new Body(s);
    const clear = !!b && ([0, 1] as const).some((k) => m.need.every((j) => { const q = b.s.flat[AT[j] + k]!; return q.v > 0.5; }));
    if (!b || !clear) { this.gone += dt; if (this.gone > (m.quick ? 1.5 : 0.8)) { if (this.stage === 'go') this.stage = 'place'; else if (this.stage === 'place' && this.gone > 2) this.stage = 'find'; return { n: this.n, p: 0, stage: 'find', help: b ? 'Step back until all of you is in the picture' : 'Step into the picture' }; } return { n: this.n, p: this.swings[0]!.p, stage: this.stage }; }
    this.gone = 0; const lying = b.lean() > 40;
    if (m.kind === 'hold') return this.hold(m.right!(b), dt, t);
    if (this.stage !== 'go') {
      const p = (m.angle!(b, 0) - m.from!) / (m.to! - m.from!); const set = !!m.floor === lying && (m.quick || p < 0.35); if (!set) this.since = t; this.stage = 'place';
      if (set && t - this.since >= (this.n || m.quick ? 0.3 : 0.9)) { this.stage = 'go'; return { n: this.n, p: 0, stage: 'go', ...(this.n ? {} : { say: 'Go' }) }; }
      return { n: this.n, p: 0, stage: 'place', help: set ? 'Hold still for a moment' : m.id === 'bridge' || m.id === 'sit-up' ? 'Lie on your back with your knees bent' : m.floor ? 'Get into position, arms straight' : m.id === 'press' ? 'Hold the weights at your shoulders' : 'Stand up straight' };
    }
    const seen = Object.fromEntries(Object.entries(m.watch ?? {}).map(([k, f]) => [k, f(b)])); let out: Told = { n: this.n, p: 0, stage: 'go' };
    this.swings.forEach((w, i) => { const r = w.step((m.angle!(b, m.turns ? (i as 0 | 1) : undefined) - m.from!) / (m.to! - m.from!), t, seen); if (r) out = this.done(r, t); });
    return { ...out, n: this.n, p: Math.max(0, Math.min(1, Math.max(...this.swings.map((w) => w.p)))) };
  }
  private done(r: Rep & { full: boolean }, t: number): Told {
    const slip = r.full ? this.m.slips?.find((x) => x.bad(r)) : { id: 'short', text: this.m.short ?? 'Go a little further.' }; if (r.full) { this.n++; if (!slip) this.clean++; }
    if (slip) { const c = this.slips.get(slip.id) ?? { text: slip.text, n: 0 }; c.n++; this.slips.set(slip.id, c); }
    // One rep that looks off can be the camera's mistake, so a tip needs two, and then some peace.
    const tell = slip && this.slips.get(slip.id)!.n >= (r.full ? 2 : 1) && t - this.told > (r.full ? 9 : 5); if (tell) this.told = t;
    const say = [r.full ? String(this.n) : '', tell ? slip.text : ''].filter(Boolean).join('. '); return { n: this.n, p: 0, stage: 'go', ...(say ? { say } : {}), ...(tell ? { slip: true, help: slip.text } : {}), ...(r.full ? { hit: true } : {}) };
  }
  private hold(wrong: string | null, dt: number, t: number): Told {
    const was = Math.floor(this.held); if (wrong) { if (this.bad?.text !== wrong) this.bad = { text: wrong, from: t }; } else this.bad = undefined;
    const off = !!this.bad && t - this.bad.from > 0.7; const say = off && t - this.told > 6 && this.stage === 'go' ? wrong! : undefined;
    if (say) { this.told = t; const c = this.slips.get(say) ?? { text: `${say}.`, n: 0 }; c.n++; this.slips.set(say, c); }
    if (this.stage !== 'go') { if (wrong) { this.since = t; this.stage = 'place'; return { n: this.n, p: 0, stage: 'place', help: wrong }; } if (t - this.since < 0.8) return { n: this.n, p: 0, stage: 'place', help: 'Hold it there' }; this.stage = 'go'; return { n: this.n, p: 1, stage: 'go', ...(this.held ? {} : { say: 'Go' }) }; }
    // Coming out of the position stops the clock. A small slip doesn't.
    if (off && wrong === 'Get into position') { this.stage = 'place'; this.since = t; return { n: this.n, p: 0, stage: 'place', help: wrong }; }
    if (!wrong || !off) this.held += dt; this.n = Math.floor(this.held); const hit = this.n > was; return { n: this.n, p: off ? 0.5 : 1, stage: 'go', ...(off ? { help: wrong! } : {}), ...(say ? { say, slip: true } : hit && this.n % 10 === 0 ? { say: `${this.n} seconds` } : {}), ...(hit ? { hit: true } : {}) };
  }
}
