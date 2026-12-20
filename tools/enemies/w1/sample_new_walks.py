"""Sample supplied walk actions in a temporary Blender scene; run from Blender's Python console."""
import bpy
from pathlib import Path

ROOT = Path(r'C:/Users/asus/Projects/Roblox/RBLX-Dice-Defenders')
SOURCES = [
    ('W1B1_KingAnt', 'KingAnt', 'W1B1_KingAnt_Walk', 'KingAntNew'),
    ('W1B2_MageOrc', 'MageOrc', 'W1B2_MageOrc_Walk', 'MageOrcNew'),
    ('W1B3_CrimsonKnight', 'KnightRig', 'W1B3_CrimsonKnight_Walk', 'CrimsonKnightNew'),
]

old_scene = bpy.context.window.scene
scene = bpy.data.scenes.new('TempBossWalkBake')
try:
    bpy.context.window.scene = scene
    for dirname, rig, action, out in SOURCES:
        path = ROOT / 'Assets/Models/Enemies/_v2' / dirname / (dirname + '.blend')
        with bpy.data.libraries.load(str(path)) as (source, target):
            target.objects = [rig]
            target.actions = [action]
        obj, act = target.objects[0], target.actions[0]
        scene.collection.objects.link(obj)
        obj.animation_data_create().action = act
        start, end = map(int, act.frame_range)
        values = {pb.name: [] for pb in obj.pose.bones}
        for frame in range(start, end + 1):
            scene.frame_set(frame)
            for pb in obj.pose.bones:
                t, q = pb.matrix_basis.to_translation(), pb.matrix_basis.to_quaternion()
                values[pb.name] += [-t.x, t.y, -t.z, -q.x, q.y, -q.z, q.w]
        def fmt(value):
            return ('%.4f' % value).rstrip('0').rstrip('.') or '0'
        lines = ['-- Sampled from supplied World 1 walk action.', 'return {', '\tStride = 3.001,',
                 f'\tFrames = {end - start + 1},', '\tJoints = {']
        for name, samples in sorted(values.items()):
            lines.append('\t\t' + name + ' = { ' + ', '.join(fmt(x) for x in samples) + ' },')
        lines += ['\t},', '}']
        (ROOT / 'src/client/Controllers/BossWalkData' / (out + '.luau')).write_text('\n'.join(lines) + '\n', encoding='utf8')
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.actions.remove(act)
finally:
    bpy.context.window.scene = old_scene
    bpy.data.scenes.remove(scene)
