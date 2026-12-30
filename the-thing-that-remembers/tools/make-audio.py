#!/usr/bin/env python3
"""Synthesises every sound in the game into audio/*.ogg. Needs numpy and ffmpeg.

  python3 tools/make-audio.py            all of them
  python3 tools/make-audio.py door       only the names that contain "door"

Loops are built in the frequency domain, so the last sample runs into the first without a
seam. The names are those of FALLBACK in src/client/AudioController.luau.
"""
import re, subprocess, sys, zlib
from pathlib import Path
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(9)


def noise(sec, shape):
    """Periodic noise whose amplitude spectrum is shape(f)."""
    n = int(sec * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(shape(np.maximum(f, 1)) * np.exp(2j * np.pi * rng.random(f.size)), n)
    return x / np.std(x)


def band(lo, hi, tilt=0.0, soft=0.35):
    """Band-pass with smooth log-frequency shoulders and a power-law tilt."""
    def g(f):
        a = 1 / (1 + (lo / f) ** (2 / soft))
        b = 1 / (1 + (f / hi) ** (2 / soft))
        return a * b * (f / lo) ** tilt
    return g


def t(sec):
    return np.arange(int(sec * SR)) / SR


def tone(sec, f, ph=0.0):
    """Sine rounded to a whole number of cycles, so it loops."""
    return np.sin(2 * np.pi * (round(f * sec) / sec * t(sec) + ph))


def sat(x, k=1.5):
    return np.tanh(x * k) / np.tanh(k)


def env(sec, attack, decay):
    x = t(sec)
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-x / decay)


def fade(x, sec=0.05):
    n = int(sec * SR)
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def delay(x, sec, g):
    y = np.zeros_like(x)
    d = int(sec * SR)
    y[d:] = x[:-d] * g
    return y


def crackle(sec, rate, decay=0.004, shape=None):
    """Sparse impulses: tape dust, falling grit."""
    n = int(sec * SR)
    x = np.zeros(n)
    k = rng.poisson(rate * sec)
    x[rng.integers(0, n, k)] = rng.exponential(1, k) * rng.choice([-1, 1], k)
    m = int(decay * 8 * SR)
    h = np.zeros(n)
    h[:m] = np.exp(-np.arange(m) / (decay * SR)) * rng.normal(size=m)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    x = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h) * (shape or band(60, 1900, -0.6))(f), n)
    return x / np.std(x)


def pulse(sec, f, width, jitter=0.0):
    """Train of soft thumps, f per second, wrapping at the loop point."""
    n = int(sec * SR)
    c = round(f * sec)
    x = np.zeros(n)
    pos = ((np.arange(c) + rng.normal(0, jitter, c)) / c * n).astype(int) % n
    np.add.at(x, pos, 1 + rng.normal(0, 0.12, c))
    m = int(width * 10 * SR)
    k = np.arange(m) / SR
    h = np.zeros(n)
    h[:m] = (k / width) * np.exp(1 - k / width)
    return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h), n)


def boom(sec, f0, f1, drop, decay):
    x = t(sec)
    f = f1 + (f0 - f1) * np.exp(-x / drop)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(sec, 0.002, decay)


# building blocks -------------------------------------------------------------------
TAU = 2 * np.pi


def room(x, sec=1.6, mix=0.35, dark=2600, tail=None):
    """A concrete corridor around a dry sound."""
    out = np.concatenate([x, np.zeros(int((tail if tail is not None else sec) * SR))])
    m = int(sec * SR)
    k = np.arange(m) / SR
    h = rng.normal(size=m) * np.exp(-k / (sec / 5)) * np.minimum(1, k / 0.012)
    for d in (0.017, 0.031, 0.047):
        h[int(d * SR)] += 9
    n = 2 ** int(np.ceil(np.log2(out.size + m)))
    f = np.fft.rfftfreq(n, 1 / SR)
    wet = np.fft.irfft(np.fft.rfft(out, n) * np.fft.rfft(h, n) / (1 + (f / dark) ** 2), n)[: out.size]
    return out + wet / (np.abs(wet).max() + 1e-9) * np.abs(x).max() * mix


def ring(sec, modes, attack=0.001):
    """Struck body: (frequency, strength, decay)."""
    k = t(sec)
    return sum(a * np.sin(TAU * f * k + rng.random() * 6) * np.exp(-k / d) for f, a, d in modes) * np.minimum(1, k / attack)


def hit(sec, lo, hi, decay, attack=0.001):
    return noise(sec, band(lo, hi)) * env(sec, attack, decay)


def at(total, *parts):
    """Puts (second, sound, gain) into one take."""
    out = np.zeros(int(total * SR))
    for s, x, g in parts:
        i = int(s * SR)
        m = min(x.size, out.size - i)
        out[i:i + m] += x[:m] * g
    return out


def swell(sec, up=0.5):
    k = t(sec) / sec
    return np.where(k < up, k / up, (1 - k) / (1 - up)) ** 1.5


def slidetone(f0, f1, sec, power=1.0):
    k = t(sec) / sec
    return np.sin(TAU * np.cumsum(f0 + (f1 - f0) * k ** power) / SR)


def formant(sec, base, vowels, rough=0.0):
    """Voice-like: harmonics of base (Hz per sample) under moving formants. Never a word."""
    n = int(sec * SR)
    k = np.linspace(0, len(vowels) - 1, n)
    f0 = np.broadcast_to(base, n) * (1 + 0.012 * np.sin(TAU * 4.7 * t(sec)) + rough * noise(sec, band(20, 90)))
    ph = TAU * np.cumsum(f0) / SR
    fs = [np.interp(k, range(len(vowels)), [v[i] for v in vowels]) for i in range(3)]
    x = np.zeros(n)
    for h in range(1, 26):
        f = h * f0
        g = sum(w * np.exp(-((f - c) / b) ** 2) for c, b, w in zip(fs, (90, 130, 190), (1, 0.6, 0.25)))
        x += np.sin(h * ph) * (g + 0.01) / h ** 0.35
    return x


AH, OO, EE, MM, ER = (720, 1150, 2500), (330, 800, 2250), (300, 2150, 2900), (250, 900, 2100), (490, 1350, 1700)


# loops -----------------------------------------------------------------------------
def drone():
    s = 16.0
    x = sum(a * tone(s, f, rng.random()) * (1 + 0.5 * tone(s, r, rng.random())) for f, a, r in [(36.7, 1, 0.13), (55, 0.6, 0.19), (58.3, 0.35, 0.07), (73.4, 0.3, 0.25), (110.3, 0.12, 0.31), (155.6, 0.07, 0.13)])
    return x + 0.35 * noise(s, band(30, 180, -0.5)) + 0.05 * noise(s, band(300, 900)) * (1 + tone(s, 0.0625))


def hum():
    s = 6.0
    x = sum(a * tone(s, f, rng.random()) for f, a in [(50, 0.5), (100, 1), (200, 0.45), (300, 0.3), (400, 0.12), (700, 0.06), (1100, 0.035)])
    return x + 0.1 * noise(s, band(80, 1400, -0.4)) + 0.02 * noise(s, band(4000, 9000))


def lab():
    s = 10.0
    fan = noise(s, band(70, 1200, -0.6)) * (1 + 0.12 * tone(s, 7.3))
    blips = at(s, *[(rng.uniform(0.2, 9.5), ring(0.09, [(rng.choice([1320, 1760, 2093]), 1, 0.03)]), 0.12) for _ in range(9)])
    return fan + 0.3 * tone(s, 120) + 0.1 * tone(s, 240) + 0.05 * tone(s, 2310) + blips


def rain():
    s = 10.0
    drops = crackle(s, 420, 0.0035, band(700, 7000))
    return noise(s, band(500, 9000, -0.35)) + 0.55 * drops + 0.35 * noise(s, band(90, 400)) * (1 + 0.4 * tone(s, 0.2))


def wind():
    s = 14.0
    g = 1 + 0.7 * noise(s, band(0.08, 0.5)).clip(-1.2, 1.6)
    return noise(s, band(60, 480, -0.7)) * g + 0.22 * noise(s, band(520, 760, soft=0.12)) * g ** 2


def dream():
    s = 16.0
    x = np.zeros(int(s * SR))
    for f, a in [(110, 1), (164.8, 0.6), (220.6, 0.5), (233.1, 0.28), (329, 0.25), (466.2, 0.12)]:
        for d in (-0.12, 0.0, 0.18):
            x += a * tone(s, f + d, rng.random()) * (1 + 0.7 * tone(s, rng.choice([0.0625, 0.125, 0.1875]), rng.random()))
    air = noise(s, band(1200, 5200, -0.6)) * (1 + 0.9 * tone(s, 0.125)) * 0.18
    return x + air


def chase():
    s = 8.0
    beat = pulse(s, 2.25, 0.02, 0.0)
    low = np.fft.irfft(np.fft.rfft(beat) * band(28, 130)(np.maximum(np.fft.rfftfreq(beat.size, 1 / SR), 1)), beat.size)
    low = low / np.abs(low).max()
    strings = sum(a * tone(s, f, rng.random()) for f, a in [(146.8, 1), (155.6, 0.9), (293.7, 0.4), (311.1, 0.45), (466, 0.2)]) * (1 + 0.6 * tone(s, 9))
    return sat(3 * low + 0.45 * strings + 0.5 * noise(s, band(60, 700, -0.8)) * (1 + 0.5 * tone(s, 4.5)), 0.8)


def menu():
    s = 20.0
    x = drone_part(s)
    notes = [(0.5, 220), (3.0, 207.7), (5.5, 164.8), (10.5, 220), (13.0, 261.6), (15.5, 246.9)]
    for when, f in notes:  # a music box far down the corridor
        n = ring(4.0, [(f * 2, 1, 0.9), (f * 5.4, 0.22, 0.25), (f * 2 * 1.004, 0.5, 0.8)])
        x = x + at(s, (when, room(n, 2.5, 1.2, 1500, 0), 0.42))
    return x


def drone_part(s):
    return sum(a * tone(s, f, rng.random()) * (1 + 0.5 * tone(s, r, rng.random())) for f, a, r in [(55, 1, 0.1), (82.4, 0.5, 0.15), (110.2, 0.25, 0.05)]) + 0.18 * noise(s, band(60, 700, -0.8))


def dawn():
    s = 14.0
    chirps = []
    for _ in range(16):
        f, d = rng.uniform(2600, 4600), rng.uniform(0.06, 0.16)
        n = slidetone(f, f * rng.uniform(0.8, 1.3), d) * swell(d)
        w = rng.uniform(0.3, s - 2)
        chirps += [(w + i * (d + 0.05), n, rng.uniform(0.2, 0.7)) for i in range(rng.integers(1, 5))]
    return 0.6 * noise(s, band(120, 900, -0.8)) * (1 + 0.4 * tone(s, 1 / 7)) + at(s, *chirps)


def hiss():
    s = 6.0
    return noise(s, band(1800, 11000, 0.2)) + 0.25 * crackle(s, 30, 0.002, band(500, 5000)) + 0.5 * noise(s, band(60, 200)) * (1 + 0.2 * tone(s, 1.5))


# single sounds ---------------------------------------------------------------------
def ring_():
    k = t(1.7)
    b = (np.sin(TAU * 1180 * k) + 0.8 * np.sin(TAU * 1475 * k) + 0.4 * np.sin(TAU * 2950 * k)) * (0.5 + 0.5 * np.sign(np.sin(TAU * 22 * k)) * 0.8)
    return room(b * np.minimum(1, (1.7 - k) / 0.35), 1.4, 0.35)


def click():
    return at(0.12, (0, hit(0.05, 1200, 7000, 0.004), 1), (0.045, hit(0.05, 900, 5200, 0.006), 0.6))


def static():
    s = 1.6
    return noise(s, band(700, 6500)) * (0.6 + 0.4 * np.sign(noise(s, band(3, 30)))) * swell(s, 0.15) + 0.4 * crackle(s, 90) * swell(s, 0.2)


def engine():
    s = 7.0
    idle = pulse(s, 24, 0.006, 0.08)
    x = sat(idle * 1.5 + 0.5 * noise(s, band(40, 220, -0.3)), 1.2) + 0.12 * noise(s, band(300, 1800, -0.6))
    return fade(x * np.minimum(1, t(s) / 0.6), 2.2)


def thunder():
    s = 6.0
    k = t(s)
    x = hit(s, 300, 4500, 0.12) * 0.7
    for w, g in [(0.05, 1), (0.6, 0.7), (1.3, 0.8), (2.3, 0.4)]:
        x += at(s, (w, noise(s - w, band(24, 190, -0.6)) * env(s - w, 0.08, 0.9), g))
    return fade(sat(x * 1.2) * np.exp(-k / 3), 0.8)


def bang():
    return room(at(0.9, (0, ring(0.9, [(74, 1, 0.16), (131, 0.7, 0.12), (212, 0.6, 0.1), (467, 0.3, 0.07), (903, 0.18, 0.05)]), 1), (0, hit(0.4, 80, 3000, 0.03), 0.5)), 2.2, 0.55, 1500)


def lift():
    s = 5.0
    m = 0.6 * slidetone(46, 62, s, 0.4) + 0.35 * slidetone(92, 124, s, 0.4) + 0.4 * noise(s, band(50, 500, -0.6))
    x = m * np.minimum(1, t(s) / 0.5) * np.minimum(1, (s - t(s)) / 0.7)
    return room(x + at(s, *[(w, ring(0.5, [(310, 1, 0.08), (742, 0.6, 0.06), (1290, 0.3, 0.04)]), 0.35) for w in (0.05, 1.7, 3.1, 4.45)]), 1.2, 0.3)


def tapestop():
    s = 0.9
    k = t(s) / s
    f = 420 * (1 - k) ** 1.6 + 8
    x = np.sin(TAU * np.cumsum(f) / SR) + 0.5 * np.sin(TAU * np.cumsum(f * 2.51) / SR)
    return at(1.1, (0, x * (1 - k) ** 0.4, 0.7), (0, noise(s, band(300, 4000)) * (1 - k) ** 2, 0.25), (0.86, click(), 1))


def rewind():
    s = 1.7
    warble = np.sin(TAU * np.cumsum(1500 + 900 * t(s) / s + 380 * noise(s, band(6, 40))) / SR)
    return at(1.95, (0, click(), 0.9), (0.08, (0.5 * warble + 0.5 * noise(s, band(900, 6000)) * (0.7 + 0.3 * tone(s, 17))) * swell(s, 0.35), 0.7), (1.75, click(), 1))


def squeal(s, f0, f1, rate):
    """Dry hinge: stick and slip."""
    k = t(s) / s
    r = rate * (0.5 + np.abs(noise(s, band(1, 6))))
    saw = (np.cumsum(r) / SR) % 1
    f = f0 + (f1 - f0) * k + 60 * noise(s, band(1, 9))
    body = sum(a * np.sin(TAU * np.cumsum(f * m) / SR) for m, a in [(1, 1), (2.03, 0.5), (3.4, 0.35), (5.1, 0.2)])
    return body * np.exp(-saw * 5) * swell(s, 0.4)


def door():
    return room(at(1.3, (0, ring(0.3, [(240, 1, 0.03), (680, 0.5, 0.02), (1900, 0.3, 0.012)]), 0.9), (0.1, squeal(0.95, 330, 420, 75), 0.35), (0.1, noise(1.0, band(90, 700, -0.5)) * swell(1.0, 0.3), 0.25), (1.05, hit(0.2, 90, 900, 0.03), 0.4)), 1.3, 0.35)


def creak():
    return room(at(2.4, (0, squeal(1.3, 250, 330, 46), 0.7), (1.35, squeal(0.9, 340, 260, 34), 0.5)), 1.6, 0.5)


def slam():
    return room(at(0.7, (0, ring(0.7, [(62, 1, 0.12), (118, 0.8, 0.09), (274, 0.45, 0.05)]), 1), (0, hit(0.3, 120, 4500, 0.018), 0.8), (0.07, ring(0.4, [(810, 0.6, 0.03), (1730, 0.4, 0.02)]), 0.35)), 2.0, 0.5, 1800)


def slide():
    s = 0.8
    return room(at(0.95, (0, noise(s, band(200, 3000, -0.4)) * swell(s, 0.3) * (1 + 0.3 * tone(s, 31)), 0.6), (0.78, hit(0.15, 100, 1800, 0.025), 1)), 0.8, 0.3)


def lock():
    return room(at(0.5, (0, ring(0.2, [(980, 1, 0.012), (2300, 0.6, 0.008)]), 0.7), (0.13, ring(0.3, [(310, 1, 0.03), (870, 0.8, 0.02), (2700, 0.3, 0.01)]), 1), (0.13, hit(0.1, 200, 4000, 0.01), 0.6)), 0.8, 0.3)


def locked():
    r = lambda: ring(0.12, [(420, 1, 0.02), (1130, 0.7, 0.012), (2600, 0.4, 0.008)])
    return room(at(0.55, (0, r(), 0.9), (0.09, r(), 0.7), (0.23, r(), 1), (0.31, r(), 0.6)), 0.6, 0.25)


def power():
    s = 2.6
    k = t(s) / s
    f = 118 * np.exp(-k * 2.6) + 14
    x = sum(a * np.sin(TAU * np.cumsum(f * m) / SR) for m, a in [(1, 1), (2, 0.6), (3, 0.3), (5, 0.12)]) * np.exp(-k * 1.8)
    return room(at(s, (0, x, 0.9), (0, hit(0.3, 60, 3000, 0.04), 0.9), (0.02, ring(0.8, [(88, 1, 0.12), (190, 0.5, 0.08)]), 0.8)), 2.0, 0.4, 1500)


def lever():
    return room(at(0.9, (0, noise(0.25, band(300, 2500)) * swell(0.25, 0.8), 0.3), (0.22, ring(0.5, [(190, 1, 0.05), (437, 0.8, 0.045), (1210, 0.5, 0.03), (2890, 0.3, 0.015)]), 1), (0.22, hit(0.1, 100, 3000, 0.02), 0.8), (0.34, 0.5 * tone(0.5, 100) * env(0.5, 0.02, 0.15), 0.6)), 1.5, 0.4)


def lamps():
    ks = [(w, ring(0.4, [(2400 + 400 * i, 1, 0.012), (5200, 0.5, 0.01)]) + 0.35 * hit(0.4, 90, 260, 0.12, 0.01), g) for i, (w, g) in enumerate([(0, 0.7), (0.11, 0.5), (0.19, 0.8), (0.42, 1)])]
    return room(at(1.2, *ks, (0.42, tone(0.75, 100) * swell(0.75, 0.2), 0.12)), 1.0, 0.3)


def stone():
    s = 1.9
    return room(noise(s, band(45, 900, -0.7)) * (0.5 + np.abs(noise(s, band(8, 40)))) * swell(s, 0.35) + 0.3 * crackle(s, 120, 0.006) * swell(s, 0.4), 1.6, 0.4, 1400)


def pick():
    return at(0.3, (0, noise(0.16, band(900, 6000)) * swell(0.16, 0.3), 0.3), (0.12, ring(0.15, [(1450, 1, 0.012), (3300, 0.5, 0.008)]), 0.8))


def knock():
    one = lambda g: ring(0.2, [(168, 1, 0.03), (322, 0.7, 0.02), (640, 0.35, 0.012)]) * g + hit(0.2, 200, 2500, 0.006) * 0.35 * g
    return room(at(0.95, (0, one(1), 1), (0.3, one(0.9), 1), (0.6, one(1.1), 1)), 1.3, 0.35, 1700)


def foot(g=1.0):
    return at(0.3, (0, hit(0.15, 70, 420, 0.02, 0.002), 0.8 * g), (0.004, hit(0.1, 900, 5000, 0.008, 0.002), 0.22 * g), (0.075, hit(0.15, 300, 3500, 0.018, 0.01), 0.14 * g))


def step():
    return room(foot(), 0.5, 0.16, 2200, 0.15)


def steps():
    return room(at(3.0, *[(0.1 + i * 0.52 + rng.uniform(-0.02, 0.02), foot(), 0.5 + 0.09 * i) for i in range(5)]), 2.0, 0.7, 1300)


def breathy(s, vowels, lo=500):
    f = [np.interp(np.linspace(0, len(vowels) - 1, int(s * SR)), range(len(vowels)), [v[i] for v in vowels]) for i in (1, 2)]
    out = np.zeros(int(s * SR))
    for c in (900, 1400, 2100, 3000, 4200):
        g = np.exp(-((f[0] - c) / 500) ** 2) + 0.6 * np.exp(-((f[1] - c) / 700) ** 2) + 0.08
        out += noise(s, band(c * 0.8, c * 1.25, soft=0.2)) * g
    return out


def whisper():
    s = 1.9
    talk = np.clip(noise(s, band(2, 7)) * 0.7 + 0.5, 0, 1.6)
    return room(breathy(s, [EE, AH, OO, EE, ER, AH, EE]) * talk * swell(s, 0.4), 1.4, 0.5, 4000)


def breath():
    return room(at(2.3, (0, breathy(0.9, [ER, AH, EE]) * swell(0.9, 0.7), 0.6), (1.05, breathy(1.15, [AH, ER, OO]) * swell(1.15, 0.25), 1)), 0.9, 0.3, 2500, 0.3)


def gone():
    s = 1.3
    x = noise(s, band(50, 900, -0.5)) * (t(s) / s) ** 3
    return at(2.0, (0, x, 1), (0, slidetone(60, 210, s, 3) * (t(s) / s) ** 3, 0.8), (1.3, hit(0.7, 30, 120, 0.1), 0.35))


def plates():
    ks = []
    for w in sorted(rng.uniform(0, 0.9, 11)):
        f = rng.uniform(1700, 4200)
        ks.append((w, ring(0.6, [(f, 1, 0.07), (f * 1.53, 0.6, 0.05), (f * 2.31, 0.4, 0.03)]), rng.uniform(0.3, 1)))
    return room(at(1.6, *ks), 1.4, 0.3, 5000)


def chatter():
    s = 5.0
    x = np.zeros(int(s * SR))
    for f in (96, 118, 176, 205):
        v = [[AH, OO, EE, MM, ER][i] for i in rng.integers(0, 5, 26)]
        gate = np.clip(noise(s, band(1.5, 6)) + 0.4, 0, 1.5)
        x += formant(s, f * (1 + 0.1 * noise(s, band(0.5, 3))), v) * gate
    return room(x * np.minimum(1, t(s) / 0.8) * np.minimum(1, (s - t(s)) / 1.2), 2.4, 1.2, 1100)


def radio():
    s = 2.4
    voice = formant(s, 120 * (1 + 0.08 * noise(s, band(0.6, 3))), [MM, AH, EE, OO, AH, ER, MM, EE, AH]) * np.clip(noise(s, band(2, 6)) + 0.4, 0, 1.4)
    voice = np.fft.irfft(np.fft.rfft(voice) * band(500, 2600)(np.maximum(np.fft.rfftfreq(voice.size, 1 / SR), 1)), voice.size)
    whistle = np.sin(TAU * np.cumsum(1100 + 700 * noise(s, band(0.4, 2))) / SR)
    return (0.8 * voice / np.std(voice) + 0.6 * noise(s, band(600, 5000)) + 0.25 * whistle) * swell(s, 0.2)


def chair():
    return room(at(1.3, (0, squeal(0.7, 190, 240, 58), 0.9), (0, noise(0.7, band(200, 2600, -0.4)) * swell(0.7, 0.4), 0.35), (0.72, hit(0.2, 90, 900, 0.03), 0.8)), 1.4, 0.4)


def rail():
    s = 13.0
    k = t(s)
    x = (0.8 * noise(s, band(40, 700, -0.6)) + 0.12 * squeal(s, 900, 1300, 160)) * np.minimum(1, k / 2) * np.minimum(1, (s - k) / 2.5)
    clacks = [(1 + i * 0.86 + j, ring(0.4, [(140, 1, 0.05), (390, 0.8, 0.04), (1020, 0.4, 0.03)]), 0.55) for i in range(12) for j in (0, 0.16)]
    return room(x + at(s, *clacks), 1.6, 0.3, 1800, 0.6)


def birds():
    ks = []
    for _ in range(7):
        f, w = rng.uniform(2800, 4600), rng.uniform(0, 2.3)
        for i in range(rng.integers(2, 6)):
            d = rng.uniform(0.05, 0.12)
            ks.append((w + i * 0.15, slidetone(f, f * rng.uniform(0.75, 1.3), d) * swell(d), rng.uniform(0.3, 1)))
    return room(at(3.4, *ks), 1.2, 0.2, 6000)


def page():
    s = 0.45
    return noise(s, band(900, 8000)) * np.clip(noise(s, band(8, 40)) * 0.5 + 0.6, 0, 2) * swell(s, 0.35)


def near():
    s = 3.2
    x = sum(a * slidetone(f * 0.92, f, s, 0.5) for f, a in [(41, 1), (43.6, 0.9), (87, 0.4), (92.5, 0.4), (185, 0.12)])
    return (x + 0.3 * breathy(s, [OO, AH, OO])) * swell(s, 0.65)


def warn():
    s = 3.2
    return room((boom(s, 90, 31, 0.25, 0.9) + 0.35 * noise(s, band(30, 160)) * env(s, 0.01, 0.6)), 2.0, 0.35, 700, 0.5)


def heart():
    return at(0.55, (0, boom(0.3, 78, 42, 0.03, 0.05), 1), (0.21, boom(0.3, 66, 40, 0.03, 0.045), 0.7))


def murmur():
    s = 1.8
    v = formant(s, 98 * (1 + 0.1 * noise(s, band(0.6, 3))), [MM, OO, ER, MM, AH, OO, MM], 0.004) * np.clip(noise(s, band(2, 6)) * 0.6 + 0.6, 0, 1.4)
    f = np.maximum(np.fft.rfftfreq(v.size, 1 / SR), 1)
    return room(np.fft.irfft(np.fft.rfft(v) * band(90, 700)(f), v.size) * swell(s, 0.3), 1.2, 0.5, 900, 0.4)


def torch():
    return at(0.1, (0, ring(0.06, [(1700, 1, 0.005), (3900, 0.6, 0.004)]), 1), (0.02, hit(0.05, 500, 3000, 0.006), 0.5))


def glitch():
    s = 0.45
    x = noise(s, band(300, 7000)) * (np.sign(noise(s, band(12, 60))) + 1) / 2
    return x + 0.5 * np.sign(tone(s, 140)) * (np.sign(noise(s, band(8, 30))) + 1) / 2 * 0.6


def solved():
    n = lambda f: ring(1.8, [(f, 1, 0.5), (f * 2.76, 0.25, 0.16), (f * 1.003, 0.6, 0.45)])
    return room(at(2.0, (0, n(329.6), 0.7), (0.22, n(415.3), 0.8)), 1.8, 0.4)


def wrong():
    return room(at(0.8, (0, ring(0.8, [(110, 1, 0.16), (116.5, 0.9, 0.16), (233, 0.3, 0.1)], 0.006), 1)), 1.0, 0.3)


def tick():
    return ring(0.05, [(2100, 1, 0.004), (4700, 0.5, 0.003)])


LOOPS = {drone, hum, lab, rain, wind, dream, chase, menu, dawn, hiss}
SHOTS = {ring_, click, static, engine, thunder, bang, lift, tapestop, rewind, door, creak, slam, slide, lock, locked, power, lever, lamps, stone, pick, knock, step, steps, whisper, breath, gone, plates, chatter, radio, chair, rail, birds, page, near, warn, heart, murmur, torch, glitch, solved, wrong, tick}
# played far too often or too close to the ear to be as loud as the rest
SOFT = {"tick": 0.4, "page": 0.5, "step": 0.55, "torch": 0.5, "pick": 0.5, "click": 0.6, "birds": 0.35, "whisper": 0.55, "breath": 0.6, "static": 0.55, "glitch": 0.5, "murmur": 0.6, "chatter": 0.5, "wrong": 0.6, "solved": 0.6, "squeal": 0.6, "plates": 0.5, "radio": 0.5}


def main():
    global rng
    OUT.mkdir(exist_ok=True)
    names = {f.__name__.rstrip("_"): f for f in LOOPS | SHOTS}
    code = (OUT.parent / "src/client/AudioController.luau").read_text()
    used = set(re.findall(r"(\w+) = \{ (?:[A-Z]+|\")", code[code.index("local FALLBACK"):code.index("A.NAMES")]))
    if used != set(names):
        sys.exit(f"names differ from AudioController: {sorted(used ^ set(names))}")
    bad = 0
    for name in sorted(n for n in names if len(sys.argv) < 2 or sys.argv[1] in n):
        fn = names[name]
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        x = fn()
        x = x - x.mean()
        if fn not in LOOPS:
            x = fade(x, min(0.05, x.size / SR / 4))
        if fn in LOOPS:  # all loops equally loud, their peaks rounded off
            x = np.tanh(x / np.std(x) * 0.2) if fn is not chase else x / np.abs(x).max() * 0.7
        else:
            x = x / np.abs(x).max() * 0.86 * SOFT.get(name, 1)
        if not np.isfinite(x).all():
            sys.exit(f"{name}: not finite")
        note = ""
        if fn in LOOPS:
            seam, usual = abs(x[0] - x[-1]), np.quantile(np.abs(np.diff(x)), 0.999)
            if seam > usual * 1.5:
                note, bad = f"  SEAM {seam:.3f} vs {usual:.3f}", bad + 1
        path = OUT / f"{name}.ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", str(path)],
                       input=x.astype("<f4").tobytes(), check=True)
        print(f"{name:10s} {x.size / SR:5.2f}s  rms {np.sqrt((x ** 2).mean()):.3f}  {path.stat().st_size // 1024:4d} KB{note}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
