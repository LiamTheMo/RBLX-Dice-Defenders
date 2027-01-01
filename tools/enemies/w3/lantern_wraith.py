"""W3E3 Lantern Wraith, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3E3_LanternWraith.png.
10 units tall with the hat knob, front -Y, the tip of the tail at Z 0 (41 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "LanternWraith"
PAL = {
    "robe": "3A2C5C", "robe2": "2D2149", "robe3": "211838", "hat": "332650", "hat2": "281D41", "hat3": "1C1430", "hair": "5A3A96", "hair2": "452B78",
    "bone": "EEE5D4", "bone2": "CFC3AE", "bone3": "A99C88", "ink": "231A2E", "sash": "A02347", "sash2": "7B1836", "gold": "E9AC3C", "gold2": "BC8226",
    "tail": "BFA4EC", "tail2": "A386D8", "tail3": "8768BE", "bars": "2A1A2C", "glow": "FF9A1F",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0, 4.4), (0, 0, 5.4)),
    "Chest": ("Hips", (0, 0, 5.4), (0, 0, 7.3)),
    "Head": ("Chest", (0, -0.1, 7.4), (0, -0.1, 8.7)),
    "Hat": ("Head", (0, 0.1, 8.6), (0, 0.1, 9.8)),
    "HairL": ("Head", (0.85, 0, 8.3), (0.85, 0, 6.4)),
    "HairR": ("Head", (-0.85, 0, 8.3), (-0.85, 0, 6.4)),
    "Tags": ("Hips", (0.2, -0.85, 4.95), (0.2, -0.95, 4.0)),
    "Skirt": ("Hips", (0, 0, 4.4), (0, 0, 2.6)),
    "Tail1": ("Hips", (0, 0, 3.5), (0.1, 0, 2.2)),
    "Tail2": ("Tail1", (0.1, 0, 2.2), (0.1, 0, 1.2)),
    "Tail3": ("Tail2", (0.1, 0, 1.2), (0, 0, 0)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (0.85 * _s, 0.05, 7.05), (1.72 * _s, 0.12, 5.6)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (1.72 * _s, 0.12, 5.6), (2.25 * _s, -0.12, 4.35)),
        f"Hand_{_n}": (f"Forearm_{_n}", (2.25 * _s, -0.12, 4.35), (2.45 * _s, -0.2, 3.2)),
    })


def eaves(m, rim, z_mid, k_mid, mid_c, top, under, bone, cols):
    """A roof with turned-up corners: rim = half outline front to back, mirrored; top = ring above; under = height of the inner floor."""
    rim = [V(p) for p in rim] + [V((-x, y, z)) for x, y, z in reversed(rim[1:-1])]
    c = V(mid_c) + V((0, 0, rim[0].z))
    mid = [V((c.x + (p.x - c.x) * k_mid, c.y + (p.y - c.y) * k_mid, z_mid)) for p in rim]
    far = max(p.x for p in rim)
    corner = lambda p: abs(p.x) > far - 0.01 or (p.x == 0 and p.y > 1)  # the turned-up corners end in a point
    low = [c + (p - c) * 0.93 + V((0, 0, -0.03 - (p.z - c.z) * 0.07)) if corner(p) else p - V((0, 0, 0.2)) for p in rim]
    inner = [V((c.x + (p.x - c.x) * 0.55, c.y + (p.y - c.y) * 0.55, under)) for p in rim]
    m.loft([inner, low, rim, mid] + top(len(rim)), cols[2], bone, colors=lambda i, k: cols[2] if i == 0 else cols[1] if i == 1 else cols[0])


def head(m, g):
    r = lambda n, rad, z, y=0.05: [(rad * math.sin(math.tau * k / n), y - rad * math.cos(math.tau * k / n), z) for k in range(n)]
    eaves(m, [(0, -1.25, 8.62), (0.95, -1.18, 8.58), (2.08, -0.1, 9.2), (1.3, 1.15, 8.66), (0, 2.08, 9.1)], 9.12, 0.42, (0, 0.1, 0), lambda n: [r(n, 0.24, 9.5), r(n, 0.17, 9.62), r(n, 0.27, 10.0)], 8.45, "Hat", ("hat", "hat2", "hat3"))
    eaves(m, [(0, -0.45, 7.95), (0.85, -0.62, 7.82), (2.68, 0.15, 8.3), (1.45, 1.2, 7.78), (0, 2.2, 8.24)], 8.36, 0.42, (0, 0.2, 0), lambda n: [r(n, 0.6, 8.62, 0.1)], 7.55, "Head", ("hat", "hat2", "hat3"))
    m.loft([ring(7.2, 0.45, 0.4, 0.5, 8, 0.9), ring(7.7, 0.68, 0.5, 0.65, 8, 0.9), ring(8.7, 0.72, 0.55, 0.7, 8, 0.9)], "robe3", "Head")
    # mask: a pointed shield with a ridge down the middle
    f0 = len(m.f)
    row = lambda z, w, y, d: [(-w, -0.3, z), (-w, y, z), (0, y - d, z), (w, y, z), (w, -0.3, z)]
    m.loft([[(0, -0.62, 7.36)], row(7.78, 0.36, -0.62, 0.22), row(8.25, 0.56, -0.62, 0.26), row(8.78, 0.58, -0.6, 0.2)], "bone2", "Head", colors=lambda i, k: "bone" if k in (1, 2) else "bone2")
    face = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        m.decal(face, side([(0.09, 8.2), (0.2, 8.06), (0.42, 8.13), (0.5, 8.42), (0.28, 8.32)]), 0.03, "ink", "Head")
        g.decal(face, side([(0.16, 8.2), (0.22, 8.12), (0.38, 8.17), (0.43, 8.33), (0.29, 8.27)]), 0.06, "glow", "Head", sink=0.02)
    grin = [(-0.4, 8.02), (-0.3, 7.86), (-0.2, 7.92), (-0.1, 7.8), (0, 7.88), (0.1, 7.8), (0.2, 7.92), (0.3, 7.86), (0.4, 8.02)]
    m.decal(face, band(grin, 0.045), 0.035, "ink", "Head")
    # flat straps of hair: front, side and back pairs
    for s, bone in ((1, "HairL"), (-1, "HairR")):
        for x0, y0, x1, y1, t, z1, d in ((0.52, -0.62, 1.02, -0.46, (0.03, 0.12), 6.3, (0.06, -0.16)), (1.0, 0.08, 1.02, 0.62, (-0.12, 0.0), 6.7, (0.14, 0.02)), (0.52, 1.0, 1.0, 0.86, (-0.02, -0.12), 6.2, (0.06, 0.14))):
            q = lambda z, f: [mx((x + d[0] * f + a * t[0], y + d[1] * f + a * t[1], z), s) for x, y, a in ((x0, y0, 0), (x1, y1, 0), (x1, y1, 1), (x0, y0, 1))]
            m.loft([q(8.3, 0), q(7.35, 0.6), q(z1, 1)], "hair", [{"Head": 1.0}, {"Head": 0.4, bone: 0.6}, bone], colors=lambda i, k: "hair" if k == 0 else "hair2")


def trunk(m, g):
    C, H = "Chest", "Hips"
    f0 = len(m.f)
    rows = [(7.6, 0.46, 0.42, 0.46, C), (7.25, 0.86, 0.52, 0.6, C), (6.4, 0.78, 0.62, 0.62, C), (5.6, 0.76, 0.62, 0.62, {C: 0.5, H: 0.5}), (4.7, 0.95, 0.78, 0.78, H), (3.6, 0.8, 0.65, 0.65, H)]
    m.loft([ring(z, rx, f, b, 10, 0.92) for z, rx, f, b, _ in rows], "robe2", [x[4] for x in rows], colors=lambda i, k: "robe" if k in (0, 9, 1, 8) else "robe2")
    # skirt: straight panels cut to long points
    n = 14
    pt = lambda k, z, rx, ry: V((rx * math.sin(math.tau * k / n), -ry * math.cos(math.tau * k / n), z))
    points = {0: 3.35, 1: 2.55, 2: 1.95, 3: 2.75, 4: 1.75, 5: 2.65, 6: 2.0, 7: 2.7}
    waist = [pt(k, 5.35, 0.8, 0.66) for k in range(n)]
    mid = [pt(k, 4.0, 1.2, 0.95) for k in range(n)]
    hem = [pt(k, points[min(k, n - k)], 1.68 - 0.1 * (points[min(k, n - k)] - 1.8), 1.3 - 0.08 * (points[min(k, n - k)] - 1.8)) for k in range(n)]
    m.drape([waist, mid, hem], lambda p: V((-p.x * 0.1, -p.y * 0.1, -0.03)), lambda i, k: "robe" if k % 2 == 0 else "robe2", "robe3", [H, {H: 0.55, "Skirt": 0.45}, "Skirt"])
    # sash on a slant, with three talismans
    loops = []
    for rad, h in ((1.08, 0.34), (1.08, -0.34), (0.9, -0.3), (0.9, 0.3)):
        q = []
        for k in range(12):
            a = math.tau * k / 12
            x = math.sin(a)
            z = 5.32 + 0.62 * x
            w = 0.86 + 0.13 * (5.6 - z)
            q.append((rad * w * 1.04 * x, -rad * w * 0.86 * math.cos(a), z + h))
        loops.append(m.verts(q, H))
    for i in range(4):
        a, b = loops[i], loops[(i + 1) % 4]
        for k in range(12):
            j = (k + 1) % 12
            m.face((a[k], a[j], b[j], b[k]), "sash" if i == 0 and k in (11, 0, 1, 10) else "sash2")
    m.stroke([(-0.75, 5.0), (-0.1, 5.24), (0.6, 5.78)], (V((0, -0.93, 0)), V((1, 0, 0)), V((0, 0, 1)), V((0, -1, 0))), 0.035, 0.07, "sash2", H)
    for x, z, y in ((-0.34, 4.86, -1.0), (0.27, 5.16, -0.99), (0.8, 5.46, -0.84)):
        slab = lambda z0, hx, yy: [(x - hx, yy, z0), (x + hx, yy, z0), (x + hx, yy + 0.09, z0), (x - hx, yy + 0.09, z0)]
        m.loft([slab(z + 0.16, 0.06, y - 0.06), slab(z - 0.18, 0.06, y - 0.08)], "gold2", "Tags")
        m.loft([slab(z - 0.14, 0.2, y - 0.09), slab(z - 0.95, 0.21, y - 0.17)], "gold2", "Tags", colors=lambda i, k: "gold" if k == 0 else "gold2")
    # the lantern in his chest behind dark ribs
    c, R = V((0, -0.36, 6.5)), 0.52
    sph = lambda el, r: [c + V((r * math.cos(el) * math.sin(math.tau * k / 10), -r * math.cos(el) * math.cos(math.tau * k / 10), r * math.sin(el))) for k in range(10)]
    g.loft([[c - V((0, 0, R))], sph(-0.9, R), sph(-0.32, R), sph(0.32, R), sph(0.9, R), [c + V((0, 0, R))]], "glow", C)
    arc = lambda f, lo, hi, steps: [f(lo + (hi - lo) * i / steps) for i in range(steps + 1)]
    on = lambda az, el: c + V((math.cos(el) * math.sin(az), -math.cos(el) * math.cos(az), math.sin(el))) * (R * 1.02)
    for az in (-0.62, 0.0, 0.62):
        m.limb(arc(lambda e: on(az, e), -1.35, 1.35, 5), [(0.045, 0.045)] * 6, "bars", C, up=(0, -1, 0.01), n=4)
    for el in (-0.32, 0.32):
        m.limb(arc(lambda a: on(a, el), -1.4, 1.4, 6), [(0.045, 0.045)] * 7, "bars", C, up=(0, 0, 1), n=4)


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand"))
        up = (0, -1, 0)
        lit = lambda a, b: (lambda i, k: a if k in (0, 1, 2) else b)
        m.limb(P((0.55, 0.05, 7.3), (0.95, 0.05, 7.12), (1.3, 0.06, 6.72), (1.66, 0.08, 6.1)), [(0.3, 0.36), (0.42, 0.48), (0.5, 0.56), (0.62, 0.66)], "robe3", [{"Chest": 0.6, UA: 0.4}, {"Chest": 0.3, UA: 0.7}, UA, UA], up=up, n=6, colors=lit("robe", "robe2"))
        m.limb(P((1.25, 0.06, 6.6), (1.55, 0.1, 5.95), (1.74, 0.1, 5.58), (1.98, 0.02, 5.0), (2.28, -0.13, 4.25)), [(0.26, 0.28), (0.25, 0.27), (0.27, 0.27), (0.23, 0.24), (0.22, 0.22)], "robe2", [UA, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=up, n=6, colors=lit("robe", "robe2"))
        m.limb(P((2.24, -0.1, 4.42), (2.32, -0.14, 4.15), (2.42, -0.18, 3.75), (2.46, -0.2, 3.55)), [(0.18, 0.2), (0.34, 0.3), (0.42, 0.32), (0.3, 0.22)], "bone", HA, up=up, n=6, colors=lit("bone", "bone2"))
        claws = [((2.1, -0.24, 3.9), (1.86, -0.38, 3.45), (2.02, -0.42, 2.98))]  # thumb, then three long fingers
        claws += [((2.3, -0.34, 3.72), (2.3, -0.55, 3.15), (2.2, -0.42, 2.55)), ((2.5, -0.26, 3.72), (2.66, -0.42, 3.15), (2.52, -0.3, 2.45)), ((2.66, -0.08, 3.78), (2.95, -0.08, 3.25), (2.82, -0.04, 2.6))]
        for a, b, c in claws:
            m.limb(P(a, b, c), [(0.13, 0.14), (0.12, 0.13), (0, 0)], "bone", HA, up=up, n=5, colors=lit("bone", "bone2"))


def tail(m):
    path = [(0, 0, 3.9), (0.24, 0, 2.62), (-0.3, 0.04, 2.02), (0.34, 0, 1.36), (-0.12, 0, 0.78), (0, 0, 0)]
    size = [(0.62, 0.55), (0.74, 0.6), (0.56, 0.46), (0.4, 0.34), (0.22, 0.2), (0, 0)]
    m.limb([V(p) for p in path], size, "tail", ["Hips", "Tail1", {"Tail1": 0.5, "Tail2": 0.5}, "Tail2", "Tail3", "Tail3"], up=(0, -1, 0), n=6, colors=lambda i, k: "tail" if k in (0, 1, 2) else "tail2" if k in (3, 5) else "tail3")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m, g)
    limbs(m)
    tail(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
