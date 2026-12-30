"""Staff and customers. Limbs are separate and animated in code, so everyone is bendy, readable and cheap to replicate."""
import math
from kit import Model


def limb_parts():
    hand = Model("hand")
    hand.ball(7, (0, 0, 0), "Skin", (1.1, .75, 1)).tube([(2, 0, 4), (6, -3.6, 6), (9, -4.4, 5)], [2.6, 2.6, 2.2], "Skin", 8)
    for i in range(3):
        hand.tube([(4, 1.5 - i * .3, 3 - i * 3.6), (10, 1, 3 - i * 3.6), (12.5, -1.6, 3 - i * 3.6)], [2.4, 2.5, 2], "Skin", 8)
    hand.cyl(5.8, 6, (-7, 0, 0), "Tint", rot=(0, 90, 0), bevel=1.2, n=16)
    foot = Model("foot")
    foot.ball(9, (4, 0, 3), "Ink", (1.45, .85, .8)).box((25, 14, 3), (3, 0, -2.6), "WoodDark", 1.3)
    eyes = Model("eyes")
    for s in (-1, 1):
        eyes.ball(4.6, (0, s * 6.2, 0), "White", (.55, 1, 1.12), n=18).ball(2.5, (1.7, s * 5.9, 0), "Ink", (.5, 1, 1.12), n=12)
    mouth = Model("mouth")
    mouth.ball(3.4, (0, 0, 0), "Ink", (.3, 1.25, 1), n=14)  # one small plain shape for everyone
    bubble = Model("bubble")
    out = []
    for cy, cz, a0 in ((88, 38, 0), (-88, 38, 90), (-88, -38, 180), (88, -38, 270)):
        out += [(cy + 16 * math.cos(math.radians(a0 + 15 * i)), cz + 16 * math.sin(math.radians(a0 + 15 * i))) for i in range(7)]
    bubble.slab(out, 2.4, (0, 0, 0), "White", bevel=.4).slab([(-12, -50), (14, -50), (-4, -76)], 2.4, (0, 0, 0), "White", bevel=.4)
    stars = Model("stars")
    for k in range(5):
        a = 2 * math.pi * k / 5
        pts = [((5.6 if i % 2 == 0 else 2.4) * math.sin(math.pi * i / 5), (5.6 if i % 2 == 0 else 2.4) * math.cos(math.pi * i / 5)) for i in range(10)]
        stars.slab(pts, 2, (30 * math.cos(a), 30 * math.sin(a), 0), "Brass", (0, 0, math.degrees(a)), .4)
    return [hand, foot, eyes, mouth, bubble, stars]


def staff():
    """A boiler suit shaped like a luggage label, which is roughly how the department sees its people."""
    b = Model("staff_body")
    b.lathe([(16, 0), (22, 3), (25, 16), (23.5, 34), (19, 50), (12, 58), (8, 60)], (0, 0, 0), "Tint", n=28, scale=(.86, 1, 1))
    b.ring(23.4, 2, (0, 0, 24), "Ink", n=28, scale=(.88, 1.02)).box((3, 9, 7), (21.4, 0, 24), "Brass", 1)
    b.box((3, 13, 12), (18.6, -8.6, 39), "TintDark", 1, (0, -13, 0)).box((1.6, 11, 6.5), (20, 9, 40), "Cream", .7, (0, -13, 0)).text("STAFF", 3.4, (21, 9, 40.2), "Ink", .5, (0, -13, 0))
    b.ring(9.5, 2.6, (0, 0, 58), "Cream", n=20)
    b.slab([(-10, -16), (10, -16), (10, 10), (5, 16), (-5, 16), (-10, 10)], 1.6, (-24, 0, 34), "Card", (0, 4, 0), .3).ring(2, .7, (-25, 0, 46), "Ink", (0, 90, 0), 10, 6).text("LP", 13, (-25.2, 0, 32), "Ink", .8, (0, 4, 180))
    h = Model("staff_head")
    h.ball(21, (0, 0, 18), "Skin", (.98, 1, .98), n=28).ball(4.6, (21, 0, 15), "Skin", (1, 1, .9), n=14)
    for s in (-1, 1):
        h.ball(5, (-1, s * 20.6, 17), "Skin", (.7, .5, 1), n=12)
    hat = Model("hat_cap")
    hat.lathe([(21.6, 0), (22.2, 1), (21.6, 6), (22, 10), (17, 14), (3, 15.6)], (0, 0, 0), "Tint", n=28).ring(21.8, 1.3, (0, 0, 4), "Brass", n=28)
    hat.ball(15, (14, 0, 1.4), "Ink", (1.1, 1.16, .15), (0, 8, 0), 20).cyl(4, 1.6, (21.6, 0, 8.5), "Brass", rot=(0, 86, 0), n=14, bevel=.4)
    bowler = Model("hat_bowler")
    bowler.lathe([(29, 0), (30.4, 1), (29, 2.4), (21.4, 3), (21, 10), (17, 18), (8, 22), (1, 22.6)], (0, 0, 0), "Ink", n=30).ring(21.4, 1.6, (0, 0, 5), "Terracotta", n=28)
    cone = Model("hat_traffic")
    cone.box((46, 46, 4), (0, 0, 2), "Orange", 1.6).lathe([(18, 4), (4, 44), (3, 45)], (0, 0, 0), "Orange", n=24).lathe([(14.6, 15), (10.9, 25)], (0, 0, 0), "White", n=24)
    plant = Model("hat_plant")
    plant.lathe([(11, 0), (15, 15), (16.4, 15.4), (16.4, 19), (14, 19)], (0, 0, 0), "Terracotta", n=22)
    for i in range(9):
        a = i * 40
        plant.ball(11, (9 * math.cos(math.radians(a)), 9 * math.sin(math.radians(a)), 26 + i % 3 * 4), "Leaf", (1.3, .42, .2), (0, -40 - i % 3 * 12, a), 12)
    prop = Model("hat_propeller")
    for k, c in enumerate(("Alarm", "Brass", "Teal", "Cream")):
        import bmesh
        bm = bmesh.new()
        rows = [[bm.verts.new((22 * math.cos(t) * math.cos(a), 22 * math.cos(t) * math.sin(a), 18 * math.sin(t))) for a in (math.pi / 2 * (k + j / 7) for j in range(8))] for t in (math.pi / 2 * i / 7 * .97 for i in range(8))]
        for r0, r1 in zip(rows, rows[1:]):
            for j in range(7):
                bm.faces.new((r0[j], r0[j + 1], r1[j + 1], r1[j]))
        from mathutils import Matrix
        prop._add(bm, c, Matrix.Identity(4))
    prop.ball(13, (17, 0, 1), "Alarm", (1.1, 1.16, .15), (0, 8, 0), 18).cyl(1.2, 8, (0, 0, 20), "Ink", n=8)
    blades = Model("propeller")
    blades.ball(3, (0, 0, 0), "Brass", n=10).ball(12, (0, 12, 0), "Teal", (.4, 1, .12), (0, 24, 0), 14).ball(12, (0, -12, 0), "Teal", (.4, 1, .12), (0, -24, 0), 14)
    return [b, h, hat, bowler, cone, plant, prop, blades]


def nose(m, size=5, x=20, z=15, scale=(1, 1, 1)):
    m.ball(size, (x, 0, z), "Skin", scale, n=14)


def ears(m, y=19):
    for s in (-1, 1):
        m.ball(4.6, (0, s * y, 16), "Skin", (.7, .5, 1), n=12)


def customers():
    out = []
    # Pensioner: small, pear-shaped, cardigan, enormous glasses.
    b, h = Model("body_pensioner"), Model("head_pensioner")
    b.lathe([(20, 0), (29, 3), (32, 18), (27, 38), (17, 54), (9, 60)], (0, 0, 0), "Tint", n=28).box((2, 4, 44), (27, 0, 26), "TintDark", .8, (0, -24, 0))
    for i in range(4):
        b.ball(1.9, (32.4 - i * 3.6, 0, 14 + i * 10), "Cream", n=8)
    for a in range(0, 360, 30):
        b.ball(2.7, (11.6 * math.cos(math.radians(a)), 11.6 * math.sin(math.radians(a)), 57), "White", n=10)
    h.ball(19, (0, 0, 16), "Skin", (.98, 1, .98), n=26)
    nose(h, 5.4, 19, 13)
    ears(h)
    for i in range(16):
        a = math.radians(i * 137.5)
        r = 20 * math.sqrt((i + .5) / 16)
        h.ball(6.6, (-3 + r * .8 * math.cos(a), r * .95 * math.sin(a), 32 - r * .42), "White", n=10)
    for s in (-1, 1):
        h.ring(7.4, .9, (18.6, s * 7.6, 19), "Brass", (0, 90, 0), 20, 6)
    out += [b, h]
    # Commuter: tall, narrow, suit and tie blown sideways, hair to match.
    b, h = Model("body_commuter"), Model("head_commuter")
    b.lathe([(13, 0), (18, 3), (19, 24), (21, 48), (17, 66), (8, 74)], (0, 0, 0), "Tint", n=26, scale=(.8, 1, 1)).slab([(-7, 72), (7, 72), (0, 40)], 3, (14.6, 0, 0), "White", (0, 0, 0), .4)
    b.tube([(15.5, 0, 68), (17.4, 0, 60), (17.6, 3, 50), (19, 8, 44)], [1.8, 2.4, 3.2, 3.8], "Alarm", 8)
    h.ball(17, (0, 0, 19), "Skin", (.95, .92, 1.2), n=26)
    nose(h, 5, 17, 17, (1.3, .7, .9))
    ears(h, 15.4)
    for i in range(7):
        h.ball(8, (8 - i * 3.6, 2 + i % 2 * 2, 37 - i * 1.3), "WoodDark", (1.25, 1.2, .5), (0, -20, 12), 12)
    out += [b, h]
    # Child: mostly head, raincoat, wellies.
    b, h = Model("body_child"), Model("head_child")
    b.lathe([(21, 0), (23, 2), (19, 18), (13, 32), (7, 37)], (0, 0, 0), "Tint", n=24)
    for i in range(3):
        b.ball(1.9, (21.4 - i * 3, 0, 9 + i * 8), "Ink", n=8)
    h.ball(20, (0, 0, 17), "Skin", (.98, 1.04, .95), n=26).lathe([(23.6, 0), (24.6, 4), (24, 14), (18, 25), (7, 31), (1, 32)], (-5, 0, 10), "Tint", (0, -20, 0), 26)
    nose(h, 3.4, 20.4, 13)
    h.ball(5, (13, 6, 33), "Orange", (1.3, 1.6, .5), n=12)
    out += [b, h]
    # Executive: a wall with shoulders, monocle, tiny head.
    b, h = Model("body_executive"), Model("head_executive")
    b.lathe([(17, 0), (22, 3), (26, 26), (35, 50), (33, 62), (15, 70), (8, 71)], (0, 0, 0), "Tint", n=28, scale=(.7, 1.08, 1)).slab([(-9, 70), (9, 70), (0, 32)], 3, (20.6, 0, 0), "White", (0, 0, 0), .4)
    b.slab([(-2.4, 67), (2.4, 67), (3.6, 42), (0, 36), (-3.6, 42)], 2.4, (22.6, 0, 0), "Brass", (0, 0, 0), .4).box((2, 9, 6), (22, 17, 52), "Cream", .6)
    h.ball(14.6, (0, 0, 12), "Skin", (1, 1, 1.1), n=24).box((8, 20, 9), (4, 0, 3), "Skin", 3.6)
    nose(h, 4.4, 14, 11, (1.2, .9, .9))
    h.ring(6, .9, (13.8, 6, 16), "Brass", (0, 90, 0), 18, 6).tube([(13, 11, 13), (9, 14, 4), (6, 13, -4)], .5, "Brass", 5)
    h.ball(14.8, (-2.4, 0, 15), "Grey", (1, 1.02, 1), n=20).ball(4.4, (12, -5, 6.6), "Grey", (.7, 1.6, .6), (20, 0, 0), 12).ball(4.4, (12, 5, 6.6), "Grey", (.7, 1.6, .6), (-20, 0, 0), 12)
    out += [b, h]
    # Magician: cape, top hat, moustache with ambitions.
    b, h = Model("body_magician"), Model("head_magician")
    b.lathe([(15, 0), (19, 3), (20, 24), (18, 46), (10, 60), (7, 64)], (0, 0, 0), "Ink", n=26, scale=(.86, 1, 1)).lathe([(32, 0), (33, 1), (25, 30), (17, 54), (12, 62)], (-9, 0, 0), "Tint", n=26, scale=(.72, 1.06, 1))
    for s in (-1, 1):
        b.slab([(s * 3, 52), (s * 20, 60), (s * 17, 76), (s * 9, 64)][:: s], 2.4, (-4, 0, 0), "TintDark", (0, 0, s * -18), .5)
        b.ball(5, (17, s * 4.6, 56), "Alarm", (.6, 1.1, .8), n=10)
    h.ball(17.4, (0, 0, 16), "Skin", n=26)
    nose(h, 4.4, 17.6, 15, (1.4, .8, .8))
    ears(h, 16.6)
    h.lathe([(27, 29), (28, 30), (27, 31.4), (17, 32), (16.4, 44), (18.6, 60), (17, 61)], (-2, 0, 0), "Ink", (0, 0, 0), 26).ring(17, 2, (-2, 0, 35), "Alarm", n=24)
    for s in (-1, 1):
        h.tube([(18.6, 0, 9.6), (18.6, s * 6, 8), (15.6, s * 13, 10), (13, s * 17, 16), (14.6, s * 15, 18)], [2, 2.4, 1.7, 1, .5], "Ink", 8)
    out += [b, h]
    # Ghost: definitely a living gentleman. No feet were found.
    b, h = Model("body_ghost"), Model("head_ghost")
    b.lathe([(27, 2), (29, 6), (22, 28), (19, 48), (12, 62), (7, 66)], (0, 0, 0), "Tint", n=28)
    for k in range(9):
        a = 2 * math.pi * k / 9
        b.ball(8.6, (23 * math.cos(a), 23 * math.sin(a), 4), "Tint", (.8, .8, 1.1), n=10)
    b.slab([(-6, 60), (6, 60), (8, 48), (0, 44), (-8, 48)], 4, (15.5, 0, 0), "Cream", (0, -14, 0), .8)
    h.ball(18, (0, 0, 17), "Skin", (.94, .94, 1.12), n=26)
    nose(h, 4.4, 17, 15, (1, .7, 1.3))
    ears(h, 16)
    h.lathe([(26, 31), (27, 32), (26, 33.2), (16.6, 34), (17.4, 54), (16, 55)], (-3, 0, 0), "Grey", (0, -7, 0), 26).ring(17, 1.7, (-3.4, 0, 37), "Ink", (0, -7, 0), 24)
    h.ball(6, (15, 11, 5), "Grey", (.7, .7, 1.6), n=10).ball(6, (15, -11, 5), "Grey", (.7, .7, 1.6), n=10)
    out += [b, h]
    # Inspector: long coat, clipboard, no small talk.
    b, h = Model("body_inspector"), Model("head_inspector")
    b.lathe([(23, 0), (24, 2), (18, 30), (19, 52), (13, 66), (8, 70)], (0, 0, 0), "Card", n=26, scale=(.84, 1, 1)).ring(18.6, 2, (0, 0, 32), "WoodDark", n=26, scale=(.86, 1)).box((3, 7, 6), (17, 0, 32), "Brass", 1)
    for s in (-1, 1):
        for z in (22, 42, 50):
            b.ball(1.8, (16.6 if z > 30 else 18, s * 6, z), "WoodDark", n=8)
    b.box((2, 17, 23), (24, -20, 44), "WoodDark", .8, (0, -24, 14)).box((1, 14, 18), (25.4, -20, 43.4), "White", .3, (0, -24, 14)).box((2, 8, 3), (22, -20, 54.6), "Steel", .7, (0, -24, 14))
    h.ball(16.4, (0, 0, 16), "Skin", (.95, .9, 1.16), n=26)
    nose(h, 5, 16, 14, (1.4, .8, 1))
    ears(h, 14.6)
    h.lathe([(27, 28), (28, 29), (26, 30.4), (16.4, 31), (16, 41), (11, 45), (9, 43.4)], (-1, 0, 0), "Card", (0, 6, 0), 26).ring(16.6, 1.8, (-1, 0, 33), "WoodDark", (0, 6, 0), 24).box((2, 14, 2.6), (16, 0, 6.6), "Ink", 1)
    out += [b, h]
    return out


def ALL():
    return limb_parts() + staff() + customers()
