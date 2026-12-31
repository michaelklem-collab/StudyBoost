"""Adds the words, grades the pictures and joins everything into the film.

Usage: python cut.py pictures_dir sound.wav out.mp4 [--small] [--still=shot:seconds,... folder]
"""
import math, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from plan import BAR, BEAT, FPS, timeline

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "../../Content/LostProperty/Fonts")
W, H = 1920, 1080
INK, CREAM, TEAL, RED, GOLD = (43, 45, 66), (255, 244, 222), (20, 104, 110), (222, 62, 58), (255, 201, 60)
SHOTS, TOTAL = timeline()
_fonts, _art = {}, {}


def font(size, body=False):
    k = (size, body)
    if k not in _fonts:
        _fonts[k] = ImageFont.truetype(os.path.join(FONTS, "Nunito-ExtraBold.ttf" if body else "LilitaOne-Regular.ttf"), size)
    return _fonts[k]


def art(key, make):
    if key not in _art:
        _art[key] = make()
    return _art[key]


def words(text, size, fill=CREAM, edge=INK, drop=True):
    """Chunky lettering with an outline and a solid shadow."""
    def make():
        f, o = font(size), max(4, size // 13)
        l, t, r, b = f.getbbox(text, stroke_width=o)
        im = Image.new("RGBA", (r - l + 2 * o, b - t + 3 * o), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        if drop:
            d.text((o - l + o * .3, o - t + o * 1.1), text, font=f, fill=edge, stroke_width=o, stroke_fill=edge)
        d.text((o - l, o - t), text, font=f, fill=fill, stroke_width=o, stroke_fill=edge)
        return im
    return art(("w", text, size, fill, edge), make)


def wrap(text, f, width):
    lines, line = [], ""
    for w in text.split():
        if f.getlength((line + " " + w).strip()) > width:
            lines, line = lines + [line], w
        else:
            line = (line + " " + w).strip()
    return lines + [line]


def bubble(name, text, shown, width, size=52, tail=-1):
    """A speech card like the ones in the game. shown is how many letters have been spoken."""
    f, n = font(size, True), font(int(size * .72))
    lines = wrap(text, f, width)
    lh, px, py = int(size * 1.28), int(size * .8), int(size * .72)
    w = int(max(max(f.getlength(l) for l in lines), n.getlength(name) + 40)) + 2 * px
    h = lh * len(lines) + 2 * py
    def make():
        im = Image.new("RGBA", (w + 100, h + 110), (0, 0, 0, 0))
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle((50, 58, 50 + w, 58 + h), 40, fill=(20, 16, 40, 130))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12)))
        d = ImageDraw.Draw(im)
        if tail:
            x = 50 if tail < 0 else 50 + w
            d.polygon([(x + 34 * tail, 50 + h * .72), (x + 30 * -tail, 50 + h * .45), (x + 30 * -tail, 50 + h * .8)], fill=CREAM)
        d.rounded_rectangle((50, 46, 50 + w, 46 + h), 40, fill=CREAM)
        tw = n.getlength(name) + 44
        d.rounded_rectangle((84, 14, 84 + tw, 14 + size * 1.12), 18, fill=TEAL)
        d.text((84 + 22, 14 + size * .56), name, font=n, fill=CREAM, anchor="lm")
        return im
    im = art(("b", name, text, size, tail), make).copy()
    d, left = ImageDraw.Draw(im), shown
    for i, l in enumerate(lines):
        if left > 0:
            d.text((50 + px, 46 + py + i * lh + lh * .5 + size * .1), l[:int(left)], font=f, fill=INK, anchor="lm")
        left -= len(l) + 1
    return im


def paste(base, im, cx, cy, scale=1., turn=0., alpha=1.):
    if alpha <= 0 or scale <= .02:
        return
    if abs(scale - 1) > .002:
        im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    if abs(turn) > .05:
        im = im.rotate(turn, Image.BICUBIC, expand=True)
    if alpha < 1:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda a: int(a * alpha)))
    base.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)), im)


def pop(q): return 0 if q <= 0 else 1 - math.exp(-13 * q) * math.cos(21 * q)
def smooth(x): x = max(0., min(1., x)); return x * x * (3 - 2 * x)


def slam(im, t, text, cx, cy, size, at=0., turn=-3., fill=CREAM, until=9.):
    """Words that hit the screen on the beat."""
    q = t - at
    if q < 0 or t > until:
        return
    k = 1 + .75 * math.exp(-16 * q) * math.cos(19 * q) + q * .018
    paste(im, words(text, size, fill), cx, cy, k, turn + 5 * math.exp(-12 * q), min(1, q * 14))


def say(im, t, name, text, cx, cy, at, speed=26, width=640, until=9., size=52, tail=-1):
    q = t - at
    if q < 0 or t > until:
        return
    paste(im, bubble(name, text, q * speed, width, size, tail), cx, cy, .55 + .45 * pop(q), 0, min(1, q * 12))


def caption(im, t, text, at, until, cy=930, size=66):
    a = smooth((t - at) / .35) * (1 - smooth((t - until) / .3))
    if a > 0:
        paste(im, words(text, size), W / 2, cy + 14 * (1 - smooth((t - at) / .5)), 1, 0, a)


def ring(im, t, at, x, y, size=520, colour=CREAM):
    """Cartoon noise lines around something loud."""
    q = t - at
    if not 0 <= q < .34:
        return
    d, k = ImageDraw.Draw(im), 1 - (1 - q / .34) ** 2
    for i in range(14):
        a = i / 14 * 2 * math.pi + .2
        r0, r1 = size * (.42 + .42 * k), size * (.55 + .5 * k + .07 * (i % 2))
        d.line([(x + r0 * math.cos(a), y + r0 * .8 * math.sin(a)), (x + r1 * math.cos(a), y + r1 * .8 * math.sin(a))], fill=colour, width=max(1, int(17 * (1 - k) + 2)))


def overlay(im, shot, t):
    if shot == "train":
        caption(im, t, "Every day, people leave things on trains.", .9, 3.1)
    elif shot == "belt":
        caption(im, t, "Some of the things are a bit much.", .35, 2.45)
    elif shot == "ask":
        say(im, t, "Mrs. Applethwaite", "Hello dear. I've lost something.", 1360, 300, .35, 32, 620, 1.8)
        say(im, t, "Mrs. Applethwaite", "It ticks. It's fine. It's always ticked.", 1360, 300, 1.9, 23, 620)
    elif shot == "office":
        slam(im, t, "YOU WORK HERE NOW.", 960, 895, 138, BAR, -2)
    elif shot == "shake":
        slam(im, t, "SHAKE IT.", 1460, 905, 176, 0)
    elif shot == "poke":
        slam(im, t, "POKE IT.", 1440, 905, 176, 0)
        ring(im, t, 2 * BEAT, 640, 640)
    elif shot == "weigh":
        slam(im, t, "WEIGH IT.", 900, 150, 170, 0)
        for i, n in enumerate(("6 kg", "31 kg", "240 kg")):
            slam(im, t, n, 1085 + 20 * i, 470 - 30 * i, 74 + 22 * i, (i + 1) * BEAT, 6, GOLD, (i + 2) * BEAT - .02 if i < 2 else 9)
    elif shot == "give":
        slam(im, t, "GIVE IT BACK.", 960, 935, 160, 0)
    elif shot == "wrong":
        slam(im, t, "TO THE RIGHT PERSON.", 960, 965, 124, 0, -2, CREAM)
        say(im, t, "Mr. Sterling-Hoop", "Unacceptable. And also wrong.", 1400, 215, 1.0, 26, 600)
    elif shot == "dark":
        say(im, t, "Station announcement", "We're expecting a brief darkness.", 960, 250, .12, 34, 900, 1.72, 52, 0)
    elif shot == "overdrive":
        slam(im, t, "THINGS", 960, 860, 190, 0, -4, GOLD)
    elif shot == "umbrella":
        slam(im, t, "GET", 1420, 850, 230, 0, 4, GOLD)
    elif shot == "gravity":
        slam(im, t, "OUT OF HAND.", 960, 880, 190, 0, -3, GOLD, BAR * 1.05)
        say(im, t, "Station announcement", "Please hold on to something. Anything.", 960, 905, BAR * 1.12, 34, 1200, 9, 56, 0)
    elif shot == "shelf":
        say(im, t, "Station announcement", "That creaking is a shelf.", 960, 175, .6, 38, 1100, 1.62, 56, 0)
    elif shot == "sorry":
        say(im, t, "Mrs. Applethwaite", "That isn't it, but it's lovely to see it.", 1420, 300, 1.65, 29, 620)
    elif shot == "team":
        slam(im, t, "1–4 PLAYERS", 960, 128, 170, BAR, -2, CREAM)
        slam(im, t, "ONLINE CO-OP", 960, 960, 130, BAR + 2 * BEAT, 2, GOLD)
    elif shot == "title":
        caption(im, t, "A co-op comedy about other people's things", 1.0, 9, 392, 58)
        a = smooth((t - 1.9) / .4)
        if a:
            paste(im, words("In development", 46, CREAM), 960, 1030, 1, 0, a)
    elif shot == "ghost":
        say(im, t, "A Gentleman", "I am a living person and I have lost an object.", 1370, 290, .5, 23, 640)
        a = smooth((t - 3.35) / .3)
        if a:
            paste(im, words("Animated with the game's own models. Not gameplay footage.", 30, CREAM), 960, 1042, 1, 0, a * .92)


def grade(a, shot):
    """A little more colour and contrast, and darker corners."""
    a = a.astype(np.float32) / 255
    grey = (a @ np.array([.3, .59, .11], np.float32))[..., None]
    a = grey + (a - grey) * (1.16 if shot != "ghost" else 1.05)
    a = a + .10 * (a - .5) * (1 - np.abs(2 * a - 1))
    a = np.clip(a * 1.045, 0, 1) * VIGNETTE * np.array([1.012, 1.0, .985], np.float32)
    return (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)


_y, _x = np.mgrid[0:H, 0:W].astype(np.float32)
VIGNETTE = (1 - .20 * np.clip((((_x / W - .5) * 1.75) ** 2 + ((_y / H - .5) * 1.6) ** 2), 0, 1.6) ** 1.4)[..., None]


def picture(folder, shot, f):
    p = SHOTS[shot]
    path = os.path.join(folder, shot, f"{f - f % p['step']:04}.png")
    im = Image.open(path).convert("RGB").resize((W, H), Image.LANCZOS)
    if "--small" not in sys.argv:
        im = im.filter(ImageFilter.UnsharpMask(1.4, 55, 2))
    a = grade(np.asarray(im), shot)
    t = f / FPS
    if shot == "train" and t < .8:
        a = (a * smooth(t / .8)).astype(np.uint8)
    if shot == "ghost" and t > 3.85:
        a = (a * (1 - smooth((t - 3.85) / .33))).astype(np.uint8)
    if shot in ("office", "overdrive", "title") and f < 3:  # a flash on the big hits
        a = (a + (255 - a) * [.75, .4, .15][f]).astype(np.uint8)
    im = Image.fromarray(a)
    overlay(im, shot, t)
    return im


def one(job): return picture(*job).tobytes()


if __name__ == "__main__":
    folder, sound, out = sys.argv[1:4]
    still = [a[8:] for a in sys.argv if a.startswith("--still=")]
    if still:
        for s in still[0].split(","):
            shot, t = s.split(":")
            picture(folder, shot, min(SHOTS[shot]["frames"] - 1, int(float(t) * FPS))).save(os.path.join(out, f"{shot}_{t}.png"))
        sys.exit()
    small = "--small" in sys.argv
    enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", sound,
                            *(["-vf", "scale=960:-2"] if small else []), "-c:v", "libx264", "-preset", "veryfast" if small else "slow", "-crf", "26" if small else "17", "-pix_fmt", "yuv420p",
                            "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
    from concurrent.futures import ProcessPoolExecutor
    jobs = [(folder, k, f) for k, v in SHOTS.items() for f in range(v["frames"])]
    with ProcessPoolExecutor(4) as pool:
        for data in pool.map(one, jobs, chunksize=6):
            enc.stdin.write(data)
    enc.stdin.close()
    sys.exit(enc.wait())
