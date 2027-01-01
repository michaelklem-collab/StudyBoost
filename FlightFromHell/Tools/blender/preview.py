"""Renders the exported game meshes with Cycles, using the game's own layout and palette.

These are art previews. They are not screenshots of the game running in Unreal.
Usage: python preview.py data.json out_dir [items|people|room|counter|shelves|all]
"""
import json, math, os, struct, sys
import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MESHES = os.path.join(HERE, "../../Content/Flight/Meshes")
DATA = json.load(open(sys.argv[1]))
OUT = sys.argv[2]
WHAT = sys.argv[3] if len(sys.argv) > 3 else "all"
cache = {}
THEME = {}  # colours the current place changes


def paint(name, hue="HueRed", skin="Skin0"):
    key = {"Tint": hue, "TintDark": hue, "Skin": skin}.get(name, name)
    dark = name == "TintDark"
    label = key + ("_dark" if dark else "") + ("_themed" if key in THEME else "")
    if label in bpy.data.materials:
        return bpy.data.materials[label]
    r, g, b, rough, metal, glow = THEME.get(key) or DATA["paints"][key]
    lin = [((c / 255 + .055) / 1.055) ** 2.4 if c > 10 else c / 255 / 12.92 for c in (r, g, b)]
    if dark:
        lin = [c * .45 for c in lin]
    m = bpy.data.materials.new(label)
    m.use_nodes = True
    s = m.node_tree.nodes["Principled BSDF"]
    s.inputs["Base Color"].default_value = (*lin, 1)
    s.inputs["Roughness"].default_value, s.inputs["Metallic"].default_value = rough, metal
    if glow:
        s.inputs["Emission Color"].default_value, s.inputs["Emission Strength"].default_value = (*lin, 1), glow
    return m


def load(name):
    """Reads .ffm exactly as the game does, then mirrors Y back for Blender."""
    if name in cache:
        return cache[name]
    b = open(os.path.join(MESHES, name + ".ffm"), "rb").read()
    n, at, slots = struct.unpack_from("<I", b, 4)[0], 8, []
    for _ in range(n):
        k = b[at]
        slots.append(b[at + 1:at + 1 + k].decode())
        at += 1 + k
    nv, nt = struct.unpack_from("<II", b, at)
    at += 8
    v = [struct.unpack_from("<6f", b, at + 24 * i) for i in range(nv)]
    at += 24 * nv
    idx = struct.unpack_from(f"<{nt * 3}I", b, at)
    ms = struct.unpack_from(f"<{nt}H", b, at + 12 * nt)
    me = bpy.data.meshes.new(name)
    me.from_pydata([(p[0], -p[1], p[2]) for p in v], [], [idx[i * 3:i * 3 + 3] for i in range(nt)])
    me.polygons.foreach_set("material_index", ms)
    me.polygons.foreach_set("use_smooth", [True] * nt)
    me.normals_split_custom_set_from_vertices([(p[3], -p[4], p[5]) for p in v])
    cache[name] = (me, slots)
    return cache[name]


def put(name, x, y, z, yaw=0, hue="HueRed", skin="Skin0", tilt=(0, 0), scale=1):
    me, slots = load(name)
    ob = bpy.data.objects.new(name, me.copy())
    for s in slots:
        ob.data.materials.append(paint(s, hue, skin))
    s = scale if isinstance(scale, tuple) else (scale,) * 3
    ob.matrix_world = Matrix.Translation((x, -y, z)) @ Euler((math.radians(tilt[0]), math.radians(tilt[1]), math.radians(-yaw)), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1))
    bpy.context.scene.collection.objects.link(ob)
    return ob


HATS = {"hat_cap": 26, "hat_bowler": 33, "hat_traffic": 33, "hat_plant": 36, "hat_propeller": 24}
# body: (neck height, how far forward the face is)
FOLK = {"staff": (54, 19), "pensioner": (55, 16.6), "commuter": (69, 15), "child": (33, 18), "executive": (68, 12.5), "magician": (60, 15), "ghost": (62, 15), "inspector": (66, 15), "captain": (62, 17), "pilot": (62, 17),
        "attendant": (65, 15), "alien": (64, 15), "scientist": (67, 16), "hermit": (55, 16), "trader": (62, 16), "guest": (57, 17), "chicken": (52, 15)}


def person(who, x, y, yaw, hue, skin, z=0, hat=None, act=0, k=1.5):
    """Same assembly as FFFigure in the game."""
    a = math.radians(yaw)
    tall, fx = FOLK[who]

    def part(name, dx, dy, dz, turn=0, tilt=(0, 0), scale=(1, 1, 1)):
        put(name, x + k * (dx * math.cos(a) - dy * math.sin(a)), y + k * (dx * math.sin(a) + dy * math.cos(a)), z + dz * k, yaw + turn, hue, skin, tilt, tuple(k * c for c in scale))
    lift = 14
    part("body_" + who, 0, 0, lift)
    part("head_" + who, 0, 0, lift + tall)
    if hat:
        part(hat, 0, 0, lift + tall + HATS.get(hat, 28))
    if who not in ("alien", "guest"):
        part("eyes", fx, 0, lift + tall + 21)
    if who not in ("chicken", "alien"):
        part("mouth", fx + 1, 0, lift + tall + 7, scale=(1, 1, .5))
    for s in (-1, 1):
        if who != "ghost":
            part("foot", 2, s * 11, 6)
        up = act in (1, 3, 4) and (s > 0 or act != 1)
        part("hand", 12 if up else 6, s * (36 if up else 30), lift + (tall + 22 if up else 22), tilt=(0, -80 if up else 0))


def scene(size, eye, look, lens=35, samples=48, sky=(.75, .86, 1), sky_power=.9):
    s = bpy.context.scene
    s.render.engine, s.cycles.device, s.cycles.samples, s.cycles.use_denoising = "CYCLES", "CPU", samples, True
    s.cycles.max_bounces = 5
    s.render.resolution_x, s.render.resolution_y = size
    if os.environ.get("QUICK"):
        s.render.resolution_percentage, s.cycles.samples = 50, 8
    if os.environ.get("TINY"):
        s.render.resolution_percentage, s.cycles.samples, s.cycles.max_bounces = 21, 6, 2
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - Medium High Contrast"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (*sky, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = sky_power
    s.world = w
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens, cam.data.clip_end, cam.data.clip_start = lens, 10000, 5
    e, l = Vector((eye[0], -eye[1], eye[2])), Vector((look[0], -look[1], look[2]))
    cam.location, cam.rotation_euler = e, (l - e).to_track_quat("-Z", "Y").to_euler()
    s.collection.objects.link(cam)
    s.camera = cam


def light(kind, loc, power, colour=(1, .93, .8), size=60, rot=(0, 0, 0)):
    d = bpy.data.lights.new("l", kind)
    d.energy, d.color = power, colour
    if kind == "AREA":
        d.shape, d.size = "DISK", size
    if kind == "POINT":
        d.shadow_soft_size = size
    if kind == "SUN":
        d.angle = .05
    ob = bpy.data.objects.new("l", d)
    ob.location, ob.rotation_euler = (loc[0], -loc[1], loc[2]), tuple(math.radians(a) for a in rot)
    bpy.context.scene.collection.objects.link(ob)


def shoot(name):
    bpy.context.scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cache.clear()


HUES = ["HueRed", "HueYellow", "HueBlue", "HueGreen", "HuePurple", "HueCream"]


def rows(key):
    for name, x, y, z, yaw, k in DATA[key]:
        put(name, x, y, z, yaw, scale=k)


def outdoors(size, eye, look, lens, sky, sun, samples=32):
    c = [(v / 255) ** 2.2 for v in sky]
    scene(size, eye, look, lens, samples, c, 1.0)
    bpy.context.scene.camera.data.clip_end = 200000
    light("SUN", (0, 0, 900), 1 + 3.4 * sun, (1, .82 + .14 * sun, .6 + .3 * sun), rot=(-40, 30 + 20 * (1 - sun), 0))


def plane(name, eye, look, lens, ground=False, lamps=True):
    clear()
    rows("plane")
    rows("plane_ground" if ground else "plane_air")
    for i, (who, x, y) in enumerate((("staff", 60, 0), ("pensioner", -520, 0), ("staff", 620, 12), ("magician", 380, -8))):
        person(who, x, y, (180, 0, 200, 20)[i], HUES[i], f"Skin{i}", 0, ("hat_cap", None, "hat_pilot", None)[i], i % 3)
    outdoors((1600, 900), eye, look, lens, (120, 190, 240), .8)
    for x in range(-1800, 1900, 300):
        light("POINT", (x, 0, 280), 9e5, (1, .88, .7), 20)
        light("POINT", (x, 0, -60), 6e5, (1, .8, .55), 20)
    shoot(name)


def island(n, eye=(2500, 2600, 900), look=(600, 900, 60), lens=24):
    clear()
    THEME.update(DATA[f"paint_{n}"])
    rows("plane")
    rows("plane_ground")
    rows(f"island_{n}")
    put("sea", 0, 0, -430)
    sky = DATA[f"sky_{n}"]
    outdoors((1600, 900), eye, look, lens, sky[:3], sky[3])
    shoot(f"island_{n}")


def ending(n, shot=0, t=.5):
    clear()
    e = DATA["endings"][n]
    for name, x, y, z, yaw, k in e["set"]:
        put(name, x, y, z, yaw, scale=k)
    end = e["shots"][shot + 1][0] if shot + 1 < len(e["shots"]) else e["seconds"]
    now = e["shots"][shot][0] + (end - e["shots"][shot][0]) * t
    for i, (who, act, x, y, z, yaw, tx, ty, tz, a, b, k) in enumerate(e["cast"]):
        u = 1 if now >= b and b > a else max(0, (now - a) / (b - a)) if b > a else 0
        x, y, z = x + (tx - x) * u, y + (ty - y) * u, z + (tz - z) * u
        if who.startswith("m:"):
            put(who[2:], x, y, z, yaw, scale=k)
        else:
            crew = who.startswith("crew")
            person("staff" if crew else who, x, y, yaw, HUES[i % 6], f"Skin{i % 5}", z, ("hat_cap", "hat_traffic", "hat_propeller", "hat_plant", "hat_crown", None)[i % 6] if crew else "hat_pilot" if who in ("captain", "pilot") else None, act, 1.5 * k)
    at, e0, e1, l0, l1, lens = e["shots"][min(shot, len(e["shots"]) - 1)]
    mid = lambda p, q: tuple(a + (b - a) * t for a, b in zip(p, q))
    eye = mid(e0, e1)
    outdoors((1280, 720), eye, mid(l0, l1), 18 / math.tan(math.radians(lens / 2)), e["sky"][:3], e["sky"][3], 20)
    light("POINT", (eye[0], eye[1], eye[2] + 120), 6e5, (1, .93, .84), 60)
    shoot(f"end_{n:02d}_{shot}")


def lineup():
    clear()
    bpy.ops.mesh.primitive_plane_add(size=40000)
    bpy.context.object.data.materials.append(paint("TealDark"))
    hats = ("hat_pilot", "hat_crown", "hat_ufo", "hat_toilet", "hat_coconut", "hat_chef", "hat_lava", "hat_halo", "hat_horns", "hat_gold")
    for i, who in enumerate(FOLK):
        person(who, 0, (i - 8) * 125, 0, HUES[i % 6], f"Skin{i % 5}", act=i % 4)
    for i, hat in enumerate(hats):
        person("staff", 330, (i - 4.5) * 180, 0, HUES[i % 6], f"Skin{i % 5}", hat=hat, act=i % 4)
    outdoors((1800, 800), (1900, 0, 420), (100, 0, 90), 34, (230, 220, 200), .8)
    shoot("people")


VIEWS = {
    "people": lineup, "cabin": lambda: plane("cabin", (1330, 20, 190), (0, 0, 120), 19), "cockpit": lambda: plane("cockpit", (1590, 0, 215), (1960, 20, 120), 17),
    "cargo": lambda: plane("cargo", (1100, 150, -130), (-300, -60, -260), 18), "back": lambda: plane("back", (-1230, 130, 220), (-1800, -60, 110), 17), "outside": lambda: plane("outside", (4300, 3300, 700), (200, 0, 0), 28, True),
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for w in WHAT.split(","):
        k, *rest = w.split(":")
        if k == "island":
            island(int(rest[0]), *([(0, 200, 5200), (700, 0, 0), 20] if len(rest) > 1 else []))
        elif k == "end":
            ending(int(rest[0]), int(rest[1]) if len(rest) > 1 else 0)
        else:
            VIEWS[k]()
