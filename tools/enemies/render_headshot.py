"""Render a transparent portrait from the currently opened source model, without saving the blend."""
import bpy
from mathutils import Vector
import sys

output = sys.argv[sys.argv.index('--') + 1]
scene = bpy.context.scene
camera = bpy.data.objects.get('Portrait') or scene.camera
if camera is None:
    raise RuntimeError('No source portrait camera')
scene.camera = camera
rigs = [o for o in scene.objects if o.type == 'ARMATURE']
background_names = {'Sweep', 'Backdrop'}
meshes = [o for o in scene.objects if o.type == 'MESH' and o.name not in background_names]
if not meshes:
    raise RuntimeError('No character mesh')
points = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
low, high = min(p.z for p in points), max(p.z for p in points)
center = Vector(((min(p.x for p in points) + max(p.x for p in points)) / 2,
                 (min(p.y for p in points) + max(p.y for p in points)) / 2,
                 low + (high - low) * 0.78))
for rig in rigs:
    bone = rig.data.bones.get('Head')
    if bone:
        center = rig.matrix_world @ ((bone.head_local + bone.tail_local) / 2)
        break
direction = (camera.location - center).normalized()
camera.location = center + direction * max(20, high - low)
camera.rotation_euler = (center - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = (high - low) * (0.8 if 'Ant' in output and 'KingAnt' not in output else 0.48)
for obj in scene.objects:
    if obj.name in background_names:
        obj.hide_render = True
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.render.resolution_x = scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.filepath = output
bpy.ops.render.render(write_still=True)
