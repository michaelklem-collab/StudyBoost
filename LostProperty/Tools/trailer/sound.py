"""The trailer's soundtrack: the game's theme, played by a bigger band, and the game's own sound effects.

Usage: python sound.py out.wav
"""
import os, sys, wave
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../audio"))
import synth as Y
from plan import BAR, BEAT, timeline

Y.SR = SR = 48000
Y.rng = rng = np.random.default_rng(7)
AUDIO = os.path.join(HERE, "../../Content/LostProperty/Audio")
SHOT, TOTAL = timeline()
N = int((TOTAL + .3) * SR)
t, env, tone, hz, band, sweep = Y.t, Y.env, Y.tone, Y.hz, Y.band, Y.sweep


class Bus:
    def __init__(self): self.x = np.zeros((N, 2))
    def add(self, at, s, gain=1., pan=0.):
        i = int(at * SR)
        if i < 0:
            s, i = s[-i:], 0
        s = s[:max(0, N - i)]
        self.x[i:i + len(s), 0] += s * gain * np.cos((pan + 1) * np.pi / 4) * 1.2
        self.x[i:i + len(s), 1] += s * gain * np.sin((pan + 1) * np.pi / 4) * 1.2


def load(name, pitch=1.):
    with wave.open(os.path.join(AUDIO, name + ".wav")) as f:
        s, r = np.frombuffer(f.readframes(f.getnframes()), "<i2") / 32768, f.getframerate()
    return np.interp(np.arange(0, len(s) - 1, r * pitch / SR), np.arange(len(s)), s)


def reverb(x, seconds, amount):
    n = int(seconds * SR)
    out = x.copy()
    for c in (0, 1):
        ir = rng.normal(size=n) * np.exp(-6.5 * np.arange(n) / n)
        ir = band(ir, 250, 5200)
        ir /= np.sqrt((ir ** 2).sum())
        size = 1 << int(np.ceil(np.log2(len(x) + n)))
        out[:, c] += amount * np.fft.irfft(np.fft.rfft(x[:, c], size) * np.fft.rfft(ir, size), size)[:len(x)]
    return out


# Instruments
def pick(f, d, bright=.7): return sum(tone(f * k * (1 + .0004 * k * k), d) * env(d, .002, 4 + 2.2 * k) * bright ** (k - 1) / k for k in range(1, 9))
def tuba(f, d):
    x = t(d)
    return sum(tone(f * k, d) * [1, .75, .4, .22, .1][k - 1] for k in range(1, 6)) * np.minimum(1, x / .018) * np.exp(-1.6 * x / d) * np.minimum(1, (d - x) / .04)
def brass(f, d, soft=0.):
    x = t(d)
    vib = 1 + .006 * np.sin(2 * np.pi * 5.6 * x) * np.minimum(1, x / .25)
    ph = 2 * np.pi * np.cumsum(f * vib * (1 - .03 * np.exp(-x * 60))) / SR
    open_ = np.minimum(1, x / .05)
    return sum(np.sin(k * ph) / k ** (1.05 + soft) * open_ ** (k * .35) for k in range(1, 12)) * np.minimum(1, x / .015) * np.minimum(1, (d - x) / .05) * (.75 + .25 * np.exp(-x * 7))
def clarinet(f, d):
    x = t(d)
    return sum(tone(f * k, d) / k ** 1.15 for k in (1, 3, 5, 7, 9)) * np.minimum(1, x / .025) * np.minimum(1, (d - x) / .05) * (1 + .08 * np.sin(2 * np.pi * 5.2 * x))
def bells(f, d=.9): return tone(f, d) * env(d, .001, 6) + .35 * tone(f * 3.93, d) * env(d, .001, 12) + .15 * tone(f * 9.2, d) * env(d, .001, 25)
def kick(): return sweep(np.geomspace(165, 44, int(.26 * SR))) * env(.26, .001, 4.5) + .25 * band(Y.noise(.26), 1500, 5000) * env(.26, .0005, 60)
def snare(): return band(Y.noise(.2), 900, 8500) * env(.2, .001, 6) + .6 * tone(196, .2) * env(.2, .001, 9)
def clap(): return Y.mix(.2, *[(a, band(Y.noise(.16), 900, 4200) * env(.16, .001, 7)) for a in (0, .012, .026)])
def hat(d=.05): return band(Y.noise(d), 7000, 15000) * env(d, .0008, 6)
def cymbal(d=1.8): return band(Y.noise(d), 4500, 15000) * env(d, .001, 5) + .2 * sum(tone(f, d) for f in (3120, 4431, 5877)) * env(d, .001, 7) / 3
def riser(d):
    x = t(d) / d
    return band(Y.noise(d), 600, 9000) * x ** 2.5 + .4 * sweep(np.geomspace(180, 1500, int(d * SR))) * x ** 2


def norm(x): return x / (np.abs(x).max() + 1e-9)


drums, low, comp, lead, fx = (Bus() for _ in range(5))
K, S, H, C = norm(kick()), norm(snare()), norm(hat()), norm(clap())
CH, notes, at_ = Y.CHORDS, [], 0
for n, d in Y.TUNE:
    if n:
        notes.append((at_, n, d))
    at_ += d


def play(start, first, bars, up=0, rush=False, voice="clarinet", kit=True, last=False):
    """Plays the theme from one of its bars onwards."""
    for b in range(bars):
        root, chord = CH[(first + b) % 16]
        t0 = start + b * BAR
        for k, step in ((0, 0), (2, 7 if (first + b) % 2 else -5)):
            low.add(t0 + k * BEAT, tuba(hz(root + up - 12 + step), BEAT * (.9 if not rush else .7)), .5)
            if rush:
                low.add(t0 + (k + 1) * BEAT, tuba(hz(root + up - 12), BEAT * .6), .38)
        for k in ((1, 3) if not rush else (.5, 1.5, 2.5, 3.5)):
            for i, c in enumerate(chord):
                comp.add(t0 + k * BEAT, pick(hz(c + up), .34), .15, -.45 + .3 * i)
                comp.add(t0 + k * BEAT + .008, pick(hz(c + up + 12), .22, .5), .07, .5 - .25 * i)
        if rush:
            for k in range(16):
                comp.add(t0 + k * BEAT / 4, pick(hz(chord[(k * 2) % 3] + up + 12 * (1 + (k % 8 > 3))), .15, .6), .10, .55 * (-1) ** k)
        if kit:
            for k in range(4):
                drums.add(t0 + k * BEAT, K, .62 if rush or k % 2 == 0 else 0)
                if k % 2:
                    drums.add(t0 + k * BEAT, S, .34), drums.add(t0 + k * BEAT, C, .30)
                for q in (0, .5) if not rush else (0, .25, .5, .75):
                    drums.add(t0 + (k + q) * BEAT, H, .17 if q else .10, .3)
    for beat, n, d in notes * 2 if first + bars > 16 else notes:
        rel = beat - first * 4
        if 0 <= rel < bars * 4:
            f, dur, s0 = hz(n + up), min(d, bars * 4 - rel) * BEAT * .92, start + rel * BEAT
            if voice == "clarinet":
                lead.add(s0, clarinet(f, dur), .20, -.15), lead.add(s0, bells(f * 2), .10, .3)
            else:
                lead.add(s0, brass(f, dur), .16, -.25), lead.add(s0, brass(f / 2, dur, .1), .11, .25), lead.add(s0, bells(f * 2), .09, .4)


def stab(at, notes_, d=.5, g=.17):
    for i, n in enumerate(notes_):
        fx.add(at, brass(hz(n), d), g, -.5 + i / max(1, len(notes_) - 1))
    low.add(at, tuba(hz(notes_[0] - 12), d), .55)
    drums.add(at, K, .8), drums.add(at, norm(cymbal()), .22, .2)


s = {k: v["start"] for k, v in SHOT.items()}

# Quiet: a lone plucked version of the tune, slow and a bit sad.
for beat, n, d in notes[:9]:
    if beat < 9.5:
        lead.add(.9 + beat * BEAT * 1.28, pick(hz(n - 12), 1.5, .45), .24, .1), lead.add(.9 + beat * BEAT * 1.28, bells(hz(n), 1.2), .05, -.2)

# How to play. The music starts with a bang when the clock goes off.
stab(s["office"], (48, 60, 64, 67, 72), .45)
play(s["office"], 0, 7, voice="clarinet")
for k in range(4):  # a fill into "to the right person"
    drums.add(s["wrong"] - BEAT + k * BEAT / 4, S, .16 + .05 * k)
play(s["wrong"] + BAR, 7, 0)

# Everything goes wrong: up two semitones, twice as busy, full brass.
fx.add(s["overdrive"] - 1.25, norm(riser(1.25)), .20)
stab(s["overdrive"], (50, 62, 66, 69, 74), .4)
play(s["overdrive"], 8, 4, up=2, rush=True, voice="brass")
play(s["shelf"], 14, 1, up=2, rush=True, voice="brass")
end = s["shelf"] + 3 * BEAT  # the band stops for the creak

# Slow motion: one long, held breath.
d = 2.35
x = t(d)
for f, p in ((hz(50), -.4), (hz(57), .4), (hz(62), 0), (hz(66), .2)):
    fx.add(s["vase"], (tone(f, d) + .5 * tone(f * 1.004, d) + .3 * tone(f * 2, d)) * np.sin(np.pi * np.minimum(1, x / d) ** .8) ** .7, .07, p)
for i in range(5):
    low.add(s["vase"] + i * d / 5, tuba(hz(38), .3), .35)

# Four players, one per beat, then the title.
for i, n in enumerate((62, 66, 69, 74)):
    stab(s["team"] + i * BEAT, (n - 12, n, n + 4 if i != 2 else n + 5), .32, .15)
play(s["team"] + BAR, 3, 1, up=2, rush=True, voice="brass")
stab(s["title"], (50, 62, 66, 69, 74), .5)
play(s["title"], 0, 2, up=2, rush=True, voice="brass")
stab(s["title"] + 2 * BAR, (50, 62, 66, 69, 74, 78), .9, .16)

# Quiet the backing where the game wants to be heard.
mus = Bus()
mus.x = low.x * .95 + reverb(comp.x, .9, .16) + reverb(lead.x, 1.3, .24) + reverb(fx.x, 1.3, .24) + drums.x * .9 + .10 * reverb(drums.x, .5, .8)


def cut(bus, at, fade=.04, until=None):
    """Silence from one moment until another."""
    a, b = int(at * SR), int((until or TOTAL) * SR)
    n = int(fade * SR)
    bus.x[a:a + n] *= np.linspace(1, 0, n)[:, None]
    bus.x[a + n:b] = 0
def duck(at, d, to=.45):
    a, b, r = int(at * SR), int((at + d) * SR), int(.06 * SR)
    g = np.ones(N)
    g[a:b] = to
    g = np.convolve(np.pad(g, r, mode="edge"), np.ones(r) / r, "same")[r:-r]
    mus.x[:] *= g[:, None]


cut(mus, s["lights"] + .18, .03, s["overdrive"] - 1.25)
cut(mus, end, .05, s["vase"])
cut(mus, s["vase"] + 2.33, .02, s["team"])
cut(mus, s["ghost"], .25)

# Effects
sfx = Bus()
def e(shot, at, name, gain=.6, pan=0., pitch=1.): sfx.add(s[shot] + at, load(name, pitch), gain, pan)
room = np.tile(load("room"), 8)
for a, b, g in ((0, s["office"], .75), (s["wrong"], s["lights"] + .7, .3), (s["sorry"], s["team"], .7), (s["ghost"], TOTAL, .5)):
    part = room[:int((b - a) * SR)].copy()
    n = int(.12 * SR)
    part[:n] *= np.linspace(0, 1, n)
    part[-n:] *= np.linspace(1, 0, n)
    sfx.add(a, part, g)
train = load("train")
sfx.add(0, train * np.linspace(1, .5, len(train)), .55, .25)
e("train", 2.6, "chime", .22, -.3)
b = np.tile(load("belt"), 2)
sfx.add(s["belt"], b[:int(2.7 * SR)], .55)
e("belt", .55, "duck", .22, -.2, 1.05), e("belt", 1.35, "rattle", .22, .2), e("belt", 2.0, "slosh", .22)
e("bell", .42, "bell", .75, .1)
for i, (a, n) in enumerate(((.35, "mumble_b"), (1.0, "mumble_c"), (1.95, "mumble_a"), (2.62, "mumble_b"), (3.15, "mumble_c"))):
    e("ask", a, n, .62, -.15, 1.32)
for i in range(4):
    e("ask", 3.75 + i * .5 - .0, "tick", .5, .1, 1.0 if i % 2 else .85)
for i in range(5):
    if i * .5 + .0 < 1.95:
        e("stare", i * .5, "tick", .8, 0, 1.0 if i % 2 else .85)
alarm = np.concatenate([norm(bells(1568, .06) + bells(1975, .06)) for _ in range(9)])
sfx.add(s["stare"] + 1.95, alarm, .55)
for i in range(18):
    e("office", i * .2, "step", .22, np.sin(i * 1.7) * .6, .9 + .02 * (i % 5))
e("office", 1.2, "honk", .25, -.5, 1.1), e("office", 2.4, "duck", .3, .4)
for i in range(6):
    e("shake", .05 + i * .14, "rattle", .42, .1 * (-1) ** i, .9 + .06 * i)
e("shake", 2 * BEAT, "lid", .7), e("shake", 2 * BEAT, "pop", .8), e("shake", 2 * BEAT + .03, "whoomph", .55)
for i, n in enumerate(("hit_rubber", "hit_metal", "hit_leather", "duck", "hit_wood", "hit_glass")):
    e("shake", 2 * BEAT + .5 + i * .07, n, .3, np.sin(i * 2) * .7)
e("poke", 2 * BEAT, "duck", 1.0, -.2), e("poke", 2 * BEAT + .16, "honk", .35, -.2, 1.35), e("poke", 2 * BEAT + .3, "ouch", .4, .3, 1.2)
for i in range(3):
    e("weigh", (i + 1) * BEAT, "hit_card", .5 + .2 * i, 0, 1.1 - .2 * i)
e("weigh", 2 * BEAT, "hit_wood", .5, 0, .8), e("weigh", 3 * BEAT, "crash", .55, 0, .8), e("weigh", 3 * BEAT + .05, "ouch", .4, -.4)
sfx.add(s["weigh"] + 3 * BEAT, K, 1.0)
e("give", 1.5 * BEAT, "yes", .6), e("give", 1.5 * BEAT + .1, "hooray", .75, 0, 1.5), e("give", .3, "place", .5), e("give", 1.5 * BEAT + .55, "duck", .4, 0, 1.2)
e("wrong", .12, "place", .6, .3), e("wrong", 1.0, "no", .7), e("wrong", 1.08, "mumble_c", .7, -.2, .82), e("wrong", 1.8, "huff", .75, -.2, .82)
for a in (.18, .36, .52):
    e("lights", a, "crack", .5)
e("lights", .6, "power_down", .36)
for a in (.55, .8, 1.0):
    e("dark", a, "pop", .10, 0, 1.6)
e("dark", 1.75, "duck", .95, .5), e("dark", 1.86, "ouch", .6, -.5, 1.1), e("dark", 1.93, "ouch", .5, .2, 1.3)
e("overdrive", 0, "power_up", .5, 0, 1.2)
for i, n in enumerate(("hit_metal", "duck", "hit_leather", "whoomph", "honk", "hit_glass", "throw", "hit_wood", "throw", "hit_rubber", "throw", "hit_metal")):
    e("overdrive", .1 + i * .14, n, .38, np.sin(i * 2.4) * .8, .9 + .05 * (i % 4))
e("umbrella", 0, "whoomph", .8), e("umbrella", .25, "wobble", .4, 0, 1.15), e("umbrella", .5, "ouch", .45, -.3), e("umbrella", 1.0, "ouch", .4, .3, 1.25)
e("gravity", 0, "hum", .5), e("gravity", .1, "wobble", .55, -.3, .8), e("gravity", 1.4, "wobble", .5, .3, .65), e("gravity", 1.0, "song", .3, .4), e("gravity", 2.2, "duck", .4, -.5, .8)
e("shelf", .3, "hooray", .55, 0, 1.0), e("shelf", .8, "creak", .8, .1), e("shelf", 1.32, "crash", .95), e("shelf", 1.5, "smash", .6, .2), e("shelf", 1.62, "crash", .7, -.2, .8), e("shelf", 1.85, "ouch", .6), e("shelf", 2.3, "duck", .45, .3, .9)
e("vase", 0, "throw", .4, 0, .5), e("vase", .5, "wobble", .25, 0, .5)
e("vase", 2.35, "smash", 1.0, .1), e("vase", 2.55, "nothing", .3)
e("sorry", .1, "place", .5, -.3, .8), e("sorry", .6, "rattle", .5), e("sorry", 1.65, "mumble_b", .62, -.1, 1.32), e("sorry", 2.25, "mumble_a", .62, -.1, 1.36)
for i in range(4):
    e("team", i * BEAT, "hit_rubber", .5, -.6 + .4 * i, .9 + .1 * i)
e("title", .3, "bell", .4), e("title", 2 * BAR + .02, "honk", .22, .3, 1.2)
e("ghost", .5, "mumble_c", .62, -.1, .72), e("ghost", 1.65, "mumble_a", .62, -.1, .72), e("ghost", 2.95, "duck", .95, -.5)

for a, d, to in ((s["poke"] + 2 * BEAT, .5, .5), (s["wrong"] + .95, 1.5, .42), (s["give"] + 1.5 * BEAT, .5, .7), (s["shake"] + 2 * BEAT, .35, .65)):
    duck(a, d, to)
out = mus.x * .62 + reverb(sfx.x, .7, .10) * .85


def master(x):
    """Evens out the loud and quiet parts, then stops anything clipping."""
    mono = np.abs(x).max(1)
    n = int(.012 * SR)
    peak = np.convolve(mono, np.ones(n) / n, "same")
    g = np.minimum(1, (.42 / np.maximum(peak, 1e-6)) ** .38)
    g = np.convolve(g, np.ones(4 * n) / (4 * n), "same")
    x = x * g[:, None]
    x = np.tanh(x * 1.45) / np.tanh(1.45)
    return x / np.abs(x).max() * .74  # about -14 LUFS, where video sites play things


out = master(out)
out[-int(.4 * SR):] *= np.linspace(1, 0, int(.4 * SR))[:, None]
with wave.open(sys.argv[1], "wb") as f:
    f.setnchannels(2), f.setsampwidth(2), f.setframerate(SR)
    f.writeframes((out * 32767).astype("<i2").tobytes())
print(f"{len(out) / SR:.1f} s, rms " + " ".join(f"{k}:{20 * np.log10(np.sqrt((out[int(v['start'] * SR):int((v['start'] + v['length']) * SR)] ** 2).mean()) + 1e-6):.0f}" for k, v in SHOT.items()))
