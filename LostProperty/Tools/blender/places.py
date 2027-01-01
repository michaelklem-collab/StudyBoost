"""The other places: walls with a different view, what can be seen through them, and the cannon and raccoon that work in all of them."""
import math
from kit import Model
from station import arch_loop, rect, trim, wall


def loop(cy, cz, r, n=28):
    return [(cy + r * math.cos(2 * math.pi * i / n), cz + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def wall_train():
    """Two wide carriage windows with rounded corners, blinds and a luggage rail."""
    m = Model("wall_train")
    def rounded(c, r=26, w=74, z0=128, z1=282):
        pts = []
        for cy, cz, a in ((c + w - r, z1 - r, 0), (c - w + r, z1 - r, 90), (c - w + r, z0 + r, 180), (c + w - r, z0 + r, 270)):
            pts += [(cy + r * math.cos(math.radians(a + k * 18)), cz + r * math.sin(math.radians(a + k * 18))) for k in range(6)]
        return pts
    m.slab(rect(-200, 200, 0, 420), 16, (-8, 0, 0), "Wall", holes=[rounded(-95), rounded(95)])
    m.box((5, 400, 96), (1, 0, 48), "Teal", 0).box((8, 400, 7), (3, 0, 99), "Brass", 1.6).box((7, 400, 14), (3, 0, 7), "TealDark", 1.6)
    for c in (-95, 95):
        m.tube([(2, y, z) for y, z in rounded(c)], 5, "Brass", 8, True).box((20, 150, 6), (8, c, 122), "WoodDark", 2)
        m.box((4, 146, 34), (3, c, 276), "Cream", 1).box((5, 150, 4), (4, c, 258), "Brass", 1).ball(4, (7, c, 251), "Brass", n=10)
        for y in (-48, 0, 48):
            m.box((3, 42, 62), (3.6, c + y, 52), "TealDark", 1).box((3, 34, 54), (4.6, c + y, 52), "Teal", 1)
    m.tube([(34, -200, 330), (34, 200, 330)], 3, "Brass", 8).tube([(20, -200, 326), (20, 200, 326)], 2, "Brass", 8)
    for y in (-180, 0, 180):
        m.tube([(0, y, 344), (20, y, 326), (34, y, 330)], 2.6, "Brass", 8)
    m.box((14, 26, 400), (4, 0, 200), "WoodDark", 3).box((10, 400, 9), (4, 0, 392), "Terracotta", 2).box((14, 400, 14), (5, 0, 410), "Cream", 3)
    for s in (-1, 1):
        m.box((14, 13, 400), (4, s * 193.5, 200), "WoodDark", 3)
    return m


def wall_moon():
    """One enormous porthole."""
    m = Model("wall_moon")
    hole = loop(0, 212, 122, 36)
    m.slab(rect(-200, 200, 0, 420), 16, (-8, 0, 0), "Wall", holes=[hole])
    trim(m, hole, "Terracotta", 9)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        m.cyl(6, 5, (4, 142 * math.cos(a), 212 + 142 * math.sin(a)), "Steel", rot=(0, 90, 0), n=10, bevel=1.4)
    m.box((3, 400, 60), (1, 0, 34), "Teal", 0).box((7, 400, 6), (3, 0, 66), "TealDark", 1.6).box((7, 400, 12), (3, 0, 6), "TealDark", 1.6)
    for s in (-1, 1):
        m.box((16, 20, 420), (3, s * 190, 210), "TealDark", 4).box((9, 7, 300), (10, s * 190, 210), "Screen", 2)
        m.tube([(8, s * 168, 70), (8, s * 168, 396)], 5, "Terracotta" if s > 0 else "Steel", 8)
    m.box((14, 400, 18), (5, 0, 408), "TealDark", 3)
    return m


def night_ground():
    m = Model("night_ground", 70)
    m.box((16000, 16000, 20), (0, 0, -10), "Field", 0)
    for s in (-1, 1):
        for i in range(13):
            m.ball(1500, (-7800 + i * 1300, s * (5600 + i * 977 % 900), -700 - i * 613 % 300), "FieldFar", (1, .6, .8 + (i * 7 % 5) * .08), n=18)
    return m


def sky_stars():
    m = Model("sky_stars")
    for i in range(420):
        a, z = i * 2.39996, .06 + .8 * ((i * .618034) % 1)
        r = math.sqrt(1 - z * z)
        size = (16, 22, 34, 18, 26)[i % 5]
        m.box((size, size, size), (9600 * r * math.cos(a), 9600 * r * math.sin(a), 9600 * z), "Star", 0, (i * 40, i * 25, 0))
    return m


def big_moon():
    m = Model("big_moon").ball(620, mat="Star", n=40)
    for y, z, r in ((-180, 200, 130), (210, 60, 170), (-90, -260, 110), (80, 330, 80), (-330, -40, 90)):
        x = math.sqrt(620 ** 2 - y * y - z * z)
        m.ball(r, (x - 20, y, z), "StarDim", (.3, 1, 1), (0, -math.degrees(math.atan2(z, x)), math.degrees(math.atan2(y, x))), 18)
    return m


def pine():
    m = Model("pine").cyl(26, 120, (0, 0, 60), "WoodDark", n=10)
    for z, r, h in ((210, 175, 250), (350, 140, 220), (480, 100, 200)):
        m.cyl(r, h, (0, 0, z), "FieldFar" if z != 350 else "Field", r2=6, n=12, bevel=6)
    return m


def cottage():
    m = Model("cottage").box((420, 300, 220), (0, 0, 110), "Cream", 8)
    m.slab([(-190, 210), (190, 210), (0, 370)], 470, mat="Terracotta").box((50, 50, 130), (110, 60, 340), "WoodDark", 4)
    for s in (-1, 1):
        for x in (-120, 120):
            m.box((80, 8, 80), (x, s * 150, 125), "Lamp", 2).box((92, 6, 8), (x, s * 153, 82), "WoodDark", 1).box((6, 10, 80), (x, s * 152, 125), "WoodDark", 1)
        m.box((66, 8, 130), (0, s * 150, 65), "TealDark", 3)
    return m


def pole():
    m = Model("pole").cyl(13, 560, (0, 0, 280), "WoodDark", r2=10, n=10).box((16, 190, 16), (0, 0, 500), "Wood", 3).box((16, 140, 14), (0, 0, 440), "Wood", 3)
    for y in (-82, -40, 40, 82):
        m.cyl(6, 20, (0, y, 518), "Ice", n=8)
    return m


def moon_ground():
    m = Model("moon_ground", 70).box((18000, 18000, 20), (0, 0, -10), "Dust", 0)
    k = 0
    for i in range(60):
        a, d = i * 2.39996, 1500 + i * 95
        x, y, r = d * math.cos(a), d * math.sin(a), 130 + i * 71 % 260
        m.lathe([(r * 1.25, 0), (r * 1.08, r * .13), (r * .98, r * .15), (r * .8, r * .03), (0, 1)], (x, y, 0), "DustDark" if i % 3 else "Dust", n=22)
    for i in range(70):
        a, d = i * 2.1, 1100 + i * 61
        m.ball(16 + i * 29 % 46, (d * math.cos(a), d * math.sin(a), 4), "DustDark", (1, .8, .7), (0, 0, i * 50), 8)
    for i in range(16):
        a = i * math.pi / 8
        m.ball(1300, (7600 * math.cos(a), 7600 * math.sin(a), -560 - i * 211 % 300), "Dust", (1, 1, .9 + .1 * (i % 3)), n=16)
    return m


def earth():
    m = Model("earth").ball(900, mat="Sea", n=44)
    for lat, lon, r, sy, sz in ((30, 10, 420, 1, .7), (-15, 30, 330, .7, 1.1), (48, -40, 340, 1.2, .5), (-5, -42, 300, .6, 1), (-50, -5, 260, 1.4, .5), (12, 62, 260, .8, 1)):
        la, lo = math.radians(lat), math.radians(lon)
        m.ball(r, (870 * math.cos(la) * math.cos(lo), 870 * math.cos(la) * math.sin(lo), 870 * math.sin(la)), "Land", (.16, sy, sz), (0, -lat, lon), 18)
    for lat, lon, r in ((8, -12, 300), (40, 38, 260), (-32, 12, 340), (-20, -60, 220), (62, 0, 240)):
        la, lo = math.radians(lat), math.radians(lon)
        m.ball(r, (900 * math.cos(la) * math.cos(lo), 900 * math.cos(la) * math.sin(lo), 900 * math.sin(la)), "Cloud", (.1, 1.5, .28), (0, -lat, lon), 14)
    return m


def rover():
    m = Model("rover").box((230, 130, 34), (0, 0, 74), "White", 10).box((120, 110, 40), (-30, 0, 106), "Orange", 10)
    for x in (-88, 0, 88):
        for s in (-1, 1):
            m.cyl(36, 28, (x, s * 84, 36), "Ink", rot=(90, 0, 0), n=18, bevel=5).cyl(16, 32, (x, s * 84, 36), "Steel", rot=(90, 0, 0), n=12)
    m.cyl(5, 130, (84, 0, 150), "Steel", n=8).box((30, 56, 26), (88, 0, 220), "White", 6)
    for s in (-1, 1):
        m.ball(12, (104, s * 14, 222), "White", (.5, 1, 1), n=12).ball(7, (110, s * 13, 222), "Ink", (.5, 1, 1), n=10)
    m.lathe([(6, 0), (44, 16), (46, 20), (40, 18), (4, 4)], (-70, 0, 150), "Steel", (0, 30, 0), 18).cyl(4, 40, (-70, 0, 136), "Steel", n=8)
    return m


def lander():
    m = Model("lander").cyl(130, 110, (0, 0, 170), "Brass", n=8, bevel=14).cyl(100, 130, (0, 0, 290), "White", r2=74, n=10, bevel=14)
    m.cyl(34, 50, (0, 0, 92), "Steel", r2=18, n=14).ball(24, (0, 0, 372), "Alarm", n=14).cyl(3, 90, (40, 0, 390), "Steel", n=6)
    for a in (45, 135, 225, 315):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.tube([(c * 110, s * 110, 180), (c * 210, s * 210, 20)], 8, "Steel", 8).cyl(38, 10, (c * 214, s * 214, 8), "Steel", n=14)
    m.cyl(30, 10, (90, 0, 290), "Ice", rot=(0, 78, 0), n=18).ring(32, 6, (91, 0, 290), "Terracotta", (0, 78, 0), 18).text("LOST & FOUND 1", 26, (130, 0, 172), "Ink", 3)
    return m


def moon_flag():
    m = Model("moon_flag").cyl(5, 300, (0, 0, 150), "Steel", n=8).box((5, 170, 100), (0, 88, 246), "Terracotta", 2).text("MINE?", 46, (4, 88, 246), "Cream", 2)
    return m.box((30, 30, 8), (0, 0, 4), "DustDark", 3)


def cannon_base():
    """A tray to drop things in at the back, and a carriage at the front. The barrel is separate, because it moves."""
    m = Model("cannon_base").box((74, 82, 42), (-35, 0, 31), "Terracotta", 5, segs=3).box((78, 86, 7), (-35, 0, 51.5), "Cream", 2)
    for s in (-1, 1):
        m.box((78, 6, 12), (-35, s * 40, 58), "Brass", 2)
    m.box((6, 86, 12), (-71, 0, 58), "Brass", 2).box((6, 86, 12), (1, 0, 58), "Brass", 2)
    m.box((3, 70, 26), (-72.6, 0, 30), "Cream", 1, (0, 0, 0)).text("PUT IT IN HERE", 8.4, (-74.6, 0, 30), "Ink", 1, (0, 0, 180))
    for s in (-1, 1):
        m.text("EXPRESS RETURNS", 7.6, (-35, s * 41.4, 30), "Cream", 1, (0, 0, s * 90))
        m.box((84, 8, 30), (18, s * 24, 58), "Wood", 4, (0, 14, 0)).cyl(29, 9, (30, s * 46, 29), "WoodDark", rot=(90, 0, 0), n=24, bevel=2).ring(25, 4, (30, s * 46, 29), "Brass", (90, 0, 0), 24)
        m.cyl(8, 14, (30, s * 47, 29), "Brass", rot=(90, 0, 0), n=14)
        for a in range(0, 180, 45):
            m.box((48, 5, 5), (30, s * 46, 29), "Wood", 1, (0, a, 0))
    m.cyl(5, 92, (30, 0, 29), "Steel", rot=(90, 0, 0), n=10).cyl(20, 20, (30, 0, 62), "Steel", n=18)
    return m


def cannon_barrel():
    """Pivots on the origin and points along +X."""
    m = Model("cannon_barrel")
    m.lathe([(8, -40), (19, -36), (25, -24), (26, -6), (23, 30), (22, 66), (27, 72), (28, 82), (24, 86), (19, 86), (18, 20)], (0, 0, 0), "TealDark", (0, 90, 0), 28)
    m.ring(26.4, 3, (-6, 0, 0), "Brass", (0, 90, 0)).ring(23.4, 2.6, (30, 0, 0), "Brass", (0, 90, 0)).ball(8, (-44, 0, 0), "Brass", n=14).cyl(17.6, 2, (70, 0, 0), "Night", rot=(0, 90, 0), bevel=0, n=22)
    m.tube([(-22, 0, 24), (-26, 0, 33), (-22, 0, 40), (-28, 0, 46)], 2.2, "Cream", 8).ball(3.4, (-29, 0, 48), "Alarm", n=10)
    for s in (-1, 1):  # it looks where it's pointing
        m.ball(7.5, (52, s * 9, 23), "White", (.7, 1, 1.1), n=14).ball(4, (57, s * 8.6, 24), "Ink", (.6, 1, 1.1), n=10).box((3, 11, 3), (54, s * 9.5, 33), "Ink", 1, (s * -16, 0, 0))
    return m


def raccoon():
    """Feet on the ground, facing +X, with its hands out ready for somebody else's belongings."""
    m = Model("raccoon")
    m.ball(19, (-4, 0, 24), "Grey", (1.25, 1, .95), (0, -14, 0)).ball(14, (1, 0, 21), "Cream", (1.1, .9, .85))
    m.ball(16, (20, 0, 40), "Grey", (1, 1.12, .92)).ball(8.5, (33, 0, 35), "Cream", (1.25, .95, .75)).ball(3.4, (43, 0, 37.5), "Ink", n=12)
    for s in (-1, 1):
        m.ball(7.4, (30, s * 8, 42), "Ink", (.62, 1.25, .85), (0, 0, s * 20), 16).ball(4.2, (33.4, s * 7.4, 43), "White", (.6, 1, 1.15), n=12).ball(2.3, (35.6, s * 6.8, 43), "Ink", (.6, 1, 1.15), n=10)
        m.ball(5.4, (16, s * 12.5, 54), "Grey", (.5, 1, 1.1), n=12).ball(3.3, (18, s * 12.5, 54), "Pink", (.5, 1, 1.1), n=10)
        m.tube([(8, s * 13, 22), (22, s * 15, 16), (33, s * 9, 20)], [5.4, 4.6, 4], "Ink", 10).ball(4.8, (35, s * 8, 21), "Ink", n=12)
        m.tube([(-10, s * 11, 14), (-9, s * 13, 5)], [6.5, 5], "Ink", 10).ball(6.2, (-4, s * 13, 4.4), "Ink", (1.5, .9, .7), n=12)
    tail = [(-24, 0, 24), (-36, 0, 27), (-47, 0, 35), (-54, 0, 46), (-56, 0, 58), (-53, 0, 67)]
    for i, (a, b) in enumerate(zip(tail, tail[1:])):
        m.tube([a, b], [(7, 9, 10, 9.6, 7.4)[i], (9, 10, 9.6, 7.4, 3)[i]], "Ink" if i % 2 else "Grey", 14)
    m.box((3, 20, 12), (-2, 0, 44), "Terracotta", 1, (0, 62, 0))  # a small, unconvincing scarf
    return m


ALL = [wall_train, wall_moon, night_ground, sky_stars, big_moon, pine, cottage, pole, moon_ground, earth, rover, lander, moon_flag, cannon_base, cannon_barrel, raccoon]
