"""Prepare the hand-modelled new roster without saving over original blend files.
Run with Blender in background: blender -b --factory-startup --python this_file.py.
"""
import bpy
import bmesh
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import w1lib

ROOT = Path(w1lib.ROOT)
ROSTER = {
    "W1N1_Ant": "Ant", "W1N2_Orc": "Orc", "W1N3_Knight": "Knight",
    "W1F1_ScoutAnt": "ScoutAnt", "W1F2_Goblin": "Goblin", "W1F3_Mage": "Mage",
    "W1E1_QueenAnt": "QueenAnt", "W1E2_HighOrc": "HighOrc", "W1E3_HeavyKnight": "HeavyKnight",
    "W4B1_FlowerCurse": "FlowerCurse",
}


def material_part(source, slot):
    part = source.copy()
    part.data = source.data.copy()
    bpy.context.collection.objects.link(part)
    bm = bmesh.new()
    bm.from_mesh(part.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != slot], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(part.data)
    bm.free()
    return part


def prepare(folder, name):
    directory = ROOT / folder
    out = directory / "optimized"
    out.mkdir(exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(directory / (folder + ".blend")))
    rig, = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    body, = [o for o in bpy.context.scene.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
    action = rig.animation_data.action
    baked = w1lib.bake_action(rig, action)
    duplicate = all(max(abs(a-b) for a,b in zip(v[:7],v[-7:])) < 1e-3 for v in baked["bones"].values())
    frames = baked["frames"] - int(duplicate)
    joints = {}
    for bone, values in baked["bones"].items():
        converted = []
        for i in range(frames):
            x,y,z,qx,qy,qz,qw = values[7*i:7*i+7]
            length = math.sqrt(qx*qx+qy*qy+qz*qz+qw*qw)
            converted.extend([-x,y,-z,-qx/length,qy/length,-qz/length,qw/length])
        if any(abs(converted[i]) > 5e-4 for i in range(len(converted)) if i%7 != 6) or any(abs(abs(converted[i])-1)>1e-5 for i in range(6,len(converted),7)):
            joints[bone] = converted
    assert joints and frames > 1
    (out / (name + "_walk.json")).write_text(json.dumps({"frames":frames,"fps":baked["fps"],"joints":joints}))
    parts = {"Body": body}
    if name == "ScoutAnt":
        wing_slot = next(i for i,m in enumerate(body.data.materials) if m.name == "Glasswing")
        parts = {"Body": material_part(body, 1-wing_slot), "Wings": material_part(body, wing_slot)}
    info = {"name":name,"variant":folder[:4],"frames":frames,"fps":baked["fps"],"cycle":(baked["frames"]-1)/baked["fps"],"bones":len(rig.data.bones),"parts":{}}
    for key, mesh in parts.items():
        w1lib.fix_flipped(mesh)
        w1lib.limit_weights(mesh)
        assert all(any(g.weight>0.001 for g in v.groups) for v in mesh.data.vertices), name
        tris = w1lib.tri_count(mesh)
        assert 0 < tris <= 20000
        path = out / ("Enemy_" + name + ("_Wings" if key == "Wings" else "") + ".fbx")
        w1lib.export_fbx(str(path), mesh, rig)
        info["parts"][key] = {"tris":tris,"file":str(path),"height":max(v.co.z for v in mesh.data.vertices)-min(v.co.z for v in mesh.data.vertices)}
    (out / "metrics.json").write_text(json.dumps(info,indent=2))
    print("PREPARED " + json.dumps(info),flush=True)


if __name__ == "__main__":
    for folder, name in ROSTER.items():
        prepare(folder, name)
