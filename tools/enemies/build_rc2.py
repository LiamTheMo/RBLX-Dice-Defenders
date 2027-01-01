"""Workflow A v2: spec-driven faceted build, rig-ready named parts, emissive crack decals.
usage: blender -b --python build_rc2.py -- <work_dir> <out_dir>   (work_dir has landmarks.json + spec_v2.json)
Everything in studs, front = -Y, Z up, feet on Z=0. Parts are built into ONE bmesh with a per-face part id,
decals (eyes, cracks) are ray-cast onto it, then the bmesh is split into one object per part (origin = joint)."""
import sys, os, time, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ec, bpy, bmesh, numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
work, out = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(out, exist_ok=True)
t0 = time.time(); ec.reset()
L = ec.lm(work); S = json.load(open(f"{work}/spec_v2.json")); C = ec.Conv(L)

bm = bmesh.new(); CL = bm.faces.layers.int.new("cid"); PL = bm.faces.layers.int.new("pid")
PARTS = {}      # name -> pivot (studs)
CUR = [None]
def part(name, pivot): PARTS.setdefault(name, V(pivot)); CUR[0] = name
PIDX = lambda n: list(PARTS).index(n)

def face(vs, cid):
    try: f = bm.faces.new(vs)
    except ValueError: return None
    f[CL] = ec.CID.index(cid); f[PL] = PIDX(CUR[0]); return f

def loft(rings, segc="plate", caps=(True, True)):
    """rings: list of equal-length Vector lists. segc: cid, or f(ring_i, seg_i)->cid."""
    vr = [[bm.verts.new(p) for p in r] for r in rings]; n = len(rings[0])
    sc = segc if callable(segc) else (lambda i, j: segc)
    for i, (a, b) in enumerate(zip(vr, vr[1:])):
        for j in range(n): face([a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]], sc(i, j))
    if caps[0]: face(vr[0][::-1], sc(0, 0))
    if caps[1]: face(vr[-1], sc(len(rings) - 2, 0))

def interp(tab, x): return float(np.interp(x, [p[0] for p in tab], [p[1] for p in tab]))
prof = [(C.y(x), C.z(y)) for x, y in L["top_profile"]]
ztop = lambda y: interp(prof, y)
hw = lambda y: interp(S["hw"], y)

def blob(st, n=8, cid="dark"):
    rings = []
    for y, w, zl, zh in st:
        zc, hz = (zl + zh) / 2, (zh - zl) / 2
        rings.append([V((w * math.cos(2 * math.pi * (k + .5) / n), y, zc + hz * math.sin(2 * math.pi * (k + .5) / n))) for k in range(n)])
    loft(rings, cid)

def spike(base, tip, r, n=4, ctrl=None, bow=(0, 0, 0), rings=5, cid="fang", rot=0.0):
    b, t = V(base), V(tip); c = V(ctrl) if ctrl else (b + t) / 2 + V(bow)
    pts = [(1 - u) ** 2 * b + 2 * u * (1 - u) * c + u * u * t for u in [i / (rings - 1) for i in range(rings)]]
    rr = []
    for i, p in enumerate(pts):
        u = i / (rings - 1); tan = (pts[min(i + 1, rings - 1)] - pts[max(i - 1, 0)]).normalized()
        a = tan.cross(V((0, 0, 1)) if abs(tan.z) < .9 else V((1, 0, 0))).normalized(); bb = tan.cross(a).normalized()
        k = r * (1 - 0.93 * u ** 1.2)
        rr.append([p + (a * math.cos(2 * math.pi * j / n + rot) + bb * math.sin(2 * math.pi * j / n + rot)) * k for j in range(n)])
    loft(rr, cid)

# ---------------- ring generators ----------------
HALF = [(1.0, 0.0), (1.03, .12), (.95, .3), (.8, .52), (.58, .74), (.3, .92), (.1, .985)]
NH = len(HALF)
PLATE_SEG = ["plate2"] + ["plate"] * (NH - 2) + ["plate2", "plate2"] + ["plate"] * (NH - 2) + ["plate2", "dark"]   # segs of the closed ring: rim, body, ridge, ..., underside
def plate_ring(w, zb, zt, y, rdg):
    h = zt - zb
    return [V((-a * w, y, zb + b * h)) for a, b in HALF] + [V((0, y, zt + rdg))] + [V((a * w, y, zb + b * h)) for a, b in HALF[::-1]]

def plate(p):
    y0, y1 = p["y"]; rings = []
    for t, dz, dw in [(0, -.24, .86), (.14, -.07, .96), (.4, 0, 1.0), (.66, 0, 1.0), (.9, 0, 1.02), (1.0, 0, 1.09)]:
        y = y0 + (y1 - y0) * t
        zb = p["zb"] + (.05 if t == 0 else 0)
        zt = max(ztop(y) + p["lift"] + dz, zb + .28)
        rdg = .05 + sum(h * max(0, 1 - abs(y - c) / .22) for c, h in S["spike_ridge"])
        rings.append(plate_ring(hw(y) * p["wmul"] * dw, zb, zt, y, rdg))
    n = len(rings)
    loft(rings, lambda i, j: 'plate2' if (i >= n - 2 and j != 2 * NH) else PLATE_SEG[j])   # rear lip band = raised light edge

def visor():
    rings = []; st = S["visor"]
    for k, (y, w, zb, zv) in enumerate(st):
        zt = max(ztop(y) - .02, zb + .3); h = zt - zb; rdg = .05 + (.04 if k > 1 else 0)
        Lp = [(-.5, 0), (-.95, .15), (-1.0, .45), (-.75, .78), (-.4, .95)]
        pts = [V((0, y, zv))] + [V((a * w, y, zb + b * h)) for a, b in Lp] + [V((0, y, zt + rdg))] + [V((-a * w, y, zb + b * h)) for a, b in Lp[::-1]]
        rings.append(pts)
    seg = ["plate2", "plate2", "plate", "plate", "plate", "plate2", "plate2", "plate", "plate", "plate", "plate2", "plate2"]
    loft(rings, lambda i, j: seg[j])

OCT = [(0, -1), (.75, -.55), (1, 0), (.75, .55), (0, .85), (-.75, .55), (-1, 0), (-.75, -.55)]
def leg(name, sg, lg):
    Y, d0, d1, ys = lg["y"], lg["hip_dx"], lg["foot_dx"], lg["ys"]; hz, kz = S["hip_z"], S["knee_z"]
    lerp = lambda t: d0 + (d1 - d0) * t
    # (dx, y-shift, z, scale): hip ring | upper plate | upper end | knee neck | lower start | lower mid | pointed foot
    R = [(lerp(0), 0, hz + .1, 1.0), (lerp(.3), ys * .2, hz - .22, 1.15), (lerp(.58), ys * .4, kz + .1, .92), (lerp(.66), ys * .5, kz - .02, .64),
         (lerp(.74), ys * .6, kz - .1, .86), (lerp(.88), ys * .8, .3, .75), (d1, ys, 0.0, .5)]
    part(name, (sg * d0, Y, hz + .05)); rings = []
    for dx, sy, z, s in R:
        rings.append([V((sg * dx + a * S["leg_w"] / 2 * s, Y + sy + b * S["leg_d"] / 2 * s, z)) for a, b in OCT])
    def sc(i, j):
        if i == 3: return "plate2"            # visible joint ring
        return "plate2" if j in (0, 1, 7) else "plate"
    loft(rings, sc)

# ---------------- build ----------------
part("Body", (0, 0, 1.0)); blob(S["body"], 10, "dark")
for p in S["plates"]: plate(p)
for h in S["horns"]:
    for sg in (-1, 1):
        b, t, bw = h["base"], h["tip"], h["bow"]
        spike((sg * b[0], b[1], b[2]), (sg * t[0], t[1], t[2]), h["r"], 4, bow=(sg * bw[0], bw[1], bw[2]), rings=4, cid="plate2", rot=math.pi / 4)
part("Head", (0, -0.55, 0.85)); blob(S["head"], 8, "dark"); visor()
for i, tk in enumerate(S["tusks"]):
    for sg, nm in ((1, "Tusk_L"), (-1, "Tusk_R")):
        b = tk["base"]; part(nm, (sg * b[0], b[1], b[2]))
        spike((sg * b[0], b[1], b[2]), (sg * tk["tip"][0], tk["tip"][1], tk["tip"][2]), tk["r"], 5, ctrl=(sg * tk["ctrl"][0], tk["ctrl"][1], tk["ctrl"][2]), rings=6, cid="fang")
for i, lg in enumerate(S["legs"]):
    for sg, sd in ((1, "L"), (-1, "R")): leg(f"Leg_{sd}{i + 1}", sg, lg)
for n_, v in list(PARTS.items()): pass

bm.faces.ensure_lookup_table(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.faces.index_update(); bvh = BVHTree.FromBMesh(bm)
nsh = len(bm.faces); PID0 = [f[PL] for f in bm.faces]

def decal(pts3, cid, ref_n, pidname):
    """flat polygon on the surface, normal oriented along ref_n."""
    vs = [bm.verts.new(p) for p in pts3]
    try: f = bm.faces.new(vs)
    except ValueError: return
    f[CL] = ec.CID.index(cid); f[PL] = PIDX(pidname)
    if f.normal.dot(ref_n) < 0: f.normal_flip()

def ray(o, d, off=.014):
    h = bvh.ray_cast(V(o), V(d))
    if h[0] is None: return None
    return h[0] + h[1] * off, h[1], PID0[h[2]]

# eyes: angular almond, raycast from the front onto the head
E = S["eye"]; (xa, xb), (za, zb_) = E["x"], E["z"]
SHAPE = [(0, -.2), (.1, .55), (.9, 1.0), (1.0, .35), (.45, -.75)]
for sg in (-1, 1):
    pts = []; nrm = V((0, -1, 0))
    for u, v in SHAPE:
        x = sg * (xa + (xb - xa) * u); z = za + (zb_ - za) * (v + .8) / 1.8
        r = ray((x, -3, z), (0, 1, 0), .012)
        pts.append(r[0] if r else V((x, -1.2, z)))
    decal(pts, "glow", V((0, -1, 0)), "Head")


def ribbon(poly3, w0, w1, proj):
    """poly3: list of (point, normal, partname) already on surface; ribbon strip; per segment quads."""
    prev = None
    for i, (p, n, pn) in enumerate(poly3):
        if i + 1 < len(poly3): t = (poly3[i + 1][0] - p)
        else: t = p - poly3[i - 1][0]
        w = w0 + (w1 - w0) * i / max(1, len(poly3) - 1)
        s = t.cross(n).normalized() * w
        cur = tuple(proj(q, p) for q in (p + s, p - s))
        if prev:
            vs = [bm.verts.new(c) for c in (prev[0], cur[0], cur[1], prev[1])]
            try: f = bm.faces.new(vs)
            except ValueError: f = None
            if f: f[CL] = ec.CID.index("glow"); f[PL] = prev[2]
            if f and f.normal.dot(n) < 0: f.normal_flip()
        prev = (cur[0], cur[1], pn)

def sample(poly2, mapf, step=.12):
    pts = []
    for (a, b), (c, d) in zip(poly2, poly2[1:]):
        n = max(1, int(math.hypot(c - a, d - b) / step))
        for k in range(n): pts.append((a + (c - a) * k / n, b + (d - b) * k / n))
    pts.append(poly2[-1]); out_ = []
    for q in pts:
        o, d = mapf(*q); r = ray(o, d)
        if r: out_.append(r)
    return out_

for poly in S["cracks"]["dorsal"]:
    rs = sample(poly, lambda x, y: ((x, y, 6), (0, 0, -1)))
    if len(rs) > 1: ribbon(rs, .08, .035, lambda q, p: ((lambda h: h[0] + h[1] * .03 if h[0] is not None else p)(bvh.ray_cast(V((q.x, q.y, 6)), V((0, 0, -1))))))
for i, lg in enumerate(S["legs"]):
    for sg, sd in ((1, "L"), (-1, "R")):
        for poly in S["cracks"]["leg"]:
            Y = lg["y"] + lg["ys"] * .5; dx = lg["hip_dx"] + (lg["foot_dx"] - lg["hip_dx"]) * .45
            rs = sample(poly, lambda dy, z: ((sg * 3, Y + dy, z), (-sg, 0, 0)))
            rs = [r for r in rs if r[2] == PIDX(f"Leg_{sd}{i + 1}")]
            if len(rs) > 1: ribbon(rs, .045, .025, lambda q, p, sg=sg: ((lambda h: h[0] + h[1] * .03 if h[0] is not None else p)(bvh.ray_cast(V((sg * 3, q.y, q.z)), V((-sg, 0, 0))))))

# ---------------- split into objects, materials ----------------
bm.verts.index_update(); bm.faces.ensure_lookup_table()
MATS = {}
for cid, col in ec.PAL.items():
    m = bpy.data.materials.new("M_" + cid); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = .8
    if cid == "glow":
        b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = 4.0
    MATS[cid] = m
objs = []; tris = {}
for name, piv in PARTS.items():
    pi = PIDX(name); nb = bmesh.new(); ncl = nb.faces.layers.int.new("cid"); vm = {}
    for f in bm.faces:
        if f[PL] != pi: continue
        vs = []
        for v in f.verts:
            if v.index not in vm: vm[v.index] = nb.verts.new(v.co - piv)
            vs.append(vm[v.index])
        nf = nb.faces.new(vs); nf[ncl] = f[CL]
    bmesh.ops.triangulate(nb, faces=nb.faces[:], quad_method='BEAUTY')
    cids = [f[ncl] for f in nb.faces]; me = bpy.data.meshes.new(name); nb.to_mesh(me); nb.free()
    for cid in ec.CID: me.materials.append(MATS[cid])
    ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    for p in me.polygons:
        p.material_index = cids[p.index]; p.use_smooth = False
        c = ec.PAL[ec.CID[cids[p.index]]]
        for li in p.loop_indices: ca.data[li].color = (*c, 1)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.location = piv
    objs.append(ob); tris[name] = len(me.polygons)
total = sum(tris.values())
allv = np.array([tuple(ob.location + v.co) for ob in objs for v in ob.data.vertices])
print("bbox", allv.min(0).round(2), allv.max(0).round(2), "tris", total, "shell tris(quads)", nsh)
bpy.ops.wm.save_as_mainfile(filepath=f"{out}/RiftCrawler.blend")
ec.export_fbx(f"{out}/RiftCrawler.fbx", objs)   # separate named parts, origin = joint
res = {}
for vw in ["front", "side", "back", "tq"]:
    ec.render(vw, f"{out}/mask_{vw}.png", "mask", pers=(vw == "tq"))
    ec.render(vw, f"{out}/shade_{vw}.png", "shade", pers=(vw == "tq"))
    if vw != "tq":
        i, asp = ec.iou(ec.load_mask(f"{out}/mask_{vw}.png"), ec.load_mask(f"{work}/mask_{vw}.png")); res[vw] = [round(float(i), 3), round(float(asp), 3)]
ec.render("hero", f"{out}/shade_hero.png", "shade", res=(1000, 760), pers=True, center=(0, 0, 0.95))
res["tris"] = total; res["parts"] = tris; res["build_seconds"] = round(time.time() - t0, 1)
json.dump(res, open(f"{out}/metrics.json", "w")); print("METRICS", res)
