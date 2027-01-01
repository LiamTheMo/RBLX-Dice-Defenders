"""The shades of the drop film of S03 as still pieces: the soldiers of the rows (standing, going down, on one knee) and the giant cut in three.

    blender -b Assets/Models/Enemies/_v2/RB20_ShadeSpear/RB20_ShadeSpear.blend -P tools/film/shades.py -- ShadeSpear     (ShadeGuard, ShadeGiant the same way)
      -> Assets/Models/Dice/_films/<name>.fbx + .json + .png

KnlSpearStand / Half / Knee and KnlGuard... = one soldier each, ...Glow = what burns on him. KnlGiantTop / Mid / Low = the giant in the moment of the two
cuts, ...Cut = the glowing faces between the pieces, KnlGiantTopEyes = the eyes of the upper piece, KnlGiantEyes = the same where they are while he stands at rest (for actor.on("Head"))."""
import json, math, os, re, sys

import bmesh
import bpy
from mathutils import Matrix, Vector as V

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ANIM = os.path.join(ROOT, "tools/enemies/anim")
HERE = ANIM
BOSS = sys.argv[sys.argv.index("--") + 1]
SKIN = {"ShadeSpear": 121598016228945, "ShadeGuard": 114146117134401, "ShadeGiant": 83632957714811}[BOSS]  # the texture the model already has in the game
exec(open(os.path.join(ROOT, "tools/enemies/w3/poser.py"), encoding="utf-8").read())
exec(open(os.path.join(ANIM, "kit.py"), encoding="utf-8").read())
exec(open(os.path.join(ANIM, BOSS + ".py"), encoding="utf-8").read())
OUT = os.path.join(ROOT, "Assets/Models/Dice/_films")
rig = bpy.data.objects[RIG]
rig.data.pose_position = "POSE"
if rig.animation_data:
    rig.animation_data.action = None
PO = Poser(rig, LIMBS, LOOSE, FOLLOW, HIPS, globals().get("AIMS"))
MESHES = [o for o in bpy.data.objects if o.type == "MESH" and (o.parent == rig or any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers))]
GLOW = next(o for o in MESHES if "Glow" in o.name)
BODY = next(o for o in MESHES if o is not GLOW)
info, objs = {}, []


def posed(pose, src):
    for n, (loc, q) in PO.solve(pose)[0].items():
        pb = rig.pose.bones[n]
        pb.rotation_mode = "QUATERNION"
        pb.location, pb.rotation_quaternion = loc, q
    bpy.context.view_layer.update()
    ev = src.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    bm.transform(src.matrix_world)
    return bm


def owner(src, v):  # the bone that moves this vertex most
    g = max(src.data.vertices[v].groups, key=lambda g: g.weight)
    return src.vertex_groups[g.group].name


def put(name, bm, image):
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
    info[name] = {"tris": len(me.polygons), "size": [round(hi[0] - lo[0], 4), round(hi[2] - lo[2], 4), round(hi[1] - lo[1], 4)], "centre": [round(-mid[0], 3), round(mid[2], 3), round(mid[1], 3)], "image": image}
    objs.append(o)


if BOSS != "ShadeGiant":
    short, clip = "Knl" + BOSS[5:], CLIPS()["FilmKneels"]
    for tag, t in (("Stand", 0), ("Half", 1.3), ("Knee", 3.0)):
        p = PO.at(clip.keys, t)
        put(short + tag, posed(p, BODY), SKIN)
        put(short + tag + "Glow", posed(p, GLOW), 0)
else:
    # its blow has gone into the ground in front of it, where he no longer stands
    p = add(body(0.3, 0.1, lean=2, chest=-10, head=-16, twist=10), ft("L", 0.6, 0.9, 0, 12), ft("R", 0.5, -1.1, 0, 14), armed("R", 3.6, -3.0, 5.2, (0.35, -0.7, -0.62), (1, 0.4, 0.1)),
            hand("L", 4.6, 1.2, 5.6, (1, 0.6, 0.0)), {"Fingers_L": (0, -40, 0)})
    whole = posed(p, BODY)
    whole.verts.ensure_lookup_table()
    who = [owner(BODY, v.index) for v in BODY.data.vertices]
    arm = re.compile("Arm|Hand|Finger|Thumb|Mace|Forearm|Upper")
    limbs = whole.copy()
    limbs.verts.ensure_lookup_table()
    is_arm = lambda f: all(arm.search(who[v.index]) for v in f.verts)
    bmesh.ops.delete(limbs, geom=[f for f in limbs.faces if not is_arm(f)], context="FACES")
    torso = whole
    bmesh.ops.delete(torso, geom=[f for f in torso.faces if is_arm(f)], context="FACES")
    s = math.tan(math.radians(13))
    NO = V((0.57 * s, 0.82 * s, 1)).normalized()  # the film shows it from behind, turned by 125 degrees: there the cuts climb to the right
    levels = [V((0, 0, 5.55)), V((0, 0, 6.75))]
    for tag, below, over in (("Low", None, levels[0]), ("Mid", levels[0], levels[1]), ("Top", levels[1], None)):
        b, caps = torso.copy(), bmesh.new()
        lay = caps.loops.layers.uv.new("UVMap")
        for co, up_ in ((below, True), (over, False)):
            if co is None:
                continue
            r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-5, plane_co=co, plane_no=NO, clear_inner=up_, clear_outer=not up_)
            edges = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            f = bmesh.ops.holes_fill(b, edges=edges, sides=0)["faces"]
            out = NO * (-0.02 if up_ else 0.02)
            for face in f:
                caps.faces.new([caps.verts.new(v.co + out) for v in (face.verts if face.normal.dot(out) > 0 else reversed(face.verts))])
        if tag == "Top":
            me = bpy.data.meshes.new("t")
            limbs.to_mesh(me)
            b.from_mesh(me)
        put("KnlGiant" + tag, b, SKIN)
        put(f"KnlGiant{tag}Cut", caps, 0)
    hers = [owner(GLOW, v.index) for v in GLOW.data.vertices]
    rest = bmesh.new()
    rest.from_mesh(GLOW.data)
    rest.transform(GLOW.matrix_world)
    for name, eyes in (("KnlGiantTopEyes", posed(p, GLOW)), ("KnlGiantEyes", rest)):
        eyes.verts.ensure_lookup_table()
        bmesh.ops.delete(eyes, geom=[f for f in eyes.faces if not all(hers[v.index] == "Head" for v in f.verts)], context="FACES")
        put(name, eyes, 0)

os.makedirs(OUT, exist_ok=True)
json.dump(info, open(os.path.join(OUT, BOSS + ".json"), "w"), indent=1)
for o in bpy.data.objects:
    o.select_set(o in objs)
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, BOSS + ".fbx"), use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                         object_types={"MESH"}, mesh_smooth_type="FACE", bake_anim=False, path_mode="AUTO")
# a picture
sc = bpy.context.scene
glow = bpy.data.materials.new("G")
glow.diffuse_color = (0.6, 0.2, 1, 1)
for o in bpy.data.objects:
    if o not in objs and o.type == "MESH":
        o.hide_render = True
for i, o in enumerate(objs):
    lit = info[o.name]["image"] == 0
    o.data.materials.clear()
    o.data.materials.append(glow if lit else BODY.data.materials[0])
    if BOSS == "ShadeGiant":
        o.location = {"Low": (0, 0, 0), "Mid": (0.7, 0, 0.6), "Top": (-0.4, 0, 1.3), "Eye": (0, 0, 0)}[o.name[8:11]] if o.name != "KnlGiantEyes" else (12, 0, 0)
        o.rotation_euler = (0, 0, math.radians(125))
    else:
        o.location = ((i // 2) * 9, 0, 0)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type, cam.data.ortho_scale = "ORTHO", 30
aim = V((6 if BOSS == "ShadeGiant" else 9, 0, 6))
cam.location = aim + V((0, -60, 10))
cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
sc.render.resolution_x, sc.render.resolution_y = 1200, 640
sc.render.film_transparent = False
sc.render.filepath = os.path.join(OUT, BOSS + ".png")
bpy.ops.render.render(write_still=True)
print("SHADES", {k: v["tris"] for k, v in info.items()})
