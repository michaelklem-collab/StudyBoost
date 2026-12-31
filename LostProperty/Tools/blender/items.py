"""Lost objects. Each is centred on its collision shape, whose half sizes are in LPCatalog.cpp."""
import math
from mathutils import Matrix
from kit import Model


def arc(cy, cz, r, a, b, n=10, x=0):
    return [(x, cy + r * math.cos(math.radians(a + (b - a) * i / n)), cz + r * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


def face(m, x, y, z, size=1, gap=5):
    """Two dot eyes. A few objects have them, to suggest they know what they're doing."""
    for s in (-1, 1):
        m.ball(2.6 * size, (x, y + s * gap, z), "White", (.6, 1, 1.15), n=14).ball(1.4 * size, (x + 1.3 * size, y + s * gap * .92, z), "Ink", (.6, 1, 1.1), n=10)


def rubber_duck():
    m = Model("rubber_duck")
    m.ball(15, (-1, 0, -5), "Tint", (1.08, .98, .78)).ball(6, (-15, 0, 1), "Tint", (1.1, .8, .7), (0, 35, 0))
    m.ball(10.5, (5, 0, 9), "Tint")
    m.ball(5, (15.5, 0, 7), "Orange", (1.2, 1.15, .34)).ball(4.4, (14.5, 0, 5), "Orange", (1.1, 1, .3))
    for s in (-1, 1):
        m.ball(8, (-3, s * 12.5, -3), "Tint", (1.15, .35, .7), (0, 18, 0))
        m.ball(2.7, (12, s * 5, 12.5), "White", (.6, 1, 1.2)).ball(1.5, (13.4, s * 4.9, 12.8), "Ink", (.6, 1, 1.2))
    return m


def case(name, w, d, h, trim):
    m = Model(name)
    m.base = Matrix.Translation((0, 0, -2.5))
    m.box((w, d, h), (0, 0, 0), "Tint", 4, segs=3)
    for x in (-w * .28, w * .28):
        m.box((4, d + 1.4, h + 1.4), (x, 0, 0), trim, 1.5)
        m.box((5.4, 2.4, 4.6), (x, -d / 2 - .8, h * .24), "Brass", .7).box((5.4, 2.4, 4.6), (x, d / 2 + .8, h * .24), "Brass", .7)
    m.tube([(x, 0, h / 2 + z) for x, z in ((-8, 0), (-7.5, 4), (-5, 5.8), (5, 5.8), (7.5, 4), (8, 0))], 1.6, "Ink")
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                m.ball(4.2, (x * (w / 2 - 2), y * (d / 2 - 2), z * (h / 2 - 2)), trim, n=10)
    return m


def suitcase():
    m = case("suitcase", 64, 25, 45, "TealDark")
    for x, y, r, c in ((-14, 0, 5.5, "Cream"), (13, 2, 4.6, "Orange")):
        m.cyl(r, .8, (x, -13.2, -4), c, rot=(90, 0, 0), bevel=.2)
    m.box((9, .8, 6), (1, -13.2, 5), "Pink", .3, (0, 12, 0))
    return m


def suitcase_open():
    """The top half, swung up, with the contents making a bid for freedom."""
    m = Model("suitcase_open")
    m.base = Matrix.Translation((0, 0, 6))
    m.box((62, 22, 5), (0, 0, 15), "Cream", 2)
    m.box((64, 6, 26), (0, 14, 27), "Tint", 2.5, (-14, 0, 0))
    m.ball(7, (-16, -2, 18), "Pink", (1.4, 1, .6)).ball(6, (4, 2, 18), "Teal", (1.6, 1, .6))
    m.tube([(16, -4, 18), (19, -8, 25), (24, -11, 23), (27, -13, 14)], 3, "Orange").cyl(4, 5, (20, 5, 19), "White")
    return m


def briefcase():
    m = Model("briefcase")
    m.box((55, 17, 36), (0, 0, -1), "Tint", 3, segs=3).box((56, 18, 2.4), (0, 0, 6), "Ink", .8)
    for x in (-17, 17):
        m.box((7, 2, 6), (x, -9, 6), "Brass", .7).box((7, 2, 6), (x, 9, 6), "Brass", .7)
    m.tube([(x, 0, 17 + z) for x, z in ((-8, -1), (-7.5, 4), (-5, 5.5), (5, 5.5), (7.5, 4), (8, -1))], 1.7, "Ink")
    return m


def shifty_box():
    m = Model("shifty_box")
    m.box((45, 45, 40), (0, 0, 0), "Tint", 2).box((46, 9, 41), (0, 0, 0), "Cream", 1)
    for s in (-1, 1):  # drawn-on eyebrows, one of them unsure
        m.box((1.2, 9, 2.6), (23, s * 11, 10 + (3 if s > 0 else 0)), "Ink", .5, (s * -14, 0, 0))
        m.cyl(4.6, 1.4, (22.8, s * 11, 2), "White", rot=(0, 90, 0), bevel=.3).cyl(2.2, 1.4, (23.6, s * 11 + 1.4, 2), "Ink", rot=(0, 90, 0), bevel=.3)
    m.tube([(23.2, -6, -8), (23.2, -2, -6.5), (23.2, 2, -8.5), (23.2, 7, -6.5)], .9, "Ink", 6)
    m.text("?", 20, (0, 23.4, 0), "Ink", 1, (0, 0, 90)).text("?", 20, (0, -23.4, 0), "Ink", 1, (0, 0, -90))
    return m


def umbrella(open_=False):
    m = Model("umbrella_open" if open_ else "umbrella")
    m.tube([(0, 0, 44), (0, 0, -34), (0, 1.5, -39), (0, 5, -43), (0, 9.5, -43), (0, 12, -39)], 1.6, "Wood")
    m.cyl(1.4, 5, (0, 0, 46), "Brass", r2=.4)
    if not open_:
        m.lathe([(1.8, -22), (5.5, -18), (7.4, -8), (6.4, 10), (4, 28), (1.8, 41)], (0, 0, 0), "Tint", n=8).cyl(6.3, 2.4, (0, 0, 2), "Cream", n=16)
        return m
    n, bm_pts = 8, []
    for k in range(n):  # canopy, one billowing panel at a time
        a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m2 = "Tint" if k % 2 else "Cream"
        import bmesh
        for flip in (False, True):
            bm = bmesh.new()
            rows = []
            for i in range(7):
                t = i / 6
                r, z = 50 * math.sin(t * 1.35) / math.sin(1.35), 40 - 26 * t ** 2.1
                rows.append([bm.verts.new((r * (1 - .1 * math.sin(math.pi * s) * t) * math.cos(a + (b - a) * s), r * (1 - .1 * math.sin(math.pi * s) * t) * math.sin(a + (b - a) * s), z + 4 * math.sin(math.pi * s) * t - (.5 if flip else 0))) for s in (0, .25, .5, .75, 1)])
            for r0, r1 in zip(rows, rows[1:]):
                for i in range(4):
                    f = (r0[i], r1[i], r1[i + 1], r0[i + 1])
                    bm.faces.new(reversed(f) if flip else f)
            m._add(bm, m2, Matrix.Identity(4))
        m.tube([(0, 0, 12), (28 * math.cos(a), 28 * math.sin(a), 29)], .5, "Steel", 5)
    return m


def toy_robot():
    m = Model("toy_robot")
    m.box((18, 21, 17), (0, 0, -3), "Tint", 2.5).box((15, 18, 13), (0, 0, 13), "Steel", 2.5)
    face(m, 7.6, 0, 14, 1.15, 4.2)
    m.box((1.2, 8, 1.6), (7.8, 0, 8.6), "Ink", .4).box((1.2, 12, 7), (9.2, 0, -2), "Cream", .5)
    for i, c in enumerate(("Alarm", "Brass", "Screen")):
        m.cyl(1.4, 1.4, (10, -3.6 + 3.6 * i, -2), c, rot=(0, 90, 0), bevel=.3, n=10)
    for s in (-1, 1):
        m.box((9, 7, 9), (1, s * 5.6, -15.5), "Steel", 1.6).tube([(0, s * 10, 1), (2, s * 13, -3), (6, s * 13, -6)], 2, "Steel", 8).ball(3, (7, s * 13, -7), "Tint", n=10)
        m.cyl(2, 2.5, (0, s * 9.8, 13), "Brass", rot=(90, 0, 0), n=10)
    m.cyl(.7, 5, (0, 0, 21), "Ink", n=6).ball(1.9, (0, 0, 23.5), "Alarm", n=10)
    return m


def clock():
    m = Model("clock")
    m.cyl(16, 19, (-3, 0, -.5), "Tint", rot=(0, 90, 0), bevel=3, n=32).cyl(13.2, 1, (6.6, 0, -.5), "Cream", rot=(0, 90, 0), bevel=.3, n=32).ring(14, 1.2, (6.6, 0, -.5), "Brass", (0, 90, 0), 32)
    for h in range(12):
        a = math.radians(h * 30)
        m.box((.8, 1.4, 3 if h % 3 == 0 else 1.6), (7.2, 11 * math.sin(a), -.5 + 11 * math.cos(a)), "Ink", .2, (-h * 30, 0, 0))
    m.box((.9, 1.6, 9), (7.7, 2.6, 2.6), "Ink", .3, (-38, 0, 0)).box((.9, 1.3, 11), (7.9, -3.8, 1.6), "Terracotta", .3, (62, 0, 0)).ball(1.5, (8, 0, -.5), "Ink", n=10)
    for s in (-1, 1):
        m.ball(5, (0, s * 9, 14.4), "Brass", (1, 1, .7), (s * -28, 0, 0), 14).tube([(0, s * 8, -13), (0, s * 11, -17)], 1.7, "Ink", 8)
    m.cyl(1, 4, (0, 0, 17.5), "Ink", n=8).box((3, 7, 2), (0, 0, 19), "Ink", .6)
    return m


def bag(small=False):
    m = Model("bag_small" if small else "bag")
    k = .5 if small else 1
    m.lathe([(17, -20), (20.5, -17), (21.5, -6), (18, 8), (15, 13), (15.6, 15)], (0, 0, 0), "Tint", n=20, scale=(1.08 * k, .66 * k, k))
    m.ring(15.2 * k, 1.5 * k, (0, 0, 14.6 * k), "TintDark", scale=(1.08, .68))
    m.box((12 * k, 2 * k, 11 * k), (0, -13.4 * k, -6 * k), "TintDark", 1 * k, (6, 0, 0)).ball(1.4 * k, (0, -14.8 * k, -2.5 * k), "Brass", n=8)
    for y in (-6, 6):
        m.tube([(x * k, y * k, z * k) for x, z in ((-9, 11), (-9, 20), (-6, 24), (0, 25.5), (6, 24), (9, 20), (9, 11))], 1.3 * k, "Ink", 8)
    if not small:
        for x, y, c in ((-6, 1, "Teal"), (5, -1, "Pink"), (0, 4, "Cream")):
            m.ball(5.6, (x, y, 14), c, (1, .8, .8), n=12).ring(2.6, .6, (x, y, 19), "Ink", (90, 0, 0), 12, 6)
    return m


def vase():
    m = Model("vase")
    m.lathe([(7, -25), (8, -23.5), (11, -14), (12.8, -5), (11.6, 4), (7, 12), (5.4, 17), (6.2, 21), (9, 24.4), (8, 25), (5, 21)], (0, 0, 0), "Tint", n=28)
    m.lathe([(12.6, -9), (13.1, -7), (13.1, -3), (12.7, -1)], (0, 0, 0), "Cream", n=28)
    for s in (-1, 1):
        m.tube([(0, s * 6, 18), (0, s * 12, 17), (0, s * 14, 11), (0, s * 11, 5)], 1.4, "Brass", 8)
        m.ball(2.7, (12.2, s * 4.2, -3), "White", (.6, 1, 1.4), n=12).ball(1.1, (13.7, s * 4, -4.2), "Ink", (.6, 1, 1.2), n=8)
        m.box((1, 4.4, 1.2), (12.2, s * 4.6, 2.4), "Ink", .4, (s * 24, 0, 0))
    m.tube([(12.9, -2.6, -11), (13.1, -1, -9.8), (13.1, 1, -9.8), (12.9, 2.6, -11)], .5, "Ink", 6)
    return m


def magnet():
    m = Model("magnet")
    m.tube(arc(0, 3, 12.5, 180, 0, 14), 6.4, "Tint", 14)
    for s in (-1, 1):
        m.cyl(6.4, 13, (0, s * 12.5, -3.5), "Tint", bevel=.1, n=14).cyl(6.6, 8.5, (0, s * 12.5, -14), "Steel", bevel=.8, n=14)
        m.tube([(0, s * 21, -8), (0, s * 23.5, -12), (0, s * 20.5, -14), (0, s * 23, -19)], .8, "Brass", 6)
    face(m, 6.2, 0, 14.5, .9, 4)
    return m


def slime_jar():
    m = Model("slime_jar")
    m.lathe([(11, -20), (13, -18), (13.4, 6), (12, 9)], (0, 0, 0), "Ice", n=24).lathe([(13.45, -19), (13.7, -17), (13.8, -2), (13.45, 0)], (0, 0, 0), "Slime", n=24)
    m.cyl(12.6, 7, (0, 0, 13), "Tint", bevel=1.2, n=24).ring(12.4, 1.1, (0, 0, 9.6), "TintDark")
    for a, z, r in ((20, -5, 3), (100, 2, 2.4), (170, -9, 2.8), (240, 1, 3), (310, -4, 2.2)):
        x, y = 13 * math.cos(math.radians(a)), 13 * math.sin(math.radians(a))
        m.tube([(x, y, 9.5), (x * 1.06, y * 1.06, z), (x * 1.06, y * 1.06, z - 4)], [1.4, 1.5, r], "Slime", 8).ball(r, (x * 1.06, y * 1.06, z - 4), "Slime", n=10)
    m.cyl(6, .7, (0, 0, 16.8), "Cream", bevel=.2)
    m.ball(2.2, (13.4, -3.5, -9), "White", (.5, 1, 1), n=10).ball(1.8, (13.4, 3.5, -7.5), "White", (.5, 1, 1), n=10).ball(1.1, (14.4, -3.5, -9), "Ink", (.5, 1, 1), n=8).ball(.9, (14.3, 3.5, -7.5), "Ink", (.5, 1, 1), n=8)
    return m


def snow_globe():
    m = Model("snow_globe")
    m.lathe([(13, -15), (13.6, -13.5), (12, -8), (9.5, -6.5)], (0, 0, 0), "Tint", n=24).cyl(12.4, 1.6, (0, 0, -9), "Brass", n=24)
    m.ball(12.2, (0, 0, 3), "Ice", n=26).ball(12.35, (0, 0, 2.6), "White", (1, 1, .55), (0, 0, 0), 26).box((8, 7, 9), (7.6, 0, 6), "Terracotta", .6)
    m.box((8.4, 6.2, 6.2), (7.6, 0, 10.4), "White", .6, (45, 0, 0)).box((1, 2.4, 4), (11.8, 0, 4.4), "Ink", .3)
    for y, z in ((-7, 5), (7.4, 4.4)):
        m.cyl(3.2, 7, (8, y, z + 1.5), "Leaf", r2=.3, n=10)
    return m


def trumpet():
    m = Model("trumpet")
    m.tube([(-31, 0, 4), (12, 0, 4), (20, 0, 4), (24, 0, 4), (31, 0, 4)], [1.7, 1.7, 3, 5.6, 10.5], "Tint", 20)
    m.ring(10.4, .8, (31, 0, 4), "Brass", (0, 90, 0)).cyl(8.2, .8, (31, 0, 4), "Ink", rot=(0, 90, 0), bevel=0)
    m.tube([(-14, 0, 4), (-18, 0, 2), (-19, 0, -2), (-17, 0, -5), (10, 0, -5), (13, 0, -3), (13.5, 0, 1), (11, 0, 4)], 1.6, "Tint", 10)
    for x in (-8, -2, 4):
        m.cyl(2.5, 13, (x, 0, -.5), "Brass", n=12).cyl(1, 4, (x, 0, 7.6), "Steel", n=8).cyl(2, 1.2, (x, 0, 9.8), "Cream", n=10, bevel=.3)
    m.cyl(3, 3, (-31.5, 0, 4), "Steel", r2=1.6, rot=(0, 90, 0), n=14)
    return m


def bowling_ball():
    m = Model("bowling_ball")
    m.ball(16, mat="Tint", n=30)
    for y, z in ((-3, 9), (3, 9), (0, 2.6)):
        m.ball(2.3, (14.4 if z < 5 else 12.2, y, z), "Ink", (.8, 1, 1), (0, -28, 0), 12)
    m.ring(15.9, .5, (0, 0, 0), "Cream", (18, 24, 0), 36, 6)
    return m


def teapot():
    m = Model("teapot")
    m.lathe([(9, -14), (12, -12), (15, -4), (14, 4), (9, 9), (8, 10)], (0, 0, 0), "Tint", n=26).ring(10, 1.2, (0, 0, -13.4), "Brass")
    m.lathe([(8.6, 9.4), (8, 11.4), (3, 13.4), (2, 13.6)], (0, 0, 0), "TintDark", n=24).ball(2.4, (0, 0, 15.6), "Brass", n=12)
    m.tube([(12, 0, -5), (17, 0, -3), (19, 0, 2), (23, 0, 7)], [4.4, 3.2, 2.4, 1.9], "Tint", 12).cyl(1.3, .8, (23.2, 0, 7.4), "Ink", rot=(0, 35, 0), bevel=0, n=10)
    m.tube([(-11, 0, 6), (-18, 0, 8), (-21, 0, 3), (-19, 0, -4), (-13, 0, -7)], 1.7, "Brass", 10)
    for a in range(0, 360, 45):
        m.ball(1.7, (15 * math.cos(math.radians(a)), 15 * math.sin(math.radians(a)), -2), "Cream", (.5, .5, 1), n=8)
    return m


def birdcage():
    m = Model("birdcage")
    m.cyl(19, 5, (0, 0, -28), "Tint", n=28, bevel=1.2).ring(18, 1, (0, 0, -8), "Brass", n=28).ring(18, 1, (0, 0, 8), "Brass", n=28)
    for k in range(14):
        a = 2 * math.pi * k / 14
        m.tube([(r * math.cos(a), r * math.sin(a), z) for r, z in ((18, -26), (18, 9), (16, 18), (10, 24.5), (2, 27))], .65, "Brass", 6)
    m.cyl(4, 3, (0, 0, 27), "Tint", n=14).ring(4, .9, (0, 0, 32), "Brass", (90, 0, 0), 16)
    m.tube([(0, -9, 0), (0, 9, 0)], 1, "Wood", 8).tube([(0, -7, 0), (0, -7, 21)], .35, "Ink", 5).tube([(0, 7, 0), (0, 7, 21)], .35, "Ink", 5)
    m.ball(1.6, (3, -4, -24), "Pink", (1, .5, .3), n=8)
    return m


def cactus():
    m = Model("cactus")
    m.lathe([(9, -24), (10, -23), (12.6, -11), (13.6, -10.6), (13.6, -7.4), (12.4, -7)], (0, 0, 0), "Tint", n=22).cyl(11.6, 1.6, (0, 0, -7.4), "WoodDark", bevel=.3)
    m.tube([(0, 0, -8), (0, 0, 6), (0, 0, 14), (0, 0, 18.5), (0, 0, 20.5)], [6.6, 7.4, 6.6, 4.4, .8], "Leaf", 14)
    m.tube([(0, 5, 0), (0, 11, 1), (0, 13.5, 5), (0, 13.5, 11), (0, 13.5, 13)], [3, 3.2, 3.4, 2.8, .5], "Leaf", 10).tube([(0, -5, 5), (0, -10, 6), (0, -12, 9), (0, -12, 14), (0, -12, 16)], [2.6, 2.8, 3, 2.4, .5], "Leaf", 10)
    for k in range(26):
        a, z = k * 2.4, -5 + k * .85
        r = 7 if z < 10 else 5.8
        m.cyl(.45, 3.4, (r * math.cos(a) * 1.12, r * math.sin(a) * 1.12, z), "Cream", r2=.02, bevel=0, n=5, rot=(0, 90, math.degrees(a)))
    for a in range(0, 360, 60):
        m.ball(2.3, (3 * math.cos(math.radians(a)), 3 * math.sin(math.radians(a)), 21), "Pink", (1, 1, .6), n=8)
    m.ball(1.6, (0, 0, 22.2), "Brass", n=8)
    face(m, 6.7, 0, 5, .8, 3)
    return m


def boot():
    m = Model("boot")
    m.tube([(-7, 0, 15), (-7, 0, 4), (-6, 0, -5), (-5, 0, -8)], [7.2, 6.6, 7, 7.4], "Tint", 16).ball(8.4, (6, 0, -8.6), "Tint", (1.35, .92, .82), n=18)
    m.box((34, 16, 4), (0, 0, -15), "Ink", 1.8).box((9, 15, 5), (-11, 0, -13), "Ink", 1.4).ring(7.2, 1.7, (-7, 0, 15), "Cream", n=20)
    for i in range(4):
        m.tube([(-1.6 + i * 1.6, -4.4, 9 - i * 4), (.4 + i * 2, 0, 8.4 - i * 4), (-1.6 + i * 1.6, 4.4, 9 - i * 4)], .8, "Cream", 6)
    m.tube([(-15, 0, 9), (-18, 0, 13), (-14, 0, 17)], .9, "Brass", 6).ball(5.4, (-7, 0, 15.4), "Ink", (1, 1, .2), n=14)
    return m


def parcel():
    m = Model("parcel")
    m.box((40, 40, 34), (0, 0, 0), "Card", 3.4, segs=3).box((41, 2.4, 35), (0, 3, 0), "Terracotta", .8).box((2.4, 41, 35), (-4, 0, 0), "Terracotta", .8)
    for s in (-1, 1):
        m.tube([(-4, 3, 17), (-4 + 4 * s, 3 + 6 * s, 22), (-4 + 9 * s, 3 + 5 * s, 20), (-4, 3, 17.6)], 1, "Terracotta", 6)
    m.box((14, 9, .8), (10, -10, 17.2), "Cream", .3, (0, 0, 12)).text("?", 22, (20.4, 0, 0), "WoodDark", .8)
    return m


def bits_box():
    m = Model("bits_box")
    m.box((36, 30, 3), (0, 0, -13), "Card", .8)
    for x, y, sx, sy, r in ((17, 0, 2, 30, (0, 8, 0)), (-17, 0, 2, 30, (0, -8, 0)), (0, 14, 36, 2, (-8, 0, 0)), (0, -14, 36, 2, (8, 0, 0))):
        m.box((sx, sy, 16), (x, y, -6), "Card", .6, r)
    for i in range(16):
        a, r = i * 2.4, 3 + i * .62
        m.box((7 + i % 3 * 2, 5 + i % 4, 1.6), (r * math.cos(a), r * math.sin(a) * .8, -8 + i % 5 * 2.6), ("Tint", "Tint", "TintDark", "Cream")[i % 4], .3, (i * 37, i * 53, i * 71))
    m.text("SORRY", 8.5, (19.2, 0, -6), "Ink", .8, (0, 8, 0))
    return m


def slime_puddle():
    m = Model("slime_puddle", 70)
    pts = [((40 + 9 * math.sin(3 * a) + 5 * math.sin(5 * a + 1)) * math.cos(a), (40 + 9 * math.sin(3 * a) + 5 * math.sin(5 * a + 1)) * math.sin(a)) for a in (2 * math.pi * i / 40 for i in range(40))]
    m.slab(pts, 2.4, (0, 0, .6), "Slime", (0, -90, 0), .9)
    for x, y, r in ((8, 12, 5), (-14, -6, 7), (15, -15, 4), (-6, 20, 3)):
        m.ball(r, (x, y, 1.4), "Slime", (1, 1, .4), n=12)
    return m


def gnome():
    m = Model("gnome")
    m.lathe([(9, -27), (13.4, -26), (14, -20), (12.6, -10), (9, -2), (6, 1)], (0, 0, 0), "Tint", n=24).cyl(13.6, 3, (0, 0, -14), "Ink", bevel=.6, n=24).box((2.4, 6, 4.6), (13.4, 0, -14), "Brass", .7)
    for s in (-1, 1):
        m.ball(4.6, (9, s * 6, -24.6), "WoodDark", (1.5, 1, .7), n=14)
        m.tube([(0, s * 10, -4), (5, s * 13, -9), (10, s * 8, -10)], [3.2, 3, 2.6], "Tint", 10).ball(3, (11, s * 6, -10), "Pink", n=12)
    m.ball(8.4, (0, 0, 5), "Pink", n=22)
    m.tube([(5, 0, 2), (9, 0, -3), (9.6, 0, -9), (8, 0, -14)], [6.4, 6, 4, .5], "White", 14).ball(4, (5.4, 4, 1.6), "White", (1, 1.2, .7), n=12).ball(4, (5.4, -4, 1.6), "White", (1, 1.2, .7), n=12)
    m.ball(2.7, (9.6, 0, 4.6), "Terracotta", n=12)
    m.lathe([(9.4, 7), (9.8, 8.6), (7.4, 14), (4.4, 21), (1, 28)], (0, 0, 0), "Tint", n=22)
    for s in (-1, 1):  # caught looking somewhere else
        m.ball(2.3, (7.2, s * 3.6, 7.2), "White", (.6, 1, 1.1), n=12).ball(1.2, (8.5, s * 3.6 + 1, 7.4), "Ink", (.6, 1, 1.1), n=8)
    return m


def boomerang():
    m = Model("boomerang")
    m.base = Matrix.Translation((-2, 0, 0))
    bend = [(-13, -24), (-3, -16), (7, -7), (11, 0), (7, 7), (-3, 16), (-13, 24)]
    out, inn = [], []
    for i, (x, y) in enumerate(bend):
        a, b = bend[max(0, i - 1)], bend[min(len(bend) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy)
        w = 3.2 if i in (0, 6) else 5.4
        out.append((x + dy / n * w, y - dx / n * w))
        inn.append((x - dy / n * w, y + dx / n * w))
    # A slab lies in the YZ plane, so turn it onto its back.
    m.slab([(y, x) for x, y in out + inn[::-1]], 9, (0, 0, 0), "Tint", (0, 90, 0), 2.4)
    for s in (-1, 1):
        m.box((13, 3.4, 9.6), (5, s * 18, 0), "Cream", .6, (0, 0, s * -48)).box((13, 1.8, 9.6), (3, s * 14, 0), "Ink", .5, (0, 0, s * -48))
        m.ball(2.7, (10, s * 3.6, 4.4), "White", (1, 1, .6), n=12).ball(1.4, (10.6, s * 3.6, 5.5), "Ink", (1, 1, .5), n=8)
    return m


def extinguisher():
    m = Model("extinguisher")
    m.lathe([(10, -29), (11.6, -27.6), (11.8, 8), (10, 14), (5, 17.6), (4, 19)], (0, 0, 0), "Tint", n=26).ring(11.6, .9, (0, 0, -25), "Ink", n=26)
    m.lathe([(11.95, -14), (12.05, -13.5), (12.05, 2.5), (11.95, 3)], (0, 0, 0), "Cream", n=26).text("OW", 9, (12.1, 0, -5.4), "Terracotta", .8)
    m.cyl(3.4, 5, (0, 0, 20.4), "Steel", n=14).box((15, 4, 2.6), (3, 0, 24), "Ink", 1).box((15, 4, 2.4), (3.4, 0, 29), "Alarm", 1, (0, -12, 0)).cyl(1.8, 1.4, (4, 3, 20.6), "White", rot=(90, 0, 0), n=12)
    m.tube([(0, -3, 20.5), (0, -10, 21), (0, -14.5, 15), (0, -15, 4), (3, -14.4, -4), (7, -13, -7)], 1.7, "Ink", 10).cyl(2, 7, (9, -12, -9), "Ink", r2=3.4, rot=(0, 130, 0), n=14)
    return m


def party_ball():
    """Mirror tiles, each its own flat face, in the object's colour and white."""
    m = Model("party_ball", 12)
    m.ball(15.4, (0, 0, -1), "TintDark", n=24)
    rows = 9
    for i in range(rows):
        lat = math.pi * (i + .5) / rows
        n = max(4, round(20 * math.sin(lat)))
        for k in range(n):
            a = 2 * math.pi * (k + .5 * (i % 2)) / n
            w = 2 * math.pi * 16 * math.sin(lat) / n * .88
            m.box((1.6, w, 4.7), (15.8 * math.sin(lat) * math.cos(a), 15.8 * math.sin(lat) * math.sin(a), 15.8 * math.cos(lat) - 1), ("Tint", "White", "Tint", "Steel")[(i * 3 + k) % 4], .3, (0, math.degrees(lat) - 90, math.degrees(a)), 1)
    m.cyl(3.4, 3.2, (0, 0, 16), "Brass", n=14).ring(2.4, .7, (0, 0, 19), "Brass", (90, 0, 0), 14, 6)
    return m


# Things that fly off other things. Small, and cheap enough to have dozens.
def bit_shard():
    return Model("bit_shard", 10).slab([(-4, -3), (3.4, -4), (1.4, 5)], 1.4, mat="Tint")


def bit_star():
    return Model("bit_star", 10).slab([((6 if i % 2 == 0 else 2.6) * math.sin(math.pi * i / 5), (6 if i % 2 == 0 else 2.6) * math.cos(math.pi * i / 5)) for i in range(10)], 2, mat="Brass")


def bit_puff():
    m = Model("bit_puff")
    for x, y, z, r in ((0, 0, 0, 6), (5, 2, 1, 4), (-4, 3, 2, 4.4), (0, -5, 1, 4), (1, 1, 5, 4)):
        m.ball(r, (x, y, z), "Cream", n=10)
    return m


def bit_confetti():
    return Model("bit_confetti", 10).box((.5, 3, 4.6), mat="Tint", bevel=0)


def bit_line():
    """A dash, pointing up."""
    return Model("bit_line").box((1.4, 2.4, 15), mat="White", bevel=.6, taper=.5, segs=1)


def bit_coin():
    return Model("bit_coin").cyl(4.6, 1.6, mat="Brass", rot=(0, 90, 0), bevel=.4, n=14).box((2, 1.4, 4.6), mat="Ink", bevel=.2, segs=1)


def bit_note():
    m = Model("bit_note").ball(3, (0, -3, -5), "Ink", (.6, 1.25, .9), (18, 0, 0), 12)
    return m.box((1.2, 1.2, 14), (0, .3, 1.6), "Ink", .3, segs=1).tube([(0, .3, 8.4), (0, 3, 6), (0, 5, 3)], [1.6, 1.2, .3], "Ink", 6)


def pointer():
    """Hangs over whatever wants attention next."""
    m = Model("pointer", 20)
    m.slab([(-5, 20), (5, 20), (5, 4), (14, 4), (0, -16), (-14, 4), (-5, 4)], 8, mat="Alarm", bevel=1.6)
    return m


ALL = [rubber_duck, suitcase, suitcase_open, briefcase, shifty_box, umbrella, lambda: umbrella(True), toy_robot, clock, bag, lambda: bag(True), vase, magnet, slime_jar,
       snow_globe, trumpet, bowling_ball, teapot, birdcage, cactus, boot, gnome, boomerang, extinguisher, party_ball, parcel, bits_box, slime_puddle,
       bit_shard, bit_star, bit_puff, bit_confetti, bit_line, bit_coin, bit_note, pointer]
