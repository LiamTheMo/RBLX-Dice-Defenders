"""Render a transparent portrait from the currently opened source model, without saving the blend."""
import bpy
from mathutils import Vector
import sys

output = sys.argv[sys.argv.index('--') + 1]
scene = bpy.context.scene
camera = bpy.data.objects.get('Portrait') or scene.camera or next((o for o in scene.objects if o.type == 'CAMERA'), None)
if camera is None:
    raise RuntimeError('No source portrait camera')
scene.camera = camera
rigs = [o for o in scene.objects if o.type == 'ARMATURE']
meshes = [o for o in scene.objects if o.type == 'MESH' and not o.name.startswith(('Sweep', 'Backdrop'))]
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
direction = Vector((0, -1, 0))
camera.location = center + direction * max(20, high - low)
camera.rotation_euler = (center - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = (high - low) * (1.0 if 'MillepedeDemon' in bpy.data.filepath else 0.65 if 'PorcelainMaw' in bpy.data.filepath else 0.48 if 'SilkCrawler' in bpy.data.filepath else 0.32)
# Aim at the center of the face rather than the center of the rig or accessories.
offsets = {'TongueFiend': (31, 14), 'PorcelainMaw': (29, 19), 'OrbWeaver': (24, 24), 'SilkRevenant': (14, 24), 'CrescentLord': (70, 90), 'DrumbeatFiend': (24, 29), 'MountainSerpent': (29, 44)}
key = next((name for name in offsets if name in bpy.data.filepath), None)
if key:
    dx, dy = offsets[key]
    camera.data.shift_x = dx / 512
    camera.data.shift_y = -dy / 512

for obj in scene.objects:
    if obj.name.startswith('Sweep'):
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

