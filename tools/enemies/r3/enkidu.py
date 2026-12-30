"""RB12 Enkiru, the Clay Wanderer: the figure behind die S10 (sheet References/R3_Uruk/RB12_Enkidu.png). Knee-long pale green hair with leaves,
two small ram horns, an off-white robe with grass on the hem, and from the elbows down arms like boulders of cracked red clay."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "Enkidu", "RB12"
PORTRAIT = ((3.0, -13.4, 9.3), (0.05, -0.1, 8.75), 60)
HERO = ((8, -21, 8.2), (-0.1, 0, 5.4), 50)
PAL = {"skin": ("FFE2CC", "FAD0B2", "D8A184", "9C6C54"), "hair": ("C4EC92", "9ED068", "72A848", "4A7A32"), "hairD": ("ACDA78", "84B852", "5C8E3A", "3C6828"), "clay": ("E58A62", "C8694A", "9A4A34", "682E22"), "crack": "4A1E18", "silk": ("F8F2EA", "EADFD6", "C6B6B2", "94858A"), "silkD": ("BCADAA", "A0908E", "786A6C", "524850"),
       "grass": ("8CCE3E", "6CB02E", "4A8424", "2E5A1C"), "leaf": ("BEF050", "96D836", "66A828", "40781E"), "rope": ("E0AE68", "C48E48", "926230", "5E3E20"), "horn": ("FBEBD2", "ECD6B8", "BE9E80", "86684E"),
       "ink": "2A1A16", "white": "FFFAF0", "iris": "B8D21E", "irisD": "5C7A10", "lip": "9C5648", "lash": "2E3A1C", "brow": "5E9038", "seed": "D8FF5A"}
_x = {"Rope": ("Hips", (0, -0.98, 5.4), (0, -1.3, 3.8))}
for _s, _n in ((1, "L"), (-1, "R")):
    _x.update({f"Mane_{_n}": ("Head", (0.55 * _s, 0.7, 8.6), (0.8 * _s, 1.3, 6.4)), f"ManeB_{_n}": (f"Mane_{_n}", (0.8 * _s, 1.3, 6.4), (0.95 * _s, 1.6, 4.3)), f"ManeC_{_n}": (f"ManeB_{_n}", (0.95 * _s, 1.6, 4.3), (1.05 * _s, 1.7, 2.0)),
               f"Lock_{_n}": ("Head", (1.0 * _s, -0.85, 8.2), (1.0 * _s, -1.1, 5.6))})
BONES = human((0, 0.0, 4.7), (0, 0.0, 5.95), (0, -0.05, 7.1), (0, -0.2, 9.4), (1.1, 0.0, 6.62), (1.86, 0.16, 5.5), (2.5, -0.2, 4.3), (2.62, -0.42, 3.3), (2.3, -0.5, 2.4),
              (0.62, 0.0, 4.5), (0.88, -0.05, 2.6), (1.0, 0.1, 0.95), (1.1, -1.0, 0.3), spine=(0, 0.0, 5.3), extra=_x)
EIGHTH = math.pi / 8


def arc(a, rx, ry, z, cy=0.0):
    return V((rx * math.sin(a), cy - ry * math.cos(a), z))


def leaf(m, root, d, n, l, w, bone, color="leaf"):
    """A folded leaf from root along d, its upper side to n."""
    root, d = V(root), V(d).normalized()
    n = (V(n) - d * V(n).dot(d)).normalized()
    u = d.cross(n)
    p = lambda t, x, h: root + d * l * t + u * w * x + n * w * h
    r = m.verts([p(0, 0, 0), p(0.32, 0.5, 0.16), p(0.68, 0.36, 0.1), p(1, 0, -0.12), p(0.68, -0.36, 0.1), p(0.32, -0.5, 0.16)], bone)
    (a, b), (c,) = m.verts([p(0.32, 0, -0.06), p(0.7, 0, -0.1)], bone), m.verts([p(0.45, 0, -0.3)], bone)
    for f in ((r[0], r[1], a), (r[1], r[2], b, a), (r[2], r[3], b), (r[3], r[4], b), (r[4], r[5], a, b), (r[5], r[0], a)):
        m.face(f, color)
    for k in range(6):
        m.face((r[(k + 1) % 6], r[k], c), color)


def tiles(m, rings, color, w, gap=0.05, lift=0.16, swell=0.1, seed=0):
    """Cracked clay: one cut stone per cell of a grid of rings, standing over a dark core."""
    rings = [[V(p) for p in r] for r in rings]
    n = len(rings[0])
    mid = [sum(r, V((0, 0, 0))) / n for r in rings]
    core = [[c.lerp(p, 0.9) for p in r] for c, r in zip(mid, rings)]
    m.loft(core, "crack", w)
    rnd = lambda i, k, q: math.sin(12.9898 * (i + 1) + 78.233 * (k % n + 1) + 37.7 * q + seed) * 43758.5453 % 1 - 0.5
    pt = {}
    for i, r in enumerate(rings):
        for k, p in enumerate(r):
            t = (rings[min(i + 1, len(rings) - 1)][k] - rings[max(i - 1, 0)][k])
            edge = i in (0, len(rings) - 1)
            pt[i, k] = p + (r[(k + 1) % n] - r[k - 1]) * 0.24 * rnd(i, k, 1) + (V((0, 0, 0)) if edge else t * 0.24 * rnd(i, k, 2))
    for i in range(len(rings) - 1):
        W = w[i] if isinstance(w, list) else w
        W1 = w[i + 1] if isinstance(w, list) else w
        for k in range(n):
            j = (k + 1) % n
            q = [pt[i, k], pt[i, j], pt[i + 1, j], pt[i + 1, k]]
            c = sum(q, V((0, 0, 0))) / 4
            out = (c - (mid[i] + mid[i + 1]) / 2).normalized()
            s = [p + (c - p).normalized() * min(gap, (c - p).length * 0.4) for p in q]
            ws = [W, W, W1, W1]
            lo = [m.verts([p - out * lift], ws[e])[0] for e, p in enumerate(s)]
            hi = [m.verts([p.lerp(c, 0.1) + out * 0.02], ws[e])[0] for e, p in enumerate(s)]
            (top,) = m.verts([c + out * (swell * (1 + rnd(i, k, 3))) + (q[1] - q[0]) * 0.3 * rnd(i, k, 4)], W)
            for e in range(4):
                f = (e + 1) % 4
                m.face((lo[e], lo[f], hi[f], hi[e]), color)
                m.face((hi[e], hi[f], top), color)


def head(m, g):
    H = "Head"
    m.limb([(0, 0.08, 6.7), (0, -0.05, 7.85)], [(0.46, 0.46), (0.42, 0.42)], "skin", ["Chest", H], up=(0, 1, 0), n=8, rot=EIGHTH)
    f0 = len(m.f)
    hull(m, [(7.42, [(0, -1.02), (0.2, -0.98), (0.36, -0.5), (0.3, 0.1), (0, 0.2)]), (7.66, [(0, -1.08), (0.44, -0.96), (0.64, -0.4), (0.5, 0.4), (0, 0.5)]), (8.0, [(0, -1.09), (0.62, -0.95), (0.82, -0.3), (0.6, 0.56), (0, 0.68)]),
             (8.45, [(0, -1.07), (0.64, -0.96), (0.86, -0.2), (0.64, 0.62), (0, 0.76)]), (9.0, [(0, -1.03), (0.6, -0.92), (0.84, -0.2), (0.62, 0.64), (0, 0.76)]), (9.4, [(0, -0.6), (0.36, -0.5), (0.5, 0), (0.36, 0.4), (0, 0.5)])], "skin", H)
    skin = m.surface(f0)
    m.loft([[(-0.05, -1.03, 8.2), (0.05, -1.03, 8.2), (0, -1.09, 8.2)], [(-0.1, -1.03, 7.96), (0.1, -1.03, 7.96), (0, -1.2, 7.97)], [(-0.06, -1.03, 7.91), (0.06, -1.03, 7.91), (0, -1.08, 7.91)]], "skin", H)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        D = lambda pts, h, c: m.decal(skin, side(pts), h, c, H)
        D([(0.19, 8.2), (0.32, 8.05), (0.56, 8.06), (0.7, 8.22), (0.67, 8.4), (0.4, 8.42), (0.21, 8.33)], 0.04, "white")
        D([(0.33, 8.055), (0.53, 8.065), (0.58, 8.24), (0.54, 8.42), (0.36, 8.42), (0.29, 8.22)], 0.06, "iris")
        D([(0.395, 8.14), (0.475, 8.14), (0.485, 8.38), (0.395, 8.38)], 0.08, "irisD")
        D([(0.15, 8.36), (0.4, 8.41), (0.62, 8.375), (0.77, 8.19), (0.82, 8.28), (0.68, 8.46), (0.4, 8.5), (0.15, 8.43)], 0.11, "lash")
        D([(0.17, 8.72), (0.42, 8.8), (0.68, 8.74), (0.72, 8.8), (0.42, 8.9), (0.16, 8.82)], 0.1, "brow")
        ear(m, s)
        P = lambda *q: [mx(p, s) for p in q]
        o = lambda x, y, z: mx((x, y, z), s)
        # the fringe parts over the brow; two sheets a side sweep out and end in points
        for b, q, t, w, th in (((0.08, -0.72, 9.78), (0.46, -1.3, 9.2), (0.86, -1.12, 8.5), 0.36, 0.2), ((0.3, -0.66, 9.76), (0.86, -1.08, 9.16), (1.26, -0.92, 8.0), 0.4, 0.22), ((0.62, -0.4, 9.66), (1.12, -0.66, 9.0), (1.5, -0.4, 7.7), 0.42, 0.22), ((0.1, -0.76, 9.74), (0.24, -1.26, 9.34), (0.3, -1.22, 8.82), 0.18, 0.14)):
            m.lock(*P(b, q, t), w, th, "hair", H, out=o(0.5, -1, 0.25), seg=(0.0, 0.42, 0.76), prof=(0.8, 1.0, 0.8))
        # the long lock in front of the ear
        L = f"Lock_{_nm(s)}"
        m.limb(P((0.86, -0.7, 9.1), (0.98, -0.94, 8.4), (0.98, -1.06, 7.5), (0.94, -1.14, 6.7), (1.02, -1.14, 6.1), (0.96, -1.18, 5.3)), [(0.2, 0.16), (0.27, 0.19), (0.25, 0.18), (0.24, 0.17), (0.19, 0.14), (0, 0)], "hair", [H, {H: 0.7, L: 0.3}, {H: 0.3, L: 0.7}, L, L, L], up=o(0.35, -1, 0), n=5)
    m.decal(skin, [(-0.24, 7.79), (0.0, 7.72), (0.24, 7.79), (0.26, 7.83), (0.0, 7.765), (-0.26, 7.83)], 0.035, "lip", H)
    haircap(m, "hair", low=8.75, rx=0.94, ry=0.98)
    hairback(m, "hair", low=7.45)
    horns(m)


def _nm(s):
    return "L" if s > 0 else "R"


def horns(m):
    """Two small ram horns, rolled up beside the brow."""
    for s in (1, -1):
        c, u, n = V((1.26, -0.5, 9.06)), V((0.86, -0.5, 0)).normalized(), V((-0.5, -0.86, 0)).normalized()
        pts, sz = [V((0.6, -0.26, 9.36))], [(0.28, 0.28)]
        for k in range(11):
            a = -0.75 + k * 0.8
            r = 0.52 * (1 - 0.075 * k)
            pts.append(c + u * r * math.sin(a) + V((0, 0, r * math.cos(a))) + n * 0.045 * k)
            sz.append((0.27 * (1 - 0.07 * k), 0.27 * (1 - 0.07 * k)) if k < 10 else (0, 0))
        m.limb([mx(p, s) for p in pts], sz, "horn", "Head", up=mx(n, s), n=6)


def mane(m):
    """The hair: thick flat strands from the crown to the knees, every one with its own length."""
    rows = ((9.72, 0.5, 0.5, 0.05), (9.2, 1.06, 1.1, 0.0), (8.2, 1.2, 1.22, 0.06), (7.1, 1.26, 1.26, 0.18), (6.0, 1.4, 1.3, 0.34), (4.8, 1.55, 1.34, 0.44), (3.6, 1.62, 1.36, 0.5))
    lay = ((1.62, 4.7, 0.42, 0), (2.0, 3.0, 0.46, 1), (2.4, 2.2, 0.46, 0), (2.78, 2.9, 0.44, 1), (math.pi, 1.7, 0.46, 0))
    seen = [(a, z, w, k, s) for a, z, w, k in lay for s in ((1, -1) if a < 3.1 else (1,))]
    for a, tip, w, under, s in seen:
        A, B, C = (f"{b}_{_nm(s)}" for b in ("Mane", "ManeB", "ManeC"))
        mid = a > 3.1
        pair = lambda b, t: ({b: t} if not mid else {b: t / 2, b[:-1] + "R": t / 2})
        pts, sz, up, ws = [], [], [], []
        for i, (z, rx, ry, cy) in enumerate(rows):
            if z < tip + 0.5:
                break
            q = a if i else a * 0.9
            wave = 0.07 * (1 if (i + under) % 2 else -1)
            k = 0.94 if under else 1.08
            pts.append(mx(arc(q + wave, rx * k, ry * k, z, cy), s))
            sz.append((w * (0.6, 1.0, 1.14, 1.2, 1.16, 1.1, 0.94)[i], (0.14, 0.26, 0.34, 0.36, 0.34, 0.32, 0.26)[i]))
            up.append(mx((math.sin(q), -math.cos(q), 0.15), s))
            f = (z - 6.0) / 2.6
            ws.append("Head" if z > 8.4 else {**pair(A, min(1, max(0, (z - 5.6) / 1.4))), **pair(B, max(0, 1 - abs(z - 5.2) / 1.5)), **pair(C, min(1, max(0, (4.9 - z) / 1.4))), **({"Head": 0.5} if z > 7.6 else {})})
        z, rx, ry, cy = tip, 1.66, 1.4, 0.54
        pts.append(mx(arc(a + 0.06 * (1 if under else -1), rx, ry, z, cy), s))
        sz.append((0, 0))
        up.append(up[-1])
        ws.append(pair(C if tip < 4 else B, 1.0))
        m.limb(pts, sz, "hairD" if under else "hair", ws, up=up, n=4)
    # leaves caught in it
    for a, z, turn, s in ((1.5, 7.9, 0.5, 1), (1.86, 6.5, -0.4, 1), (2.5, 5.3, 0.6, 1), (1.7, 7.3, 0.1, -1), (2.2, 6.0, 0.7, -1), (2.0, 4.4, -0.3, -1), (2.96, 6.7, 0.5, 1), (2.8, 3.7, 0.4, -1)):
        n = V((math.sin(a), -math.cos(a), 0))
        root = arc(a, 1.36 + 0.03 * (8 - z), 1.42, z, 0.1 + 0.08 * (8 - z))
        b = f"Mane_{_nm(s)}" if z > 6 else f"ManeB_{_nm(s)}" if z > 4.2 else f"ManeC_{_nm(s)}"
        side = V((math.cos(a), math.sin(a), 0))
        leaf(m, mx(root, s), mx(n * 0.8 + side * turn + V((0, 0, 0.4)), s), mx(V((0, 0, 1)) - n * 0.2, s), 0.85, 0.62, b)


# The robe lies on this surface: height -> (rx, ry).
_S = ((5.6, 0.86, 0.78), (4.6, 1.1, 0.98), (3.4, 1.46, 1.22), (2.0, 1.84, 1.46))


def on(a, z, out=0.0):
    for (z0, x0, y0), (z1, x1, y1) in zip(_S, _S[1:]):
        if z >= z1:
            break
    t = min(1.3, max(0, (z0 - z) / (z0 - z1)))
    return arc(a, lerp(x0, x1, t) + out, lerp(y0, y1, t) + out, z, 0.04)


def gown_w(a, z):
    k = 0.6 * smooth((5.0 - z) / 3.0) * (0.35 + 0.65 * abs(math.sin(a)))
    return {"Hips": 1 - k, "Thigh_L" if math.sin(a) >= 0 else "Thigh_R": k + 1e-4}


def robe(m):
    C, S, H = "Chest", "Spine", "Hips"
    hull(m, [(6.98, [(0, -0.5), (0.5, -0.48), (0.8, -0.05), (0.52, 0.46), (0, 0.48)]), (6.5, [(0, -0.82), (0.6, -0.78), (1.0, -0.15), (0.76, 0.6), (0, 0.62)]), (6.0, [(0, -0.84), (0.56, -0.78), (0.96, -0.15), (0.72, 0.58), (0, 0.58)]), (5.5, [(0, -0.74), (0.48, -0.7), (0.84, -0.1), (0.64, 0.54), (0, 0.56)]), (4.9, [(0, -0.76), (0.5, -0.72), (0.98, -0.1), (0.78, 0.6), (0, 0.6)])], "silk", [C, C, C, S, H])
    m.limb([(0, 0.05, 6.6), (0, 0.0, 7.06)], [(0.62, 0.56), (0.42, 0.42)], "skin", C, up=(0, 1, 0), n=8, rot=EIGHTH)
    # the wide neck: two folds that meet in a point on the chest
    N = 12
    for z, r0, r1, dz, tip, q in ((7.0, 0.62, 1.3, 0.46, 0.5, 0.12), (7.26, 0.56, 1.06, 0.34, 0.42, 0.16)):
        rows = []
        for t in (0, 1):
            rr = []
            for k in range(N):
                a = math.tau * k / N
                f = max(0, math.cos(a)) ** 6
                r = lerp(r0, r1, t)
                rr.append(V((r * math.sin(a), 0.03 - r * (0.82 + 0.06 * f) * math.cos(a), z - t * dz - (0.4 + 0.6 * t) * tip * f + 0.04 * t * (k % 2))))
            rows.append(rr)
        m.drape(rows, lambda p, q=q: V((-p.x, -p.y, -0.9)).normalized() * q, lambda i, k: "silk", "silk", [C, C])
    # skirts: a front and a back panel over two sides, slit to the belt
    lo = lambda z: lerp(0.5, 0.56, (5.5 - z) / 3.4)
    P = math.pi
    for a0, a1, hem, out, n in ((lambda z: -lo(z), lo, 2.05, 0.12, 6), (lambda z: P - lo(z), lambda z: P + lo(z), 1.95, 0.12, 6), (lambda z: lo(z) + 0.05, lambda z: P - lo(z) - 0.05, 2.25, 0.04, 8), (lambda z: P + lo(z) + 0.05, lambda z: 2 * P - lo(z) - 0.05, 2.25, 0.04, 8)):
        an = lambda u, z: lerp(a0(z), a1(z), u)
        zs = [5.5, 4.5, 3.3, hem]
        fold = lambda i, k: 0.07 * (k % 2) * i / 3 * (0 < k < n)
        m.drape([[on(an(k / n, z), z, out - fold(i, k)) for k in range(n + 1)] for i, z in enumerate(zs)], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.13, lambda i, k: "silk", "silkD", [[gown_w(an(k / n, z), z) for k in range(n + 1)] for z in zs], closed=False)
        # grass grows up from the hem
        g = n * 2
        h = lambda k: hem + (0.24 if k % 2 == 0 else 0.62 + 0.5 * abs(math.sin(k * 2.3 + a0(3))))
        m.drape([[on(an(k / g, h(k)), h(k), out + 0.04) for k in range(g + 1)], [on(an(k / g, hem), hem - 0.03, out + 0.05) for k in range(g + 1)]], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.2, lambda i, k: "grass", "grass", [[gown_w(an(k / g, h(k)), h(k)) for k in range(g + 1)], [gown_w(an(k / g, hem), hem) for k in range(g + 1)]], closed=False)
    # rope belt: a wooden ring and two loose ends
    r = lambda z, e: ring(z, 0.96 + e, 0.86 + e, 0.86 + e, 14, 0.9)
    m.loft([r(5.3, -0.2), r(5.32, 0.04), r(5.46, 0.13), r(5.6, 0.04), r(5.62, -0.2)], "rope", S)
    q = [(0.36 * math.cos(math.tau * k / 8), -1.02, 5.44 + 0.36 * math.sin(math.tau * k / 8)) for k in range(9)]
    m.limb(q, [(0.15, 0.15)] * 9, "rope", S, up=(0, -1, 0), n=5)
    for s, z in ((1, 3.5), (-1, 3.75)):
        m.limb([(0.14 * s, -1.08, 5.2), (0.24 * s, -1.26, 4.6), (0.3 * s, -1.42, z + 0.3)], [(0.1, 0.1)] * 3, "rope", ["Hips", "Rope", "Rope"], up=(1, 0, 0), n=5)
        m.limb([(0.3 * s, -1.4, z + 0.4), (0.3 * s, -1.42, z + 0.3), (0.3 * s, -1.44, z + 0.14), (0.32 * s, -1.5, z - 0.32)], [(0.12, 0.12), (0.2, 0.2), (0.15, 0.15), (0.23, 0.23)], "rope", "Rope", up=(0, -1, 0), n=6)


def limbs(m, g):
    C, H = "Chest", "Hips"
    path = [V(p) for p in ((1.1, 0.0, 6.62), (1.5, 0.08, 6.1), (1.86, 0.16, 5.5), (2.18, 0.0, 4.95), (2.5, -0.2, 4.3))]
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, FI, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot"))
        # sleeve: wide, cut above the elbow
        d = (path[2] - path[0]).normalized()
        e = lambda t: path[0] + d * t
        m.limb(P((0.55, 0.0, 6.66), e(-0.08), e(0.35), e(1.0), e(1.02), e(0.6)), [(0.5, 0.56), (0.66, 0.7), (0.74, 0.78), (0.98, 1.0), (0.84, 0.86), (0.5, 0.5)], "silk", [C, {C: 0.45, UA: 0.55}, UA, UA, UA, UA], up=(0, -1, 0), n=8, rot=EIGHTH)
        # the arm: cracked stones round a dark core, thicker and thicker
        def rg(c, t, a, b, n=6):
            t = V(t).normalized()
            u = (V((0, -1, 0)) - t * -t.y).normalized()
            v = t.cross(u)
            return P(*[V(c) + v * a * math.cos(math.tau * k / n) + u * b * math.sin(math.tau * k / n) for k in range(n)][::s])
        t1, t2 = path[3] - path[1], path[4] - path[2]
        tiles(m, [rg(path[1].lerp(path[2], 0.2), t1, 0.5, 0.54), rg(path[2], t1, 0.66, 0.7), rg(path[3], t2, 0.86, 0.92), rg(path[4] + V((0.05, -0.06, -0.12)), t2, 0.98, 1.06)], "clay", [UA, {UA: 0.45, FA: 0.55}, FA, {FA: 0.8, HA: 0.2}], seed=3 * s)
        boulder(m, g, s, nm, V((2.56, -0.3, 4.34)))
        for c, dr, n, l, b in (((2.3, 0.45, 5.35), (0.75, 0.3, 0.75), (-0.4, -0.2, 1), 0.95, FA), ((2.2, -0.6, 5.2), (0.55, -0.7, 0.75), (-0.2, 0.3, 1), 0.8, FA), ((2.95, 0.1, 4.75), (1, -0.1, 0.6), (-0.3, 0, 1), 0.85, FA)):
            leaf(m, mx(c, s), mx(dr, s), mx(n, s), l, 0.66, b)
        leg(m, s, nm, [(4.7, 0.42, 0.0, 0.5, 0.6, H), (3.7, 0.68, 0.0, 0.72, 0.8, {H: 0.35, TH: 0.65}), (2.7, 0.86, -0.04, 0.78, 0.84, {TH: 0.6, SH: 0.4}), (1.8, 0.94, 0.0, 0.92, 0.96, SH), (1.3, 0.98, 0.06, 0.6, 0.64, SH)], "silk")
        rf = lambda z, cy, a, b: P(*[(1.0 + a * math.cos(math.tau * (k + 0.5) / 6), cy - b * math.sin(math.tau * (k + 0.5) / 6), z) for k in range(6)][::-s])
        tiles(m, [rf(0.62, 0.12, 0.74, 0.84), rf(1.46, 0.1, 0.62, 0.68)], "clay", [{SH: 0.3, FO: 0.7}, SH], seed=5 * s)
        # clay feet, cut into three blocks
        m.loft([P((1.0 - a, y, 0.02), (1.0 + a, y, 0.02), (1.0 + a * 0.9, y, h), (1.0 - a * 0.9, y, h)) for y, a, h in ((0.82, 0.55, 0.62), (0.2, 0.66, 0.8), (-0.6, 0.72, 0.62), (-1.0, 0.6, 0.42))], "crack", FO)
        for x0, x1, y0, y1, h0, h1 in ((0.32, 1.68, 0.92, 0.1, 0.72, 0.92), (0.22, 0.98, 0.02, -1.3, 0.92, 0.5), (1.06, 1.84, 0.02, -1.14, 0.9, 0.46)):
            b = lambda y, h, k: P((lerp((x0 + x1) / 2, x0, k), y, 0), (lerp((x0 + x1) / 2, x1, k), y, 0), (lerp((x0 + x1) / 2, x1, k * 0.96), y, h * 0.66), (lerp((x0 + x1) / 2, x1, k * 0.6), y, h), (lerp((x0 + x1) / 2, x0, k * 0.6), y, h), (lerp((x0 + x1) / 2, x0, k * 0.96), y, h * 0.66))
            m.loft([b(y0, h0 * 0.92, 0.9), b(lerp(y0, y1, 0.2), h0, 1), b(lerp(y0, y1, 0.72), lerp(h0, h1, 0.7), 1), b(y1, h1 * 0.86, 0.8)], "clay", FO)


def boulder(m, g, s, nm, o):
    """The fist: a block of clay, four broken-off fingers and a thumb in front, a living seed in the back of the hand."""
    HA, FI = f"Hand_{nm}", f"Fingers_{nm}"
    P = lambda *q: [mx(o + V(p), s) for p in q]
    r = lambda z, a, b, x=0.0, c=0.28: P((x - a, -b + c, z), (x - a + c, -b, z), (x + a - c, -b, z), (x + a, -b + c, z), (x + a, b - c, z), (x + a - c, b, z), (x - a + c, b, z), (x - a, b - c, z))
    m.loft([r(-0.1, 0.8, 0.86), r(-0.9, 0.98, 1.06, 0.04), r(-1.9, 0.5, 0.8, 0.0)], "crack", HA)
    ring8 = lambda z, a, b, x=0.0: [r(z, a, b, x, 0.4)[k] for k in ((0, 1, 2, 3, 4, 5, 6, 7) if s < 0 else (7, 6, 5, 4, 3, 2, 1, 0))]
    tiles(m, [ring8(0.16, 0.66, 0.74), ring8(-0.42, 1.14, 1.2, 0.04), ring8(-1.12, 1.2, 1.24, 0.06), ring8(-1.42, 1.06, 1.12, 0.05)], "clay", HA, gap=0.045, swell=0.07, seed=11 + s)
    for i in range(4):  # knuckle block and folded block
        y = -0.84 + 0.56 * i
        l = (0.0, 0.1, 0.06, -0.08)[i]
        q = 1 - 0.12 * abs(i - 1.5)
        m.limb(P((0.7, y, -1.2), (0.76 * q, y, -1.6), (0.48 * q, y * 0.98, -1.98 - l), (-0.05, y * 0.96, -2.08 - l), (-0.5 * q, y * 0.95, -1.82 - l), (-0.52, y * 0.95, -1.3)), [(0.5, 0.36), (0.62, 0.375), (0.66, 0.375), (0.66, 0.37), (0.62, 0.36), (0.5, 0.3)], "clay", [HA, {HA: 0.4, FI: 0.6}, FI, FI, FI, FI], up=(0, 1, 0), n=4, rot=math.pi / 4)
    m.limb(P((-0.62, -0.9, -0.3), (-0.98, -1.06, -0.9), (-0.72, -1.2, -1.5)), [(0.42, 0.46), (0.48, 0.5), (0.36, 0.38)], "clay", HA, up=(0, -1, 0), n=5, rot=0.4)
    c, n = V((1.24, 0.0, -0.74)), V((1, 0, 0.02))
    q = lambda k, d: P(*[c + n * d + V((0, y * k, z * k)) for y, z in ((0, -0.36), (0.22, 0), (0, 0.4), (-0.22, 0))])
    m.loft([q(1.45, -0.25), q(1.45, 0.02), q(1.2, 0.07)], "crack", HA)
    g.loft([q(1.0, 0.03), q(1.0, 0.1), q(0.2, 0.2)], "seed", HA)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    mane(m)
    robe(m)
    limbs(m, g)
    grow_head(m, g, 1.12)
    return finish_build(m, g)
