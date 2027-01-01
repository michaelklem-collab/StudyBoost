"""Makes every sound in the game from arithmetic. Needs numpy. Usage: python synth.py"""
import os, wave
import numpy as np

SR = 24000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Content/LostProperty/Audio")
rng = np.random.default_rng(1915)
SOUNDS = {}


def sound(level=.7, loop=False):
    def wrap(f):
        SOUNDS[f.__name__] = (f, level, loop)
        return f
    return wrap


def t(d): return np.arange(int(d * SR)) / SR
def env(d, attack=.004, curve=5.0): x = t(d); return np.minimum(1, x / attack) * np.exp(-curve * x / d)
def noise(d): return rng.uniform(-1, 1, int(d * SR))
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def tone(f, d): return np.sin(2 * np.pi * f * t(d))


def band(x, low, high):
    s, f = np.fft.rfft(x), np.fft.rfftfreq(len(x), 1 / SR)
    s *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(s, len(x))


def mix(d, *parts):
    out = np.zeros(int(d * SR))
    for at, x in parts:
        i = int(at * SR)
        x = x[: max(0, len(out) - i)]
        out[i:i + len(x)] += x
    return out


def ring(freqs, d, curve=6):
    return sum(a * tone(f, d) * env(d, .001, curve * (1 + i * .35)) for i, (f, a) in enumerate(freqs))


def voice(notes, vowel=(700, 1100), rough=.0):
    """Mumbling. A buzzy source through two resonances, one syllable per note (hz, seconds)."""
    out = []
    for f, d in notes:
        x = t(d)
        pitch = f * (1 + .05 * np.sin(np.pi * x / d) + rough * np.sin(2 * np.pi * 31 * x))
        ph = np.cumsum(pitch) / SR
        src = 2 * (ph % 1) - 1
        v1, v2 = vowel[0] * rng.uniform(.75, 1.25), vowel[1] * rng.uniform(.75, 1.3)
        s = band(src, v1 * .8, v1 * 1.2) + .6 * band(src, v2 * .85, v2 * 1.15) + .2 * band(src, 100, 500)
        out += [s * np.sin(np.pi * np.minimum(1, x / d)) ** .6, np.zeros(int(.02 * SR))]
    return np.concatenate(out)


# Hands
@sound(.45)
def pick(): return sweep(np.linspace(260, 520, int(.09 * SR))) * env(.09, .005, 3) + .3 * band(noise(.09), 800, 3000) * env(.09, .002, 8)
@sound(.45)
def place(): return sweep(np.linspace(330, 150, int(.12 * SR))) * env(.12, .003, 5) + .4 * band(noise(.12), 200, 1200) * env(.12, .001, 10)
@sound(.5)
def throw(): return band(noise(.28), 500, 2600) * np.sin(np.pi * t(.28) / .28) ** 2
@sound(.35)
def step(): return band(noise(.07), 120, 900) * env(.07, .002, 7) + .5 * tone(95, .07) * env(.07, .002, 7)
@sound(.8)
def bonk(): return ring([(190, 1), (415, .5), (760, .25)], .45, 7) + mix(.45, (.05, .35 * sweep(1500 + 500 * np.sin(2 * np.pi * 14 * t(.38))) * env(.38, .02, 4)))
@sound(.5)
def rattle(): return mix(.5, *[(rng.uniform(0, .4), band(noise(.05), 1500, 6000) * env(.05, .001, 8) * rng.uniform(.4, 1)) for _ in range(14)])
@sound(.6)
def slosh():
    x = t(.6)
    return band(noise(.6), 250, 900) * (.5 + .5 * np.sin(2 * np.pi * 5 * x)) * np.sin(np.pi * x / .6) + .5 * sweep(260 + 160 * np.sin(2 * np.pi * 4.5 * x)) * np.sin(np.pi * x / .6)
@sound(.25)
def nothing(): return band(noise(.25), 300, 900) * np.sin(np.pi * t(.25) / .25)
@sound(.5)
def sniff(): return mix(.55, *[(a, band(noise(.16), 1200, 4200) * np.sin(np.pi * t(.16) / .16)) for a in (0, .2, .36)])


# Things hitting things
@sound(.75)
def hit_rubber(): return sweep(np.linspace(190, 90, int(.22 * SR)) + 60 * np.sin(2 * np.pi * 24 * t(.22))) * env(.22, .002, 5)
@sound(.75)
def hit_leather(): return band(noise(.2), 70, 420) * env(.2, .002, 7) * 2 + tone(82, .2) * env(.2, .002, 7)
@sound(.75)
def hit_wood(): return ring([(310, 1), (540, .6), (905, .35)], .2, 9) + .4 * band(noise(.2), 300, 1800) * env(.2, .001, 14)
@sound(.65)
def hit_metal(): return ring([(620, 1), (1433, .7), (2210, .5), (3340, .3)], .8, 6) + .3 * band(noise(.8), 2000, 7000) * env(.8, .001, 40)
@sound(.6)
def hit_glass(): return ring([(1850, 1), (2960, .6), (4610, .4)], .4, 7)
@sound(.7)
def hit_card(): return band(noise(.16), 110, 700) * env(.16, .002, 7)
@sound(.9)
def smash(): return mix(1.1, (0, band(noise(.3), 900, 8000) * env(.3, .001, 6)), *[(rng.uniform(.02, .55), ring([(rng.uniform(2200, 6000), .5)], .3, 7)) for _ in range(26)])


# Personalities
@sound(.9)
def duck():
    x = t(.3)
    f = 520 + 260 * np.sin(np.pi * x / .3) - 200 * x / .3
    p = np.cumsum(f) / SR
    return band(np.sign(np.sin(2 * np.pi * p)) * .6 + np.sin(4 * np.pi * p), 500, 2800) * np.minimum(1, x / .01) * np.minimum(1, (.3 - x) / .05)
@sound(.85)
def honk():
    x = t(.55)
    p = np.cumsum(233 * (1 + .012 * np.sin(2 * np.pi * 6 * x)) * np.where(x < .05, .94, 1)) / SR
    return sum(np.sin(2 * np.pi * k * p) / k ** .8 for k in range(1, 9)) * np.minimum(1, x / .03) * np.minimum(1, (.55 - x) / .08)
@sound(.55)
def song():
    out = []
    for f, d in ((2100, .14), (2500, .1), (2100, .1), (2800, .22), (2350, .12), (1900, .26)):
        x = t(d)
        out += [sweep(f * (1 + .06 * np.sin(2 * np.pi * 22 * x))) * np.sin(np.pi * x / d), np.zeros(int(.03 * SR))]
    return np.concatenate(out)
@sound(.7)
def lid(): return mix(.35, (0, ring([(480, 1), (1290, .5)], .15, 6)), (.05, sweep(np.linspace(200, 620, int(.25 * SR)) + 40 * np.sin(2 * np.pi * 30 * t(.25))) * env(.25, .005, 4)))
@sound(.75)
def whoomph(): return band(noise(.35), 90, 700) * np.sin(np.pi * np.sqrt(t(.35) / .35)) ** 2 * 2 + mix(.35, (0, ring([(900, .3)], .08)))
@sound(.7)
def pop(): return sweep(np.linspace(300, 1100, int(.09 * SR))) * env(.09, .002, 4)
@sound(.6)
def plop(): return mix(.25, (0, sweep(np.linspace(500, 170, int(.1 * SR))) * env(.1, .002, 3)), (.1, sweep(np.linspace(300, 760, int(.09 * SR))) * env(.09, .004, 4) * .7))
@sound(.8)
def ouch(): return voice([(330, .1), (250, .22)], (850, 1250))
@sound(.4)
def tick(): return ring([(2400, 1), (3700, .5)], .05, 7)
@sound(.5)
def hum():
    x = t(.8)
    return (tone(98, .8) + .5 * tone(147, .8) + .3 * tone(196.8, .8)) * np.sin(np.pi * x / .8)
@sound(.55)
def crack(): return mix(.25, *[(a, ring([(rng.uniform(2500, 4500), 1)], .05, 6)) for a in (0, .04, .07, .15)])


# The department
@sound(.7)
def bell(): return ring([(1560, 1), (2090, .5), (4180, .35), (5230, .2)], 1.4, 5)
@sound(.6)
def chime(): return mix(1.9, *[(i * .28, ring([(f, 1), (f * 2, .25), (f * 3.01, .1)], 1.0, 5)) for i, f in enumerate((784, 659, 523, 587))])
@sound(.6)
def yes(): return mix(.8, *[(i * .09, ring([(f, 1), (f * 2, .3)], .55, 5)) for i, f in enumerate((523, 659, 784, 1047))])
@sound(.6)
def no(): return mix(.55, *[(i * .22, band(np.sign(tone(f, .2)), 100, 900) * env(.2, .01, 2)) for i, f in enumerate((196, 147))])
@sound(.6)
def till(): return mix(.9, (0, band(noise(.08), 800, 4000) * env(.08, .001, 6)), (.08, ring([(1870, 1), (2810, .6), (3750, .4)], .8, 5)), (.14, ring([(2350, .7)], .6, 5)))
@sound(.7)
def scan(): return mix(.5, (0, sweep(np.linspace(500, 1500, int(.3 * SR))) * np.sin(np.pi * t(.3) / .3) * .6), (.3, ring([(1500, 1), (2250, .4)], .2, 5)))
@sound(.8)
def power_down(): return sweep(np.geomspace(420, 34, int(1.1 * SR))) * np.minimum(1, (1.1 - t(1.1)) / .2) + .3 * band(noise(1.1), 60, 400) * env(1.1, .01, 4)
@sound(.7)
def power_up(): return sweep(np.geomspace(50, 420, int(.7 * SR))) * np.minimum(1, t(.7) / .1) * np.minimum(1, (.7 - t(.7)) / .1)
@sound(.75)
def creak():
    x = t(1.1)
    return band(2 * ((np.cumsum(70 + 50 * np.sin(2 * np.pi * 1.3 * x) + 18 * np.sin(2 * np.pi * 7 * x)) / SR) % 1) - 1, 350, 1600) * np.sin(np.pi * x / 1.1)
@sound(.95)
def crash(): return mix(1.2, *[(rng.uniform(0, .6), (hit_wood() if i % 2 else hit_metal()) * rng.uniform(.3, .9)) for i in range(16)], (0, band(noise(.5), 50, 300) * env(.5, .002, 5) * 3))
@sound(.6)
def wobble(): x = t(1.4); return sweep(330 + 180 * np.sin(2 * np.pi * 1.4 * x) + 20 * np.sin(2 * np.pi * 9 * x)) * np.sin(np.pi * x / 1.4)
@sound(.5)
def mend(): return ring([(720, 1), (1130, .5)], .12, 7)
@sound(.8)
def train():
    d, x = 5.0, t(5.0)
    shape = np.sin(np.pi * x / d) ** 1.5
    clack = mix(d, *[(a + b, band(noise(.09), 80, 700) * env(.09, .002, 6) * 2) for a in np.arange(.2, 4.6, .62) for b in (0, .14)])
    whistle = mix(d, *[(a, (tone(622, w) + .8 * tone(740, w) + .6 * tone(932, w)) * np.sin(np.pi * t(w) / w) ** .5 * .28) for a, w in ((.5, .35), (1.0, .9))])
    return band(noise(d), 40, 260) * shape * 2 + clack * shape + whistle


# People. Pitched up or down per customer when played.
@sound(.6)
def mumble_a(): return voice([(190, .11), (215, .09), (180, .14), (205, .1), (165, .2)])
@sound(.6)
def mumble_b(): return voice([(180, .15), (180, .08), (220, .12), (240, .22)], (600, 1500))
@sound(.6)
def mumble_c(): return voice([(210, .09), (190, .09), (170, .09), (200, .13), (185, .09), (150, .22)], (500, 1000))
@sound(.7)
def hooray(): return voice([(230, .1), (290, .12), (380, .4)], (800, 1400))
@sound(.7)
def huff(): return voice([(220, .12), (170, .3)], (450, 900), .03)


# Beds
def seam(x, d=.5):
    """Folds the tail over the head so a loop has no click."""
    n = int(d * SR)
    f = np.linspace(0, 1, n)
    head = x[:n] * np.sqrt(f) + x[-n:] * np.sqrt(1 - f)
    return np.concatenate([head, x[n:-n]])
@sound(.3, True)
def belt():
    d = 4.5
    x = t(d)
    return seam(band(noise(d), 60, 420) * 1.2 + .4 * tone(110, d) + .25 * tone(165, d) + mix(d, *[(a, .5 * band(noise(.06), 500, 2400) * env(.06, .002, 6)) for a in np.arange(0, 4.45, .25)]))
@sound(.18, True)
def room():
    d = 10.5
    x = t(d)
    murmur = sum(band(noise(d), f, f * 1.5) * (.5 + .5 * np.sin(2 * np.pi * r * x + p)) for f, r, p in ((260, .7, 0), (420, 1.1, 2), (640, .9, 4)))
    return seam(band(noise(d), 40, 160) + murmur * .5)


def pluck(f, d, bright=1.0): return sum(tone(f * k, d) * env(d, .004, 4 + 2 * k) * bright ** (k - 1) / k for k in range(1, 6))
def reed(f, d):
    x = t(d)
    return sum(tone(f * k, d) / k ** 1.2 for k in (1, 3, 5, 7)) * np.minimum(1, x / .03) * np.minimum(1, (d - x) / .06) * (1 + .1 * np.sin(2 * np.pi * 5 * x))
def hz(n): return 440 * 2 ** ((n - 69) / 12)
BEAT = 60 / 132
CHORDS = [(48, (60, 64, 67)), (45, (60, 64, 69)), (50, (62, 65, 69)), (43, (59, 62, 67))] * 2 + [(53, (60, 65, 69)), (48, (60, 64, 67)), (50, (60, 66, 69)), (43, (59, 65, 67))] + [(48, (60, 64, 67)), (45, (61, 64, 67)), (50, (60, 65, 69)), (43, (59, 62, 65))]
TUNE = [(76, 1), (79, .5), (76, .5), (72, 1), (None, 1), (74, .5), (72, .5), (69, 1), (72, 1), (None, 1), (77, .5), (76, .5), (74, 1), (69, .5), (71, .5), (72, 1), (71, 1.5), (67, .5), (74, 1), (None, 1)] * 2 \
    + [(72, .5), (69, .5), (72, .5), (77, 1.5), (None, 1), (76, .5), (72, .5), (67, .5), (76, 1.5), (None, 1), (78, .5), (74, .5), (69, .5), (78, 1), (76, .5), (74, 1), (71, .5), (74, .5), (77, 1), (74, 1), (None, 1)] \
    + [(76, .5), (79, .5), (84, 1), (79, 1), (None, 1), (81, .5), (79, .5), (76, 1), (73, 1), (None, 1), (77, .5), (74, .5), (72, .5), (69, .5), (74, 1), (72, 1), (71, .5), (74, .5), (67, 1), (71, 1), (None, 1)]


def song_length(): return len(CHORDS) * 4 * BEAT
def wrap(parts):
    """Notes that ring past the end carry on over the start."""
    n = int(song_length() * SR)
    out = np.zeros(n)
    for at, x in parts:
        i = int(at * SR)
        for k in range(0, len(x), n):
            c = x[k:k + n]
            idx = (np.arange(len(c)) + i + k) % n
            np.add.at(out, idx, c)
    return out
@sound(.34, True)
def music():
    p = []
    for i, (root, chord) in enumerate(CHORDS):
        b = i * 4 * BEAT
        p += [(b, 1.2 * pluck(hz(root - 12), .5, .5)), (b + 2 * BEAT, 1.0 * pluck(hz(root - 5), .5, .5))]
        for k in (1, 3):
            p += [(b + k * BEAT, .3 * pluck(hz(c), .22)) for c in chord]
    at = 0
    for n, d in TUNE:
        if n:
            p.append((at * BEAT, .42 * reed(hz(n), d * BEAT * .92)))
        at += d
    assert abs(at - len(CHORDS) * 4) < 1e-6, at
    return wrap(p)
@sound(.3, True)
def music_rush():
    """Same length and key as music. Faded in on top when things go wrong."""
    p = []
    for i, (root, chord) in enumerate(CHORDS):
        b = i * 4 * BEAT
        for k in range(16):
            p.append((b + k * BEAT / 4, (.5 if k % 4 == 0 else .22) * band(noise(.05), 3000, 9000) * env(.05, .001, 7)))
        for k in range(8):
            p.append((b + k * BEAT / 2, .34 * pluck(hz(chord[k % 3] + 12), .16, .8)))
        p += [(b + k * BEAT, .8 * sweep(np.linspace(150, 45, int(.12 * SR))) * env(.12, .002, 4)) for k in range(4)]
    return wrap(p)


# Later arrivals. Kept last, because every sound draws from one stream of random numbers and the ones above would change.
@sound(.6)
def giggle(): return mix(.7, *[(i * .1, voice([(f, .07)], (900, 1700))) for i, f in enumerate((470, 560, 500, 600, 520, 430))])
@sound(.75)
def hiss():
    d = 2.6
    x = t(d)
    return band(noise(d), 1200, 7500) * np.minimum(1, x / .04) * np.minimum(1, (d - x) / .5) * (.8 + .2 * np.sin(2 * np.pi * 13 * x)) + .5 * band(noise(d), 90, 400) * np.minimum(1, (d - x) / .5)
@sound(.55)
def twirl(): return mix(.9, *[(i * .105, band(noise(.1), 500 + 60 * i, 2200 + 120 * i) * np.sin(np.pi * t(.1) / .1) ** 2) for i in range(8)])
@sound(.65)
def party():
    """Four bars at the game's own tempo. A kick on every beat, a clap on two and four, and a bassline that means it."""
    p = []
    for k in range(16):
        b = k * BEAT
        p.append((b, 1.3 * sweep(np.geomspace(170, 42, int(.2 * SR))) * env(.2, .002, 4)))
        p.append((b + BEAT / 2, .5 * band(noise(.08), 5000, 11000) * env(.08, .001, 5)))
        if k % 2:
            p.append((b, .9 * band(noise(.13), 900, 4000) * env(.13, .001, 6)))
        root = (45, 41, 48, 43)[k // 4]
        p += [(b + BEAT / 2 * h, .7 * pluck(hz(root + 12 * h), .26, .9)) for h in (0, 1)]
        p += [(b + BEAT * (.75 if k % 2 else .5), .22 * pluck(hz(n), .2, .9)) for n in (root + 24, root + 28 - (k // 4 == 0), root + 31)]
    return mix(16 * BEAT, *p)
@sound(.6)
def run(): return mix(1.0, *[(i * .07, ring([(f, 1), (f * 2, .35)], .6, 5)) for i, f in enumerate((659, 784, 988, 1319, 1568))])


@sound(.95)
def boom(): return 1.6 * sweep(np.geomspace(190, 32, int(.7 * SR))) * env(.7, .002, 5) + band(noise(.7), 60, 1400) * env(.7, .001, 9) * 1.4 + mix(.7, (.02, .5 * ring([(300, 1), (480, .5)], .2, 8)))
@sound(.65)
def chitter(): return mix(.55, *[(i * .07, voice([(f, .05)], (1100, 2300), .06)) for i, f in enumerate((620, 540, 700, 580, 660, 520))])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for name, (make, level, loop) in SOUNDS.items():
        x = np.asarray(make(), float)
        if not loop:  # no clicks at either end
            n = min(len(x) // 4, int(.004 * SR))
            x[-n:] *= np.linspace(1, 0, n)
            x[0] = 0
        x = x * level / np.abs(x).max()
        assert np.isfinite(x).all()
        jump = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).max() + 1e-9) if loop else 0
        assert jump <= 1.5, f"{name} would click where it loops"
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(1), f.setsampwidth(2), f.setframerate(SR)
            f.writeframes((x * 32767).astype("<i2").tobytes())
        total += len(x)
    print(f"{len(SOUNDS)} sounds, {total / SR:.0f} seconds, {total * 2 / 1e6:.1f} MB")
