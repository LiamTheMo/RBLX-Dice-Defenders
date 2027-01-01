"""W3F1 Lucky Cat, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3F1_LuckyCat.png.
10 units tall, front -Y, feet at Z 0 (34.8 sheet pixels a unit). exec() inside Blender after kit.py (build() returns sc, rig, body, glow)."""

NAME = "LuckyCat"
PAL = {
    "white": "F0E4DA", "white2": "DDD0C8", "white3": "C6B8B6", "red": "E0513F", "red2": "B73230", "collar": "C71F22", "collar2": "8E1220",
    "orange": "EFAA5E", "ink": "262B30", "gold": "E2A81F", "gold2": "B07D12", "gold3": "4F3C08", "green": "237A40", "green2": "155229", "glow": "3DF0A0",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0, 1.9), (0, 0, 2.7)),
    "Chest": ("Hips", (0, 0, 2.7), (0, 0, 4.2)),
    "Head": ("Chest", (0, 0, 4.6), (0, 0, 8.4)),
    "TailA": ("Hips", (0, 1.1, 1.8), (0, 2.2, 2.7)),
    "TailB": ("TailA", (0, 2.2, 2.7), (0, 2.5, 4.4)),
    "TailC": ("TailB", (0, 2.5, 4.4), (0, 3.5, 4.4)),
    "Medal": ("Chest", (0, -1.4, 3.9), (0, -1.6, 2.4)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"Ear_{_n}": ("Head", (1.75 * _s, 0.1, 8.0), (2.1 * _s, 0, 10)),
        f"Arm_{_n}": ("Chest", (1.0 * _s, 0, 3.95), (2.3 * _s, -0.1, 2.3)),
        f"Thigh_{_n}": ("Hips", (0.95 * _s, 0, 1.95), (1.15 * _s, -0.12, 1.1)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.15 * _s, -0.12, 1.1), (1.35 * _s, 0, 0.35)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.35 * _s, 0, 0.35), (1.42 * _s, -0.75, 0.1)),
    })


def head(m, g):
    f0 = len(m.f)
    rows = [(4.75, 1.35, 1.25, 1.2), (5.4, 2.42, 1.95, 1.85), (6.5, 2.74, 2.14, 2.08), (7.5, 2.62, 1.98, 2.06), (8.2, 1.95, 1.4, 1.65), (8.58, 0.95, 0.6, 0.85)]
    m.loft([ring(z, rx, f, b, 12, 0.82) for z, rx, f, b in rows], "white", "Head", colors=lambda i, k: "white2" if i == 0 or 3 <= k <= 8 and i < 3 else "white")
    skin = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        eye = [(0.42, 6.12), (0.86, 6.02), (1.42, 6.12), (1.86, 6.5), (2.28, 6.88), (1.66, 7.12), (1.1, 7.06), (0.66, 6.66)]
        m.decal(skin, side(eye), 0.05, "ink", "Head")
        g.decal(skin, side(oval(1.27, 6.6, 0.31, 0.38, 8, 0.39)), 0.1, "glow", "Head", sink=0.02)
        for z0, z1 in ((5.98, 6.1), (5.6, 5.6)):
            m.decal(skin, side([(1.36, z0 - 0.07), (2.2, z1 - 0.09), (2.2, z1 + 0.09), (1.36, z0 + 0.07)]), 0.04, "ink", "Head")
        m.decal(skin, side([(0.03, 5.6), (0.58, 5.27), (0.62, 5.42), (0.07, 5.74)]), 0.045, "ink", "Head")
        # ear: a white wedge with the red inside set back into it
        ear, P = f"Ear_{'L' if s > 0 else 'R'}", lambda *q: [mx(p, s) for p in q]
        rim = P((0.72, -0.72, 8.2), (1.2, -0.5, 9.3), (2.12, -0.05, 10.1), (2.74, -0.3, 8.35), (2.6, -0.72, 7.2), (1.6, -1.05, 7.65))
        mid = sum(rim, V((0, 0, 0))) / 6
        red = [mid + (p - mid) * (0.72 if i != 2 else 0.78) + V((0, 0.12, 0)) for i, p in enumerate(rim)]
        a, b = m.verts(rim, ear), m.verts(red, ear)
        c = m.verts(P((1.15, 0.7, 8.35), (2.0, 0.75, 9.0), (2.55, 0.85, 7.5)), ear)
        for k in range(6):
            j = (k + 1) % 6
            m.face((a[k], a[j], b[j], b[k]), "white")
        m.face(b, "red")
        m.face((a[0], a[1], c[0]), "white2")
        m.face((a[1], a[2], c[1]), "white")
        m.face((a[1], c[1], c[0]), "white2")
        m.face((a[2], a[3], c[1]), "white2")
        m.face((a[3], a[4], c[2]), "white2")
        m.face((a[3], c[2], c[1]), "white2")
        m.face((c[0], c[1], c[2]), "white2")
        m.face((a[4], a[5], a[0], c[0], c[2]), "white2")
    m.decal(skin, [(-0.3, 6.24), (-0.14, 6.02), (0, 5.93), (0.14, 6.02), (0.3, 6.24), (0.16, 6.32), (-0.16, 6.32)], 0.1, "ink", "Head")
    m.decal(skin, [(-0.05, 5.62), (0.05, 5.62), (0.05, 6.0), (-0.05, 6.0)], 0.045, "ink", "Head")
    m.decal(skin, [(0.0, 8.3), (0.12, 7.95), (0.95, 7.56), (1.6, 7.32), (2.3, 7.28), (2.02, 7.86), (1.2, 8.42), (0.3, 8.5)], 0.1, "orange", "Head")


def torso(m):
    B, H = "Chest", "Hips"
    rows = [(4.5, 0.95, 0.72, 0.72, B), (3.6, 1.18, 0.95, 0.88, B), (2.7, 1.45, 1.28, 1.12, {B: 0.5, H: 0.5}), (1.95, 1.55, 1.34, 1.3, H), (1.3, 1.1, 0.95, 0.95, H)]
    f0 = len(m.f)
    m.loft([ring(z, rx, f, b, 10, 0.9) for z, rx, f, b, _ in rows], "white", [r[4] for r in rows], colors=lambda i, k: "white" if i < 2 and k in (0, 1, 8, 9) else "white2" if i < 3 else "white3")
    skin = m.surface(f0)
    m.loft([ring(4.86, 1.1, 0.95, 0.95, 12), ring(4.82, 1.34, 1.14, 1.14, 12), ring(4.24, 1.36, 1.16, 1.16, 12), ring(4.2, 0.8, 0.7, 0.7, 12)], "collar", {"Head": 0.4, B: 0.6}, colors=lambda i, k: "collar" if i == 1 else "collar2")
    m.decal(skin, [(-0.82, 4.4), (-0.86, 3.95), (-0.6, 3.4), (0, 3.15), (0.6, 3.4), (0.86, 3.95), (0.82, 4.4)], 0.12, "green", B)
    # medal with its spiral, hung a little forward of the belly
    n = V((0, -1, 0.06)).normalized()
    o, u, v = V((0, -1.5, 2.52)), V((1, 0, 0)), V((0, 0.06, 1)).normalized()
    disc = lambda k, h: [o + u * x * k + v * y * k + n * h for x, y in oval(0, 0, 1.08, 1.24, 12, math.pi / 12)]
    m.loft([disc(0.96, -0.2), disc(1.0, -0.12), disc(1.0, 0.1), disc(0.9, 0.17)], "gold", "Medal", colors=lambda i, k: "gold" if i == 2 else "gold2")
    m.stroke([(x, y) for x, y in curl(1.62, 0.1, 0.72, 7, 0.6)], (o + n * 0.17, u, v, n), 0.085, 0.03, "gold3", "Medal")
    # bell
    c = V((0, -1.42, 4.2))
    m.loft([[c + V((0, 0, 0.5))]] + [[c + V((r * math.sin(math.tau * k / 8), -r * math.cos(math.tau * k / 8), z)) for k in range(8)] for z, r in ((0.34, 0.36), (0.04, 0.52), (-0.06, 0.52), (-0.34, 0.36))] + [[c - V((0, 0, 0.5))]],
           "gold", "Medal", colors=lambda i, k: "gold2" if i in (2, 4) else "gold")
    f = len(m.f)
    m.loft([[c + V((x, y, z)) for x, z in oval(0, 0.05, 0.1, 0.1, 6)] for y in (-0.4, -0.54)], "gold3", "Medal")
    m.loft([[c + V((x, y, z)) for x, z in ((-0.035, 0.0), (0.035, 0.0), (0.035, -0.32), (-0.035, -0.32))] for y in (-0.3, -0.53)], "gold3", "Medal")
    # tail: six-sided tube that hooks over at the top
    path = [(0, 0.95, 1.75), (0, 1.75, 1.95), (0, 2.25, 2.75), (0, 2.45, 3.75), (0, 2.75, 4.65), (0, 3.4, 4.9), (0, 3.85, 4.35), (0, 3.6, 3.75)]
    m.limb(path, [(0.4, 0.4), (0.45, 0.45), (0.45, 0.45), (0.44, 0.44), (0.44, 0.44), (0.42, 0.42), (0.4, 0.4), (0.34, 0.34)], "white", [H, "TailA", {"TailA": 0.5, "TailB": 0.5}, "TailB", {"TailB": 0.5, "TailC": 0.5}, "TailC", "TailC", "TailC"],
           up=(1, 0, 0), n=6, colors=lambda i, k: "white" if k in (0, 1, 5) else "white2")


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        A, T, S, F = f"Arm_{nm}", f"Thigh_{nm}", f"Shin_{nm}", f"Foot_{nm}"
        m.limb(P((0.7, 0, 4.15), (1.25, -0.02, 3.75), (2.02, -0.08, 2.78), (2.42, -0.14, 2.2), (2.32, -0.18, 1.82)), [(0.36, 0.42), (0.52, 0.56), (0.64, 0.66), (0.56, 0.6), (0.28, 0.36)], "white",
               [{"Chest": 0.6, A: 0.4}, A, A, A, A], up=(0, -1, 0), n=6, rot=0.0, colors=lambda i, k: "white" if k in (0, 1) else "white2" if k in (2, 5) else "white3")
        box = lambda z, x0, x1, y0, y1: P((x0, -y0, z), (x1, -y0, z), (x1, y1, z), (x0, y1, z))
        m.loft([box(2.1, 0.3, 1.38, 0.6, 0.6), box(1.1, 0.52, 1.72, 0.72, 0.68), box(0.5, 0.68, 1.98, 0.8, 0.72), box(0, 0.74, 2.1, 0.88, 0.74)], "white",
               [{"Hips": 0.5, T: 0.5}, {T: 0.5, S: 0.5}, {S: 0.4, F: 0.6}, F], colors=lambda i, k: "white" if k == 0 else "white2" if k == 1 else "white3")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    torso(m)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
