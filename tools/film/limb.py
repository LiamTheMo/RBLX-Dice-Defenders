"""One limb of a boss as a piece of a film set, in his own colours (his body texture), turned so that it reaches up; origin = where it leaves the body.
blender -b Assets/Models/Enemies/_v2/<folder>/<figure>.blend -P tools/film/limb.py -- <Name> <bone,bone,...> <out folder>   -> <Name>.fbx, <Name>.png
Prints the lowest and highest corner for MAP in tools/film/meshes.py. Used: ClyArm = UpperArm_R,Forearm_R,Hand_R,Fingers_R of RB12_Enkidu."""
import math, os, sys

import bpy
from mathutils import Matrix, Vector

name, bones, out = sys.argv[sys.argv.index("--") + 1:]
bones = set(bones.split(","))
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = max((o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups), key=lambda o: len(o.data.polygons))
mesh = body.data.copy()
o = bpy.data.objects.new(name, mesh)
bpy.context.scene.collection.objects.link(o)
groups = {g.index for g in body.vertex_groups if g.name in bones}
keep = {v.index for v in body.data.vertices if sum(g.weight for g in v.groups if g.group in groups) > 0.5}
import bmesh
bm = bmesh.new()
bm.from_mesh(mesh)
bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
root = rig.data.bones[next(b for b in ("UpperArm_R", "UpperArm_L") if b in bones)].head_local
tip = rig.data.bones[next(b for b in ("Hand_R", "Hand_L") if b in bones)].tail_local
turn = (Vector(tip) - Vector(root)).rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()
bm.transform(turn @ Matrix.Translation(-Vector(root)) @ body.matrix_world)
bm.to_mesh(mesh)
bm.free()
lo = [min(v.co[i] for v in mesh.vertices) for i in range(3)]
hi = [max(v.co[i] for v in mesh.vertices) for i in range(3)]
print("LIMB", name, len(mesh.polygons), "faces", tuple(round(x, 3) for x in lo), tuple(round(x, 3) for x in hi))
bpy.ops.object.select_all(action="DESELECT")
o.select_set(True)
bpy.context.view_layer.objects.active = o
bpy.ops.export_scene.fbx(filepath=os.path.join(out, name + ".fbx"), use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE", bake_anim=False, path_mode="AUTO")
for q in bpy.data.objects:
    q.hide_render = q.type == "MESH" and q is not o
c = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
bpy.context.scene.collection.objects.link(c)
bpy.context.scene.camera = c
c.data.type, c.data.ortho_scale = "ORTHO", 11
mid = Vector([(a + b) / 2 for a, b in zip(lo, hi)])
c.location = mid + Vector((-14, -26, 6))
c.rotation_euler = (mid - c.location).to_track_quat("-Z", "Y").to_euler()
r = bpy.context.scene.render
r.resolution_x = r.resolution_y = 500
r.filepath = os.path.join(out, name + ".png")
bpy.ops.render.render(write_still=True)
