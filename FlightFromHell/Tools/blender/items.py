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


def briefcase():
    m = Model("briefcase")
    m.box((55, 17, 36), (0, 0, -1), "Tint", 3, segs=3).box((56, 18, 2.4), (0, 0, 6), "Ink", .8)
    for x in (-17, 17):
        m.box((7, 2, 6), (x, -9, 6), "Brass", .7).box((7, 2, 6), (x, 9, 6), "Brass", .7)
    m.tube([(x, 0, 17 + z) for x, z in ((-8, -1), (-7.5, 4), (-5, 5.5), (5, 5.5), (7.5, 4), (8, -1))], 1.7, "Ink")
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


ALL = [rubber_duck, suitcase, briefcase, umbrella, trumpet, bowling_ball, teapot, cactus, boot, gnome, extinguisher, party_ball, bit_shard, bit_star, bit_puff, bit_confetti, bit_line, bit_coin, bit_note, pointer]
