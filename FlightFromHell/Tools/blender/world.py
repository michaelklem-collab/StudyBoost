"""Islands: what grows, what's been built, what's underground, and what the sky's made of. Sizes match Core/FFIsland.cpp,
where the game's +Y is this file's -Y. Everything stands on z = 0."""
import math
import random
from kit import Model
from parts import frond, TAU


def ring(r, n, wobble=0, seed=1):
    d = random.Random(seed)
    return [(r * (1 + wobble * d.uniform(-1, 1)) * math.cos(TAU * i / n), r * (1 + wobble * d.uniform(-1, 1)) * math.sin(TAU * i / n)) for i in range(n)]


def island_ground():
    m = Model("island_ground", 60)
    m.lathe([(12500, -900), (10600, -300), (9700, -100), (9000, -4), (8700, 0)], (0, 0, 0), "Sand", n=56)
    m.flat(ring(7700, 40, .045, 4), 6, (0, 0, 0), "Grass").flat(ring(3300, 26, .06, 9), 8, (0, 0, 0), "Sand")
    d = random.Random(3)
    for i in range(70):
        a, r = d.uniform(0, TAU), d.uniform(2800, 8500)
        m.ball(d.uniform(24, 60), (r * math.cos(a), r * math.sin(a), 0), "Rock" if i % 3 else "Grass", (1, 1, .3), n=6)
    return m


def sea():
    m = Model("sea", 80)
    m.cyl(60000, 20, (0, 0, -10), "Sea", n=48, bevel=0)
    d = random.Random(8)
    for i in range(90):
        a, r = d.uniform(0, TAU), 11000 + 34000 * d.random()
        m.ball(d.uniform(200, 700), (r * math.cos(a), r * math.sin(a), 2), "White", (1, .12, .02), (0, 0, d.uniform(0, 180)), 8)
    return m


# Growing things -----------------------------------------------------------------------------------------------------

def palm(name="palm", lean=40):
    m = Model(name)
    pts = [(lean * (i / 6) ** 1.7, 0, 62 * i) for i in range(7)]
    m.tube(pts, [26, 21, 19, 17, 16, 15, 14], "Wood", 9)
    for p in pts[1:6]:
        m.ring(20, 3, p, "WoodDark", n=10, m=5)
    top = (pts[-1][0], 0, pts[-1][2])
    for i in range(8):
        frond(m, top, i * 45 + 10, 190 - i % 2 * 30, "Leaf" if i % 2 else "LeafLight", .75)
    for i in range(3):
        m.ball(14, (top[0] + 17 * math.cos(i * 2.1), 17 * math.sin(i * 2.1), top[2] - 12), "WoodDark", n=10)
    return m


def flower_bush():
    m = Model("flower_bush")
    for i in range(4):
        m.ball(40, (30 * math.cos(i * 1.6), 30 * math.sin(i * 1.6), 26), "Leaf" if i % 2 else "LeafLight", (1, 1, .9), n=9)
    for i in range(9):
        a = i * 2.4
        m.ball(9, (54 * math.cos(a), 54 * math.sin(a), 34 + i * 29 % 30), ("Pink", "Yellow", "Red")[i % 3], n=7)
    return m


def conifer(name, leaf, snow):
    m = Model(name)
    m.cyl(18, 80, (0, 0, 40), "WoodDark", n=9)
    for i in range(4):
        r = 104 - i * 23
        m.lathe([(r, 0), (r * .96, 12), (r * .3, 92), (2, 110)], (0, 0, 62 + i * 66), leaf, n=11)
        if snow:
            m.lathe([(r * .74, 33), (r * .32, 95), (2, 115)], (0, 0, 62 + i * 66), "White", n=11)
    return m


def bush(name="bush", leaf="Leaf", other="LeafLight"):
    m = Model(name)
    for i in range(4):
        m.ball(38, (28 * math.cos(i * 1.6), 28 * math.sin(i * 1.6), 24), leaf if i % 2 else other, (1, 1, .9), n=9)
    return m


def barrier():
    m = Model("barrier")
    m.box((44, 190, 70), (0, 0, 35), "Rock", 12, taper=.6, segs=1).box((30, 180, 14), (0, 0, 66), "Yellow", 3, segs=1)
    for y in (-60, 0, 60):
        m.box((32, 26, 15), (0, y, 66), "Ink", 3, segs=1)
    return m


def jungle_tree():
    m = Model("jungle_tree")
    m.cyl(36, 360, (0, 0, 180), "WoodDark", 24, n=10)
    for i in range(5):
        m.box((90, 18, 70), (36 * math.cos(i * 1.26), 36 * math.sin(i * 1.26), 30), "WoodDark", 6, (0, 34, math.degrees(i * 1.26)), taper=.5, segs=1)
    for i in range(6):
        m.ball(108 - i * 6, (80 * math.cos(i * 1.1), 80 * math.sin(i * 1.1), 370 + i % 3 * 60), "Leaf" if i % 2 else "LeafLight", (1, 1, .62), n=11)
    for i in range(4):
        x, y = 104 * math.cos(i * 1.7), 104 * math.sin(i * 1.7)
        m.tube([(x, y, 360), (x + 8, y, 250), (x, y + 6, 170 + i * 30)], 4, "LeafLight", 5)
    return m


def giant_mushroom():
    m = Model("giant_mushroom")
    m.cyl(34, 210, (0, 0, 105), "Cream", 24, n=12).lathe([(40, -16), (128, -8), (134, 6), (104, 60), (48, 88), (2, 94)], (0, 0, 205), "Red", n=18)
    for i in range(7):
        a = i * .9
        m.ball(18 - i % 3 * 3, (94 * math.cos(a), 94 * math.sin(a), 264 - i % 2 * 10), "White", (1, 1, .5), n=8)
    return m.ring(50, 10, (0, 0, 180), "Cream", n=14, m=6)


def fern():
    m = Model("fern")
    for i in range(7):
        frond(m, (0, 0, 8), i * 51, 105, "Leaf" if i % 2 else "LeafLight", .45)
    return m


def dead_tree():
    m = Model("dead_tree")
    m.tube([(0, 0, 0), (6, 0, 100), (-10, 4, 210), (14, 0, 320)], [26, 19, 13, 3], "Ink", 8).tube([(2, 0, 120), (66, 20, 200), (92, 20, 290)], [11, 8, 2], "Ink", 7).tube([(-6, 2, 180), (-70, -24, 250), (-76, -40, 320)], [9, 6, 2], "Ink", 7)
    return m.ball(20, (0, 0, 4), "Lava", (2, 2, .3), n=9)


def lava_rock():
    m = Model("lava_rock")
    m.ball(58, (0, 0, 26), "Rock", (1, .95, .95), n=7).ball(36, (40, 30, 14), "Rock", n=7)
    for i in range(4):
        m.ball(15, (46 * math.cos(i * 1.6 + .4), 44 * math.sin(i * 1.6 + .4), 38 + i % 2 * 16), "Lava", n=6)
    return m


def ember_bush():
    return bush("ember_bush", "Terracotta", "Orange")


def ice_spike():
    m = Model("ice_spike")
    for x, y, h, r, t in ((0, 0, 270, 46, 0), (44, 16, 150, 30, 14), (-36, 30, 180, 30, -12), (-8, -44, 120, 26, 4)):
        m.cyl(r, h, (x, y, h / 2 - 6), "Ice", 1, 0, (t / 2, t, 0), 6)
    return m


def snow_mound():
    m = Model("snow_mound")
    return m.ball(70, (0, 0, 0), "White", (1.1, 1, .5), n=10).ball(44, (50, 20, 0), "White", (1, 1, .5), n=9)


def saguaro():
    m = Model("saguaro")
    m.cyl(32, 250, (0, 0, 122), "Leaf", 27, n=12).ball(28, (0, 0, 244), "Leaf", n=12)
    for s, z in ((-1, 100), (1, 140)):
        m.tube([(0, s * 20, z), (0, s * 72, z + 6), (0, s * 82, z + 40), (0, s * 82, z + 100)], [16, 17, 17, 15], "Leaf", 10).ball(15, (0, s * 82, z + 100), "Leaf", n=9)
    return m.ball(13, (0, 0, 272), "Pink", n=8).ball(8, (0, 82, 218 + 30), "Pink", n=8)


def desert_arch():
    m = Model("desert_arch")
    m.box((74, 74, 190), (0, 0, 95), "Rock", 14, taper=.8, segs=1).box((96, 92, 46), (0, 0, 200), "Rock", 14, segs=1).box((66, 60, 50), (4, 0, 240), "Rock", 12, (0, 6, 20), segs=1)
    return m


def dry_bush():
    m = Model("dry_bush")
    for i in range(9):
        a = i * .7
        m.tube([(0, 0, 0), (20 * math.cos(a), 20 * math.sin(a), 30), (46 * math.cos(a + .3), 46 * math.sin(a + .3), 48 + i % 3 * 12)], [4, 3, 1], "WoodDark", 5)
    return m


def antenna():
    m = Model("antenna")
    m.box((70, 70, 40), (0, 0, 20), "Grey", 5, segs=1).cyl(8, 300, (0, 0, 170), "Steel", n=8).lathe([(8, 0), (60, 20), (82, 50), (78, 52), (8, 10)], (16, 0, 210), "White", (0, 60, 0), 18).cyl(3, 60, (44, 0, 226), "Steel", rot=(0, 60, 0), n=6).ball(7, (68, 0, 240), "Alarm", n=8)
    return m.ball(9, (0, 0, 326), "Alarm", n=10)


def spiral_tree():
    m = Model("spiral_tree")
    pts = [(0, 0, 0), (10, 0, 90), (0, 6, 190), (-20, 0, 280)]
    for i in range(16):
        a, r = i * .55, 92 - i * 5
        pts.append((-20 + 60 - r * math.cos(a) + 32, 0, 290 + r * math.sin(a)))
    m.tube(pts, [24, 20, 17, 15] + [14 - i * .7 for i in range(16)], "Teal", 8)
    for i in range(5):
        m.ball(12, pts[5 + i * 3], "GlowPurple", n=8)
    return m


def eye_flower():
    m = Model("eye_flower")
    m.tube([(0, 0, 0), (6, 0, 50), (0, 0, 92)], 5, "Leaf", 6)
    for i in range(7):
        a = i * TAU / 7
        m.ball(16, (4, 27 * math.sin(a), 102 + 27 * math.cos(a)), "Pink", (.4, 1, 1), n=8)
    return m.ball(20, (6, 0, 102), "White", (.7, 1, 1), n=14).ball(9, (17, 0, 102), "Ink", (.6, 1, 1), n=10)


def parasol():
    m = Model("parasol")
    m.cyl(5, 220, (0, 0, 110), "White", n=8)
    for i in range(8):
        a = i * 45
        m.box((118, 86, 5), (56 * math.cos(math.radians(a)), 56 * math.sin(math.radians(a)), 214), "Stripe" if i % 2 else "White", 1, (0, 16, a), segs=1)
    return m.ball(9, (0, 0, 236), "Stripe", n=8).cyl(40, 12, (0, 0, 6), "Sand", 30, n=12)


def skull_rock():
    m = Model("skull_rock")
    m.ball(84, (0, 0, 94), "Rock", (1, .95, .95), n=14).box((70, 84, 60), (34, 0, 34), "Rock", 14, segs=1)
    for s in (-1, 1):
        m.ball(23, (66, s * 30, 98), "Night", (.7, 1, 1.1), n=10)
    m.ball(10, (82, 0, 66), "Night", (.6, 1, 1.2), n=8)
    for y in (-27, -9, 9, 27):
        m.box((8, 13, 20), (68, y, 28), "Cream", 2, segs=1)
    return m


def crystal():
    m = Model("crystal")
    for x, y, h, r, t in ((0, 0, 200, 34, 4), (40, 14, 120, 22, 20), (-34, 22, 140, 22, -18), (4, -38, 90, 20, 6)):
        m.cyl(r, h, (x, y, h / 2), "GlowPurple" if h > 130 else "Screen", r * .7, 0, (t / 2, t, 0), 6).cyl(r * .7, r * 1.3, (x + math.sin(math.radians(t)) * h * .58, y - math.sin(math.radians(t / 2)) * h * .55, h * 1.05), "GlowPurple" if h > 130 else "Screen", .5, 0, (t / 2, t, 0), 6)
    return m


def rock_a():
    m = Model("rock_a")
    return m.ball(92, (0, 0, 40), "Rock", (1.05, .92, .9), n=8).ball(46, (70, -30, 20), "Rock", n=7).ball(50, (0, 0, 110), "Grass", (1.1, 1, .25), n=8)


def rock_b():
    m = Model("rock_b")
    return m.box((220, 160, 190), (0, 0, 90), "Rock", 36, (0, 0, 6), taper=.72, segs=2).box((110, 100, 60), (30, 20, 200), "Rock", 20, (0, 8, 20), segs=1)


# Sites --------------------------------------------------------------------------------------------------------------

def slope(m, x, y, z, length, rise, half, mat, yaw=0, steps=True):
    """Up along +X from a point. y is the game's."""
    a, long = math.atan2(rise, length), math.hypot(length, rise)
    m.box((long, half * 2, 18), (x + length / 2 + 9 * math.sin(a), -y, z + rise / 2 - 9 * math.cos(a)), mat, 2, (0, -math.degrees(a), 0), segs=1)
    if steps:
        n = int(long / 60)
        for i in range(n):
            t = (i + .5) / n
            m.box((9, half * 1.8, 5), (x + length * t, -y, z + rise * t + 1), "WoodDark", 1, (0, -math.degrees(a), 0), segs=1)


def hill():
    m = Model("hill")
    m.box((836, 836, 300), (200, 0, 149), "Rock", 40, segs=2).box((800, 800, 12), (200, 0, 297), "Grass", 5, segs=1)
    slope(m, -820, 0, 0, 600, 300, 150, "Sand")
    m.box((378, 378, 220), (430, -180, 410), "Rock", 26, segs=2).box((350, 350, 10), (430, -180, 517), "Grass", 4, segs=1)
    slope(m, -160, 180, 300, 400, 220, 90, "Sand")
    for i in range(10):
        a = i * .63
        m.ball(70, (200 + 440 * math.cos(a), 440 * math.sin(a), 20), "Rock", (1, 1, .8), n=7)
    return m


def tent():
    m = Model("tent")
    m.slab([(-112, 0), (112, 0), (6, 172), (-6, 172)], 290, (0, 0, 0), "Orange", bevel=3).slab([(-44, 2), (44, 2), (0, 136)], 8, (146, 0, 0), "Night").slab([(-50, 0), (-40, 0), (2, 146), (-4, 146)], 10, (148, 0, 0), "Cream")
    for s in (-1, 1):
        for x in (-130, 130):
            m.tube([(x, s * 60, 86), (x, s * 160, 2)], 2, "Cream", 5)
    return m


def log():
    m = Model("log")
    return m.cyl(22, 180, (0, 0, 22), "WoodDark", rot=(90, 0, 0), n=12).cyl(18, 182, (0, 0, 22), "Card", rot=(90, 0, 0), n=12)


def hut():
    """Six metres square, door on -X, flat roof to climb on."""
    m = Model("hut")
    t = 12
    m.box((t * 2, 600, 300), (300, 0, 150), "Wood", 2, segs=1).box((600, t * 2, 300), (0, 300, 150), "Wood", 2, segs=1).box((600, t * 2, 300), (0, -300, 150), "Wood", 2, segs=1)
    for s in (-1, 1):
        m.box((t * 2, 230, 300), (-300, s * 185, 150), "Wood", 2, segs=1).box((36, 20, 250), (-302, s * 74, 125), "WoodDark", 3, segs=1)
    m.box((30, 168, 60), (-302, 0, 272), "WoodDark", 3, segs=1).box((660, 660, 24), (0, 0, 312), "Card", 5, segs=1).box((620, 620, 4), (0, 0, 2), "WoodDark", 0)
    for i in range(7):
        m.box((664, 10, 8), (0, -300 + i * 100, 326), "WoodDark", 1, segs=1)
    for s in (-1, 1):
        for z in (60, 130, 200, 270):
            m.box((604, 6, 7), (0, s * 313, z), "WoodDark", 1, segs=1)
        m.box((90, 8, 80), (-60, s * 313, 165), "Ice", 2, segs=1).box((104, 6, 94), (-60, s * 312, 165), "WoodDark", 2, segs=1)
    m.cyl(20, 120, (200, 200, 380), "Rock", n=8).ball(16, (0, 0, 292), "Lamp", n=10)
    return m


def crate_steps():
    m = Model("crate_steps")
    for i in range(3):
        for k in range(i + 1):
            m.box((124, 114, 86), (-130 + i * 130, 0, 45 + k * 90), "Wood" if (i + k) % 2 else "Card", 3, segs=1)
            for z in (8, 82):
                m.box((130, 120, 12), (-130 + i * 130, 0, z + k * 90), "WoodDark", 2, segs=1)
    return m


def wreck_wing():
    m = Model("wreck_wing")
    m.flat([(-240, -90), (200, -120), (330, -20), (310, 110), (-160, 110)], 34, (20, 0, 60), "Body", (0, 9, 0), 8).flat([(160, -116), (250, -84), (246, 112), (150, 112)], 42, (20, 0, 60), "Stripe", (0, 9, 0), 6)
    return m.cyl(70, 150, (-60, 30, 64), "Body", 58, rot=(0, 84, 24), n=18).cyl(56, 156, (-60, 30, 64), "Ink", 44, rot=(0, 84, 24), n=18).ball(90, (150, 40, 0), "Sand", (1.4, 1, .35), n=9)


def wreck_tail():
    m = Model("wreck_tail")
    m.cyl(130, 240, (0, 0, 84), "Body", 96, rot=(0, 72, 0), n=18).cyl(112, 246, (0, 0, 84), "Night", 80, rot=(0, 72, 0), n=18).slab([(-90, 130), (70, 130), (130, 330), (40, 330)], 24, (0, 0, 0), "Stripe", (0, 0, 90), 5)
    return m.flat([(-60, 40), (60, 40), (20, 230), (-60, 230)], 18, (0, 30, 120), "Body", (-14, 0, 0), 4)


def pond():
    m = Model("pond")
    m.flat(ring(390, 22, .07, 5), 14, (0, 0, 0), "Rock").flat(ring(340, 22, .07, 5), 20, (0, 0, 0), "Sea")
    for i in range(6):
        a = i * 1.1
        m.cyl(34, 3, (220 * math.cos(a), 220 * math.sin(a), 12), "Leaf", n=10)
        if i % 2:
            m.ball(12, (220 * math.cos(a), 220 * math.sin(a), 18), "Pink", n=8)
    for i in range(9):
        a = i * .7
        m.tube([(370 * math.cos(a), 370 * math.sin(a), 0), (375 * math.cos(a), 370 * math.sin(a), 110 + i % 3 * 24)], 4, "Leaf", 5)
        m.cyl(7, 34, (375 * math.cos(a), 370 * math.sin(a), 120 + i % 3 * 24), "WoodDark", n=6)
    return m


def rock_arch():
    m = Model("rock_arch")
    for s in (-1, 1):
        m.box((250, 176, 390), (0, s * 260, 190), "Rock", 40, (0, 0, s * 6), taper=.86)
    return m.box((230, 660, 130), (0, 0, 440), "Rock", 46, (3, 0, 0)).box((170, 560, 16), (0, 0, 508), "Grass", 6, (3, 0, 0), segs=1)


def tower():
    m = Model("tower")
    for x in (-190, 190):
        for y in (-190, 190):
            m.box((32, 32, 600), (x, y, 300), "Wood", 4, segs=1)
    for z in (150, 400):
        for s in (-1, 1):
            m.box((400, 14, 18), (0, s * 190, z), "WoodDark", 2, segs=1).box((14, 400, 18), (s * 190, 0, z), "WoodDark", 2, segs=1)
    m.box((460, 460, 24), (0, 0, 612), "Wood", 3, segs=1)
    for x, y, a in ((-225, 0, 0), (0, 225, 90)):
        m.box((8, 440, 8), (x, y, 690), "WoodDark", 2, (0, 0, a), segs=1)
    for x, y in ((-225, -220), (-225, 220), (220, 220)):
        m.box((12, 12, 220), (x, y, 730), "WoodDark", 2, segs=1)
    m.box((520, 520, 16), (0, 0, 846), "Card", 3, (0, 3, 0), segs=1)
    slope(m, -900, 330, 0, 700, 300, 75, "Wood")
    m.box((200, 320, 24), (-100, -250, 288), "Wood", 3, segs=1)
    slope(m, 0, 330, 300, 560, 312, 75, "Wood")
    m.box((200, 320, 24), (660, -250, 612), "Wood", 3, segs=1).box((340, 150, 24), (400, -165, 612), "Wood", 3, segs=1)
    for x, y, h in ((-180, -395, 280), (-20, -395, 280), (580, -395, 600), (740, -395, 600), (740, -110, 600), (-180, -110, 280)):
        m.box((22, 22, h), (x, y, h / 2), "WoodDark", 3, segs=1)
    return m


def ruin():
    m = Model("ruin")
    m.cyl(560, 12, (0, 0, 0), "Cream", n=8, bevel=0).box((380, 380, 60), (0, 0, 30), "Rock", 6, segs=1)
    for i in range(4):
        a = i * TAU / 4 + TAU / 8
        x, y, h = 340 * math.cos(a), 340 * math.sin(a), (380, 300, 380, 220)[i]
        m.cyl(40, h, (x, y, h / 2), "Cream", 35, n=14).box((94, 94, 24), (x, y, 12), "Rock", 4, segs=1)
        if h > 350:
            m.box((96, 96, 26), (x, y, h), "Rock", 4, segs=1)
        m.tube([(x + 38, y, 20), (x + 20, y + 34, 90), (x - 34, y + 14, 170), (x - 10, y - 36, 240)], 5, "Leaf", 5)
    return m.cyl(36, 200, (430, 190, 34), "Cream", rot=(90, 0, 50), n=14)


def old_plane():
    """Lies on its belly. Long along +X."""
    m = Model("old_plane")
    m.lathe([(10, -440), (60, -330), (100, -160), (110, 100), (92, 300), (40, 400), (6, 420)], (0, 0, 106), "Steel", (0, 90, 0), 18).flat([(120, -60), (120, 60), (-10, 430), (-100, 430), (-60, 0), (-100, -430), (-10, -430)], 24, (40, 0, 96), "Steel", bevel=5)
    m.slab([(300, 130), (430, 130), (450, 310), (370, 310)], 16, (0, 0, 0), "Terracotta", (0, 0, 90), 3)
    m.ball(54, (270, 0, 186), "Ice", (1.5, .8, .7), n=12).ring(70, 8, (376, 0, 106), "Terracotta", (0, 90, 0), 16, 6)
    for i in range(3):
        m.box((8, 20, 160), (424, 0, 106), "WoodDark", 3, (i * 60, 0, 0), segs=1)
    for i in range(7):
        m.ball(30, (-300 + i * 90, 90 - i % 2 * 180, 8), "Leaf", (1, 1, .8), n=7)
    return m.tube([(-60, 100, 160), (10, 60, 210), (90, -40, 212), (130, -110, 110)], 6, "Leaf", 5)


def pool():
    m = Model("pool")
    m.flat([(-370, -260), (370, -260), (370, 260), (-370, 260)], 16, (0, 0, 0), "Cream", bevel=4).flat([(-310, -200), (310, -200), (310, 200), (-310, 200)], 22, (0, 0, 0), "Sea").ring(40, 14, (120, 60, 16), "Pink", n=18, m=8).ring(40, 14, (-160, -70, 16), "Yellow", n=18, m=8)
    return m.ball(16, (154, 60, 50), "Pink", (.8, .7, 1.2), n=10).box((180, 46, 8), (400, 0, 120), "White", 2, segs=1).box((20, 46, 120), (470, 0, 60), "Steel", 3, segs=1)


def deckchairs():
    m = Model("deckchairs")
    for i in range(3):
        y = -150 + i * 150
        m.box((140, 60, 7), (10, y, 36), ("Stripe", "Yellow", "Teal")[i], 2, segs=1).box((8, 60, 86), (-66, y, 72), ("Stripe", "Yellow", "Teal")[i], 2, (0, -32, 0), segs=1)
        for s in (-1, 1):
            m.box((130, 6, 8), (10, y + s * 32, 34), "Wood", 1, segs=1).box((8, 6, 36), (64, y + s * 32, 18), "Wood", 1, segs=1).box((8, 6, 36), (-46, y + s * 32, 18), "Wood", 1, segs=1)
    return m


def stall(name, words, a, b):
    m = Model(name)
    m.box((60, 360, 110), (86, 0, 55), "Wood", 4, segs=1).box((90, 380, 12), (90, 0, 114), "Card", 3, segs=1).box((20, 340, 200), (-100, 0, 100), "WoodDark", 3, segs=1)
    for i in range(8):
        m.box((300, 50, 10), (10, -175 + i * 50, 280), a if i % 2 else b, 2, (0, 10, 0), segs=1)
    for x in (-100, 110):
        for s in (-1, 1):
            m.cyl(8, 262, (x, s * 176, 130), "Wood", n=8)
    for i in range(6):
        m.cyl(10, 44, (-80, -120 + i * 48, 190), ("Red", "Teal", "Yellow", "Leaf", "Pink", "Orange")[i], n=8)
    m.box((10, 250, 64), (160, 0, 250), "Ink", 4, segs=1).text(words, 44, (166, 0, 250), "Lamp", 3)
    return m


def lava_pool():
    m = Model("lava_pool")
    m.flat(ring(410, 18, .09, 2), 40, (0, 0, 0), "Rock").flat(ring(330, 18, .06, 2), 46, (0, 0, 0), "Lava")
    for i in range(5):
        m.ball(30 + i * 5, (190 * math.cos(i * 1.4), 190 * math.sin(i * 1.4), 18), "Lava" if i % 2 else "Rock", (1, 1, .5), n=8)
    return m


def shipwreck():
    m = Model("shipwreck")
    m.slab([(-150, 220), (-120, 60), (-50, 0), (50, 0), (120, 60), (150, 220)], 700, (0, 0, 0), "WoodDark", bevel=6).box((820, 290, 14), (0, 0, 214), "Wood", 3, segs=1).cyl(150, 200, (400, 0, 130), "WoodDark", 20, 0, (0, 90, 0), 4) 
    m.cyl(18, 430, (80, 0, 400), "Wood", 12, rot=(0, 9, 0), n=10).slab([(-150, 0), (150, 0), (130, 210), (-130, 210)], 5, (108, 0, 360), "Cream", (0, 9, 0)).ball(30, (112, 0, 470), "Ink", (.2, 1, 1), n=12)
    for i in range(5):
        m.box((700, 8, 10), (0, 148, 70 + i * 30), "Wood", 2, segs=1) if i % 2 else m.box((700, 8, 10), (0, -148, 70 + i * 30), "Wood", 2, segs=1)
    return m.ball(170, (-300, 60, 0), "Sand", (1.4, 1, .4), n=10)


def monolith():
    m = Model("monolith")
    m.box((100, 240, 520), (0, 0, 260), "Night", 6, segs=1)
    for i in range(6):
        m.box((4, 30 + i * 41 % 90, 8), (-51, (-1) ** i * 40, 120 + i * 60), "Screen", 1, segs=1)
    return m.ring(64, 6, (-52, 0, 440), "GlowPurple", (0, 90, 0), 24, 6)


def igloo():
    m = Model("igloo")
    m.lathe([(300, 0), (296, 60), (250, 180), (150, 268), (2, 300)], (0, 0, 0), "White", n=20).cyl(130, 200, (-300, 0, 20), "White", rot=(0, 90, 0), n=16).cyl(90, 204, (-302, 0, 10), "Ink", rot=(0, 90, 0), n=16)
    for z, r in ((60, 298), (125, 274), (190, 242), (245, 184)):
        m.ring(r, 4, (0, 0, z), "Ice", n=20, m=4)
    return m.cyl(10, 130, (90, 60, 300), "Steel", n=8)


def air_vents():
    m = Model("air_vents")
    m.box((420, 420, 150), (0, 0, 75), "Grey", 10, segs=1).box((400, 400, 12), (0, 0, 156), "Yellow", 3, segs=1)
    for x in (-100, 100):
        for y in (-100, 100):
            m.cyl(70, 44, (x, y, 178), "Steel", n=18).cyl(56, 46, (x, y, 180), "Night", n=18).box((120, 12, 8), (x, y, 202), "Steel", 2, (0, 0, 40), segs=1).box((120, 12, 8), (x, y, 202), "Steel", 2, (0, 0, 130), segs=1)
    return m.text("NOTHING TO SEE HERE", 30, (-212, 0, 80), "Ink", 3, (0, 0, 180))


def pyramid():
    m = Model("pyramid")
    for i in range(6):
        s = 430 - i * 70
        m.box((s, s, 62), (0, 0, 31 + i * 60), "Cream" if i % 2 else "Sand", 5, segs=1)
    return m.ball(20, (0, 0, 376), "Gold", n=10)


def idol():
    m = Model("idol")
    m.box((420, 420, 60), (0, 0, 30), "Rock", 10, segs=1).box((260, 300, 250), (20, 0, 180), "Rock", 34, taper=.84).box((250, 270, 150), (20, 0, 370), "Rock", 30)
    for s in (-1, 1):
        m.ball(36, (-106, s * 60, 390), "Lamp", (.4, 1, .7), n=12).box((120, 60, 46), (-120, s * 90, 130), "Rock", 12, segs=1)
    m.box((30, 60, 90), (-116, 0, 350), "Rock", 10, segs=1).box((20, 120, 26), (-108, 0, 312), "Night", 6, segs=1)
    return m.ball(120, (20, 0, 445), "Leaf", (1, 1.1, .3), n=12)


def mountain():
    """Front face at x = 0, looking down -X, with a flat piece for the door."""
    m = Model("mountain", 50)
    d = random.Random(6)
    for x, y, r, h in ((560, 0, 700, 1900), (300, 480, 430, 1000), (320, -500, 450, 1150), (900, 300, 520, 1300), (900, -330, 520, 1200)):
        pts = []
        n = 9
        import bmesh
        from mathutils import Matrix
        bm = bmesh.new()
        rings = []
        for k, t in enumerate((0, .35, .68, .9)):
            rings.append([bm.verts.new((x + r * (1 - t) * d.uniform(.86, 1.1) * math.cos(TAU * i / n), y + r * (1 - t) * d.uniform(.86, 1.1) * math.sin(TAU * i / n), h * t)) for i in range(n)])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m._add(bm, "Rock", Matrix.Identity(4))
    return m.cyl(150, 260, (560, 0, 1780), "White", 90, 10, n=9).box((100, 420, 330), (70, 0, 160), "Rock", 30, segs=1)


# Underground --------------------------------------------------------------------------------------------------------

def vault(name, floor, wall, band, extra):
    m = Model(name)
    m.box((2600, 1800, 20), (0, 0, -10), floor, 0).box((2600, 1800, 20), (0, 0, 610), wall, 0)
    m.box((2600, 20, 600), (0, 905, 300), wall, 0).box((2600, 20, 600), (0, -905, 300), wall, 0).box((20, 1800, 600), (1305, 0, 300), wall, 0).box((20, 1800, 600), (-1305, 0, 300), wall, 0)
    for s in (-1, 1):
        m.box((2590, 14, 40), (0, s * 890, 80), band, 3, segs=1)
    extra(m)
    return m


def cave_bits(m):
    d = random.Random(2)
    for i in range(26):
        x, y = d.uniform(-1200, 1200), d.choice((-1, 1)) * d.uniform(760, 880)
        h = d.uniform(120, 420)
        m.cyl(d.uniform(40, 80), h, (x, y, h / 2), "Rock", 4, 0, n=7).cyl(d.uniform(30, 60), h * .7, (d.uniform(-1200, 1200), d.uniform(-850, 850), 600 - h * .3), "Rock", 3, 0, (180, 0, 0), 7)
    for i in range(10):
        m.ball(18, (d.uniform(-1200, 1200), d.choice((-1, 1)) * 870, d.uniform(100, 400)), "GlowPurple" if i % 2 else "Screen", n=7)
    for x in (-700, 0, 700):
        m.ball(40, (x, 0, 592), "Lamp", (1, 1, .4), n=10)


def temple_bits(m):
    for x in (-900, -450, 0, 450, 900):
        for s in (-1, 1):
            m.cyl(60, 560, (x, s * 800, 300), "Cream", 52, n=12).box((150, 150, 40), (x, s * 800, 20), "Rock", 6, segs=1).box((150, 150, 40), (x, s * 800, 580), "Rock", 6, segs=1).ball(20, (x + 110, s * 860, 290), "Lava", (1, 1, 1.4), n=8).cyl(14, 50, (x + 110, s * 866, 250), "Brass", 20, n=8)
    m.box((1800, 260, 6), (0, 0, 2), "Stripe", 1, segs=1).ball(170, (1250, 0, 380), "Gold", (.3, 1, 1), n=18).ball(50, (1210, 60, 410), "Night", (.3, 1, .7), n=10).ball(50, (1210, -60, 410), "Night", (.3, 1, .7), n=10)


def lab_bits(m):
    for x in (-900, -300, 300, 900):
        m.box((300, 120, 10), (x, 0, 594), "Lamp", 2, segs=1)
        for s in (-1, 1):
            m.box((240, 20, 160), (x, s * 884, 250), "Ink", 5, segs=1).box((220, 22, 140), (x, s * 882, 250), "Screen" if (x > 0) == (s > 0) else "Ice", 3, segs=1)
    m.box((2500, 120, 3), (0, 0, 1), "Yellow", 0)
    for i in range(3):
        m.cyl(60, 260, (-500 + i * 240, 740, 130), "Ice", n=16).cyl(66, 24, (-500 + i * 240, 740, 12), "Steel", n=16).cyl(66, 24, (-500 + i * 240, 740, 262), "Steel", n=16).ball(34, (-500 + i * 240, 740, 120), ("Alien", "Pink", "White")[i], n=10)


def hangar_bits(m):
    for x in (-1000, -500, 0, 500, 1000):
        m.box((40, 1790, 50), (x, 0, 580), "Steel", 5, segs=1).box((36, 40, 590), (x, 880, 295), "Steel", 5, segs=1).box((36, 40, 590), (x, -880, 295), "Steel", 5, segs=1)
    m.box((16, 1100, 520), (1290, 0, 262), "Yellow", 4, segs=1)
    for i in range(6):
        m.box((20, 90, 540), (1286, -480 + i * 192, 262), "Ink", 3, (16, 0, 0), segs=1)
    m.box((2200, 24, 4), (0, 260, 1), "White", 0).box((2200, 24, 4), (0, -260, 1), "White", 0).text("GATE ZERO", 110, (1274, 0, 430), "White", 6, (0, 0, 180))
    for x in (-750, -250, 250, 750):
        m.ball(40, (x, 0, 560), "Lamp", (1, 1, .5), n=10)


def glow_shrooms():
    m = Model("glow_shrooms")
    for x, y, h in ((0, 0, 110), (50, 24, 70), (-44, 30, 84), (10, -50, 54)):
        m.cyl(9, h, (x, y, h / 2), "Cream", 7, n=8).lathe([(8, -4), (36, 0), (30, 18), (2, 30)], (x, y, h), "Screen" if h > 80 else "GlowPurple", n=12)
    return m


def vault_block():
    m = Model("vault_block")
    return m.box((218, 218, 88), (0, 0, 45), "Rock", 9, segs=1).box((200, 200, 8), (0, 0, 88), "Cream", 2, segs=1)


# Pads, treasure, weather and sky ------------------------------------------------------------------------------------

def pad_bounce():
    m = Model("pad_bounce")
    m.ring(100, 12, (0, 0, 34), "Stripe", n=24, m=8).cyl(94, 6, (0, 0, 34), "Ink", n=24)
    for i in range(6):
        m.cyl(6, 36, (100 * math.cos(i * TAU / 6), 100 * math.sin(i * TAU / 6), 17), "Steel", n=8)
    return m.slab([(-30, -16), (0, 30), (30, -16), (0, -4)], 6, (0, 0, 38), "Yellow", (0, -90, 0))


def pad_mine():
    m = Model("pad_mine")
    m.cyl(60, 14, (0, 0, 7), "Rubber", n=18, bevel=4).cyl(30, 10, (0, 0, 16), "Alarm", n=16, bevel=3)
    for i in range(6):
        m.cyl(5, 14, (46 * math.cos(i * TAU / 6), 46 * math.sin(i * TAU / 6), 18), "Steel", n=6)
    return m


def pad_geyser():
    m = Model("pad_geyser")
    return m.lathe([(110, 0), (90, 20), (60, 38), (44, 40), (40, 30)], (0, 0, 0), "Rock", n=12).cyl(42, 6, (0, 0, 32), "Lava", n=12).ball(26, (0, 0, 60), "Cloud", n=8).ball(18, (14, 8, 96), "Cloud", n=8)


def pad_portal():
    m = Model("pad_portal")
    return m.ring(84, 12, (0, 0, 130), "GlowPurple", (0, 90, 0), 28, 8, (1.4, 1)).ring(66, 5, (0, 0, 130), "Screen", (0, 90, 0), 24, 6, (1.4, 1)).cyl(90, 12, (0, 0, 6), "Rock", n=12).ball(64, (0, 0, 130), "Ice", (.06, 1, 1.4), n=16)


def post():
    """Points along +X at the treasure."""
    m = Model("post")
    return m.box((24, 24, 190), (0, 0, 95), "Wood", 4, segs=1).slab([(-20, -18), (-20, 18), (70, 18), (104, 0), (70, -18)][::-1], 12, (0, 0, 150), "Red", (0, 0, -90), 2).ball(20, (0, 0, 204), "Cream", n=12).ball(5, (16, 7, 206), "Ink", n=7).ball(5, (16, -7, 206), "Ink", n=7)


def x_mark():
    m = Model("x_mark")
    return m.box((170, 30, 6), (0, 0, 4), "Red", 2, (0, 0, 45), segs=1).box((170, 30, 6), (0, 0, 4), "Red", 2, (0, 0, -45), segs=1)


def cloud():
    m = Model("cloud", 80)
    for x, y, z, r in ((0, 0, 0, 300), (260, 60, -40, 220), (-280, -30, -50, 230), (90, 180, 60, 200), (-120, -170, 40, 210), (480, 30, -90, 140), (-490, 20, -90, 150)):
        m.ball(r, (x, y, z), "Cloud", (1, 1, .68), n=12)
    return m


def bolt():
    m = Model("bolt")
    return m.slab([(-40, 900), (60, 900), (10, 560), (90, 560), (-30, 200), (40, 200), (-60, -300), (-50, 60), (-110, 60), (-20, 420), (-100, 420)], 30, (0, 0, 0), "Star")


def sky_stars():
    m = Model("sky_stars")
    d = random.Random(12)
    for i in range(240):
        a, b = d.uniform(0, TAU), math.asin(d.uniform(.04, 1))
        r = 52000
        m.ball(d.uniform(70, 200), (r * math.cos(a) * math.cos(b), r * math.sin(a) * math.cos(b), r * math.sin(b)), "Star", n=5)
    return m


def big_moon(name="big_moon", mat="Star", spot="Cloud"):
    m = Model(name)
    m.ball(420, (0, 0, 0), mat, n=26)
    for i in range(7):
        a = i * 2.2
        m.ball(70 + i % 3 * 24, (-380 * math.cos(a * .2), 250 * math.sin(a), 240 * math.cos(a)), spot, (.3, 1, 1), n=10)
    return m


def ufo():
    m = Model("ufo")
    m.lathe([(40, -30), (190, 0), (230, 24), (190, 52), (90, 72)], (0, 0, 0), "Steel", n=30).ball(100, (0, 0, 64), "Ice", (1, 1, .9), n=20).ball(36, (0, 0, 90), "Alien", n=12).ring(226, 8, (0, 0, 24), "GlowPurple", n=30, m=6)
    for i in range(10):
        m.ball(13, (200 * math.cos(i * TAU / 10), 200 * math.sin(i * TAU / 10), 44), "Lamp" if i % 2 else "Screen", n=8)
    return m


ALL = [island_ground, sea, palm, lambda: palm("palm_bent", 190), flower_bush, lambda: conifer("pine", "Leaf", False), lambda: conifer("snow_pine", "TealDark", True), bush, barrier, jungle_tree, giant_mushroom, fern, dead_tree, lava_rock, ember_bush, ice_spike, snow_mound, saguaro,
       desert_arch, dry_bush, antenna, spiral_tree, eye_flower, parasol, skull_rock, crystal, rock_a, rock_b, hill, tent, log, hut, crate_steps, wreck_wing, wreck_tail, pond, rock_arch, tower, ruin, old_plane, pool, deckchairs, lambda: stall("bar_hut", "BAR", "Stripe", "White"),
       lambda: stall("beach_bar", "COCONUTS", "LeafLight", "Yellow"), lambda: stall("market_stall", "WINGS 4 SALE", "Teal", "Cream"), lava_pool, shipwreck, monolith, igloo, air_vents, pyramid, idol, mountain, lambda: vault("vault_cave", "Rock", "Night", "TealDark", cave_bits),
       lambda: vault("vault_temple", "Sand", "Terracotta", "Gold", temple_bits), lambda: vault("vault_lab", "Steel", "White", "Teal", lab_bits), lambda: vault("vault_hangar", "Tarmac", "Grey", "Yellow", hangar_bits), glow_shrooms, vault_block,
       pad_bounce, pad_mine, pad_geyser, pad_portal, post, x_mark, cloud, bolt, sky_stars, big_moon, ufo]
