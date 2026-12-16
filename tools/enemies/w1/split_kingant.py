"""King Ant: export the body and the wings as two skinned FBX (same armature, same origin), so the wings can be a translucent MeshPart of their own
(EnemyAssets Parts.Wings). Run: blender -b Assets/Models/Enemies/_v2/W1B1_KingAnt/optimized/src_KingAnt.blend --python tools/enemies/w1/split_kingant.py"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import w1lib

OUT = os.path.join(os.path.dirname(bpy.data.filepath))
for o in list(bpy.data.objects):
    if o.type in ("LIGHT", "CAMERA") or o.name.startswith(("Backdrop", "Sweep", "Cyclorama")):
        bpy.data.objects.remove(o, do_unlink=True)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
parts = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
for name, out in (("KingAnt", "Enemy_KingAnt_Body.fbx"), ("KingAnt_Wings", "Enemy_KingAnt_Wings.fbx")):
    ob = parts[name]
    print("PART", name, "tris", w1lib.tri_count(ob), "flipped_fixed", w1lib.fix_flipped(ob))
    w1lib.limit_weights(ob)
    w1lib.export_fbx(os.path.join(OUT, out), ob, rig, 1.0)
    print("PART", name, "z", round(max(v.co.z for v in ob.data.vertices), 3), "x", round(max(abs(v.co.x) for v in ob.data.vertices), 3))
