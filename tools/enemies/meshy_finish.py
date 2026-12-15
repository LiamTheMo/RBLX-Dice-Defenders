"""Meshy GLB -> decimate -> scale/origin -> bake soft AO layer over the Meshy colour (never replacing it) -> skin rig -> 4 actions -> FBX + anim JSON + stills.
usage: blender -b --python meshy_finish.py -- <glb> <out_dir> <name> <target_tris>
Rift Crawler layout (6 legs, 2 tusks, front = -Y). For another enemy edit BONES/WEIGHT_SEGS only."""
import sys, os, math, json, time, bpy, numpy as np
from mathutils import Vector as V, Euler
_a = sys.argv[sys.argv.index("--") + 1:]; glb, out, NAME, TARGET = _a[0], _a[1], _a[2], int(_a[3])
os.makedirs(out, exist_ok=True); t0 = time.time(); sc = bpy.context.scene; sc.render.fps = 30
for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.import_scene.gltf(filepath=glb)
ob = next(o for o in bpy.data.objects if o.type == 'MESH'); ob.name = NAME
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
mat0 = ob.data.materials[0]; base_img = next(n.image for n in mat0.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image.size[0] == 4096 and n.image.colorspace_settings.name == 'sRGB')
base_img.filepath_raw = os.path.join(out, NAME + "_meshy_base.png"); base_img.file_format = 'PNG'; base_img.save()   # untouched Meshy texture
# ---- 1 triangulate + minimal decimate to the budget
bpy.ops.object.mode_set(mode='OBJECT'); tri0 = len(ob.data.polygons)
m = ob.modifiers.new("Tri", 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier="Tri")
tri1 = len(ob.data.polygons)
if tri1 > TARGET:
    d = ob.modifiers.new("Dec", 'DECIMATE'); d.ratio = TARGET / tri1; bpy.ops.object.modifier_apply(modifier="Dec")
TRIS = len(ob.data.polygons)
# ---- 2 scale (length -> 3 studs) + origin at base centre, feet on z=0
bb = np.array([v.co[:] for v in ob.data.vertices]); S = 3.0 / (bb[:, 1].max() - bb[:, 1].min()); zmin = bb[:, 2].min()
for v in ob.data.vertices: v.co = ((v.co.x) * S, (v.co.y) * S, (v.co.z - zmin) * S)
def T(p): return V(((p[0]) * S, p[1] * S, (p[2] - zmin) * S))   # original-unit point -> final
# ---- 3 bake soft AO into a separate image, composite over the Meshy colour
bpy.ops.object.shade_smooth()
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 48; sc.cycles.use_denoising = False
w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = 1.2
R = 4096; ao = bpy.data.images.new("AO", R, R, alpha=False); ao.colorspace_settings.name = 'Non-Color'
nt = mat0.node_tree; tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = ao; nt.nodes.active = tn
sc.render.bake.margin = 16; sc.render.bake.margin_type = 'EXTEND'
bpy.ops.object.bake(type='AO'); t_ao = time.time() - t0
a = np.empty(R * R * 4, np.float32); ao.pixels.foreach_get(a); a = a.reshape(R, R, 4)[..., 0]
ao.filepath_raw = os.path.join(out, NAME + "_ao_layer.png"); ao.file_format = 'PNG'; ao.save()
b = np.empty(R * R * 4, np.float32); base_img.pixels.foreach_get(b); b = b.reshape(R, R, 4)
glow = np.clip((np.minimum(b[..., 2], b[..., 1]) - 0.55) / 0.2, 0, 1) * np.clip((0.6 - b[..., 0]) / 0.2, 0, 1)   # cyan crack/eye regions stay bright
shade = (0.68 * a + 0.32) ** 1.5; shade = glow + (1 - glow) * shade
fin = b.copy(); fin[..., :3] *= shade[..., None]
fi = bpy.data.images.new(NAME + "_baked", R, R, alpha=False); fi.pixels.foreach_set(fin.reshape(-1)); fi.filepath_raw = os.path.join(out, NAME + "_baked_color.png"); fi.file_format = 'PNG'; fi.save()
# ---- 4 final material: Meshy colour x AO layer (one image)
nt.nodes.remove(tn)
ob.data.materials.clear(); fm = bpy.data.materials.new(NAME + "_mat"); fm.use_nodes = True
pb = next(n for n in fm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); pb.inputs['Roughness'].default_value = 0.8
ti = fm.node_tree.nodes.new('ShaderNodeTexImage'); ti.image = fi; fm.node_tree.links.new(ti.outputs['Color'], pb.inputs['Base Color']); ob.data.materials.append(fm)
# ---- 5 rig: Body, Tusk_L/R, Leg_L1-3/R1-3 (1 = front); distance-weighted skin (max 4 influences)
BONES = {"Body": ((0, 0, 0.0), (0, 0.15, 0.0), None)}
WEIGHT_SEGS = {"Body": ((0, -0.28, 0.08), (0, 0.30, 0.08), 0.30)}
for s, sn in ((1, "L"), (-1, "R")):
    BONES[f"Tusk_{sn}"] = ((s * 0.07, -0.36, -0.05), (s * 0.08, -0.48, -0.27), "Body"); WEIGHT_SEGS[f"Tusk_{sn}"] = (BONES[f"Tusk_{sn}"][0], BONES[f"Tusk_{sn}"][1], 0.03)
    for i, (hy, fy, fx, fz) in enumerate(((-0.30, -0.37, 0.34, -0.32), (-0.05, -0.05, 0.43, -0.30), (0.25, 0.31, 0.34, -0.30)), 1):
        n = f"Leg_{sn}{i}"; BONES[n] = ((s * 0.2, hy, -0.02), (s * fx, fy, fz), "Body"); WEIGHT_SEGS[n] = (BONES[n][0], BONES[n][1], 0.06)
arm_d = bpy.data.armatures.new(NAME + "Rig"); arm = bpy.data.objects.new(NAME + "Rig", arm_d); sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for n, (h, t, p) in BONES.items():
    e = arm_d.edit_bones.new(n); e.head = T(h); e.tail = T(t)
    if p: e.parent = arm_d.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
P = np.array([v.co[:] for v in ob.data.vertices]); names = list(WEIGHT_SEGS); D = np.zeros((len(P), len(names)))
for j, n in enumerate(names):
    h, t, r = WEIGHT_SEGS[n]; A = np.array(T(h)[:]); B = np.array(T(t)[:]); AB = B - A
    u = np.clip(((P - A) @ AB) / (AB @ AB), 0, 1); D[:, j] = np.maximum(np.linalg.norm(P - (A + u[:, None] * AB), axis=1) - r * S, 0) + 0.02 * S
W = D ** -3.0; idx = np.argsort(-W, axis=1)[:, :4]; vgs = {n: ob.vertex_groups.new(name=n) for n in names}
for vi in range(len(P)):
    ws = W[vi, idx[vi]]; ws = ws / ws.sum()
    for k, wv in zip(idx[vi], ws):
        if wv > 0.01: vgs[names[k]].add([vi], float(wv), 'REPLACE')
mo = ob.modifiers.new("Armature", 'ARMATURE'); mo.object = arm; ob.parent = arm; ob.matrix_parent_inverse = arm.matrix_world.inverted()
# ---- 6 actions
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='POSE'); pbn = arm.pose.bones
REST = {b.name: b.bone.matrix_local.to_3x3() for b in pbn}
for b in pbn: b.rotation_mode = 'QUATERNION'
def key(name, f, rot=None, loc=None):
    b = pbn[name]; M = REST[name]
    if rot is not None: b.rotation_quaternion = (M.inverted() @ Euler(rot, 'XYZ').to_matrix() @ M).to_quaternion()
    if loc is not None: b.location = M.inverted() @ V(loc)
    for p in ("rotation_quaternion", "location"): b.keyframe_insert(p, frame=f)
def action(name, n, fn):
    for b in pbn: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
    a_ = bpy.data.actions.new(name); arm.animation_data_create().action = a_; a_.use_fake_user = True
    for f in range(1, n + 2): fn(f, (f - 1) / n)
r = math.radians; TAU = 2 * math.pi; LEGS = [f"Leg_{s}{i}" for s in "LR" for i in range(1, 4)]; TUSK = ("Tusk_L", "Tusk_R")
def idle(f, t):
    key("Body", f, rot=(0, r(1.5) * math.sin(TAU * t), 0), loc=(0, 0, 0.05 * math.sin(TAU * t)))
    for n in TUSK: key(n, f, rot=(r(6) * math.sin(2 * TAU * t), 0, 0))
    for n in LEGS: key(n, f, rot=(0, 0, 0), loc=(0, 0, 0))
def walk(f, t):
    key("Body", f, rot=(0, r(2) * math.sin(TAU * t), r(2) * math.sin(TAU * t)), loc=(0, 0, 0.06 * abs(math.sin(TAU * t))))
    for n in TUSK: key(n, f, rot=(r(3) * math.sin(2 * TAU * t), 0, 0))
    for n in LEGS:   # tripod gait
        ph = 0 if (n[4] == "L") == (int(n[5]) % 2 == 1) else math.pi; a_ = TAU * t + ph
        key(n, f, rot=(r(18) * math.sin(a_), 0, 0), loc=(0, 0, 0.25 * max(0, math.cos(a_))))
def hit(f, t):
    k = math.sin(math.pi * min(1, t * 1.6)) * (1 - t) ** 0.3 if t < 0.625 else 0
    key("Body", f, rot=(r(-9) * k, 0, r(5) * k), loc=(0, 0.3 * k, -0.08 * k))
    for n in TUSK: key(n, f, rot=(r(-14) * k, 0, 0))
    for n in LEGS: key(n, f, rot=(r(5) * k, 0, 0), loc=(0, 0, 0))
def death(f, t):
    e = min(1, t * 1.25); e = e * e * (3 - 2 * e)
    key("Body", f, rot=(r(-6) * e, 0, r(24) * e), loc=(0, 0.15 * e, -0.55 * e))
    for n in TUSK: key(n, f, rot=(r(10) * e, 0, 0))
    for n in LEGS:
        s = 1 if n[4] == "L" else -1; d = 0.06 * int(n[5]); ee = min(1, max(0, (t - d) * 1.3)); key(n, f, rot=(0, s * r(-70) * ee, 0), loc=(0, 0, 0.15 * ee))
ACT = (("idle", 60, idle), ("walk", 24, walk), ("hit", 16, hit), ("death", 36, death)); anim = {}
for nm, n, fn in ACT:
    action(nm, n, fn); act = arm.animation_data.action; fr = {}
    for f in range(1, n + 2):
        sc.frame_set(f); fr[f] = {b.name: [list(b.rotation_quaternion), list(b.location)] for b in pbn}
    anim[nm] = {"fps": 30, "frames": n + 1, "loop": nm in ("idle", "walk"), "bones": fr}
json.dump({"rest": {b.name: {"head": list(b.bone.head_local), "tail": list(b.bone.tail_local), "parent": b.parent.name if b.parent else None} for b in pbn}, "actions": anim},
          open(os.path.join(out, NAME + "_anim.json"), "w"))
arm.animation_data.action = bpy.data.actions["idle"]; bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, NAME + "_rigged.blend"))
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); ob.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(out, NAME + ".fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, apply_scale_options='FBX_SCALE_UNITS',
    axis_forward='-Z', axis_up='Y', object_types={'MESH', 'ARMATURE'}, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=True, bake_anim_use_all_actions=True,
    bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.0, path_mode='COPY', embed_textures=True)
# ---- 7 stills: Workbench textured, before (Meshy base) / after (baked), 8 turntable angles
sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'FLAT'; sc.display.shading.color_type = 'TEXTURE'; sc.display.shading.show_cavity = False
sc.render.resolution_x = sc.render.resolution_y = 640; sc.render.film_transparent = False
sc.world.use_nodes = False; sc.world.color = (0.2, 0.2, 0.22)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50
for o in (arm,): o.hide_render = True
arm.animation_data.action = bpy.data.actions["idle"]; sc.frame_set(1)
def shoot(tag, img, yaw, pitch=18):
    ti.image = img; ctr = V((0, 0, 0.9)); d = 6.0
    cam.location = ctr + V((d * math.sin(yaw) * math.cos(r(pitch)), -d * math.cos(yaw) * math.cos(r(pitch)), d * math.sin(r(pitch))))
    cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, f"{tag}.png"); bpy.ops.render.render(write_still=True)
for i in range(8): shoot(f"turn_{i * 45:03d}", fi, r(i * 45))
shoot("before_34", base_img, r(40)); shoot("after_34", fi, r(40)); shoot("before_front", base_img, 0, 10); shoot("after_front", fi, 0, 10)
json.dump({"tris_meshy": tri0, "tris_after_triangulate": tri1, "tris_final": TRIS, "scale": S, "seconds_total": round(time.time() - t0, 1), "seconds_ao_bake": round(t_ao, 1)}, open(os.path.join(out, "metrics.json"), "w"))
print("FINISHED", TRIS, round(time.time() - t0, 1))
