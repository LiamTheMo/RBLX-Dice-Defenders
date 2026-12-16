"""Headless independent hole check: blender -b --python tools/enemies/w1/verify_holes.py -- <ID> [res]
Original (owner source, normals fixed) vs the optimised <Name>_opt.blend in rest + every 3rd walk frame, from 26 cube directions plus 24 azimuths at
-50 / 0 / +50 degrees elevation (98 views). Prints one JSON line starting with VERIFY."""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import numpy as np, bpy, w1lib, cull_hidden as C
i = sys.argv[sys.argv.index("--") + 1]; res = int(sys.argv[sys.argv.index("--") + 2]) if len(sys.argv) > sys.argv.index("--") + 2 else 1536
d = next(x for x in os.listdir(w1lib.ROOT) if x.startswith(i)); opt = os.path.join(w1lib.ROOT, d, "optimized")
m = json.load(open(os.path.join(opt, "metrics.json")))
dirs = list(C.cube_dirs())
for el in (-50, 0, 50):
    for k in range(24):
        a = 2 * math.pi * k / 24; e = math.radians(el)
        dirs.append(np.array([math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)]))
def snap(fn, fix):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(opt, fn))
    mesh, rig = w1lib.clean_scene()
    if fix: w1lib.fix_flipped(mesh)
    C.triangulate(mesh)
    act = bpy.data.actions[m["action"]]
    a0, a1 = int(act.frame_range[0]), int(act.frame_range[1])
    return C.snapshot(mesh, rig, act, 0, ["rest"] + list(range(a0, a1 + 1, 3)))
A = snap(next(f for f in os.listdir(opt) if f.startswith("src_") and f.endswith(".blend")), True)
B = snap(m["name"] + "_opt.blend", False)
r = C.hole_metric(A, B, res=res, dirs=dirs)
r.update({"id": i, "name": m["name"], "orig_tris": len(A["T"]), "final_tris": len(B["T"]), "poses": len(A["P"]), "res": res})
print("VERIFY", json.dumps(r))
