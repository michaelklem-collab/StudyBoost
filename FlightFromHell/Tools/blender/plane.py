"""The aeroplane, in 400 cm lengths that fit together, and everything screwed to it. Positions match Core/FFPlane.cpp.
Models face +X. The game's right is this file's -Y."""
import math
from kit import Model

R = 300  # cabin half width, to the outside


def rounded(cx, cz, w, h, r=18, n=4):
    out = []
    for x, z, a in ((cx + w / 2 - r, cz + h / 2 - r, 0), (cx - w / 2 + r, cz + h / 2 - r, 90), (cx - w / 2 + r, cz - h / 2 + r, 180), (cx + w / 2 - r, cz - h / 2 + r, 270)):
        out += [(x + r * math.cos(math.radians(a + 90 * i / n)), z + r * math.sin(math.radians(a + 90 * i / n))) for i in range(n + 1)]
    return out


def rect(a, b, c, d):
    return [(a, c), (b, c), (b, d), (a, d)]


def side_wall(name, holes, door=None):
    """A stretch of wall on the game's right. Everything is drawn in the XZ plane and turned."""
    m = Model(name)
    # the slab kit works in YZ, so build along Y and turn a quarter
    cut = holes + ([door] if door else [])
    turn = (0, 0, 90)  # local (y, z) becomes (-x, z); all openings are symmetric
    m.slab(rect(-200, 200, 0, 312), 8, (0, -288, 0), "Inner", turn, holes=[h for h in holes if min(z for _, z in h) > 0] + ([door] if door and max(z for _, z in door) > 0 else []))
    m.slab(rect(-200, 200, -350, 0), 8, (0, -288, 0), "Steel", turn, holes=[door] if door and max(z for _, z in door) <= 0 else [])
    m.slab(rect(-200, 200, -350, 312), 10, (0, -306, 0), "Body", turn, holes=cut)
    for h in holes:
        m.tube([(x, -283, z) for x, z in h], 5, "White", 8, True).tube([(x, -312, z) for x, z in h], 4, "Trim", 8, True)
        m.box((96, 3, 20), (sum(x for x, _ in h) / len(h), -283, 212), "Cream", 1)
    if door:
        m.tube([(x, -284, z) for x, z in door], 7, "Trim", 8, True).tube([(x, -313, z) for x, z in door], 6, "Stripe", 8, True)
    bits = [(-200, 200)] if not door else [(-200, min(x for x, _ in door) - 6), (max(x for x, _ in door) + 6, 200)]
    top = door and max(z for _, z in door) > 0
    for a, b in (bits if top else [(-200, 200)]):
        m.box((b - a, 4, 62), ((a + b) / 2, -283, 34), "Carpet", 0).box((b - a, 7, 7), ((a + b) / 2, -282, 68), "Trim", 1.5, segs=1)
        m.box((b - a, 5, 34), ((a + b) / 2, -313, 64), "Stripe", 1, segs=1).box((b - a, 5, 10), ((a + b) / 2, -313, 36), "Trim", 1, segs=1)
    for x in (-199, 199) if door and not top else (-199, 0, 199):
        m.box((12, 10, 318), (x, -282, -175), "Grey", 2, segs=1)
    return m


def hull_side():
    return side_wall("hull_side", [rounded(-95, 160, 92, 84), rounded(95, 160, 92, 84)])


def hull_side_door():
    return side_wall("hull_side_door", [rounded(-140, 160, 70, 84), rounded(140, 160, 70, 84)], rounded(0, 110, 140, 220, 16))


def hull_side_cargo():
    return side_wall("hull_side_cargo", [rounded(-95, 160, 92, 84), rounded(95, 160, 92, 84)], rounded(0, -195, 360, 270, 12))


def arch(r0, z0, rise, n=12):
    return [(r0 * math.cos(math.pi * i / n), z0 + rise * math.sin(math.pi * i / n)) for i in range(n + 1)]


def hull_roof():
    m = Model("hull_roof")
    m.slab(arch(311, 300, 105) + arch(290, 300, 84)[::-1], 400, (0, 0, 0), "Body")
    m.slab(rect(-290, 290, 312, 318), 400, (0, 0, 0), "Inner")
    m.box((400, 40, 8), (0, 0, 308), "Cream", 2, segs=1)
    for s in (-1, 1):
        m.box((400, 12, 12), (0, s * 280, 304), "Trim", 3, segs=1)
    return m


def hull_belly():
    m = Model("hull_belly")
    m.slab([(-311, -345), (311, -345)] + [(y, -345 - (z - 300)) for y, z in arch(311, 300, 40)][1:-1], 400, (0, 0, 0), "Body")
    return m


def floor_piece(name, hole=None):
    m = Model(name)
    for a, b, c, d in ([(-200, 200, -290, 290)] if not hole else [(-200, 200, -290, 135), (-200, hole[0], 135, 290), (hole[1], 200, 135, 290)]):
        if b - a < 1:
            continue
        m.box((b - a, d - c, 26), ((a + b) / 2, (c + d) / 2, -14), "Cream", 0)
        m.box((b - a, min(d, 284) - max(c, -284), 3), ((a + b) / 2, (min(d, 284) + max(c, -284)) / 2, -1.4), "Carpet", 0)
        m.box((b - a, d - c, 3), ((a + b) / 2, (c + d) / 2, -28.5), "Grey", 0)
    if not hole or name == "floor":
        for y in (-62, 62):
            m.box((400, 7, 3.4), (0, y, -1.4), "Trim", 0)
    if hole:
        m.box((hole[1] - hole[0], 8, 6), ((hole[0] + hole[1]) / 2, 131, 1), "Yellow", 1, segs=1)
    return m


def floors():
    return [floor_piece("floor"), floor_piece("floor_short", (110, 200)), floor_piece("floor_ramp_a", (-200, 200)), floor_piece("floor_ramp_b", (-190, 130))]


def cargo_floor():
    m = Model("cargo_floor")
    m.box((400, 580, 16), (0, 0, -338), "Grey", 0)
    for i in range(4):
        m.box((8, 560, 3), (-150 + i * 100, 0, -329.6), "Steel", 0)
    for y in (-150, 150):
        m.box((400, 12, 3), (0, y, -329.4), "Yellow", 0)
    return m


def ramp():
    """Down along +X: 470 long, 330 deep."""
    m = Model("ramp")
    a = math.atan2(330, 470)
    long = math.hypot(330, 470)
    mid = (235 - 8 * math.sin(a), 0, -165 - 8 * math.cos(a))
    m.box((long, 144, 15), mid, "Steel", 2, (0, math.degrees(a), 0), segs=1)
    for i in range(11):
        t = (i + .5) / 11
        m.box((5, 130, 3), (470 * t, 0, -330 * t + .6), "Yellow" if i % 2 else "Grey", 0, (0, math.degrees(a), 0))
    return m


def bulkhead_piece(name, d0, d1, top, z0=0, z1=312, mat="Inner", trim="Trim"):
    m = Model(name)
    door = [(y, z + z0) for y, z in rounded((d0 + d1) / 2, top / 2, d1 - d0, top, 22)]
    m.slab(rect(-288, 288, z0, z1), 14, (0, 0, 0), mat, holes=[door])
    m.tube([(0, y, z) for y, z in door], 9, trim, 8, True)
    for x in (-8, 8):
        for a, b in ((-286, d0 - 8), (d1 + 8, 286)):
            m.box((3, b - a, 62), (x, (a + b) / 2, z0 + 34), "Carpet" if mat == "Inner" else "Yellow", 0)
    return m


def bulkheads():
    # doors are given in the game's Y, which is mirrored here
    return [bulkhead_piece("bulkhead", -73, 73, 230), bulkhead_piece("bulkhead_wide", -130, 130, 250), bulkhead_piece("bulkhead_tail", -192, -58, 230), bulkhead_piece("cargo_wall_door", -202, -58, 230, 0, 300, "Steel", "Yellow")]


def cargo_wall():
    m = Model("cargo_wall")
    m.slab(rect(-288, 288, 0, 300), 14, (0, 0, 0), "Steel")
    for y in range(-240, 241, 80):
        m.box((5, 10, 300), (9, y, 150), "Grey", 1, segs=1)
    return m


def wall_bath():
    """Along X, 400 long, with a door in the middle. Seen from both sides."""
    m = Model("wall_bath")
    door = rounded(0, 115, 122, 230, 18)
    m.slab(rect(-200, 200, 0, 312), 13, (0, 0, 0), "Inner", (0, 0, 90), holes=[door]).tube([(x, 0, z) for x, z in door], 8, "Trim", 8, True)
    for s in (-1, 1):
        for a, b in ((-200, -69), (69, 200)):
            m.box((b - a, 3, 62), ((a + b) / 2, s * 7.4, 34), "Carpet", 0)
    return m


def wall_plain():
    m = Model("wall_plain")
    return m.box((14, 196, 312), (0, 0, 156), "Inner", 0).box((17, 196, 62), (0, 0, 34), "Carpet", 0)


def door_main():
    m = Model("door_main")
    m.slab(rounded(0, 110, 138, 218, 16), 16, (0, 0, 0), "Cream", (0, 0, 90), 2).box((60, 5, 8), (0, 10, 105), "Red", 2).cyl(13, 5, (0, 10, 105), "Trim", rot=(90, 0, 0), n=16)
    m.slab(rounded(0, 165, 52, 46, 14), 20, (0, 0, 0), "Ink", (0, 0, 90)).slab(rounded(0, 165, 42, 36, 10), 22, (0, 0, 0), "Ice", (0, 0, 90))
    m.box((124, 4, 30), (0, -9, 64), "Stripe", 1, segs=1)
    return m.text("PUSH? PULL?", 11, (0, 10, 198), "Ink", 2, (0, 0, 90))


def door_cargo():
    m = Model("door_cargo")
    m.box((356, 14, 266), (0, 0, 135), "Steel", 4, segs=1)
    for x in (-120, 0, 120):
        m.box((16, 20, 262), (x, 0, 135), "Yellow", 3, segs=1)
    return m.box((356, 4, 20), (0, -9, 250), "Trim", 1, segs=1)


def nose():
    m = Model("hull_nose")
    # a great round nose, cut off at the windscreen
    n = 20
    import bmesh
    from mathutils import Matrix
    bm = bmesh.new()
    rings = []
    for i in range(9):
        t = i / 8
        x, k = 760 * math.sin(t * math.pi / 2), math.cos(t * math.pi / 2) ** .8 if i < 8 else .02
        ring = []
        for j in range(n + 1):
            a = math.pi + math.pi * j / n
            # square shoulders where it meets the hull, round at the tip
            q = 1 - .72 * (1 - t) ** 2
            c, d = math.cos(a), math.sin(a)
            ring.append(bm.verts.new((x, 311 * k * math.copysign(abs(c) ** q, c), 92 - 477 * abs(d) ** q * k * (1 - .25 * t) - 30 * t)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
        bm.faces.new((a[n], a[0], b[0], b[n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m._add(bm, "Body", Matrix.Identity(4))
    m.ball(34, (752, 0, 40), "Red", n=18)
    for s in (-1, 1):  # somebody has painted a face on it
        m.ball(66, (430, s * 190, -20), "White", (.55, .8, 1), (0, 0, s * 30), 18).ball(30, (466, s * 203, -14), "Ink", (.5, .8, 1), (0, 0, s * 30), 14)
    m.tube([(470, 190, -190), (560, 110, -240), (600, 0, -256), (560, -110, -240), (470, -190, -190)], 11, "Ink", 8)
    m.box((26, 590, 92), (-4, 0, 46), "Inner", 2, segs=1).box((60, 610, 14), (6, 0, 94), "Trim", 4, segs=1)
    # windscreen posts, brow
    for y in (-298, -100, 100, 298):
        m.tube([(4, y, 92), (-20, y * .97, 306)], 9, "Trim", 8)
    m.slab(arch(311, 296, 109) + [(-300, 292), (300, 292)], 30, (-12, 0, 0), "Body").ball(150, (-10, 0, 300), "Body", (1.1, 2, .5), n=20)
    return m


def tail():
    m = Model("hull_tail")
    import bmesh
    from mathutils import Matrix
    bm, rings, n = bmesh.new(), [], 24
    for i in range(8):
        t = i / 7
        x, k = -1500 * t, 1 - .86 * t ** 1.5
        rings.append([bm.verts.new((x, 311 * k * math.cos(2 * math.pi * j / n), 30 + 190 * t + (375 * k) * math.sin(2 * math.pi * j / n))) for j in range(n)])
    for a, b in zip(rings, rings[1:]):
        for j in range(n):
            bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    bm.faces.new(rings[-1])
    bm.faces.new(rings[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m._add(bm, "Body", Matrix.Identity(4))
    fin = [(-760, 300), (-1180, 860), (-1560, 900), (-1470, 250)]
    m.slab([(-x, z) for x, z in fin], 40, (0, 0, 0), "Stripe", (0, 0, 90), 8).slab([(-x, z) for x, z in [(-1190, 700), (-1215, 780), (-1540, 790), (-1530, 700)]], 46, (0, 0, 0), "Trim", (0, 0, 90), 4)
    for s in (-1, 1):
        m.flat([(-900, s * 120), (-1240, s * 620), (-1450, s * 620), (-1420, s * 90)], 26, (0, 0, 250), "Body", bevel=7).flat([(-1180, s * 545), (-1240, s * 625), (-1455, s * 625), (-1448, s * 545)], 32, (0, 0, 250), "Stripe", bevel=6)
        m.text("HELL AIR", 92, (-420, s * 262, 190), "Stripe", 46, (0, 0, s * 90 + s * 9))
    m.slab(rect(-288, 288, 0, 312), 8, (4, 0, 0), "Inner")
    return m


def wings():
    out = []
    for name, s in (("wing_right", -1), ("wing_left", 1)):
        m = Model(name)
        m.flat([(450, s * 10), (450, s * 260), (140, s * 1700), (-280, s * 1700), (-210, s * 260), (-240, s * 10)], 36, (0, 0, 0), "Body", bevel=9)
        m.flat([(206, s * 1420), (146, s * 1706), (-286, s * 1706), (-270, s * 1420)], 42, (0, 0, 0), "Stripe", bevel=9)
        m.box((90, 30, 150), (-150, s * 1700, 70), "Stripe", 9, (s * -14, -12, 0))
        for i in range(3):
            m.box((70, 300, 10), (-210 - i * 6, s * (380 + 330 * i), 15), "Steel", 2, segs=1)
        m.ball(13, (150, s * 1706, 0), "Alarm" if s > 0 else "Screen", n=12)
        m.box((210, 34, 70), (280, s * 550, -20), "Body", 8, segs=1)
        out.append(m)
    return out


def jet():
    m = Model("jet")
    m.lathe([(40, -210), (62, -170), (84, -20), (92, 90), (88, 140), (74, 150)], (0, 0, 0), "Body", (0, 90, 0), 28).ring(82, 12, (146, 0, 0), "Trim", (0, 90, 0), 28, 10)
    m.cyl(70, 6, (126, 0, 0), "Ink", rot=(0, 90, 0), n=28).ball(20, (132, 0, 0), "Red", (1.3, 1, 1), n=14)
    for i in range(10):
        m.box((4, 14, 62), (130, 34 * math.sin(math.radians(i * 36)), 34 * math.cos(math.radians(i * 36))), "Steel", .8, (-i * 36, 0, 0), segs=1)
    return m.lathe([(34, -250), (40, -210), (2, -206)], (0, 0, 0), "Ink", (0, 90, 0), 20).ring(89, 4, (60, 0, 0), "Stripe", (0, 90, 0), 28, 8)


def stairs():
    """Down along +X: 510 long, 345 deep, one and a third metres wide."""
    m = Model("stairs")
    n = 15
    for i in range(n):
        m.box((510 / n + 6, 128, 12), (510 * (i + .5) / n, 0, -345 * (i + .5) / n - 6), "Steel" if i % 2 else "Cream", 2, segs=1)
    for s in (-1, 1):
        m.tube([(0, s * 68, 0), (510, s * 68, -345)], 7, "Stripe", 8).tube([(0, s * 68, 92), (510, s * 68, -253), (510, s * 68, -345)], 4.4, "Trim", 8)
        for t in (0, .33, .66):
            m.tube([(510 * t, s * 68, -345 * t), (510 * t, s * 68, -345 * t + 92)], 3.4, "Trim", 6)
    return m


# What's in the rooms ------------------------------------------------------------------------------------------------

def pilot_seat():
    m = Model("pilot_seat")
    m.cyl(9, 40, (0, 0, 20), "Steel", n=14).cyl(26, 6, (0, 0, 3), "Ink", n=20).box((58, 58, 14), (2, 0, 44), "SeatA", 5).box((14, 58, 74), (-24, 0, 84), "SeatA", 6, (0, -8, 0)).box((12, 34, 22), (-30, 0, 132), "SeatB", 6, (0, -8, 0))
    for s in (-1, 1):
        m.box((44, 9, 9), (2, s * 32, 66), "Ink", 3)
    return m


def seat_pair():
    m = Model("seat_pair")
    for y in (-44, 44):
        m.box((58, 80, 14), (4, y, 42), "SeatA", 5, segs=1).box((15, 78, 76), (-25, y, 84), "SeatA", 6, (0, -9, 0), segs=1).box((11, 44, 24), (-29, y, 130), "SeatB", 6, (0, -9, 0), segs=1)
        m.box((3, 46, 28), (-36, y, 74), "SeatB", 1, (0, -9, 0), segs=1)
    for y in (-88, 0, 88):
        m.box((46, 8, 8), (2, y, 66), "Ink", 2.5, segs=1).box((8, 7, 30), (18, y, 52), "Steel", 1, segs=1)
    for y in (-60, 60):
        m.box((40, 8, 38), (0, y, 18), "Steel", 2, segs=1)
    return m


def instruments():
    """Along the front of the cockpit. Centre of the solid at y = -112 here, top at 88."""
    m = Model("instruments")
    m.box((46, 350, 84), (0, 0, 42), "Ink", 4, segs=1).box((52, 356, 8), (0, 0, 88), "Trim", 3, segs=1).box((16, 340, 46), (-22, 0, 66), "Grey", 4, (0, -24, 0), segs=1)
    for i in range(7):
        y = -150 + i * 50
        m.cyl(17, 5, (-31, y, 64), ("Screen", "White", "White", "Screen", "White", "Lamp", "Screen")[i], rot=(0, 66, 0), n=18).box((2, 2, 13), (-34, y, 68), "Red", .4, (i * 50, 0, 0), segs=1)
    for i in range(14):
        m.ball(3.4, (-24, -156 + i * 24, 38), ("Red", "Lamp", "Screen")[i % 3], n=8)
    return m


def panel_console():
    m = Model("panel_console")
    m.box((30, 122, 88), (0, 0, 44), "Ink", 5, segs=1).box((40, 126, 9), (2, 0, 92), "Trim", 3, segs=1).box((14, 104, 46), (14, 0, 66), "Grey", 4, (0, 20, 0), segs=1)
    m.cyl(5, 46, (34, 0, 66), "Steel", rot=(0, 62, 0), n=12).tube([(52, -26, 96), (56, -28, 80), (54, 0, 74), (56, 28, 80), (52, 26, 96)], 4.4, "Ink", 10).ball(7, (55, 0, 76), "Red", n=12)
    for i in range(4):
        m.ball(6, (22, -36 + i * 24, 50), ("Red", "Yellow", "Leaf", "Teal")[i], n=12)
    return m


def nav_desk():
    m = Model("nav_desk")
    m.box((58, 98, 8), (0, 0, 78), "Wood", 3, segs=1)
    for x in (-22, 22):
        for y in (-42, 42):
            m.box((8, 8, 76), (x, y, 38), "WoodDark", 2, segs=1)
    m.box((34, 74, 48), (-8, 0, 106), "Cream", 6, segs=1).box((3, 58, 34), (10, 0, 108), "Screen", 2, segs=1).ring(12, 1.4, (12, 8, 108), "Ink", (0, 90, 0), 18, 6).tube([(12.6, -24, 96), (12.6, 8, 108), (12.6, 22, 118)], 1.2, "Red", 6)
    return m.ball(14, (18, 36, 98), "Teal", n=14).box((34, 30, 1.4), (14, -30, 83), "White", .3, (0, 0, 14), segs=1)


def lever():
    m = Model("lever")
    return m.box((22, 24, 8), (0, 0, 4), "Ink", 3).box((14, 4, 4), (0, 0, 9), "Trim", 1).cyl(2.6, 36, (4, 0, 24), "Steel", rot=(0, 20, 0), n=10).ball(8, (10, 0, 43), "Red", n=14)


def radio():
    m = Model("radio")
    m.box((24, 46, 30), (0, 0, 16), "WoodDark", 4).cyl(10, 4, (12, -11, 16), "Cream", rot=(0, 90, 0), n=18).cyl(5, 5, (13, 12, 20), "Brass", rot=(0, 90, 0), n=12).ball(3, (13, 12, 8), "Lamp", n=8).cyl(.9, 40, (-6, 18, 48), "Steel", n=6)
    return m


def red_button():
    m = Model("red_button")
    return m.box((28, 28, 10), (0, 0, 5), "Yellow", 3).cyl(10, 8, (0, 0, 12), "Red", n=20, bevel=3).text("NO", 7, (14.4, 0, 5), "Ink", 1)


def mystery_button():
    m = Model("mystery_button")
    return m.box((6, 26, 26), (0, 0, 0), "Steel", 2).cyl(8, 8, (5, 0, 0), "Orange", rot=(0, 90, 0), n=18, bevel=2.4).text("?", 15, (0, 0, 24), "Ink", 3)


def cupboard():
    m = Model("cupboard")
    m.box((48, 90, 78), (0, 0, 40), "Cream", 4, segs=1)
    for s in (-1, 1):
        m.box((4, 41, 70), (25, s * 21.5, 40), "Trim", 2, segs=1).ball(3, (29, s * 5, 42), "Ink", n=10)
    return m


def oven():
    m = Model("oven")
    m.box((56, 78, 94), (0, 0, 47), "Steel", 4, segs=1).box((4, 60, 40), (28, 0, 36), "Ink", 3, segs=1).box((3, 48, 26), (30, 0, 36), "Lava", 2, segs=1).tube([(34, -28, 62), (34, 28, 62)], 2.6, "Cream", 8)
    for i in range(4):
        m.cyl(4.6, 5, (29, -27 + i * 18, 78), "Red", rot=(0, 90, 0), n=12)
    return m


def galley_top():
    m = Model("galley_top")
    m.box((338, 62, 84), (0, 0, 42), "SeatB", 3, segs=1).box((344, 72, 8), (0, -2, 88), "White", 3, segs=1)
    for i in range(5):
        m.box((58, 3, 62), (-132 + i * 66, -33, 44), "Cream", 2, segs=1).ball(3, (-110 + i * 66, -36, 48), "Trim", n=8)
    m.cyl(18, 5, (-60, 0, 91), "Steel", n=20).tube([(-60, 22, 90), (-60, 22, 116), (-60, 4, 116), (-60, 2, 108)], 2.6, "Steel", 8)
    m.cyl(12, 34, (20, 4, 109), "Red", n=16).ball(7, (20, 4, 128), "Ink", n=10)  # coffee urn
    return m


def board():
    m = Model("board")
    m.box((8, 150, 100), (0, 0, 0), "Ink", 4).box((6, 138, 88), (3, 0, 0), "Night", 2).text("DEPARTURES", 15, (6.4, 0, 34), "Lamp", 1)
    for i in range(4):
        m.box((1.4, 118, 9), (6.4, 0, 12 - i * 16), ("Screen", "Lamp", "Alarm", "Screen")[i], 1)
    return m


def mirror():
    m = Model("mirror")
    return m.box((7, 78, 148), (0, 0, 76), "Trim", 5).box((6, 64, 134), (2, 0, 76), "Ice", 3).ball(6, (4, 0, 154), "Lamp", n=12).ball(6, (4, -30, 150), "Lamp", n=12).ball(6, (4, 30, 150), "Lamp", n=12)


def shop():
    m = Model("shop")
    m.box((44, 98, 74), (0, 0, 37), "Stripe", 4, segs=1).box((54, 106, 8), (4, 0, 78), "Cream", 3, segs=1)
    for i in range(6):
        m.box((62, 18, 5), (6, -45 + i * 18, 136), "Stripe" if i % 2 else "White", 2, (0, 12, 0), segs=1)
    for s in (-1, 1):
        m.cyl(3, 62, (20, s * 48, 106), "Trim", n=8)
    m.cyl(10, 18, (4, -28, 91), "Steel", n=14).ball(9, (2, 4, 90), "Gold", n=12).box((14, 20, 14), (2, 32, 89), "Teal", 2)
    return m.text("SHOP", 20, (23, 0, 42), "White", 2)


def ending_book():
    m = Model("ending_book")
    m.cyl(18, 6, (0, 0, 3), "WoodDark", n=18).cyl(5, 62, (0, 0, 34), "Brass", n=12).box((36, 50, 5), (2, 0, 74), "Wood", 2, (0, 24, 0))
    for s in (-1, 1):
        m.box((28, 21, 5), (3, s * 11, 79), "White", 2, (s * 7, 24, 0))
    return m.box((31, 48, 3), (2, 0, 76.6), "Red", 1, (0, 24, 0)).text("20", 13, (9, 0, 90), "Gold", 2, (0, -20, 0))


def toilet():
    m = Model("toilet")
    m.lathe([(17, 0), (18, 3), (13, 16), (20, 36), (24, 42), (23, 45), (16, 44), (8, 34)], (8, 0, 0), "White", n=24, scale=(1.15, 1, 1)).ring(20, 4, (8, 0, 47), "SeatB", n=24, m=8, scale=(1.2, 1)).cyl(16, 2, (8, 0, 38), "Ice", n=18)
    return m.box((18, 46, 42), (-26, 0, 62), "White", 5).box((20, 50, 6), (-26, 0, 85), "White", 2).cyl(5, 5, (-26, 0, 90), "Trim", n=12).box((4, 36, 36), (-14, 0, 66), "White", 4, (0, -6, 0))


def bath_sink():
    m = Model("bath_sink")
    m.box((40, 90, 12), (4, 0, 82), "White", 4, segs=1).box((32, 80, 76), (0, 0, 38), "Teal", 3, segs=1).cyl(17, 4, (6, 0, 88), "Ice", n=20).tube([(-10, 0, 88), (-10, 0, 106), (4, 0, 106), (5, 0, 100)], 2.6, "Steel", 8)
    return m.box((4, 76, 66), (-14, 0, 150), "Trim", 3, segs=1).box((4, 66, 56), (-12, 0, 150), "Ice", 2, segs=1)


def fuse_box():
    m = Model("fuse_box")
    m.box((14, 88, 112), (0, 0, 0), "Yellow", 4, segs=1).box((8, 74, 96), (5, 0, 0), "Ink", 3, segs=1)
    for i in range(5):
        m.ball(5, (10, -26, 34 - i * 17), ("Red", "Yellow", "Teal", "Leaf", "Pink")[i], n=10).ball(5, (10, 26, 34 - i * 17), ("Leaf", "Pink", "Red", "Yellow", "Teal")[i], n=10)
        m.tube([(10, -26, 34 - i * 17), (14, 0, 20 - i * 9), (10, 26, 34 - (i * 2 % 5) * 17)], 1.8, ("Red", "Yellow", "Teal", "Leaf", "Pink")[i], 6)
    return m.text("DANGER", 10, (9, 0, 48), "Ink", 1)


def pump():
    m = Model("pump")
    m.cyl(28, 12, (0, 0, 6), "Ink", n=20).cyl(21, 58, (0, 0, 40), "Teal", n=22).ball(21, (0, 0, 69), "Teal", (1, 1, .6), n=18).cyl(4, 34, (0, 0, 88), "Steel", n=10).tube([(0, -24, 104), (0, 24, 104)], 5, "Red", 10)
    return m.tube([(18, 0, 24), (36, 0, 24), (36, 0, 0)], 6, "Brass", 10).cyl(9, 4, (20, 0, 52), "White", rot=(0, 90, 0), n=16).box((2, 1.6, 7), (23, 0, 54), "Red", .3)


def engine_panel():
    m = Model("engine_panel")
    m.box((10, 122, 122), (-4, 0, 0), "Steel", 6, segs=1).cyl(46, 10, (4, 0, 0), "Ink", rot=(0, 90, 0), n=26).ring(47, 5, (8, 0, 0), "Trim", (0, 90, 0), 26, 8).cyl(34, 8, (8, 0, 0), "Lava", rot=(0, 90, 0), n=22)
    for i in range(6):
        a = math.radians(i * 60)
        m.box((5, 8, 44), (12, 15 * math.sin(a), 15 * math.cos(a)), "Grey", 2, (-i * 60, 0, 0), segs=1)
    for y in (-52, 52):
        for z in (-52, 52):
            m.cyl(5, 5, (3, y, z), "Trim", rot=(0, 90, 0), n=8)
    return m


def hidden_panel():
    m = Model("hidden_panel")
    m.box((14, 134, 230), (0, 0, 115), "Inner", 1, segs=1)
    for x in (-8, 8):
        m.box((3, 134, 62), (x, 0, 34), "Carpet", 0).box((3, 20, 14), (x, 30, 150), "Trim", 1, (20, 0, 0), segs=1)  # one corner's loose
    return m


def leak():
    m = Model("leak")
    m.slab([(0, 18), (7, 7), (20, 8), (9, -2), (14, -16), (0, -7), (-13, -17), (-9, -2), (-20, 7), (-6, 6)], 5, (0, 0, 0), "Ink").tube([(4, 0, 0), (26, 0, 4), (48, 3, -20), (60, 4, -60)], [9, 9, 8, 5], "Ice", 10).ball(9, (40, -8, 0), "Ice", n=8).ball(6, (52, 10, -18), "Ice", n=8)
    return m


def ceiling_lamp():
    m = Model("ceiling_lamp")
    return m.cyl(36, 6, (0, 0, -3), "Trim", n=24, bevel=2).ball(30, (0, 0, -6), "Lamp", (1, 1, .3), n=18)


def cargo_lamp():
    m = Model("cargo_lamp")
    return m.cyl(5, 20, (0, 0, -10), "Ink", n=8).lathe([(34, -32), (35, -30), (12, -16), (6, -14)], (0, 0, 0), "Yellow", n=20).ball(13, (0, 0, -30), "Lamp", n=12)


def sign(name, words, colour):
    m = Model(name)
    return m.box((10, 110, 34), (0, 0, 0), "Ink", 5).box((12, 102, 26), (0, 0, 0), colour, 3).text(words, 20, (6.4, 0, 0), "White", 1).text(words, 20, (-6.4, 0, 0), "White", 1, (0, 0, 180)).cyl(1.6, 30, (0, -40, 28), "Steel", n=6).cyl(1.6, 30, (0, 40, 28), "Steel", n=6)


def lockers():
    """Overhead, 400 long, on the game's right."""
    m = Model("lockers")
    m.slab([(-66, 62), (58, 62), (58, 44), (34, 2), (-66, 2)], 392, (0, 0, 0), "Cream", bevel=3)
    for i in range(4):
        m.box((88, 4, 46), (-146 + i * 97.5, 44, 24), "White", 2, (-28, 0, 0), segs=1).box((22, 4, 5), (-146 + i * 97.5, 50, 10), "Trim", 1, (-28, 0, 0), segs=1)
    return m.box((392, 6, 6), (0, 40, 0), "Lamp", 1, segs=1)


def cargo_stack():
    m = Model("cargo_stack")
    m.box((116, 140, 52), (0, 0, 27), "Wood", 3, segs=1).box((58, 80, 46), (-24, -24, 76), "Teal", 4, segs=1).box((52, 50, 34), (28, 36, 70), "Card", 3, segs=1)
    for y in (-50, 0, 50):
        m.box((120, 9, 56), (0, y, 27), "WoodDark", 1, segs=1)
    return m.box((60, 7, 48), (-24, -24, 76), "Trim", 1, segs=1)


def cargo_net():
    m = Model("cargo_net")
    for i in range(7):
        m.tube([(-150 + i * 50, 0, 10), (-150 + i * 50, 14, 130), (-150 + i * 50, 0, 250)], 2, "Orange", 6)
    for z in (40, 90, 140, 190, 240):
        m.tube([(-155, 10, z), (155, 10, z)], 2, "Orange", 6)
    return m


def shrine():
    """In the room that isn't on the plans. Somebody's been worshipping a duck."""
    m = Model("shrine")
    m.box((60, 190, 40), (0, 0, 20), "WoodDark", 4, segs=1).box((44, 130, 34), (-4, 0, 56), "Wood", 4, segs=1).cyl(22, 26, (0, 0, 86), "Gold", 16, n=20)
    for y in (-70, -44, 44, 70):
        m.cyl(5, 24, (16, y, 52 if abs(y) > 50 else 84), "Cream", n=10).ball(4, (16, y, 68 if abs(y) > 50 else 100), "Lava", (1, 1, 1.5), n=8)
    return m.slab([(-80, 130), (80, 130), (64, 230), (0, 262), (-64, 230)], 5, (-22, 0, 0), "SeatA", bevel=1).ball(26, (-16, 0, 184), "Gold", (.2, 1, 1), n=16)


def poster_hell():
    m = Model("poster_hell")
    return m.box((3, 84, 118), (0, 0, 0), "Cream", 1).box((2, 74, 72), (2, 0, 16), "Ice", .6).slab([(-30, 6), (24, 6), (34, 14), (20, 22), (-12, 22), (-26, 36), (-30, 20)], 2, (3.4, 0, 0), "Stripe", (18, 0, 0)).text("FLY HELL AIR", 10.6, (3, 0, -32), "Stripe", 1).text("WHAT GOES UP", 7, (3, 0, -46), "Ink", 1)


ALL = [hull_side, hull_side_door, hull_side_cargo, hull_roof, hull_belly, cargo_floor, ramp, cargo_wall, wall_bath, wall_plain, door_main, door_cargo, nose, tail, jet, stairs, pilot_seat, seat_pair, instruments, panel_console, nav_desk, lever, radio, red_button,
       mystery_button, cupboard, oven, galley_top, board, mirror, shop, ending_book, toilet, bath_sink, fuse_box, pump, engine_panel, hidden_panel, leak, ceiling_lamp, cargo_lamp, lambda: sign("sign_exit", "EXIT?", "Leaf"), lambda: sign("sign_wc", "TOILETS", "Teal"),
       lockers, cargo_stack, cargo_net, shrine, poster_hell]
MANY = [floors, bulkheads, wings]
