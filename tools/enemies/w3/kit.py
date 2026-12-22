"""Shared builder for the World 3 enemies (Assets/Models/Enemies/_v2/References/W3_SpiralTown): faceted parts with flat colours and
rigid bone weights go into one mesh (Body) plus an optional second mesh (Glow, Neon in game) on one armature.

Blender axes: +Z up, front = -Y, the character's right = -X. Every part is a closed shell; `w` names its bone, or a list with one
{bone: weight} per ring for a bend. exec() this file from a model script (see highway_hag.py)."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector


def hexrgb(h):
    """sRGB hex -> linear RGBA."""
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1.0,)


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


class Mesh:
    def __init__(self):
        self.v, self.f, self.c, self.w = [], [], [], []

    def verts(self, pts, w):
        i0 = len(self.v)
        for k, p in enumerate(pts):
            self.v.append(V(p))
            x = w[k] if isinstance(w, list) else w
            self.w.append(x if isinstance(x, dict) else {x: 1.0})
        return list(range(i0, i0 + len(pts)))

    def face(self, idx, color):
        self.f.append(tuple(idx))
        self.c.append(color)

    def loft(self, rings, color, w, cap0=True, cap1=True, colors=None):
        """rings: lists of points, same length (a 1-point ring is a tip). w: bone, or one {bone: weight} / bone per ring.
        colors(ring_index, side_index) -> colour key overrides `color`."""
        ids = []
        for i, r in enumerate(rings):
            ids.append(self.verts(r, w[i] if isinstance(w, list) else w))
        for i in range(len(ids) - 1):
            a, b = ids[i], ids[i + 1]
            n = max(len(a), len(b))
            for k in range(n):
                col = colors(i, k) if colors else color
                k2 = (k + 1) % n
                if len(a) == 1:
                    self.face((a[0], b[k2], b[k]), col)
                elif len(b) == 1:
                    self.face((a[k], a[k2], b[0]), col)
                else:
                    self.face((a[k], a[k2], b[k2], b[k]), col)
        if cap0 and len(ids[0]) > 2:
            self.face(ids[0][::-1], color)
        if cap1 and len(ids[-1]) > 2:
            self.face(ids[-1], color)
        return ids

    def limb(self, path, sizes, color, w, up=(0, 1, 0), n=6, rot=0.0, **kw):
        """Tube through `path` (points) with per-point (half width along side, half depth along up) and an n-gon section."""
        path = [V(p) for p in path]
        rings = []
        for i, p in enumerate(path):
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            u = V(up[i]) if isinstance(up, list) else V(up)
            u = (u - t * u.dot(t)).normalized()
            s = t.cross(u)
            a, b = sizes[i]
            if a <= 0:
                rings.append([p])
                continue
            rings.append([p + s * (a * math.cos(rot + math.tau * k / n)) + u * (b * math.sin(rot + math.tau * k / n)) for k in range(n)])
        return self.loft(rings, color, w, **kw)

    def lock(self, base, mid, tip, width, thick, color, w, out=(0, 0, 1), seg=(0.0, 0.3, 0.62), prof=(0.45, 1.0, 0.8), shade=None):
        """A faceted hair spike: a curved diamond-section leaf with a ridge on the `out` side."""
        base, mid, tip, out = V(base), V(mid), V(tip), V(out)
        pt = lambda t: base * (1 - t) ** 2 + mid * (2 * t * (1 - t)) + tip * t * t
        rings = []
        for t, k in zip(seg, prof):
            p, d = pt(t), (pt(min(1, t + 0.05)) - pt(max(0, t - 0.05))).normalized()
            n = (out - d * out.dot(d)).normalized()
            s = d.cross(n)
            rings.append([p + n * thick * k, p + s * width * k, p - n * thick * 0.55 * k, p - s * width * k])
        rings.append([tip])
        under = shade or color
        return self.loft(rings, color, w, colors=lambda i, k: under if k in (1, 2) else color)

    def shell(self, top, hem, thick, color, inner, w_top, w_hem, closed=True):
        """Cloth: an open skirt between two point loops, given thickness toward `inner` side. thick(p) -> inward offset vector."""
        n = len(top)
        o0, o1 = self.verts(top, w_top), self.verts(hem, w_hem)
        i0 = self.verts([p + thick(p) for p in map(V, top)], w_top)
        i1 = self.verts([V(p) + thick(V(p)) for p in hem], w_hem)
        m = n if closed else n - 1
        for k in range(m):
            j = (k + 1) % n
            self.face((o0[k], o0[j], o1[j], o1[k]), color(k) if callable(color) else color)
            self.face((i0[k], i1[k], i1[j], i0[j]), inner)
            self.face((o1[k], o1[j], i1[j], i1[k]), inner)
            self.face((o0[k], i0[k], i0[j], o0[j]), inner)
        if not closed:
            for k, flip in ((0, False), (n - 1, True)):
                q = (o0[k], o1[k], i1[k], i0[k])
                self.face(q[::-1] if flip else q, inner)

    def drape(self, rows, off, color, inner, w, closed=True):
        """Cloth of several rows (point loops, waist to hem): color(row, side), thickness off(p) -> inward vector, w = weights per row."""
        n, m = len(rows[0]), len(rows[0]) - (0 if closed else 1)
        out = [self.verts(r, w[i]) for i, r in enumerate(rows)]
        ins = [self.verts([V(p) + off(V(p)) for p in rows[i]], w[i]) for i in (0, len(rows) - 1)]
        mid = [ins[0]] + [None] * (len(rows) - 2) + [ins[1]]
        for i in range(1, len(rows) - 1):
            mid[i] = self.verts([V(p) + off(V(p)) for p in rows[i]], w[i])
        for k in range(m):
            j = (k + 1) % n
            for i in range(len(rows) - 1):
                self.face((out[i][k], out[i][j], out[i + 1][j], out[i + 1][k]), color(i, k))
                self.face((mid[i][k], mid[i + 1][k], mid[i + 1][j], mid[i][j]), inner)
            self.face((out[-1][k], out[-1][j], mid[-1][j], mid[-1][k]), inner)
            self.face((out[0][k], mid[0][k], mid[0][j], out[0][j]), inner)
        if not closed:
            for k in (0, n - 1):
                for i in range(len(rows) - 1):
                    self.face((out[i][k], out[i + 1][k], mid[i + 1][k], mid[i][k]), inner)

    def stroke(self, pts, frame, half, h, color, w):
        """A raised line through 2D points on a plane; frame = (origin, u, v, normal); mitred corners, square ends."""
        o, u, v, n = map(V, frame)
        q = [V((x, y)) for x, y in pts]
        L, R = [], []
        for i, p in enumerate(q):
            a = (p - q[i - 1]).normalized() if i else (q[1] - p).normalized()
            b = (q[i + 1] - p).normalized() if i < len(q) - 1 else a
            s = V((-a.y - b.y, a.x + b.x))
            s = s.normalized() * (half / max(0.5, s.normalized().dot(V((-a.y, a.x)))))
            L.append(p + s)
            R.append(p - s)
        at = lambda p, z: o + u * p.x + v * p.y + n * z
        self.loft([[at(l, -h), at(r, -h), at(r, h), at(l, h)] for l, r in zip(L, R)], color, w)

    def octa(self, c, rx, ry, rz, color, w):
        c = V(c)
        p = self.verts([c + V((rx, 0, 0)), c + V((0, ry, 0)), c - V((rx, 0, 0)), c - V((0, ry, 0)), c + V((0, 0, rz)), c - V((0, 0, rz))], w)
        for k in range(4):
            j = (k + 1) % 4
            self.face((p[k], p[j], p[4]), color)
            self.face((p[j], p[k], p[5]), color)


def fresh(name):
    """A clean scene of its own."""
    old = bpy.data.scenes.get(name)
    sc = bpy.data.scenes.new(name + "_new")
    if bpy.context.window:
        bpy.context.window.scene = sc
    if old:
        for o in list(old.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.scenes.remove(old)
    sc.name = name
    for coll in (bpy.data.meshes, bpy.data.armatures, bpy.data.materials, bpy.data.actions):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)
    sc.render.fps = 30
    return sc


def armature(sc, name, bones):
    """bones: ordered {name: (parent, head, tail)}. The roll is left at Blender's default."""
    ad = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, ad)
    sc.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (parent, h, t) in bones.items():
        b = ad.edit_bones.new(n)
        b.head, b.tail = V(h), V(t)
        if parent:
            b.parent = ad.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return rig


def material(name, color, glow=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = color
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = 0.9
    b.inputs["Emission Color"].default_value = color
    b.inputs["Emission Strength"].default_value = glow
    return m


def to_object(sc, name, data, palette, rig, glow=0.0):
    me = bpy.data.meshes.new(name)
    me.from_pydata(data.v, [], data.f)
    keys = sorted(set(data.c))
    for k in keys:
        me.materials.append(material("M_" + k, hexrgb(palette[k]), glow))
    for p, c in zip(me.polygons, data.c):
        p.material_index = keys.index(c)
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    for i, w in enumerate(data.w):
        for b, x in w.items():
            (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], x, "REPLACE")
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me)
    bm.free()
    ob.parent = rig
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def topology(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    out = dict(tris=sum(len(f.verts) - 2 for f in bm.faces), nonmanifold=sum(not e.is_manifold for e in bm.edges),
               loose=sum(not v.link_faces for v in bm.verts), zero=sum(f.calc_area() < 1e-6 for f in bm.faces))
    bm.free()
    return out


def stage(sc, ground=True):
    """Preview light, camera world and floor like the reference sheets (lilac)."""
    w = bpy.data.worlds.get("W3Preview") or bpy.data.worlds.new("W3Preview")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = hexrgb("c9bbdc")
    bg.inputs[1].default_value = 0.75
    sc.world = w
    sc.view_settings.view_transform = "Standard"
    for n, rot, e in (("Key", (48, 0, 38), 2.1), ("Fill", (60, 0, -60), 0.5)):
        d = bpy.data.lights.new(n, "SUN")
        d.energy, d.angle = e, 0.3
        o = bpy.data.objects.new(n, d)
        o.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(o)
    if ground:
        me = bpy.data.meshes.new("Floor")
        s = 60
        me.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
        me.materials.append(material("M_Floor", hexrgb("b9abd0")))
        sc.collection.objects.link(bpy.data.objects.new("Floor", me))


def shoot(sc, path, eye, at, res=(900, 700), lens=60, samples=16):
    cam = sc.objects.get("Shot") or bpy.data.objects.new("Shot", bpy.data.cameras.new("Shot"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cam.data.lens = lens
    cam.location = V(eye)
    cam.rotation_euler = (V(at) - V(eye)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.eevee.taa_render_samples = samples
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True, scene=sc.name)


def bake(sc, ob, path, size=1024, ao=0.6, samples=48):
    """Unwrap `ob` and bake flat colour x ambient occlusion into one PNG, then swap its materials for that texture."""
    import numpy as np
    for o in sc.objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    ob.data.uv_layers.new(name="UVMap") if not ob.data.uv_layers else None
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.004, area_weight=0.2, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    out, hidden = {}, [o for o in sc.objects if o is not ob and o.type == "MESH" and not o.hide_render]
    for o in hidden:
        o.hide_render = True
    old = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False
    sc.render.bake.margin = 8
    world_ao = sc.world.light_settings
    world_ao.distance = 3.0
    for kind in ("EMIT", "AO"):
        img = bpy.data.images.new("bake_" + kind, size, size, float_buffer=True)
        img.colorspace_settings.name = "Non-Color"
        for slot in ob.material_slots:
            nt = slot.material.node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Emission Strength"].default_value = 1.0
            t = nt.nodes.get("BakeTarget") or nt.nodes.new("ShaderNodeTexImage")
            t.name, t.image = "BakeTarget", img
            nt.nodes.active = t
        bpy.ops.object.bake(type=kind, use_clear=True)
        px = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(px)
        out[kind] = px.reshape(size, size, 4)
        bpy.data.images.remove(img)
    sc.render.engine = old
    for o in hidden:
        o.hide_render = False
    col = np.clip(out["EMIT"][..., :3], 0, 1)
    srgb = np.where(col <= 0.0031308, col * 12.92, 1.055 * np.power(np.maximum(col, 1e-6), 1 / 2.4) - 0.055)
    shade = 1 - ao * (1 - np.clip(out["AO"][..., :1], 0, 1))
    final = np.dstack([np.clip(srgb * shade, 0, 1), np.ones((size, size), np.float32)]).astype(np.float32)
    img = bpy.data.images.new(ob.name + "_Color", size, size)
    img.pixels.foreach_set(final.ravel())
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
    img.pack()
    m = bpy.data.materials.new("M_" + ob.name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = 0.9
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    ob.data.materials.clear()
    ob.data.materials.append(m)
    ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
    return img


def export(sc, rig, ob, path):
    """One skinned mesh + armature at rest, no animation (Roblox plays the baked data)."""
    act, rig.data.pose_position = rig.animation_data and rig.animation_data.action, "REST"
    if act:
        rig.animation_data.action = None
    for o in sc.objects:
        o.select_set(o in (ob, rig))
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                             object_types={"MESH", "ARMATURE"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="AUTO")
    rig.data.pose_position = "POSE"


def walk_luau(sc, rig, action, path, cycle, speed):
    """BossWalkData module; the loop frame is not in the action. Stride = studs per cycle on the Solo layout (BossWalk.Factor 1.4994)."""
    rig.animation_data_create().action = bpy.data.actions[action]
    a, b = map(int, rig.animation_data.action.frame_range)
    vals = {x.name: [] for x in rig.pose.bones}
    for f in range(a, b + 1):
        sc.frame_set(f)
        for x in rig.pose.bones:
            t, q = x.matrix_basis.to_translation(), x.matrix_basis.to_quaternion()
            vals[x.name] += [-t.x, t.y, -t.z, -q.x, q.y, -q.z, q.w]
    num = lambda v: ("%.4f" % v).rstrip("0").rstrip(".").replace("-0", "0", 1) if abs(v) < 5e-5 else ("%.4f" % v).rstrip("0").rstrip(".")
    lines = [f"-- Sampled from {action} (tools/enemies/w3); do not edit.", "return {", f"\tStride = {round(speed * cycle / 1.4994, 4)},", f"\tFrames = {b - a + 1},", "\tJoints = {"]
    lines += [f"\t\t{k} = {{ " + ", ".join(map(num, v)) + " }," for k, v in sorted(vals.items())]
    open(path, "w", encoding="utf8", newline="\n").write("\n".join(lines + ["\t},", "}", ""]))
