"""Small modelling kit. One Blender unit is one centimetre, +X is the front of everything, +Z is up."""
import math, os, struct
import bmesh, bpy
from mathutils import Matrix, Vector

FONT = os.path.join(os.path.dirname(__file__), "../../Content/Flight/Fonts/LilitaOne-Regular.ttf")


def xf(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    r = Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X")
    return Matrix.Translation(loc) @ r @ Matrix.Diagonal((*scale, 1))


class Model:
    """Shapes are added one at a time, each with a named material, and end up as one mesh."""

    def __init__(self, name, angle=38):
        self.name, self.bm, self.slots, self.angle, self.base = name, bmesh.new(), [], angle, Matrix.Identity(4)

    def _add(self, bm, mat, m):
        if mat not in self.slots:
            self.slots.append(mat)
        i = self.slots.index(mat)
        full = self.base @ m
        bm.transform(full)
        if full.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        for f in bm.faces:
            f.material_index = i
            f.smooth = True
        tmp = bpy.data.meshes.new("tmp")
        bm.to_mesh(tmp)
        bm.free()
        self.bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
        return self

    def box(self, size, loc=(0, 0, 0), mat="Cream", bevel=1.0, rot=(0, 0, 0), segs=2, taper=1.0):
        """size is full width in x, y, z. taper shrinks the top."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if v.co.z > 0:
                v.co.x *= taper
                v.co.y *= taper
        bevel = min(bevel, min(size) * .49)
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=segs, profile=.5, affect="EDGES", clamp_overlap=True)
        return self._add(bm, mat, xf(loc, rot))

    def cyl(self, r, h, loc=(0, 0, 0), mat="Cream", r2=None, bevel=.6, rot=(0, 0, 0), n=20, scale=(1, 1, 1)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h)
        if bevel:
            edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4]
            bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, h * .45, r * .45), segments=2, profile=.5, affect="EDGES", clamp_overlap=True)
        return self._add(bm, mat, xf(loc, rot, scale))

    def ball(self, r, loc=(0, 0, 0), mat="Cream", scale=(1, 1, 1), rot=(0, 0, 0), n=20):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=max(6, n * 2 // 3), radius=r)
        return self._add(bm, mat, xf(loc, rot, scale))

    def lathe(self, profile, loc=(0, 0, 0), mat="Cream", rot=(0, 0, 0), n=24, scale=(1, 1, 1)):
        """profile is (radius, height) from bottom to top. Ends are closed."""
        bm = bmesh.new()
        rings = [[bm.verts.new((max(r, .01) * math.cos(a), max(r, .01) * math.sin(a), z)) for a in (2 * math.pi * i / n for i in range(n))] for r, z in profile]
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(reversed(rings[0]))
        bm.faces.new(rings[-1])
        return self._add(bm, mat, xf(loc, rot, scale))

    def tube(self, points, r, mat="Cream", n=10, closed=False, loc=(0, 0, 0), rot=(0, 0, 0)):
        pts = [Vector(p) for p in points]
        bm = bmesh.new()
        rings, up = [], Vector((0, 0, 1))
        for i, p in enumerate(pts):
            a = pts[i - 1] if i or closed else p
            b = pts[(i + 1) % len(pts)] if i < len(pts) - 1 or closed else p
            d = (b - a).normalized()
            side = d.cross(up) if abs(d.dot(up)) < .95 else d.cross(Vector((1, 0, 0)))
            side.normalize()
            if rings and not closed and side.dot(last) < 0:
                side.negate()
            last = side
            top = side.cross(d)
            rr = r[i] if isinstance(r, (list, tuple)) else r
            rings.append([bm.verts.new(p + (side * math.cos(t) + top * math.sin(t)) * rr) for t in (2 * math.pi * k / n for k in range(n))])
        for i in range(len(rings) - (0 if closed else 1)):
            a, b = rings[i], rings[(i + 1) % len(rings)]
            for k in range(n):
                bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
        if not closed:
            bm.faces.new(rings[0])
            bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._add(bm, mat, xf(loc, rot))

    def ring(self, big, small, loc=(0, 0, 0), mat="Brass", rot=(0, 0, 0), n=24, m=8, scale=(1, 1)):
        return self.tube([(big * scale[0] * math.cos(2 * math.pi * i / n), big * scale[1] * math.sin(2 * math.pi * i / n), 0) for i in range(n)], small, mat, m, True, loc, rot)

    def slab(self, outline, depth, loc=(0, 0, 0), mat="Cream", rot=(0, 0, 0), bevel=0, holes=()):
        """A flat shape in the YZ plane given as (y, z) points, pushed out along X, centred on x = 0."""
        curve = bpy.data.curves.new("slab", "CURVE")
        curve.dimensions, curve.fill_mode, curve.extrude, curve.bevel_depth = "2D", "BOTH", depth / 2 - bevel, bevel
        for loop in (outline, *holes):
            sp = curve.splines.new("POLY")
            sp.points.add(len(loop) - 1)
            for p, (y, z) in zip(sp.points, loop):
                p.co = (y, z, 0, 1)
            sp.use_cyclic_u = True
        return self._curve(curve, mat, xf(loc, rot) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))))

    def flat(self, outline, depth, loc=(0, 0, 0), mat="Cream", rot=(0, 0, 0), bevel=0, holes=()):
        """A flat shape in the XY plane, pushed out along Z and centred on z = 0."""
        curve = bpy.data.curves.new("flat", "CURVE")
        curve.dimensions, curve.fill_mode, curve.extrude, curve.bevel_depth = "2D", "BOTH", depth / 2 - bevel, bevel
        for loop in (outline, *holes):
            sp = curve.splines.new("POLY")
            sp.points.add(len(loop) - 1)
            for p, (x, y) in zip(sp.points, loop):
                p.co = (x, y, 0, 1)
            sp.use_cyclic_u = True
        return self._curve(curve, mat, xf(loc, rot))

    def text(self, words, size, loc=(0, 0, 0), mat="Ink", depth=1.0, rot=(0, 0, 0)):
        """Upright lettering that reads correctly from +X."""
        curve = bpy.data.curves.new("text", "FONT")
        curve.body, curve.size, curve.extrude, curve.align_x, curve.align_y = words, size, depth / 2, "CENTER", "CENTER"
        curve.font = bpy.data.fonts.load(os.path.abspath(FONT), check_existing=True)
        curve.resolution_u = 3
        return self._curve(curve, mat, xf(loc, rot) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))))

    def _curve(self, curve, mat, m):
        ob = bpy.data.objects.new("tmp", curve)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.update()
        mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.001)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(mesh)
        bpy.data.curves.remove(curve)
        return self._add(bm, mat, m)

    def finish(self):
        """Returns a mesh with one material slot per name and hard edges where the surface turns sharply."""
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for s in self.slots:
            mesh.materials.append(bpy.data.materials.get(s) or bpy.data.materials.new(s))
        mesh.set_sharp_from_angle(angle=math.radians(self.angle))
        return mesh


def write_ffm(mesh, path):
    """See Source/FlightFromHell/Core/FFMesh.h. Mirrors Y, which is all it takes to go from Blender to Unreal."""
    mesh.calc_loop_triangles()
    seen, verts, index, slots = {}, [], [], []
    normals = mesh.corner_normals
    for t in mesh.loop_triangles:
        co = [mesh.vertices[v].co for v in t.vertices]
        if (co[1] - co[0]).cross(co[2] - co[0]).length < 1e-5:
            continue  # nothing to see
        for loop, c in zip(t.loops, co):
            n = normals[loop].vector
            key = (round(c.x, 3), round(-c.y, 3), round(c.z, 3), round(n.x, 3), round(-n.y, 3), round(n.z, 3))
            if key not in seen:
                seen[key] = len(verts)
                verts.append(key)
            index.append(seen[key])
        slots.append(t.material_index)
    with open(path, "wb") as f:
        f.write(b"FFM1" + struct.pack("<I", len(mesh.materials)))
        for m in mesh.materials:
            f.write(struct.pack("<B", len(m.name)) + m.name.encode())
        f.write(struct.pack("<II", len(verts), len(slots)))
        for v in verts:
            f.write(struct.pack("<6f", *v))
        f.write(struct.pack(f"<{len(index)}I", *index) + struct.pack(f"<{len(slots)}H", *slots))
    return len(slots)
