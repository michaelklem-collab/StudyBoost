"""Animation tools for the trailer: things, people who move the way LPFigure.cpp moves them, and a camera.

Positions are in the game's own centimetres and axes, so shots use the real room layout.
"""
import math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../blender"))
_args, sys.argv = sys.argv, ["preview", os.environ["LP_DATA"], "."]
import preview as P
sys.argv = _args
import bpy
from mathutils import Euler, Matrix, Vector

FPS, SUB = 24, 4
HALF = {i["id"]: (i["half"][0] if i["shape"] == 1 else i["half"][2]) for i in P.DATA["items"]}
HALF.update(parcel=18, bits_box=14, bag_small=10)
rad = math.radians


def clamp(x, a=0., b=1.): return max(a, min(b, x))
def lerp(a, b, k): return a + (b - a) * k
def smooth(x): x = clamp(x); return x * x * (3 - 2 * x)
def ramp(t, a, b): return smooth((t - a) / (b - a))
def out(x): return 1 - (1 - clamp(x)) ** 3
def mixv(a, b, k): return tuple(lerp(p, q, k) for p, q in zip(a, b))
def spring(t, freq=3, damp=5): return 0 if t < 0 else 1 - math.exp(-damp * t) * math.cos(2 * math.pi * freq * t)
def xform(loc, tx=0, ty=0, tz=0, s=(1, 1, 1)):
    s = s if isinstance(s, tuple) else (s,) * 3
    return Matrix.Translation(loc) @ Euler((rad(tx), rad(ty), rad(tz)), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1))


class Thing:
    """One model. at() uses game axes; tilt is (roll, pitch) in degrees."""
    def __init__(self, stage, mesh, hue="HueRed", skin="Skin0", x=0, y=0, z=0, yaw=0, tilt=(0, 0), scale=1):
        self.ob = P.put(mesh, 0, 0, 0, 0, hue, skin)
        self.track, self.shown = [], True
        stage.things.append(self)
        self.at(x, y, z, yaw, tilt, scale)

    def at(self, x, y, z, yaw=0, tilt=(0, 0), scale=1):
        self.m = xform((x, -y, z), tilt[0], tilt[1], -yaw, scale)
        return self


class Person:
    """LPFigure::TickComponent, in Python. Change the public fields from a shot's update()."""
    def __init__(self, stage, who, hue, skin, hat=None, x=0, y=0, z=0, yaw=0, seed=0):
        self.who, self.staff, self.tall, self.k = who, who == "staff", P.TALL[who], 1.4 if who == "staff" else 1.55
        self.x, self.y, self.z, self.yaw, self.roll, self.pitch = x, y, z, yaw, 0, 0
        self.pace = self.talking = self.look = self.turn = self.dizzy = 0.
        self.air = self.cross = self.joy = self.wave = False
        self.eyes = self.mouth = None          # set to override
        self.reach = [None, None]              # hand targets in the figure's own space
        self.hold, self.hold_at = None, (42, 0, 54, 0, 0, 0)  # thing; forward, side, up, roll, pitch, yaw
        self.clock, self.stride, self.squash, self.lean, self.was_air, self.dz = 3.1 * seed, seed * 1.7, 0, 0, False, 0
        self.blink = 1.2 + (seed * .77) % 2.5
        mk = lambda mesh: Thing(stage, mesh, hue, skin)
        self.body, self.head = mk("staff_body" if self.staff else "body_" + who), mk("staff_head" if self.staff else "head_" + who)
        self.eye, self.lip = mk("eyes"), mk("mouth")
        self.hands, self.feet = [mk("hand"), mk("hand")], [] if who == "ghost" else [mk("foot"), mk("foot")]
        self.hat, self.hat_z = (mk(hat), P.HATS[hat]) if hat else (None, 0)
        self.prop = mk("propeller") if hat == "hat_propeller" else None
        self.stars = mk("stars")
        self.face = {"staff": 19, "child": 18, "executive": 12.5, "pensioner": 16.6}.get(who, 15)
        self.hp = [Vector((6, 30, 36)), Vector((6, -30, 36))]
        self.hr = [0., 0.]
        stage.people.append(self)
        for _ in range(60):
            self.step(1 / 60)

    def parts(self):
        return [self.body, self.head, self.eye, self.lip, *self.hands, *self.feet] + [p for p in (self.hat, self.prop) if p]

    def root(self): return xform((self.x, -self.y, self.z), self.roll, self.pitch, -self.yaw, self.k)

    def step(self, dt):
        s, L, T = math.sin, 14, self.tall
        self.clock += dt
        c = self.clock
        effort = clamp(self.pace / 420, 0, 1.3)
        self.stride += dt * (3 + self.pace * .032)
        swing = s(self.stride) * effort
        if self.was_air and not self.air:
            self.squash = 1
        self.was_air = self.air
        self.squash = max(0, self.squash - dt * 4)
        self.dz += (self.dizzy - self.dz) * min(1, dt * 9)
        dz = self.dz
        hop = abs(s(c * 9)) * 16 if self.joy else 0
        bob = abs(s(self.stride)) * 5 * effort + hop
        flat = self.squash * .22 * s(self.squash * math.pi) + (-.08 if self.air else 0) + s(c * 2.1) * .012
        self.lean += (9 * effort - self.lean) * min(1, dt * 7)
        stomp = s(c * 24) * 2.2 if self.cross else 0
        R = self.root()
        body = xform((0, 0, L + bob - dz * 6), swing * 4, self.lean + dz * -74, stomp)
        self.body.m = R @ body @ Matrix.Diagonal((1 + flat * .5, 1 + flat * .5, 1 - flat, 1))
        neck = body @ Vector((0, 0, T * (1 - flat)))
        nod = s(c * 13) * 5 if self.talking else 0
        H = R @ xform(neck, s(self.stride + .6) * 5 * effort + dz * 20 * s(c * 6), clamp(self.look, -40, 40) * .8 + nod - dz * 60, stomp * 2 - self.turn)
        self.head.m = H
        self.blink -= dt
        if self.blink < -.12:
            self.blink = 1.5 + (c * 7.3) % 2.6
        ez = self.eyes if self.eyes is not None else .08 if self.blink < 0 else .55 if self.cross else 1.25 if self.air or self.dizzy else 1
        if self.eyes is not None and self.blink < 0:
            ez = .08
        mz = self.mouth if self.mouth is not None else .5 + .6 * abs(s(c * 17)) if self.talking else 1.3 if self.air or self.dizzy else .9 if self.joy else .35
        self.eye.m = H @ xform((self.face, 0, 21), s=(1, 1, ez))
        self.lip.m = H @ xform((self.face + 1, 0, 7), s=(1, 1.3 if self.cross else 1.5 if self.joy else 1, mz))
        if self.hat:
            self.hat.m = H @ Matrix.Translation((0, 0, self.hat_z))
        if self.prop:
            self.prop.m = H @ xform((0, 0, self.hat_z + 25), tz=c * (120 + self.pace * 3 + (900 if self.air else 0)))
        if self.hold:
            f, side, up, r, p, w = self.hold_at
            here = xform((f, -side, up + bob * .8), r, p, -w)
            self.hold.m = R @ here @ Matrix.Scale(1 / self.k, 4)
        for i in (0, 1):
            g = 1 if i == 0 else -1  # left is +y in Blender
            goal, turn = Vector((6 - g * swing * 20, g * 30, L + 22 + bob + abs(swing) * 6)), 0
            if self.reach[i]:
                goal = Vector((self.reach[i][0], -self.reach[i][1], self.reach[i][2]))
                turn = self.reach[i][3] if len(self.reach[i]) > 3 else 0
            elif self.hold:
                f, side, up, r, p, w = self.hold_at
                goal = Vector((f - 11, -side + g * 17, up - 5 + bob * .8))
            elif self.air or dz > .3:
                goal, turn = Vector((4, g * 40, L + T + 12 + s(c * 26 + i * math.pi) * 9)), -80
            elif self.joy or (self.wave and i == 1):
                goal, turn = Vector((12, g * 36, L + T + 24 + (s(c * 14) * 4 if self.wave else 0))), -80
            elif self.cross:
                goal = Vector((16, g * 24, L + 30 + s(c * 18 + i * math.pi) * 8))
            elif self.talking:
                goal += Vector((12, 0, 8 + s(c * 8 + i) * 7))
            fast = 30 if self.reach[i] or self.hold else 14
            self.hp[i] += (goal - self.hp[i]) * min(1, dt * fast)
            self.hr[i] += (turn - self.hr[i]) * min(1, dt * 12)
            wag = s(c * 14) * 28 if self.wave and i == 1 else 0
            self.hands[i].m = R @ xform(self.hp[i], wag, self.hr[i], 0)
        for i, foot in enumerate(self.feet):
            ph, kick = self.stride + i * math.pi, .5 if self.air else effort
            foot.m = R @ xform((2 + s(ph) * 17 * kick, 11 if i == 0 else -11, 6 + max(0, math.cos(ph)) * 11 * kick + hop + dz * 14), 0, -math.cos(ph) * 24 * kick - dz * 50, 0)
        self.stars.shown = self.dizzy > 0
        self.stars.m = R @ xform(neck + Vector((-dz * 30, 0, 46)), tz=c * 200)


class Stage:
    def __init__(self, sky=(1, .92, .8), ambient=.8, seen=(.30, .62, 1), size=(1600, 900)):
        P.clear()
        self.things, self.people, self.lights = [], [], []
        P.scene(size, (100, 0, 100), (0, 0, 0), 35)
        s = self.s = bpy.context.scene
        self.cam, c = s.camera, s.cycles
        c.use_fast_gi, c.fast_gi_method, c.ao_bounces_render, c.max_bounces = True, "REPLACE", 1, 3
        c.use_adaptive_sampling, c.denoising_quality, c.denoising_prefilter = False, "BALANCED", "FAST"
        s.render.use_persistent_data, s.render.use_motion_blur, s.render.motion_blur_shutter = True, True, .45
        s.render.fps = FPS
        s.world.light_settings.distance, s.world.light_settings.ao_factor = 260, 1
        # The room is lit by a warm sky; the camera sees a blue one.
        t = s.world.node_tree
        bg, w = t.nodes["Background"], t.nodes["World Output"]
        bg.inputs[0].default_value, bg.inputs[1].default_value = (*sky, 1), ambient
        see, ray, mix = t.nodes.new("ShaderNodeBackground"), t.nodes.new("ShaderNodeLightPath"), t.nodes.new("ShaderNodeMixShader")
        see.inputs[0].default_value = (*seen, 1)
        t.links.new(ray.outputs["Is Camera Ray"], mix.inputs[0])
        t.links.new(bg.outputs[0], mix.inputs[1]), t.links.new(see.outputs[0], mix.inputs[2]), t.links.new(mix.outputs[0], w.inputs[0])
        P.paint("Alarm").node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = .35
        self.bg, self.update, self.dials = bg, lambda t, dt: None, []
        self.view = dict(eye=(100, 0, 100), look=(0, 0, 0), lens=35, focus=None, blur=.35, roll=0)

    def thing(self, *a, **k): return Thing(self, *a, **k)
    def person(self, *a, **k): return Person(self, *a, **k)

    def item(self, name, x, y, z, hue="HueRed", yaw=0, tilt=(0, 0), scale=1):
        """Stands an object on a surface at height z."""
        return Thing(self, name, hue, x=x, y=y, z=z + HALF[name] * scale, yaw=yaw, tilt=tilt, scale=scale)

    def shard(self, hue, seed):
        """A broken bit."""
        r = random.Random(seed)
        me = bpy.data.meshes.new("shard")
        a, b, c = (r.uniform(4, 11) for _ in range(3))
        me.from_pydata([(-a, -b * .5, 0), (a, -b * .4, 1), (r.uniform(-3, 3), b, 0), (r.uniform(-2, 2), 0, c * .4)], [], [(0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)])
        ob = bpy.data.objects.new("shard", me)
        me.materials.append(P.paint(hue))
        bpy.context.scene.collection.objects.link(ob)
        t = Thing.__new__(Thing)
        t.ob, t.track, t.shown, t.m = ob, [], True, Matrix()
        self.things.append(t)
        return t

    def light(self, *a, **k):
        P.light(*a, **k)
        self.lights.append(bpy.context.scene.collection.objects[-1])
        return self.lights[-1]

    def dial(self, owner, field, value):
        """Animates one number, such as a light's power. value is a function of time."""
        self.dials.append((owner, field, value))

    def room(self, lamps=1., sun=1., skip=()):
        for name, x, y, z, yaw in P.DATA["pieces"]:
            if name not in skip and (name, x, y) not in skip:
                P.put(name, x, y, z, yaw, "HueRed")
        self.slats = [Thing(self, "belt_slat", x=-770 + i * 62.5, y=300, z=85.6) for i in range(17)]
        self.lever = Thing(self, "breaker_lever", x=-772, y=130, z=126, tilt=(0, -35))
        for tilt, k in ((-60, 1), (120, .72)):
            P.put("clock_hand", 0, 523, 345, -90, tilt=(tilt, 0), scale=(1, 1, k))
        self.light("SUN", (0, 0, 900), 3.6 * sun, (1, .88, .68), rot=(-52, 18, 0))
        self.lamps = [self.light("POINT", (x, y, 300), 9e5 * lamps, (1, .84, .62), 14) for x, y in ((-400, 110), (0, 110), (400, 110), (-400, -560), (400, -560))]
        self.fill = self.light("AREA", (0, -125, 385), 2.2e6 * lamps, (1, .93, .84), size=900)

    def belt(self, t, speed=110):
        for i, s in enumerate(self.slats):
            s.at(-770 + (i * 62.5 + t * speed) % 1062.5, 300, 85.6)

    def rows(self, skip=None):
        """Fills the shelves so the room looks busy."""
        r, names = random.Random(4), ["vase", "snow_globe", "clock", "teapot", "cactus", "boot", "toy_robot", "bowling_ball", "slime_jar", "rubber_duck", "magnet", "birdcage", "trumpet"]
        for sx, sy, yaw in ((745, 410, 180), (745, 170, 180), (745, -70, 180), (-745, -60, 0)):
            if sy == skip:
                continue
            for z in (44, 119, 194):
                for dy in (-72, -24, 24, 72):
                    if r.random() < .82:
                        n = r.choice(names if z < 190 else [n for n in names if HALF[n] < 21])
                        self.item(n, sx, sy + dy, z, r.choice(P.HUES), yaw + r.uniform(-30, 30))

    # -- running a shot
    def record(self, frames, start=0.):
        self.shots, dt = [], 1 / FPS / SUB
        moving = self.things
        for f in range(frames + 1):
            for sub in range(SUB if f else 1):
                t = start + (f - 1) / FPS + (sub + 1) * dt if f else start
                self.update(t, dt if f else 0)
                for p in self.people:
                    p.step(dt)
            for th in moving:
                th.track.append((th.m.copy(), th.shown))
            self.shots.append((dict(self.view), [v(t) for _, _, v in self.dials]))
        for th in moving:
            ob, first = th.ob, th.track[0]
            if all(k[1] == first[1] for k in th.track) and all((k[0].translation - first[0].translation).length < 1e-4 and k[0] == first[0] for k in th.track):
                ob.matrix_world, ob.hide_render = first[0], not first[1]
                continue
            ob.rotation_mode, last = "QUATERNION", None
            for f, (m, shown) in enumerate(th.track):
                loc, q, sc = m.decompose()
                if last and q.dot(last) < 0:
                    q.negate()
                last = q
                ob.location, ob.rotation_quaternion, ob.scale, ob.hide_render = loc, q, sc, not shown
                for path in ("location", "rotation_quaternion", "scale", "hide_render"):
                    ob.keyframe_insert(path, frame=f)
        c = self.cam
        c.rotation_mode, last = "QUATERNION", None
        for f, (v, values) in enumerate(self.shots):
            e, l = Vector((v["eye"][0], -v["eye"][1], v["eye"][2])), Vector((v["look"][0], -v["look"][1], v["look"][2]))
            q = (l - e).to_track_quat("-Z", "Y") @ Euler((0, 0, rad(v["roll"]))).to_quaternion()
            if last and q.dot(last) < 0:
                q.negate()
            last, c.location, c.rotation_quaternion, c.data.lens = q, e, q, v["lens"]
            c.data.dof.use_dof, c.data.dof.aperture_fstop = v["blur"] > 0, .1 / max(v["blur"], .01)
            aim = v["focus"] or v["look"]
            c.data.dof.focus_distance = (Vector((aim[0], -aim[1], aim[2])) - e).length
            for ob, path in ((c, "location"), (c, "rotation_quaternion"), (c.data, "lens"), (c.data.dof, "focus_distance")):
                ob.keyframe_insert(path, frame=f)
            for (owner, field, _), val in zip(self.dials, values):
                setattr(owner, field, val)
                owner.keyframe_insert(field, frame=f)

    def render(self, folder, frames, samples=4, scale=100):
        s = self.s
        s.cycles.samples, s.render.resolution_percentage = samples, scale
        s.render.image_settings.file_format, s.render.image_settings.color_mode = "PNG", "RGB"
        s.render.image_settings.compression = 15
        for f in frames:
            s.render.filepath = os.path.join(folder, f"{f:04}.png")
            if os.path.exists(s.render.filepath):
                continue
            s.frame_set(f)
            bpy.ops.render.render(write_still=True)
