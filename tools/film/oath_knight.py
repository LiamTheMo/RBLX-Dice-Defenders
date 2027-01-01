"""The knight of the drop film of S04 as loose pieces, in the pose he ends in (he kneels and holds out his sword), so that he can turn to petals from the feet up.

    blender -b Assets/Models/Enemies/_v2/W1B3_CrimsonKnight/W1B3_CrimsonKnight.blend -P tools/film/oath_knight.py      -> Assets/Models/Dice/_films/OATH.fbx + .json + .png

OatKnight1..8 = slices of him from the floor up (his own texture), OatPetalMan1..8 = the same slices as petals, OatBlade = the sword he holds,
OatStatue = him as a stone guard of the hall (palette texture), OatEyes = the slits of his visor, OatEdge = the edges of his blade (both where
they are while he stands at rest). Size: his model, 9 tall."""
import json, math, os, random, re, sys

import bmesh
import bpy
from mathutils import Matrix, Vector as V

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ANIM = os.path.join(ROOT, "tools/enemies/anim")
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dice_props.kit import Prop, ramp_uv, SUN, ROT, MOVE  # noqa: E402
from dice_props import OAT  # noqa: E402

SKIN = 109334849970550  # the texture his model already has in the game
SLICES = 8

for f in (os.path.join(ROOT, "tools/enemies/w3/poser.py"), os.path.join(ANIM, "kit.py"), os.path.join(ANIM, "CrimsonKnight.py")):
    exec(open(f, encoding="utf-8").read())
OUT = os.path.join(ROOT, "Assets/Models/Dice/_films")  # (his clip file has an OUT of its own)
rig = bpy.data.objects[RIG]
rig.data.pose_position = "POSE"
if rig.animation_data:
    rig.animation_data.action = None
PO = Poser(rig, LIMBS, LOOSE, FOLLOW, HIPS, globals().get("AIMS"))
KNIGHT = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig)
clips = CLIPS()
groups = {g.index: g.name for g in KNIGHT.vertex_groups}


def posed(clip, t):
    c = clips[clip]
    p = PO.sample(c.pose, round(c.seconds * 30), 30, False)[round(t * 30)]
    for n, (loc, q) in PO.solve(p)[0].items():
        pb = rig.pose.bones[n]
        pb.rotation_mode = "QUATERNION"
        pb.location, pb.rotation_quaternion = loc, q
    bpy.context.view_layer.update()
    ev = KNIGHT.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    bm.transform(KNIGHT.matrix_world)
    return bm


def owner(v):  # the bone that moves this vertex most
    g = max(KNIGHT.data.vertices[v].groups, key=lambda g: g.weight)
    return groups[g.group]


OWNER = [owner(v.index) for v in KNIGHT.data.vertices]
info, objs = {}, []


def put(name, bm, image=None):
    me = bpy.data.meshes.new(name)
    for layer in list(bm.loops.layers.color):
        bm.loops.layers.color.remove(layer)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    lo, hi = [min(v.co[i] for v in me.vertices) for i in range(3)], [max(v.co[i] for v in me.vertices) for i in range(3)]
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    info[name] = {"tris": len(me.polygons), "size": [round(hi[0] - lo[0], 4), round(hi[2] - lo[2], 4), round(hi[1] - lo[1], 4)], "centre": [round(-mid[0], 3), round(mid[2], 3), round(mid[1], 3)]}
    if image is not None:
        info[name]["image"] = image
    objs.append(o)


def from_prop(p):
    bm = bmesh.new()
    ly = bm.loops.layers.uv.new("UVMap")
    for f, uv in zip(p.f, p.uv):
        g = bm.faces.new([bm.verts.new(p.v[i]) for i in f])
        for l, u in zip(g.loops, uv):
            l[ly].uv = u
    return bm


def part(bm, keep):
    """The faces of bm whose vertices all belong to bones that `keep` accepts."""
    b = bm.copy()
    b.verts.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[f for f in b.faces if not all(keep(OWNER[v.index]) for v in f.verts)], context="FACES")
    return b


end = posed("FilmOffer", 4.0)
held, man = part(end, lambda n: n == "Sword"), part(end, lambda n: n != "Sword")
put("OatBlade", held, SKIN)
top = max(v.co.z for v in man.verts)
rng = random.Random(9)
for i in range(SLICES):
    z0, z1 = top * i / SLICES, top * (i + 1) / SLICES
    b = man.copy()
    for z, up in ((z0, True), (z1, False)):
        if (up and i) or (not up and i < SLICES - 1):
            geom = b.verts[:] + b.edges[:] + b.faces[:]
            bmesh.ops.bisect_plane(b, geom=geom, dist=1e-5, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=up, clear_outer=not up)
    area = [f.calc_area() for f in b.faces]
    p, faces = Prop(), rng.choices(list(b.faces), area, k=int(26 + sum(area) * 3.4))
    for f in faces:
        vs = f.verts[:]
        a, c = sorted((rng.random(), rng.random()))
        q = vs[0].co * a + vs[1].co * (c - a) + vs[2].co * (1 - c)
        OAT.petal(p, q + f.normal * 0.05, rng.uniform(0.3, 0.52), rng, ("crimson", "red", "wine"))
    put(f"OatPetalMan{i + 1}", from_prop(p))
    put(f"OatKnight{i + 1}", b, SKIN)

stone = posed("FilmRise", 1.5)
stone.normal_update()
ly = stone.loops.layers.uv.active
for f in stone.faces:
    u = 0.44 + 0.36 * f.normal.dot(SUN)
    for l in f.loops:
        l[ly].uv = ramp_uv("slate", u)
s = Prop()
s.box((0, 0, -0.7), (6.4, 6.4, 1.4), "slate", 0.34, chamfer=0.1)
s.box((0, 0, -2.6), (5.6, 5.6, 2.6), "slate", 0.28, chamfer=0.06)
s.box((0, 0, -4.3), (6.8, 6.8, 1), "slate", 0.36, chamfer=0.16)
s.box((0, -2.86, -2.6), (3.4, 0.3, 1.3), "brass", 0.4, chamfer=0.2)
foot = from_prop(s)
me = bpy.data.meshes.new("t")
foot.to_mesh(me)
me.uv_layers[0].name = stone.loops.layers.uv.active.name
stone.from_mesh(me)
stone.transform(Matrix.Translation((0, 0, 4.8)))
put("OatStatue", stone)

rest = bmesh.new()
rest.from_mesh(KNIGHT.data)
rest.transform(KNIGHT.matrix_world)
img = next(n for n in KNIGHT.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE").image
w, h, px = *img.size, img.pixels[:]
ly = rest.loops.layers.uv.active


def shade(f):
    c = sum((l[ly].uv for l in f.loops), V((0, 0))) / len(f.loops)
    i = (min(h - 1, int(c.y % 1 * h)) * w + min(w - 1, int(c.x % 1 * w))) * 4
    return px[i:i + 3]


rest.verts.ensure_lookup_table()
eyes = rest.copy()
eyes.verts.ensure_lookup_table()
ly = eyes.loops.layers.uv.active
bad = []
for f in eyes.faces:
    r, g, b = shade(f)
    if not (all(OWNER[v.index] == "Head" for v in f.verts) and g > 0.45 and r > 0.6 and f.normal.y < -0.2):
        bad.append(f)
bmesh.ops.delete(eyes, geom=bad, context="FACES")
print("EYES", len(eyes.faces), [[round(x, 2) for x in f.calc_center_median()] for f in eyes.faces][:12])
for v in eyes.verts:
    v.co.y -= 0.03
put("OatEyes", eyes)

blade = part(rest, lambda n: n == "Sword")
INTO = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))) @ rig.data.bones["Sword"].matrix_local.inverted()  # the blade along +Z
blade.transform(INTO)
ed = Prop()
zs = [v.co.z for v in blade.verts]
print("BLADE along", round(min(zs), 2), round(max(zs), 2), "wide", [round(f(v.co.x for v in blade.verts if 2 < v.co.z < 5), 2) for f in (min, max)], [round(f(v.co.y for v in blade.verts if 2 < v.co.z < 5), 2) for f in (min, max)])
rows = {}
for v in blade.verts:
    if v.co.z > 1.3:
        rows.setdefault(round(v.co.z / 0.35), []).append(v.co)
axis = 0 if max(v.co.x for v in blade.verts if v.co.z > 2) > max(v.co.y for v in blade.verts if v.co.z > 2) else 1
for sgn in (1, -1):
    line = [max(rows[k], key=lambda c: c[axis] * sgn) for k in sorted(rows)]
    line = [V((line[0].x, line[0].y, 1.5))] + line  # from the guard on the blade is one long face
    ed.tube([c + V((0.03 * sgn if axis == 0 else 0, 0.03 * sgn if axis else 0, 0)) for c in line], [0.035] * (len(line) - 1) + [0], lambda t, k: ramp_uv("red", 0.6), 4)
edge = from_prop(ed)
edge.transform(INTO.inverted())
put("OatEdge", edge)

os.makedirs(OUT, exist_ok=True)
json.dump(info, open(os.path.join(OUT, "OATH.json"), "w"), indent=1)
for o in bpy.data.objects:
    o.select_set(o in objs)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "OATH.fbx"), use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                         object_types={"MESH"}, mesh_smooth_type="FACE", bake_anim=False, path_mode="AUTO")
# a picture
sc = bpy.context.scene
pal, own = bpy.data.materials.new("Pal"), KNIGHT.data.materials[0]
pal.use_nodes = True
t = pal.node_tree.nodes.new("ShaderNodeTexImage")
t.image = bpy.data.images.load(os.path.join(ROOT, "Assets/Models/Dice/_props/palette.png"))
pal.node_tree.links.new(t.outputs[0], next(n for n in pal.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
for o in bpy.data.objects:
    if o not in objs and o.type == "MESH":
        o.hide_render = True
for o in objs:
    o.data.materials.append(own if "image" in info[o.name] else pal)
    n = re.sub(r"\d", "", o.name)
    k = int(o.name[-1]) if o.name[-1].isdigit() else 0
    o.location = {"OatKnight": (0, 0, k * 0.35), "OatPetalMan": (11, 0, k * 0.1), "OatBlade": (0, 0, 1.6), "OatStatue": (22, 0, -3), "OatEyes": (30, 0, 0), "OatEdge": (33, 0, 0)}[n]
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type, cam.data.ortho_scale = "ORTHO", 44
aim = V((14, 0, 4))
cam.location = aim + V((12, -60, 14))
cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
sc.render.resolution_x, sc.render.resolution_y = 1600, 640
sc.render.filepath = os.path.join(OUT, "OATH.png")
bpy.ops.render.render(write_still=True)
print("OATH", {k: v["tris"] for k, v in info.items()})
