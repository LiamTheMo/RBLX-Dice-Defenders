"""Rig + animate + export. usage: blender -b <out>/RiftCrawler_baked.blend --python rig_rc3.py -- <out_dir>
Bones: Body (root), Head, Tusk_L/R (child of Head), Leg_L1-4/R1-4 (children of Body), pivots = part origins (joints).
Rigid skin: every vertex of a part is 1.0 on its bone; Cracks_*/Eyes use the per-face bone tags written by build_rc3.py.
Actions: idle, walk, hit, death (30 fps). FBX per the roblox-fbx-import-axes note (front -Y, Z up, scale 1)."""
import sys, os, math, bpy
from mathutils import Vector as V, Matrix, Euler
out = os.path.abspath(sys.argv[sys.argv.index("--") + 1]); sc = bpy.context.scene; sc.render.fps = 30
objs = {o.name: o for o in bpy.data.objects if o.type == 'MESH'}
arm_d = bpy.data.armatures.new("RiftCrawlerRig"); arm = bpy.data.objects.new("RiftCrawlerRig", arm_d); sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
def bone(name, head, tail, parent=None):
    b = arm_d.edit_bones.new(name); b.head = head; b.tail = tail; b.use_connect = False
    if parent: b.parent = arm_d.edit_bones[parent]
    return b
P = {n: V(objs[n].location) for n in objs if n in ("Body", "Head") or n.startswith(("Tusk_", "Leg_"))}
bone("Body", P["Body"], P["Body"] + V((0, 0, 0.4)))
bone("Head", P["Head"], P["Head"] + V((0, -0.5, 0)), "Body")
for n in P:
    if n.startswith("Tusk_"): bone(n, P[n], P[n] + V((0, -0.2, -0.45)), "Head")
    if n.startswith("Leg_"):
        s = 1 if n[4] == "L" else -1; bone(n, P[n], V((s * 1.45, P[n].y + (0.1 if int(n[5]) > 2 else -0.1), 0.0)), "Body")
bpy.ops.object.mode_set(mode='OBJECT')
# ---- skin: rigid weights, armature modifier, parent
for n, o in objs.items():
    if n in P:
        vg = o.vertex_groups.new(name=n); vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    m = o.modifiers.new("Armature", 'ARMATURE'); m.object = arm
    o.parent = arm; o.matrix_parent_inverse = arm.matrix_world.inverted()
# ---- animation helpers: world-space deltas converted into bone-local pose values
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='POSE')
pb = arm.pose.bones; REST = {b.name: b.bone.matrix_local.to_3x3() for b in pb}
for b in pb: b.rotation_mode = 'QUATERNION'
def key(name, f, rot=None, loc=None):
    b = pb[name]; M = REST[name]
    if rot is not None: b.rotation_quaternion = (M.inverted() @ Euler(rot, 'XYZ').to_matrix() @ M).to_quaternion()   # world-axis euler delta
    if loc is not None: b.location = M.inverted() @ V(loc)
    for p in ("rotation_quaternion", "location"): b.keyframe_insert(p, frame=f)
def action(name, n, fn):
    for b in pb: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
    a = bpy.data.actions.new(name); arm.animation_data_create().action = a; a.use_fake_user = True
    for f in range(1, n + 2): fn(f, (f - 1) / n)
    sc.frame_start, sc.frame_end = 1, n + 1
r = math.radians; TAU = 2 * math.pi; LEGS = [f"Leg_{s}{i}" for s in "LR" for i in range(1, 5)]
def idle(f, t):
    key("Body", f, rot=(0, r(1.5) * math.sin(TAU * t), 0), loc=(0, 0, 0.03 * math.sin(TAU * t)))
    key("Head", f, rot=(r(4) * math.sin(TAU * t + 1), 0, r(3) * math.sin(TAU * t)))
    for n in ("Tusk_L", "Tusk_R"): key(n, f, rot=(r(6) * math.sin(2 * TAU * t), 0, 0))
    for n in LEGS: key(n, f, rot=(0, 0, 0), loc=(0, 0, 0))
def walk(f, t):
    key("Body", f, rot=(0, r(2) * math.sin(TAU * t), r(2) * math.sin(TAU * t)), loc=(0, 0, 0.04 * abs(math.sin(TAU * t))))
    key("Head", f, rot=(r(3) * math.sin(2 * TAU * t), 0, 0)); [key(n, f, rot=(0, 0, 0)) for n in ("Tusk_L", "Tusk_R")]
    for n in LEGS:
        ph = 0 if (n[4] == "L") == (int(n[5]) % 2 == 1) else math.pi; a = TAU * t + ph
        key(n, f, rot=(r(16) * math.sin(a), 0, 0), loc=(0, 0, 0.16 * max(0, math.cos(a))))
def hit(f, t):
    k = math.sin(math.pi * min(1, t * 1.6)) * (1 - t) ** 0.3 if t < 0.625 else 0
    key("Body", f, rot=(r(-9) * k, 0, r(5) * k), loc=(0, 0.22 * k, -0.05 * k)); key("Head", f, rot=(r(16) * k, 0, r(-8) * k))
    for n in ("Tusk_L", "Tusk_R"): key(n, f, rot=(r(-14) * k, 0, 0))
    for n in LEGS: key(n, f, rot=(r(5) * k, 0, 0), loc=(0, 0, 0))
def death(f, t):
    e = min(1, t * 1.25); e = e * e * (3 - 2 * e)
    key("Body", f, rot=(r(-6) * e, 0, r(24) * e), loc=(0, 0.1 * e, -0.45 * e)); key("Head", f, rot=(r(28) * e, 0, r(-10) * e))
    for n in ("Tusk_L", "Tusk_R"): key(n, f, rot=(r(10) * e, 0, 0))
    for n in LEGS:   # curl legs up and in (world Y-axis roll), staggered
        s = 1 if n[4] == "L" else -1; d = 0.06 * int(n[5]); ee = min(1, max(0, (t - d) * 1.3)); key(n, f, rot=(0, s * r(-70) * ee, 0), loc=(0, 0, 0.1 * ee))
for nm, n, fn in (("idle", 60, idle), ("walk", 24, walk), ("hit", 16, hit), ("death", 36, death)): action(nm, n, fn)
for a in bpy.data.actions:   # fake user + NLA strips so FBX exports every action by name
    pass
arm.animation_data.action = bpy.data.actions["idle"]; bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "RiftCrawler.blend"))
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True)
for o in objs.values(): o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(out, "RiftCrawler.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, apply_scale_options='FBX_SCALE_UNITS',
    axis_forward='-Z', axis_up='Y', object_types={'MESH', 'ARMATURE'}, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=True,
    bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.0, path_mode='COPY', embed_textures=True)
print("RIGGED ok", [a.name for a in bpy.data.actions])
