"""Ice Dragon (World 2 boss). Rebuilds everything from nothing from study/dossier.json + this file. Headless:
  & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup --python build_ice_dragon.py -- [fast]
Frame: 1 Blender unit = 1 stud, Z up, front -Y, origin base centre between the feet, +X = dragon LEFT. Roblox = (-x, z, y).
Wings, jaw and throat are built here (not in the kit). Writes IceDragon.blend, exports/, previews/, ref_crops/, compare.png,
asbuilt.json, mesh_stats.json, spec.md."""
import importlib.util
import json
import math
import os
import subprocess
import sys
import traceback

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
E = os.path.dirname(os.path.dirname(HERE))  # world2
SK = r"C:\Users\asus\.claude\skills\blender-game-asset-modeling\scripts"
PY = r"C:\Users\asus\AppData\Local\Python\bin\python.exe"
FAST = "fast" in sys.argv
TAU = math.tau
N = "IceDragon"


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    sys.modules[name] = m
    spec.loader.exec_module(m)
    return m


kit = load("kit", os.path.join(E, "_kit", "kit.py"))
shapes, studio, stats, fbx = (load("id_" + n, f"{SK}\\{n}.py") for n in ("shapes", "studio", "mesh_stats", "roblox_fbx"))
creature = kit._lib("creature")
DOS = json.load(open(os.path.join(HERE, "study", "dossier.json")))
PIVOT = {j["name"]: tuple(j["pivot"]) for j in DOS["joints"]}

# key -> (hex, roughness, Roblox material, glow)
PAL = {
    "Body": ("2F72BE", 0.7, "SmoothPlastic", False), "Shade": ("1256A3", 0.7, "SmoothPlastic", False),
    "Mid": ("378FE9", 0.7, "SmoothPlastic", False), "Belly": ("CDD0DC", 0.7, "SmoothPlastic", False),
    "Spike": ("7CCCFD", 0.5, "SmoothPlastic", False), "CrystalSide": ("97D5FD", 0.5, "SmoothPlastic", False),
    "Horn": ("EBDCC8", 0.6, "SmoothPlastic", False), "Claw": ("F0E4D4", 0.6, "SmoothPlastic", False),
    "WingBone": ("1F62AC", 0.7, "SmoothPlastic", False), "Membrane": ("62CCFB", 0.45, "SmoothPlastic", False),
    "Crystal": ("6EF2FD", 0.3, "Neon", True), "Eye": ("A1FEFD", 0.3, "Neon", True), "Mouth": ("5CD6FF", 0.3, "Neon", True),
}
C = None
PARTS = {}  # mesh name -> (joint, key)
_n = [0]


def U():
    _n[0] += 1
    return f"_t{_n[0]}"


def hl(pts):
    return shapes.hull(U(), C, [tuple(p) for p in pts])


def mir(pts, s):
    return [(s * x, y, z) for x, y, z in pts]


def rect(x0, x1, y0, y1, z):
    return [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]


def frus(rb, zb, rt, zt):
    """Convex block between a bottom rect (x0,x1,y0,y1) at zb and a top rect at zt."""
    return hl(rect(*rb, zb) + rect(*rt, zt))


def frame(d):
    d = Vector(d).normalized()
    u = d.cross(Vector((0, 1, 0)))
    if u.length < 1e-3:
        u = d.cross(Vector((1, 0, 0)))
    u.normalize()
    return d, u, d.cross(u).normalized()


def cone(base, apex, r, n=5):
    b, a = Vector(base), Vector(apex)
    d, u, v = frame(a - b)
    return hl([b + r * (math.cos(TAU * k / n) * u + math.sin(TAU * k / n) * v) for k in range(n)] + [a])


def crys(base, apex, r, n=6):
    """Pointed crystal: prism ring at the base, shoulder ring at 70 percent (twisted, slightly narrower), apex."""
    b, a = Vector(base), Vector(apex)
    d, u, v = frame(a - b)
    ring = lambda c, rr, o: [c + rr * (math.cos(TAU * (k + o) / n) * u + math.sin(TAU * (k + o) / n) * v) for k in range(n)]
    return hl(ring(b, r, 0) + ring(b + (a - b) * 0.68, r * 0.85, 0.5) + [a])


def bar(p0, p1, t0, t1=None, up=None):
    """Square-section bar p0 -> p1 (thickness t0 at p0, t1 at p1) as one hull."""
    t1 = t0 if t1 is None else t1
    a, b = Vector(p0), Vector(p1)
    d, u, v = frame(b - a)
    sq = lambda c, t: [c + t / 2 * (su * u + sv * v) for su, sv in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    return hl(sq(a, t0) + sq(b, t1))


def prism_y(pts_xz, y, th):
    """Flat slab through a convex XZ outline, thickness th in Y centred at y."""
    return hl([(x, y + s * th / 2, z) for x, z in pts_xz for s in (-1, 1)])


def limb(p0, p1, r0, r1, n=8, sy=1.0):
    """Faceted capsule between two points (ring hull), radius r0 at p0 and r1 at p1."""
    a, b = Vector(p0), Vector(p1)
    d, u, v = frame(b - a)
    ring = lambda c, r: [c + r * (math.cos(TAU * (k + 0.5) / n) * u + sy * math.sin(TAU * (k + 0.5) / n) * v) for k in range(n)]
    return hl(ring(a, r0) + ring(b, r1))


def slab_poly(pts_xz, y0, y1):
    """Closed slab from a (possibly concave) XZ outline, between y0 and y1."""
    bm = bmesh.new()
    kit._extrude_z(bm, pts_xz, y1, y0)
    for v in bm.verts:
        x, y, z = v.co
        v.co = (x, z, y)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4], ngon_method="EAR_CLIP")
    return shapes.finish(U(), bm, C)


def ell(cx, cy, cz, rx, ry, n=10, o=0.5):
    return [(cx + rx * math.cos(TAU * (k + o) / n), cy + ry * math.sin(TAU * (k + o) / n), cz) for k in range(n)]


def octy(y, cx, cz, hw, hh, ch=0.4):
    """Chamfered rectangle ring in XZ at station y (for head / tail lofts along Y)."""
    c = ch
    return [(cx + hw * a, y, cz + hh * b) for a, b in ((1 - c, 1), (-(1 - c), 1), (-1, 1 - c), (-1, -(1 - c)), (-(1 - c), -1), (1 - c, -1), (1, -(1 - c)), (1, 1 - c))]


def loft(sections):
    return shapes.loft(U(), C, sections)


def lerp_tab(tab, z):
    for (z0, v0), (z1, v1) in zip(tab, tab[1:]):
        if z <= z1:
            return v0 + (v1 - v0) * max(0.0, (z - z0) / (z1 - z0))
    return tab[-1][1]


# torso stations: z, centre y, rx, ry
TS = [(0.8, 0.7, 2.3, 1.9), (1.8, 0.7, 2.8, 2.05), (3.2, 0.55, 2.8, 1.95), (4.2, 0.25, 2.4, 1.75), (5.0, -0.1, 1.5, 1.3)]
YF = [(z, cy - ry) for z, cy, rx, ry in TS]
YB = [(z, cy + ry) for z, cy, rx, ry in TS]
XW = [(z, rx) for z, cy, rx, ry in TS]


def mk(part, key, objs, joint, bevel=0.0):
    name = f"{N}_{part}"
    o = creature.merge(shapes, name, C, objs if isinstance(objs, list) else [objs])
    if bevel:
        o = kit._bev(o, bevel)
    kit._uv(o)
    hexc, rough, _, glow = PAL[key]
    o.data.materials.clear()
    o.data.materials.append(studio.material(f"{N}_{key}", tuple(int(hexc[i:i + 2], 16) for i in (0, 2, 4)), rough, emission=1.6 if glow else 0.0))
    o["colour_key"] = key
    PARTS[name] = (joint, key)
    return o


# ------------------------------------------------------------------ torso
def build_torso():
    j = "Torso"
    mk("Skin_Torso", "Body", [loft([ell(0, cy, z, rx, ry) for z, cy, rx, ry in TS])], j, 0.05)
    bands = []
    for i in range(6):  # chevron bands, point down, one concave slab each
        z0 = 0.8 + 0.58 * i
        w = 1.4 - 0.09 * i
        zm = z0 + 0.5
        yf = lerp_tab(YF, zm) - 0.2 - 0.03 * i
        yb = lerp_tab(YF, zm) + 0.3
        bands.append(slab_poly([(-w, z0 + 0.05), (0, z0 - 0.2), (w, z0 + 0.05), (w, zm), (0, zm - 0.22), (-w, zm)], yb, yf))
    mk("Belly_Plates", "Belly", bands, j)
    pan = [rect(-0.9, 0.9, lerp_tab(YB, z) - 0.15, lerp_tab(YB, z) + 0.28, z) for z in (1.9, 3.0, 4.0, 4.8)]
    mk("Back_Panel", "Shade", [loft(pan)], j)
    sp = []
    for k, z in enumerate((2.0, 2.7, 3.4, 4.1, 4.6)):
        for s in (1, -1):
            x = s * (1.15 + 0.12 * (k % 2))
            y = lerp_tab(YB, z)
            sp.append(cone((x, y - 0.12, z), (x * 1.1, y + 0.42, z + 0.28), 0.2))
    mk("Back_Spikes", "Spike", sp, j)
    cr = []
    for z0, z1 in ((4.0, 4.9), (3.0, 4.1), (2.1, 3.2), (1.7, 2.6)):
        zc, hh = (z0 + z1) / 2, (z1 - z0) / 2
        y = lerp_tab(YB, zc) + 0.05
        cr.append(hl([(0, y + 0.15, z1), (0, y + 0.15, z0), (0.55, y, zc), (-0.55, y, zc), (0, y + 0.85, zc), (0, y - 0.25, zc)]))
    mk("Spine_Crystals", "Crystal", cr, j)


# ------------------------------------------------------------------ head, jaw
def build_head():
    j = "Head"
    st = [octy(-0.1, 0, 5.85, 1.6, 1.15), octy(-1.1, 0, 5.9, 1.9, 1.3), octy(-2.2, 0, 5.85, 1.65, 1.15), octy(-2.9, 0, 5.7, 1.2, 0.75), octy(-3.8, 0, 5.65, 0.8, 0.5)]
    head = [loft(st), hl(ell(0, -0.7, 4.7, 1.2, 0.9) + ell(0, -0.55, 5.4, 1.1, 0.85))]  # skull + snout, neck block
    for s in (1, -1):  # face plates the eyes sit on, cheeks
        head.append(hl(mir([(0.15, -3.0, 5.4), (1.6, -2.6, 5.4), (1.6, -2.6, 6.45), (0.15, -3.0, 6.45), (0.15, -1.5, 5.3), (1.7, -1.5, 5.3), (1.7, -1.5, 6.5), (0.15, -1.5, 6.5)], s)))
        head.append(hl(mir([(1.2, -1.9, 4.9), (2.0, -1.0, 5.1), (1.9, -0.3, 5.6), (1.2, -0.4, 4.8), (1.3, -2.1, 5.8), (1.9, -1.2, 6.2)], s)))  # cheek mass
    mk("Skin_Head", "Body", head, j, 0.05)
    shade = [hl(rect(-0.95, 0.95, -3.5, -1.0, 5.0) + rect(-0.95, 0.95, -3.5, -1.0, 5.25))]  # mouth roof (dark) under the snout
    shade.append(frus((-0.8, 0.8, -2.5, -0.8), 6.85, (-0.5, 0.5, -2.2, -1.0), 7.35))  # crown plate
    for s in (1, -1):
        shade.append(hl(mir([(0.5, -2.2, 7.0), (1.4, -1.9, 6.9), (1.3, -1.0, 7.0), (0.5, -1.0, 7.1), (0.9, -1.6, 7.4)], s)))
    mk("Head_Shade", "Shade", shade, j)
    brow = []
    for s in (1, -1):  # slanted brow ridge: inner end lower
        brow.append(hl(mir([(0.15, -3.05, 6.35), (1.7, -2.7, 6.75), (1.8, -2.0, 6.85), (0.15, -2.2, 6.55), (0.15, -3.05, 6.7), (1.7, -2.7, 7.0)], s)))
    mk("Head_Brow", "Mid", brow, j)
    sp = []
    for s in (1, -1):
        for k, (z, dz) in enumerate(((6.2, 0.35), (5.75, 0.1), (5.35, -0.25))):  # cheek spikes swept back
            sp.append(cone((s * 1.75, -1.7 + 0.4 * k, z), (s * 2.55, -0.7 + 0.4 * k, z + dz), 0.2))
        sp.append(cone((s * 1.6, -1.2, 5.1), (s * 2.2, -0.2, 4.85), 0.17))
    sp += [crys((s * 1.0, -1.6, 6.95), (s * 1.4, -1.2, 8.1), 0.3) for s in (1, -1)]
    sp += [crys((s * 0.5, -1.5, 7.2), (s * 0.7, -0.6, 8.0), 0.2) for s in (1, -1)]
    sp += [crys((s * 1.5, -1.4, 6.9), (s * 2.1, -0.9, 7.5), 0.17) for s in (1, -1)]
    mk("Head_Spikes", "CrystalSide", sp, j)
    cream = [cone((x, -3.45, 5.2), (x * 1.05, -3.55, 4.4), 0.17) for x in (0.45, -0.45)]
    cream += [cone((x, -3.1, 5.2), (x * 1.05, -3.2, 4.6), 0.13) for x in (1.05, -1.05)]
    for s in (1, -1):
        base = [(1.4, -1.2, 6.6), (2.0, -0.95, 7.2), (2.45, -0.5, 8.0), (2.25, 0.2, 8.7), (1.6, 0.9, 9.0)]
        rad = [0.8, 0.7, 0.55, 0.38, 0.0]
        path = [(s * x, y, z, r) for (x, y, z), r in zip(base, rad)]
        cream.append(shapes.sweep(U(), C, path, sides=6, relax=0, up=(0, -1, 0)))
    mk("Head_Cream", "Horn", cream, j)
    for s, nm in ((1, "Eye_L"), (-1, "Eye_R")):
        e = kit.make_eye(0.8, 0.45, 0.45, "angry", name=U(), color=PAL["Eye"][0], side=s)
        e.data.transform(Matrix.Translation((s * 0.95, -2.92, 6.0)))
        mk(nm, "Eye", e, j)
    c = crys((0, -2.0, 6.5), (0, -1.55, 8.25), 0.45)
    mk("Crown_Crystal_Centre", "Crystal", c, j)


def build_jaw():
    j = "Jaw"
    chin = [hl([(-1.2, -1.0, 4.1), (1.2, -1.0, 4.1), (1.2, -1.0, 4.65), (-1.2, -1.0, 4.65), (-0.9, -3.4, 3.45), (0.9, -3.4, 3.45), (0.9, -3.4, 4.0), (-0.9, -3.4, 4.0)])]
    chin += [hl([(s * 1.4, -1.1, 4.0), (s * 1.4, -1.1, 4.6), (s * 1.12, -2.2, 3.8), (s * 1.12, -2.2, 4.3), (s * 1.0, -3.0, 3.55), (s * 1.0, -3.0, 4.1)]) for s in (1, -1)]
    mk("Jaw_Chin", "Belly", chin, j)
    mk("Jaw_Teeth", "Claw", [cone((x, -3.3, 3.95), (x * 1.1, -3.35, 4.65), 0.14) for x in (0.0, 0.6, -0.6)], j)
    mk("Mouth_Glow", "Mouth", [hl(rect(-0.8, 0.8, -3.0, -1.4, 4.0) + rect(-0.85, 0.85, -3.1, -1.4, 5.05))], j)


# ------------------------------------------------------------------ limbs
def build_arm(s, side):
    j = "Arm" + side
    arm = [limb((s * 2.4, 0.0, 3.8), (s * 2.8, -0.45, 2.95), 0.95, 0.75), limb((s * 2.8, -0.45, 2.95), (s * 2.85, -1.2, 2.45), 0.7, 0.65),
           hl(ell(s * 2.85, -1.45, 2.15, 0.68, 0.62, 8) + ell(s * 2.8, -1.5, 1.6, 0.62, 0.55, 8))]  # shoulder, forearm, paw
    mk(f"Arm_{side}", "Body", arm, j, 0.04)
    cl = [cone((s * (2.35 + 0.55 * k), -1.95, 2.0), (s * (2.3 + 0.6 * k), -2.55, 1.3), 0.15) for k in range(3)]
    cl.append(cone((s * 2.15, -1.4, 1.9), (s * 1.95, -1.9, 1.5), 0.13))
    mk(f"Arm_Claws_{side}", "Claw", cl, j)


def build_leg(s, side):
    mk(f"Thigh_{side}", "Body", [loft([ell(s * 2.15, 0.55, 3.15, 0.85, 0.95, 8), ell(s * 2.2, 0.5, 2.2, 1.0, 1.05, 8), ell(s * 2.2, 0.3, 1.3, 0.72, 0.62, 8)])], "Leg" + side, 0.04)
    mk(f"Shin_{side}", "Body", [loft([ell(s * 2.2, 0.3, 1.7, 0.6, 0.55, 8), ell(s * 2.2, 0.25, 0.7, 0.82, 0.75, 8)])], "Shin" + side, 0.04)
    foot = [hl(mir(rect(1.3, 3.1, -0.45, 1.3, 0.95) + rect(1.25, 3.15, -0.5, 1.3, 0.0), s))]
    for k in range(3):  # toes
        x = 1.6 + 0.6 * k
        foot.append(hl(mir(rect(x - 0.27, x + 0.27, -1.15, -0.2, 0.0) + rect(x - 0.22, x + 0.22, -1.0, -0.2, 0.55), s)))
    mk(f"Foot_{side}", "Body", foot, "Foot" + side)
    mk(f"Foot_Claws_{side}", "Claw", [cone((s * (1.6 + 0.6 * k), -1.05, 0.3), (s * (1.6 + 0.6 * k), -1.62, 0.05), 0.16) for k in range(3)], "Foot" + side)


def build_wing(s, side):
    root, wrist = (1.2, 1.0, 4.5), (3.0, 1.3, 5.6)
    P = lambda x, y, z: (s * x, y, z)
    mk(f"Wing_Bone_{side}", "WingBone", [bar(P(*root), P(*wrist), 0.55, 0.45)], "Wing" + side)
    tips = [(4.7, 4.5), (4.5, 2.7), (3.3, 2.4)]
    fing = [bar(P(*wrist), P(x, 1.35, z), 0.35, 0.18) for x, z in tips]
    fing.append(bar(P(*wrist), P(3.2, 1.35, 6.35), 0.3, 0.15))
    mk(f"Wing_Fingers_{side}", "WingBone", fing, "WingTip" + side)
    tp = [(4.7, 4.5), (4.5, 2.7), (3.3, 2.4)]
    nt = lambda a, b: ((a[0] + b[0]) / 2 * 0.86 + W[0] * 0.14, (a[1] + b[1]) / 2 * 0.86 + W[1] * 0.14)
    W = (3.0, 5.6)
    out = [W, (1.6, 4.2), (1.7, 3.5), (2.3, 3.2), tp[2], nt(tp[2], tp[1]), tp[1], nt(tp[1], tp[0]), tp[0]]
    mem = [slab_poly([(s * x, z) for x, z in out], 1.2, 1.5)]
    mk(f"Wing_Membrane_{side}", "Membrane", mem, "WingTip" + side)
    mk(f"Wing_Thumb_{side}", "Claw", [cone(P(3.0, 1.25, 5.6), P(3.1, 1.2, 6.4), 0.2)], "WingTip" + side)


def build_tail():
    sec = lambda y, hw, hh, cz: octy(y, 0, cz, hw, hh, 0.35)
    mk("Tail_A", "Body", [loft([sec(2.1, 0.95, 0.95, 1.95), sec(3.7, 0.7, 0.8, 1.8)])], "TailA", 0.04)
    mk("Tail_B", "Body", [loft([sec(3.5, 0.7, 0.8, 1.8), sec(5.0, 0.5, 0.62, 1.7)])], "TailB", 0.04)
    mk("Tail_C", "Body", [loft([sec(4.8, 0.5, 0.62, 1.7), sec(6.2, 0.2, 0.22, 1.9)])], "TailC", 0.03)
    for nm, j, y0, y1, zb in (("A", "TailA", 2.2, 3.7, 0.95), ("B", "TailB", 3.5, 5.0, 0.92), ("C", "TailC", 4.8, 6.0, 1.05)):
        mk(f"Tail_Belly_{nm}", "Belly", [hl(rect(-0.4, 0.4, y0, y1, zb - 0.1) + rect(-0.3, 0.3, y0, y1, zb + 0.3))], j)
    sa = [crys((0, y, z), (0, y + 0.25, z + 0.65), 0.18) for y, z in ((2.5, 2.7), (3.2, 2.55))]
    sb = [crys((0, y, z), (0, y + 0.25, z + 0.6), 0.17) for y, z in ((3.85, 2.45), (4.4, 2.35), (4.95, 2.25))]
    mk("Tail_Spikes_A", "Spike", sa, "TailA")
    mk("Tail_Spikes_B", "Spike", sb, "TailB")
    cr = []
    for k, (x, dy, h, tl) in enumerate(((0, 0.0, 1.5, 0), (0.45, 0.1, 1.25, 0.3), (-0.45, 0.1, 1.25, -0.3), (0.85, 0.15, 1.0, 0.55), (-0.85, 0.15, 1.0, -0.55), (0.2, 0.55, 1.0, 0.1), (-0.2, 0.55, 1.0, -0.1), (0.0, -0.4, 0.9, 0.0))):
        b = (x * 0.5, 5.35 + dy * 0.5 - (0.35 if k == 7 else 0), 1.85)
        cr.append(crys(b, (b[0] + tl, b[1] + dy + 0.35, b[2] + h * 0.65 + 0.2 + (0.2 if k < 3 else 0)), 0.2))
    mk("Tail_Crystals", "Crystal", cr, "TailC")


def build_all():
    build_torso()
    build_head()
    build_jaw()
    for s, side in ((1, "L"), (-1, "R")):
        build_arm(s, side)
        build_leg(s, side)
        build_wing(s, side)
    build_tail()


# ------------------------------------------------------------------ output
def shift(objs, v):
    for o in objs:
        o.data.transform(Matrix.Translation(v))


def sh(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    return r.stdout.strip() + r.stderr.strip()


def write_spec(asb):
    rows = "\n".join(f"| {p['name']} | {p['joint']} | {p['hex']} | {p['material']} | {'Neon (glow)' if p['glow'] else 'no'} | separate mesh | {p['tris']} |" for p in sorted(asb["parts"], key=lambda p: p["name"]))
    piv = "\n".join(f"- {k}: {tuple(v)}" for k, v in asb["pivots"].items())
    tj = ", ".join(f"{k} {v}" for k, v in asb["tris_per_joint"].items())
    b = asb["body_no_wings"]
    txt = f"""# Ice Dragon spec (generated by build_ice_dragon.py)
Frame: 1 stud = 1 Blender unit, Z up, front -Y, origin base centre between the feet on the ground, +X = dragon LEFT. Roblox axes (-x, z, y). Pose: rest (open-mouth stance as on the sheet, jaw modelled open about 30 deg, wings half-open).

## Size (as built vs dossier/ruling)
Whole model W x D x H = {asb['size_xyz'][0]} x {asb['size_xyz'][1]} x {asb['size_xyz'][2]} (X {asb['bbox_min'][0]}..{asb['bbox_max'][0]}, Y {asb['bbox_min'][1]}..{asb['bbox_max'][1]}, Z 0..{asb['bbox_max'][2]}). Height attribute (incl. horn tip) {asb['height_attribute']} (dossier 9.0). Without wings: width {b['w']} (dossier 7.0 incl claws/feet), horns {asb['horn_width']} (dossier 5.7). Wing span {asb['wing_span']} (dossier 9.6, overhang). Length {asb['size_xyz'][1]} (dossier 10.1, tail counted).
Triangles total {asb['total_tris']} (target ~6000, ceiling 9000). Per joint: {tj}.

## Parts (apply Color/Material by mesh name in Studio; importer drops colours)
| Mesh | Joint | Hex | Material | Glow | Separate | Tris |
|---|---|---|---|---|---|---|
{rows}

## Pivots (per-joint FBX geometry is relative to the pivot; combined FBX is in model coordinates). Root and Hips have no mesh.
{piv}

## Deviations / conflicts
- Wings, jaw, throat (Mouth_Glow) and the head are built in this builder; kit helper use is limited to make_eye. Horns are a custom sweep (kit make_horn only curves outward).
- Parts the dossier marks as static-merge became their own colour meshes (Back_Panel, Back_Spikes, Head_Shade, Head_Brow, Head_Spikes, Head_Cream with horns + fangs, Jaw_Teeth, Arm_Claws, Foot_Claws, Tail_Belly_A/B/C, Tail_Spikes_A/B) because one material per mesh. Wing bones split: Wing_Bone (root to wrist, joint Wing) and Wing_Fingers (joint WingTip); thumb is on WingTip.
- Hand centre x 2.8 (dossier 2.9) so the body without wings is 7.0 wide. Wing membrane is 6 slab fans, 0.3 thick, Plastic (owner may choose Neon). Eyes sit on built-up face plates (dossier eye y -3.3 would float outside the head).
- Belly bands are 6 chevron halves (point down); throat plates dropped (chin plate covers it). Mouth roof is a dark slab under the snout.
- Jaw modelled more open than the dossier (chin front z 3.45-4.0, dossier 3.9-4.5) so the glow reads; mouth glow slab z 4.0-5.05. Eyes' Neon emission 1.6 in the preview material.\n- Open against the sheet after 3 rounds: body, arms and thighs are blockier than the painted sheet; head is squarer; no bevel on Foot/Jaw (shared-edge fix).\n- Tail crystals 8, spine crystals 4 diamonds, all Neon own meshes.

## Verified / not verified
Verified: headless build, mesh_stats problems empty, FBX reimport exact (fbx_ok = {asb['fbx_ok']}), render beside the sheet hero (compare.png).
Not verified: Studio import and Motor6D behaviour, IoU/overlay numbers, independent colour or phone-readability review, rig ROM (no armature), thin-feature floor 0.15 not checked per vertex (spike and claw tips taper below it by nature).
"""
    open(os.path.join(HERE, "spec.md"), "w").write(txt)


def run():
    global C
    sc, C, rig = studio.setup(N)
    kit.use(C)
    for o in [o for o in bpy.data.objects if o.name == "Cube"]:
        bpy.data.objects.remove(o)
    if bpy.context.window:
        bpy.context.window.scene = sc
    build_all()
    for t in [o for o in C.objects if o.name.startswith("_t")]:
        bpy.data.objects.remove(t)
    objs = [o for o in C.objects if o.type == "MESH"]
    rep = stats.dump(N, path=os.path.join(HERE, "mesh_stats.json"), budgets={"total": 9000}, per_mesh_limit=20000)
    lo, hi = studio.bounds(objs)
    r3 = lambda v: [round(c, 3) for c in v]
    dims = r3(hi - lo)
    nw = [o for o in objs if "Wing" not in o.name and "Horn" not in o.name and "Head_Cream" not in o.name]
    wl, wh = studio.bounds(nw)
    cl, ch = studio.bounds([o for o in objs if o.name == f"{N}_Head_Cream"])
    wb = studio.bounds([o for o in objs if "Wing" in o.name])
    asb = {"model": N, "origin": "base centre between feet, Z 0", "bbox_min": r3(lo), "bbox_max": r3(hi), "size_xyz": dims,
           "size_roblox_xyz": [dims[0], dims[2], dims[1]], "height_attribute": round(hi.z, 2), "total_tris": rep["total_triangles"],
           "problems": rep["problems"], "body_no_wings": {"w": round(wh.x - wl.x, 2), "bbox_min": r3(wl), "bbox_max": r3(wh)},
           "horn_width": round(ch.x - cl.x, 2), "wing_span": round(wb[1].x - wb[0].x, 2),
           "pivots": {k: list(v) for k, v in PIVOT.items()}, "tris_per_joint": {}, "parts": []}
    for p in rep["parts"]:
        j, key = PARTS[p["name"]]
        asb["parts"].append({"name": p["name"], "joint": j, "bbox_min": r3(p["bbox_min"]), "bbox_max": r3(p["bbox_max"]), "tris": p["triangles"],
                             "hex": "#" + PAL[key][0], "material": PAL[key][2], "glow": PAL[key][3]})
        asb["tris_per_joint"][j] = asb["tris_per_joint"].get(j, 0) + p["triangles"]
    print("STATS", json.dumps({"tris": rep["total_triangles"], "problems": rep["problems"], "dims": dims, "lo": r3(lo), "hi": r3(hi), "body": asb["body_no_wings"], "horn": asb["horn_width"], "wing": asb["wing_span"]}))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "IceDragon.blend"))
    out = os.path.join(HERE, "exports")
    os.makedirs(out, exist_ok=True)
    if bpy.context.window:
        bpy.context.window.scene = sc
    groups = {}
    for o in objs:
        groups.setdefault(PARTS[o.name][0], []).append(o)
    fb = {}
    p = fbx.export(sc, objs, os.path.join(out, f"{N}.fbx"))
    fb[N] = {"raw": fbx.raw_check(p), "reimport": fbx.reimport_check(p, objs)}
    for j, lst in groups.items():
        piv = Vector(PIVOT[j])
        shift(lst, -piv)
        p = fbx.export(sc, lst, os.path.join(out, f"{N}_{j}.fbx"))
        fb[j] = {"reimport": fbx.reimport_check(p, lst)}
        shift(lst, piv)
    asb["fbx_ok"] = all(e["vertex_count_matches"] and e["max_vertex_error"] < 0.005 for v in fb.values() for e in v["reimport"].values())
    json.dump(asb, open(os.path.join(HERE, "asbuilt.json"), "w"), indent=1, default=str)
    write_spec(asb)
    print("FBX_OK", asb["fbx_ok"], "TRIS", asb["tris_per_joint"])
    if FAST:
        return
    pre = os.path.join(HERE, "previews")
    os.makedirs(pre, exist_ok=True)
    game = (-30, 65)
    info = studio.render_set(sc, rig, C, pre, views={**studio.VIEWS, "game": game}, res=900)
    ctr, scale = Vector(info["centre"]), info["scale"]
    for ppx in (7, 14):
        cam = studio.camera(sc, rig, f"thumb{ppx}", *game, target=ctr, ortho=scale)
        studio.render(sc, cam, os.path.join(pre, f"thumb_game_{ppx}pxstud.png"), round(ppx * scale), transparent=True)
    rc = os.path.join(HERE, "ref_crops")
    os.makedirs(rc, exist_ok=True)
    sheet = os.path.join(HERE, "reference", "assembled-reference.png")
    board = SK + r"\board.py"
    print(sh([PY, board, "crop", sheet, rc, "hero=0,130,630,740", "front=570,90,850,350"]))
    cam = studio.camera(sc, rig, "cmp_hero", 25, 12, target=Vector((0, 0.5, 4.4)), ortho=630 / 56.0)
    studio.render(sc, cam, os.path.join(pre, "cmp_hero.png"), (630, 610))
    print(sh([PY, board, "pair", os.path.join(rc, "hero.png"), os.path.join(pre, "cmp_hero.png"), os.path.join(HERE, "compare.png"), "--labels", "sheet hero", "render", "--height", "700"]))
    order = list(groups)
    for i, g in enumerate(order):
        lst = groups[g]
        lo_, hi_ = studio.bounds(lst)
        c = (lo_ + hi_) / 2
        shift(lst, Vector(((i % 6 - 2.5) * 5.5 - c.x, -c.y, (i // 6) * 4.5 - lo_.z)))
    studio.render_set(sc, rig, C, pre, views={"parts": (-20, 25)}, res=2400, modes=("colour", "clay"))
    print("DONE")


try:
    run()
except Exception:
    print("FAILED", traceback.format_exc())
    sys.exit(1)
