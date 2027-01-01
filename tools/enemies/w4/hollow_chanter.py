"""W4N3 Hollow Chanter, built from Assets/Models/Enemies/_v2/References/W4_CursedSchool/W4N3_HollowChanter.png (10 units tall, front -Y)."""

NAME, ID = "HollowChanter", "W4N3"
PORTRAIT = ((3.4, -13, 8.6), (0.0, 0, 7.7), 72)
HERO = ((9, -19, 7.4), (0, 0, 5.0), 66)
PAL = {
    "grey": ("D2C6D3", "BBB0BF", "91869A", "6C6275"), "cloth": ("5A4E5F", "483E4D", "352D3A", "251F29"), "tooth": ("F3EADB", "E2D7C8", "B9AD9F", "8F857B"), "ink": "2C2130", "mark": "45384B",
}
BONES = human((0, 0.5, 2.7), (0, 0.4, 3.9), (0, 0.15, 5.4), (0, -0.05, 9.6), (0.72, 0.3, 5.0), (1.08, -0.05, 3.85), (0.42, -0.62, 4.75), (0.2, -0.72, 4.98), (0.05, -0.74, 5.1),
              (0.5, 0.5, 2.6), (0.58, 0.4, 1.5), (0.62, 0.6, 0.45), (0.75, -0.1, 0.15), spine=(0, 0.45, 3.3), extra={"Jaw": ("Head", (0, -0.6, 7.6), (0, -0.95, 6.1)), "Tail": ("Hips", (0.75, 0.0, 3.1), (0.82, 0.05, 1.4))})


def head(m):
    H, J = "Head", "Jaw"
    rows = []
    for z, rx, f, b, cy in ((6.0, 0.3, 0.3, 0.3, 0.12), (6.9, 0.42, 0.46, 0.42, 0.1), (7.45, 0.86, 0.7, 0.76, 0.08), (8.1, 1.26, 0.9, 1.06, 0.08), (8.7, 1.36, 1.0, 1.16, 0.08), (9.3, 1.1, 0.88, 1.0, 0.08), (9.75, 0.56, 0.5, 0.56, 0.06)):
        rows.append((z, rx, f, b, cy))
    f0 = len(m.f)
    n = 10
    R = [[V((rx * math.sin(math.tau * (k + 0.5 * (i % 2)) / n), cy - (f if math.cos(math.tau * (k + 0.5 * (i % 2)) / n) > 0 else b) * math.cos(math.tau * (k + 0.5 * (i % 2)) / n), z)) for k in range(n)] for i, (z, rx, f, b, cy) in enumerate(rows)]
    loops(m, R + [[V((0, 0.05, 9.98))]], "grey", ["Chest", {"Chest": 0.4, H: 0.6}] + [H] * 6)
    m.limb([(0, 0.4, 4.9), (0, 0.22, 5.6), (0, 0.12, 6.2)], [(0.62, 0.5), (0.42, 0.42), (0.38, 0.4)], "grey", ["Chest", "Chest", {"Chest": 0.6, H: 0.4}], up=(0, 1, 0), n=8, rot=math.pi / 8)
    # the long muzzle round the open mouth
    out = [(0, 8.42), (0.32, 8.05), (0.5, 7.4), (0.46, 6.7), (0.33, 6.1), (0, 5.86)]
    inn = [(0, 8.16), (0.18, 7.86), (0.3, 7.35), (0.29, 6.72), (0.2, 6.25), (0, 6.08)]
    w = [H, H, H, {H: 0.4, J: 0.6}, J, J]
    whole = lambda q: q + [(-x, z) for x, z in q[-2:0:-1]]
    ww = w + w[-2:0:-1]
    lay = lambda q, y, k=1.0: [(x * k, y(z) if callable(y) else y, z) for x, z in whole(q)]
    back = lambda z: -0.3 if z > 7.2 else lerp(-0.62, -0.3, (z - 5.8) / 1.4)
    ids = [m.verts(p, ww) for p in (lay(out, back, 1.3), lay(out, -0.92), lay(inn, -1.02), lay(inn, -0.62))]
    for i in range(3):
        for k in range(10):
            j = (k + 1) % 10
            m.face((ids[i][k], ids[i][j], ids[i + 1][j], ids[i + 1][k]), "ink" if i == 2 else "grey")
    m.face(ids[0][::-1], "grey")
    m.face(ids[3], "ink")
    for s in (1, -1):
        for x, z, a, t in ((0.21, 7.86, 0.09, 0.5), (0.31, 7.52, 0.1, 0.1), (0.33, 7.0, 0.1, 0.0), (0.27, 6.48, 0.095, -0.15), (0.13, 6.14, 0.09, -0.6)):
            b = H if z > 7.2 else {H: 0.4, J: 0.6} if z > 6.8 else J
            c, sn = math.cos(t * s), math.sin(t * s)
            q = lambda y, k: [V((x * s + (u * c - v * sn) * k, y, z + (u * sn + v * c) * k)) for u, v in ((-a, -a * 1.05), (a, -a * 1.05), (a, a * 1.05), (-a, a * 1.05))]
            m.loft([q(-0.9, 1), q(-1.12, 1), q(-1.16, 0.7)], "tooth", b)
    skin = m.surface(f0)
    for s in (1, -1):  # sunken eyes under drooping folds
        P = lambda *q: [mx(p, s) for p in q]
        for pts, sz, col in ((((0.18, -1.02, 8.86), (0.56, -0.98, 8.78), (0.92, -0.72, 8.56), (1.1, -0.4, 8.3)), ((0.05, 0.06), (0.13, 0.15), (0.12, 0.13), (0.04, 0.05)), "grey"),
                             (((0.34, -0.98, 8.5), (0.62, -0.94, 8.46), (0.92, -0.72, 8.26)), ((0.03, 0.04), (0.08, 0.05), (0.03, 0.04)), "ink"),
                             (((0.36, -0.98, 8.38), (0.68, -0.98, 8.26), (1.02, -0.68, 8.18)), ((0.03, 0.05), (0.08, 0.1), (0.03, 0.05)), "grey"),
                             (((0.38, -0.97, 8.22), (0.68, -0.96, 8.08), (0.98, -0.66, 8.04)), ((0.03, 0.05), (0.07, 0.09), (0.03, 0.05)), "grey")):
            m.limb(P(*pts), sz, col, H, up=(0, -1, 0), n=6)
    arc = [(0.17 * math.cos(a), 0.2 * math.sin(a)) for a in (1.3, 2.0, 2.8, 3.6, 4.4, 5.1, 5.75)]
    inner = [(0.05 + 0.13 * math.cos(a), 0.05 + 0.15 * math.sin(a)) for a in (5.6, 4.6, 3.7, 2.8, 1.9)]
    m.decal(skin, arc + inner, 0.035, "mark", H, view=(0.5, -1, 0.75), at=(0.66, -0.6, 9.45))


def trunk(m):
    C, S, H = "Chest", "Spine", "Hips"
    f = lambda z, rx, a, b, cy: ring(z, rx, a, b, 10, 0.85, 0, cy)
    m.loft([f(5.35, 0.5, 0.34, 0.42, 0.35), f(5.0, 0.98, 0.42, 0.5, 0.36), f(4.6, 0.84, 0.5, 0.46, 0.36), f(4.0, 0.62, 0.46, 0.38, 0.42), f(3.5, 0.6, 0.44, 0.36, 0.46), f(3.0, 0.66, 0.46, 0.4, 0.5)], "grey", [C, C, C, S, S, H])
    # the wrapped cloth: three slanting layers and the tail on his left
    w = lambda z, t, r, d: [V((p.x, p.y, z + t * p.x)) for p in ring(0, r, d, d, 10, 0.85, 0, 0.5)]
    m.loft([w(3.25, 0.0, 0.6, 0.5), w(3.25, 0.0, 0.8, 0.62), w(2.6, 0.03, 0.94, 0.72), w(1.95, 0.08, 0.95, 0.72), w(1.62, 0.1, 0.9, 0.68), w(1.62, 0.1, 0.7, 0.5)], "cloth", H)
    for z, t, r, a, d in ((3.12, 0.05, 0.84, 0.17, 0.62), (2.72, -0.16, 0.95, 0.2, 0.71), (2.3, 0.22, 0.97, 0.19, 0.73)):  # rolled folds that lie across each other
        pts = w(z, t, r, d)
        ids = [m.verts([p + V((p.x * u, (p.y - 0.5) * u, v)) for p in pts], H) for u, v in ((0.0, a), (0.09, a * 0.35), (0.07, -a * 0.6), (-0.04, -a))]
        for i in range(4):
            for k in range(10):
                q = ids[(i + 1) % 4]
                m.face((ids[i][k], ids[i][(k + 1) % 10], q[(k + 1) % 10], q[k]), "cloth")
    box = lambda z, x, a, y, d, t=0: [(x - a, y - d, z), (x + a, y - d, z + t), (x + a, y + d, z + t), (x - a, y + d, z)]
    T = "Tail"
    m.loft([box(3.3, 0.72, 0.2, -0.02, 0.3), box(3.32, 0.76, 0.24, -0.08, 0.36), box(2.3, 0.78, 0.25, -0.16, 0.34), box(1.22, 0.78, 0.26, -0.12, 0.3)], "cloth", [H, H, T, T])
    m.loft([box(3.0, 1.0, 0.1, 0.1, 0.32), box(1.85, 1.08, 0.1, 0.06, 0.3)], "cloth", [H, T])


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, FI, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot"))
        m.limb(P((0.62, 0.34, 5.08), (0.86, 0.24, 4.72), (1.02, 0.08, 4.2), (1.06, -0.04, 3.78)), [(0.2, 0.24), (0.23, 0.26), (0.18, 0.2), (0.17, 0.18)], "grey", ["Chest", UA, UA, {UA: 0.5, FA: 0.5}], n=6)
        m.limb(P((1.08, 0.0, 3.72), (0.98, -0.12, 3.95), (0.62, -0.46, 4.46), (0.44, -0.62, 4.74)), [(0.14, 0.15), (0.19, 0.19), (0.16, 0.16), (0.13, 0.14)], "grey", [{UA: 0.5, FA: 0.5}, FA, FA, {FA: 0.5, HA: 0.5}], up=(0, -1, 0), n=6)
        # folded hands: his left lies over his right
        d = 0.0 if s > 0 else 0.1
        m.limb(P((0.46, -0.6, 4.7), (0.32, -0.7 + d, 4.88), (0.1, -0.74 + d, 5.04)), [(0.13, 0.13), (0.2, 0.15), (0.17, 0.13)], "grey", HA, up=(0, -1, 0), n=6)
        for i in range(4):
            z = 5.2 - 0.11 * i
            m.limb(P((0.2, -0.78 + d, z - 0.02), (-0.02, -0.86 + d, z + 0.03), (-0.24, -0.72 + d, z - 0.04 - 0.02 * i)), [(0.065, 0.07), (0.068, 0.07), (0.05, 0.05)], "grey", [HA, FI, FI], up=(0, 0, 1), n=4, rot=math.pi / 4)
        m.limb(P((0.5, 0.5, 2.5), (0.53, 0.48, 1.7), (0.58, 0.52, 1.1), (0.62, 0.6, 0.38)), [(0.3, 0.32), (0.29, 0.31), (0.26, 0.28), (0.2, 0.23)], "grey", ["Hips", {TH: 0.6, SH: 0.4}, SH, {SH: 0.5, FO: 0.5}], up=(0, -1, 0), n=6)
        foot(m, s, nm, [(0.92, 0.64, 0.2, 0.3, 0.8), (0.5, 0.65, 0.25, 0.5, 0.75), (0.05, 0.7, 0.32, 0.3, 0.8), (-0.18, 0.72, 0.34, 0.2, 0.85)], "grey")


def build():
    m = Mesh()
    head(m)
    trunk(m)
    limbs(m)
    return finish_build(m)
