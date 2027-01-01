"""Headless: blender -b --python tools/enemies/w1/compare_angles.py -- <outdir>
Renders every W1 model, original source vs the optimised result, from 8 angles (front, right, back, left, 3/4, top, bottom, low rear) at rest-walk
frame 1 and the mid-action frame; compare the PNG pairs with tools/enemies/w1/diff_angles.py."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, w1lib
out = sys.argv[sys.argv.index("--") + 1]
os.makedirs(out, exist_ok=True)
ANG = [(0, 10), (90, 10), (180, 10), (270, 10), (35, 18), (0, 80), (0, -60), (215, -25)]
for d in sorted(os.listdir(w1lib.ROOT)):
    opt = os.path.join(w1lib.ROOT, d, "optimized")
    if not (d.startswith("W1") and os.path.exists(os.path.join(opt, "metrics.json"))) or "B2" in d:
        continue
    m = json.load(open(os.path.join(opt, "metrics.json")))
    for tag, fn in (("src", next(f for f in os.listdir(opt) if f.startswith("src_") and f.endswith(".blend"))), ("opt", m["name"] + "_opt.blend")):
        bpy.ops.wm.open_mainfile(filepath=os.path.join(opt, fn))
        mesh, rig = w1lib.clean_scene()
        act = bpy.data.actions[m["action"]]
        rig.animation_data_create().action = act
        a0, a1 = int(act.frame_range[0]), int(act.frame_range[1])
        for fr in (a0, (a0 + a1) // 2):
            bpy.context.scene.frame_set(fr)
            for k, (yw, pt) in enumerate(ANG):
                w1lib.render_pair(mesh, rig, os.path.join(out, f"{d[:4]}_{tag}_f{'a' if fr == a0 else 'b'}_{k}.png"), yw, pt, 480)
print("DONE")
