"""RB18 Monarch Jino, the shadow king: the figure behind die S03 (sheets Assets/Models/Enemies/_v2/_heroes/Jino_*.png). A tall calm man in a midnight coat with silver
edges and a hem of violet flame, raven feathers on his left shoulder, two curved daggers crossed at the back of his belt (each on its own bone, so a clip can draw it)."""
exec(open(os.path.join(HERE, "..", "heroes", "man.py"), encoding="utf8").read())

NAME, ID = "Jino", "RB18"
PORTRAIT = ((3.0, -13.4, 10.2), (0.0, -0.1, 9.5), 88)
HERO = ((8, -21, 8.2), (0, 0, 5.1), 50)
PAL = {
    "skin": ("FBD3B4", "EBB795", "C78E70", "8E5F4E"), "hair": ("4A4156", "302A3A", "1E1A26", "120F17"), "brow": "211B29", "ink": "17121D", "lip": "8E5648", "iris": "C48CFF",
    "coat": ("3E3850", "2A2536", "1C1925", "110F17"), "lining": ("7C35C8", "5A2499", "3F186E", "280F47"), "trim": ("DDD2F0", "B4A6CE", "83769E", "544A6A"),
    "feather": ("5A4684", "3D2E60", "281E42", "181229"), "vest": ("4C4756", "353140", "24212C", "16141B"), "plate": ("75707E", "565160", "3E3A47", "27242E"),
    "pants": ("363142", "26222F", "1A1721", "100E15"), "glove": ("7A6E9C", "554B74", "3A3352", "252036"), "boot": ("3E394A", "2A2633", "1C1922", "121016"), "steel": ("CFC9DA", "A29BB0", "746D82", "494454"),
    "blade": ("575067", "3D374A", "2A2534", "1A1621"), "edge": ("C07BFF", "9A48F0", "7630C4", "4F1E8A"), "gem": ("C98CFF", "9B4CF0", "7430C2", "481C80"), "flame": "9A4CF4",
}
HEAD_AT = (8.72, 0.75, 0.04)
WR, HK = (1.95, -0.16, 5.5), 0.62
_kn, _tip, _x = hand_bones(WR, HK)
_x.update(face_bones())
_x.update({"Fringe": ("Head", tuple(set_head((0.1, -0.9, 9.8))), tuple(set_head((-1.3, -1.2, 8.2)))), "Cape": ("UpperArm_L", (1.2, 0.0, 7.9), (2.2, 0.0, 6.6)),
           "Tail": ("Hips", (0, 0.6, 6.0), (0, 0.95, 4.2)), "TailB": ("Tail", (0, 0.95, 4.2), (0, 1.35, 1.7))})
for _s, _n in ((1, "L"), (-1, "R")):
    _x.update({f"Coat_{_n}": ("Hips", (0.7 * _s, -0.3, 6.0), (1.15 * _s, -0.45, 4.2)), f"CoatB_{_n}": (f"Coat_{_n}", (1.15 * _s, -0.45, 4.2), (1.65 * _s, -0.65, 1.7)),
               f"Dagger_{_n}": ("Hips", (0.62 * _s, 0.92, 6.72), (0.3 * _s, 1.02, 6.2))})
BONES = human((0, 0.0, 5.8), (0, 0.0, 7.0), (0, 0.0, 8.5), (0, -0.15, 10.25), (1.0, 0.0, 8.0), (1.5, 0.12, 6.75), WR, _kn, _tip, (0.42, 0.0, 5.6), (0.64, -0.06, 3.3), (0.76, 0.08, 0.75), (0.82, -0.9, 0.25), spine=(0, 0.0, 6.3), extra=_x)
COAT = ((8.44, 0.62, 0.46, 0.54), (8.16, 1.06, 0.6, 0.66), (7.4, 1.08, 0.74, 0.68), (6.7, 0.84, 0.64, 0.56), (6.2, 0.84, 0.66, 0.6), (4.9, 1.16, 0.84, 0.88), (3.6, 1.46, 0.98, 1.12), (1.5, 1.98, 1.16, 1.44))
WAIST, SKIRT = 6.25, (6.05, 4.2)
P_ = math.pi


def hair(m):
    """Everything is swept to his right: a heavy fringe over the right eye, long spikes to the side and back; the tips are read off the sheet."""
    haircap(m, "hair", low=8.95, rx=0.98, ry=1.0)
    hairback(m, "hair", low=7.7)
    for b, q, t, w, th, out, *bone in (
        # the fringe, from a parting over his left eye
        ((0.42, -0.62, 9.86), (-0.62, -1.62, 9.42), (-1.46, -1.2, 7.94), 0.5, 0.26, (-0.3, -1, 0.4), "Fringe"), ((0.5, -0.66, 9.76), (0.02, -1.42, 9.6), (-0.5, -1.34, 8.86), 0.32, 0.2, (-0.1, -1, 0.4), "Fringe"),
        ((0.25, -0.45, 9.9), (-1.0, -1.28, 9.88), (-2.0, -0.95, 8.66), 0.56, 0.32, (-0.5, -0.9, 0.7), "Fringe"),
        # to his right and up
        ((0.2, -0.3, 9.9), (-1.0, -0.78, 10.3), (-2.05, -0.55, 9.5), 0.6, 0.34, (-0.5, -0.6, 1)), ((0.3, -0.15, 9.8), (-0.62, -0.42, 10.62), (-1.62, -0.25, 10.34), 0.6, 0.36, (-0.3, -0.4, 1)),
        ((-0.3, -0.05, 9.2), (-1.35, -0.3, 9.3), (-2.0, -0.1, 8.5), 0.54, 0.32, (-0.9, -0.4, 0.6)), ((-0.45, 0.15, 8.7), (-1.14, 0.1, 8.55), (-1.42, 0.3, 7.76), 0.44, 0.28, (-1, 0, 0.3)),
        # his left, shorter
        ((0.1, -0.35, 9.8), (0.6, -0.62, 10.4), (1.2, -0.55, 10.2), 0.54, 0.32, (0.2, -0.5, 1)), ((0.3, -0.45, 9.6), (1.0, -0.88, 9.75), (1.46, -0.68, 9.1), 0.46, 0.28, (0.7, -0.8, 0.5)),
        ((0.45, -0.3, 9.2), (1.12, -0.5, 9.1), (1.32, -0.34, 8.3), 0.4, 0.25, (0.9, -0.5, 0.4)), ((0.45, 0.15, 8.8), (1.1, 0.14, 8.6), (1.26, 0.34, 7.86), 0.42, 0.26, (1, 0, 0.3)),
        # over the crown and back
        ((0.1, -0.3, 9.7), (-0.05, 0.35, 10.62), (-0.35, 1.15, 10.62), 0.62, 0.36, (0, -0.2, 1)), ((0.2, -0.1, 9.5), (0.72, 0.55, 10.12), (0.98, 1.4, 9.92), 0.58, 0.34, (0.4, 0.2, 1)), ((-0.3, -0.1, 9.5), (-0.95, 0.5, 10.1), (-1.42, 1.3, 9.92), 0.6, 0.34, (-0.4, 0.2, 1)),
        ((0.0, 0.2, 9.2), (0.0, 1.15, 9.66), (-0.1, 1.95, 9.3), 0.64, 0.34, (0, 0.8, 0.9)), ((0.3, 0.25, 8.9), (0.9, 0.95, 9.12), (1.22, 1.45, 8.6), 0.54, 0.3, (0.7, 0.8, 0.4)), ((-0.3, 0.25, 8.9), (-0.95, 0.95, 9.12), (-1.38, 1.45, 8.66), 0.56, 0.3, (-0.7, 0.8, 0.4)),
        ((0.2, 0.4, 8.6), (0.48, 1.12, 8.5), (0.62, 1.36, 7.74), 0.5, 0.27, (0.3, 1, 0)), ((-0.2, 0.4, 8.6), (-0.52, 1.12, 8.46), (-0.72, 1.36, 7.7), 0.5, 0.27, (-0.3, 1, 0)), ((0, 0.4, 8.4), (0, 1.14, 8.2), (-0.04, 1.2, 7.46), 0.46, 0.25, (0, 1, 0)),
        # sideburns
        ((0.7, -0.4, 9.0), (1.0, -0.74, 8.6), (0.82, -0.78, 7.86), 0.18, 0.13, (0.8, -0.8, 0)), ((-0.7, -0.4, 9.0), (-1.02, -0.74, 8.6), (-0.8, -0.78, 7.74), 0.2, 0.14, (-0.8, -0.8, 0)),
    ):
        leaf(m, b, q, t, w, th, out, bone[0] if bone else "Head", "hair")


FOLD, ROWS, OPEN, N = (0.02, 0.05, 0.11, 0.16), (6.4, 5.0, 3.6, 1.55), (0.42, 0.5, 0.56, 0.58), 9


def skirt(s, k, z, out=0.0):
    """A point of the skirt: k = 0 at the open edge in front .. N at the middle of the back, with its folds; z may go below the hem."""
    i = max(0, min(2, next((i for i in range(3) if z >= ROWS[i + 1]), 2)))
    t, k0 = (ROWS[i] - z) / (ROWS[i] - ROWS[i + 1]), min(N - 1, int(k))
    c = lambda i, j: on(s * lerp(OPEN[i], P_, j / N), ROWS[i], FOLD[i] * (1 + j % 2) * 0.6)
    e = lambda i: c(i, k0).lerp(c(i, k0 + 1), k - k0)
    p = e(i).lerp(e(i + 1), t)
    return p + V((p.x, p.y, 0)).normalized() * out


def skirt_w(s, k, z):
    return tail_w(s * lerp(OPEN[1], P_, k / N), z)


def coat(m, g):
    C = "Chest"
    inside = lambda p, d=0.09: V((-p.x, -p.y, 0)).normalized() * d
    outs = lambda pts: [V((p.x, p.y, 0)).normalized() for p in pts]
    for s in (1, -1):
        # the upper part, open over the vest, with a silver edge
        zs = (8.36, 8.12, 7.7, 7.2, 6.7, 6.2)
        ed = (0.8, 0.56, 0.46, 0.46, 0.5, 0.46)
        cols = (0, 0.14, 0.3, 0.46, 0.64, 0.82, 1)
        m.drape([[on(s * lerp(ed[i], P_, u), z, 0.03 * (k % 2)) for k, u in enumerate(cols)] for i, z in enumerate(zs)], inside, lambda i, k: "coat", "lining", [upper_w(z) for z in zs], closed=False)
        e = [on(s * (ed[i] + 0.02), z, 0.02) for i, z in enumerate(zs)]
        strip(m, e, outs(e), 0.055, 0.05, "trim", [upper_w(z) for z in zs])
        # the skirt with its silver edges
        m.drape([[skirt(s, k, z) for k in range(N + 1)] for z in ROWS], lambda p: inside(p, 0.1), lambda i, k: "coat", "lining", [[skirt_w(s, k, z) for k in range(N + 1)] for z in ROWS], closed=False)

        def seam(pts, half=0.05):
            q = [skirt(s, k, z, 0.02) for k, z in pts]
            strip(m, q, outs(q), half, 0.045, "trim", [skirt_w(s, k, z) for k, z in pts])
        seam([(0.06, z) for z in (6.36, 5.0, 3.6, 2.2)], 0.055)
        seam([(0.1, 3.75), (1.2, 3.0), (1.3, 2.2)], 0.04)
        seam([(7.0, z) for z in (6.1, 5.0, 3.6, 2.4)], 0.045)
        seam([(7.0, 3.5), (5.9, 2.9), (5.8, 2.1)], 0.04)
        # the hem burns: tongues of flame that lie on the cloth
        flames(g, lambda k, z: skirt(s, k, z, 0.045), lambda k, z: skirt_w(s, k, z), N, (1.3, 0.75, 1.65, 0.85, 1.25, 1.5), 1.46, lambda p: inside(p, 0.2))
    # the collar stands up to the jaw and opens like a cup
    M, rows = 11, []
    for z, rx, f, b, op, dz in ((8.2, 0.68, 0.52, 0.58, 0.56, -0.16), (8.62, 0.86, 0.7, 0.72, 0.66, 0.0), (9.16, 1.16, 1.0, 0.96, 0.74, 0.1)):
        r = []
        for k in range(M + 1):
            t = lerp(op, 2 * P_ - op, k / M)
            c = math.cos(t)
            r.append(V((rx * math.sin(t), -(f if c > 0 else b) * c, z + dz * (c > 0.5) - 0.1 * (c < -0.5) * (dz > 0))))
        rows.append(r)
    m.drape(rows, lambda p: V((-p.x, -p.y, 0.12)).normalized() * 0.08, lambda i, k: "coat", "lining", [C] * 3, closed=False)
    rim = [r[0] for r in rows] + rows[2][1:-1] + [r[-1] for r in rows[::-1]]
    strip(m, rim, [V((p.x, p.y, -0.2)).normalized() for p in rim], 0.05, 0.075, "trim", C)


def trunk(m):
    C, S_, H = "Chest", "Spine", "Hips"
    q = lambda z, k=1.0: [(0, on(0, z).y * k), (0.5 * on(1.57, z).x * k, on(0, z).y * 0.94 * k), (0.93 * on(1.57, z).x * k, on(0, z).y * 0.4 * k), (0.8 * on(1.57, z).x * k, on(P_, z).y * 0.7 * k), (0, on(P_, z).y * k)]
    f0 = len(m.f)
    hull(m, [(z, q(z, k)) for z, k in ((8.3, 0.86), (8.1, 0.84), (7.4, 0.86), (6.7, 0.9), (6.1, 0.9), (5.5, 0.84))], "vest", [C, C, C, {C: 0.4, S_: 0.6}, S_, H])
    front = m.surface(f0)
    # three plates down the chest, each a chevron over the next
    for pts, h, w in (([(-0.4, 8.14), (0.4, 8.14), (0.46, 7.6), (0.24, 7.42), (0, 7.26), (-0.24, 7.42), (-0.46, 7.6)], 0.1, C), ([(-0.44, 7.5), (0, 7.2), (0.44, 7.5), (0.4, 7.14), (0, 6.86), (-0.4, 7.14)], 0.07, C), ([(-0.4, 7.04), (0, 6.8), (0.4, 7.04), (0.36, 6.76), (0, 6.52), (-0.36, 6.76)], 0.07, {C: 0.4, S_: 0.6})):
        for a, b in ((0, 1),):
            m.decal(front, pts, h, "plate", w, sink=0.04)
    r = lambda z, k: ring(z, 0.44 * k, 0.42 * k, 0.42 * k, 10)
    m.loft([r(8.1, 1.3), r(8.32, 1.1), r(8.56, 1.06), r(8.6, 0.88)], "vest", [C, C, {C: 0.5, "Head": 0.5}, {C: 0.4, "Head": 0.6}])
    m.limb([(0, 0.02, 8.3), (0, 0.0, 9.05)], [(0.36, 0.36), (0.36, 0.36)], "skin", [{C: 0.5, "Head": 0.501}, {C: 0.001, "Head": 0.999}], up=(0, 1, 0), n=8, rot=EIGHTH)
    # the belt over the coat, a silver diamond in front
    b = lambda z, o: [on(math.tau * k / 14, 6.3, o) + V((0, 0, z - 6.3)) for k in range(14)]
    m.loft([b(6.06, -0.1), b(6.06, 0.15), b(6.46, 0.15), b(6.46, -0.1)], "glove", {S_: 0.5, H: 0.5})
    y = on(0, 6.3).y - 0.13
    dia = lambda r, d: [(0, d, 6.26 - r), (r, d, 6.26), (0, d, 6.26 + r), (-r, d, 6.26)]
    m.loft([dia(0.3, y), dia(0.3, y - 0.08), dia(0.16, y - 0.16)], "trim", {S_: 0.5, H: 0.5})
    # the vest ends in three hanging plates
    for x, z1, y0, half in ((0.34, 4.86, -0.6, 0.26), (-0.34, 4.86, -0.6, 0.26), (0, 4.5, -0.74, 0.3)):
        out = [(x - half, 6.1), (x + half, 6.1), (x + half * 0.9, z1 + 0.5), (x, z1), (x - half * 0.9, z1 + 0.5)]
        p = [V((u, y0 - 0.06 * (6.1 - z), z)) for u, z in out]
        w = [{H: 1}] * 2 + [{H: 0.75, "Thigh_L": 0.125 + 0.1 * (x > 0) - 0.1 * (x < 0), "Thigh_R": 0.125 + 0.1 * (x < 0) - 0.1 * (x > 0)}] * 3
        m.loft([p, [v + V((0, -0.09, 0)) for v in p]], "vest" if x else "plate", [w, w])


def feather(m, b, t, out, half, w):
    """A broad stiff feather with a ridge, widest near its end."""
    b, t = V(b), V(t)
    d = (t - b).normalized()
    n = (out - d * out.dot(d)).normalized()
    u = d.cross(n)
    rings = [[b.lerp(t, q) + n * (0.16 * k + arch), b.lerp(t, q) + u * half * k + n * arch, b.lerp(t, q) - n * (0.05 - arch), b.lerp(t, q) - u * half * k + n * arch] for q, k, arch in ((0, 0.55, -0.05), (0.42, 0.95, 0.05), (0.7, 1.0, 0.04))]
    m.loft(rings + [[t]], "feather", w)


def cape(m):
    """Raven feathers in four rows from the collar down over his left arm."""
    UA, C = "UpperArm_L", "Chest"
    c = V((0.66, 0.02, 0))
    for r, (n, f0, f1, z, R, L, D, h, w) in enumerate(((5, -46, 66, 7.62, 0.7, 1.16, 1.42, 0.38, {UA: 0.45, "Cape": 0.55}), (5, -60, 78, 8.0, 0.58, 1.08, 1.14, 0.37, {C: 0.15, UA: 0.5, "Cape": 0.35}), (5, -74, 96, 8.34, 0.42, 1.0, 0.92, 0.36, {C: 0.6, UA: 0.4}), (5, -88, 112, 8.62, 0.14, 0.9, 0.7, 0.33, C))):
        for k in range(n):
            a = math.radians(lerp(f0, f1, k / (n - 1)) + (13 if r % 2 else 0))
            d = V((math.cos(a), math.sin(a) * 0.82, 0))
            jag = 1 + 0.12 * ((k * 2 + r) % 3 - 1)
            b = c + d * R + V((0, 0, z))
            feather(m, b, b + d * L * jag - V((0, 0, D * jag)), d + V((0, 0, 0.75)), h, w)


def daggers(m):
    """Two curved blades crossed behind the belt, hilts up; every one on its own bone."""
    for s, n in ((1, "L"), (-1, "R")):
        B, y = f"Dagger_{n}", 1.0 + 0.16 * (s > 0)
        P = lambda x, z, d=0.0: V((x * s, y + d + 0.13 * (6.3 - z), z))
        # the blade runs from the guard down across the back: outer edge, ridge, back
        edge, spine = [(0.52, 5.98), (0.28, 5.44), (0.12, 5.36), (-0.42, 4.86), (-1.08, 4.66)], [(0.18, 6.2), (-0.02, 5.8), (-0.18, 5.64), (-0.56, 5.2), (-1.08, 4.66)]
        mid = [(a[0] * 0.62 + b[0] * 0.38, a[1] * 0.62 + b[1] * 0.38) for a, b in zip(edge, spine)]
        m.loft([[P(*spine[i]), P(*mid[i], 0.09 - 0.012 * i), P(*edge[i]), P(*mid[i], -0.09 + 0.012 * i)] for i in range(4)] + [[P(*spine[4])]], "blade", B, colors=lambda i, k: "edge" if k in (1, 2) else "blade")
        a, e = P(0.34, 6.1), P(0.72, 6.78)
        u = (e - a).normalized()
        m.limb([a, a.lerp(e, 0.85)], [(0.11, 0.11), (0.095, 0.095)], "glove", B, up=(0, 1, 0), n=6)
        v = (V((0, 1, 0)) - u * u.y).normalized()
        w = u.cross(v)
        sec = lambda p, a, b, d: [p + u * d + w * a, p + u * d + v * b, p + u * d - w * a, p + u * d - v * b]
        m.loft([sec(a, 0.12, 0.12, -0.17), sec(a, 0.4, 0.17, 0.0), sec(a, 0.14, 0.13, 0.17)], "steel", B)
        m.octa(a + v * 0.15, 0.1, 0.07, 0.15, "gem", B)
        m.loft([sec(e, 0.1, 0.1, -0.16), sec(e, 0.15, 0.15, 0.0), [e + u * 0.17]], "steel", B)


def limbs(m):
    C, H = "Chest", "Hips"
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        kw = dict(up=(0, -1, 0), n=6, rot=P_ / 6)
        m.limb(P((0.5, 0.02, 8.0 - 0.2 * (s > 0)), (1.04, 0.02, 7.94 - 0.24 * (s > 0)), (1.27, 0.06, 7.32), (1.48, 0.1, 6.75), (1.62, 0.04, 6.4)), [(0.4, 0.5), (0.5, 0.6), (0.45, 0.52), (0.37, 0.43), (0.36, 0.42)], "coat", [C, {C: 0.45, UA: 0.55}, UA, {UA: 0.5, FA: 0.5}, FA], **kw)
        # the gauntlet between two silver bands
        a, b = V((1.53, 0.09, 6.72)), V(WR) + V((-0.03, 0.02, 0.16))
        q = lambda t: mx(a.lerp(b, t), s)
        m.limb([q(0.12), q(0.5), q(1.0)], [(0.46, 0.5), (0.42, 0.46), (0.34, 0.38)], "glove", FA, **kw)
        for t0, t1, r in ((0.08, 0.24, 0.52), (0.84, 0.99, 0.42)):
            m.limb([q(t0 - 0.01), q(t0), q(t1), q(t1 + 0.01)], [(r * 0.8, r * 0.86), (r, r * 1.06), (r * 0.96, r * 1.02), (r * 0.76, r * 0.82)], "trim", FA, **kw)
        hero_hand(m, s, nm, WR, HK, "glove")
        # slim trousers into knee-high boots
        trouser(m, s, [(6.0, 0.34, 0.0, 0.44, 0.52, H), (5.0, 0.48, -0.01, 0.46, 0.54, {H: 0.35, TH: 0.65}), (3.3, 0.64, -0.05, 0.38, 0.44, {TH: 0.5, SH: 0.5}), (2.6, 0.7, 0.0, 0.36, 0.42, SH)], "pants")
        r = lambda z, a, b, y=0.08, x=0.76: [mx((x + a * math.cos(math.tau * (k + 0.5) / 8), y - b * math.sin(math.tau * (k + 0.5) / 8), z), s) for k in range(8)]
        m.loft([r(0.45, 0.36, 0.42), r(1.1, 0.36, 0.42), r(2.3, 0.44, 0.5, 0.04, 0.72), r(2.95, 0.46, 0.52, 0.0, 0.68), r(3.0, 0.38, 0.44, 0.0, 0.68)], "boot", [{SH: 0.3, FO: 0.7}, SH, SH, SH, SH])
        # a silver shin that ends in a point over the knee
        out = [(0.0, 1.05), (0.3, 1.2), (0.4, 2.5), (0.24, 2.86), (0.0, 3.5), (-0.24, 2.86), (-0.4, 2.5), (-0.3, 1.2)]
        yy = lambda x, z: -0.36 - 0.1 * (z - 1) / 2 + abs(x) * 0.62
        face = [V(mx((0.74 - 0.03 * (z - 1.0) + x, yy(x, z), z), s)) for x, z in out]
        mid = [V(mx((0.74 - 0.03 * (z - 1.0) + x * 0.35, yy(0, z) - 0.17, lerp(z, 2.3, 0.2)), s)) for x, z in out]
        m.loft([[p + V((0, 0.12, 0)) for p in face], face, mid], "steel", SH)
        m.loft([r(0.88, 0.4, 0.46), r(0.9, 0.52, 0.58), r(1.16, 0.52, 0.58), r(1.2, 0.4, 0.46)], "trim", SH)
        foot(m, s, nm, [(0.56, 0.77, 0.36, 0.72, 0.86), (0.13, 0.78, 0.42, 0.98, 0.8), (-0.4, 0.8, 0.46, 0.8, 0.78), (-0.9, 0.82, 0.45, 0.56, 0.82), (-1.2, 0.83, 0.34, 0.4, 0.86)], "boot")
        sole = lambda z, k: P(*[(0.8 + x * k, y * (0.5 + 0.5 * k), z) for x, y in ((-0.38, 0.64), (0.38, 0.64), (0.48, 0.0), (0.51, -0.75), (0.34, -1.3), (-0.32, -1.3), (-0.48, -0.75), (-0.44, 0.0))])
        m.loft([sole(0.0, 0.97), sole(0.05, 1.02), sole(0.18, 1.02), sole(0.2, 0.94)], "glove", FO)


def build():
    m, g = Mesh(), Mesh()
    hero_face(m, stern=0.6, jaw=1.1, glow=g, low=0.12)
    hair(m)
    place_head(m, g)
    for i, w in enumerate(m.w):  # the fringe moves on its own but belongs to the head
        if set(w) == {"Fringe"}:
            m.v[i] = set_head(m.v[i])
    trunk(m)
    coat(m, g)
    cape(m)
    daggers(m)
    limbs(m)
    return finish_build(m, g)
