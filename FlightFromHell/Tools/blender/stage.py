"""Sets for the twenty endings. These are looked at, never walked on."""
import math
import random
from kit import Model
from parts import TAU
from world import ring


def whole(name, patched=False, broken=False):
    """The aeroplane from outside, a third of its real size, nose along +X, belly at z = -130."""
    m = Model(name)
    m.lathe([(8, -640), (36, -560), (76, -400), (110, -200), (116, 120), (108, 330), (84, 470), (40, 560), (6, 590)], (0, 0, 0), "Body", (0, 90, 0), 26)
    m.ball(18, (588, 0, 0), "Red", n=12).ring(117, 7, (0, 0, 0), "Trim", (0, 90, 0), 26, 6)
    for s in (-1, 1):
        for i in range(10):
            m.box((32, 6, 28), (-240 + i * 58, s * 112, 30), "Ink", 7, segs=1)
        m.box((620, 7, 20), (20, s * 113, -8), "Stripe", 3, segs=1).ball(28, (480, s * 64, -10), "White", (.6, .7, 1), (0, 0, s * 34), 12).ball(13, (498, s * 72, -8), "Ink", (.6, .7, 1), (0, 0, s * 34), 9)
        m.box((54, 80, 36), (478, s * 36, 62), "Ink", 9, (0, 30, s * 20), segs=1)
        if not (broken and s > 0):
            m.flat([(130, s * 60), (30, s * 640), (-90, s * 640), (-90, s * 60)], 16, (0, 0, -40), "Body", bevel=4).flat([(50, s * 540), (28, s * 642), (-92, s * 642), (-90, s * 540)], 20, (0, 0, -40), "Stripe", bevel=4)
            m.cyl(38, 130, (110, s * 270, -78), "Body", 30, rot=(0, 90, 0), n=18).cyl(31, 6, (176, s * 270, -78), "Ink", rot=(0, 90, 0), n=18).ball(9, (180, s * 270, -78), "Red", n=8)
        else:
            m.flat([(130, 60), (100, 250), (60, 210), (20, 260), (-20, 220), (-80, 250), (-90, 60)], 16, (0, 0, -40), "Body", bevel=4)
        m.flat([(-460, s * 30), (-600, s * 230), (-670, s * 230), (-640, s * 20)], 12, (0, 0, 46), "Body", bevel=3).box((16, 10, 50), (-60, s * 60, -120), "Steel", 2, segs=1).ring(17, 9, (-60, s * 60, -140), "Ink", (90, 0, 0), 14, 7)
    m.slab([(450, 60), (590, 290), (690, 300), (640, 30)], 16, (0, 0, 0), "Stripe", (0, 0, 90), 4).ring(14, 8, (400, 0, -140), "Ink", (90, 0, 0), 14, 7).box((12, 8, 50), (400, 0, -115), "Steel", 2, segs=1).text("HELL AIR", 52, (-20, -119, 66), "Stripe", 4, (0, 0, -90)).text("HELL AIR", 52, (-20, 119, 66), "Stripe", 4, (0, 0, 90))
    if patched or broken:
        d = random.Random(4)
        for i in range(9):
            a, x = d.uniform(.2, 2.9), d.uniform(-300, 330)
            m.box((70, 56, 9), (x, 113 * math.cos(a), 113 * math.sin(a)), ("Wood", "Card", "Steel")[i % 3], 2, (90 - math.degrees(a), 0, d.uniform(-20, 20)), segs=1)
        m.ring(119, 5, (-130, 0, 0), "Card", (0, 90, 0), 24, 5).ring(117, 5, (200, 0, 0), "Card", (0, 88, 0), 24, 5)
    if broken:
        for i in range(5):
            m.ball(44 + i * 10, (-90 - i * 50, 190, 10 + i * 46), "Rubber", n=8)
    return m


def plane_planter():
    m = whole("plane_planter")
    for i in range(16):
        x = -380 + i * 52
        m.ball(40, (x, (-1) ** i * 34, 112), "Leaf" if i % 2 else "LeafLight", n=8).ball(17, (x + 14, (-1) ** i * 40, 148), ("Pink", "Yellow", "Red")[i % 3], n=7)
    return m


def stage_sea():
    m = Model("stage_sea", 70)
    m.cyl(9000, 20, (0, 0, -10), "Sea", n=40, bevel=0)
    d = random.Random(5)
    for i in range(70):
        a, r = d.uniform(0, TAU), 500 + 6500 * d.random()
        m.ball(d.uniform(50, 180), (r * math.cos(a), r * math.sin(a), 0), "White", (1, .15, .04), (0, 0, d.uniform(-20, 20)), 8)
    return m


def stage_field():
    m = Model("stage_field", 70)
    m.cyl(9000, 20, (0, 0, -10), "Grass", n=40, bevel=0)
    for i in range(12):
        m.box((2600, 60, 8), (200, -1900 + i * 340 if abs(-1900 + i * 340) > 900 else 2400 + i * 300, 2), "WoodDark", 2, segs=1)
    for i in range(9):
        m.ball(900, (5200 + 500 * math.sin(i), -4800 + i * 1200, -420), "LeafLight" if i % 2 else "Leaf", (1, 1, .8), n=14)
    d = random.Random(7)
    for i in range(60):
        m.ball(18, (d.uniform(-1500, 1800), d.uniform(-1500, 1500), 2), "Leaf", (1, 1, .9), n=6)
    return m


def stage_runway():
    m = Model("stage_runway", 70)
    m.cyl(9000, 20, (0, 0, -10), "Grass", n=40, bevel=0).box((11000, 1500, 6), (-2000, 0, 2), "Tarmac", 0).box((1700, 4200, 6), (1700, 0, 1), "Tarmac", 0)
    for i in range(18):
        m.box((260, 34, 3), (-7000 + i * 440, 0, 6), "White", 0)
    for i in range(16):
        for s in (-1, 1):
            m.ball(16, (-7000 + i * 520, s * 760, 12), "Lamp", n=7)
    return m


def stage_ice():
    m = Model("stage_ice", 70)
    m.cyl(9000, 20, (0, 0, -10), "White", n=40, bevel=0)
    for i in range(11):
        m.cyl(900, 1300 + i % 3 * 500, (5600 + 400 * math.sin(i * 2), -5000 + i * 1000, 500), "Ice" if i % 2 else "White", 60, 0, n=7)
    d = random.Random(4)
    for i in range(40):
        m.ball(d.uniform(60, 200), (d.uniform(-2500, 3000), d.uniform(-2500, 2500), -10), "White", (1, 1, .25), n=8)
    return m


def stage_moon():
    m = Model("stage_moon", 70)
    m.cyl(8000, 20, (0, 0, -10), "Grey", n=40, bevel=0)
    d = random.Random(3)
    for i in range(26):
        x, y, r = d.uniform(-2600, 3400), d.uniform(-2600, 2600), d.uniform(60, 300)
        if abs(x) < 700 and abs(y) < 500:
            continue
        m.ring(r, r * .16, (x, y, 0), "Steel", n=18, m=6).cyl(r * .9, 4, (x, y, 1), "Ink", n=16, bevel=0)
    for i in range(150):
        a, b = d.uniform(0, TAU), d.uniform(.02, 1.3)
        m.ball(d.uniform(12, 34), (7600 * math.cos(a) * math.cos(b), 7600 * math.sin(a) * math.cos(b), 7600 * math.sin(b)), "Star", n=5)
    return m


def earth_far():
    m = Model("earth_far")
    m.ball(700, (0, 0, 0), "Sea", n=28)
    d = random.Random(2)
    for i in range(16):
        a, b = d.uniform(0, TAU), d.uniform(-1.2, 1.2)
        m.ball(210, (540 * math.cos(a) * math.cos(b), 540 * math.sin(a) * math.cos(b), 540 * math.sin(b)), "Leaf" if i % 4 else "Cloud", n=9)
    return m


def airport(name="airport", roof="Stripe", snow=False):
    m = Model(name)
    m.box((500, 2600, 360), (-250, 0, 180), "Cream", 10, segs=1).box((540, 2660, 50), (-250, 0, 380), "White" if snow else roof, 10, segs=1).box((20, 2300, 190), (6, 0, 170), "Ice", 4, segs=1)
    for i in range(12):
        m.box((30, 18, 200), (10, -1100 + i * 200, 170), "White", 3, segs=1)
    m.cyl(90, 900, (-300, 900, 450), "Cream", 74, n=16).cyl(190, 130, (-300, 900, 940), "Ice", 220, n=16).cyl(226, 40, (-300, 900, 1020), "White" if snow else roof, n=16).cyl(8, 200, (-300, 900, 1130), "Red", n=6)
    m.box((20, 900, 120), (30, 0, 470), roof, 6, segs=1)
    return m.text("WRONG AIRPORT" if snow else "AIRPORT", 92 if snow else 110, (44, 0, 470), "White", 6)


def red_carpet():
    m = Model("red_carpet")
    return m.box((1300, 260, 5), (0, 0, 2), "Red", 1, segs=1).box((1300, 14, 7), (0, 122, 2), "Gold", 1, segs=1).box((1300, 14, 7), (0, -122, 2), "Gold", 1, segs=1)


def balloons():
    m = Model("balloons")
    for i in range(7):
        x, y, z = 46 * math.cos(i * 2.2), 46 * math.sin(i * 2.2), 230 + i * 31 % 90
        m.ball(32, (x, y, z), ("Red", "Yellow", "Teal", "Pink", "Leaf", "Orange", "GlowPurple")[i], (1, 1, 1.2), n=12).tube([(x, y, z - 38), (x * .5, y * .5, 110), (0, 0, 12)], 1, "White", 4)
    return m.ball(16, (0, 0, 10), "Gold", n=8)


def raft():
    m = Model("raft")
    for s in (-1, 1):
        m.tube([(-190, s * 130, 0), (190, s * 130, 0)], 26, "Orange", 10).tube([(s * 190, -130, 0), (s * 190, 130, 0)], 26, "Orange", 10)
    return m.box((380, 260, 10), (0, 0, -4), "Yellow", 3, segs=1)


def isle():
    m = Model("isle", 60)
    m.lathe([(900, -60), (760, 20), (640, 74), (560, 80)], (0, 0, 0), "Sand", n=26).flat(ring(470, 20, .06, 3), 5, (40, 0, 80), "Grass")
    return m


def farmhouse():
    m = Model("farmhouse")
    m.box((420, 560, 300), (0, 0, 150), "Red", 6, segs=1).slab([(-310, 290), (310, 290), (0, 500)], 470, (0, 0, 0), "WoodDark", bevel=4).box((8, 90, 190), (212, 0, 95), "White", 3, segs=1)
    for y in (-180, 180):
        m.box((8, 90, 80), (212, y, 180), "Lamp", 3, segs=1)
    return m


def fence():
    m = Model("fence")
    for x in (-180, -60, 60, 180):
        m.box((16, 12, 110), (x, 0, 55), "White", 2, segs=1)
    return m.box((400, 7, 14), (0, 8, 40), "White", 2, segs=1).box((400, 7, 14), (0, 8, 80), "White", 2, segs=1)


def scarecrow():
    m = Model("scarecrow")
    m.cyl(6, 200, (0, 0, 100), "Wood", n=7).box((12, 190, 12), (0, 0, 140), "Wood", 2, segs=1).box((34, 80, 80), (0, 0, 120), "Teal", 10, segs=1).ball(27, (0, 0, 196), "Card", n=12).lathe([(46, 0), (47, 3), (24, 6), (18, 36), (2, 42)], (0, 0, 212), "WoodDark", n=14)
    for s in (-1, 1):
        m.ball(4.4, (25, s * 9, 200), "Ink", n=7).ball(14, (0, s * 100, 140), "Yellow", n=8)
    return m


def snow_airport():
    return airport("snow_airport", "Teal", True)


def spotlight():
    m = Model("spotlight")
    return m.cyl(26, 10, (0, 0, 5), "Ink", n=12).cyl(5, 120, (0, 0, 66), "Steel", n=8).cyl(28, 60, (8, 0, 138), "Ink", 36, rot=(0, 70, 0), n=14).cyl(33, 4, (38, 0, 149), "Lamp", rot=(0, 70, 0), n=14)


def statue_base():
    m = Model("statue_base")
    return m.box((180, 220, 60), (0, 0, 30), "Rock", 6, segs=1).box((140, 180, 40), (0, 0, 75), "Cream", 5, segs=1).box((6, 120, 26), (-92, 0, 32), "Gold", 2, segs=1)


def statue_pilot():
    m = Model("statue_pilot")
    for s in (-1, 1):
        m.cyl(11, 46, (0, s * 13, 23), "Gold", n=10).tube([(0, s * 26, 92), (12, s * 52, 100 if s > 0 else 80), (26, s * 58, 130 if s > 0 else 60)], 8, "Gold", 8)
    return m.lathe([(24, 40), (28, 60), (30, 96), (14, 112)], (0, 0, 0), "Gold", n=16).ball(23, (0, 0, 130), "Gold", n=16).lathe([(25, 0), (26, 2), (25, 8), (32, 17), (30, 20), (4, 22)], (0, 0, 142), "Gold", n=18).tube([(22, 0, 122), (22, 9, 120), (14, 24, 130)], 4, "Gold", 7).tube([(22, 0, 122), (22, -9, 120), (14, -24, 130)], 4, "Gold", 7)


def set_cockpit():
    m = Model("set_cockpit")
    m.box((900, 620, 20), (-200, 0, -10), "Carpet", 0).box((20, 620, 90), (250, 0, 45), "Ink", 4, segs=1).box((70, 560, 14), (226, 0, 92), "Trim", 4, segs=1)
    for s in (-1, 1):
        m.box((900, 16, 330), (-200, s * 308, 165), "Inner", 0).tube([(255, s * 110, 92), (255, s * 100, 330)], 10, "Trim", 8).tube([(255, s * 300, 92), (255, s * 296, 330)], 12, "Trim", 8).box((60, 60, 14), (110, s * 75, 50), "SeatA", 5, segs=1).box((14, 60, 80), (76, s * 75, 90), "SeatA", 6, segs=1)
    for i in range(9):
        m.cyl(17, 5, (204, -200 + i * 50, 70), "Screen" if i % 3 else "Lamp", rot=(0, -66, 0), n=14)
    return m.box((900, 620, 20), (-200, 0, 340), "Cream", 0).box((16, 620, 330), (-640, 0, 165), "Inner", 0)


def set_cabin():
    m = Model("set_cabin")
    m.box((1500, 600, 20), (200, 0, -10), "Carpet", 0).box((1500, 600, 16), (200, 0, 316), "Cream", 0)
    for s in (-1, 1):
        m.box((1500, 14, 130), (200, s * 300, 65), "Inner", 0).box((1500, 14, 100), (200, s * 300, 260), "Inner", 0)
        for i in range(9):
            m.box((60, 14, 90), (-500 + i * 175, s * 300, 170), "Inner", 0)
        m.slab([(0, 0), (s * 100, 0), (s * 100, 60), (s * 10, 60)][:: s], 1500, (200, s * 190, 236), "White", bevel=3)
        for i in range(6):
            x = -10 + i * 160
            m.box((60, 84, 14), (x, s * 120, 40), "SeatA", 5, segs=1).box((15, 80, 78), (x + 30, s * 120, 84), "SeatA", 6, (0, 8, 0), segs=1).box((11, 46, 24), (x + 36, s * 120, 130), "SeatB", 5, (0, 8, 0), segs=1).box((40, 10, 34), (x, s * 120, 17), "Steel", 2, segs=1)
    return m.box((14, 600, 320), (940, 0, 160), "Inner", 0).box((40, 1, 1), (0, 0, -40), "Ink", 0)


def cobweb():
    m = Model("cobweb")
    for i in range(6):
        a = math.radians(180 + i * 18)
        m.tube([(0, 0, 60), (0, 80 * math.cos(a), 60 + 80 * math.sin(a))], 1, "White", 4)
    for r in (26, 48, 70):
        m.tube([(0, r * math.cos(math.radians(180 + i * 18)), 60 + r * math.sin(math.radians(180 + i * 18))) for i in range(6)], .9, "White", 4)
    return m


def set_bathroom():
    """A cubicle with no front, in a corridor."""
    m = Model("set_bathroom")
    m.box((1100, 1500, 10), (-300, 200, -5), "Carpet", 0).box((320, 290, 6), (60, 0, 1), "White", 0).box((12, 290, 300), (214, 0, 150), "Teal", 0)
    for s in (-1, 1):
        m.box((320, 12, 300), (60, s * 145, 150), "White", 0)
    for z in range(20, 300, 40):
        m.box((3, 288, 3), (207, 0, z), "White", 0)
    m.box((16, 900, 300), (-92, 600, 150), "Inner", 0).box((16, 500, 300), (-92, -400, 150), "Inner", 0).text("TOILET", 30, (-102, 230, 230), "Ink", 2, (0, 0, 180))
    return m.lathe([(17, 0), (20, 36), (24, 44), (8, 40)], (120, 0, 0), "White", n=18).box((18, 46, 46), (160, 0, 64), "White", 5, segs=1).ball(20, (40, 0, 292), "Lamp", (1, 1, .3), n=10)


def mansion():
    m = Model("mansion")
    m.box((500, 1000, 420), (-200, 0, 210), "White", 8, segs=1).box((560, 1060, 40), (-200, 0, 430), "Gold", 8, segs=1).slab([(-380, 0), (380, 0), (0, 170)], 120, (70, 0, 440), "White", bevel=4).box((10, 130, 230), (54, 0, 115), "Gold", 5, segs=1)
    for i in range(6):
        m.cyl(26, 420, (100, -350 + i * 140, 210), "White", 22, n=12)
    for i in (-1, 1):
        for z in (110, 290):
            m.box((8, 110, 110), (54, i * 260, z), "Ice", 4, segs=1)
    return m.ball(60, (-200, 0, 510), "Gold", n=14)


def gold_pile():
    m = Model("gold_pile")
    d = random.Random(1)
    m.ball(90, (0, 0, 0), "Gold", (1, 1, .6), n=12)
    for i in range(34):
        a, r = d.uniform(0, TAU), 110 * math.sqrt(d.random())
        m.cyl(14, 5, (r * math.cos(a), r * math.sin(a), max(3, 56 - r * .45)), "Gold", rot=(d.uniform(-40, 40), d.uniform(-40, 40), 0), n=9, bevel=1)
    return m.ball(13, (30, 20, 54), "Red", n=7).ball(12, (-34, 30, 46), "Ice", n=7)


def maze_table():
    m = Model("maze_table")
    m.box((340, 340, 12), (0, 0, 86), "White", 3, segs=1).cyl(30, 84, (0, 0, 42), "Steel", n=12)
    d = random.Random(9)
    for i in range(6):
        for k in range(6):
            if d.random() < .75:
                m.box((54, 5, 20) if d.random() < .5 else (5, 54, 20), (-135 + i * 54, -135 + k * 54, 100), "Teal", 1, segs=1)
    return m.slab([(-20, 0), (20, 0), (20, 26)], 22, (140, 130, 92), "Yellow", bevel=1)


def screens():
    m = Model("screens")
    for i in range(6):
        m.box((16, 120, 84), (0, -130 + i % 3 * 130, 110 + i // 3 * 98), "Ink", 5, segs=1).box((18, 106, 70), (1, -130 + i % 3 * 130, 110 + i // 3 * 98), "Screen" if i % 2 else "Ice", 3, segs=1)
    return m.box((70, 420, 12), (24, 0, 56), "Steel", 3, segs=1)


def captain_hut():
    m = Model("captain_hut")
    m.box((260, 300, 200), (0, 0, 100), "Wood", 5, segs=1).slab([(-190, 190), (190, 190), (0, 330)], 320, (0, 0, 0), "Leaf", bevel=4).box((8, 80, 150), (132, 0, 75), "Night", 3, segs=1).text("COCKPIT", 30, (136, 0, 172), "White", 3)
    return m.ring(34, 7, (134, 100, 110), "Trim", (0, 90, 0), 18, 7).cyl(5, 160, (-60, 90, 300), "Steel", n=6).box((60, 4, 36), (-30, 90, 360), "Stripe", 1, segs=1)


def coffee_shop():
    m = Model("coffee_shop")
    m.box((90, 420, 110), (90, 0, 55), "WoodDark", 5, segs=1).box((110, 440, 12), (90, 0, 114), "Cream", 3, segs=1).box((20, 420, 320), (-80, 0, 160), "TealDark", 4, segs=1).box((60, 90, 80), (80, 120, 160), "Steel", 6, segs=1).box((12, 300, 70), (-60, 0, 270), "Ink", 4, segs=1)
    for i in range(5):
        m.cyl(12, 24, (90, -150 + i * 44, 132), "White", 15, n=10)
    return m.text("COFFEE", 54, (-52, 0, 270), "Lamp", 4)


def departures():
    m = Model("departures")
    m.box((26, 460, 240), (0, 0, 260), "Ink", 7, segs=1).box((20, 436, 216), (6, 0, 260), "Night", 4, segs=1).text("DEPARTURES", 38, (17, 0, 340), "Lamp", 2).text("404   HELL   NOW", 32, (17, 0, 285), "Alarm", 2).text("404   HELL   NOW", 32, (17, 0, 240), "Alarm", 2).text("404   HELL   NOW", 32, (17, 0, 195), "Alarm", 2)
    for s in (-1, 1):
        m.cyl(8, 150, (0, s * 180, 75), "Steel", n=8)
    return m


def jet_boat():
    m = Model("jet_boat")
    m.slab([(-70, 50), (-50, 0), (50, 0), (70, 50)], 260, (-20, 0, 0), "Red", bevel=4).cyl(62, 120, (150, 0, 30), "Red", 4, 0, (0, 90, 0), 8).box((8, 90, 40), (50, 0, 72), "Ice", 2, (0, -30, 0), segs=1).box((50, 70, 50), (-150, 0, 50), "Ink", 8, segs=1)
    return m.ball(50, (-210, 0, 10), "White", (1.6, 1, .6), n=9)


def podium():
    m = Model("podium")
    return m.box((150, 170, 100), (0, 0, 50), "White", 5, segs=1).box((130, 160, 66), (0, 165, 33), "Cream", 5, segs=1).box((130, 160, 44), (0, -165, 22), "Cream", 5, segs=1).text("1", 70, (76, 0, 52), "Gold", 4).text("2", 44, (66, 165, 34), "Steel", 4).text("3", 34, (66, -165, 23), "Wood", 4)


def medal():
    m = Model("medal")
    return m.cyl(20, 4, (0, 0, 0), "Gold", rot=(0, 90, 0), n=18).slab([(-4, 18), (4, 18), (20, 60), (8, 60)], 2, (0, 0, 0), "Red").slab([(4, 18), (-4, 18), (-20, 60), (-8, 60)][::-1], 2, (0, 0, 0), "Teal").ball(6, (3, 5, -4), "Brass", n=8)


def volcano_far():
    m = Model("volcano_far", 50)
    m.lathe([(900, 0), (640, 240), (400, 560), (230, 820), (180, 830), (150, 760)], (0, 0, 0), "Rock", n=16).cyl(160, 20, (0, 0, 780), "Lava", n=14)
    for i in range(5):
        a = i * 1.3
        m.tube([(190 * math.cos(a), 190 * math.sin(a), 830), (420 * math.cos(a), 420 * math.sin(a), 550), (660 * math.cos(a + .1), 660 * math.sin(a + .1), 240)], [40, 34, 20], "Lava", 7)
    for i in range(6):
        m.ball(150 + i * 26, (i * 30 - 60, i * 44 - 100, 960 + i * 150), "Rubber", n=9)
    return m


def lava_ball():
    m = Model("lava_ball")
    return m.ball(50, (0, 0, 0), "Night", n=7).ball(42, (14, 8, 10), "Lava", n=7).ball(34, (-34, 0, 16), "Lava", n=7).ball(26, (-70, 0, 26), "Orange", n=7)


def throne():
    m = Model("throne")
    m.box((120, 150, 30), (0, 0, 15), "Steel", 4, segs=1).box((80, 90, 56), (0, 0, 60), "SeatA", 6, segs=1).box((24, 110, 200), (-46, 0, 130), "Steel", 6, segs=1)
    for i in range(5):
        a = -50 + i * 25
        m.box((8, 22, 130), (-50, 74 * math.sin(math.radians(a)), 230 + 30 * math.cos(math.radians(a))), "Orange" if i % 2 else "Grey", 3, (-a, 0, 0), segs=1)
    return m.ring(24, 9, (0, 62, 96), "Ink", (90, 0, 0), 14, 7).ring(24, 9, (0, -62, 96), "Ink", (90, 0, 0), 14, 7)


def set_terminal():
    m = Model("set_terminal")
    m.box((2200, 1800, 20), (200, 0, -10), "Cream", 0).box((20, 1800, 600), (1200, 0, 300), "Grey", 0)
    for s in (-1, 1):
        m.box((2200, 20, 600), (200, s * 900, 300), "Ice", 0)
        for i in range(8):
            m.box((26, 30, 600), (-800 + i * 280, s * 890, 300), "Steel", 3, segs=1)
    for i in range(6):
        m.box((1400, 8, 4), (200, -500 + i * 200, 1), "Grey", 0)
    return m.box((2200, 1800, 20), (200, 0, 610), "Night", 0).box((400, 100, 10), (200, 0, 596), "Lamp", 2, segs=1).text("ARRIVALS", 90, (1186, 420, 420), "Ink", 4, (0, 0, 180)) 


def paper():
    m = Model("paper")
    m.box((3, 30, 40), (0, 0, 0), "White", .5)
    for i in range(5):
        m.box((3.6, 20, 2), (0, 0, 12 - i * 6), "Ink", 0)
    return m


def bench():
    m = Model("bench")
    for i in range(4):
        m.box((48, 50, 8), (0, -84 + i * 56, 42), "Teal", 3, segs=1).box((8, 50, 46), (-24, -84 + i * 56, 72), "Teal", 3, (0, -8, 0), segs=1)
    return m.box((12, 230, 10), (0, 0, 34), "Steel", 2, segs=1).box((40, 8, 34), (0, -80, 17), "Steel", 2, segs=1).box((40, 8, 34), (0, 80, 17), "Steel", 2, segs=1)


def trolley():
    m = Model("trolley")
    m.box((110, 66, 8), (0, 0, 22), "Steel", 2, segs=1).tube([(-52, -30, 24), (-60, -30, 100), (-60, 30, 100), (-52, 30, 24)], 4, "Red", 8).box((60, 40, 44), (10, 0, 48), "SeatA", 5, segs=1).box((44, 34, 32), (14, 2, 86), "SeatB", 5, segs=1)
    for x in (-40, 40):
        for y in (-26, 26):
            m.cyl(9, 7, (x, y, 9), "Ink", rot=(90, 0, 0), n=10)
    return m


ALL = [lambda: whole("plane_whole"), lambda: whole("plane_patched", True), lambda: whole("plane_broken", False, True), plane_planter, stage_sea, stage_field, stage_runway, stage_ice, stage_moon, earth_far, airport, snow_airport, red_carpet, balloons, raft, isle, farmhouse,
       fence, scarecrow, spotlight, statue_base, statue_pilot, set_cockpit, set_cabin, cobweb, set_bathroom, mansion, gold_pile, maze_table, screens, captain_hut, coffee_shop, departures, jet_boat, podium, medal, volcano_far, lava_ball, throne, set_terminal, paper, bench, trolley]
