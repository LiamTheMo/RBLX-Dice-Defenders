"""R2E1 Barrier Warden (Culling raid), built from Assets/Models/Enemies/_v2/References/R2_Culling/R2E1_BarrierWarden.png (10 units tall, front -Y)."""
exec(open(os.path.join(HERE, "..", "r2", "folk.py"), encoding="utf8").read())

NAME, ID = "BarrierWarden", "R2E1"
PORTRAIT = ((3.6, -15, 9.2), (0.0, -0.3, 7.9), 66)
HERO = ((9, -21, 7.8), (0.2, 0, 4.8), 58)
PAL = {"rock": ("6B5A6C", "52434F", "3A2F3A", "261E27"), "ivory": ("F4E0D5", "DCC5BA", "B39C94", "877470"), "rim": ("5A3E7A", "452C62", "301D47", "1E122E"), "line": "F3B6FF", "ink": "241B26", "glow": "B23CFF"}
BONES = human((0, 0.1, 3.9), (0, 0.1, 5.5), (0, -0.1, 7.6), (0, -0.3, 9.8), (2.0, 0.1, 6.9), (2.55, 0.2, 5.4), (2.85, -0.1, 4.0), (2.9, -0.15, 3.1), (2.6, -0.2, 2.6),
              (1.0, 0.1, 3.8), (1.35, 0.0, 2.5), (1.5, 0.2, 1.2), (1.6, -1.1, 0.4), spine=(0, 0.1, 4.6), extra={"Shield": ("Forearm_L", (3.2, -0.3, 4.6), (3.9, -0.6, 4.6)), "Pad_L": ("UpperArm_L", (1.9, 0.0, 7.3), (3.0, 0.0, 7.0)), "Pad_R": ("UpperArm_R", (-1.9, 0.0, 7.3), (-3.0, 0.0, 7.0))})


def rock(m, c, size, w, color="rock", rot=None, seed=0.0, sq=0.62, rows=((-1, 0.66), (-0.45, 1.0), (0.4, 1.0), (1, 0.68)), n=8):
    """A chipped boulder: a squarish barrel whose corners each move a little."""
    R, c = rot or Matrix.Identity(3), V(c)
    a, b, h = (x / 2 for x in size)
    rings = []
    for i, (z, k) in enumerate(rows):
        r = []
        for j in range(n):
            t = math.tau * (j + 0.5) / n
            f = lambda v: math.copysign(abs(v) ** sq, v)
            e = lambda q: 0.07 * math.sin(17.3 * (i + 1) * (j + 1.7) + q + seed * 5.1)
            r.append(c + R @ V((a * k * f(math.sin(t)) * (1 + e(0)), -b * k * f(math.cos(t)) * (1 + e(2)), h * z * (1 + 0.6 * e(4)))))
        rings.append(r)
    m.loft(rings, color, w)


def body(m, g):
    C, S, H, D = "Chest", "Spine", "Hips", "Head"
    # head: low skull, heavy brow, jaw
    f0 = len(m.f)
    hull(m, [(7.75, [(0, -1.2), (0.7, -1.05), (0.95, -0.3), (0.8, 0.5), (0, 0.6)]), (8.25, [(0, -1.45), (0.78, -1.3), (1.12, -0.4), (0.95, 0.7), (0, 0.85)]), (8.75, [(0, -1.4), (0.8, -1.25), (1.1, -0.35), (0.95, 0.75), (0, 0.9)]), (9.2, [(0, -1.1), (0.7, -0.95), (0.95, -0.2), (0.8, 0.6), (0, 0.75)])], "rock", D)
    skin = m.surface(f0)
    for s in (1, -1):
        P = lambda *q: [mx(p, s) for p in q]
        q = [(0.16, 8.32), (0.66, 8.26), (0.72, 8.62), (0.24, 8.46)]
        m.decal(skin, q if s > 0 else flip(q), 0.03, "ink", D)
        q = [(0.22, 8.35), (0.6, 8.3), (0.65, 8.55), (0.27, 8.44)]
        g.decal(skin, q if s > 0 else flip(q), 0.08, "glow", D)
        # brow plate, crown and side of the skull
        m.loft([P((0.0, -1.62, 8.5), (0.95, -1.42, 8.72), (1.15, -0.6, 8.75), (1.1, 0.3, 8.85), (0, 0.3, 8.85)), P((0.0, -1.6, 8.8), (0.95, -1.38, 9.0), (1.2, -0.55, 9.05), (1.12, 0.45, 9.1), (0, 0.45, 9.1)), P((0.0, -1.0, 9.55), (0.62, -0.95, 9.62), (0.85, -0.3, 9.62), (0.72, 0.4, 9.5), (0, 0.4, 9.45))], "rock", D)
        rock(m, (1.12 * s, 0.15, 8.4), (0.6, 1.2, 0.95), D, seed=s)
        rock(m, (0.5 * s, -0.2, 9.5), (0.78, 1.3, 0.55), D, seed=2 + s)
        m.loft([P((0.3, -1.38, 7.68), (0.95, -1.12, 7.72), (0.95, -0.5, 7.7), (0.3, -0.5, 7.7)), P((0.28, -1.52, 8.02), (0.98, -1.3, 8.05), (1.0, -0.5, 8.05), (0.28, -0.5, 8.05))], "rock", D)
    rock(m, (0, -0.25, 9.55), (0.6, 1.5, 0.66), D, seed=4)
    m.limb([(0, 0.1, 7.2), (0, 0, 8.0)], [(1.0, 0.95), (0.95, 0.9)], "rock", [C, D], up=(0, -1, 0), n=8, rot=math.pi / 8)
    # chest: a great shield-shaped block that ends in a point
    f0 = len(m.f)
    hull(m, [(5.05, [(0, -1.15, -0.45), (0.6, -1.05), (1.0, -0.4, 0.2), (0.9, 0.9, 0.2), (0, 1.15, -0.3)]), (5.8, [(0, -1.62, -0.1), (0.95, -1.42, 0.05), (1.6, -0.5, 0.2), (1.35, 1.15, 0.1), (0, 1.45)]), (6.8, [(0, -1.75), (1.1, -1.55), (1.95, -0.5), (1.6, 1.25), (0, 1.55)]),
             (7.45, [(0, -1.45), (1.0, -1.3), (1.75, -0.4), (1.45, 1.05), (0, 1.3)]), (7.8, [(0, -0.9), (0.7, -0.85), (1.1, -0.2), (0.9, 0.7), (0, 0.85)])], "rock", C)
    chest = m.surface(f0)
    hexa = lambda r, k=1.12: [(r * math.sin(math.tau * i / 6), 6.55 + r * k * math.cos(math.tau * i / 6)) for i in range(6)]
    m.decal(chest, hexa(0.74), 0.1, "rim", C)
    g.decal(chest, hexa(0.54), 0.16, "glow", C)
    # belly wedge and hips
    hull(m, [(3.75, [(0, -1.12, -0.35), (0.5, -1.0), (0.85, -0.3, 0.1), (0.75, 0.8, 0.1), (0, 0.95, -0.2)]), (4.5, [(0, -1.4, -0.15), (0.85, -1.15, 0.15), (1.25, -0.3, 0.3), (1.05, 0.95, 0.3), (0, 1.2)]), (5.1, [(0, -1.15), (0.85, -1.0, 0.15), (1.2, -0.25, 0.2), (1.0, 0.9, 0.2), (0, 1.1)]), (5.5, [(0, -0.9), (0.6, -0.8), (0.9, -0.2), (0.75, 0.7), (0, 0.8)])], "rock", S)
    rock(m, (0, 0.1, 3.85), (2.0, 1.7, 1.1), H, seed=5)


def limbs(m):
    X = Matrix.Rotation
    for s, nm in ((1, "L"), (-1, "R")):
        UA, FA, HA, FI, TH, SH, FO, PD = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot", "Pad"))
        M = lambda p: mx(p, s)
        rock(m, M((2.0, 0.05, 6.75)), (1.4, 1.5, 1.5), UA, seed=1 + s)
        rock(m, M((2.5, 0.12, 5.85)), (1.35, 1.45, 1.3), UA, rot=X(-0.25 * s, 3, "Y"), seed=2 + s)
        rock(m, M((2.72, 0.0, 4.75)), (1.75, 1.95, 1.65), FA, rot=X(-0.12 * s, 3, "Y"), seed=3 + s)
        # fist: block, thumb, two finger slabs
        rock(m, M((2.88, -0.15, 3.4)), (1.5, 1.7, 1.45), HA, seed=4 + s)
        rock(m, M((2.62, -0.95, 3.35)), (1.25, 0.6, 1.0), FI, seed=6 + s, sq=0.5)
        rock(m, M((2.1, -0.65, 3.55)), (0.5, 0.75, 0.8), HA, seed=7 + s)
        # ivory shoulder: three overlapping shells
        P = lambda *q: [mx(p, s) for p in q]
        for (x0, x1, r0, r1, z0, z1, d) in ((1.05, 1.75, 1.02, 1.28, 7.62, 7.42, 0.3), (1.6, 2.4, 1.22, 1.3, 7.5, 7.05, 0.34), (2.25, 3.05, 1.2, 1.02, 7.1, 6.35, 0.34)):
            arc = lambda x, z, r, t: [(x + 0.25 * t, -math.cos(a) * (r + t), z + math.sin(a) * (0.62 * r + t) - 0.35) for a in (0.0, 0.62, 1.2, 1.94, 2.52, math.pi)]
            m.loft([P(*arc(x0, z0, r0, 0.0)[::-1], *arc(x0, z0, r0, d)), P(*arc(x1, z1, r1, 0.0)[::-1], *arc(x1, z1, r1, d))], "ivory", PD)
        # legs
        rock(m, M((1.05, 0.1, 3.45)), (1.5, 1.6, 1.5), TH, seed=8 + s)
        rock(m, M((1.42, 0.02, 2.2)), (2.0, 2.05, 1.6), {SH: 0.8, TH: 0.2}, seed=9 + s)
        sec = lambda y, a, h, k: P((1.6 - a, y, 0), (1.6 + a, y, 0), (1.6 + a, y, h * 0.6), (1.6 + a * k, y, h), (1.6 - a * k, y, h), (1.6 - a, y, h * 0.6))
        m.loft([sec(1.25, 0.85, 1.15, 0.7), sec(0.5, 1.08, 1.5, 0.75), sec(-0.55, 1.15, 1.45, 0.72), sec(-1.35, 0.98, 1.0, 0.7)], "rock", FO)


def shield(m, g):
    K = "Shield"
    n = V((0.9, -0.62, 0.0)).normalized()
    u = V((0.62, 0.9, 0.0)).normalized()  # toward his back
    v = V((0, 0, 1))
    c = V((3.62, -0.42, 4.55))
    Q = lambda pts, h: [c + u * x + v * y + n * h for x, y in pts]
    H = lambda k: [(0, 2.35 * k), (1.32 * k, 1.35 * k), (1.32 * k, -1.35 * k), (0, -2.35 * k), (-1.32 * k, -1.35 * k), (-1.32 * k, 1.35 * k)]
    m.loft([Q(H(0.82), -0.25), Q(H(1.0), -0.05), Q(H(1.0), 0.35), Q(H(0.93), 0.45), Q(H(0.76), 0.45), Q(H(0.72), 0.28)], "rock", K)
    m.loft([Q(H(0.77), 0.2), Q(H(0.77), 0.34)], "rim", K)
    slab(g, Q(H(0.7), 0.3), n * 0.1, "glow", K)
    k = 0.42
    hexa = [(0, 1.6 * k), (0.92 * k, 0.9 * k), (0.92 * k, -0.9 * k), (0, -1.6 * k), (-0.92 * k, -0.9 * k), (-0.92 * k, 0.9 * k)]
    ln = lambda pts: m.stroke(pts, (c + n * 0.42, u, v, n), 0.035, 0.05, "line", K)
    for i in range(6):
        ln([hexa[i], hexa[(i + 1) % 6]])
    e = H(0.7)
    for i in range(6):
        ln([hexa[i], e[i]])
    # arm brace behind it
    rock(m, c - n * 0.55 + V((0, 0, -0.1)), (0.8, 0.8, 0.9), "Forearm_L", seed=3.3)


def build():
    m, g = Mesh(), Mesh()
    body(m, g)
    limbs(m)
    shield(m, g)
    return finish_build(m, g)
