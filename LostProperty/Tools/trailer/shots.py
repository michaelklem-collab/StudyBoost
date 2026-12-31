"""Every shot in the trailer. Usage: LP_DATA=data.json python shots.py out_dir [names|all] [--draft]"""
import math, os, random, sys
import bpy
from stage import Stage, P, HALF, FPS, clamp, lerp, mixv, smooth, ramp, out, spring, rad
from plan import BEAT, BAR, timeline

SHOTS = {}
PLAN, _ = timeline()
sin, pi = math.sin, math.pi


def shot(f): SHOTS[f.__name__] = f; return f
def jolt(t, at, size, last=.45):
    """Camera shake after something heavy lands."""
    k = size * max(0, 1 - (t - at) / last) ** 2 if t >= at else 0
    return (k * sin(t * 71), k * sin(t * 83 + 1), k * sin(t * 97 + 2))
def add(a, b): return tuple(p + q for p, q in zip(a, b))


def toss(t, p, v, spin=(0, 0, 0), floor=None, rest=15, bounce=.45, g=980):
    """Where a thrown thing is after t seconds, bouncing on floor. Returns position and turn."""
    x, y, z = p
    vz, turn, left = v[2], 1., max(0, t)
    gone = 0
    if floor is not None:
        for _ in range(5):
            h = z - (floor + rest)
            land = (vz + math.sqrt(max(0, vz * vz + 2 * g * h))) / g
            if left < land:
                break
            left, z, vz, turn = left - land, floor + rest, (vz - g * land) * -bounce, turn * .6
            gone += land * turn / .6
        else:
            left, vz, g = 0, 0, 0
    z += vz * left - g * left * left / 2
    slide = min(max(0, t), 1.6)
    k = gone + left * turn
    return (p[0] + v[0] * slide * (1 - .2 * slide), p[1] + v[1] * slide * (1 - .2 * slide), z), tuple(s * k for s in spin)


# ---- The quiet part

@shot
def train(st):
    st.room(lamps=.55, sun=1.15, skip=("scanner_arch",))
    st.rows()
    tr = [st.thing("train", x=0, y=800, z=-10) for _ in range(3)]
    st.item("cactus", 330, 262, 6, "HueBlue", -90)
    def update(t, dt):
        for i, c in enumerate(tr):
            c.at(-2300 + i * 925 + 2050 * (1 - (1 - clamp(t / 3.6)) ** 2.2), 800, -10)
        k = smooth(t / 3.5)
        st.view.update(eye=(lerp(-330, -285, k), lerp(-150, -60, k), lerp(150, 158, k)), look=(lerp(30, 40, k), 540, lerp(200, 205, k)), lens=27, blur=.12)
    st.update = update


@shot
def belt(st):
    st.room(lamps=.8, sun=.9, skip=("scanner_arch",))
    row = [("rubber_duck", "HueYellow", -14), ("cactus", "HueBlue", -6), ("toy_robot", "HueRed", 8), ("shifty_box", "HueCream", 6), ("slime_jar", "HuePurple", -10), ("birdcage", "HueYellow", 0), ("suitcase", "HueGreen", 75)]
    things = [(st.item(n, 0, 300, 87, h), n, yaw) for n, h, yaw in row]
    def update(t, dt):
        st.belt(t, 92)
        for i, (th, n, yaw) in enumerate(things):
            th.at(120 - i * 72 + t * 92 - 60, 300 + (-24 if i % 2 else 22), 87 + HALF[n], yaw + sin(t * 3 + i) * 2, (sin(t * 11 + i * 2) * 1.6, 0))
        # A cactus that notices the camera.
        k = smooth(t / 2.7)
        st.view.update(eye=(lerp(415, 400, k), lerp(268, 290, k), lerp(176, 164, k)), look=(100, 301, lerp(104, 100, k)), focus=(lerp(90, 170, k), 300, 105), lens=44, blur=.9)
    st.update = update


def window(st, who, hue, skin, x, **k):
    return st.person(who, hue, skin, x=x, y=-405, yaw=90, **k)


@shot
def bell(st):
    st.room(lamps=.9)
    b = st.thing("bell", x=20, y=-292, z=100, yaw=90)
    p = window(st, "pensioner", "HuePurple", "Skin0", 0, seed=1)
    def update(t, dt):
        hit = .42
        down = smooth((t - .12) / (hit - .12)) if t < hit else 1 - out((t - hit) / .5)
        # The figure faces +y, so its own "side" runs along -x.
        p.reach[1] = (70, -13, lerp(97, 83, down), 24) if t > .02 else None
        s = 1 - .28 * math.exp(-9 * (t - hit)) * math.cos(38 * (t - hit)) if t > hit else 1
        b.at(20, -292, 100, 90, scale=(2 - s, 2 - s, s))
        st.view.update(eye=(38, -165, 150), look=(8, -300, 124), focus=(20, -290, 114), lens=40, blur=1.1)
    st.update = update


@shot
def ask(st):
    st.room(lamps=.95)
    p = window(st, "pensioner", "HuePurple", "Skin0", 0, seed=1)
    p.look = 4
    def update(t, dt):
        p.talking = 1 if .35 < t < 1.35 or 1.95 < t < 3.6 else 0
        p.look = 4 + 6 * ramp(t, 3.6, 3.9)
        p.eyes = 1.18 if t > 3.75 else 1
        p.roll = 5 * ramp(t, 1.6, 1.9)
        st.view.update(eye=(26, -178, 158), look=(24, -400, 138), focus=(0, -378, 150), lens=38, blur=.9)
    st.update = update


@shot
def stare(st):
    st.room(lamps=.95)
    st.rows()
    st.slats and st.item("vase", -90, 300, 87, "HuePurple")
    s = st.person("staff", "HueRed", "Skin4", "hat_traffic", x=0, y=-175, yaw=-90, seed=2)
    c = st.thing("clock", "HueYellow")
    s.hold = c
    def update(t, dt):
        tick = math.floor(t / .5)
        s.look = 27 * ramp(t, .7, .95) * (1 - ramp(t, 1.45, 1.65))
        s.eyes = 1.3 if t > 1.6 else 1
        s.mouth = .3 if t < 1.7 else .6
        ring = clamp((t - 1.95) / .1)
        s.hold_at = (43, ring * 2.2 * sin(t * 120), 64 + ring * 1.5 * sin(t * 97), (6 if tick % 2 else -6) * (1 - ring) + ring * 9 * sin(t * 90), -14, 0)
        st.view.update(eye=(-14, -335, 156), look=(0, -175, 119), focus=(0, -215, 120), lens=24, blur=.8)
    st.update = update


# ---- The music starts

def crew(st, spots):
    looks = [("HueRed", "Skin4", "hat_traffic"), ("HueBlue", "Skin0", "hat_plant"), ("HueGreen", "Skin2", "hat_propeller"), ("HueYellow", "Skin3", "hat_cap")]
    return [st.person("staff", *looks[i], x=x, y=y, yaw=yaw, seed=i + 1) for i, (x, y, yaw) in enumerate(spots)]


@shot
def office(st):
    st.room()
    st.rows()
    st.thing("train", x=80, y=800, z=-10)
    a, b, c, d = crew(st, [(0, 0, 0)] * 4)
    for who, x, hue, skin in (("pensioner", -300, "HuePurple", "Skin0"), ("magician", 0, "HueRed", "Skin4"), ("child", 300, "HueYellow", "Skin1")):
        p = window(st, who, hue, skin, x, seed=x / 100 + 4)
        p.wave = who != "pensioner"
        p.talking = who == "pensioner"
    a.hold, b.hold, c.hold, d.hold = st.thing("rubber_duck", "HueYellow"), st.thing("birdcage", "HueCream"), st.thing("suitcase", "HueGreen"), st.thing("trumpet", "HueYellow")
    c.hold_at = (44, 0, 50, 0, 0, 90)
    ride = [(st.item(n, 0, 300, 87, h), n, i * 40) for i, (n, h) in enumerate((("teapot", "HueBlue"), ("cactus", "HueRed"), ("bowling_ball", "HuePurple"), ("snow_globe", "HueRed"), ("boot", "HueYellow"), ("vase", "HueGreen"), ("bag", "HueRed"), ("toy_robot", "HuePurple")))]
    for n, x, y, h in (("briefcase", 430, 350, "HuePurple"), ("magnet", 330, 300, "HueRed"), ("bag", 380, 250, "HueBlue")):
        st.item(n, x, y, 6, h, x)
    def run(p, t, a0, a1, speed, wiggle=0):
        p.x, p.y = a0[0] + (a1[0] - a0[0]) * t / 3.6, a0[1] + (a1[1] - a0[1]) * t / 3.6 + wiggle * sin(t * 3)
        p.yaw, p.pace = math.degrees(math.atan2(a1[1] - a0[1] + wiggle * 3 * cos3(t), a1[0] - a0[0])), speed
    def cos3(t): return math.cos(t * 3) * 3.6 / 3
    def update(t, dt):
        st.belt(t, 150)
        for i, (th, n, yaw) in enumerate(ride):
            th.at(-740 + (i * 120 + 150 * t) % 1000, 300, 87 + HALF[n], yaw)
        run(a, t, (-420, 60), (430, -60), 400, 26)
        run(b, t, (520, 160), (-560, 90), 420, -30)
        run(c, t, (-180, -160), (330, 200), 330)
        run(d, t, (120, 200), (-480, -170), 360)
        k = smooth(t / 3.64)
        e = mixv((130, -520, 214), (690, -215, 262), k)
        st.view.update(eye=e, look=mixv((0, 0, 125), (-140, 130, 92), k), lens=lerp(24, 20, k), blur=.05, focus=(0, 0, 110))
    st.update = update


@shot
def shake(st):
    st.room()
    st.rows()
    s = crew(st, [(120, 20, -62)])[0]
    case, lid = st.thing("suitcase", "HueGreen"), st.thing("suitcase_open", "HueGreen")
    r, bits = random.Random(8), []
    for i, (n, h) in enumerate([("bag_small", "HueRed"), ("rubber_duck", "HueYellow"), ("bag_small", "HueBlue"), ("boot", "HueRed"), ("bag_small", "HueYellow"), ("teapot", "HueBlue"), ("rubber_duck", "HueYellow"), ("bag_small", "HuePurple"), ("trumpet", "HueYellow"), ("snow_globe", "HueRed"), ("boot", "HueGreen"), ("cactus", "HueBlue")]):
        bits.append((st.thing(n, h), (r.uniform(-130, 150), r.uniform(-190, 20), r.uniform(260, 470)), tuple(r.uniform(-520, 520) for _ in range(3)), .62))
    s.hold = case
    burst = 2 * BEAT
    def update(t, dt):
        k = 1 if t < burst else max(0, 1 - (t - burst) * 5)
        s.hold_at = (46, k * 9 * sin(t * 34), 58 + k * 13 * sin(t * 34 + 1) + 3, k * 14 * sin(t * 34), 0, -90)
        s.eyes, s.mouth = (1, .4) if t < burst else (1.4, 1.7)
        s.air = False
        s.roll = 3 * k * sin(t * 34)
        s.pitch = -9 * out((t - burst) * 6) * (1 - ramp(t, burst + .3, burst + .7)) if t > burst else 0
        s.step(0)
        lid.m, lid.shown = case.m.copy(), t >= burst
        at = case.m.translation
        for th, v, spin, size in bits:
            th.shown = t >= burst
            p, w = toss(t - burst, (at.x, -at.y, at.z + 15), v, spin, 0, 12, .5)
            th.at(*p, w[2], (w[0], w[1]), size * min(1, .3 + (t - burst) * 6))
        st.view.update(eye=add((222, -262, 118), jolt(t, burst, 5)), look=(128, 0, lerp(104, 122, ramp(t, burst, burst + .5))), lens=lerp(29, 25, out((t - burst) * 3)) if t > burst else lerp(31, 29, t / burst), blur=.5, focus=(120, 0, 110), roll=-3)
    st.update = update


@shot
def poke(st):
    st.room()
    st.rows()
    d = st.item("rubber_duck", 0, -285, 100, "HueYellow", -40)
    s = crew(st, [(-98, -212, -36)])[0]
    hit = 2 * BEAT
    def update(t, dt):
        near = smooth((t - .15) / .45) * .55 + .45 * smooth((t - hit + .12) / .12)
        back = out((t - hit - .1) * 4) if t > hit + .1 else 0
        k = near * (1 - back)
        s.reach[0] = (lerp(26, 67, k), -lerp(24, 7, k), lerp(62, 84, k), 0)
        s.eyes, s.mouth = (1, .3) if t < hit else (1.45, 1.9)
        s.look = 14
        s.pitch = -11 * out((t - hit) * 7) * (1 - .5 * ramp(t, hit + .4, hit + .8)) if t > hit else 4 * k
        q = t - hit
        if q < 0:
            size = (1, 1, 1)
        elif q < .1:
            size = mixv((1, 1, 1), (1.45, 1.45, .5), q / .1)
        else:
            w = math.exp(-5 * (q - .1)) * math.cos(34 * (q - .1))
            size = (1 + .45 * w, 1 + .45 * w, 1 - .5 * w)
        grow = 1.35
        d.at(0, -285, 100 + 17 * grow * size[2], -40 + (6 * sin(q * 30) * math.exp(-4 * q) if q > 0 else 0), scale=tuple(grow * c for c in size))
        st.view.update(eye=add((44, -432, 150), jolt(t, hit, 5)), look=(-46, -262, lerp(131, 134, ramp(t, 0, 1.8))), focus=(-10, -280, 125), lens=lerp(33, 36, t / BAR), blur=.55, roll=2)
    st.update = update


@shot
def weigh(st):
    st.room()
    st.rows()
    b = st.thing("shifty_box", "HueCream")
    s = crew(st, [(0, 0, 0), (-318, 118, 212)])
    s[0].x, s[0].y, s[0].yaw = -572, -2, 40
    s = s[1]
    lands = [BEAT, 2 * BEAT, 3 * BEAT]
    def update(t, dt):
        h, sq, big = 0, 0, 0
        for i, a in enumerate(lands):
            up = [.32, .36, .42][i]
            if a - up < t < a:
                k = (t - (a - up)) / up
                h = [26, 46, 95][i] * 4 * k * (1 - k)
            if a <= t < a + .3:
                sq, big = [.18, .28, .5][i] * math.exp(-9 * (t - a)) * math.cos(30 * (t - a)), i
        b.at(-424, 70, 16 + 21 * 1.25 * (1 - sq) + h, -58 + 8 * sin(h * .05), (0, 0), (1.25 * (1 + sq * .6), 1.25 * (1 + sq * .6), 1.25 * (1 - sq)))
        for p in st.people:
            q = t - lands[2]
            p.air = 0 < q < .42
            p.z = max(0, 300 * q - 720 * q * q) if q > 0 else 0
            p.look, p.eyes = 12, 1.4 if t > lands[1] else 1.1
        st.view.update(eye=add((-306, -215, 114), jolt(t, lands[2], 16, .6)), look=(-428, 78, lerp(92, 98, t / BAR)), lens=29, blur=.35, focus=(-420, 60, 60), roll=-2)
    st.update = update


@shot
def give(st):
    st.room(sun=1.1)
    kid = window(st, "child", "HueYellow", "Skin1", 0, seed=3)
    mum = window(st, "commuter", "HueBlue", "Skin3", 190, seed=5)
    mum.y, mum.yaw = -470, 120
    s = crew(st, [(-62, -165, -78)])[0]
    d = st.item("rubber_duck", 0, -290, 100, "HueYellow", -90)
    got = 1.5 * BEAT
    r = random.Random(3)
    conf = [(st.thing("bag_small", r.choice(P.HUES)), (r.uniform(-230, 230), r.uniform(-130, 60), r.uniform(250, 520)), tuple(r.uniform(-700, 700) for _ in range(3))) for _ in range(0)]
    def update(t, dt):
        k = smooth(t / (got - .12))
        s.reach[1] = (lerp(40, 66, k) - 40 * ramp(t, got, got + .3), 12, 86, 0)
        s.joy = False
        s.wave = t > got + .35
        if s.wave:
            s.reach[1] = None
        s.eyes = 1.1
        kid.joy = t > got
        kid.eyes = 1.45 if t > .3 else 1
        kid.mouth = 1.6 if t > got else .5
        kid.z = 28 + (abs(sin((t - got) * 9)) * 20 if t > got else 0)  # on tiptoe to see over the counter
        if t < got:
            d.at(lerp(-30, 0, k), lerp(-235, -312, k), 100 + 17 * 1.25, -90 + 180 * k, scale=1.25)
        else:
            q = clamp((t - got) / .22)
            up = mixv((0, -312, 121), (0, -398, kid.z + 168), out(q))
            d.at(up[0], up[1], up[2], 90, (12 * sin(t * 16), 0), 1.25)
            kid.reach = [(8, -16, 88, 0), (8, 16, 88, 0)]
        st.view.update(eye=(lerp(66, 48, t / BAR), -128, 158), look=(-6, -400, 141), focus=(0, -390, 140), lens=28.5, blur=.5, roll=2)
    st.update = update


@shot
def wrong(st):
    st.room()
    e = window(st, "executive", "HueGreen", "Skin2", 0, seed=2)
    c = st.item("cactus", 70, -300, 100, "HueBlue", 90, scale=1.15)
    def update(t, dt):
        e.turn = -30 * ramp(t, .1, .3) * (1 - ramp(t, .85, 1.0))
        e.look = 24 * ramp(t, .1, .3) * (1 - ramp(t, .85, 1.0))
        e.eyes = None if t > 1.05 else 1
        e.cross = t > 1.05
        e.talking = 1 if 1.05 < t < 2.3 else 0
        c.at(70, -300, 100 + 24 * 1.15 * (1 + .02 * sin(t * 6)), 90, (3 * sin(t * 2.4), 0), 1.15)
        st.view.update(eye=(26, -120, 165), look=(42, -400, 147), focus=(0, -380, 150), lens=34, blur=.7)
    st.update = update


def flicker(t):
    """1 is on. Dies at the end."""
    for a, b in ((.18, .24), (.36, .45), (.52, .56), (.66, 9)):
        if a < t < b:
            return 0
    return 1


def four(st):
    ps = crew(st, [(-205, 30, -90), (-68, 0, -90), (68, 10, -90), (205, 34, -90)])
    for i, p in enumerate(ps):
        p.yaw = -90 + (i - 1.5) * 5
    return ps


@shot
def lights(st):
    st.room()
    st.rows()
    ps = four(st)
    for l in st.lights:
        base = l.data.energy
        st.dial(l.data, "energy", lambda t, b=base: b * (.0001 + flicker(t)))
    st.dial(st.bg.inputs[1], "default_value", lambda t: .8 * (.06 + .94 * flicker(t)))
    lamp = bpy.data.materials["Lamp"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"]
    st.dial(lamp, "default_value", lambda t: 6 * flicker(t))
    def update(t, dt):
        for p in ps:
            p.look, p.eyes = -26 * ramp(t, .1, .3), 1.35
        st.view.update(eye=(0, -285, 150), look=(0, 20, 122), lens=19.5, blur=.1)
    st.update = update


@shot
def dark(st):
    # Only eyes. Nothing else needs to be there.
    st.bg.inputs[0].default_value, st.bg.inputs[1].default_value = (.12, .16, .34, 1), .0
    for n in st.bg.id_data.nodes:
        if n.type == "BACKGROUND":
            n.inputs[0].default_value, n.inputs[1].default_value = (.006, .008, .02, 1), 1
    ps = four(st)
    for p in ps:
        for th in p.parts():
            if th is not p.eye:
                th.ob.scale = (0, 0, 0)
                th.at = lambda *a, **k: None
    for ob in [th.ob for p in ps for th in p.parts() if th is not p.eye]:
        ob.hide_viewport = True
    white, ink = (bpy.data.materials[n].node_tree.nodes["Principled BSDF"] for n in ("White", "Ink"))
    white.inputs["Emission Color"].default_value, white.inputs["Emission Strength"].default_value = (1, .98, .92, 1), .9
    ink.inputs["Emission Strength"].default_value, ink.inputs["Base Color"].default_value = 0, (0, 0, 0, 1)
    honk = 1.75
    def update(t, dt):
        for i, p in enumerate(ps):
            for th in p.parts():
                th.shown = th is p.eye
            p.eyes = 0.05 if (i == 1 and .55 < t < .67) or (i == 3 and 1.0 < t < 1.12) or (i == 0 and .8 < t < .92) else 1.0
            p.turn = 0 if t < 1.15 else (1.5 - i) * -9 * ramp(t, 1.15, 1.3)
            p.blink = 1
            if t > honk:
                q = t - honk
                p.z = max(0, 330 * q - 800 * q * q)
                p.eyes = 1.7
                p.turn = (28 if i < 2 else -28) * ramp(q, .55, .7)
        st.view.update(eye=(0, -285, 150), look=(0, 20, 122), lens=19.5, blur=0)
    st.update = update


# ---- Everything goes wrong

@shot
def overdrive(st):
    st.room(lamps=.8, skip=(("mat", 380, 300),))
    st.rows()
    a, b = crew(st, [(330, 180, 170), (300, 425, 200)])
    r, flying = random.Random(21), []
    names = ["suitcase", "teapot", "boot", "bowling_ball", "rubber_duck", "cactus", "trumpet", "bag", "vase", "clock", "toy_robot", "parcel", "birdcage", "briefcase", "rubber_duck", "snow_globe", "boot", "suitcase", "magnet", "teapot", "bag", "vase", "parcel", "bowling_ball", "cactus", "clock", "rubber_duck", "trumpet"]
    for i, n in enumerate(names):
        flying.append((st.thing(n, r.choice(P.HUES)), n, -.95 + i * .088, r.uniform(-70, 70), r.uniform(120, 330), tuple(r.uniform(-600, 600) for _ in range(3))))
    def update(t, dt):
        st.belt(t, 900)
        for th, n, t0, vy, vz, spin in flying:
            q = t - t0
            x = -760 + 930 * q
            if x < 265:
                th.at(x, 300 + sin(q * 30) * 5, 87 + HALF[n] + abs(sin(q * 22)) * 7, spin[0] * .2 + q * 40, (sin(q * 25) * 9, 0))
            else:
                p, w = toss(q - 1025 / 930, (265, 300, 87 + HALF[n]), (820, vy, vz), spin, 0, 14, .5)
                th.at(*p, w[2], (w[0], w[1]))
        for i, p in enumerate((a, b)):
            p.air, p.dizzy = True, 0
            p.z = abs(sin(t * 7 + i)) * 14
            p.eyes = 1.6
        st.view.update(eye=add((720, 292, 150), jolt(t, 0, 5, 2.5)), look=(0, 300, 132), lens=lerp(24, 20, t / BAR), blur=.08, focus=(300, 300, 120), roll=4 * sin(t * 4))
    st.update = update


@shot
def umbrella(st):
    st.room()
    st.rows()
    a, b = crew(st, [(0, 60, -70), (0, 60, -110)])
    u = st.thing("umbrella_open", "HueBlue")
    def update(t, dt):
        up = lerp(34, 160, smooth(t / 1.75)) + 4 * sin(t * 5)
        x = -40 + 60 * t
        a.x, a.y, a.z, a.air, a.eyes, a.mouth = x, 60, up, True, 1.5, 1.9
        a.roll = 9 * sin(t * 4)
        a.yaw = -70 + 20 * sin(t * 2.2)
        a.reach = [(10, -7, 118, -60), (10, 7, 110, -60)]
        u.at(x + 6 + 4 * sin(t * 4), 46, up + 1.4 * 112 + 38, 30 + t * 40, (6 * sin(t * 4), 6), 1.25)
        # The second one has hold of a foot, which isn't helping.
        b.x, b.y, b.z = x - 62 + 8 * sin(t * 4 - .8), 44, max(0, up - 112)
        b.air, b.eyes, b.mouth, b.yaw = b.z > 0, 1.6, 1.8, -62
        b.reach = [(24, -4, lerp(76, 104, ramp(t, 0, .8)), -60), (30, 10, lerp(76, 104, ramp(t, 0, .8)), -60)]
        b.roll = 16 * sin(t * 4 - .8) * (b.z > 0)
        st.view.update(eye=(-170, -248, lerp(78, 60, t / BAR)), look=(x * .7 - 20, 60, lerp(140, 215, smooth(t / 1.7))), lens=22, blur=.1, focus=(x, 60, 200), roll=-5)
    st.update = update


@shot
def gravity(st):
    st.room(lamps=.9, skip=(("trolley", 430, 80),))
    r = random.Random(12)
    ps = crew(st, [(-190, 60, -60), (100, 95, -110), (290, 130, -130), (-40, 200, -90)])
    ps[1].hold = st.thing("birdcage", "HueYellow")
    tro = st.thing("trolley", x=350, y=20, z=26)
    names = [i["id"] for i in P.DATA["items"]] * 2
    stuff = []
    for i, n in enumerate(names):
        stuff.append((st.thing(n, r.choice(P.HUES)), n, r.uniform(-560, 480), r.uniform(-170, 240), r.uniform(70, 330), r.uniform(0, 6), tuple(r.uniform(-75, 75) for _ in range(3)), r.uniform(0, 360)))
    puddle = [st.thing("slime_puddle", x=-300, y=60, z=1)]
    def lift(t, lag=0): return smooth((t - .12 - lag) / 1.5)
    def update(t, dt):
        for th, n, x, y, h, ph, spin, yaw in stuff:
            k = lift(t, ph * .06)
            th.at(x + 14 * sin(t + ph) * k, y, lerp(HALF[n], h + 12 * sin(t * 1.4 + ph), k), yaw + spin[2] * t * k, (spin[0] * t * k, spin[1] * t * k))
        k = lift(t, .1)
        tro.at(350, 20, lerp(26, 150, k), 20 * k * t, (-28 * k * t * .5, 14 * k))
        for i, p in enumerate(ps):
            k = lift(t, i * .13)
            p.air = k > .02
            p.z = k * (75 + 34 * i % 90 + 40) + 10 * sin(t * 1.7 + i) * k
            p.roll, p.pitch = (55 if i % 2 else -62) * k * clamp(t / 3), (-46 + 34 * i) * k * clamp(t / 3.2)
            p.yaw += 16 * dt * (1 if i % 2 else -1)
            p.eyes = 1.5
        a = lerp(-104, -66, smooth(t / 3.64))
        st.view.update(eye=(20 + 440 * math.cos(rad(a)), 200 + 440 * sin(rad(a)), lerp(105, 150, smooth(t / 3.6))), look=(20, 60, lerp(105, 170, smooth(t / 2.2))), lens=20, blur=.05, roll=lerp(0, 9, smooth(t / 3.6)), focus=(0, 40, 150))
    st.update = update


@shot
def shelf(st):
    st.room(skip=(("shelf", 745, 170), ("shelf_plank", 745, 170), ("trolley", 430, 80)))
    st.rows(skip=170)
    y0 = 170
    st.thing("shelf", x=745, y=y0, z=0, yaw=180)
    planks = [st.thing("shelf_plank", x=745, y=y0, z=z, yaw=180) for z in (42, 117, 192)]
    s = crew(st, [(560, y0, 180)])[0]
    s.x, s.y = 575, y0 - 4
    r = random.Random(6)
    load = []
    names = ["vase", "teapot", "clock", "boot", "rubber_duck", "snow_globe", "cactus", "toy_robot", "slime_jar", "bowling_ball", "teapot", "magnet"]
    for lvl, z in enumerate((42, 117, 192)):
        for j in range(5):
            n = names[(lvl * 5 + j) % len(names)]
            load.append((st.thing(n, r.choice(P.HUES)), n, lvl, z, -76 + j * 38, r.uniform(150, 210), (r.uniform(-250, -90), r.uniform(-60, 60), r.uniform(10, 90)), tuple(r.uniform(-420, 420) for _ in range(3)), r.uniform(0, .16)))
    go = 1.32
    def update(t, dt):
        fall = [go + .26, go + .12, go]
        for lvl, (p, z) in enumerate(zip(planks, (42, 117, 192))):
            k = clamp((t - fall[lvl]) / .22) ** 2
            creak = .8 * sin(t * 50) * ramp(t, .75, 1.3) * (t < fall[lvl])
            p.at(745 - 16 * k, y0, z - 14 * k + creak, 180, (creak, 34 * k))
        for th, n, lvl, z, dy, yaw, v, spin, late in load:
            t0 = fall[lvl] + .08 + late * .7
            size = .95
            shiver = 1.4 * sin(t * 47 + dy) * ramp(t, .75, 1.3) if t < t0 else 0
            if t < t0:
                k = clamp((t - fall[lvl]) / .22) ** 2 * .6
                th.at(742 - 16 * k, y0 + dy, z + 2 + HALF[n] * size + abs(shiver) - 8 * k, yaw, (shiver * 2, -20 * k), size)
            else:
                p, w = toss(t - t0, (730, y0 + dy, z + HALF[n] * size), v, spin, 0, 13, .42)
                th.at(p[0], p[1], p[2], yaw + w[2], (w[0], w[1]), size)
        s.joy = .25 < t < .95
        s.eyes = 1.4 if t > 1.05 else None
        s.turn = -70 * ramp(t, 1.02, 1.16) * (1 - ramp(t, 1.24, 1.32))
        s.mouth = 1.9 if t > 1.2 else None
        hit = go + .5
        s.dizzy = 1. if t > hit else 0.
        s.pitch = 0
        st.view.update(eye=add((215, y0 + 92, 122), jolt(t, go + .35, 13, .8)), look=(655, y0, lerp(118, 106, ramp(t, go, go + .5))), lens=lerp(27, 25, t / 2.7), blur=.25, focus=(575, y0, 110), roll=1.5)
    st.update = update


@shot
def vase(st):
    st.room(sun=1.1)
    st.rows()
    a, b, c = crew(st, [(-250, 10, 0), (250, 40, 180), (20, 200, -90)])
    v = st.thing("vase", "HuePurple")
    r = random.Random(9)
    bits = [(st.shard("HuePurple" if i % 4 else "HueCream", i), (r.uniform(-230, 230), r.uniform(-200, 60), r.uniform(120, 420)), tuple(r.uniform(-800, 800) for _ in range(3))) for i in range(34)]
    def update(t, dt):
        # Slow motion: a long, high arc.
        k = clamp(t / 2.35)
        x, z = lerp(-190, 150, k), 122 + 4 * 118 * k * (1 - k) - 100 * k * k
        fell = t > 2.35
        v.shown = not fell
        v.at(x, 20, max(z, 25), 90 + 40 * t, (0, 300 * k + 10), 1.35)
        for th, vel, spin in bits:
            th.shown = fell
            p, w = toss(t - 2.35, (150, 20, 24), vel, spin, 0, 3, .35)
            th.at(*p, w[2], (w[0], w[1]))
        a.pace, a.stride, a.eyes, a.mouth = 0, 0, 1.5, 1.8
        a.reach = [(34, -16, 72 + 8 * k, 0), (34, 16, 72 + 8 * k, 0)]
        a.lean = 9
        # The hero dives. The hero is not going to make it.
        d = smooth((t - .55) / 1.7)
        b.air = .55 < t < 2.3
        b.x, b.y, b.z = lerp(330, 236, d), 34, 62 * 4 * d * (1 - d) * .8 + 16 * d
        b.pitch = 76 * smooth((t - .5) / 1.2)
        b.eyes, b.mouth = 1.5, 1.8
        b.reach = [(18, -16, 118, -30), (18, 16, 118, -30)]
        c.eyes, c.mouth = 1.5, 1.8
        c.reach = [(17, -21, 78, -80), (17, 21, 78, -80)]
        c.turn = lerp(34, -30, k)
        c.look = lerp(-16, 14, k)
        st.view.update(eye=add((lerp(-60, 30, k), -262, lerp(118, 84, smooth(k))), jolt(t, 2.35, 9)), look=(lerp(-60, 70, smooth(k)), 40, lerp(150, 82, smooth(k * k))), lens=lerp(27, 31, k), blur=.45, focus=(x, 20, 100), roll=lerp(-3, 4, k))
    st.update = update


@shot
def sorry(st):
    st.room(lamps=.95)
    p = window(st, "pensioner", "HuePurple", "Skin0", 0, seed=1)
    box = st.thing("bits_box", "HuePurple")
    s = crew(st, [(-122, -176, -52)])[0]
    s.x, s.y = -118, -190
    def update(t, dt):
        k = out((t - .1) / .55)
        # Its label is on the side that faces the customer, so turn it to face us instead.
        box.at(lerp(-74, 0, k), lerp(-262, -300, k), 100 + 14 * 1.35, 72 + 18 * k, (0, 0), 1.35)
        s.reach[0] = (lerp(56, 30, ramp(t, .55, .9)), -16, 76, 0)
        s.turn, s.look, s.eyes, s.mouth = 0, 6, 1.25, .3
        p.look = 34 * ramp(t, .5, .75) * (1 - ramp(t, 1.45, 1.65))
        p.talking = 1 if 1.65 < t < 3.1 else 0
        p.roll = 5 * ramp(t, 1.5, 1.75)
        p.eyes = 1.1
        st.view.update(eye=(30, -140, 176), look=(22, -400, 122), focus=(0, -350, 140), lens=34, blur=.7)
    st.update = update


# ---- The sell

def studio(st, colour, power=1.):
    P.backdrop(colour)
    bpy.context.object.scale = (3, 3, 1)
    wall = bpy.context.object
    wall.location.z = 0
    for n in st.bg.id_data.nodes:
        if n.type == "BACKGROUND":
            n.inputs[0].default_value = (*[c * .95 for c in colour], 1) if n is not st.bg else (1, .95, .88, 1)
            n.inputs[1].default_value = 1.0 if n is not st.bg else .75 * power
    st.light("SUN", (0, 0, 500), 3.0 * power, (1, .93, .82), rot=(38, 26, 0))
    st.light("AREA", (420, 420, 520), 3.2e6 * power, (.75, .88, 1), size=300, rot=(38, 38, 0))


@shot
def team(st):
    studio(st, (.02, .34, .36), 1.25)
    ps = crew(st, [(0, 219, 0), (0, 73, 0), (0, -73, 0), (0, -219, 0)])
    props = [("cactus", "HueBlue"), ("rubber_duck", "HueYellow"), ("trumpet", "HueYellow"), ("vase", "HuePurple")]
    for p, (n, h) in zip(ps, props):
        p.hold = st.thing(n, h)
        p.home = p.y
    def update(t, dt):
        for i, p in enumerate(ps):
            t0 = i * BEAT
            q = t - t0 + .22
            p.air = q < .22
            p.z = max(0, 620 * (1 - q / .22)) if q < .22 else 0
            p.y = p.home
            p.yaw = -p.home * .03
            after = t - 4 * BEAT
            if after > 0:
                b = (t / BEAT) % 1
                p.z = 26 * 4 * b * (1 - b) if (int(t / BEAT) + i) % 2 == 0 else 0
                p.roll = 5 * sin(t / BEAT * pi + i)
            p.eyes = 1.2 if t > t0 else 1.5
            p.mouth = 1.0 if after > 0 else None
        shake = (0, 0, 0)
        for i in range(4):
            shake = add(shake, jolt(t, i * BEAT, 5, .25))
        st.view.update(eye=add((lerp(840, 770, smooth(t / 3.6)), 0, 118), shake), look=(0, 0, 114), lens=43, blur=.12, focus=(0, 0, 110))
    st.update = update


@shot
def title(st):
    studio(st, (.92, .30, .04), 1.15)
    sign = st.thing("sign")
    ropes = [st.thing("clock_hand") for _ in range(0)]
    ps = crew(st, [(-20, -330, 0), (30, -205, 0), (30, 205, 0), (-20, 330, 0)])
    others = [st.person("pensioner", "HuePurple", "Skin0", x=-190, y=-120, seed=4), st.person("magician", "HueRed", "Skin4", x=-200, y=10, seed=5), st.person("ghost", "HueCream", "Skin5", x=-190, y=140, seed=6), st.person("child", "HueYellow", "Skin1", x=60, y=0, seed=7)]
    for p in ps + others:
        p.wave = True
        p.eyes = 1.15
    others[3].joy = True
    r = random.Random(5)
    pile = [("suitcase", 120, -270, "HueRed", 20), ("cactus", 150, -110, "HueBlue", 8), ("rubber_duck", 165, 95, "HueYellow", -6), ("toy_robot", 140, 175, "HueGreen", -10), ("teapot", 150, 265, "HueBlue", 60), ("birdcage", 95, 312, "HueYellow", 0), ("bowling_ball", 150, -185, "HuePurple", 0), ("clock", 120, -318, "HueRed", 10)]
    items = [(st.thing(n, h), n, x, y, yaw, r.uniform(0, .35)) for n, x, y, h, yaw in pile]
    def update(t, dt):
        k = spring(t - .02, 1.5, 4.2)
        sign.at(40, 0, lerp(900, 322, k), 0, (5 * math.exp(-1.6 * t) * sin(t * 7), 0), 1.55)
        for th, n, x, y, yaw, lag in items:
            q = t - .12 - lag
            p, w = toss(q, (x, y, 520), (0, 0, 0), (0, 0, 0), 0, HALF[n], .4)
            beat = abs(sin(t / BEAT * pi)) * 5 if q > 1.3 else 0
            th.at(p[0], p[1], p[2] + beat, yaw, (0, 0))
        for i, p in enumerate(ps + others):
            b = (t / BEAT + (i % 2) * .5) % 1
            p.z = 15 * 4 * b * (1 - b) * (p.who != "ghost") + (14 + 8 * sin(t * 2) if p.who == "ghost" else 0)
        s = smooth(t / 4.5)
        st.view.update(eye=(lerp(1060, 985, s), 0, 172), look=(0, 0, 186), lens=43, blur=.08, focus=(60, 0, 150))
    st.update = update


@shot
def ghost(st):
    st.room(lamps=.10, sun=.03)
    st.bg.inputs[0].default_value, st.bg.inputs[1].default_value = (.35, .5, 1, 1), .16
    for n in st.bg.id_data.nodes:
        if n.type == "BACKGROUND" and n is not st.bg:
            n.inputs[0].default_value = (.03, .05, .14, 1)
    st.light("POINT", (70, -215, 240), 9e5, (1, .76, .5), 10)
    st.light("AREA", (-120, -560, 330), 1.8e6, (.45, .65, 1), size=160, rot=(-25, -10, 0))
    g = window(st, "ghost", "HueCream", "Skin5", 0, seed=2)
    d = st.item("rubber_duck", -54, -304, 100, "HueYellow", 70)
    def update(t, dt):
        g.z = 6 + 5 * sin(t * 1.9)
        g.talking = 1 if .5 < t < 2.6 else 0
        g.eyes = 1.1
        g.turn = 34 * ramp(t, 3.05, 3.2)
        g.look = 16 * ramp(t, 3.05, 3.2)
        q = t - 2.95
        s = 1 - .4 * math.exp(-7 * q) * math.cos(30 * q) if q > 0 else 1
        d.at(-54, -304, 100 + 17 * 1.2 * s, 62, scale=(1.2 * (2 - s), 1.2 * (2 - s), 1.2 * s))
        st.view.update(eye=(16, -168, 158), look=(20, -400, 140), focus=(0, -385, 150), lens=31, blur=.7)
    st.update = update


if __name__ == "__main__":
    folder, names = sys.argv[1], [a for a in sys.argv[2:] if not a.startswith("--")]
    draft, stills = "--draft" in sys.argv, "--stills" in sys.argv
    for name in list(SHOTS) if names in ([], ["all"]) else names:
        p = PLAN[name]
        at = os.path.join(folder, name)
        os.makedirs(at, exist_ok=True)
        st = Stage()
        SHOTS[name](st)
        st.record(p["frames"])
        frames = range(0, p["frames"], p["step"])
        if stills:
            n = p["frames"]
            frames = [int(n * k) for k in (.08, .5, .92)]
        st.render(at, frames, 1 if draft else 2 if stills else 3, 30 if draft else 40 if stills else 100)
        print("DONE", name, len(list(frames)), flush=True)
