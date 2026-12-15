"""Headless: blender -b --python tools/enemies/w1/run_cull.py -- <ID,ID|all> <rays> <frames> <targets: none|budget>
Hidden-face cull (tools/enemies/cull_hidden.py) then gentle decimation to the budget only if still above it, on the owner's source copy
(<ID>/optimized/src_*.blend); rewrites <Name>_opt.blend, Enemy_<Name>.fbx, <Name>_walk.json, before/after.png, metrics.json."""
import sys, os, json, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import w1lib
BUDGET = {"W1N1": 2500, "W1N2": 2500, "W1N3": 2500, "W1F1": 2500, "W1F2": 2500, "W1E1": 4000, "W1E2": 4000, "W1B1": 7000}
a = sys.argv[sys.argv.index("--") + 1:]
ids = [d for d in sorted(os.listdir(w1lib.ROOT)) if d.startswith("W1") and os.path.isdir(os.path.join(w1lib.ROOT, d, "optimized")) and "B2" not in d]
if a[0] != "all":
    ids = [d for d in ids if d[:4] in a[0].split(",")]
for d in ids:
    opt = os.path.join(w1lib.ROOT, d, "optimized")
    prev = json.load(open(os.path.join(opt, "metrics.json")))
    if not os.path.exists(os.path.join(opt, "metrics_prev.json")):
        shutil.copy(os.path.join(opt, "metrics.json"), os.path.join(opt, "metrics_prev.json"))
    src = next(f for f in os.listdir(opt) if f.startswith("src_") and f.endswith(".blend"))
    cfg = {"dir": d, "src": src, "name": prev["name"], "action": prev["action"],
           "target": BUDGET[d[:4]] if a[3] == "budget" else None, "cull": {"rays": int(a[1]), "frames": int(a[2])}}
    info = w1lib.process(cfg)
    print("RESULT", d, json.dumps({k: info.get(k) for k in ("tris_before", "cull", "tris_after", "flipped_after", "unweighted_verts")}))
