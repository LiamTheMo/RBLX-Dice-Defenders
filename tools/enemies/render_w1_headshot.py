"""Render a transparent portrait from the currently opened source model, without saving the blend."""
import bpy
from mathutils import Vector
import sys
from pathlib import Path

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
name = Path(output).name.removesuffix('_front.png')
if name == 'Knight':
    center.z += (high - low) * 0.06
scale = (high - low) * (0.8 if 'Ant' in name and name != 'KingAnt' else 0.4 if name == 'Knight' else 0.32)
# Center the face rather than the full silhouette: shields, wings and helmets can be asymmetric.
face_x = {'Orc': 0.06, 'Knight': 0.15, 'Goblin': 0.05, 'Mage': 0.05,
          'HighOrc': 0.03, 'HeavyKnight': -0.125, 'KingAnt': 0.05,
          'MageOrc': 0.05, 'CrimsonKnight': 0.07}
center.x += scale * face_x.get(name, 0)
camera.location = center + Vector((0, -max(20, high - low), 0))
camera.rotation_euler = (center - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = scale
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
