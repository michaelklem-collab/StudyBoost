"""Renders the exported game meshes with Cycles, using the game's own layout and palette.

These are art previews. They are not screenshots of the game running in Unreal.
Usage: python preview.py data.json out_dir [items|people|room|counter|shelves|all]
"""
import json, math, os, struct, sys
import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MESHES = os.path.join(HERE, "../../Content/LostProperty/Meshes")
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
    """Reads .lpm exactly as the game does, then mirrors Y back for Blender."""
    if name in cache:
        return cache[name]
    b = open(os.path.join(MESHES, name + ".lpm"), "rb").read()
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


def person(who, x, y, yaw, hue, skin, tall, hat=None, hold=None, wave=False, mouth=.5):
    """Same assembly as FLPFigure in the game."""
    a, staff = math.radians(yaw), who == "staff"
    k = 1.4 if staff else 1.55

    def part(name, dx, dy, z, turn=0, hue_=hue, tilt=(0, 0), scale=(1, 1, 1), size=k):
        put(name, x + k * (dx * math.cos(a) - dy * math.sin(a)), y + k * (dx * math.sin(a) + dy * math.cos(a)), z * k, yaw + turn, hue_, skin, tilt, tuple(size * c for c in scale))
    lift = 14
    part("staff_body" if staff else "body_" + who, 0, 0, lift)
    part("staff_head" if staff else "head_" + who, 0, 0, lift + tall)
    if hat:
        part(hat, 0, 0, lift + tall + HATS[hat])
    if hat == "hat_propeller":
        part("propeller", 0, 0, lift + tall + 49, 30)
    fx = {"staff": 19, "commuter": 15, "executive": 12.5, "child": 18, "pensioner": 16.6}.get(who, 15)
    part("eyes", fx, 0, lift + tall + 21)
    part("mouth", fx + 1, 0, lift + tall + 7, scale=(1, 1, mouth))
    for s in (-1, 1):
        if who != "ghost":
            part("foot", 2, s * 11, 6)
        if wave and s > 0:
            part("hand", 12, 38, lift + tall + 22, tilt=(0, -80))
        else:
            part("hand", 30 if hold else 6, s * (18 if hold else 30), lift + (34 if hold else 22))
    if hold:
        part(hold[0], 42, 0, lift + 40, hold[2], hold[1], size=1)


HATS = {"hat_cap": 26, "hat_bowler": 33, "hat_traffic": 33, "hat_plant": 36, "hat_propeller": 24}
TALL = {"staff": 54, "pensioner": 55, "commuter": 69, "child": 33, "executive": 68, "magician": 60, "ghost": 62, "inspector": 66}


def scene(size, eye, look, lens=35, samples=48, sky=(.75, .86, 1), sky_power=.9):
    s = bpy.context.scene
    s.render.engine, s.cycles.device, s.cycles.samples, s.cycles.use_denoising = "CYCLES", "CPU", samples, True
    s.cycles.max_bounces = 5
    s.render.resolution_x, s.render.resolution_y = size
    if os.environ.get("QUICK"):
        s.render.resolution_percentage, s.cycles.samples = 50, 16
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


def backdrop(colour):
    bpy.ops.mesh.primitive_plane_add(size=20000)
    m = bpy.data.materials.new("bd")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*colour, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .9
    bpy.context.object.data.materials.append(m)


def items_sheet():
    clear()
    backdrop((.95, .62, .3))
    names = ["rubber_duck", "suitcase", "umbrella", "clock", "toy_robot", "vase", "magnet", "slime_jar", "birdcage", "shifty_box", "bag", "cactus", "snow_globe", "trumpet", "bowling_ball", "teapot", "briefcase", "boot", "parcel", "gnome", "boomerang", "extinguisher", "party_ball", "umbrella_open"]
    half = {i["id"]: (i["half"][0] if i["shape"] == 1 else i["half"][2]) for i in DATA["items"]}
    hue = [1, 0, 2, 0, 3, 4, 0, 2, 1, 5, 3, 0, 0, 1, 2, 3, 4, 1, 0, 0, 3, 0, 4, 2]
    for i, n in enumerate(names):
        r, c = divmod(i, 8)
        x, y = 105 * r, (c - 3.5) * 74
        put(n, x, y, half.get(n, 17 if n == "parcel" else 15 if n == "bits_box" else 48), 12 + (i * 29) % 50, HUES[hue[i]])
        if n == "suitcase":
            put("suitcase_open", x, y, half[n], 12 + 29, HUES[hue[i]])
    scene((1600, 900), (1010, 0, 580), (105, 0, 30), 58, 40, (1, .95, .9), .55)
    light("AREA", (300, -400, 600), 5.5e6, size=300, rot=(-35, 25, 0))
    light("SUN", (0, 0, 500), 2.2, rot=(35, 25, 0))
    shoot("items")


def people_sheet():
    clear()
    backdrop((.2, .55, .56))
    row = [("staff", "HueYellow", "Skin2", "hat_cap"), ("staff", "HueRed", "Skin0", "hat_traffic"), ("staff", "HueBlue", "Skin4", "hat_plant"), ("staff", "HueGreen", "Skin1", "hat_propeller"),
           ("pensioner", "HuePurple", "Skin0", None), ("commuter", "HueBlue", "Skin3", None), ("child", "HueYellow", "Skin1", None), ("executive", "HueGreen", "Skin2", None), ("magician", "HueRed", "Skin4", None), ("ghost", "HueCream", "Skin5", None), ("inspector", "HueRed", "Skin0", None)]
    for i, (who, hue, skin, hat) in enumerate(row):
        front = i < 4
        x, y = (200, (i - 1.5) * 170) if front else (0, (i - 7) * 150)
        person(who, x, y, -y * .03, hue, skin, TALL[who], hat, ("rubber_duck", "HueYellow", 0) if i == 1 else None, i in (0, 6), .3 + (i * 37 % 60) / 100)
    scene((1600, 900), (1250, 0, 250), (60, 0, 92), 40, 40, (.9, .97, 1), .6)
    light("SUN", (0, 0, 500), 2.6, rot=(38, 28, 0))
    shoot("people")


def room(view, eye, look, lens, size=(1600, 900), samples=36, place=0):
    clear()
    THEME.update(DATA[f"paint_{place}"])
    for name, x, y, z, yaw in DATA[f"pieces_{place}"] + ([["board", 400, 538, 150, -90]] if place else []):
        put(name, x, y, z, yaw, "HueRed")
    THEME.clear()
    for name, x, y, z, yaw, k in DATA[f"view_{place}"]:
        put(name, x, y, z, yaw, scale=k)
    put("cannon_base", 0, 165, 0, -90)
    put("cannon_barrel", 0, 135, 84, -90 + (20 if place else -24), tilt=(0, -24))
    for i in range(16):
        put("belt_slat", -760 + i * 64, 300, 85.6, 0)
    if not place:
        put("train", 80, 800, -10, 0)
    put("breaker_lever", -772, 130, 126, 0, tilt=(0, -35))
    for tilt, k in ((-60, 1), (120, .72)):
        put("clock_hand", 0, 523, 345, -90, tilt=(tilt, 0), scale=(1, 1, k))
    half = {i["id"]: (i["half"][0] if i["shape"] == 1 else i["half"][2]) for i in DATA["items"]}
    def item(n, x, y, z, hue, yaw=0, tilt=(0, 0)):
        put(n, x, y, z + half.get(n, 17 if n == "parcel" else 15), yaw, HUES[hue], tilt=tilt)
    for n, x, h, w in (("suitcase", -560, 0, 20), ("teapot", -430, 3, 50), ("parcel", -330, 0, 10), ("trumpet", -20, 1, 65), ("bowling_ball", 110, 2, 0), ("birdcage", 200, 4, 0)):
        item(n, x, 300, 86, h, w)
    shelf = [("vase", 0, 4), ("snow_globe", 0, 0), ("clock", 1, 2), ("teapot", 2, 5), ("cactus", 1, 0), ("bag", 2, 3), ("boot", 2, 1), ("bag", 0, 2), ("snow_globe", 1, 3), ("toy_robot", 2, 3), ("bowling_ball", 0, 5), ("slime_jar", 1, 1)]
    for i, (n, lvl, hue) in enumerate(shelf):
        item(n, 742, 480 - i * 50 + (15 if i > 3 else 0) - (15 if i > 7 else 0), (42, 117, 192)[lvl], hue, 180 + i * 13 % 40)
    for n, x, y, h, w, t in (("rubber_duck", 330, 260, 1, 200, (0, 0)), ("briefcase", 410, 330, 4, 30, (0, 0)), ("boot", 180, 60, 0, 120, (0, 0)), ("magnet", -430, 70, 0, 20, (0, 0)), ("bag", -250, 170, 0, 70, (0, 0)), ("cactus", 480, 120, 2, 0, (0, 0))):
        item(n, x, y, 16 if n == "magnet" else 45 if n == "cactus" else 0, h, w, t)
    put("umbrella_open", 150, 130, 262, 30, "HueBlue", tilt=(14, 8))
    put("slime_puddle", -120, 20, .5, 0)
    put("suitcase_open", -560, 300, 86 + 25, 20, "HueRed")
    person("staff", -60, 60, 110, "HueYellow", "Skin2", 54, "hat_cap", ("vase", "HueYellow", 0))
    person("staff", 260, -80, -110, "HueRed", "Skin4", 54, "hat_traffic", ("rubber_duck", "HueYellow", 0))
    person("staff", -560, 200, 60, "HueBlue", "Skin0", 54, "hat_cap", None, True)
    person("pensioner", -300, -410, 90, "HuePurple", "Skin0", 55)
    person("magician", 0, -410, 90, "HueRed", "Skin4", 60, wave=True)
    person("child", 300, -400, 90, "HueYellow", "Skin1", 33, wave=True)
    put("raccoon", 330, 90, 0, 20)
    scene(size, eye, look, lens, samples, ((.7, .85, 1), (.03, .05, .14), (.004, .005, .012))[place], 1.1)
    bpy.context.scene.camera.data.clip_end = 30000
    light("SUN", (0, 0, 900), (3.5, .5, 4)[place], ((1, .9, .72), (.6, .72, 1), (1, .98, .94))[place], rot=(-52, 18, 0))
    for x, y in ((-400, 110), (0, 110), (400, 110), (-400, -560), (400, -560)):
        light("POINT", (x, y, 300), 9e5, (1, .84, .62), 14)
    light("AREA", (0, -125, 385), 2.4e6, (1, .95, .88), 900)
    shoot(view)


VIEWS = {
    "items": items_sheet, "people": people_sheet,
    "room": lambda: room("room", (690, -250, 235), (-190, 190, 95), 19),
    "counter": lambda: room("counter", (-120, 215, 165), (60, -500, 135), 20),
    "shelves": lambda: room("shelves", (-250, -120, 170), (640, 330, 110), 21),
    "concourse": lambda: room("concourse", (-40, -770, 185), (0, 0, 165), 17),
    "train": lambda: room("train", (690, -250, 235), (-190, 240, 125), 19, place=1),
    "moon": lambda: room("moon", (690, -250, 235), (-190, 240, 125), 19, place=2),
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for k in (VIEWS if WHAT == "all" else [WHAT]):
        VIEWS[k]()
