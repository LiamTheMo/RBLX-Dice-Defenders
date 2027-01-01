"""Workflow A: landmark-driven ring lofts (bmesh). usage: blender -b --python build_loft.py -- <work_dir> <out_dir>"""
import sys, os, time, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ec, bpy, math, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
work, out = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(out, exist_ok=True)
t0 = time.time()
ec.reset(); L = ec.lm(work); C = ec.Conv(L); P = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "loft_params.json"))) if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), "loft_params.json")) else {}
bm = ec.make_bm()
V = Vector

BELL = [(1, 0), (.98, .22), (.76, .5), (.36, .8)]   # half cross-section read off the front mask (bell dome)
def section(w, zb, zt, y, **_):
    h = zt - zb
    pts = [(-a * w, zb + b * h) for a, b in BELL] + [(0, zt)] + [(a * w, zb + b * h) for a, b in BELL[::-1]]
    return [V((x, y, z)) for x, z in pts]

top = dict((x, y) for x, y in L["top_profile"])
def ztop_at(xpx):
    xs = sorted(top); ys = [top[x] for x in xs]; return C.z(np.interp(xpx, xs, ys))

# 1 belly (dark): ellipse-ish rings
b = L["belly"]; zb, zt = C.z(b["ybot"]), C.z(b["ytop"])
stations = [(b["x"][0] + 8, .45), (60, .85), (110, 1.0), (170, 1.0), (225, .9), (b["x"][1] - 4, .55)]
rings = []
for xpx, f in stations:
    w = C.x(b["halfw"]) * f; hh = (zt - zb) * (0.7 + .3 * f); zc = (zt + zb) / 2
    rings.append([V((x, C.y(xpx), z)) for x, z in [(-w, zc), (-w * .7, zc + hh * .6), (w * .7, zc + hh * .6), (w, zc), (w * .6, zc - hh * .6), (-w * .6, zc - hh * .6)]])
ec.loft(bm, rings, "dark")

# 2 main dorsal carapace from silhouette crest line (x 95..275), skirt at shell.ybot
s = L["shell"]; zsk = C.z(s["ybot"]); W = C.x(s["halfw"])
SEG = [[95, 118, 145, 172], [166, 190, 209, 224], [216, 234, 254, 272]]   # overlapping carapace plates
for k, st in enumerate(SEG):
    rings = []
    for xpx in st:
        zt_ = ztop_at(xpx) - 0.02 + 0.0
        fall = 1.0 if xpx < 255 else 0.78 if xpx < 270 else 0.6
        w = W * min(1.0, 0.45 + (zt_ - zsk) / (ztop_at(205) - zsk) * 0.6) * fall * (1 + 0.05 * k)
        sp = 0.0
        for q in L["spikes"]:
            if abs(xpx - q["x"]) < 15: sp = q["top_extra_px"] * C.k * 1.5
        rings.append(section(w, zsk - 0.01 * k, zt_ + sp + 0.03 * k, C.y(xpx)))
    ec.loft(bm, rings, "plate" if k != 1 else "plate2")
# 3 shoulder plate over it (front half, slightly smaller, higher crest)
st2 = [58, 80, 105, 130, 155]
rings = []
for xpx in st2:
    zt_ = max(ztop_at(xpx) - 0.0, C.z(100)) - (0.0 if xpx > 80 else 0.15)
    w = W * (0.55 + 0.35 * (xpx - 50) / 100) ; zb_ = C.z(120) + (0.0)
    rings.append(section(w, zb_, zt_ + 0.0, C.y(xpx), shoulder=.3, crown=.6))
ec.loft(bm, rings, "plate2")
# 4 hood (head shield)
rings = []
for xpx, hw, yt, yb in L["hood"]:
    yt = float(np.interp(xpx + 4, [p[0] for p in L["top_profile"]], [p[1] for p in L["top_profile"]])) + 6
    w = C.x(hw); zt_, zb_ = C.z(yt), C.z(yb); y = C.y(xpx)
    rings.append([V(p) for p in [(0, y, zb_), (-w * .75, y, zb_ + (zt_ - zb_) * .4), (-w, y, zb_ + (zt_ - zb_) * .62),
                  (-w * .45, y, zt_ - 0.02), (0, y, zt_), (w * .45, y, zt_ - 0.02), (w, y, zb_ + (zt_ - zb_) * .62), (w * .75, y, zb_ + (zt_ - zb_) * .4)]])
ec.loft(bm, rings, "plate2")
# horns (triangular spikes, mirrored)
for hn in L["horns"]:
    for sg in (-1, 1):
        base = [V((sg * C.x(hn["dx"] - 14), C.y(hn["x"] - 12), C.z(hn["y"] + 4))), V((sg * C.x(hn["dx"] + 8), C.y(hn["x"] - 12), C.z(hn["y"] + 14))),
                V((sg * C.x(hn["dx"] - 4), C.y(hn["x"] + 14), C.z(hn["y"] + 10)))]
        tip = V((sg * C.x(hn["dx"] + 8), C.y(hn["tip"][0] - 14), C.z(hn["tip"][1] - 4)))
        vs = [bm.verts.new(p) for p in base]; tv = bm.verts.new(tip)
        for i in range(3): ec.add_face(bm, [vs[i], vs[(i + 1) % 3], tv], "plate2", flip=(sg < 0))
        ec.add_face(bm, vs, "plate2", flip=(sg < 0))
# 5 legs: hip->(knee)->foot loft of 6-gon rings, tapered, mirrored
for lg in L["legs"]:
    hp, ft = lg["hip"], lg["foot"]; kn = lg["knee"] or [hp[0] + (ft[0] - hp[0]) * .5, hp[1] + (ft[1] - hp[1]) * .5]
    pts = [(hp, lg["dx_hip"], 1.0), ([hp[0] + (kn[0] - hp[0]) * .5, hp[1] + (kn[1] - hp[1]) * .5], lg["dx_hip"] + (lg["dx_foot"] - lg["dx_hip"]) * .3, 1.12),
           (kn, lg["dx_hip"] + (lg["dx_foot"] - lg["dx_hip"]) * .65, .85), (ft, lg["dx_foot"], .45)]
    for sg in (-1, 1):
        rings = []
        for (xy, dx, k) in pts:
            cx, cy, cz = sg * C.x(dx), C.y(xy[0]), C.z(xy[1]); hw, hd = C.x(lg["w"]) / 2 * k, C.x(lg["d"]) / 2 * k
            rings.append([V((cx + sg * a * hw, cy + b_ * hd, cz)) for a, b_ in [(-1, -.55), (-.55, -1), (.55, -1), (1, -.55), (1, .75), (0, 1), (-1, .75)]][:7])
        ec.loft(bm, rings, "plate", flip=(sg > 0))
# 6 fangs
f = L["fangs"]
for sg in (-1, 1):
    rings = []
    for t, r in [(0, 1.0), (.5, .7), (1, .08)]:
        bxy = f["base"]; txy = f["tip"]
        px = bxy[0] + (txy[0] - bxy[0]) * t - 8 * math.sin(math.pi * t); py = bxy[1] + (txy[1] - bxy[1]) * t
        c = V((sg * C.x(f["dx"] - 6 * t), C.y(px), C.z(py))); rr = C.x(f["r"]) * r
        rings.append([c + V((rr * a, rr * b_, 0)) for a, b_ in [(-1, .6), (1, .6), (0, -1)]])
    ec.loft(bm, rings, "fang", flip=(sg < 0))
ob = ec.finish("RiftCrawler_loft", bm)
bpy.context.view_layer.objects.active = ob
# 7 eyes + crack ribbons by raycast onto the body, added as separate emissive-colour shell
dg = bpy.context.evaluated_depsgraph_get(); ev = ob.evaluated_get(dg)
bvh = BVHTree.FromObject(ob, dg)
bm2 = ec.make_bm(); eo = L["eyes"]
for sg in (-1, 1):
    cx, cz = sg * C.x(eo["dx"]), C.z(eo["side_xy"][1])
    hit = bvh.ray_cast(V((cx, -3, cz)), V((0, 1, 0)))
    if hit[0] is None: continue
    y = hit[0].y - 0.015; w, h = C.x(eo["size"][0]) / 2, C.x(eo["size"][1]) / 2
    pts = [(-w, h * .2), (-w * .3, h), (w, .5 * h), (w * .6, -h), (-w * .7, -.6 * h)]
    if sg < 0: pts = [(-x, z) for x, z in pts]
    vs = [bm2.verts.new(V((cx + x, y, cz + z))) for x, z in pts]; ec.add_face(bm2, vs, "glow", flip=(sg > 0))
for poly in L["cracks"]:
    prev = None; wdt = 0.05
    for xpx, dx in poly:
        o = V((C.x(dx), C.y(xpx), 6)); hit = bvh.ray_cast(o, V((0, 0, -1)))
        if hit[0] is None: prev = None; continue
        p = hit[0] + hit[1] * 0.02
        a, b2 = (p + V((0, 0, 0))), None
        cur = (bm2.verts.new(p + V((wdt, 0, 0))), bm2.verts.new(p - V((wdt, 0, 0))))
        if prev: ec.add_face(bm2, [prev[0], prev[1], cur[1], cur[0]], "glow")
        prev = cur
ob2 = ec.finish("RiftCrawler_glow", bm2)
# join
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); ob2.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.join(); ob.name = "RiftCrawler"
tris = ec.tri_count(ob)
# mirror-check
import numpy as np
v = np.array([tuple(p.co) for p in ob.data.vertices]); print("bbox", v.min(0), v.max(0))
bpy.ops.wm.save_as_mainfile(filepath=f"{out}/RiftCrawler.blend")
ec.export_fbx(f"{out}/RiftCrawler.fbx", [ob])
res = {}
for vw in ["front", "side", "back", "tq"]:
    ec.render(vw, f"{out}/mask_{vw}.png", "mask", pers=False)
    ec.render(vw, f"{out}/shade_{vw}.png", "shade", pers=(vw == "tq"))
    if vw != "tq":
        i, asp = ec.iou(ec.load_mask(f"{out}/mask_{vw}.png"), ec.load_mask(f"{work}/mask_{vw}.png")); res[vw] = [round(float(i), 3), round(float(asp), 3)]
res["tris"] = tris; res["build_seconds"] = round(time.time() - t0, 1)
json.dump(res, open(f"{out}/metrics.json", "w")); print("METRICS", res)
