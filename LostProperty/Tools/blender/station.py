"""Room pieces. Walls stand on z = 0 and face +X. Positions are in LPLayout.cpp."""
import math
from kit import Model


def arch_loop(w, z0, spring, n=14):
    r = w / 2
    return [(-r, z0), (r, z0), (r, spring)] + [(r * math.cos(math.pi * i / n), spring + r * math.sin(math.pi * i / n)) for i in range(1, n)] + [(-r, spring)]


def rect(y0, y1, z0, z1):
    return [(y0, z0), (y1, z0), (y1, z1), (y0, z1)]


def wall(name, width, hole=None):
    m = Model(name)
    h = width / 2
    m.slab(rect(-h, h, 0, 420), 16, (-8, 0, 0), "Wall", holes=[hole] if hole else ())
    spans = [(-h, h)]
    if hole and hole[0][1] < 90:  # the opening reaches the skirting
        ys = [p[0] for p in hole]
        spans = [(-h, min(ys) - 8), (max(ys) + 8, h)]
    for a, b in spans:
        m.box((4, b - a, 96), (1, (a + b) / 2, 48), "Teal", 0).box((7, b - a, 7), (3, (a + b) / 2, 97), "TealDark", 1.6).box((7, b - a, 14), (3, (a + b) / 2, 7), "TealDark", 1.6)
        n = max(1, round((b - a) / 62))
        for i in range(n):
            w = (b - a) / n
            m.box((3, w - 16, 58), (3.4, a + w * (i + .5), 53), "TealDark", 1).box((3, w - 24, 50), (4.4, a + w * (i + .5), 53), "Teal", 1)
    m.box((10, width, 9), (4, 0, 392), "Terracotta", 2).box((14, width, 14), (5, 0, 410), "Cream", 3)
    for s in (-1, 1):  # half a pilaster each side, so neighbours make a whole one
        m.box((12, 14, 390), (3, s * (h - 7), 195), "Cream", 2).box((18, 20, 16), (4, s * (h - 9), 384), "Brass", 3).box((18, 20, 20), (4, s * (h - 9), 10), "TealDark", 3)
    return m


def trim(m, loop, mat="Cream", r=6):
    m.tube([(2, y, z) for y, z in loop], r, mat, 8, True)


def wall_arch():
    hole = arch_loop(270, 104, 215)
    m = wall("wall_arch", 400, hole)
    trim(m, hole)
    m.box((26, 292, 8), (6, 0, 102), "Cream", 2.5)
    for y in (-67, 0, 67):
        top = 215 + math.sqrt(135 ** 2 - y ** 2)
        m.box((4, 4, top - 104), (-8, y, (top + 104) / 2), "TealDark", .8)
    m.box((4, 268, 4), (-8, 0, 215), "TealDark", .8).tube([(-8, 67 * math.cos(math.pi * i / 12), 215 + 67 * math.sin(math.pi * i / 12)) for i in range(13)], 2, "TealDark", 6)
    m.box((14, 26, 30), (5, 0, 352), "Terracotta", 3, taper=1.2)
    return m


def wall_plain():
    m = wall("wall_plain", 450)
    for y in (-105, 105):
        m.box((3, 150, 210), (1, y, 238), "Cream", 1).box((3, 138, 198), (2, y, 238), "Wall", 1)
    return m


def wall_hatch():
    hole = rect(-45, 95, 78, 190)
    m = wall("wall_hatch", 450, hole)
    trim(m, hole, "Brass", 5)
    m.box((14, 156, 16), (6, 25, 204), "Ink", 3).text("ARRIVALS", 13, (14, 25, 204), "Brass", 1.5)
    for i in range(7):
        m.box((2, 18, 62), (-6, -35 + i * 20, 158), "Rubber", .6, (0, 0, i * 5 - 14))
    return m


def wall_door():
    hole = arch_loop(170, 1, 190)
    m = wall("wall_door", 450, hole)
    trim(m, hole, "Terracotta", 7)
    m.slab(arch_loop(184, 0, 190), 4, (-24, 0, 0), "Night")
    for s in (-1, 1):
        m.box((34, 8, 178), (-22, s * 82, 90), "Terracotta", 1.5, (0, 0, s * -10)).ball(4, (-9, s * 76, 96), "Brass", n=10)
        m.cyl(3, 20, (10, s * 118, 226), "Ink", rot=(0, 90, 0), n=10).ball(11, (22, s * 118, 226), "Lamp", n=16).cyl(8, 5, (22, s * 118, 238), "Brass", r2=3, n=14)
    return m


def floor():
    m = Model("floor")
    m.box((1640, 1390, 10), (0, 0, -8), "Cream", 0)
    for i in range(16):
        for j in range(14):
            y = -675 + 48.2 + j * 96.4
            m.box((98.6, 95, 5), (-750 + i * 100, y, -2.5), "FloorA" if (i + j) % 2 else "FloorB", .8, segs=1)
    m.box((1600, 5, 1), (0, 330, .1), "Brass", 0)
    return m


def platform():
    m = Model("platform")
    m.box((3000, 130, 30), (0, -90, 60), "Grey", 2).box((3000, 16, 3), (0, -146, 76), "Brass", .8).box((3000, 700, 8), (0, -460, -6), "WoodDark", 0)
    for s in (-1, 1):
        m.box((3000, 5, 8), (0, -250 + s * 48, 6), "Steel", 1)
    for i in range(38):
        m.box((18, 150, 7), (-1480 + i * 80, -250, 0), "Wood", 1.4)
    m.box((3000, 20, 330), (0, -640, 160), "Leaf", 0)
    for i in range(24):
        m.ball(90 + i * 37 % 50, (-1450 + i * 126, -625, 290 + i * 53 % 60), "Leaf", (1, .5, .8), n=12)
    return m


def roof():
    m = Model("roof")
    for s in (-1, 1):
        m.box((1640, 460, 8), (0, s * 465, 428), "Cream", 0)
    for i in range(9):
        m.box((8, 480, 10), (-800 + i * 200, 0, 470), "TealDark", 1.5)
    for s in (-1, 1):
        m.box((1640, 10, 52), (0, s * 238, 446), "TealDark", 2)
    m.box((1640, 480, 2), (0, 0, 476), "Ice", 0)
    return m


def truss():
    m = Model("truss")
    m.tube([(0, y, 392 + 0 * y) for y in (-690, 690)], 6, "TealDark", 8)
    for s in (-1, 1):
        m.tube([(0, s * (690 - 130 * math.cos(math.radians(a))), 262 + 130 * math.sin(math.radians(a))) for a in range(0, 91, 9)][::-1], 4, "TealDark", 8)
        m.ring(34, 3.4, (0, s * 640, 344), "Brass", (0, 90, 0), 20, 6)
    for i in range(9):
        y = -480 + i * 120
        m.ring(15, 2.4, (0, y, 408), "Brass", (0, 90, 0), 14, 6)
    return m


def counter_window():
    m = Model("counter_window")
    m.box((68, 300, 88), (0, 0, 44), "Wood", 1.6)
    for y in (-96, 0, 96):
        for x in (-34, 34):
            m.box((3, 78, 62), (x, y, 45), "WoodDark", 1.4).box((3, 66, 50), (x * 1.03, y, 45), "Wood", 1.4)
    m.box((84, 300, 9), (0, 0, 95.5), "WoodDark", 3).box((58, 150, 3), (0, 0, 100.4), "Teal", 1.2).box((50, 142, 3), (0, 0, 101.2), "TealDark", 1)
    m.box((22, 300, 34), (0, 0, 274), "Wood", 2).box((26, 300, 8), (0, 0, 258), "Brass", 2.4)
    for s in (-1, 1):
        m.cyl(9, 158, (0, s * 141, 179), "Cream", n=14, bevel=1).cyl(12, 10, (0, s * 141, 105), "Brass", n=16, bevel=2).cyl(12, 10, (0, s * 141, 250), "Brass", n=16, bevel=2)
        for x in (-1, 1):
            m.tube([(x * 4, s * (132 - 34 * math.sin(math.radians(a))), 254 - 34 * (1 - math.sin(math.radians(a))) - 34 * math.cos(math.radians(a)) * .2) for a in range(0, 91, 15)], 2.4, "Brass", 6)
    return m


def number(n):
    m = Model(f"number_{n}")
    for s in (-1, 1):
        m.cyl(21, 4, (s * 13, 0, 274), "Cream", rot=(0, 90, 0), n=26, bevel=1).ring(20, 2, (s * 14, 0, 274), "Brass", (0, 90, 0), 26, 6).text(str(n), 34, (s * 16, 0, 273), "Ink", 2, (0, 0, 0 if s > 0 else 180))
    return m


def counter_end():
    m = Model("counter_end")
    m.box((64, 350, 88), (0, 0, 44), "Wood", 1.6).box((82, 350, 9), (0, 0, 95.5), "WoodDark", 3)
    for i in range(4):
        for x in (-32, 32):
            m.box((3, 72, 62), (x, -131 + i * 87.5, 45), "WoodDark", 1.4).box((3, 60, 50), (x * 1.03, -131 + i * 87.5, 45), "Wood", 1.4)
    return m


def sign():
    m = Model("sign")
    m.box((10, 470, 74), (5, 0, 0), "TealDark", 5).box((4, 452, 58), (10, 0, 0), "Teal", 3).text("LOST PROPERTY", 58, (13.5, 0, -1), "Cream", 4)
    for s in (-1, 1):
        m.ball(6, (10, s * 228, 0), "Brass", n=14)
    return m


def belt():
    m = Model("belt")
    m.box((1036, 92, 6), (0, 0, 81.6), "Rubber", 2.6).box((1036, 84, 14), (0, 0, 66), "Grey", 2)
    for s in (-1, 1):
        m.box((1040, 7, 24), (0, s * 52, 86), "Brass", 2).box((1036, 3, 8), (0, s * 56, 86), "Terracotta", .8)
        for i in range(6):
            m.box((12, 9, 74), (-490 + i * 196, s * 46, 37), "TealDark", 2).box((20, 15, 6), (-490 + i * 196, s * 46, 3), "Ink", 1.4)
    for x in (-518, 518):
        m.cyl(9.5, 92, (x, 0, 75.5), "Steel", rot=(90, 0, 0), n=16)
    return m


def belt_slat():
    """Slides along the belt to show which way it is going."""
    m = Model("belt_slat")
    m.box((5, 86, 1.6), (0, 0, 0), "Grey", .6)
    for s in (-1, 1):
        m.box((4, 30, 1.8), (9, s * 11, .1), "Brass", .5, (0, 0, s * 40))
    return m


def mat():
    m = Model("mat")
    m.box((230, 170, 5), (0, 0, 2), "Terracotta", 2).box((210, 150, 5.4), (0, 0, 2.2), "Wall", 1.6)
    m.text("MIND YOUR HEAD", 21, (0, 0, 5.2), "Terracotta", .8, (0, -90, 0))
    return m


def shelf():
    m = Model("shelf")
    for y in (-105, 105):
        for x in (-31, 31):
            m.box((8, 8, 246), (x, y, 123), "TealDark", 1.6)
        for z in (30, 105, 180, 238):
            m.box((62, 6, 6), (0, y, z), "TealDark", 1.2)
    m.box((4, 210, 220), (-33, 0, 128), "Teal", 1).box((68, 222, 10), (0, 0, 248), "Brass", 2.4)
    m.tube([(-29, -100, 25), (-29, 100, 235)], 2, "TealDark", 6).tube([(-29, 100, 25), (-29, -100, 235)], 2, "TealDark", 6)
    return m


def shelf_plank():
    m = Model("shelf_plank")
    m.box((68, 208, 6), (0, 0, -3), "Wood", 1.4).box((3, 208, 9), (34, 0, -3), "Brass", 1).box((1.6, 46, 11), (36, 0, -3), "Cream", .5)
    return m


def scale():
    m = Model("scale")
    m.box((92, 92, 10), (0, 0, 5), "TealDark", 2.6).box((84, 84, 6), (0, 0, 12), "Steel", 2)
    for i in range(5):
        m.box((3, 70, 1.4), (-28 + i * 14, 0, 15.4), "Grey", .5)
    m.cyl(5, 120, (-52, 0, 60), "Brass", n=14).box((16, 66, 44), (-52, 0, 134), "Teal", 6).box((4, 54, 30), (-44, 0, 134), "Ink", 2).box((26, 22, 8), (-52, 0, 4), "TealDark", 2)
    return m


def breaker():
    m = Model("breaker")
    m.box((18, 56, 74), (4, 0, 0), "Grey", 4).box((4, 46, 62), (13.4, 0, 0), "Steel", 2).box((4, 46, 12), (14.4, 0, 24), "Brass", 1).text("NO", 11, (17, 0, 24), "Ink", 1)
    m.box((5, 10, 26), (15, 0, -6), "Ink", 2)
    for y in (-16, 16):
        m.tube([(4, y, 36), (2, y * 1.1, 80), (-4, y * 1.6, 130)], 2.6, "Rubber", 8)
    return m


def breaker_lever():
    m = Model("breaker_lever")
    m.box((22, 6, 6), (11, 0, 0), "Steel", 1.6).cyl(6, 24, (24, 0, 0), "Alarm", rot=(90, 0, 0), n=16, bevel=2.4)
    return m


def cupboard():
    m = Model("cupboard")
    m.box((6, 190, 210), (-34, 0, 105), "Teal", 2)
    for y in (-94, 94):
        m.box((72, 8, 210), (0, y, 105), "TealDark", 2)
    for z in (6, 100, 204):
        m.box((72, 184, 9), (0, 0, z), "TealDark", 2)
    for z in (54, 152):
        for i in range(5):
            for j in range(2):
                m.box((10, 34, 40), (-28, -72 + i * 36, z - 20 + j * 41), "Pink", 5)
        for s in (-1, 1):
            m.box((60, 8, 82), (0, s * 87, z), "Pink", 4)
    m.box((14, 176, 24), (30, 0, 222), "Pink", 6).text("SHHH", 22, (38, 0, 221), "Ink", 2)
    return m


def scanner_arch():
    m = Model("scanner_arch")
    for s in (-1, 1):
        m.box((70, 16, 190), (0, s * 70, 95), "Teal", 5).box((74, 20, 12), (0, s * 70, 6), "Ink", 3).box((4, 6, 150), (34, s * 60, 100), "Screen", 1.4).box((4, 6, 150), (-34, s * 60, 100), "Screen", 1.4)
    m.box((76, 160, 34), (0, 0, 200), "TealDark", 7)
    for s in (-1, 1):
        m.text("KNOWS THINGS", 17, (s * 38.6, 0, 200), "Screen", 1.6, (0, 0, 0 if s > 0 else 180))
    m.cyl(3, 18, (0, 0, 224), "Steel", n=8).ball(8, (0, 0, 237), "Alarm", n=16)
    return m


def trolley():
    """Centred on its collision box, 60 x 42 x 9 half size, wheels below."""
    m = Model("trolley")
    m.box((120, 82, 8), (0, 0, 0), "Wood", 2.4).box((122, 84, 5), (0, 0, -5), "TealDark", 2)
    for x in (-44, 44):
        for y in (-34, 34):
            m.cyl(9, 7, (x, y, -17), "Ink", rot=(90, 0, 0), n=18, bevel=1.4).cyl(4, 7.6, (x, y, -17), "Brass", rot=(90, 0, 0), n=12, bevel=.6)
    m.tube([(-58, -36, 0), (-62, -36, 44), (-64, -30, 56), (-64, 30, 56), (-62, 36, 44), (-58, 36, 0)], 3.4, "Brass", 10)
    for s in (-1, 1):
        m.box((112, 4, 7), (2, s * 41, 7), "Brass", 1.6)
    return m


def bell():
    m = Model("bell")
    m.cyl(13, 4, (0, 0, 2), "Ink", n=24, bevel=1.2).lathe([(12.6, 4), (12.8, 6), (11, 12), (6.6, 16.4), (1, 17.8)], (0, 0, 0), "Brass", n=26).cyl(1.6, 5, (0, 0, 19), "Steel", n=10).ball(3, (0, 0, 22), "Brass", (1, 1, .6), n=12)
    m.box((3, 58, 24), (-16, 0, 13), "Cream", 1.6, (0, -12, 0)).text("RING TO OPEN", 7.4, (-14.2, 0, 13), "Ink", .8, (0, -12, 0))
    return m


def board():
    m = Model("board")
    m.box((6, 116, 128), (0, 0, 0), "WoodDark", 2.4).box((4, 102, 114), (3, 0, 0), "Card", 1).box((3, 84, 17), (5.4, 0, 44), "Terracotta", 1).text("CATALOGUE", 13, (7.4, 0, 44), "Cream", 1)
    for y, z, r, c in ((-27, 10, 4, "White"), (18, 14, -5, "Cream"), (-22, -30, -3, "Pink"), (24, -26, 6, "White")):
        m.box((1, 34, 40), (5.4, y, z), c, .3, (r, 0, 0)).ball(2, (6.4, y, z + 16), "Alarm", n=8)
        for i in range(3):
            m.box((1, 24 - i * 5, 2), (6.2, y, z + 5 - i * 6), "Grey", .3, (r, 0, 0))
    return m


def station_clock():
    m = Model("station_clock")
    m.cyl(44, 12, (0, 0, 0), "TealDark", rot=(0, 90, 0), n=40, bevel=4).cyl(38, 4, (5, 0, 0), "Cream", rot=(0, 90, 0), n=40, bevel=1).ring(39, 3, (6, 0, 0), "Brass", (0, 90, 0), 40)
    for h in range(12):
        a = math.radians(h * 30)
        m.box((2, 3.6, 9 if h % 3 == 0 else 5), (7, 31 * math.sin(a), 31 * math.cos(a)), "Ink", .6, (-h * 30, 0, 0))
    m.box((20, 26, 10), (-4, 0, 46), "Brass", 3)
    return m


def clock_hand():
    m = Model("clock_hand")
    m.box((2, 4, 34), (0, 0, 13), "Ink", 1, taper=.5).ball(4, (0, 0, 0), "Terracotta", n=12)
    return m


def lamp():
    m = Model("lamp")
    m.cyl(1.6, 70, (0, 0, -35), "Ink", n=8).lathe([(34, -96), (35, -94), (20, -78), (8, -68), (6, -64)], (0, 0, 0), "TealDark", n=28).ball(14, (0, 0, -93), "Lamp", n=18).ring(34.6, 1.6, (0, 0, -95), "Brass", n=28)
    return m


def bench():
    m = Model("bench")
    for i in range(4):
        m.box((11, 180, 5), (-18 + i * 13, 0, 43), "Wood", 1.6)
    for i in range(3):
        m.box((4, 180, 12), (-30 - i * 2, 0, 56 + i * 16), "Wood", 1.4, (0, -8, 0))
    for y in (-74, 74):
        m.tube([(22, y, 0), (20, y, 38), (-22, y, 38), (-36, y, 94)], 3, "Ink", 8).tube([(-20, y, 38), (-26, y, 0)], 3, "Ink", 8)
        m.tube([(-28, y, 62), (4, y, 66), (20, y, 62), (22, y, 42)], 2.6, "Brass", 8)
    return m


def plant():
    m = Model("plant")
    m.lathe([(18, 0), (20, 2), (25, 40), (28, 41), (28, 48), (24, 48)], (0, 0, 0), "Terracotta", n=24).cyl(23, 2, (0, 0, 47), "WoodDark", bevel=.3)
    for i in range(13):
        a, lift = i * 137.5, 30 + i * 4
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tube([(0, 0, 46), (c * 12, s * 12, 60 + lift), (c * 34, s * 34, 78 + lift)], 1.4, "Leaf", 6).ball(24, (c * 38, s * 38, 80 + lift), "Leaf", (1.05, .46, .1), (0, 24 - i * 3, a), 12)
    return m


def poster(name, back, art):
    m = Model(name)
    m.box((3, 104, 146), (0, 0, 0), "Ink", 1.4).box((2, 94, 136), (1.6, 0, 0), back, .6)
    art(m)
    return m


def poster_a():
    def art(m):
        m.ball(21, (3, 0, 10), "Brass", (.12, 1, 1), n=26).ball(12, (4, -8, 30), "Brass", (.12, 1, 1), n=20).ball(5, (5, -20, 28), "Orange", (.15, 1.5, .6), n=12).ball(2, (6, -11, 33), "Ink", (.3, 1, 1), n=8)
        m.text("IF FOUND,", 14, (3.4, 0, -28), "Cream", 1).text("DO NOT SQUEEZE", 11, (3.4, 0, -46), "Cream", 1)
    return poster("poster_a", "Teal", art)


def poster_b():
    def art(m):
        for i in range(5):
            m.box((1, 7, 50), (3, -28 + i * 14, 22), "Alarm" if i % 2 else "Cream", .3, (18, 0, 0))
        m.text("IT WAS LIKE THAT", 10.4, (3.4, 0, -28), "Cream", 1).text("WHEN WE GOT IT", 10.4, (3.4, 0, -44), "Cream", 1)
    return poster("poster_b", "Ink", art)


def poster_c():
    def art(m):
        m.box((1, 34, 8), (3, 0, 42), "WoodDark", 1).tube([(3, 0, 42), (3, 0, 0), (3, 6, -8), (3, 12, -2)], 2, "Wood", 8).slab([(-34, 20)] + [(34 * math.cos(math.radians(180 - i * 12)), 20 + 30 * math.sin(math.radians(i * 12))) for i in range(16)], 1, (3.4, 0, 0), "Alarm")
        m.text("SOME THINGS", 12, (3.4, 0, -32), "Ink", 1).text("WANT TO LEAVE", 11, (3.4, 0, -48), "Ink", 1)
    return poster("poster_c", "Wall", art)


def train():
    m = Model("train")
    m.box((900, 180, 190), (0, 0, 190), "Terracotta", 16, segs=3).box((904, 184, 16), (0, 0, 150), "Cream", 2).box((880, 160, 26), (0, 0, 292), "Cream", 12).box((890, 170, 26), (0, 0, 86), "Ink", 4)
    for s in (-1, 1):
        for i in range(7):
            m.box((82, 5, 62), (-366 + i * 122, s * 90, 218), "Brass", 9).box((72, 7, 52), (-366 + i * 122, s * 90, 218), "Lamp" if i % 3 else "Ice", 7)
        for x in (-330, -250, 250, 330):
            m.cyl(32, 14, (x, s * 60, 42), "Ink", rot=(90, 0, 0), n=24, bevel=2).cyl(12, 18, (x, s * 60, 42), "Brass", rot=(90, 0, 0), n=16)
        m.text("LATE & PROUD RAILWAYS", 26, (0, s * 93, 128), "Cream", 2, (0, 0, s * 90))
    return m


ALL = [floor, platform, roof, truss, wall_arch, wall_plain, wall_hatch, wall_door, counter_window, lambda: number(1), lambda: number(2), lambda: number(3), counter_end, sign, belt, belt_slat, mat,
       shelf, shelf_plank, scale, breaker, breaker_lever, cupboard, scanner_arch, trolley, bell, board, station_clock, clock_hand, lamp, bench, plant, poster_a, poster_b, poster_c, train]
