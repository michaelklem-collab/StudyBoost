"""Aeroplane parts, food, tools, secrets, creatures, and the things on islands that can be used. Held things are centred on
their middle; everything else stands on z = 0."""
import math
from kit import Model

TAU = 2 * math.pi


def turbine():
    m = Model("turbine")
    m.cyl(22, 54, (0, 0, 0), "Steel", n=22, bevel=3).ring(25, 3, (0, 0, 26), "Brass", n=22, m=6).ring(25, 3, (0, 0, -26), "Brass", n=22, m=6).cyl(6, 66, (0, 0, 0), "Ink", n=12)
    for i in range(10):
        a = i * 36
        m.box((5, 15, 30), (21 * math.cos(math.radians(a)), 21 * math.sin(math.radians(a)), 0), "Orange" if i % 2 else "Grey", 1, (22, 0, a), segs=1)
    return m


def spark_plug():
    m = Model("spark_plug")
    m.cyl(5, 20, (0, 0, 13), "White", 4, n=14).cyl(3, 6, (0, 0, 25), "Steel", n=10).cyl(9, 8, (0, 0, 0), "Steel", n=6, bevel=1).cyl(6, 16, (0, 0, -11), "Brass", n=14).tube([(5, 0, -18), (5, 0, -25), (-2, 0, -25)], 1.6, "Steel", 6)
    return m.ring(6.2, 1, (0, 0, -8), "Steel", n=12, m=5).ring(6.2, 1, (0, 0, -13), "Steel", n=12, m=5).ball(3, (-1, 0, -21), "Screen", n=8)


def fan_blade():
    m = Model("fan_blade")
    return m.flat([(-42, -7), (-30, -12), (10, -13), (40, -8), (45, 2), (36, 11), (-6, 12), (-38, 7)], 6, (0, 0, 0), "Steel", (6, 0, 0), 1.6).box((16, 20, 11), (-38, 0, 0), "Orange", 2).cyl(3, 13, (-38, 0, 0), "Ink", n=8)


def fuel_can():
    m = Model("fuel_can")
    m.box((28, 46, 46), (0, 0, -4), "Red", 5).cyl(5, 9, (0, 15, 22), "Ink", n=12).tube([(0, -18, 18), (0, -16, 27), (0, 2, 27), (0, 4, 18)], 3, "Red", 8)
    for x in (-14.6, 14.6):
        m.box((1.6, 30, 4), (x, 0, -4), "Cream", .5, (40, 0, 0), segs=1).box((1.6, 30, 4), (x, 0, -4), "Cream", .5, (-40, 0, 0), segs=1)
    return m


def wing_panel():
    m = Model("wing_panel")
    m.box((122, 78, 7), (0, 0, 0), "Steel", 2).box((118, 20, 8.4), (0, 22, 0), "Stripe", 1, segs=1)
    for x in range(-54, 55, 18):
        for y in (-34, 34):
            m.ball(2, (x, y, 3.6), "Ink", n=6)
    return m


def wire_coil():
    m = Model("wire_coil")
    for i in range(6):
        m.ring(14, 3, (0, 0, -12 + i * 5), ("Red", "Yellow", "Teal")[i % 3], n=18, m=6)
    return m.cyl(18, 3, (0, 0, -17), "Wood", n=18).cyl(18, 3, (0, 0, 17), "Wood", n=18).cyl(8, 32, (0, 0, 0), "WoodDark", n=12).tube([(15, 0, 12), (24, 6, 8), (26, 12, 0)], 2, "Red", 6)


def nav_computer():
    m = Model("nav_computer")
    m.box((32, 46, 34), (0, 0, 0), "Cream", 4).box((3, 32, 22), (16, 4, 3), "Screen", 1.5, segs=1).slab([(-8, -4), (0, 7), (8, -4), (0, -1)], 2, (18, 4, 3), "Ink").cyl(3, 3, (16.6, -18, 8), "Red", rot=(0, 90, 0), n=10).cyl(3, 3, (16.6, -18, -2), "Yellow", rot=(0, 90, 0), n=10)
    return m.cyl(1, 16, (-8, 14, 24), "Steel", n=6).ball(2.6, (-8, 14, 33), "Red", n=8)


def yoke():
    m = Model("yoke")
    return m.tube([(0, -21, 12), (3, -23, 0), (0, -18, -9), (0, 0, -7), (0, 18, -9), (3, 23, 0), (0, 21, 12)], 3.8, "Ink", 10).ball(8, (1, 0, -6), "Red", (.7, 1, 1), n=14).cyl(3.4, 20, (-10, 0, -7), "Steel", rot=(0, 90, 0), n=10)


def wheel():
    m = Model("wheel")
    return m.ring(20, 10, (0, 0, 0), "Ink", (90, 0, 0), 26, 12).cyl(13, 14, (0, 0, 0), "Steel", rot=(90, 0, 0), n=18).cyl(5, 20, (0, 0, 0), "Orange", rot=(90, 0, 0), n=12).ring(20, 2, (0, 8.6, 0), "White", (90, 0, 0), 26, 5).ring(20, 2, (0, -8.6, 0), "White", (90, 0, 0), 26, 5)


def toolbox():
    m = Model("toolbox")
    return m.box((28, 58, 20), (0, 0, -6), "Red", 3).box((22, 58, 8), (0, 0, 7), "Red", 3).tube([(0, -18, 10), (0, -16, 18), (0, 16, 18), (0, 18, 10)], 2.4, "Ink", 8).box((3, 8, 7), (14, -14, 2), "Brass", 1).box((3, 8, 7), (14, 14, 2), "Brass", 1)


def metal():
    m = Model("metal")
    m.box((50, 30, 3), (0, 0, -3), "Steel", .8, (4, 3, 8), segs=1).box((40, 26, 3), (4, -3, 2), "Grey", .8, (-8, -4, -20), segs=1).tube([(-22, 8, 3), (-4, 12, 9), (20, 4, 6)], 3, "Orange", 8)
    return m.cyl(7, 4, (-10, -8, 5), "Brass", n=6, bevel=.8)


def wood():
    m = Model("wood")
    for i, (y, z, a) in enumerate(((-8, -5, 2), (7, -5, -3), (0, 4, 4))):
        m.box((82 - i * 5, 13, 7), (i * 2, y, z), "Wood" if i % 2 else "WoodDark" if i == 0 else "Card", 1.4, (0, 0, a), segs=1)
    return m.ring(12, 1.6, (-16, 0, -1), "Cream", (0, 90, 0), 14, 5, (.8, 1.3)).ring(12, 1.6, (18, 0, -1), "Cream", (0, 90, 0), 14, 5, (.8, 1.3))


def rope():
    m = Model("rope")
    for i in range(5):
        m.ring(13 - i % 2 * 1.4, 4, (0, 0, -13 + i * 6.4), "Card", n=18, m=7)
    return m.tube([(13, 0, 12), (21, 5, 6), (23, 9, -6), (20, 13, -14)], 3.4, "Card", 7).ring(4.4, 2, (21, 6, 3), "Red", (40, 0, 0), 10, 5)


def fish():
    m = Model("fish")
    m.ball(10, (2, 0, 0), "Teal", (1.9, .62, .95), n=18).ball(9, (4, 0, -2), "Cream", (1.7, .6, .7), n=16).slab([(0, 0), (14, 12), (9, 0), (14, -12)], 3, (-14, 0, 0), "Orange", (0, 0, 90), .6).slab([(-6, 0), (8, 0), (-4, 10)], 2.4, (0, 0, 8), "Orange", (0, 0, 90), .5)
    for s in (-1, 1):
        m.ball(3.4, (14, s * 5, 2.6), "White", n=10).ball(1.7, (15.4, s * 7, 2.6), "Ink", n=8)
    return m.tube([(20, -3, -3), (21.4, 0, -2), (20, 3, -3)], 1, "Ink", 6)  # it isn't pleased


def coconut():
    m = Model("coconut")
    m.ball(13, (0, 0, 0), "WoodDark", n=18)
    for y, z in ((-4, 3), (4, 3), (0, -4)):
        m.ball(2.2, (11.6, y, z), "Ink", (.5, 1, 1), n=8)
    return m.ball(5, (0, 0, 12), "Card", (1, 1, .5), n=8)


def sandwich():
    m = Model("sandwich")
    tri = [(-15, -13), (15, -13), (-15, 13)]
    return m.flat(tri, 4, (0, 0, -5), "Cream", bevel=.8).flat([(-16, -14), (16, -14), (-16, 14)], 1.6, (0, 0, -2), "LeafLight").flat(tri, 2.4, (0, 0, 0), "Pink").flat([(-16, -14), (13, -14), (-16, 11)], 1.4, (0, 0, 2), "Yellow").flat(tri, 4, (0, 0, 5), "Cream", bevel=.8)


def banana():
    m = Model("banana")
    return m.tube([(-14, 0, 5), (-9, 0, -1), (0, 0, -4), (9, 0, -1), (14, 0, 5)], [1.6, 4, 4.6, 4, 1.6], "Yellow", 9).ball(1.8, (-15, 0, 6), "WoodDark", n=6).ball(1.8, (15, 0, 6.4), "WoodDark", n=6)


def banana_peel():
    m = Model("banana_peel")
    for i in range(4):
        a = i * TAU / 4 + .4
        m.tube([(0, 0, 4), (5 * math.cos(a), 5 * math.sin(a), 3), (11 * math.cos(a), 11 * math.sin(a), -3), (15 * math.cos(a), 15 * math.sin(a), -4)], [2, 3.4, 3.2, .8], "Yellow", 7)
    return m.ball(1.8, (0, 0, 6), "WoodDark", n=6)


def pie():
    m = Model("pie")
    m.lathe([(11, -8), (15, 0), (16.4, 1), (15, 2)], (0, 0, 0), "Steel", n=20)
    for i in range(8):
        m.ball(5, (9.4 * math.cos(i * TAU / 8), 9.4 * math.sin(i * TAU / 8), 3), "White", n=8)
    return m.ball(9, (0, 0, 4), "White", (1, 1, .8), n=12).ball(3.4, (0, 0, 12), "Red", n=10)


def coffee():
    m = Model("coffee")
    return m.lathe([(6, -12), (8.4, 9), (9, 10), (8, 10)], (0, 0, 0), "White", n=18).lathe([(9, 10), (9, 12), (6, 13)], (0, 0, 0), "Ink", n=16).lathe([(7, -5), (7.9, 4)], (0, 0, 0), "Stripe", n=18).cyl(1, 16, (3, 2, 15), "Red", rot=(10, 8, 0), n=6)


def medkit():
    m = Model("medkit")
    return m.box((20, 44, 28), (0, 0, -3), "White", 4).box((2, 18, 6), (10, 0, -3), "Red", .6).box((2, 6, 18), (10, 0, -3), "Red", .6).tube([(0, -10, 10), (0, -9, 16), (0, 9, 16), (0, 10, 10)], 2.2, "Red", 8)


def flare():
    m = Model("flare")
    return m.cyl(5, 34, (0, 0, -3), "Red", n=12).cyl(5.4, 6, (0, 0, -6), "White", n=12).cyl(3.4, 6, (0, 0, 16), "Ink", n=10)


def wrench():
    m = Model("wrench")
    return m.box((5, 7, 38), (0, 0, -2), "Steel", 1.6).slab([(-9, 0), (-9, 11), (-4, 15), (-4, 6), (4, 6), (4, 15), (9, 11), (9, 0), (4, -5), (-4, -5)], 6, (0, 0, 18), "Steel", bevel=1).ring(6, 3, (0, 0, -23), "Steel", (0, 90, 0), 14, 6).box((6, 8, 14), (0, 0, -8), "Red", 1.6)


def pillow():
    m = Model("pillow")
    return m.tube([(14, 16, 0), (0, 19, 0), (-12, 11, 0), (-14, 0, 0), (-12, -11, 0), (0, -19, 0), (14, -16, 0)], [6.4, 8, 8, 8, 8, 8, 6.4], "Tint", 12)


def life_jacket():
    m = Model("life_jacket")
    for s in (-1, 1):
        m.box((14, 17, 50), (2, s * 12, -2), "Orange", 6).box((15, 18, 5), (2, s * 12, -8), "White", 1, segs=1)
    return m.box((12, 36, 42), (-5, 0, 2), "Orange", 5).tube([(4, -14, 22), (-6, 0, 30), (4, 14, 22)], 5, "Orange", 8).box((3, 9, 6), (10, 0, -8), "Ink", 1)


def folding_chair():
    m = Model("folding_chair")
    m.box((36, 40, 4), (0, 0, 2), "Tint", 1.6, segs=1).box((4, 40, 20), (-18, 0, 30), "Tint", 1.6, (0, -8, 0), segs=1)
    for s in (-1, 1):
        m.tube([(-22, s * 20, 40), (-14, s * 20, 2), (16, s * 20, -39)], 2, "Steel", 6).tube([(16, s * 20, 2), (-18, s * 20, -39)], 2, "Steel", 6)
    return m


def glow_orb():
    m = Model("glow_orb")
    return m.ball(13, (0, 0, 0), "GlowPurple", n=20).ring(15, 1.6, (0, 0, 0), "Steel", (24, 0, 0), 24, 6).ring(15, 1.6, (0, 0, 0), "Steel", (-66, 20, 0), 24, 6)


def pilot_hat():
    from people import hats
    m = hats()[0]
    m.name = "pilot_hat"
    return m


def map_piece():
    m = Model("map_piece")
    m.flat([(-16, -12), (-4, -14), (8, -10), (17, -13), (15, 0), (17, 9), (6, 13), (-3, 10), (-14, 13), (-17, 2)], 1.4, (0, 0, 0), "Card").flat([(-9, -4), (-2, -8), (4, -3), (2, 4), (-6, 5)], 1.8, (0, 0, .2), "Leaf")
    return m.box((9, 1.6, 1), (9, 5, 1), "Red", 0, (0, 0, 45)).box((9, 1.6, 1), (9, 5, 1), "Red", 0, (0, 0, -45))


def journal():
    m = Model("journal")
    m.box((26, 20, 4), (0, 0, 0), "WoodDark", 1.4).box((24, 19, 3), (1, 0, .4), "Cream", .6, segs=1).box((15, 1, .6), (0, 3, 2.6), "Ink", 0)
    return m.box((18, 11, 1), (0, 0, 2.4), "Card", .2)


def gold_bar():
    m = Model("gold_bar")
    return m.box((34, 17, 13), (0, 0, 0), "Gold", 1.6, taper=.78)


def keycard():
    m = Model("keycard")
    return m.box((25, 17, 1.8), (0, 0, 0), "White", .8).box((25, 4, 2), (0, 5, 0), "Ink", 0).box((7, 7, 2.2), (-6, -3, 0), "Teal", .4).text("0", 6, (5, -3, 1), "Red", 1, (0, -90, 0))


def golden_duck():
    from items import rubber_duck
    m = rubber_duck()
    m.name = "golden_duck"
    m.slots = ["Gold" if s in ("Tint", "TintDark", "Brass") else s for s in m.slots]
    return m


# Things on islands that can be used ---------------------------------------------------------------------------------

def repair_point():
    m = Model("repair_point")
    m.cyl(42, 6, (0, 0, 3), "Yellow", n=24).cyl(34, 7, (0, 0, 4), "Ink", n=24).cyl(5, 130, (-24, 0, 65), "Steel", n=10)
    m.slab([(-34, -24), (34, -24), (34, 24), (-34, 24)], 6, (-20, 0, 132), "Yellow", bevel=2).slab([(-9, 0), (-9, 10), (-4, 14), (-4, 6), (4, 6), (4, 14), (9, 10), (9, 0), (3.4, -5), (3.4, -18), (-3.4, -18), (-3.4, -5)], 8, (-20, 0, 133), "Ink")
    return m


def fuel_port():
    m = Model("fuel_port")
    m.box((46, 64, 96), (0, 0, 48), "Red", 8, segs=1).box((40, 58, 20), (0, 0, 106), "White", 6, segs=1).cyl(15, 6, (22, 0, 76), "Cream", rot=(0, 90, 0), n=20).box((3, 3, 13), (26, 3, 79), "Ink", .5, (30, 0, 0)).cyl(10, 12, (24, 0, 36), "Ink", rot=(0, 90, 0), n=16)
    return m.tube([(0, -32, 60), (0, -48, 40), (6, -50, 90), (10, -40, 104)], 4, "Ink", 8)


def frond(m, at, yaw, long, mat="Leaf", droop=.5):
    a = math.radians(yaw)
    pts = [(at[0] + long * t * math.cos(a), at[1] + long * t * math.sin(a), at[2] + long * (.28 * t - droop * t * t)) for t in (0, .3, .65, 1)]
    for (p, q, w0) in zip(pts, pts[1:], (1, .95, .6)):
        mid = [(u + v) / 2 for u, v in zip(p, q)]
        d = [v - u for u, v in zip(p, q)]
        length = math.sqrt(sum(c * c for c in d))
        m.box((length * 1.1, long * .2 * w0, long * .035), mid, mat, long * .012, (0, -math.degrees(math.asin(d[2] / length)), yaw), segs=1)


def gather_tree():
    m = Model("gather_tree")
    m.cyl(24, 190, (0, 0, 95), "Wood", 17, n=12, bevel=2).cyl(30, 12, (0, 0, 6), "WoodDark", n=12)
    for i in range(4):
        m.ball(56 - i * 4, (26 * math.cos(i * 1.6), 26 * math.sin(i * 1.6), 208 + i * 24), "LeafLight" if i % 2 else "Leaf", (1, 1, .8), n=12)
    m.slab([(-16, -10), (16, -10), (16, 10), (-16, 10)], 4, (24, 0, 110), "Cream", bevel=1).box((3, 22, 3), (27, 0, 112), "Red", .6, (28, 0, 0))
    return m


def gather_scrap():
    m = Model("gather_scrap")
    m.box((104, 78, 30), (0, 0, 15), "Grey", 5, (0, 0, 8), segs=1).box((72, 50, 30), (8, 8, 42), "Steel", 4, (8, -6, -20), segs=1).cyl(20, 20, (-32, -18, 44), "Orange", rot=(70, 0, 30), n=16).ring(22, 6, (34, -26, 40), "Ink", (60, 20, 0), 18, 8)
    return m.tube([(-10, 30, 40), (0, 36, 86), (20, 20, 92)], 5, "Brass", 8).box((40, 5, 34), (-20, 30, 52), "Stripe", 1, (10, 20, 0), segs=1)


def gather_vine():
    m = Model("gather_vine")
    m.box((46, 44, 190), (0, 0, 95), "Rock", 12, segs=1)
    for i in range(7):
        a = i * TAU / 7
        x, y = 27 * math.cos(a), 26 * math.sin(a)
        m.tube([(x * .6, y * .6, 196), (x * 1.1, y * 1.1, 180), (x * 1.2, y * 1.2, 100), (x * 1.1, y * 1.1, 30 + i % 3 * 24)], 4, "Leaf", 6)
        m.ball(9, (x * 1.2, y * 1.2, 70 + i * 37 % 90), "LeafLight", (1, 1, .5), n=8)
    return m.ball(34, (0, 0, 194), "Leaf", (1, 1, .5), n=12)


def crate():
    m = Model("crate")
    m.box((72, 72, 68), (0, 0, 34), "Wood", 2, segs=1)
    for z in (5, 63):
        m.box((80, 80, 10), (0, 0, z), "WoodDark", 2, segs=1)
    for s in (-1, 1):
        m.box((4, 72, 9), (s * 37, 0, 34), "WoodDark", 1, (38 * s, 0, 0), segs=1)
    return m.text("OPEN", 17, (38, 0, 34), "Ink", 4)


def dig_spot():
    m = Model("dig_spot")
    for i in range(7):
        a = i * 1.7
        m.ball(24 - i * 1.4, (20 * math.cos(a), 20 * math.sin(a), 0), "Sand", (1, 1, .42), n=10)
    return m.box((50, 9, 3), (0, 0, 11), "Red", 1, (0, 0, 45), segs=1).box((50, 9, 3), (0, 0, 11), "Red", 1, (0, 0, -45), segs=1)


def campfire():
    m = Model("campfire")
    for i in range(8):
        m.ball(10, (38 * math.cos(i * TAU / 8), 38 * math.sin(i * TAU / 8), 5), "Rock", (1, 1, .8), n=7)
    for i in range(5):
        a = i * 72
        m.cyl(5, 52, (11 * math.cos(math.radians(a)), 11 * math.sin(math.radians(a)), 16), "WoodDark", rot=(0, -52, a), n=8)
    return m.lathe([(2, 8), (17, 20), (12, 40), (1, 66)], (0, 0, 0), "Lava", n=9).lathe([(2, 10), (10, 20), (7, 34), (1, 48)], (3, 0, 0), "Lamp", n=8)


def campfire_set():
    m = campfire()
    m.name = "campfire_set"
    return m


def vault_door():
    m = Model("vault_door")
    m.box((44, 30, 260), (0, -84, 130), "Rock", 9, segs=1).box((44, 30, 260), (0, 84, 130), "Rock", 9, segs=1).box((52, 206, 44), (0, 0, 250), "Rock", 10, segs=1).box((20, 142, 230), (-4, 0, 115), "TealDark", 3, segs=1)
    m.ring(38, 6, (8, 0, 120), "Brass", (0, 90, 0), 26, 8).ball(14, (9, 0, 120), "Lamp", (.6, 1, 1), n=14)
    for i in range(6):
        m.cyl(5, 30, (9, 38 * math.sin(i * TAU / 6), 120 + 38 * math.cos(i * TAU / 6)), "Brass", rot=(-i * 60, 0, 0), n=8)
    return m.ball(7, (28, 0, 250), "Screen", n=10)


def puzzle_pillar():
    m = Model("puzzle_pillar")
    m.box((70, 70, 16), (0, 0, 8), "Rock", 4, segs=1).box((52, 52, 74), (0, 0, 50), "Rock", 6, segs=1).box((66, 66, 14), (0, 0, 94), "Cream", 4, (0, 12, 0), segs=1)
    for i, c in enumerate(("Red", "Yellow", "Teal", "Leaf")):
        m.cyl(8, 6, (-14 + i // 2 * 28, -14 + i % 2 * 28, 104 - i // 2 * 6), c, rot=(0, 12, 0), n=14)
    return m.ring(18, 3, (27, 0, 52), "Brass", (0, 90, 0), 20, 6)


def lab_machine():
    m = Model("lab_machine")
    m.box((170, 290, 60), (0, 0, 30), "White", 8, segs=1).cyl(52, 150, (-14, -76, 130), "Ice", n=22).cyl(56, 14, (-14, -76, 62), "Ink", n=22).cyl(56, 14, (-14, -76, 206), "Ink", n=22).ball(30, (-14, -76, 120), "GlowPurple", n=14)
    m.box((110, 110, 130), (-10, 74, 120), "Steel", 8, segs=1).box((6, 84, 60), (46, 74, 140), "Screen", 3, segs=1).box((30, 84, 12), (58, 74, 92), "Grey", 3, (0, 14, 0), segs=1)
    for i in range(5):
        m.ball(5, (62, 44 + i * 15, 98), ("Red", "Lamp", "Screen")[i % 3], n=8)
    return m.tube([(-14, -76, 212), (-14, -40, 240), (-10, 74, 236), (-10, 74, 186)], 9, "Orange", 10).text("FLIGHT 404", 20, (86, 0, 32), "Red", 2)


def chest():
    m = Model("chest")
    m.box((66, 100, 44), (0, 0, 22), "Wood", 4, segs=1).cyl(33, 100, (0, 0, 44), "WoodDark", rot=(90, 0, 0), n=18, scale=(1, 1, .9))
    for y in (-42, 0, 42):
        m.ring(35, 3.4, (0, y, 44), "Brass", (90, 0, 0), 18, 6, (1, .9)).box((70, 8, 42), (0, y, 21), "Brass", 1, segs=1)
    return m.box((8, 18, 20), (34, 0, 44), "Gold", 3).ball(3.6, (39, 0, 43), "Ink", n=8)


def floor_lever():
    m = Model("floor_lever")
    return m.box((38, 38, 20), (0, 0, 10), "Yellow", 4, segs=1).cyl(5, 92, (0, 0, 62), "Steel", rot=(0, 14, 0), n=10).ball(13, (11, 0, 110), "Red", n=16)


def totem():
    m = Model("totem")
    for i, (c, d) in enumerate((("Terracotta", "Yellow"), ("Teal", "White"), ("Yellow", "Red"))):
        z = 48 + i * 96
        m.box((84 - i * 7, 84 - i * 7, 92), (0, 0, z), c, 10, segs=1)
        for s in (-1, 1):
            m.ball(11, (42 - i * 3.5, s * 19, z + 15), "White", (.5, 1, 1), n=12).ball(5, (46 - i * 3.5, s * 17, z + 15), "Ink", (.5, 1, 1), n=8)
            if i == 2:
                m.box((12, 70, 30), (-4, s * 64, z + 8), d, 5, (s * 22, 0, 0), segs=1)
        m.box((10, 44 - i * 4, 15), (42 - i * 3.5, 0, z - 20), "Ink", 4, segs=1).box((12, 38 - i * 4, 5), (42 - i * 3.5, 0, z - 15), d, 1, segs=1)
    return m.ball(16, (0, 0, 308), "Lamp", n=12)


def flag_pole():
    m = Model("flag_pole")
    m.box((60, 60, 26), (0, 0, 13), "Steel", 4, segs=1).cyl(6, 240, (0, 0, 130), "Steel", n=10).ball(11, (0, 0, 256), "Gold", n=12)
    m.slab([(4, 30), (50, 36), (104, 24), (104, -34), (50, -24), (4, -30)], 3, (0, 0, 216), "Stripe").slab([(40, 6), (74, 4), (74, -8), (40, -6)], 5, (0, 0, 216), "White")
    return m


def beacon():
    m = Model("beacon")
    m.lathe([(36, 0), (34, 10), (20, 24), (17, 80), (28, 96), (30, 100), (10, 102)], (0, 0, 0), "Rock", n=8).ball(14, (0, 0, 118), "GlowPurple", n=16)
    for i in range(4):
        m.box((3, 9, 30), (18 * math.cos(i * TAU / 4), 18 * math.sin(i * TAU / 4), 54), "Screen", 1, (0, 0, i * 90), segs=1)
    return m


# Creatures, facing +X, feet on z = 0 ------------------------------------------------------------------------------

def eyes_on(m, x, y, z, r, mat="White"):
    for s in (-1, 1):
        m.ball(r, (x, s * y, z), mat, (.7, 1, 1.1), n=12).ball(r * .5, (x + r * .55, s * y * .94, z), "Ink", (.6, 1, 1.1), n=10)


def crab():
    m = Model("crab")
    m.ball(70, (0, 0, 74), "Red", (.95, 1.35, .62), n=22).ball(64, (8, 0, 62), "Orange", (.95, 1.25, .5), n=18)
    for s in (-1, 1):
        m.tube([(44, s * 22, 104), (54, s * 24, 138)], 6, "Red", 8).ball(15, (56, s * 24, 148), "White", n=14).ball(7.4, (67, s * 23, 149), "Ink", n=10).box((5, 28, 6), (62, s * 24, 164), "Ink", 2, (s * -24, 0, 0), segs=1)
        m.tube([(30, s * 74, 72), (70, s * 108, 84), (96, s * 92, 104)], [14, 12, 11], "Red", 10).ball(30, (114, s * 84, 120), "Red", (1.2, .7, .85), (0, -24, 0), 14).ball(17, (136, s * 84, 148), "Orange", (1.2, .5, .5), (0, -50, 0), 10).ball(15, (146, s * 84, 118), "Orange", (1.3, .5, .5), (0, 10, 0), 10)
        for i in range(3):
            m.tube([(-30 + i * 24, s * 74, 62), (-44 + i * 34, s * 122, 72), (-50 + i * 38, s * 140, 2)], [9, 8, 3], "Red", 8)
    return m.tube([(70, -14, 62), (76, 0, 68), (70, 14, 62)], 3.4, "Ink", 8)


def monkey():
    m = Model("monkey")
    m.ball(18, (-4, 0, 30), "Wood", (.95, .95, 1.25), n=16).ball(12, (5, 0, 30), "Cream", (.8, .8, 1.2), n=12).ball(17, (4, 0, 62), "Wood", n=18).ball(11, (13, 0, 58), "Cream", (.8, 1.15, .9), n=14)
    for s in (-1, 1):
        m.ball(7.4, (2, s * 17, 64), "Cream", (.5, 1, 1), n=10).tube([(-4, s * 16, 42), (10, s * 24, 32), (20, s * 20, 42)], [5, 4.4, 4], "Wood", 8).ball(5, (22, s * 20, 44), "Cream", n=8).tube([(-6, s * 10, 16), (2, s * 14, 4)], 5, "Wood", 8).ball(6, (7, s * 14, 4), "Cream", (1.5, 1, .7), n=8)
    eyes_on(m, 17, 5.4, 66, 4.4)
    return m.tube([(16, -6, 54), (20, 0, 52), (16, 6, 54)], 1.4, "Ink", 6).tube([(-20, 0, 24), (-36, 0, 26), (-40, 0, 44), (-32, 0, 54), (-27, 0, 47)], 3, "Wood", 8)


def penguin():
    m = Model("penguin")
    m.ball(21, (-2, 0, 30), "Ink", (.95, 1, 1.35), n=18).ball(18, (4, 0, 27), "White", (.95, .9, 1.3), n=16).ball(16, (0, 0, 62), "Ink", n=16).ball(8, (9, 0, 58), "White", (.8, 1.3, .9), n=12).cyl(5, 13, (18, 0, 59), "Orange", .6, rot=(0, 90, 0), n=10)
    eyes_on(m, 13, 5.6, 65, 3.6)
    for s in (-1, 1):
        m.ball(8, (-2, s * 22, 34), "Ink", (.5, .5, 2), (s * 24, 0, 0), 10).ball(8, (6, s * 9, 3), "Orange", (1.4, 1, .4), n=10)
    return m.box((3, 16, 7), (20, 0, 42), "Red", 2, segs=1)  # bow tie


def boar():
    m = Model("boar")
    m.ball(27, (-6, 0, 36), "WoodDark", (1.45, .9, .95), n=18).ball(20, (28, 0, 38), "WoodDark", (1, .95, .95), n=16).cyl(9, 14, (48, 0, 33), "Pink", 8, rot=(0, 90, 0), n=14)
    for s in (-1, 1):
        m.ball(2, (55.6, s * 3.4, 34), "Ink", n=6).tube([(42, s * 9, 27), (50, s * 13, 30), (52, s * 12, 40)], [3, 2.4, .6], "White", 8).box((5, 13, 14), (22, s * 13, 58), "WoodDark", 2, (s * 24, -20, 0), taper=.3)
        for x in (-28, 14):
            m.cyl(7, 20, (x, s * 12, 10), "WoodDark", 5, n=10).cyl(6, 5, (x, s * 12, 2.5), "Ink", n=10)
    eyes_on(m, 42, 8, 46, 4)
    for i in range(6):
        m.box((12, 4, 15), (-34 + i * 11, 0, 62 - abs(i - 2) * 2), "Ink", 1, (0, -24, 0), taper=.2, segs=1)
    return m.tube([(-44, 0, 40), (-52, 2, 46), (-50, 5, 52), (-46, 2, 49)], 2, "WoodDark", 6)


def blob():
    m = Model("blob")
    m.ball(28, (0, 0, 24), "Alien", (1, 1, .92), n=20).ball(9, (18, 0, 34), "White", (.8, 1.2, 1.2), n=14).ball(4.6, (25, 0, 34), "Ink", (.7, 1, 1), n=10)
    for s in (-1, 1):
        m.tube([(0, s * 9, 48), (4, s * 15, 62)], 2.4, "Alien", 6).ball(5, (4, s * 15, 65), "GlowPurple", n=10).ball(9, (9, s * 15, 4), "Alien", (1.4, 1, .6), n=10)
    return m.tube([(24, -8, 18), (28, 0, 14), (24, 8, 18)], 2, "Ink", 6)


def gremlin():
    m = Model("gremlin")
    m.ball(16, (-2, 0, 24), "Leaf", (.95, .95, 1.2), n=16).ball(19, (4, 0, 52), "Leaf", (1, 1.1, .9), n=18).ball(6, (21, 0, 49), "Leaf", (1.3, .8, .8), n=10)
    eyes_on(m, 17, 8, 57, 6.4, "Yellow")
    for s in (-1, 1):
        m.ball(14, (-4, s * 27, 60), "LeafLight", (.25, 1.4, .8), (s * 24, 0, 0), 12).tube([(-2, s * 14, 32), (12, s * 20, 22), (22, s * 13, 30)], [4, 3.6, 3], "Leaf", 8).tube([(-4, s * 8, 12), (0, s * 11, 3)], 4.6, "Leaf", 8).ball(6, (6, s * 11, 3), "Leaf", (1.6, 1, .6), n=8)
    for y in (-6, -2, 2, 6):
        m.box((2, 3, 4), (21, y, 41.4), "White", .4, taper=.3)
    return m.tube([(24, 13, 30), (34, 9, 42)], 2.4, "Steel", 6).box((14, 26, 5), (-2, 0, 30), "Orange", 2, (0, 20, 0), segs=1)


def shade():
    """Comes out at night. It only wants a hug."""
    m = Model("shade")
    m.lathe([(34, 0), (36, 6), (28, 40), (24, 80), (16, 108), (4, 118)], (0, 0, 0), "Night", n=18)
    for i in range(8):
        m.ball(10, (31 * math.cos(i * TAU / 8), 31 * math.sin(i * TAU / 8), 5), "Night", (1, 1, 1.3), n=8)
    for s in (-1, 1):
        m.ball(8, (20, s * 9, 88), "Alarm", (.6, 1, 1.3), n=12).tube([(6, s * 22, 70), (30, s * 34, 66), (46, s * 28, 76)], [7, 6, 4], "Night", 8)
        for k in (-1, 0, 1):
            m.tube([(46, s * 28, 76), (56, s * 28 + k * 5, 78 + k * 3)], [3, .8], "Night", 6)
    return m.tube([(23, -10, 70), (26, -4, 65), (26, 4, 65), (23, 10, 70)], 2, "Alarm", 6)


def chicken(name="chicken", hat=False):
    m = Model(name)
    m.ball(13, (-2, 0, 19), "White", (1.2, .95, .95), n=12).ball(7.6, (10, 0, 33), "White", (1, 1, 1.15), n=12).cyl(3, 7, (19, 0, 33), "Orange", .4, rot=(0, 90, 0), n=8).ball(2.4, (17, 0, 28), "Red", (.8, 1, 1.5), n=6)
    for i in range(3):
        m.ball(2.8, (14 - i * 4, 0, 41.5 + (i == 1)), "Red", (1, .6, 1.2), n=6)
        m.ball(5, (-17, (i - 1) * 4, 27), "White", (1, .5, 1.3), (0, -30, 0), 8)
    for s in (-1, 1):
        m.ball(1.7, (15.4, s * 4.6, 35), "Ink", n=6).ball(7.4, (-3, s * 11.6, 20), "Cream", (1.3, .4, .9), n=8).tube([(-1, s * 5, 9), (0, s * 5, 1), (5, s * 5, 1)], 1.3, "Orange", 5)
    if hat:
        m.lathe([(8, 0), (8.4, 1), (8, 3), (11, 6), (10, 8), (2, 9)], (9, 0, 40), "Ink", n=16).ring(8.3, .9, (9, 0, 42), "Gold", n=16, m=5).ball(6, (15, 0, 40.6), "Ink", (1.1, 1.2, .18), n=10)
    return m


def cow():
    m = Model("cow")
    m.ball(44, (-10, 0, 84), "White", (1.5, .95, .9), n=18).ball(24, (64, 0, 108), "White", (1, .9, 1), n=16).ball(17, (80, 0, 98), "Pink", (.9, 1.05, .75), n=14)
    for x, y, z, r in ((-30, 30, 104, 20), (10, -32, 98, 17), (-50, -22, 82, 18), (0, 8, 122, 16)):
        m.ball(r, (x, y, z), "Ink", (1.1, .6 if abs(y) > 15 else 1, .8 if abs(y) > 15 else .35), n=10)
    eyes_on(m, 80, 12, 116, 6)
    for s in (-1, 1):
        m.ball(10, (56, s * 26, 116), "Ink", (.5, 1.4, .8), n=10).tube([(58, s * 12, 126), (60, s * 17, 142)], [4, 1], "Cream", 8)
        for x in (-52, 30):
            m.cyl(9, 58, (x, s * 22, 29), "White", 8, n=10).cyl(10, 12, (x, s * 22, 6), "Ink", n=10)
    return m.ball(15, (-16, 0, 50), "Pink", (1, 1, .7), n=10)


def big_beast():
    """Enormous, furry, and delighted to see you. Its back is a trampoline."""
    m = Model("big_beast")
    m.ball(250, (0, 0, 190), "Fur", (1.05, .98, .92), n=26).ball(190, (90, 0, 170), "Pink", (.95, .9, .85), n=22)
    for s in (-1, 1):
        m.ball(44, (206, s * 76, 300), "White", (.7, 1, 1.1), n=18).ball(21, (232, s * 70, 302), "Ink", (.6, 1, 1.1), n=12).ball(80, (150, s * 140, 46), "Fur", (1.3, .9, .6), n=16).ball(64, (110, s * 226, 190), "Fur", (.8, .6, 1.5), (s * 22, 0, 0), 14)
        m.lathe([(34, 0), (28, 40), (4, 110)], (-10, s * 130, 380), "Cream", (s * 26, 0, 0), 14)
        for k in range(3):
            m.ball(16, (236, s * (100 + k * 34), 38), "Cream", n=10)
    m.tube([(266, -74, 230), (284, -30, 206), (286, 30, 206), (266, 74, 230)], 9, "Ink", 10)
    for y in (-34, 34):
        m.box((12, 24, 30), (284, y, 198), "White", 4, taper=.5)
    for i in range(18):
        a, b = i * 2.4, .3 + i % 5 * .16
        m.ball(36, (-20 + 230 * math.cos(a) * math.sin(b), 220 * math.sin(a) * math.sin(b), 190 + 220 * math.cos(b)), "Fur", (1, 1, 1.2), n=8)
    return m


def drinks_trolley():
    m = Model("drinks_trolley")
    m.box((78, 46, 84), (0, 0, 54), "Steel", 4, segs=1).box((84, 52, 7), (0, 0, 98), "White", 3, segs=1).box((2, 40, 60), (40, 0, 54), "Stripe", 1, segs=1)
    for i in range(6):
        m.cyl(4, 18, (-26 + i % 3 * 24, -10 + i // 3 * 20, 110), ("Red", "Leaf", "Teal", "Orange")[i % 4], n=8)
    for x in (-30, 30):
        for y in (-18, 18):
            m.cyl(6, 5, (x, y, 6), "Ink", rot=(90, 0, 0), n=10)
    return m


ALL = [turbine, spark_plug, fan_blade, fuel_can, wing_panel, wire_coil, nav_computer, yoke, wheel, toolbox, metal, wood, rope, fish, coconut, sandwich, banana, banana_peel, pie, coffee, medkit, flare, wrench, pillow, life_jacket, folding_chair, glow_orb, pilot_hat,
       map_piece, journal, gold_bar, keycard, golden_duck, repair_point, fuel_port, gather_tree, gather_scrap, gather_vine, crate, dig_spot, campfire, campfire_set, vault_door, puzzle_pillar, lab_machine, chest, floor_lever, totem, flag_pole, beacon,
       crab, monkey, penguin, boar, blob, gremlin, shade, chicken, lambda: chicken("chicken_captain", True), cow, big_beast, drinks_trolley]
