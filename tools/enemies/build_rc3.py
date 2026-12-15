"""Rift Crawler v3 builder: turns the hand-authored part data in rift_crawler_parts.py into named, rig-ready meshes.
usage: blender -b --python build_rc3.py -- <work_dir> <out_dir>   (work_dir only supplies reference masks for IoU)"""
import sys, os, time, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
import ec, rift_crawler_parts as D
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[1] if len(ARGS) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Assets/Models/Enemies/_v2/RiftCrawler/handmade_v3")
os.makedirs(OUT, exist_ok=True)
t0 = time.time(); LIVE = "--" not in sys.argv
if LIVE:   # live Blender: never read_factory_settings (it kills the MCP addon); just clear the data
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for c in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures, bpy.data.actions): [c.remove(x) for x in list(c)]
else: ec.reset()
ec.PAL.clear(); ec.PAL.update(D.PAL); ec.CID[:] = list(D.PAL)
CIDX = {n: i for i, n in enumerate(D.PAL)}

# ------------------------------------------------------------ primitives
def mk(bm, pts):
    return [bm.verts.new(p) for p in pts]

def face(bm, vs, mat):
    out_ = []
    for v in vs:
        if not out_ or out_[-1] is not v: out_.append(v)
    if len(out_) > 1 and out_[0] is out_[-1]: out_.pop()
    if len(out_) < 3: return None
    try: f = bm.faces.new(out_)
    except ValueError: return None
    f[bm.faces.layers.int["m"]] = CIDX[mat]; return f

def loft(bm, rings, bands, cap):
    vr = []; cache = {}
    for r in rings:
        row = []
        for p in r:
            k = tuple(round(c, 5) for c in p)
            if k not in cache: cache[k] = bm.verts.new(p)
            row.append(cache[k])
        vr.append(row)
    for g, (a, b) in enumerate(zip(vr, vr[1:])):
        n = len(a)
        for i in range(n): face(bm, [a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]], bands[g])
    face(bm, vr[0][::-1], cap); face(bm, vr[-1], cap)

def prism(bm, poly, t, mat):
    P = [V(p) for p in poly]; n = V((0, 0, 0))
    for i in range(len(P)): n += (P[i] - P[0]).cross(P[(i + 1) % len(P)] - P[0])
    n = n.normalized() * t / 2
    a = mk(bm, [p + n for p in P]); b = mk(bm, [p - n for p in P]); m = len(P)
    face(bm, a, mat); face(bm, b[::-1], mat)
    for i in range(m): face(bm, [a[i], b[i], b[(i + 1) % m], a[(i + 1) % m]], mat)

def mesh_solid(bm, s):
    v = [tuple(p) for p in s["v"]]; f = [tuple(x) for x in s["f"]]
    if s.get("mirror"):
        idx = {}; nv = list(v)
        for i, p in enumerate(v): idx[i] = i if abs(p[0]) < 1e-6 else (nv.append((-p[0], p[1], p[2])) or len(nv) - 1)
        f = f + [tuple(idx[i] for i in x[:-1][::-1]) + (x[-1],) for x in f]; v = nv
    dz = s.get("thick")
    top = mk(bm, v)
    for x in f: face(bm, [top[i] for i in x[:-1]], x[-1])
    if dz:
        bot = mk(bm, [(p[0], p[1], p[2] - dz) for p in v])
        for x in f: face(bm, [bot[i] for i in x[:-1]][::-1], "dark" if False else x[-1])
        cnt = {}
        for x in f:
            for i in range(len(x) - 1):
                a, b = x[i], x[(i + 1) % (len(x) - 1)]; cnt[(a, b)] = 1
        for (a, b) in cnt:
            if (b, a) not in cnt: face(bm, [top[a], top[b], bot[b], bot[a]], "plate2")

def tusk(bm, T, sg):
    b, c, t = (V(p) for p in (T["base"], T["ctrl"], T["tip"])); rings = []
    for k, r in enumerate(list(T["r"]) + [0.0]):
        u = k / 4.0; p = (1 - u) ** 2 * b + 2 * u * (1 - u) * c + u * u * t
        tg = (2 * (1 - u) * (c - b) + 2 * u * (t - c)).normalized(); s = tg.cross(V((0, 0, 1))).normalized(); w = s.cross(tg)
        rings.append([tuple(V((sg * q.x, q.y, q.z)) for q in [p + (s * math.cos(a) + w * math.sin(a)) * r])[0] for a in [i * math.pi / 4 for i in range(8)]])
    return rings

def leg(bm, i, sg):
    hy, fan = D.LEG_Y[i], D.LEG_FAN[i]; rings = []; C = D.LEG_RINGS
    for k, (cx, cz, w, d) in enumerate(C):
        pa, pb = C[max(k - 1, 0)], C[min(k + 1, len(C) - 1)]
        a = V((pb[0] - pa[0], pb[1] - pa[1])).normalized(); n = V((-a.y, a.x))      # outward-up normal in XZ
        y = hy + fan * k / (len(C) - 1); c = V((cx, cz)); h = []
        for s_, nn, bb in ((-1, 0, 1), (-.5, 1, 1), (.5, 1, 1), (1, 0, 1), (.5, -.6, 1), (-.5, -.6, 1)):
            q = c + n * (d * nn); h.append((sg * q.x, y + s_ * w, q.y))
        rings.append(h)
    loft(bm, rings, ["plate"] * 4 + ["dark"], "dark")

# ------------------------------------------------------------ projection decals
RAY = {"down": lambda a, b: (V((a, b, 6)), V((0, 0, -1))), "xp": lambda a, b: (V((4, a, b)), V((-1, 0, 0))),
       "xm": lambda a, b: (V((-4, a, b)), V((1, 0, 0))), "front": lambda a, b: (V((a, -4, b)), V((0, 1, 0)))}

def hit(bvh, mode, a, b, off=.03):
    o, d = RAY[mode](a, b); loc, n, _, _ = bvh.ray_cast(o, d)
    return None if loc is None else (loc + n * off, n)

def decal_face(bm, vs, n, mat):
    f = face(bm, vs, mat)
    if f: f[bm.faces.layers.int["g"]] = GROUP[0]
    if f and f.normal.dot(n) < 0: f.normal_flip()
    return f

def strip(bm, bvh, mode, pts, w, step=.07, off=.03):
    """bm = output (cracks) bmesh; bvh = surface it is laid on"""
    dense = []
    for (a, b), (c, d) in zip(pts, pts[1:]):
        m = max(1, int(math.hypot(c - a, d - b) / step))
        dense += [(a + (c - a) * j / m, b + (d - b) * j / m) for j in range(m)]
    dense.append(pts[-1]); P = [V(p) for p in dense]; prev = None
    for i, p in enumerate(P):
        t0_ = (P[i] - P[i - 1]).normalized() if i else (P[1] - P[0]).normalized(); t1 = (P[i + 1] - P[i]).normalized() if i + 1 < len(P) else t0_
        nr0, nr1 = V((-t0_.y, t0_.x)), V((-t1.y, t1.x)); nm = (nr0 + nr1)
        nm = nm.normalized() * min(1.0 / max(nm.length / 2, 0.55), 1.7) if nm.length > 1e-6 else nr1
        cur = [hit(bvh, mode, *(p + nm * w / 2), off), hit(bvh, mode, *(p - nm * w / 2), off)]
        if prev and all(prev) and all(cur):
            q = [prev[0], cur[0], cur[1], prev[1]]
            if max((q[0][0] - q[1][0]).length, (q[2][0] - q[3][0]).length) < step * 3.2:
                nn = (q[0][1] + q[2][1]).normalized(); decal_face(bm, [bm.verts.new(x[0]) for x in q], nn, "cyan")
        prev = cur

def glow_poly(bm, bvh, mode, pts, off=.05, mat="cyan"):
    H = [hit(bvh, mode, *p, off) for p in pts]
    if not all(H): print("eye miss"); return
    ctr = [sum(h[0][k] for h in H) / len(H) for k in range(3)]
    cb = hit(bvh, mode, sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts), off)
    mids = [hit(bvh, mode, (pts[i][0] + pts[(i + 1) % len(pts)][0]) / 2, (pts[i][1] + pts[(i + 1) % len(pts)][1]) / 2, off) for i in range(len(pts))]
    ring = []
    for h, m in zip(H, mids): ring += [h, m]
    vs = [bm.verts.new(h[0]) for h in ring]; c = bm.verts.new(cb[0])
    for i in range(len(vs)): decal_face(bm, [c, vs[i], vs[(i + 1) % len(vs)]], cb[1], mat)

# ------------------------------------------------------------ parts
PARTS = {}   # name -> (bm, pivot)
GROUP = [0]; GNAMES = []
def grp(name):
    if name not in GNAMES: GNAMES.append(name)
    GROUP[0] = GNAMES.index(name)

def new_part(name, pivot):
    bm = bmesh.new(); bm.faces.layers.int.new("m"); bm.faces.layers.int.new("g"); PARTS[name] = (bm, V(pivot)); return bm

def finish_solids(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return BVHTree.FromBMesh(bm)

def solids(bm, lst, mirror_x=False):
    for s in lst:
        if s["k"] == "loft": loft(bm, s["rings"], s["bands"], s["cap"])
        elif s["k"] == "mesh": mesh_solid(bm, s)
        elif s["k"] == "prism":
            prism(bm, s["poly"], s["t"], s["mat"])
            if mirror_x: prism(bm, [(-p[0], p[1], p[2]) for p in s["poly"]], s["t"], s["mat"])


CR = {}   # glow part name -> bmesh (flat cyan faces, separate named objects so Studio can make them Neon)
def crk(name):
    if name not in CR:
        b = bmesh.new(); b.faces.layers.int.new("m"); b.faces.layers.int.new("g"); CR[name] = b
    return CR[name]

LIFT = 0.22   # shell, head and tusks ride this much higher than authored so the legs carry the body with a ground gap
bb = new_part("Body", (0, 0.1, 1.0 + LIFT)); solids(bb, D.BODY_SOLIDS); solids(bb, D.FIN_R, True)
for v in bb.verts: v.co.y = 0.1 + (v.co.y - 0.1) * 0.88; v.co.z += LIFT   # shorter body, lifted
bvh = finish_solids(bb); grp("Body")
for pl in D.CRACKS_BODY: strip(crk("Cracks_Body"), bvh, "down", [(x, 0.1 + (y - 0.1) * 0.88) for x, y in pl], .058)

bh = new_part("Head", (0, -0.7, 0.85 + LIFT)); solids(bh, D.HEAD_SOLIDS); solids(bh, D.WING_R, True)
for v in bh.verts: v.co.z += LIFT
bvh = finish_solids(bh); grp("Head")
def _scale(pts, k):
    cx = sum(p[0] for p in pts) / len(pts); cz = sum(p[1] for p in pts) / len(pts); return [(cx + (x - cx) * k, cz + (z - cz) * k) for x, z in pts]
for sg in (1, -1):
    glow_poly(bh, bvh, "front", [(sg * x, z + LIFT) for x, z in _scale(D.EYE, 1.25)], off=.02, mat="dark")   # dark socket ring in the face
    glow_poly(crk("Eyes"), bvh, "front", [(sg * x, z + LIFT) for x, z in D.EYE])
for pl in D.CRACKS_HEAD: strip(crk("Cracks_Head"), bvh, "down", pl, .055)

for sg, sd in ((1, "L"), (-1, "R")):
    T = D.TUSK_R; bt = new_part(f"Tusk_{sd}", (sg * T["base"][0], T["base"][1], T["base"][2] + LIFT))
    loft(bt, [[(p.x, p.y, p.z + LIFT) for p in map(V, r_)] for r_ in tusk(bt, T, sg)], ["fang"] * 4, "fang"); finish_solids(bt)

for i in range(4):
    for sg, sd in ((1, "L"), (-1, "R")):
        nm = f"Leg_{sd}{i + 1}"; bl = new_part(nm, (sg * D.LEG_PIVOT[0], D.LEG_Y[i], D.LEG_PIVOT[1])); leg(bl, i, sg)
        bvh = finish_solids(bl); mode = "xp" if sg > 0 else "xm"
        yc = D.LEG_Y[i] + D.LEG_FAN[i] * 0.45
        H = [hit(bvh, mode, yc + dy, z, 0) for dy, z in D.KNEE_PLATE]
        if all(H):
            ctr = sum((h[0] for h in H), V((0, 0, 0))) / len(H); nrm = sum((h[1] for h in H), V((0, 0, 0))).normalized()
            base = [bl.verts.new(h[0] - h[1] * .03) for h in H]
            top = [bl.verts.new(ctr + (h[0] - ctr) * .8 + nrm * .075) for h in H]; n = len(H)
            face(bl, top, "plate2"); face(bl, base[::-1], "plate2")
            for k in range(n): face(bl, [base[k], base[(k + 1) % n], top[(k + 1) % n], top[k]], "plate2")
        bvh = finish_solids(bl); grp(nm)
        for pl in D.CRACKS_LEG: strip(crk(f"Cracks_{sd}"), bvh, mode, [(yc + dy, z) for dy, z in pl], .075, step=.05, off=.02)

# ------------------------------------------------------------ objects (flat colour per face-corner for the review renders)
def to_obj(name, bm, piv, bone_of=None):
    bm.faces.ensure_lookup_table(); ML = bm.faces.layers.int["m"]; GL = bm.faces.layers.int["g"]
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='BEAUTY')
    bmesh.ops.translate(bm, vec=-piv, verts=bm.verts[:])
    mats = [f[ML] for f in bm.faces]; nz = [f.normal.z for f in bm.faces]; gs = [f[GL] for f in bm.faces]
    vg = {v.index: gs[0] for v in bm.verts}
    for f in bm.faces:
        for v in f.verts: vg[v.index] = f[GL]
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for cid in D.PAL: me.materials.append(MATS[cid])
    ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    for p in me.polygons:
        p.material_index = mats[p.index]; p.use_smooth = False
        cn = ec.CID[mats[p.index]]; k = 1.0 if cn == "cyan" else 0.72 + 0.4 * max(nz[p.index], -0.2) + 0.1
        for li in p.loop_indices: ca.data[li].color = (*[min(1, c * k) for c in D.PAL[cn]], 1)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.location = piv
    if bone_of:   # vertex groups from face group tags (rigid skin: every vertex 1.0 on one bone)
        for v in me.vertices: pass
        for idx, g in vg.items():
            vgp = ob.vertex_groups.get(GNAMES[g]) or ob.vertex_groups.new(name=GNAMES[g]); vgp.add([idx], 1.0, 'REPLACE')
    return ob

MATS = {}
for cid, col in D.PAL.items():
    m = bpy.data.materials.new("M_" + cid); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = .8
    MATS[cid] = m   # no emission anywhere: glow is added in Roblox Studio (Neon) on the cyan parts
objs = []; tris = {}
for name, (bm, piv) in PARTS.items():
    ob = to_obj(name, bm, piv); objs.append(ob); tris[name] = len(ob.data.polygons)
for name, bm in CR.items():
    ob = to_obj(name, bm, V((0, 0, 0)), bone_of=True); objs.append(ob); tris[name] = len(ob.data.polygons)
total = sum(tris.values())
allv = np.array([tuple(ob.location + v.co) for ob in objs for v in ob.data.vertices])
print("bbox", allv.min(0).round(2), allv.max(0).round(2), "tris", total, tris)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "RiftCrawler_model.blend"))
