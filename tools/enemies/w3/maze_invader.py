"""W3N2 Maze Invader, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3N2_MazeInvader.png.
10 units tall with the antennae, front -Y, feet at Z 0 (36.7 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "MazeInvader"
PAL = {
    "sky": "7FD0DE", "sky2": "65B9CA", "sky3": "4C9DB2", "navy": "222A78", "navy2": "191F5C", "lip": "3F9FB2", "lip2": "2F8297", "mouth": "15184A", "tooth": "F4F2F4", "tooth2": "D5D3DC",
    "mag": "B3269F", "mag2": "861A78", "glow": "FF7BF0",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.15, 3.5), (0, 0.15, 4.1)),
    "Chest": ("Hips", (0, 0.15, 4.1), (0, 0.2, 6.6)),
    "Head": ("Chest", (0, 0.1, 6.6), (0, 0.1, 9.0)),
    "Jaw": ("Head", (0, -0.3, 6.6), (0, -1.5, 6.0)),
    "Ant_L": ("Head", (0.42, 0.1, 8.85), (1.2, 0.0, 9.55)),
    "Ant_R": ("Head", (-0.7, 0.1, 8.35), (-1.7, 0.0, 8.42)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (2.1 * _s, 0.2, 6.0), (2.72 * _s, 0.22, 4.4)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (2.72 * _s, 0.22, 4.4), (2.92 * _s, -0.15, 3.15)),
        f"Hand_{_n}": (f"Forearm_{_n}", (2.92 * _s, -0.15, 3.15), (2.9 * _s, -0.2, 2.3)),
        f"Thigh_{_n}": ("Hips", (0.6 * _s, 0.15, 3.4), (1.05 * _s, -0.02, 2.1)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.05 * _s, -0.02, 2.1), (1.42 * _s, 0.18, 0.75)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.42 * _s, 0.18, 0.75), (1.55 * _s, -1.0, 0.25)),
    })


def stripes(m, rows, w, colors, s, n=8):
    """A tube of upright rings (z, cx, cy, rx, ry) painted ring by ring; the bands dip in front like the sheet's chevrons."""
    dip = [-0.17, 0.0, 0.12, 0.0, -0.1, 0.0, 0.12, 0.0]
    loops = [[mx((p.x, p.y, p.z + (dip[k] if 0 < i < len(rows) - 1 else 0)), s) for k, p in enumerate(ring(z, rx, ry, ry, n, 0.85, cx, cy))] for i, (z, cx, cy, rx, ry) in enumerate(rows)]
    shade = {"sky": ("sky", "sky2", "sky3"), "navy": ("navy", "navy", "navy2")}
    m.loft(loops, colors[0], w, colors=lambda i, k: shade[colors[i]][0 if k in (0, 7) else 1 if k in (1, 2, 6) else 2])


def head(m, g):
    f0 = len(m.f)
    rows = [(5.95, 0.85, 0.7, 0.9), (6.9, 1.14, 1.05, 1.14), (7.6, 1.02, 0.98, 1.08), (8.9, 0.66, 0.66, 0.8), (9.06, 0.45, 0.4, 0.5)]
    m.loft([ring(z, rx, f, b, 8, 0.62, 0, 0.1) for z, rx, f, b in rows], "sky", "Head", colors=lambda i, k: "sky" if k in (0, 7) or i == 3 else "sky2" if k in (1, 2, 5, 6) else "sky3")
    skin = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        for q in ([(0.13, 7.35), (0.13, 8.66), (0.58, 8.66)], [(0.39, 7.35), (0.39, 8.38), (0.68, 8.36)], [(0.66, 7.35), (0.66, 8.08), (0.78, 8.07)]):
            m.decal(skin, side(band(q, 0.07)), 0.035, "navy", "Head")
        for z, y in ((8.64, 0.52), (8.33, 0.62), (8.02, 0.7), (7.7, 0.78)):  # they run on round the sides
            q = band([(-y, z), (0.1, z - 0.05), (y + 0.1, z - 0.2)], 0.075)
            m.decal(skin, side(q), 0.035, "navy", "Head", view=(s, 0, 0))
        m.decal(skin, side(band([(0.0, 7.5), (0.42, 7.5), (0.42, 6.75)], 0.07)), 0.035, "navy", "Head", view=(0, 1, 0))
    for z, x in ((8.5, 0.46), (8.18, 0.54), (7.84, 0.6)):
        m.decal(skin, [(-x, z - 0.07), (x, z - 0.07), (x, z + 0.07), (-x, z + 0.07)], 0.035, "navy", "Head", view=(0, 1, 0))
    # muzzle: a deep lip round the open mouth
    up = [(1.3, 6.86), (1.04, 7.3), (0.0, 7.5), (-1.04, 7.3), (-1.3, 6.86)]
    lo = [(1.32, 6.7), (0.98, 6.1), (0, 5.68), (-0.98, 6.1), (-1.32, 6.7)]
    for pts, bone, tint in ((up, "Head", 0), (lo, "Jaw", 1)):
        out = [(x, y, z) for (x, z), y in zip(pts, (-1.24, -1.46, -1.58, -1.46, -1.24))]
        m.limb(out, [(0.13, 0.3), (0.18, 0.34), (0.2, 0.36), (0.18, 0.34), (0.13, 0.3)], "lip", bone, up=(0, -1, 0), n=6, colors=lambda i, k: "lip" if k in (0, 1) else "lip2")
    m.loft([[(x * k, y, 6.6 + (z - 6.6) * k) for x, z in up + lo[::-1]] for y, k in ((-0.25, 0.86), (-1.26, 1.0))], "mouth", {"Head": 0.5, "Jaw": 0.5}, colors=lambda i, k: "lip2")
    for i in range(6):
        x = (i - 2.5) * 0.27
        tooth = lambda z0, z1, y, bone: m.loft([[(x + dx, y + d, z + tilt) for dx, d, tilt in ((-0.115, -0.14, 0), (0.115, -0.14, 0), (0.115, 0.14, 0), (-0.115, 0.14, 0))] for z in (z0, z1)], "tooth", bone, colors=lambda a, k: "tooth" if k == 0 else "tooth2")
        a = abs(x)
        tooth(6.9 - 0.12 * a, 7.32 - 0.12 * a, -1.5 + 0.25 * a, "Head")
        tooth(5.8 + 0.42 * a, 6.17 + 0.42 * a, -1.52 + 0.25 * a, "Jaw")
    # antennae: a stalk and a slice-shaped dish
    for bone, a, b, c, r in (("Ant_L", (0.36, 0.1, 8.78), (0.8, 0.02, 9.2), (1.22, -0.08, 9.55), 0.63), ("Ant_R", (-0.62, 0.05, 8.3), (-1.2, 0.0, 8.42), (-1.72, -0.08, 8.45), 0.52)):
        m.limb([a, b, c], [(0.2, 0.2), (0.1, 0.1), (0.1, 0.1)], "sky", [{"Head": 0.6, bone: 0.4}, bone, bone], n=5, colors=lambda i, k: "sky" if k in (1, 2) else "sky2")
        n = V((0.28 if c[0] > 0 else -0.2, -0.66, 0.72)).normalized()
        v = (V((0, 0, 1)) - n * n.z).normalized()
        u = v.cross(n)
        disc = lambda k, h: [V(c) + u * x * k + v * y * k + n * h for x, y in oval(0, 0, r, r, 10)]
        m.loft([disc(0.8, -0.06), disc(1.0, 0.0), disc(1.0, 0.12), disc(0.86, 0.17), disc(0.84, 0.12)], "mag2", bone, colors=lambda i, k: "mag" if i in (1, 2) else "mag2")
        g.loft([disc(0.86, 0.1), disc(0.85, 0.14)], "glow", bone)
        for q in range(3):
            t = math.pi * q / 3 + 0.3
            e = V((math.cos(t), math.sin(t))) * r * 0.86
            m.stroke([(-e.x, -e.y), (e.x, e.y)], (V(c) + n * 0.145, u, v, n), 0.028, 0.02, "mag", bone)


def trunk(m):
    C, H = "Chest", "Hips"
    f0 = len(m.f)
    rows = [(6.85, 1.1, 0.8, 1.1, C), (6.55, 1.8, 1.1, 1.62, C), (5.6, 1.98, 1.42, 1.72, C), (4.6, 1.42, 1.3, 1.25, C), (3.85, 0.72, 0.85, 0.75, {C: 0.5, H: 0.5}), (3.6, 0.5, 0.6, 0.5, H)]
    m.loft([ring(z, rx, f, b, 12, 0.85, 0, 0.1) for z, rx, f, b, _ in rows], "sky", [r[4] for r in rows], colors=lambda i, k: "sky" if k in (0, 1, 11, 10) or i == 0 else "sky2" if k in (2, 3, 9, 8) else "sky3")
    skin = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        for q in ([(0.14, 3.95), (0.14, 5.45), (0.9, 6.25), (1.05, 6.6)], [(0.42, 4.05), (0.42, 5.15), (0.95, 5.66), (1.5, 5.1), (1.28, 4.62)], [(0.72, 4.3), (0.72, 4.98), (0.95, 5.2), (1.14, 4.98), (1.02, 4.55)], [(1.35, 6.55), (1.5, 6.1), (1.85, 5.75)]):
            m.decal(skin, side(band(q, 0.115)), 0.035, "navy", C)
        for q in ([(0.34, 6.6), (0.34, 6.02), (1.1, 6.02), (1.4, 6.5)], [(0.14, 4.1), (0.14, 5.55), (1.1, 5.55), (1.65, 6.05)], [(0.5, 4.2), (0.5, 5.08), (1.2, 5.08), (1.75, 5.55)]):
            m.decal(skin, side(band(q, 0.1)), 0.035, "navy", C, view=(0, 1, 0))
    # pelvis: a wedge with the bars running down to the crotch
    f1 = len(m.f)
    m.loft([ring(z, rx, f, b, 8, 0.8, 0, 0.12) for z, rx, f, b in ((4.05, 0.62, 0.62, 0.6), (3.85, 1.02, 0.86, 0.85), (3.3, 0.92, 0.84, 0.82), (2.85, 0.36, 0.5, 0.5))], "sky", H, colors=lambda i, k: "sky" if k in (0, 7) else "sky2")
    low = m.surface(f1)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        for v in ((0, -1, 0), (0, 1, 0)):
            m.decal(low, side(band([(0.12, 2.95), (0.12, 3.8)], 0.07)), 0.035, "navy", H, view=v)
            m.decal(low, side(band([(0.38, 3.05), (0.38, 3.4), (0.76, 3.76)], 0.09)), 0.035, "navy", H, view=v)


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        # shoulder block, cut like a gem
        sec = lambda x, z0, z1, y0, y1, c=0.3: P((x, -y0 * 0.6, z0), (x, -y0, lerp(z0, z1, 0.45)), (x, -y0 * 0.7, z1), (x, y1 * 0.7, z1 + 0.03), (x, y1, lerp(z0, z1, 0.45)), (x, y1 * 0.6, z0))
        w = {"Chest": 0.45, UA: 0.55}
        m.loft([sec(1.2, 5.5, 6.7, 0.8, 1.2), sec(1.65, 5.25, 6.98, 1.1, 1.45), sec(2.45, 5.1, 7.05, 1.12, 1.3), sec(3.35, 6.12, 6.82, 0.42, 0.5)], "sky", [{"Chest": 0.8, UA: 0.2}, w, w, w], colors=lambda i, k: "navy" if i == 0 else "sky" if k in (1, 2) else "sky2" if k in (0, 3) else "sky3")
        # banded arm
        stripes(m, [(5.6, 2.35, 0.2, 0.5, 0.6), (5.2, 2.48, 0.2, 0.66, 0.74), (4.85, 2.6, 0.21, 0.66, 0.74), (4.5, 2.7, 0.21, 0.66, 0.72), (4.18, 2.78, 0.15, 0.66, 0.7), (3.86, 2.84, 0.06, 0.64, 0.68), (3.54, 2.88, -0.04, 0.6, 0.66), (3.1, 2.92, -0.15, 0.5, 0.62)],
                [UA, UA, UA, {UA: 0.6, FA: 0.4}, {UA: 0.35, FA: 0.65}, FA, FA, {FA: 0.4, HA: 0.6}], ["navy", "sky", "navy", "sky", "navy", "sky", "sky"], s)
        for y in (-0.72, -0.36, 0.0, 0.36):
            m.limb(P((2.92, y, 3.3), (3.12, y * 0.97 - 0.05, 2.55), (2.9, y * 0.95 - 0.06, 1.98), (2.4, y * 0.92 - 0.06, 1.86), (2.12, y * 0.9 - 0.06, 2.12)), [(0.32, 0.26), (0.37, 0.26), (0.37, 0.26), (0.32, 0.25), (0.2, 0.2)], "sky", HA, up=(0, -1, 0), n=4, rot=math.pi / 4,
                   colors=lambda i, k: "sky" if k in (0, 1) else "sky3")
        m.limb(P((2.62, -0.55, 3.2), (2.18, -0.95, 2.95), (1.95, -0.92, 2.52)), [(0.28, 0.28), (0.27, 0.27), (0.18, 0.2)], "sky", HA, up=(0, -1, 0), n=5)
        # banded leg that widens to the ankle
        stripes(m, [(3.75, 0.55, 0.15, 0.36, 0.5), (3.3, 0.68, 0.12, 0.56, 0.66), (2.62, 0.9, 0.03, 0.64, 0.7), (2.0, 1.08, 0.0, 0.66, 0.7), (1.28, 1.28, 0.1, 0.78, 0.8), (1.02, 1.35, 0.14, 0.84, 0.86), (0.55, 1.45, 0.18, 0.96, 0.98)],
                [{"Hips": 0.7, TH: 0.3}, TH, {TH: 0.8, SH: 0.2}, {TH: 0.45, SH: 0.55}, SH, {SH: 0.7, FO: 0.3}, FO], ["sky", "sky", "navy", "sky", "navy", "sky"], s)
        cx = lambda y: 1.5 - 0.08 * (y - 0.1)
        blk = lambda y, w, z1, k=0.86: P((cx(y) - w, y, 0), (cx(y) + w, y, 0), (cx(y) + w * k, y, z1), (cx(y) - w * k, y, z1))
        m.loft([blk(1.3, 0.86, 0.64), blk(0.1, 1.04, 0.66), blk(-0.75, 1.02, 0.62), blk(-1.25, 0.86, 0.46)], "navy", FO, colors=lambda i, k: "navy" if k == 2 else "navy2" if k != 3 else "navy")
        m.loft([blk(-0.2, 0.62, 1.12, 0.6), blk(-0.72, 0.62, 0.96, 0.62), blk(-1.12, 0.52, 0.56, 0.7)], "sky", FO, colors=lambda i, k: "sky" if k == 2 else "sky2")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
