"""Workflow B: skeleton graph + Skin modifier + Subsurf(1) + Decimate(collapse) -> faceted tris, region vertex colours.
usage: blender -b --python build_skin.py -- <work_dir> <out_dir> [target_tris]"""
import sys, os, time, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ec, bpy, bmesh, numpy as np
from mathutils import Vector as V, kdtree
from mathutils.bvhtree import BVHTree
a = sys.argv[sys.argv.index("--") + 1:]; work, out = a[:2]; TARGET = int(a[2]) if len(a) > 2 else 1100
os.makedirs(out, exist_ok=True); t0 = time.time()
ec.reset(); L = ec.lm(work); C = ec.Conv(L); k = C.k
top = L["top_profile"]; tx = [p[0] for p in top]; ty = [p[1] for p in top]
nodes = []   # (pos, rx, ry, label)  radius in studs; label -> colour
edges = []
def add(p, rx, ry, lab, prev=None):
    nodes.append((V(p), rx, ry, lab)); i = len(nodes) - 1
    if prev is not None: edges.append((prev, i))
    return i
# shell crest chain: centre line just under the silhouette crest, radius ~ half front width at that height
prev = None
for xpx in [30, 50, 75, 105, 140, 175, 205, 232, 258]:
    ytop = np.interp(xpx, tx, ty); zt = C.z(ytop); zb = C.z(112)
    r = max((zt - zb) * 0.5, 0.12)
    wr = min(C.x(92) , C.x(30 + (112 - ytop) * 0.75)) if xpx > 40 else C.x(40)
    prev = add((0, C.y(xpx), zt - r * 0.55), wr * 1.1, r * 1.15, "plate" if xpx not in (30, 50, 75) else "plate2", prev)
# belly chain
b = L["belly"]; zc = C.z((b["ytop"] + b["ybot"]) / 2)
prev = None
for xpx, f in [(44, .6), (90, .9), (150, 1), (210, .9), (255, .6)]:
    prev = add((0, C.y(xpx), zc), C.x(b["halfw"]) * f * 1.05, 0.5, "dark", prev)
belly_ids = [i for i, n in enumerate(nodes) if n[3] == "dark"]
edges.append((4, belly_ids[2]))   # every limb/part must hang off one connected graph (one skin root)
# legs: hip node (on shell side) -> knee -> foot
for lg in L["legs"]:
    hp, ft = lg["hip"], lg["foot"]; kn = lg["knee"] or [hp[0] + (ft[0] - hp[0]) * .5, hp[1] + (ft[1] - hp[1]) * .5]
    for sg in (-1, 1):
        bi = min(belly_ids, key=lambda i: abs(nodes[i][0].y - C.y(hp[0])))
        i0 = add((sg * C.x(lg["dx_hip"] * .55), C.y(hp[0]), C.z(hp[1] + 14)), 0.1, 0.1, "dark", bi)
        i1 = add((sg * C.x(lg["dx_hip"]), C.y(hp[0]), C.z(hp[1])), C.x(lg["w"]) * .45, C.x(lg["d"]) * .5, "plate", i0)
        i2 = add((sg * C.x(lg["dx_hip"] + (lg["dx_foot"] - lg["dx_hip"]) * .6), C.y(kn[0]), C.z(kn[1])), C.x(lg["w"]) * .38, C.x(lg["d"]) * .42, "plate", i1)
        add((sg * C.x(lg["dx_foot"]), C.y(ft[0]), C.z(ft[1] - 6)), C.x(lg["w"]) * .22, C.x(lg["d"]) * .22, "plate", i2)
# fangs
f = L["fangs"]
for sg in (-1, 1):
    i0 = add((sg * C.x(f["dx"]), C.y(f["base"][0] + 2), C.z(f["base"][1] - 6)), .07, .07, "fang", min(belly_ids))
    add((sg * C.x(f["dx"] - 6), C.y(f["tip"][0]), C.z(f["tip"][1])), .02, .02, "fang", i0)
# head chain (hood)
prevh = 0
for xpx, hw in [(22, 34), (40, 56)]:
    prevh = add((0, C.y(xpx), C.z(150)), C.x(hw) * .8, 0.2, "plate2", prevh if xpx > 22 else 0)
me = bpy.data.meshes.new("skel"); me.from_pydata([n[0] for n in nodes], edges, []); me.update()
ob = bpy.data.objects.new("RiftCrawler", me); bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.customdata_skin_add(); bpy.ops.object.mode_set(mode='OBJECT')
sk = ob.modifiers.new('Skin', 'SKIN'); sk.use_smooth_shade = False
# radii need the skin layer: create via ops then set
lay = me.skin_vertices[0].data
for i, n in enumerate(nodes): lay[i].radius = (n[1], n[2]); lay[i].use_root = (i == 0)
sub = ob.modifiers.new("Sub", 'SUBSURF'); sub.levels = 1; sub.render_levels = 1
print("RAD", [tuple(lay[i].radius) for i in range(3)])
bpy.ops.object.modifier_apply(modifier="Skin"); bpy.ops.object.modifier_apply(modifier="Sub"); print("BB", np.array([tuple(v.co) for v in ob.data.vertices]).min(0), np.array([tuple(v.co) for v in ob.data.vertices]).max(0))
# fix: flat normals, decimate to target via ratio then triangulate
bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.to_mesh(ob.data); bm.free()
n0 = len(ob.data.polygons); print("AFTER_SKIN", n0, len(me.skin_vertices), len(me.skin_vertices[0].data) if len(me.skin_vertices) else 0)
dec = ob.modifiers.new("Dec", 'DECIMATE'); dec.decimate_type = 'COLLAPSE'; dec.ratio = min(1.0, TARGET / n0)
bpy.ops.object.modifier_apply(modifier="Dec"); print('BB2', np.array([tuple(v.co) for v in ob.data.vertices]).max(0), len(ob.data.polygons))
# axis symmetry: planar mirror clean-up not needed (graph is symmetric); lift so feet on Z=0
zmin = min(v.co.z for v in ob.data.vertices); ob.location.z = -zmin; bpy.ops.object.transform_apply(location=True)
# colours by nearest skeleton node label, eyes/cracks by proximity
kd = kdtree.KDTree(len(nodes))
for i, n in enumerate(nodes): kd.insert(n[0], i)
kd.balance()
ob.data.calc_loop_triangles()
bvh = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
glow = []
eo = L["eyes"]
for sg in (-1, 1):
    h = bvh.ray_cast(V((sg * C.x(eo["dx"]), -3, C.z(eo["side_xy"][1]) + 0)), V((0, 1, 0)))
    if h[0] is not None: glow.append((h[0], 0.1))
for poly in L["cracks"]:
    for xpx, dx in poly:
        h = bvh.ray_cast(V((C.x(dx), C.y(xpx), 6)), V((0, 0, -1)))
        if h[0] is not None: glow.append((h[0], 0.055))
ca = ob.data.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
for p in ob.data.polygons:
    c = p.center; lab = nodes[kd.find(c)[1]][3]
    if any((c - g).length < r for g, r in glow) and lab != "dark" or any((c - g).length < .07 for g, r in glow[:2]): lab = "glow"
    for li in p.loop_indices: ca.data[li].color = (*ec.PAL[lab], 1)
    p.use_smooth = False
tris = ec.tri_count(ob)
bpy.ops.wm.save_as_mainfile(filepath=f"{out}/RiftCrawler.blend"); ec.export_fbx(f"{out}/RiftCrawler.fbx", [ob])
res = {}
for vw in ["front", "side", "back", "tq"]:
    ec.render(vw, f"{out}/mask_{vw}.png", "mask"); ec.render(vw, f"{out}/shade_{vw}.png", "shade", pers=(vw == "tq"))
    if vw != "tq":
        i, asp = ec.iou(ec.load_mask(f"{out}/mask_{vw}.png"), ec.load_mask(f"{work}/mask_{vw}.png")); res[vw] = [round(float(i), 3), round(float(asp), 3)]
res["tris"] = tris; res["build_seconds"] = round(time.time() - t0, 1); json.dump(res, open(f"{out}/metrics.json", "w")); print("METRICS", res)
