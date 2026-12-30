#!/usr/bin/env python3
"""Synthesises every sound in the game into audio/*.ogg. Needs numpy and ffmpeg.

Loops are built in the frequency domain, so the last sample runs into the first
without a seam. One-shots are shaped noise plus tuned resonances.
"""
import re, subprocess, sys
from pathlib import Path
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(57)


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
    """Sparse impulses: burning fuel, falling grit, breaking shock cells."""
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


# engines ---------------------------------------------------------------------------
def jet_core():
    s = 6.0
    flutter = 1 + 0.16 * noise(s, band(0.5, 7))
    return sat(noise(s, band(45, 900, -0.55)) * flutter + 0.35 * noise(s, band(900, 5200, -0.9)) + 0.25 * tone(s, 62), 0.7)


def jet_whine():
    s = 5.0
    wob = 1 + 0.08 * noise(s, band(1, 9))
    x = sum(a * tone(s, f, rng.random()) for f, a in [(1840, 1), (1853, 0.6), (2760, 0.5), (3680, 0.42), (5520, 0.2), (920, 0.25)])
    return x * wob + 0.55 * noise(s, band(1500, 7800))


def afterburner():
    s = 6.0
    rumble = noise(s, band(28, 260, -0.4)) * (1 + 0.3 * noise(s, band(2, 16)))
    return sat(rumble + 0.6 * crackle(s, 420) + 0.35 * noise(s, band(260, 2600, -0.7)), 1.1)


def rotor():
    s = 4.0
    thump = pulse(s, 16, 0.011, 0.012)
    slap = pulse(s, 16, 0.0022, 0.012)
    swish = noise(s, band(180, 2400, -0.6)) * (0.25 + thump / thump.max())
    return sat(thump / thump.max() * 2.4 - 0.7 + slap / slap.max() * noise(s, band(500, 5000)) * 0.35 + swish * 0.5, 0.9)


def turbine():
    s = 5.0
    x = sum(a * tone(s, f, rng.random()) for f, a in [(640, 0.7), (1280, 0.5), (3150, 0.7), (3172, 0.5), (4700, 0.22)])
    return x + 0.9 * noise(s, band(220, 6000, -0.35))


def diesel():
    s = 4.0
    fire = pulse(s, 60, 0.0045, 0.05)
    lope = 1 + 0.22 * tone(s, 5) + 0.12 * tone(s, 10, 0.3)
    knock = pulse(s, 60, 0.0009, 0.08)
    return sat((fire / fire.max() * 2.2 - 0.8) * lope + knock / knock.max() * noise(s, band(700, 3600)) * 0.5
               + 0.5 * tone(s, 30) + 0.3 * noise(s, band(90, 700, -0.5)), 1.2)


def tracks():
    s = 4.0
    clank = pulse(s, 22, 0.004, 0.09)
    body = noise(s, band(900, 4200)) * 0.8 + tone(s, 1130) * 0.5 + tone(s, 1710) * 0.4 + tone(s, 2630) * 0.25
    return clank / clank.max() * body * 1.6 + 0.3 * noise(s, band(120, 900, -0.4))


# one-shots -------------------------------------------------------------------------
def flyby():
    s = 4.2
    x = t(s)
    near = np.exp(-((x - 1.35) / 0.55) ** 2)
    tail = np.where(x > 1.35, np.exp(-(x - 1.35) / 1.25), 0)
    hiss = noise(s, band(900, 7000, -0.3)) * near
    roar = noise(s, band(40, 700, -0.5)) * (near * 0.6 + tail * 1.3)
    return fade(sat(hiss * 0.7 + roar + 0.6 * crackle(s, 300) * tail, 0.9), 0.5)


def cannon30():
    s = 0.6
    return fade(sat(noise(s, band(200, 7000, -0.4)) * env(s, 0.0006, 0.028) * 2.6 + boom(s, 210, 70, 0.02, 0.075) * 1.7
                    + noise(s, band(120, 1400, -0.6)) * env(s, 0.004, 0.13) * 0.5, 1.6))


def cannon125():
    s = 3.4
    crack = noise(s, band(300, 9000, -0.4)) * env(s, 0.0006, 0.05) * 2.6
    body = boom(s, 120, 34, 0.05, 0.42) * 2.4
    air = noise(s, band(35, 700, -0.8)) * env(s, 0.006, 0.6) * 1.3
    x = crack + body + air
    return fade(sat(x + delay(x, 0.31, 0.16) + delay(x, 0.62, 0.09), 1.3), 0.6)


def missile():
    s = 3.2
    k = t(s)
    x = noise(s, band(160, 6500, -0.45)) * np.minimum(1, k / 0.05) * (0.3 * np.exp(-k / 1.6) + np.exp(-k / 0.5))
    return fade(sat(x * 1.5 + boom(s, 160, 55, 0.05, 0.12) + 0.4 * crackle(s, 500) * np.exp(-k / 0.9), 1.1), 0.8)


def explosion():
    s = 4.6
    k = t(s)
    x = (noise(s, band(250, 9000, -0.5)) * env(s, 0.0008, 0.09) * 2.4 + boom(s, 95, 26, 0.09, 0.62) * 2.6
         + noise(s, band(28, 520, -0.8)) * env(s, 0.012, 0.95) * 1.7)
    grit = crackle(s, 130, 0.006) * np.exp(-np.abs(k - 0.9) / 0.65) * 0.3
    return fade(sat(x + delay(x, 0.23, 0.2) + grit, 1.4), 1.0)


def explosion_far():
    s = 5.0
    x = noise(s, band(24, 190, -0.7)) * env(s, 0.07, 1.0) * 1.5 + boom(s, 58, 24, 0.2, 0.8)
    return fade(x + delay(x, 0.55, 0.4) + delay(x, 1.2, 0.22), 1.2)


def sonic_boom():
    s = 3.2
    x = noise(s, band(30, 2600, -0.7)) * env(s, 0.0008, 0.07) * 2.4 + boom(s, 70, 24, 0.06, 0.3) * 2.2
    x = x + delay(x, 0.12, 0.9)
    return fade(sat(x + noise(s, band(24, 220, -0.6)) * env(s, 0.15, 0.8) * 0.6, 1.3), 0.7)


def thunder():
    s = 7.0
    k = t(s)
    roll = np.clip(0.55 + 0.55 * noise(s, band(0.4, 3.2)), 0.05, None)
    return fade(sat(noise(s, band(24, 340, -0.75)) * roll * np.minimum(1, k / 0.12) * np.exp(-k / 2.1) * 1.4
                    + noise(s, band(300, 5200, -0.6)) * env(s, 0.004, 0.22), 1.0), 1.6)


def rifle():
    s = 0.7
    x = noise(s, band(500, 11000, -0.35)) * env(s, 0.0004, 0.016) * 2.6 + boom(s, 240, 95, 0.012, 0.045) * 1.3
    return fade(sat(x + delay(x, 0.07, 0.14) + noise(s, band(300, 2600, -0.6)) * env(s, 0.005, 0.12) * 0.28, 1.6))


def glass():
    s = 1.5
    k = t(s)
    x = noise(s, band(2600, 15000)) * env(s, 0.0006, 0.035) * 1.3
    for _ in range(42):
        at, f = rng.exponential(0.2), rng.uniform(2300, 9500)
        g = np.where(k >= at, np.exp(-np.maximum(k - at, 0) / rng.uniform(0.02, 0.09)), 0)
        x += g * np.sin(2 * np.pi * f * k + rng.random() * 6) * rng.uniform(0.08, 0.35)
    return fade(x, 0.2)


# world and cockpit -----------------------------------------------------------------
def wind():
    s = 8.0
    gust = np.clip(1 + 0.42 * noise(s, band(0.15, 0.9)), 0.15, None)
    return noise(s, band(110, 900, -0.7)) * gust + 0.12 * noise(s, band(900, 4200, -0.6)) * gust


def rain():
    s = 6.0
    drops = crackle(s, 900, 0.0012, band(700, 12000))
    return noise(s, band(1200, 9500, -0.25)) * 0.7 + drops * 0.5 + 0.2 * noise(s, band(200, 900))


def birds():
    s = 12.0
    x = np.zeros(int(s * SR))
    for _ in range(16):
        at, f, g = rng.uniform(0, s - 1.3), rng.uniform(2500, 5000), rng.uniform(0.2, 1)
        step, bend = rng.uniform(0.09, 0.17), rng.uniform(-900, 1300)
        for j in range(rng.integers(2, 7)):
            d = rng.uniform(0.05, 0.1)
            k = t(d)
            note = np.sin(2 * np.pi * np.cumsum(f + bend * np.sin(np.pi * k / d)) / SR) * np.sin(np.pi * k / d) ** 1.5
            i = int((at + j * step) * SR)
            x[i:i + note.size] += note * g
    return x + 0.03 * noise(s, band(300, 3000, -0.5))


def radio_static():
    s = 2.0
    gate = np.clip(0.75 + 0.25 * noise(s, band(3, 22)), 0, None)
    return sat(noise(s, band(420, 2900, 0.1)) * gate, 1.4)


def beep(f, on, sec, harm=0.25):
    x = np.zeros(int(sec * SR))
    k = t(on)
    w = np.minimum(1, np.minimum(k, on - k) / 0.004)
    x[:k.size] = (np.sin(2 * np.pi * f * k) + harm * np.sin(6 * np.pi * f * k)) * w
    return x


def rwr_search():
    return beep(1250, 0.09, 0.3)


def rwr_lock():
    return beep(1850, 0.07, 0.12, 0.4)


def stall():
    return beep(620, 0.16, 0.24, 0.5)


# on foot ----------------------------------------------------------------------------------
def step():
    s = 0.16
    return fade(noise(s, band(90, 900, -0.5)) * env(s, 0.002, 0.022) * 1.6 + noise(s, band(1200, 5200, -0.4)) * env(s, 0.004, 0.016) * 0.5, 0.05)


def land():
    s = 0.4
    return fade(boom(s, 130, 48, 0.03, 0.07) * 1.6 + noise(s, band(120, 2200, -0.5)) * env(s, 0.002, 0.045), 0.1)


def jump():
    s = 0.24
    return fade(noise(s, band(300, 3200, -0.5)) * np.sin(np.pi * np.minimum(1, t(s) / 0.2)) ** 2, 0.05)


def slide():
    s = 0.7
    k = t(s)
    return fade(noise(s, band(220, 3600, -0.6)) * np.minimum(1, k / 0.04) * np.exp(-k / 0.32) + 0.25 * crackle(s, 220) * np.exp(-k / 0.25), 0.15)


def clack(f, ring=0.02, body=0.5, sec=0.16):
    """Two pieces of metal meeting: a click with a short ring at f."""
    k = t(sec)
    x = noise(sec, band(900, 9000, -0.2)) * env(sec, 0.0004, 0.005) * 1.4
    for m, g in ((1, 1.0), (2.7, 0.5), (4.3, 0.25)):
        x += g * np.sin(2 * np.pi * f * m * k) * np.exp(-k / ring)
    return x + boom(sec, 260, 120, 0.01, 0.02) * body


def two(a, b, gap):
    n = int(gap * SR)
    x = np.zeros(max(a.size, n + b.size))
    x[:a.size] += a
    x[n:n + b.size] += b
    return x


def click():
    return fade(clack(1900, 0.008, 0.2, 0.08), 0.02)


def mag_out():
    return fade(two(clack(880, 0.016), clack(520, 0.03, 0.8) * 0.8, 0.07), 0.04)


def mag_in():
    return fade(two(clack(640, 0.022, 0.9), clack(1150, 0.018, 0.6) * 1.1, 0.05), 0.04)


def bolt():
    return fade(two(clack(1050, 0.02), clack(760, 0.03, 1.0) * 1.3, 0.11), 0.04)


def shell():
    return fade(clack(1500, 0.026, 0.5), 0.04)


def pump():
    return fade(two(clack(600, 0.03, 1.1) + 0.5 * noise(0.16, band(500, 4200, -0.4)) * env(0.16, 0.03, 0.04), clack(820, 0.028, 1.1) * 1.2, 0.15), 0.05)


def block():
    s = 0.45
    x = boom(s, 190, 70, 0.02, 0.05) * 1.5 + noise(s, band(180, 3000, -0.6)) * env(s, 0.0008, 0.05) * 1.4
    k = t(s)
    for _ in range(9):  # crumbs
        at = rng.uniform(0.04, 0.3)
        x += np.where(k >= at, np.exp(-np.maximum(k - at, 0) / 0.012), 0) * np.sin(2 * np.pi * rng.uniform(300, 1100) * k) * rng.uniform(0.1, 0.35)
    return fade(sat(x, 1.3), 0.1)


# messages -----------------------------------------------------------------------------------
def bell(f, sec, decay, parts=((1, 1.0), (2.0, 0.45), (3.01, 0.22), (4.2, 0.1))):
    k = t(sec)
    return sum(g * np.sin(2 * np.pi * f * m * k) * np.exp(-k * m ** 0.7 / decay) for m, g in parts) * np.minimum(1, k / 0.002)


def notes(seq, sec, decay):
    x = np.zeros(int(sec * SR))
    for at, f in seq:
        i = int(at * SR)
        b = bell(f, sec - at, decay)
        x[i:i + b.size] += b[:x.size - i]
    return x


def hit():
    s = 0.12
    return fade(clack(2400, 0.012, 0.0, s) * 0.7 + bell(1250, s, 0.02), 0.03)


def kill():
    return fade(notes(((0, 659.3), (0.06, 987.8)), 0.5, 0.12), 0.1)


def headshot():
    return fade(notes(((0, 1318.5), (0.05, 1975.5)), 0.6, 0.14) + np.pad(clack(3100, 0.03, 0), (0, int(0.6 * SR) - int(0.16 * SR))) * 0.4, 0.1)


def spawn():
    s = 0.6
    k = t(s)
    rise = np.sin(2 * np.pi * (300 * k + 700 * k ** 2)) * np.sin(np.pi * np.minimum(1, k / 0.5)) ** 2
    return fade(rise * 0.5 + notes(((0.18, 784), (0.28, 1175)), s, 0.12), 0.1)


def count():
    return fade(bell(880, 0.25, 0.05, ((1, 1.0), (2, 0.3))), 0.05)


def capture():
    return fade(notes(((0, 523.3), (0.1, 659.3), (0.2, 784), (0.32, 1046.5)), 1.3, 0.28), 0.3)


def reward():
    return fade(notes(((0, 784), (0.08, 987.8), (0.16, 1174.7), (0.24, 1568), (0.24, 1174.7)), 1.5, 0.34), 0.4)


# music ------------------------------------------------------------------------------------
# The tunes stand in src/client/Music.luau, one number per eighth; here they get real instruments.
MUSIC = (OUT.parent / "src/client/Music.luau").read_text()


def tune(name):
    block = re.search(rf"\t{name} = \{{(.*?)drum = \"([^\"]+)\"", MUSIC, re.S)
    num = {k: float(v) for k, v in re.findall(r"(bpm|root) = (-?\d+)", block[1])}
    def notes(k):
        return [None if x == "X" else int(x) for x in re.search(rf"{k} = \{{ (.*?) \}}", block[1])[1].split(", ")]
    drum = block[2]
    form = re.search(r'form = "(\w+)"', block[1])[1]
    move = [int(x) for x in re.search(r"move = \{ (.*?) \}", block[1])[1].split(", ")]
    one, low = notes("lead"), notes("bass")
    lead, bass, quiet = [], [], []
    for how, up in zip(form, move):  # the rounds one after the other
        octave = {"h": 12, "l": -12}.get(how, 0)
        lead += [None if x is None or how in "dr" else x + up + octave for x in one]
        bass += [None if x is None else x + up for x in low]
        quiet += [how == "r"] * len(one)
    loop = "loop = true" in block[1]
    step = int(30 / num["bpm"] * SR)
    n = step * len(lead)
    out = np.zeros(n + 3 * SR)

    def brass(semi, sec, soft):  # detuned saws through a filter that opens with the attack
        f, k = 220 * 2 ** ((semi + num["root"]) / 12), t(sec)
        x = np.zeros(k.size)
        for d in (0.996, 1.0, 1.005):
            for h in range(1, 13):
                x += np.sin(2 * np.pi * f * d * h * k + h * d) / h * np.exp(-h * (0.12 + 0.3 * np.exp(-k * soft)))
        return x * np.minimum(1, k / 0.02) * np.minimum(1, (sec - k) / 0.12) * np.exp(-k * 0.8)

    def put(at, x, g):
        out[at:at + x.size] += x * g
    for i in range(len(lead)):
        long = 1
        while i + long < len(lead) and lead[i + long] is None and long < 6:
            long += 1
        sec = long * step / SR * 1.05 + 0.1
        if lead[i] is not None:
            put(i * step, brass(lead[i], sec, 9), 0.2)
            put(i * step, brass(lead[i] - 12, sec, 5), 0.1)
        if bass[i] is not None:
            put(i * step, brass(bass[i] - 24, step * 2 / SR, 14), 0.34)
            if i % 8 == 0:  # strings hold the chord under it
                for up in (0, 7, 12):
                    k = t(step * 8 / SR)
                    f = 110 * 2 ** ((bass[i] + up + num["root"]) / 12)
                    pad = sum(np.sin(2 * np.pi * f * h * (k + 0.0009 * np.sin(5 * k + h))) / h ** 1.6 for h in range(1, 8))
                    put(i * step, pad * np.minimum(1, k / 0.12) * np.minimum(1, (k[-1] - k) / 0.15), 0.07)
        d = "." if quiet[i] else drum[i % len(one) % len(drum)]
        k = t(0.34)
        if d == "x":
            put(i * step, np.sin(2 * np.pi * (48 * k + 9 * (1 - np.exp(-k * 28)))) * np.exp(-k * 9), 0.9)
        elif d == "o":
            put(i * step, noise(0.34, band(500, 6500)) * np.exp(-k * 17) + 0.7 * np.sin(2 * np.pi * 190 * k) * np.exp(-k * 24), 0.24)
        elif d == "h":
            put(i * step, noise(0.34, band(7000, 15000)) * np.exp(-k * 60), 0.1)
    if loop:  # the tail of the last bar rings on under the first
        out[:out.size - n] += out[n:]
        return sat(out[:n], 0.9)
    return sat(fade(out, 0.5), 0.9)


def music_menu():
    return tune("menu")


def music_battle():
    return tune("battle")


def music_final():
    return tune("final")


def music_victory():
    return tune("victory")


def music_defeat():
    return tune("defeat")


MUSIC_FILES = {music_menu, music_battle, music_final, music_victory, music_defeat}
LOOPS = {jet_core, jet_whine, afterburner, rotor, turbine, diesel, tracks, wind, rain, birds, radio_static}
SHOTS = {flyby, cannon30, cannon125, missile, explosion, explosion_far, sonic_boom, thunder, rifle, glass, rwr_search, rwr_lock, stall, step, land, jump, slide, click, mag_out, mag_in, bolt, shell, pump, block, hit, kill, headshot, spawn, count, capture, reward}


def main():
    OUT.mkdir(exist_ok=True)
    bad = 0
    for fn in sorted((LOOPS | SHOTS | MUSIC_FILES) if len(sys.argv) < 2 else {f for f in LOOPS | SHOTS | MUSIC_FILES if re.search(sys.argv[1], f.__name__)}, key=lambda f: f.__name__):
        x = fn()
        x = x - x.mean()
        if fn in LOOPS and fn is not birds:  # level the loops: soft-limit peaks until the body is loud enough
            k = 0.2
            x = x / np.std(x)
            while np.std(np.tanh(x * k)) / np.abs(np.tanh(x * k)).max() < 0.3:
                k *= 1.1
            x = np.tanh(x * k)
        x = x / np.abs(x).max() * 0.89
        if not np.isfinite(x).all():
            sys.exit(f"{fn.__name__}: not finite")
        note = ""
        if fn in LOOPS:
            seam, usual = abs(x[0] - x[-1]), np.quantile(np.abs(np.diff(x)), 0.999)
            if seam > usual * 1.5:
                note, bad = f"  SEAM {seam:.3f} vs {usual:.3f}", bad + 1
        path = OUT / f"{fn.__name__}.ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact", str(path)],
                       input=x.astype("<f4").tobytes(), check=True)
        print(f"{fn.__name__:14s} {x.size / SR:5.2f}s  rms {np.sqrt((x ** 2).mean()):.3f}  {path.stat().st_size // 1024:4d} KB{note}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
