"""W3B2 Crimson Acrobat: mesh + armature, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3B2_CrimsonAcrobat_v2.png.
10 units tall, front -Y, feet at Z 0 (41.1 sheet pixels a unit). exec() inside Blender after kit.py (build() returns sc, rig, body, glow)."""

NAME = "CrimsonAcrobat"
PAL = {
    "crim": "B5185E", "crim1": "CB2470", "crim2": "93114C", "crim3": "5F0C35", "sash": "6E1743", "sash2": "571338", "pink": "EE4C97", "hatin": "420926",
    "hair": "41303F", "hair2": "2A1C2B", "hair3": "35253A", "skin": "EFDFD9", "skin2": "CDB5B3", "skin3": "A58C92", "ink": "1C1420", "lip": "A81C50", "nail": "B01B50",
    "lilac": "B77CD6", "lilac2": "8D58B4", "gold": "D6A65A", "gold2": "5E3527", "eye": "2BE3D0",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, -0.1, 5.6), (0, -0.2, 6.3)),
    "Spine": ("Hips", (0, -0.2, 6.3), (0, -0.2, 7.0)),
    "Chest": ("Spine", (0, -0.2, 7.0), (0, -0.2, 8.05)),
    "Head": ("Chest", (0, -0.2, 8.45), (0, -0.2, 9.5)),
    "Hat": ("Head", (0, -0.15, 9.45), (0, -0.15, 10.2)),
    "HairA": ("Head", (0, 0.4, 9.2), (0, 1.1, 7.6)),
    "HairB": ("HairA", (0, 1.1, 7.6), (0, 1.1, 5.6)),
    "HairC": ("HairB", (0, 1.1, 5.6), (0, 0.95, 3.6)),
    "SkirtF": ("Hips", (0, -0.75, 5.6), (0, -1.9, 1.7)),
    "SkirtB": ("Hips", (0, 0.35, 5.6), (0, 1.4, 1.7)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"Lock_{_n}": ("Head", (0.42 * _s, -0.45, 9.3), (0.52 * _s, -0.85, 7.2)),
        f"UpperArm_{_n}": ("Chest", (0.9 * _s, 0.02, 7.65), (1.36 * _s, 0.16, 6.2)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (1.36 * _s, 0.16, 6.2), (1.92 * _s, 0.0, 4.92)),
        f"Hand_{_n}": (f"Forearm_{_n}", (1.92 * _s, 0.0, 4.92), (2.2 * _s, -0.03, 4.4)),
        f"Fingers_{_n}": (f"Hand_{_n}", (2.2 * _s, -0.03, 4.4), (2.45 * _s, -0.05, 3.6)),
        f"Thigh_{_n}": ("Hips", (0.34 * _s, -0.1, 5.5), (0.33 * _s, -0.24, 3.0)),
        f"Shin_{_n}": (f"Thigh_{_n}", (0.33 * _s, -0.24, 3.0), (0.33 * _s, 0.0, 0.55)),
        f"Foot_{_n}": (f"Shin_{_n}", (0.33 * _s, 0.0, 0.55), (0.36 * _s, -0.9, 0.1)),
        f"Skirt_{_n}": ("Hips", (0.6 * _s, -0.2, 5.6), (2.0 * _s, -0.2, 1.7)),
    })


def mx(p, s):
    return (p[0] * s, p[1], p[2])


def hexa(c, u, v, n, r, h0, h1, r1=None):
    """Two hexagon loops along the normal n, for buttons and buckles."""
    c, u, v, n = map(V, (c, u, v, n))
    ring = lambda q, h: [c + n * h + u * (q * math.sin(math.tau * k / 6)) + v * (q * math.cos(math.tau * k / 6)) for k in range(6)]
    return [ring(r, h0), ring(r, h1 * 0.55), ring(r1 or r * 0.8, h1)]


def emblem(m, c, u, v, n, r, w):
    """The gold hexagon with a dark hexagon ring and dot (hat and belt)."""
    m.loft(hexa(c, u, v, n, r, -0.12, 0.1), "gold", w)
    c, n = V(c), V(n)
    pts = [(0.5 * r * math.sin(math.tau * k / 6), 0.5 * r * math.cos(math.tau * k / 6)) for k in range(6)]
    a, b = [], []
    for q, h in ((1.2, 0.09), (1.2, 0.125), (0.72, 0.125), (0.72, 0.09)):
        a.append(m.verts([c + V(u) * x * q + V(v) * y * q + n * h for x, y in pts], w))
    for i in range(4):
        for k in range(6):
            j = (k + 1) % 6
            m.face((a[i][k], a[i][j], a[(i + 1) % 4][j], a[(i + 1) % 4][k]), "gold2")
    m.loft(hexa(c, u, v, n, r * 0.15, 0.05, 0.13, r * 0.14), "gold2", w)


def head(m, g):
    rows = [  # z, then (x, y[, dz]) from the centre line to the ear
        (9.66, (0, -0.52), (0.13, -0.51), (0.29, -0.4), (0.36, -0.05)),
        (9.24, (0, -0.6), (0.1, -0.58, -0.1), (0.35, -0.42, 0.13), (0.39, -0.05, 0.15)),
        (9.09, (0, -0.64), (0.1, -0.585, -0.03), (0.35, -0.43, 0.04), (0.39, -0.05, 0.04)),
        (8.93, (0, -0.71), (0.07, -0.61), (0.32, -0.46), (0.38, -0.05)),
        (8.88, (0, -0.63), (0.08, -0.6), (0.3, -0.45), (0.37, -0.05)),
        (8.785, (0, -0.63, -0.015), (0.145, -0.575, 0.03), (0.27, -0.43, 0.02), (0.34, -0.05)),
        (8.7, (0, -0.625), (0.1, -0.58, 0.025), (0.24, -0.42), (0.31, -0.05)),
        (8.53, (0, -0.6), (0.06, -0.57), (0.11, -0.4), (0.15, -0.05)),
    ]
    ids = []
    for z, *cols in rows:
        cols = [(c + (0,))[:3] for c in cols]
        ids.append(m.verts([(-x, y, z + d) for x, y, d in cols[:0:-1]] + [(x, y, z + d) for x, y, d in cols], "Head"))
    for r in range(len(ids) - 1):
        for k in range(6):
            side = min(k, 5 - k)  # 0 cheek, 1 eye column, 2 centre
            col = "skin2" if side == 0 else "skin"
            if r == 1 and side <= 1:
                col = "ink"
            elif r == 5 and side == 2:
                col = "lip"
            elif r == 6 and side == 1:
                col = "skin2"
            m.face((ids[r][k], ids[r][k + 1], ids[r + 1][k + 1], ids[r + 1][k]), col)
    back = m.verts([(0, 0.35, 9.5), (0, 0.3, 8.75)], "Head")
    for s in (0, 6):
        for r in range(7):
            q = (ids[r][s], ids[r + 1][s], back[0] if r < 3 else back[1])
            m.face(q if s == 0 else q[::-1], "skin2")
        q = (ids[3][s], back[1], back[0])
        m.face(q if s == 0 else q[::-1], "skin2")
    for k in range(6):
        m.face((ids[0][k + 1], ids[0][k], back[0]), "skin2")
        m.face((ids[-1][k], ids[-1][k + 1], back[1]), "skin3")
    for s in (1, -1):  # almond eyes, slanted, over the ink band; ink wings past the temples
        q = [(0.115, 9.075), (0.2, 9.21), (0.335, 9.3), (0.29, 9.13)]
        y = lambda x, d: -0.6 + 0.62 * max(0, x - 0.1) - d
        g.loft([[mx((x, y(x, -0.03), z), s) for x, z in q], [mx((x, y(x, 0.035), z), s) for x, z in q]], "eye", "Head")
        m.loft([[mx((0.3, -0.5, 9.2), s), mx((0.33, -0.44, 9.36), s), mx((0.36, -0.36, 9.2), s)], [mx((0.42, -0.2, 9.47), s)]], "ink", "Head")

    def crease(pts, col, r):
        c = [V(p) for p in pts]
        m.loft([[c[0]]] + [[p + V(o) for o in ((0, 0.05, r), (0, -0.03, 0), (0, 0.05, -r))] for p in c[1:-1]] + [[c[-1]]], col, "Head")
    crease([(-0.23, -0.52, 8.87), (-0.13, -0.585, 8.81), (0, -0.635, 8.775), (0.13, -0.585, 8.81), (0.19, -0.545, 8.87), (0.2, -0.54, 8.95), (0.27, -0.5, 8.97), (0.3, -0.47, 9.05)], "lip", 0.028)


def hat(m):
    """A wide brim on a diagonal axis (low tip front right, curled tip back left) with a soft crown."""
    ax, side = V((0.79, 0.61, 0)), V((-0.61, 0.79, 0))
    c = V((-0.02, 0.0, 0))
    prof = [(-1.0, 8.66), (-0.5, 9.0), (0.0, 9.2), (0.45, 9.27), (0.8, 9.55), (1.0, 10.08)]

    def rim_z(t):
        for (t0, a), (t1, b) in zip(prof, prof[1:]):
            if t <= t1:
                return lerp(a, b, (t - t0) / (t1 - t0))
        return prof[-1][1]
    N, rim, mid, low = 16, [], [], []
    for k in range(N):
        a = math.tau * k / N
        t0, s = math.cos(a), math.sin(a)
        t = t0 * abs(t0) ** 0.8  # pointed ends
        p = c + ax * (t * (2.25 if t < 0 else 2.2)) + side * ((1.22 if s > 0 else 1.0) * abs(s) ** 1.2 * (1 if s > 0 else -1))
        rim.append(V((p.x, p.y, rim_z(t) + (0.05 * s if s > 0 else -0.42 * s * (1 - 0.35 * max(0, t))))))
        q = c + V((-0.16, -0.06, 0)) + ax * (t0 * 1.0) + side * (s * 0.8)
        mid.append(V((q.x, q.y, 9.78 - 0.16 * max(0, -t0) + 0.02 * t0)))
        q = c + ax * (t0 * 0.62) + side * (s * 0.56)
        low.append(V((q.x, q.y, 9.46 + 0.05 * t0)))
    top = [c + V((-0.2, -0.1, 0)) + ax * (0.42 * math.cos(math.tau * k / N)) + side * (0.34 * math.sin(math.tau * k / N)) + V((0, 0, 10.0)) for k in range(N)]
    under = [r - V((0, 0, 0.05)) for r in rim]
    m.loft([top, mid, rim, under, low], "crim", "Hat", colors=lambda i, k: ("crim1", "crim", "hatin", "hatin")[i] if i else "crim")
    n = V((-0.42, -0.88, 0.22)).normalized()
    u = n.cross(V((0, 0, 1))).normalized() * -1
    emblem(m, V((-0.78, -0.8, 9.55)) + n * 0.03, u, n.cross(u) * -1 if n.cross(u).z < 0 else n.cross(u), n, 0.24, "Hat")


def strand(m, path, sizes, w, up=(0, 1, 0), lit="hair"):
    m.limb(path, sizes, lit, w, up=up, n=4, colors=lambda i, k: "hair2" if k in (2, 3) else lit if k == 0 else "hair3")


def hair(m):
    H, A, B, C = "Head", "HairA", "HairB", "HairC"
    cap = [[(rx * math.sin(math.tau * k / 8), 0.12 + ry * math.cos(math.tau * k / 8), z) for k in range(8)]
           for z, rx, ry in ((9.55, 0.46, 0.44), (9.2, 0.5, 0.5), (8.75, 0.5, 0.52))]
    # the front third of the cap stays behind the face
    cap = [[(x, max(y, -0.12), z) for x, y, z in r] for r in cap]
    m.loft(cap, "hair2", H)
    # back mass: outer sheets left and right, a long centre one and a short one on top
    for s in (1, -1):
        X = lambda *q: [mx(p, s) for p in q]
        strand(m, X((0.38, 0.2, 9.45), (0.62, 0.52, 8.7), (0.68, 0.86, 7.8), (0.66, 0.98, 6.9), (0.62, 1.05, 5.75), (0.55, 0.98, 4.35)),
               [(0.18, 0.2), (0.27, 0.3), (0.32, 0.34), (0.29, 0.3), (0.33, 0.28), (0, 0)], [H, {H: 0.6, A: 0.4}, A, {A: 0.4, B: 0.6}, {B: 0.6, C: 0.4}, C], up=(0.35 * s, 1, 0.1))
        # the side falls over the shoulder and the front lock
        strand(m, X((0.4, -0.06, 9.5), (0.5, 0.0, 8.9), (0.68, 0.16, 8.25), (0.78, 0.4, 7.6), (0.7, 0.6, 6.7)), [(0.12, 0.24), (0.15, 0.34), (0.16, 0.36), (0.13, 0.26), (0, 0)],
               [H, H, {H: 0.5, A: 0.5}, A, {A: 0.5, B: 0.5}], up=(0, 1, 0))
        strand(m, X((0.36, -0.42, 9.52), (0.44, -0.5, 9.1), (0.5, -0.56, 8.4), (0.56, -0.8, 7.75), (0.5, -1.08, 6.98)), [(0.06, 0.08), (0.1, 0.12), (0.14, 0.12), (0.12, 0.1), (0, 0)],
               [H, H, {H: 0.4, f"Lock_{'L' if s > 0 else 'R'}": 0.6}] + [f"Lock_{'L' if s > 0 else 'R'}"] * 2, up=(0.55 * s, -0.8, 0))
    strand(m, [(0, 0.3, 9.45), (0, 0.72, 8.7), (0, 1.0, 7.7), (0, 1.02, 6.4), (0, 1.12, 5.4), (0.02, 0.98, 3.42)], [(0.3, 0.2), (0.4, 0.26), (0.46, 0.26), (0.42, 0.28), (0.44, 0.28), (0, 0)],
           [H, {H: 0.55, A: 0.45}, A, B, {B: 0.4, C: 0.6}, C])
    strand(m, [(0, 0.42, 9.5), (0, 0.86, 8.6), (0.03, 1.32, 7.55), (-0.04, 1.42, 6.8), (-0.12, 1.66, 5.7)], [(0.28, 0.14), (0.36, 0.2), (0.44, 0.22), (0.27, 0.18), (0, 0)],
           [H, {H: 0.5, A: 0.5}, A, {A: 0.5, B: 0.5}, B])


CY = -0.25  # the skirt's centre line sits a little forward


def torso(m):
    def ring(z, rx, ry, cy, dz=None, dy=None):
        dz, dy = dz or {}, dy or {}
        return [(rx * math.sin(math.tau * k / 12), cy - ry * math.cos(math.tau * k / 12) - dy.get(min(k, 12 - k), 0), z + dz.get(min(k, 12 - k), 0)) for k in range(12)]
    m.limb([(0, -0.2, 8.35), (0, -0.22, 8.85)], [(0.2, 0.2), (0.17, 0.17)], "skin3", ["Chest", "Head"], up=(0, 1, 0))
    rings = [ring(8.52, 0.25, 0.25, -0.2), ring(8.02, 0.27, 0.27, -0.2), ring(7.8, 0.55, 0.4, -0.17, {0: -0.3, 1: -0.12, 2: 0.0}, {0: 0.17, 1: 0.12}), ring(7.32, 0.58, 0.5, -0.2, {0: 0.03}, {0: 0.14, 1: 0.2, 2: 0.06}),
             ring(6.5, 0.46, 0.4, -0.26), ring(5.9, 0.62, 0.52, -0.25)]
    m.loft(rings, "crim", ["Chest", "Chest", "Chest", "Chest", {"Spine": 0.7, "Hips": 0.3}, "Hips"],
           colors=lambda i, k: ("lilac" if k in (0, 1, 10, 11) else "lilac2") if i < 2 else "crim1" if i == 2 and k in (0, 1, 10, 11) else "crim" if i == 2 or k in (0, 11) else "crim2")
    # the collar's front seam
    m.loft([[(-0.018, -0.44, 8.5), (0.018, -0.44, 8.5), (0, -0.475, 8.5)], [(-0.018, -0.46, 8.02), (0.018, -0.46, 8.02), (0, -0.495, 8.02)], [(-0.015, -0.72, 7.55), (0.015, -0.72, 7.55), (0, -0.76, 7.55)]], "lilac2", "Chest")
    # belt
    band = [ring(6.24, 0.5, 0.44, -0.26), ring(6.24, 0.58, 0.52, -0.26), ring(6.54, 0.54, 0.48, -0.26), ring(6.54, 0.44, 0.38, -0.26)]
    ids = [m.verts(r, {"Spine": 0.5, "Hips": 0.5}) for r in band]
    for i in range(4):
        for k in range(12):
            j = (k + 1) % 12
            m.face((ids[i][k], ids[i][j], ids[(i + 1) % 4][j], ids[(i + 1) % 4][k]), "sash2")
    emblem(m, (0, -0.86, 6.32), (1, 0, 0), (0, 0.18, 1), (0, -0.98, 0.18), 0.29, {"Spine": 0.5, "Hips": 0.5})


def loop(z, rx, ry, k, n=20):
    """Point k of the ten-sided skirt: odd points are the folds, even ones lie on the flat panels between them."""
    f = lambda j: V((rx * math.sin(math.tau * j / n), CY - ry * math.cos(math.tau * j / n), z))
    return f(k) if k % 2 else (f(k - 1) + f(k + 1)) / 2


def share(k, n=20):
    a = math.tau * k / n
    q = {"SkirtF": max(0, math.cos(a)), "SkirtB": max(0, -math.cos(a)), "Skirt_L": max(0, math.sin(a)), "Skirt_R": max(0, -math.sin(a))}
    q = {b: x * x for b, x in q.items() if x > 0.1}
    t = sum(q.values())
    return {b: x / t for b, x in q.items()}


def skirt(m):
    N = 20
    top = [loop(6.35, 0.52, 0.46, k) for k in range(N)]
    hip = [loop(5.55, 0.86, 0.74, k) for k in range(N)]
    knee = [loop(3.6, 1.55, 1.3, k) for k in range(N)]
    hem, band = [], []
    for k in range(N):
        a = math.tau * k / N
        low = k % 2 == 0
        z = (1.42 if min(k, N - k) not in (4, 6) else 1.52) if low else 1.9
        g = 2.08 if low else 2.03
        p = V((g * math.sin(a), CY - g * 0.84 * math.cos(a), z))
        hem.append(p)
        band.append(p.lerp(knee[k], 0.0) + (knee[k] - p).normalized() * 0.27)
    mixw = lambda t: [{**({"Hips": 1 - t} if t < 1 else {}), **{b: x * t for b, x in share(k).items()}} for k in range(N)]
    panel = {0: "crim", 1: "crim2", 2: "crim", 3: "crim2", 4: "crim2", 5: "crim"}
    col = lambda i, k: "pink" if i == 3 else panel[min(j := ((k + 1) // 2) % 10, 10 - j)]
    axis = V((0, CY, 6.0))
    m.drape([top, hip, knee, band, hem], lambda p: (V((axis.x, axis.y, p.z + 0.4)) - p).normalized() * 0.12, col, "crim3", [mixw(0), mixw(0.12), mixw(0.7), mixw(1), mixw(1)])
    # spirals on the two front side panels
    for s in (1, -1):
        k = 2 * s
        a, b, c, d = knee[(k - 1) % N], knee[(k + 1) % N], band[(k - 1) % N], band[(k + 1) % N]
        u = (b - a).normalized()
        down = ((c + d) / 2 - (a + b) / 2)
        o = (a + b) / 2 + down * 0.6
        n = u.cross(down).normalized()
        if n.dot(o - V((0, CY, o.z))) < 0:
            n.negate()
        v = -(down - u * down.dot(u)).normalized()
        if s < 0:
            pts = [(0.46, 0.05), (0.06, 0.47), (-0.42, 0.02), (-0.12, -0.44), (0.27, -0.2), (0.06, 0.12), (-0.12, -0.04)]
        else:
            pts = [(0.02, 0.45), (0.38, 0.06), (0.2, -0.4), (-0.18, -0.24), (-0.38, 0.05), (0.02, 0.45)]
        w = {**share(k % N)}
        # u runs left to right as the viewer sees it
        if (u.x > 0) == (s < 0) and u.x < 0:
            u = -u
        m.stroke(pts, (o, u, v, n), 0.055, 0.05, "pink", w)
        if s > 0:
            m.stroke([(-0.1, 0.0), (0.12, 0.0)], (o, u, v, n), 0.09, 0.05, "pink", w)
    # the wrap over the hip: short on her right, a long tail on her left; a second layer on top of it
    for lay, (off, hemz) in enumerate(((0.07, {0: 5.9, 1: 5.35, 2: 4.55, 3: 4.1, 4: 4.55, 5: 4.75, 6: 4.9, 7: 5.05, 8: 5.15, 9: 5.2, 10: 5.2, 11: 5.2, 12: 5.2, 13: 5.2, 14: 5.25, 15: 5.3, 16: 5.4, 17: 5.5, 18: 5.65, 19: 5.8}),
                                       (0.14, {0: 6.05, 1: 5.8, 2: 5.4, 3: 5.05, 4: 4.95, 5: 5.1, 6: 5.5}))):
        ks = range(20) if lay == 0 else range(7)
        t0, h0 = [], []
        for k in ks:
            out = V((math.sin(math.tau * k / N), -math.cos(math.tau * k / N), 0))
            t0.append(top[k] + out * off * 0.8)
            z = hemz[k]
            p = hip[k].lerp(top[k], (z - 5.55) / 0.8) if z > 5.55 else knee[k].lerp(hip[k], (z - 3.6) / 1.95)
            h0.append(p + out * (off + 0.03))
        w0, w1 = [{"Hips": 1.0}] * len(t0), [{"Hips": 1 - t, **{b: x * t for b, x in share(k).items()}} for k in ks for t in [min(0.55, max(0.05, (6.1 - hemz[k]) * 0.3))]]
        m.drape([t0, h0], lambda p: (V((0, CY, p.z)) - p).normalized() * 0.06, lambda i, k: "sash" if lay else ("sash" if k in (0, 1, 2, 17, 18, 19) else "sash2"), "sash2", [w0, w1], closed=lay == 0)


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        UA, FA, HA, FI, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot"))
        P = lambda *q: [mx(p, s) for p in q]
        shade = lambda *cs: lambda i, k: cs[min(i, len(cs) - 1)]
        # the two puffs, then the lilac cuff
        m.limb(P((0.86, 0.06, 7.98), (1.12, 0.08, 7.86), (1.22, 0.1, 7.42), (1.22, 0.12, 7.0), (1.22, 0.13, 6.72)), [(0.3, 0.32), (0.5, 0.52), (0.62, 0.64), (0.46, 0.48), (0.26, 0.28)], "crim",
               [{"Chest": 0.6, UA: 0.4}, {"Chest": 0.25, UA: 0.75}, UA, UA, UA], up=(0, -1, 0), n=7, rot=0.3, colors=shade("crim1", "crim1", "crim2", "crim3"))
        m.limb(P((1.2, 0.13, 6.8), (1.27, 0.15, 6.5), (1.4, 0.16, 6.08), (1.55, 0.13, 5.68)), [(0.26, 0.27), (0.29, 0.3), (0.46, 0.46), (0.27, 0.27)], "crim",
               [UA, {UA: 0.8, FA: 0.2}, {UA: 0.4, FA: 0.6}, FA], up=(0, -1, 0), n=6, rot=0.3, colors=shade("crim2", "crim1", "crim2"))
        m.limb(P((1.5, 0.13, 5.82), (1.6, 0.1, 5.55), (1.92, 0.0, 4.86)), [(0.22, 0.24), (0.24, 0.25), (0.16, 0.17)], "lilac", FA, up=(0, -1, 0), n=6, colors=lambda i, k: "lilac" if k in (0, 1, 5) else "lilac2")
        # hand: long palm, four fingers in a gentle claw, thumb forward, painted nails
        m.limb(P((1.88, 0.0, 4.98), (2.02, -0.02, 4.68), (2.2, -0.04, 4.32)), [(0.12, 0.13), (0.14, 0.24), (0.11, 0.27)], "skin", [{FA: 0.4, HA: 0.6}, HA, HA], up=(0, -1, 0), n=6)
        for y, ln in ((-0.24, 0.92), (-0.1, 1.0), (0.05, 0.94), (0.19, 0.8)):
            a, b, c, d = (2.17, y, 4.42), (2.34, y * 1.15, 4.32 - 0.32 * ln), (2.4, y * 1.2, 4.32 - 0.62 * ln), (2.36, y * 1.2, 4.32 - 0.95 * ln)
            m.limb(P(a, b, c), [(0.08, 0.075), (0.075, 0.07), (0.05, 0.05)], "skin", [HA, FI, FI], up=(0, -1, 0), n=4, rot=math.pi / 4)
            m.limb(P(V(c).lerp(V(b), 0.12), d), [(0.062, 0.06), (0, 0)], "nail", FI, up=(0, -1, 0), n=4, rot=math.pi / 4)
        m.limb(P((1.98, -0.16, 4.72), (1.98, -0.36, 4.42), (1.97, -0.4, 4.15)), [(0.09, 0.08), (0.08, 0.075), (0.055, 0.05)], "skin", HA, up=(0, -1, 0), n=4, rot=math.pi / 4)
        m.limb(P((1.97, -0.4, 4.19), (1.98, -0.39, 3.88)), [(0.065, 0.06), (0, 0)], "nail", HA, up=(0, -1, 0), n=4, rot=math.pi / 4)
        # leg and bare foot
        m.limb(P((0.34, -0.1, 5.6), (0.33, -0.2, 3.3), (0.33, -0.24, 2.9), (0.33, -0.02, 1.7), (0.33, 0.0, 0.95), (0.33, 0.02, 0.5)), [(0.32, 0.36), (0.26, 0.28), (0.25, 0.27), (0.25, 0.27), (0.18, 0.21), (0.2, 0.26)], "skin",
               [TH, {TH: 0.8, SH: 0.2}, {TH: 0.3, SH: 0.7}, SH, SH, {SH: 0.4, FO: 0.6}], up=(0, -1, 0), n=6, colors=lambda i, k: "crim3" if i < 3 else "skin")  # dark bloomers to mid-calf
        sec = lambda y, w, zt, x=0.36: P((x - w, y, 0), (x + w, y, 0), (x + w * 0.8, y, zt), (x - w * 0.8, y, zt))
        m.loft([sec(0.36, 0.15, 0.4, 0.33), sec(0.12, 0.2, 0.62, 0.33), sec(-0.35, 0.21, 0.5, 0.35), sec(-0.72, 0.3, 0.26)], "skin", FO)
        for i, (dx, w, y) in enumerate(((-0.24, 0.085, -0.98), (-0.08, 0.062, -1.0), (0.05, 0.058, -0.97), (0.165, 0.055, -0.92), (0.27, 0.05, -0.86))):
            q = lambda yy, ww, zt: P((0.36 + dx - ww, yy, 0), (0.36 + dx + ww, yy, 0), (0.36 + dx + ww * 0.8, yy, zt), (0.36 + dx - ww * 0.8, yy, zt))
            m.loft([q(-0.66, w * 0.95, 0.24), q(y + 0.08, w * 0.95, 0.19), q(y, w * 0.7, 0.11)], "skin", FO)
            nail = lambda yy, zt: P((0.36 + dx - w * 0.62, yy, 0.07), (0.36 + dx + w * 0.62, yy, 0.07), (0.36 + dx + w * 0.62, yy, zt), (0.36 + dx - w * 0.62, yy, zt))
            m.loft([nail(y + 0.09, 0.185), nail(y - 0.04, 0.12)], "nail", FO)


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    hat(m)
    hair(m)
    torso(m)
    skirt(m)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
