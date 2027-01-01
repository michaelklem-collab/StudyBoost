"""Makes every sound in the game from arithmetic. Needs numpy. Usage: python synth.py"""
import os, wave
import numpy as np

SR = 24000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../Content/Flight/Audio")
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
@sound(.6)
def chime(): return mix(1.9, *[(i * .28, ring([(f, 1), (f * 2, .25), (f * 3.01, .1)], 1.0, 5)) for i, f in enumerate((784, 659, 523, 587))])
@sound(.6)
def yes(): return mix(.8, *[(i * .09, ring([(f, 1), (f * 2, .3)], .55, 5)) for i, f in enumerate((523, 659, 784, 1047))])
@sound(.6)
def no(): return mix(.55, *[(i * .22, band(np.sign(tone(f, .2)), 100, 900) * env(.2, .01, 2)) for i, f in enumerate((196, 147))])
@sound(.6)
def till(): return mix(.9, (0, band(noise(.08), 800, 4000) * env(.08, .001, 6)), (.08, ring([(1870, 1), (2810, .6), (3750, .4)], .8, 5)), (.14, ring([(2350, .7)], .6, 5)))
@sound(.8)
def power_down(): return sweep(np.geomspace(420, 34, int(1.1 * SR))) * np.minimum(1, (1.1 - t(1.1)) / .2) + .3 * band(noise(1.1), 60, 400) * env(1.1, .01, 4)
@sound(.7)
def power_up(): return sweep(np.geomspace(50, 420, int(.7 * SR))) * np.minimum(1, t(.7) / .1) * np.minimum(1, (.7 - t(.7)) / .1)
@sound(.75)
def creak():
    x = t(1.1)
    return band(2 * ((np.cumsum(70 + 50 * np.sin(2 * np.pi * 1.3 * x) + 18 * np.sin(2 * np.pi * 7 * x)) / SR) % 1) - 1, 350, 1600) * np.sin(np.pi * x / 1.1)
@sound(.5)
def mend(): return ring([(720, 1), (1130, .5)], .12, 7)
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
def pluck(f, d, bright=1.0): return sum(tone(f * k, d) * env(d, .004, 4 + 2 * k) * bright ** (k - 1) / k for k in range(1, 6))
def reed(f, d):
    x = t(d)
    return sum(tone(f * k, d) / k ** 1.2 for k in (1, 3, 5, 7)) * np.minimum(1, x / .03) * np.minimum(1, (d - x) / .06) * (1 + .1 * np.sin(2 * np.pi * 5 * x))
def hz(n): return 440 * 2 ** ((n - 69) / 12)
BEAT = 60 / 132


# Later arrivals. Kept last, because every sound draws from one stream of random numbers and the ones above would change.
@sound(.6)
def giggle(): return mix(.7, *[(i * .1, voice([(f, .07)], (900, 1700))) for i, f in enumerate((470, 560, 500, 600, 520, 430))])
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


# Flight sounds ------------------------------------------------------------------------------------------------------
def bell_tone(d, f0=1560): return ring([(f0, 1), (f0 * 1.34, .5), (f0 * 2.68, .35), (f0 * 3.35, .2)], d, 5)
def fade(x, a=.05, b=.05):
    n, m, x = int(a * SR), int(b * SR), x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x
def seamless(x, over=.5):
    """Folds the end over the start so a noise can go round for ever."""
    n = int(over * SR)
    out = x[:-n].copy()
    out[:n] = out[:n] * np.sin(np.linspace(0, np.pi / 2, n)) + x[-n:] * np.cos(np.linspace(0, np.pi / 2, n))
    return out


@sound(.6)
def bell(): return mix(1.3, (0, bell_tone(.9, 1180)), (.32, .9 * bell_tone(.9, 940)))
@sound(.7)
def alarm(): return mix(1.2, *[(i * .3, fade(np.tanh(2.4 * tone(f, .28)), .01, .02)) for i, f in enumerate((880, 660, 880, 660))])
@sound(.6)
def alien():
    x = t(1.1)
    return sweep(520 + 260 * np.sin(2 * np.pi * 6 * x) + 180 * np.sin(2 * np.pi * 1.3 * x)) * np.sin(np.pi * x / 1.1) + .3 * sweep(1040 + 300 * np.sin(2 * np.pi * 7.1 * x)) * np.sin(np.pi * x / 1.1)
@sound(.65)
def beam(): x = t(1.8); return fade(sweep(140 + 60 * x + 12 * np.sin(2 * np.pi * 9 * x)) + .6 * sweep(283 + 120 * x) + .4 * sweep(561 + 240 * x + 30 * np.sin(2 * np.pi * 11 * x)), .4, .4)
@sound(.5)
def camera(): return mix(.3, (0, band(noise(.05), 2000, 8000) * env(.05, .001, 7)), (.09, .8 * band(noise(.07), 1200, 6000) * env(.07, .001, 7)), (.1, .2 * sweep(np.linspace(2500, 5200, int(.18 * SR)))))
@sound(.6)
def cheer(): return fade(sum(mix(2.2, (rng.uniform(0, .5), voice([(f, .25), (f * 1.3, rng.uniform(.5, .9)), (f * 1.1, .3)], (800, 1500), .02))) for f in rng.uniform(170, 420, 12)) + .9 * band(noise(2.2), 1500, 6000) * (rng.random(int(2.2 * SR)) ** 6), .02, .6)
@sound(.55)
def cluck(): return mix(.62, (0, voice([(620, .05)], (1000, 2000), .1)), (.11, voice([(600, .05)], (1000, 2000), .1)), (.22, voice([(640, .07), (980, .2)], (1200, 2400), .12)))
@sound(.55)
def squawk(): return voice([(900, .09), (1250, .24), (760, .1)], (1300, 2600), .22)
@sound(.5)
def coins(): return mix(1.0, *[(i * .055 + rng.uniform(0, .02), ring([(rng.choice([2093, 2637, 3136, 2349]), 1), (5300, .4)], .4, 6) * rng.uniform(.5, 1)) for i in range(9)])
@sound(.9)
def crash(): return mix(2.0, (0, band(noise(1.1), 30, 260) * env(1.1, .002, 4) * 4), *[(rng.uniform(0, 1.1), (hit_wood() if i % 3 == 0 else hit_metal()) * rng.uniform(.3, 1)) for i in range(26)], (.1, smash()), (1.3, .6 * ring([(700, 1), (1650, .6)], .6, 4)))
@sound(.7)
def door_big(): return mix(1.1, (0, 1.4 * sweep(np.geomspace(120, 46, int(.4 * SR))) * env(.4, .003, 5)), (0, band(noise(.5), 100, 900) * env(.5, .002, 7)), (.25, .5 * ring([(210, 1), (388, .7), (611, .4)], .8, 5)))
@sound(.65)
def engine_start():
    x = t(2.6)
    f = 38 + 150 * (x / 2.6) ** 2
    cough = np.where(x < 1.1, (np.sin(2 * np.pi * 5.2 * x) > .2) * 1.0, 1)
    return fade((2 * ((np.cumsum(f) / SR) % 1) - 1) * cough * .5 + band(noise(2.6), 300, 2200) * (x / 2.6) ** 2, .02, .5)
@sound(.95)
def explode(): return mix(1.8, (0, 2.4 * sweep(np.geomspace(150, 26, int(1.2 * SR))) * env(1.2, .002, 4)), (0, 2 * band(noise(1.6), 40, 900) * env(1.6, .002, 6)), (0, band(noise(.3), 900, 7000) * env(.3, .001, 6)), *[(rng.uniform(.5, 1.5), .25 * hit_metal()) for _ in range(5)])
@sound(.7)
def fanfare(): return mix(1.9, *[(at, sum(brass(f, d) for f in fs)) for at, d, fs in ((0, .16, (392, 494)), (.18, .16, (392, 494)), (.36, .16, (392, 494)), (.54, 1.2, (523, 659, 784)))])
@sound(.6)
def flush():
    x = t(2.4)
    return fade(band(noise(2.4), 200, 1500) * np.sin(np.pi * np.minimum(1, x / 2.2)) ** .7 + .7 * sweep(520 - 170 * x + 90 * np.sin(2 * np.pi * (3 + 4 * x) * x)) * np.clip(x - 1.3, 0, 1), .03, .2)
@sound(.65)
def horn_sad(): return mix(2.2, *[(at, brass(f, d, .03)) for at, f, d in ((0, 311, .36), (.4, 294, .36), (.8, 277, .36), (1.2, 262, .95))])
@sound(.7)
def knock(): return mix(.9, *[(a, ring([(170, 1), (340, .6), (520, .3)], .16, 8) + .3 * band(noise(.16), 200, 1500) * env(.16, .001, 12)) for a in (0, .2, .5)])
@sound(.6)
def moo(): return voice([(110, .25), (138, .85), (104, .35)], (420, 800), .01)
@sound(.8)
def rumble(): x = t(2.4); return fade(band(noise(2.4), 20, 120) * (1 + .5 * np.sin(2 * np.pi * 7 * x)), .25, .8)
@sound(.6)
def screech(): x = t(1.1); return fade(np.tanh(2 * sweep(1500 + 90 * np.sin(2 * np.pi * 34 * x) - 420 * x)) * .6 + band(noise(1.1), 1200, 5000) * .7, .03, .3)
@sound(.7)
def splash(): return mix(1.3, (0, band(noise(.5), 200, 3500) * env(.5, .004, 5) * 1.6), *[(rng.uniform(.15, .9), plop() * rng.uniform(.1, .4)) for _ in range(12)])
@sound(.75)
def sting(): return mix(1.9, *[(a, sum(brass(f, .9 if a else .2, .02) for f in (117, 139, 165, 233))) for a in (0, .26)], (0, band(noise(.2), 30, 200) * env(.2, .002, 5)), (.26, 2 * band(noise(.8), 30, 180) * env(.8, .002, 5)))
@sound(.7)
def thud(): return sweep(np.geomspace(140, 42, int(.28 * SR))) * env(.28, .002, 5) + .5 * band(noise(.28), 80, 700) * env(.28, .001, 9)
@sound(.55)
def whoosh(): x = t(.7); return band(noise(.7), 250, 2400) * np.sin(np.pi * (x / .7) ** .7) ** 2
@sound(.7)
def zap(): x = t(.45); return np.tanh(3 * sweep(900 + 700 * np.sign(np.sin(2 * np.pi * 37 * x)) + rng.normal(0, 250, len(x)))) * env(.45, .002, 3)
@sound(.9)
def thunder(): return mix(2.6, (0, band(noise(.3), 500, 6000) * env(.3, .001, 4)), (.1, 3 * band(noise(2.4), 25, 240) * env(2.4, .03, 4) * (1 + .6 * np.sin(2 * np.pi * 3.3 * t(2.4)))))
@sound(.45)
def squelch(): return mix(.3, (0, slosh()[: int(.28 * SR)]), (.03, pop()))
@sound(.6)
def boing(): x = t(.55); return sweep(150 + 420 * x + 110 * np.sin(2 * np.pi * (26 - 22 * x) * x)) * env(.55, .003, 3)
@sound(.5)
def sip(): return fade(band(noise(.5), 900, 3600) * (.4 + .6 * np.sin(2 * np.pi * 17 * t(.5)) ** 2), .15, .05)
@sound(.55)
def munch(): return mix(.75, *[(a, band(noise(.1), 400, 3200) * env(.1, .003, 5)) for a in (0, .19, .4, .58)])
@sound(.6)
def spray(): return fade(band(noise(.55), 1800, 9000), .03, .3)
@sound(.55)
def ratchet(): return mix(.34, *[(i * .045, ring([(1900, 1), (3100, .6)], .04, 7)) for i in range(7)])
@sound(.5)
def note_0(): return bell_tone(.5, 392)
@sound(.5)
def note_1(): return bell_tone(.5, 523)
@sound(.5)
def note_2(): return bell_tone(.5, 659)
@sound(.5)
def note_3(): return bell_tone(.5, 784)
@sound(.75)
def scream_a(): return voice([(500, .12), (880, .75), (620, .25)], (950, 1700), .05)
@sound(.75)
def scream_b(): return voice([(300, .1), (470, .2), (430, .2), (490, .2), (440, .2), (360, .25)], (800, 1300), .07)
@sound(.75)
def scream_c(): return voice([(700, .07), (1040, .28), (720, .07), (1120, .5)], (1100, 2100), .04)
@sound(.7)
def growl(): return voice([(84, .5), (70, .5)], (350, 900), .3)
@sound(.55)
def chitter(): return mix(.55, *[(i * .07, voice([(f, .05)], (1100, 2300), .06)) for i, f in enumerate((620, 540, 700, 580, 660, 520))])

# These go round and round
@sound(.5, True)
def cabin_air():
    """Inside a large aeroplane that is basically all right."""
    x = t(6)
    return seamless(band(noise(6.5), 60, 420) * 1.3 + .12 * band(noise(6.5), 900, 2600)) + .16 * (tone(84, 6) + .6 * tone(126, 6) + .4 * tone(168.5, 6) * (1 + .3 * np.sin(2 * np.pi * .5 * x)))
@sound(.55, True)
def engine_sick(): x = t(3); return seamless(band(noise(3.5), 60, 800)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 7 * x))) + .4 * (2 * ((x * 46) % 1) - 1) * (.6 + .4 * np.sin(2 * np.pi * 2 * x))
@sound(.5, True)
def storm(): x = t(7); return seamless(band(noise(7.5), 150, 1100)) * (.65 + .35 * np.sin(2 * np.pi * x / 7 * 3)) + .5 * seamless(band(noise(7.5), 2500, 9000))
@sound(.4, True)
def wind(): x = t(8); return seamless(band(noise(8.5), 180, 700)) * (.6 + .4 * np.sin(2 * np.pi * x / 8 * 2)) + .5 * seamless(band(noise(8.5), 500, 900)) * (.5 + .5 * np.sin(2 * np.pi * x / 8 * 3 + 1))
@sound(.4, True)
def waves(): x = t(9); return seamless(band(noise(9.5), 200, 2400)) * (np.maximum(0, np.sin(2 * np.pi * x / 9 * 2)) ** 1.5 * .9 + .12)
@sound(.35, True)
def birds():
    x = np.zeros(int(9 * SR)) + 0.0
    for _ in range(16):
        d, f, a = rng.uniform(.06, .16), rng.uniform(2200, 4200), rng.uniform(.2, 8)
        c = sweep(np.linspace(f, f * rng.uniform(.75, 1.4), int(d * SR))) * np.sin(np.pi * t(d) / d)
        for k in range(rng.integers(2, 5)):
            i = int((a + k * d * 1.5) * SR)
            x[i:i + len(c)] += c[: max(0, len(x) - i)] * .6
    return x + .05 * seamless(band(noise(9.5), 300, 1500))
@sound(.4, True)
def jungle():
    x = birds() * .7
    for _ in range(5):
        a, f = rng.uniform(.2, 8), rng.uniform(300, 520)
        c = voice([(f, .1), (f * 1.5, .16), (f, .1)], (700, 1400), .05)
        i = int(a * SR)
        x[i:i + len(c)] += .5 * c[: len(x) - i]
    chirp = tone(4300, 9) * (np.sin(2 * np.pi * 19 * t(9)) > .6) * (np.sin(2 * np.pi * t(9) * 2 / 3) > .2)
    return x + .12 * chirp
@sound(.45, True)
def night(): x = t(8); return .3 * tone(3900, 8) * (np.sin(2 * np.pi * 22 * x) > .5) * (np.sin(2 * np.pi * x / 2) > 0) + seamless(band(noise(8.5), 60, 260)) + .25 * tone(73.5, 8) * (.5 + .5 * np.sin(2 * np.pi * x / 4))
@sound(.4, True)
def machine(): x = t(4); return .6 * tone(60, 4) + .3 * tone(120, 4) + .2 * tone(240, 4) * (.5 + .5 * np.sin(2 * np.pi * x / 2)) + .25 * seamless(band(noise(4.5), 200, 1200)) + .1 * tone(1400, 4) * (np.sin(2 * np.pi * x) > .96)
@sound(.45, True)
def water(): return seamless(band(noise(5.5), 250, 1400)) * (.8 + .2 * np.sin(2 * np.pi * t(5) * 3 / 5)) + .2 * seamless(mix(5.5, *[(rng.uniform(0, 5.2), plop()) for _ in range(20)]))


# Music --------------------------------------------------------------------------------------------------------------
def brass(f, d, wob=.008):
    x = t(d)
    ph = np.cumsum(f * (1 + wob * np.sin(2 * np.pi * 5.5 * x) * np.minimum(1, x / .25))) / SR
    return fade(sum(np.sin(2 * np.pi * k * ph) / k ** 1.15 * np.minimum(1, x * 30 / k) for k in range(1, 9)), min(.03, d / 4), min(.07, d / 3))
def whistle(f, d): x = t(d); return fade(sweep(2 * f * (1 + .012 * np.sin(2 * np.pi * 6 * x))) + .05 * band(noise(d), 1500, 5000), min(.03, d / 4), min(.06, d / 3))
def organ(f, d): return fade(tone(f, d) + .5 * tone(2 * f, d) + .35 * tone(3 * f, d) + .2 * tone(4 * f, d) + .15 * tone(6 * f, d), .01, min(.05, d / 3))
def marimba(f, d): return ring([(f, 1), (f * 3.93, .25), (f * 9.2, .08)], max(d, .4), 6)
def strings(f, d): x = t(d); return fade(band(sum(2 * ((x * f * (1 + e)) % 1) - 1 for e in (-.004, 0, .005)), 100, 2200), min(.12, d / 3), min(.15, d / 3))
def theremin(f, d): x = t(d); return fade(sweep(f * (1 + .02 * np.sin(2 * np.pi * 6.5 * x))) + .15 * sweep(2 * f * (1 + .02 * np.sin(2 * np.pi * 6.5 * x))), min(.08, d / 3), min(.1, d / 3))
def banjo(f, d): return pluck(f, max(d, .3), 1.6)
def glock(f, d): return ring([(2 * f, 1), (5.4 * f, .3)], max(d, .7), 5)


def kick(): return 1.3 * sweep(np.geomspace(170, 42, int(.2 * SR))) * env(.2, .002, 4)
def snare(): return .8 * band(noise(.14), 900, 5000) * env(.14, .001, 6) + .4 * tone(190, .14) * env(.14, .001, 9)
def hat(): return .35 * band(noise(.05), 5500, 11000) * env(.05, .001, 6)
def shaker(): return .3 * band(noise(.09), 4000, 9000) * np.sin(np.pi * t(.09) / .09)
def conga(): return .8 * sweep(np.geomspace(330, 210, int(.16 * SR))) * env(.16, .002, 5)
def block(): return .6 * ring([(880, 1), (1480, .4)], .08, 7)


NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHAPES = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 10), "o": (0, 3, 6), "M": (4, 7, 11), "+": (0, 4, 8)}
def chord(name):
    k = 2 if name[1:2] in ("#", "b") else 1
    root = NAMES[name[0]] + {"#": 1, "b": -1}.get(name[1:2], 0)
    return root, [root + i for i in SHAPES[name[k:]]]


def compose(bpm, chords, tune, lead, back, bass, drums, beats=4, swing=0., lift=0, level=(.5, .17, .6, .8), comp="off"):
    """A looping piece. chords: one a bar. tune: 'note:beats' words, '-' a rest. drums: one string a bar, 8 steps of k s h c b x or '.'."""
    b = 60 / bpm
    n = int(round(len(chords) * beats * b * SR))
    out = np.zeros(n)

    def put(at, x, g):
        i = int(at * SR) % n
        for k in range(0, len(x), n):
            c = x[k:k + n]
            first = min(len(c), n - i)
            out[i:i + first] += g * c[:first]
            out[: len(c) - first] += g * c[first:]
    when = 0.
    words = tune.split()
    while when < len(chords) * beats - 1e-6:
        for w in words:
            note, _, d = w.partition(":")
            d = float(d or 1)
            if note != "-":
                k = 2 if note[1:2] in ("#", "b") else 1
                p = NAMES[note[0]] + {"#": 1, "b": -1}.get(note[1:2], 0) + 12 * int(note[k:]) + 12 + lift
                shift = swing * b * (abs(when % 1 - .5) < .01)
                put(when * b + shift, lead(hz(p), d * b * .93), level[0])
            when += d
    assert abs(when - len(chords) * beats) < 1e-6, f"tune is {when} beats long, not {len(chords) * beats}"
    steps = beats * 2
    kit = {"k": kick, "s": snare, "h": hat, "x": shaker, "c": conga, "b": block}
    for bar, name in enumerate(chords):
        root, tones = chord(name)
        at = bar * beats * b
        low = 36 + (root if root < 8 else root - 12)
        for beat, step in bass:
            put(at + beat * b + swing * b * (beat % 1 > .4), pluck(hz(low + {"r": 0, "5": 7, "o": 12, "3": tones[1] - root, "l": -1}[step]), .5, .8), level[2])
        if comp == "pad":
            for p in tones:
                put(at, back(hz(60 + p), beats * b), level[1])
        else:
            for k in range(beats) if comp == "off" else {"arp": range(steps), "on": range(beats)}[comp]:
                if comp == "arp":
                    put(at + k * b / 2 + swing * b * (k % 2), back(hz(60 + (tones + [tones[0] + 12])[(0, 1, 2, 3, 2, 1, 2, 1)[k % 8]]), b * .5), level[1] * 1.7)
                else:
                    for p in tones:
                        put(at + (k + (.5 if comp == "off" else 0)) * b + swing * b * (comp == "off"), back(hz(60 + p), b * .3), level[1])
        pattern = drums[bar % len(drums)]
        for k, c in enumerate(pattern):
            for hitting in {"K": "kh", "S": "sh"}.get(c, c):
                if hitting in kit:
                    put(at + (k * beats / len(pattern)) * b + swing * b * (k % 2), kit[hitting](), level[3])
    return np.tanh(out * .9 / (np.abs(out).max() * .55))


OOM = ((0, "r"), (2, "5"))
WALK = ((0, "r"), (1, "3"), (2, "5"), (3, "o"))
RUN = ((0, "r"), (.5, "r"), (1, "o"), (1.5, "r"), (2, "5"), (2.5, "5"), (3, "o"), (3.5, "l"))


@sound(.5, True)
def music_lounge():  # the lobby: airport bossa nova
    return compose(126, ["CM", "Am", "Dm", "G7", "Em", "A7", "Dm", "G7", "FM", "Fm", "Em", "A7", "Dm", "G7", "C", "G7"],
                   "E5:1.5 G5:.5 B5:1 A5:1 G5:1.5 E5:.5 C5:1 -:1 F5:1.5 A5:.5 C6:1 A5:1 B5:1.5 A5:.5 G5:2 G5:1.5 B5:.5 D6:1 B5:1 C#6:1.5 B5:.5 A5:2 F5:1 E5:.5 F5:1 A5:.5 C6:1 B5:3 -:1 "
                   "A5:1.5 C6:.5 E6:1 C6:1 Ab5:1.5 C6:.5 D6:1 C6:1 B5:1.5 G5:.5 E5:1 G5:1 A5:1.5 G5:.5 E5:2 F5:1 A5:.5 D5:1 F5:.5 A5:1 G5:1 F5:.5 E5:.5 D5:2 C5:3 -:1 D5:1 E5:.5 F5:.5 G5:2",
                   whistle, organ, ((0, "r"), (1.5, "5"), (2, "5"), (3.5, "r")), ["K.xKx.Kx", "k.xsx.kx"], level=(.32, .13, .6, .55))
@sound(.5, True)
def music_silly():  # the flight: a march for a small band with a large tuba
    return compose(132, ["F", "F", "C7", "C7", "C7", "C7", "F", "F", "F", "F7", "Bb", "Bb", "Bb", "F", "C7", "F"],
                   "C5:.5 C5:.5 F5:1 A5:1 F5:1 C5:.5 C5:.5 A5:1 F5:2 C5:.5 C5:.5 E5:1 G5:1 E5:1 Bb5:1 A5:1 G5:2 E5:.5 E5:.5 G5:1 Bb5:1 G5:1 D6:1 C6:1 Bb5:2 A5:1 G5:.5 F5:.5 E5:1 G5:1 F5:3 -:1 "
                   "A5:.5 A5:.5 C6:1 A5:1 F5:1 Eb5:1 F5:1 A5:2 Bb5:.5 A5:.5 Bb5:1 D6:1 Bb5:1 G5:3 -:1 D6:1 C6:.5 Bb5:.5 A5:1 G5:1 A5:1 F5:1 C5:2 E5:1 G5:1 Bb5:1 E5:1 F5:3 -:1",
                   brass, banjo, OOM, ["k.h.k.s.", "k.h.kss."], level=(.22, .16, .8, .5))
@sound(.5, True)
def music_island():  # steel drums and nothing to do
    return compose(112, ["C", "F", "G", "C", "Am", "F", "G", "G", "F", "C", "G", "Am", "F", "C", "G", "C"],
                   "G5:.5 E5:1 G5:.5 C6:1 G5:1 A5:.5 F5:1 A5:.5 C6:2 B5:.5 G5:1 B5:.5 D6:1 B5:1 C6:3 -:1 E6:.5 C6:1 E6:.5 A5:1 C6:1 A5:.5 C6:1 A5:.5 F5:2 G5:.5 A5:.5 B5:.5 C6:.5 D6:1 B5:1 G5:3 -:1 "
                   "F5:.5 A5:1 C6:.5 A5:2 E5:.5 G5:1 C6:.5 G5:2 D5:.5 G5:1 B5:.5 D6:1 B5:1 C6:1 A5:1 E5:2 A5:.5 A5:.5 C6:1 A5:1 F5:1 G5:.5 G5:.5 C6:1 G5:1 E5:1 F5:.5 E5:.5 D5:1 G5:1 B4:1 C5:3 -:1",
                   marimba, glock, ((0, "r"), (1.5, "5"), (3, "o")), ["kxcxkxcc", "kxcxkccx"], level=(.55, .08, .7, .6), comp="arp")
@sound(.5, True)
def music_mystery():
    return compose(84, ["Am", "Am", "F", "E7", "Am", "Do", "E7", "E7"], "A4:1.5 C5:.5 E5:1 D#5:1 E5:2 -:1 A4:1 F5:1.5 E5:.5 C5:1 A4:1 G#4:3 -:1 A4:1.5 C5:.5 E5:1 A5:1 G#5:2 F5:2 E5:1 D5:1 C5:1 B4:1 G#4:3 -:1",
                   theremin, glock, ((0, "r"), (3, "l")), ["..h...h.", "k.h...hb"], level=(.3, .09, .7, .5), comp="arp")
@sound(.55, True)
def music_chase():  # volcanoes, crabs, attendants
    return compose(176, ["Dm", "Dm", "A7", "A7", "Gm", "Dm", "A7", "Dm", "F", "C", "Gm", "A7", "Dm", "Bb", "A7", "A7"],
                   "D5:.5 E5:.5 F5:.5 D5:.5 A5:1 D5:1 D5:.5 E5:.5 F5:.5 A5:.5 D6:1 A5:1 C#5:.5 D5:.5 E5:.5 C#5:.5 G5:1 C#5:1 E5:.5 G5:.5 Bb5:.5 G5:.5 E5:2 G5:.5 A5:.5 Bb5:.5 G5:.5 D6:1 Bb5:1 A5:.5 G5:.5 F5:.5 E5:.5 D5:2 E5:.5 F5:.5 G5:.5 E5:.5 C#5:1 E5:1 D5:3 -:1 "
                   "F5:.5 A5:.5 C6:1 F6:1 C6:1 E6:.5 C6:.5 G5:1 E5:2 Bb5:.5 D6:.5 G6:1 D6:1 Bb5:1 C#6:.5 A5:.5 E5:1 A5:2 F6:.5 E6:.5 D6:1 A5:1 F5:1 D6:.5 C6:.5 Bb5:1 F5:1 D5:1 C#5:.5 E5:.5 G5:.5 A5:.5 C#6:.5 E6:.5 G6:1 A6:3 -:1",
                   banjo, strings, RUN, ["k.s.k.s.", "k.s.kksh"], level=(.5, .1, .55, .6))
@sound(.55, True)
def music_chicken():
    return compose(148, ["G", "G", "D7", "G", "C", "G", "D7", "G"], "D5:.5 D5:.5 G5:.5 D5:.5 B4:.5 D5:.5 G5:1 D5:.5 D5:.5 G5:.5 D5:.5 B5:1 G5:1 A5:.5 A5:.5 F#5:.5 A5:.5 C6:.5 A5:.5 F#5:1 G5:.5 B5:.5 D6:.5 B5:.5 G5:2 "
                   "E5:.5 E5:.5 G5:.5 E5:.5 C6:.5 G5:.5 E5:1 D5:.5 D5:.5 G5:.5 D5:.5 B5:1 G5:1 F#5:.5 A5:.5 C6:.5 A5:.5 D6:.5 C6:.5 A5:.5 F#5:.5 G5:1 G5:.5 G5:.5 G5:1 -:1",
                   lambda f, d: voice([(f * .5 if f > 1300 else f, max(.07, d * .6))], (1000, 2000), .05), banjo, OOM, ["kbsbkbsb", "kbsbkbss"], level=(.5, .17, .75, .6), swing=.12)
@sound(.5, True)
def music_sad():
    return compose(72, ["Cm", "Gm", "Ab", "Eb", "Fm", "Cm", "G7", "Cm"], "G5:1.5 Eb5:.5 C5:2 D5:1.5 Bb4:.5 G4:2 C5:1 D5:.5 Eb5:.5 F5:1 Eb5:1 G5:3 -:1 Ab5:1.5 G5:.5 F5:1 Ab5:1 G5:1.5 F5:.5 Eb5:2 D5:1 F5:1 B4:1 D5:1 C5:3 -:1",
                   strings, strings, ((0, "r"),), ["........"], level=(.4, .13, .5, .4), comp="pad")
@sound(.5, True)
def music_space():
    return compose(92, ["CM", "Ab", "Eb", "Bb", "CM", "Ab", "Fm", "G7"], "G5:2 C6:1 B5:1 Ab5:3 Eb5:1 G5:1.5 Bb5:.5 Eb6:2 D6:2 Bb5:2 C6:1 G5:1 E6:2 Eb6:1.5 C6:.5 Ab5:2 F5:1 Ab5:1 C6:1 F6:1 D6:2 B5:2",
                   theremin, organ, ((0, "r"), (2, "o")), ["k...h...", "k...h.hh"], level=(.32, .09, .6, .45), comp="arp")
@sound(.55, True)
def music_villain():
    return compose(104, ["Cm", "Cm", "Fm", "G7", "Cm", "Ab", "Do", "G7"], "C5:1 C5:.5 D5:.5 Eb5:1 C5:1 G5:1.5 F#5:.5 G5:2 Ab5:1 F5:.5 G5:.5 Ab5:1 C6:1 B5:2 G5:2 C6:1 G5:.5 Ab5:.5 G5:1 Eb5:1 C5:1 D5:.5 Eb5:.5 Ab5:2 F#5:1 D5:.5 F#5:.5 A5:1 C6:1 B5:1 G5:1 D5:1 B4:1",
                   brass, strings, WALK, ["k...s...", "k..ks.ss"], level=(.24, .13, .7, .6), lift=-12, comp="on")
@sound(.55, True)
def music_win():
    return compose(138, ["C", "G", "Am", "F", "C", "G", "F", "G7", "Am", "Em", "F", "C", "F", "G", "C", "C"],
                   "E5:.5 G5:.5 C6:1 C6:1 B5:.5 C6:.5 D6:1.5 B5:.5 G5:2 C6:.5 B5:.5 A5:1 E5:1 A5:1 A5:1.5 C6:.5 F5:2 E5:.5 G5:.5 C6:1 E6:1 D6:.5 C6:.5 D6:1.5 C6:.5 B5:2 A5:.5 B5:.5 C6:1 F6:1 E6:1 D6:3 -:1 "
                   "E6:1 C6:.5 A5:.5 C6:2 B5:1 G5:.5 E5:.5 G5:2 A5:.5 B5:.5 C6:1 A5:1 F6:1 E6:2 C6:2 A5:1 C6:1 F6:1 A6:1 G6:1 F6:1 D6:1 B5:1 C6:3 -:1 C6:1 G5:1 C6:2",
                   brass, glock, RUN, ["k.shk.sh", "k.shkkss"], level=(.22, .1, .5, .6))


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
