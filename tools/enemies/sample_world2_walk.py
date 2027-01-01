"""Sample a saved World 2 Blender walk into a client bone-transform module."""
import bpy
from pathlib import Path
import sys

rig_name, action_name, output, stride = sys.argv[sys.argv.index('--') + 1:]
scene = bpy.context.scene
rig = bpy.data.objects[rig_name]
rig.animation_data_create().action = bpy.data.actions[action_name]
start, end = map(int, rig.animation_data.action.frame_range)
values = {b.name: [] for b in rig.pose.bones}
for frame in range(start, end + 1):
    scene.frame_set(frame)
    for bone in rig.pose.bones:
        t, q = bone.matrix_basis.to_translation(), bone.matrix_basis.to_quaternion()
        values[bone.name] += [-t.x, t.y, -t.z, -q.x, q.y, -q.z, q.w]
def num(value):
    return ('%.4f' % value).rstrip('0').rstrip('.') or '0'
lines = ['-- Sampled from the supplied Blender walk action.', 'return {', f'\tStride = {stride},',
         f'\tFrames = {end-start+1},', '\tJoints = {']
for name, samples in sorted(values.items()):
    lines.append('\t\t["' + name + '"] = { ' + ', '.join(num(x) for x in samples) + ' },')
lines += ['\t},', '}']
Path(output).write_text('\n'.join(lines) + '\n', encoding='utf8')
print('WALK', rig_name, start, end, len(values))
