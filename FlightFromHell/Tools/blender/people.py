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
    b = Model("body_staff")
    b.lathe([(16, 0), (22, 3), (25, 16), (23.5, 34), (19, 50), (12, 58), (8, 60)], (0, 0, 0), "Tint", n=28, scale=(.86, 1, 1))
    b.ring(23.4, 2, (0, 0, 24), "Ink", n=28, scale=(.88, 1.02)).box((3, 9, 7), (21.4, 0, 24), "Brass", 1)
    b.box((3, 13, 12), (18.6, -8.6, 39), "TintDark", 1, (0, -13, 0)).box((1.6, 11, 6.5), (20, 9, 40), "Cream", .7, (0, -13, 0)).text("CREW", 3.4, (21, 9, 40.2), "Ink", .5, (0, -13, 0))
    b.ring(9.5, 2.6, (0, 0, 58), "Cream", n=20)
    b.slab([(-10, -16), (10, -16), (10, 10), (5, 16), (-5, 16), (-10, 10)], 1.6, (-24, 0, 34), "Card", (0, 4, 0), .3).ring(2, .7, (-25, 0, 46), "Ink", (0, 90, 0), 10, 6).text("FF", 13, (-25.2, 0, 32), "Ink", .8, (0, 4, 180))
    h = Model("head_staff")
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


def flyers():
    """The people only this game has."""
    out = []
    # The captain: small man, large moustache, larger epaulettes
    for who in ("captain", "pilot"):
        b, h = Model("body_" + who), Model("head_" + who)
        b.lathe([(15, 0), (20, 3), (23, 24), (24, 46), (17, 60), (8, 65)], (0, 0, 0), "Ink" if who == "captain" else "Tint", n=26, scale=(.84, 1, 1)).slab([(-7, 64), (7, 64), (0, 36)], 3, (18, 0, 0), "White", (0, 0, 0), .4)
        b.slab([(-2, 60), (2, 60), (3.4, 42), (0, 37), (-3.4, 42)], 2.4, (20, 0, 0), "Trim" if who == "pilot" else "Brass", (0, 0, 0), .4)
        for s in (-1, 1):
            b.box((15, 15, 4), (0, s * 20, 57), "Brass", 1.4, (s * -18, 0, 0))
            for i in range(4):
                b.ball(1.8, (18.8, s * 8, 20 + i * 9), "Brass", n=8)
        b.slab([(4, 42), (18, 47), (18, 43), (4, 38)], 1.4, (19.6, 0, 0), "Brass", (0, 0, 0), .3)
        h.ball(18, (0, 0, 16), "Skin", (.98, 1, 1.05), n=26)
        nose(h, 5.6, 18, 15, (1.2, .9, .9))
        ears(h, 17)
        for s in (-1, 1):
            h.tube([(18.6, 0, 9), (19.4, s * 7, 7.6), (16, s * 15, 10), (12, s * 21, 17)], [3.4, 4, 2.6, .8], "WoodDark", 10)
            h.ball(5, (-6, s * 13, 20), "WoodDark", (1, .8, 1.4), n=10)
        if who == "pilot":
            h.ring(8, 1.2, (16, 8, 22), "Trim", (0, 90, 0), 18, 6).ring(8, 1.2, (16, -8, 22), "Trim", (0, 90, 0), 18, 6)
        out += [b, h]
    # Flight attendant: immaculate, furious
    b, h = Model("body_attendant"), Model("head_attendant")
    b.lathe([(20, 0), (21, 2), (16, 22), (13, 36), (17, 50), (12, 62), (7, 68)], (0, 0, 0), "Stripe", n=26, scale=(.86, 1, 1)).ring(14, 1.8, (0, 0, 35), "Trim", n=24, scale=(.88, 1))
    b.ball(7, (12, 0, 62), "Trim", (.8, 1.5, .7), n=12).ball(5, (11, 9, 58), "Trim", (.5, 1.4, .8), (40, 0, 0), 10).slab([(-9, 46), (-3, 46), (-3, 43), (-9, 43)], 1, (16, 0, 0), "Brass", (0, 0, 0), .2)
    h.ball(16.6, (0, 0, 17), "Skin", (.96, .96, 1.1), n=26)
    nose(h, 3.8, 16, 15)
    ears(h, 15.6)
    h.ball(17.6, (-3.4, 0, 21), "WoodDark", (1, 1, .96), n=22).ball(9, (-14, 0, 32), "WoodDark", n=16).ball(5.6, (13, 0, 7.4), "Red", (.5, 1, .42), n=12)
    h.slab([(-15, 0), (15, 0), (11, 9), (-11, 9)], 15, (4, 0, 33), "Stripe", (0, -12, 0), 2).ball(2.6, (12.6, 0, 40), "Trim", n=10)
    for s in (-1, 1):
        h.box((2, 9, 1.8), (16.4, s * 6.4, 25.4), "Ink", .6, (s * 26, 0, 0))
    out += [b, h]
    # Alien in a human suit that nearly fits
    b, h = Model("body_alien"), Model("head_alien")
    b.lathe([(12, 0), (17, 3), (20, 26), (24, 48), (15, 62), (7, 68)], (0, 0, 0), "Grey", n=24, scale=(.8, 1, 1)).slab([(-8, 66), (8, 66), (0, 34)], 3, (15, 0, 0), "White", (0, 0, 0), .4).tube([(16.6, 0, 62), (18, 0, 50), (17.4, 0, 38)], [2, 3, 3.6], "GlowPurple", 8)
    h.ball(21, (-2, 0, 24), "Alien", (.96, 1.14, 1.1), n=26).ball(12, (4, 0, 8), "Alien", (1, .9, .9), n=18)
    for s in (-1, 1):
        h.ball(7.4, (14.6, s * 9.4, 20), "Ink", (.6, 1, 1.35), (s * 22, 0, 0), 16).ball(2, (19, s * 8, 24), "White", n=8)
        h.tube([(-2, s * 9, 44), (0, s * 13, 56)], 1.4, "Alien", 6).ball(3.8, (0, s * 13, 58), "GlowPurple", n=10)
    h.tube([(17, -7, 3.4), (18, 0, 4.6), (17, 7, 3.4)], 1.1, "WoodDark", 6)  # the moustache is the disguise
    out += [b, h]
    # Scientist: coat to the ankles, hair to the ceiling
    b, h = Model("body_scientist"), Model("head_scientist")
    b.lathe([(23, 0), (24, 2), (18, 30), (19, 52), (12, 66), (7, 70)], (0, 0, 0), "White", n=26, scale=(.84, 1, 1)).slab([(-6, 68), (6, 68), (0, 44)], 3, (15, 0, 0), "Teal", (0, 0, 0), .4).box((2, 11, 10), (17.6, -8, 42), "Cream", .6).box((1.6, 2, 9), (19, -6, 47), "Red", .4).box((1.6, 2, 9), (19, -10, 47), "Teal", .4)
    h.ball(17, (0, 0, 17), "Skin", (.96, .95, 1.12), n=26)
    nose(h, 4.6, 16.6, 15, (1.5, .8, .8))
    for s in (-1, 1):
        h.ring(8, 1.6, (16, s * 8, 21), "Ink", (0, 90, 0), 20, 6)
        for i in range(5):
            h.ball(7.4, (-8 + i * 2, s * (16 + i % 2 * 3), 22 + i * 4.4), "White", (1, 1, 1.1), n=10)
    h.ball(7, (-10, 0, 40), "White", n=10)
    out += [b, h]
    # Hermit: a beard with somebody behind it
    b, h = Model("body_hermit"), Model("head_hermit")
    b.lathe([(21, 0), (25, 4), (21, 30), (17, 50), (9, 58)], (0, 0, 0), "Card", n=22).ring(21, 2.2, (0, 0, 28), "Wood", n=22)
    for k in range(9):
        b.ball(7, (21 * math.cos(k * .7), 21 * math.sin(k * .7), 3), "Leaf", (.6, .9, 1.3), n=8)
    h.ball(17, (0, 0, 18), "Skin", n=24)
    nose(h, 5.8, 17.4, 16)
    for i in range(14):
        a = math.radians(-78 + 12 * i)
        h.ball(7.4, (13 * math.cos(a), 15 * math.sin(a), 5 - 9 * math.cos(a) - i % 2 * 5), "White", (1, 1, 1.3), n=10)
    h.ball(8, (13, 0, -11), "White", (1, 1, 1.5), n=10).lathe([(22, 0), (23, 2), (16, 9), (8, 15), (1, 16)], (-2, 0, 30), "Leaf", n=14)
    out += [b, h]
    # Trader: mostly coat, and the coat is mostly pockets
    b, h = Model("body_trader"), Model("head_trader")
    b.lathe([(28, 0), (30, 3), (25, 28), (26, 50), (14, 64), (8, 67)], (0, 0, 0), "TealDark", n=26, scale=(.84, 1, 1))
    for i, c in enumerate(("Brass", "Red", "Leaf", "Ice", "Gold", "Pink")):
        b.box((3, 9, 9), (22 - i // 2 * 1.2, (-1 if i % 2 else 1) * 11, 14 + i // 2 * 15), "WoodDark", 1).ball(3.4, (23.6 - i // 2 * 1.2, (-1 if i % 2 else 1) * 11, 20 + i // 2 * 15), c, n=10)
    h.ball(16.4, (0, 0, 15), "Skin", (.98, 1, 1.04), n=24).ball(18, (-3, 0, 17), "TealDark", (1, 1.06, 1.1), n=20)
    nose(h, 6, 17.6, 13, (1.6, .7, .7))
    h.lathe([(33, 0), (34, 1.4), (33, 3), (17, 4), (15, 18), (11, 22), (1, 22)], (0, 0, 29), "Ink", (0, 6, 0), 26).ring(17, 2, (0, 0, 36), "Brass", (0, 6, 0), 24)
    out += [b, h]
    # Resort guest: shirt, belly, no plans
    b, h = Model("body_guest"), Model("head_guest")
    b.lathe([(18, 0), (26, 4), (30, 20), (26, 40), (17, 54), (8, 60)], (0, 0, 0), "Tint", n=26, scale=(1, 1, 1))
    for i in range(12):
        a, z = math.radians(i * 67), 8 + i * 13 % 38
        r = 29 - abs(z - 20) * .22
        b.ball(4.6, (r * math.cos(a), r * math.sin(a), z), ("Yellow", "Pink", "White")[i % 3], (.5, 1, 1) if abs(math.cos(a)) > .7 else (1, .5, 1), n=8)
    h.ball(18, (0, 0, 16), "Skin", n=26)
    nose(h, 5.4, 18, 14)
    ears(h, 17)
    for s in (-1, 1):
        h.box((4, 13, 9), (16.6, s * 7.6, 20), "Ink", 2.6)
    h.lathe([(29, 0), (30, 1.4), (28, 3), (16, 4), (14, 14), (1, 17)], (-1, 0, 28), "Card", n=24).ring(15.6, 2, (-1, 0, 33), "Leaf", n=22)
    out += [b, h]
    # A chicken, standing as tall as it can
    b, h = Model("body_chicken"), Model("head_chicken")
    b.ball(25, (-2, 0, 24), "White", (1.1, 1, 1), n=24).ball(14, (6, 0, 46), "White", (1, 1, 1.3), n=18)
    for i in range(5):
        b.ball(10, (-27 - i % 2 * 4, (i - 2) * 6, 34 + (2 - abs(i - 2)) * 5), "White", (1, .5, 1.3), (0, -30, 0), 10)
    h.ball(16.6, (0, 0, 14), "White", (1, 1, 1.15), n=24).cyl(7, 13, (20, 0, 11), "Orange", 1, .6, (0, 90, 0), 12).ball(4, (17, 0, 2), "Red", (.8, 1, 1.5), n=10)
    for i in range(3):
        h.ball(6, (9 - i * 8, 0, 33 + (i == 1) * 2), "Red", (.9, .55, 1.1), n=10)
    out += [b, h]
    return out


def hats():
    out = []
    h = Model("hat_pilot")
    h.lathe([(20, 0), (21, 1), (20, 8), (27, 15), (26, 18), (4, 20)], (0, 0, 0), "Ink", n=28).ring(21, 1.5, (0, 0, 5), "Gold", n=26).ball(15, (14, 0, 1.4), "Ink", (1.1, 1.16, .15), (0, 10, 0), 18).slab([(-10, 10), (-3, 13), (0, 17), (3, 13), (10, 10), (0, 6)], 2, (24, 0, 0), "Gold", (0, 14, 0), .4)
    out.append(h)
    h = Model("hat_crown")
    h.lathe([(20, 0), (21, 1), (20, 11), (18, 11), (18, 1)], (0, 0, 0), "Steel", n=20)
    for i in range(7):
        a = i * 360 / 7
        r = math.radians(a)
        h.box((3, 9, 16), (19 * math.cos(r), 19 * math.sin(r), 15), "Steel", 1, (0, 0, a), taper=.3).ball(3, (19 * math.cos(r), 19 * math.sin(r), 24), ("Red", "Gold", "Ice")[i % 3], n=10)
    out.append(h)
    h = Model("hat_ufo")
    h.lathe([(4, 4), (34, 10), (36, 13), (30, 18), (14, 21)], (0, 0, 0), "Steel", n=28).ball(14, (0, 0, 20), "Ice", (1, 1, .9), n=18)
    for i in range(8):
        h.ball(2.8, (31 * math.cos(i * math.pi / 4), 31 * math.sin(i * math.pi / 4), 16), "GlowPurple" if i % 2 else "Screen", n=8)
    out.append(h)
    h = Model("hat_toilet")
    h.ring(22, 5, (0, 0, 2), "White", n=28, m=10, scale=(1.15, 1)).box((6, 30, 30), (-27, 0, 16), "White", 3, (0, -10, 0)).cyl(3, 5, (-26, 8, 33), "Steel", n=10)
    out.append(h)
    h = Model("hat_coconut")
    h.lathe([(21, 0), (22, 2), (20, 10), (13, 18), (1, 21)], (0, 0, -2), "WoodDark", n=20).ring(21, 1.6, (0, 0, -1), "White", n=22).box((8, 2, 26), (0, 10, 28), "Leaf", .6, (-16, 0, 0), taper=.2)
    out.append(h)
    h = Model("hat_chef")
    h.cyl(19, 17, (0, 0, 8), "White", n=24)
    for i in range(7):
        h.ball(11.6, (13 * math.cos(i * .9), 13 * math.sin(i * .9), 23), "White", n=12)
    h.ball(13, (0, 0, 28), "White", n=14)
    out.append(h)
    h = Model("hat_lava")
    h.ball(20, (0, 0, 6), "Night", (1.1, 1.05, .75), n=9)
    for i in range(5):
        h.ball(7, (14 * math.cos(i * 1.3), 13 * math.sin(i * 1.3), 9 + i % 2 * 6), "Lava", (1.1, 1, .7), n=8)
    out.append(h)
    h = Model("hat_halo")
    h.ring(21, 2.6, (0, 0, 20), "Lamp", (0, 9, 0), 30, 8).tube([(-16, 0, 2), (-21, 0, 20)], .8, "Brass", 6)
    out.append(h)
    h = Model("hat_horns")
    for s in (-1, 1):
        h.tube([(2, s * 12, 0), (3, s * 18, 8), (2, s * 19, 18), (-1, s * 14, 27)], [5.6, 5, 3.4, .6], "Red", 12)
    out.append(h)
    h = Model("hat_gold")
    h.lathe([(29, 0), (30.4, 1), (29, 2.4), (21.4, 3), (21, 10), (17, 18), (8, 22), (1, 22.6)], (0, 0, 0), "Gold", n=30).ring(21.4, 1.6, (0, 0, 5), "Red", n=28)
    out.append(h)
    return out


def ALL():
    return limb_parts() + staff() + customers() + flyers() + hats()
