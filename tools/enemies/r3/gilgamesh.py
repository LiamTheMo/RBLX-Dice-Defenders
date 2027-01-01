"""RB10 King Gilga: the man behind die S08 (sheet References/R3_Uruk/RB10_Gilgamesh.png). The golden king: gold plate from collar to boot over a dark
crimson suit, hair swept up like a flame, winged shoulders in three layers, a crimson waist cloth. His own marks: the eight-petalled rosette, thin crimson lines (colour key "blue") that
run in the steps of his city wall, the crescent axe."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "Gilgamesh", "RB10"
PORTRAIT = ((3.6, -13.4, 10.6), (0.12, -0.1, 10.5), 92)
HERO = ((9, -22, 8.6), (-0.3, 0, 5.9), 52)
PAL = {"skin": ("FFDFC2", "F8C8A2", "D39A74", "98664A"), "hair": ("FFE276", "F8C638", "D8962A", "98651C"), "gold": ("FFDA54", "F8BA20", "CC8C16", "865A12"), "blue": ("B01A30", "8E1020", "650A18", "3E0610"), "suit": ("5E1424", "440D19", "2E0811", "1C050A"),
       "sash": ("E04A5C", "BE2C42", "881C30", "57111E"), "ink": "18121C", "white": "FFF6F0", "iris": "E01F36", "lip": "8E4433", "amber": "FF8A1E"}
# the upper body is drawn at the size of the other figures and then set on longer legs (reshape); BONES are the finished ones
LIFT = lambda z: 6.1 + (z - 4.9) * 1.08
NECK, TALL, PALM = (0, -0.05, 7.2), (0.98, 0.98, 1.2), 0.8
ARM, WRIST, FIST = LIFT(6.75) - 6.75, (2.62, -0.25, 3.95), (-2.87, -1.42, 5.35)


def on_neck(q):
    return (NECK[0] + (q[0] - NECK[0]) * TALL[0], NECK[1] + (q[1] - NECK[1]) * TALL[1], LIFT(NECK[2]) + (q[2] - NECK[2]) * TALL[2])


def on_wrist(q, o):
    return tuple(o[i] + (q[i] - o[i]) * PALM + (ARM if i == 2 else 0) for i in range(3))


_up = lambda q: (q[0], q[1], q[2] + ARM)
_x = {"Cape": ("Hips", (0, 1.0, 5.95), (0, 1.35, 3.9)), "CapeB": ("Cape", (0, 1.35, 3.9), (0, 1.75, 1.5)),
      "UpperArm_R": ("Chest", _up((-1.5, 0.0, 6.75)), _up((-2.25, 0.35, 5.6))), "Forearm_R": ("UpperArm_R", _up((-2.25, 0.35, 5.6)), _up((-2.8, -0.85, 5.35))), "Hand_R": ("Forearm_R", _up((-2.8, -0.85, 5.35)), on_wrist((-2.85, -1.5, 5.35), FIST)), "Fingers_R": ("Hand_R", on_wrist((-2.85, -1.5, 5.35), FIST), on_wrist((-2.55, -1.6, 5.35), FIST))}
_h = human((0, 0.0, LIFT(4.4)), (0, 0.0, LIFT(5.9)), (0, -0.05, LIFT(7.2)), on_neck((0, -0.2, 9.4)), _up((1.5, 0.0, 6.75)), _up((2.25, 0.15, 5.35)), _up(WRIST), on_wrist((2.72, -0.35, 3.0), WRIST), on_wrist((2.42, -0.35, 2.4), WRIST),
           (0.68, 0.0, 5.5), (1.06, -0.05, 3.1), (1.2, 0.1, 0.8), (1.32, -1.0, 0.3), spine=(0, 0.0, LIFT(5.1)), extra={k: v for k, v in _x.items() if k[-2:] == "_R"})
BONES = {**_h, **{k: v for k, v in _x.items() if k not in _h}}
AXE = FIST[:2]
EIGHTH = math.pi / 8


def wall(xs, z, h):
    """The line of his wall: runs level and steps up and down at every x."""
    out = []
    for i, x in enumerate(xs):
        y = z + h * (i % 2)
        out += [(x, z + h * ((i - 1) % 2)), (x, y)] if 0 < i < len(xs) - 1 else [(x, y if i == 0 else z + h * ((i - 1) % 2))]
    return out


def leaf(m, b, q, t, w, th, out, bone="Head", color="hair"):
    """A long lock that stays flat in its own bend, however far the tip turns up: b to t by way of q, the ridge on the `out` side."""
    b, q, t = V(b), V(q), V(t)
    s = (q - b).cross(t - q).normalized()
    if s.cross(q - b).dot(V(out)) < 0:
        s = -s
    rings = []
    for u, k in ((0.0, 0.72), (0.2, 1.0), (0.42, 0.97), (0.64, 0.72), (0.84, 0.36)):
        p, d = b * (1 - u) ** 2 + q * (2 * u * (1 - u)) + t * u * u, ((q - b) * (1 - u) + (t - q) * u).normalized()
        n = s.cross(d)
        rings.append([p + n * th * k, p + d.cross(n) * w * k, p - n * th * 0.55 * k, p - d.cross(n) * w * k])
    m.loft(rings + [[t]], color, bone)


def head(m, g):
    H = "Head"
    skin = face(m, neck=0.52, k=1.02)
    nose(m, z=0.08)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        D = lambda q, h, c: m.decal(skin, side(q), h, c, H)
        ear(m, s)
        D([(0.15, 8.29), (0.42, 8.21), (0.6, 8.27), (0.67, 8.47), (0.4, 8.42), (0.15, 8.35)], 0.03, "white")
        D([(0.25, 8.25), (0.46, 8.21), (0.5, 8.44), (0.26, 8.38)], 0.055, "iris")
        D([(0.325, 8.27), (0.405, 8.255), (0.42, 8.4), (0.335, 8.375)], 0.075, "ink")
        D([(0.1, 8.32), (0.4, 8.41), (0.68, 8.45), (0.8, 8.6), (0.4, 8.5), (0.1, 8.4)], 0.1, "ink")
        D([(0.09, 8.45), (0.42, 8.58), (0.77, 8.73), (0.74, 8.82), (0.38, 8.7), (0.09, 8.58)], 0.15, "hair")
        P = lambda *q: [mx(p, s) for p in q]
        o = lambda x, y, z: mx((x, y, z), s)
        # earring: a long flat bar, its end cut in steps
        for x, z, a, b in ((1.0, 7.72, 0.23, 0.5), (0.97, 7.38, 0.15, 0.32), (0.94, 7.17, 0.08, 0.2)):
            box(m, mx((x, -0.2, z), s), (a, 0.13, b), "gold", H, k=0.97)
        # swept back close to the skull, only the tips flick up; his left side a little fuller
        k = 1.0 if s > 0 else 0.92
        # swept back close to the skull, the tips flick up and out; his left side a little fuller
        k = 1.0 if s > 0 else 0.93
        for b, q, t, w, th, out in (((0.8, -0.5, 8.95), (0.92, -0.76, 8.45), (0.8, -0.82, 7.95), 0.17, 0.13, (0.5, -1, 0)),  # before the ear
                                    ((0.3, -0.78, 9.1), (1.02, -0.5, 9.36), (1.04 * k, 0.5, 9.98 if s > 0 else 9.8), 0.46, 0.26, (0.3, -1, 0.8)),
                                    ((0.6, -0.68, 8.98), (1.42, -0.2, 8.92), (1.56 * k, 0.8, 9.42), 0.42, 0.26, (0.8, -0.8, 0.4)),
                                    ((0.72, -0.3, 8.6), (1.25, 0.5, 8.3), (1.4 * k, 1.35, 8.62), 0.42, 0.26, (1, -0.2, 0.2)),
                                    ((0.42, 0.2, 9.15), (0.86, 1.05, 9.15), (1.06 * k, 1.75, 9.66), 0.5, 0.3, (0.4, 0.4, 1)),
                                    ((0.4, 0.4, 8.45), (0.75, 1.1, 8.02), (0.86 * k, 1.6, 8.22), 0.44, 0.28, (0.6, 1, 0))):
            leaf(m, *P(b, q, t), w, th, o(*out))
    # the middle: his hairline is a point, the crest leans to his left
    for b, q, t, w, th, out in (((-0.04, -0.84, 8.98), (0.0, -0.95, 9.85), (0.6, 0.12, 10.34), 0.5, 0.34, (0, -1, 0.5)), ((-0.28, -0.78, 9.12), (-0.62, -0.7, 9.62), (-0.56, 0.2, 10.04), 0.38, 0.26, (-0.4, -1, 0.5)),
                                ((0.02, -0.2, 9.25), (0.08, 0.75, 9.55), (0.26, 1.4, 10.12), 0.6, 0.32, (0, 0, 1)), ((0, 0.3, 8.95), (-0.02, 1.3, 8.95), (-0.14, 2.05, 9.4), 0.6, 0.34, (0, 0.3, 1)),
                                ((0, 0.45, 8.5), (0, 1.25, 8.22), (0.08, 1.85, 8.55), 0.56, 0.34, (0, 1, 0.3)), ((0, 0.5, 8.1), (0, 1.0, 7.66), (0, 1.4, 7.82), 0.46, 0.28, (0, 1, 0))):
        leaf(m, b, q, t, w, th, out)
    lines(m, skin, [(-0.25, 7.87), (-0.08, 7.85), (0.1, 7.87), (0.24, 7.93), (0.32, 8.0)], 0.022, "lip", H, h=0.045)
    hairback(m, "hair", low=7.7)


def trunk(m, g):
    C, S, H = "Chest", "Spine", "Hips"
    hull(m, [(7.2, [(0, -0.45), (0.45, -0.42), (0.7, 0.0), (0.45, 0.55), (0, 0.6)]), (6.6, [(0, -0.9), (0.8, -0.8), (1.45, 0.0), (0.85, 0.75), (0, 0.8)]), (5.7, [(0, -0.75), (0.65, -0.68), (0.95, 0.0), (0.65, 0.62), (0, 0.66)]), (4.3, [(0, -0.75), (0.65, -0.72), (0.98, 0.0), (0.7, 0.68), (0, 0.7)])], "suit", [C, C, S, H])
    # standing collar, open in front
    q = lambda z, r, dip=0.0: [V((p.x, p.y, p.z - dip * max(0.0, -p.y / r) ** 2)) for p in ring(z, r, r * 0.98, r * 0.98, 10)]
    f0 = len(m.f)
    m.loft([q(6.9, 0.66), q(6.92, 1.0), q(7.2, 0.9, 0.05), q(7.68, 0.9, 0.42), q(7.68, 0.74, 0.42), q(7.2, 0.64)], "gold", C)
    neck = m.surface(f0)
    # breastplate: one ridge down the middle, cut corners
    f0 = len(m.f)
    hull(m, [(7.14, [(0, -0.84), (0.45, -0.8), (0.85, -0.42), (0.9, 0.1), (0.62, 0.72), (0, 0.76)]), (6.86, [(0, -1.16), (0.58, -1.12), (1.2, -0.68), (1.36, 0.1), (0.92, 0.9), (0, 0.94)]), (6.3, [(0, -1.4), (0.72, -1.3), (1.3, -0.78), (1.4, 0.1), (0.95, 0.94), (0, 0.98)]),
             (5.82, [(0, -1.22), (0.6, -1.16), (1.06, -0.74), (1.14, 0.1), (0.82, 0.8), (0, 0.82)]), (5.62, [(0, -0.98), (0.48, -0.94), (0.88, -0.64), (0.96, 0.1), (0.7, 0.66), (0, 0.68)])], "gold", C)
    skin = m.surface(f0)
    cz = 6.4
    for k in range(8):  # the eight-petalled rosette of his gate
        a = math.pi / 2 + math.tau * k / 8
        r = lambda d, w: (d * math.cos(a) - w * math.sin(a), cz + d * math.sin(a) + w * math.cos(a))
        m.decal(skin, [r(0.12, 0), r(0.3, -0.13), r(0.46, -0.16), r(0.7, 0), r(0.46, 0.16), r(0.3, 0.13)], 0.05, "blue", C)
    stud(m, (0, -1.36, cz), (0, -1, 0.05), 0.24, 0.16, "gold", C, n=8)
    g.octa((0, -1.5, cz), 0.13, 0.1, 0.13, "amber", C)
    lines(m, skin, wall([-0.86, -0.42, 0.42, 0.86], 5.86, -0.11), 0.03, "blue", C)
    lines(m, skin, wall([-0.8, -0.5, -0.2, 0.2, 0.5, 0.8], 6.5, 0.2), 0.035, "blue", C, view=(0, 1, 0))
    lines(m, skin, wall([-0.66, -0.3, 0.3, 0.66], 5.9, -0.12), 0.03, "blue", C, view=(0, 1, 0))
    lines(m, neck, wall([-0.62, -0.3], 7.18, 0.14) + [(-0.18, 7.18)], 0.03, "blue", C)
    lines(m, neck, wall([-0.5, -0.2, 0.2, 0.5], 7.24, 0.16), 0.03, "blue", C, view=(0, 1, 0))
    # three bands round the waist
    for i, w in enumerate(({C: 0.5, S: 0.5}, {S: 1}, {S: 0.5, H: 0.5})):
        z, k = 5.7 - 0.27 * i, 1.0 - 0.02 * i
        r = lambda zz, q: ring(zz, 0.96 * k * q, 0.94 * k * q, 0.7 * k * q, 12, 0.92)
        f0 = len(m.f)
        m.loft([r(z - 0.3, 0.86), r(z - 0.3, 1.02), r(z - 0.05, 1.08), r(z, 1.02), r(z, 0.86)], "gold", w)
        if i:
            for view in ((0, -1, 0), (0, 1, 0)):
                lines(m, m.surface(f0), wall([-0.6, -0.24, 0.24, 0.6], z - 0.2, 0.1 if i == 1 else -0.0), 0.026, "blue", w, view=view)
    # the sash: one broad band, the knot at his left, two short ends
    b = lambda z, a, d, t=0.0: [p + V((0, 0, t * p.x)) for p in ring(z, a, d, d, 14, 0.9)]
    m.loft([b(4.66, 1.0, 0.9, 0.05), b(4.66, 1.24, 1.14, 0.05), b(4.88, 1.32, 1.22, 0.05), b(5.0, 1.24, 1.14, 0.05), b(5.0, 1.0, 0.9, 0.05)], "sash", H)
    m.loft([b(4.86, 1.0, 0.9, -0.06), b(4.86, 1.22, 1.12, -0.06), b(5.02, 1.28, 1.18, -0.06), b(5.18, 1.2, 1.1, -0.06), b(5.18, 1.0, 0.9, -0.06)], "sash", H)
    box(m, (0.6, -1.24, 4.94), (0.46, 0.42, 0.56), "sash", H, rot=Matrix.Rotation(0.3, 3, "Y"), k=0.72)
    n = V((0.12, -1, -0.12)).normalized()
    for out, y0 in (([(0.34, 4.9), (0.76, 4.9), (0.8, 3.72), (0.38, 3.5)], -1.34), ([(0.46, 4.9), (0.9, 4.9), (1.1, 4.2), (1.34, 3.55), (0.88, 3.24), (0.7, 4.1)], -1.45)):
        q = [V((x, y0 - 0.16 * (4.9 - z) + 0.1 * x, z)) for x, z in out]
        w = [{H: 1 - e, "Thigh_L": e + 1e-4} for e in (0.4 * smooth((4.7 - z) / 1.6) for _, z in out)]
        m.loft([q, [p + n * 0.13 for p in q]], "sash", [w, w])


def skirt(m):
    """Three rows of plates over the hips, a gold point in the middle."""
    H = "Hips"
    kite = [V((x, -1.02 - 0.12 * (5.9 - z), z)) for x, z in ((0, 5.9), (0.27, 5.5), (0, 4.75), (-0.27, 5.5))]
    m.loft([kite, [p + V((0, -0.12, -0.02)) for p in kite], [V((0, -1.3, 5.45))] * 4], "gold", H)
    for s, nm in ((1, "L"), (-1, "R")):
        TH = f"Thigh_{nm}"
        for j in (2, 1, 0):  # the upper rows lie over the lower
            k = 0.2 * j
            for i, (a0, a1) in enumerate(((0.5, 1.34), (1.26, 2.08), (2.0, 2.76))):
                P = lambda a, z, r: mx((r * math.sin(a), 0.05 - r * 0.94 * math.cos(a), z), s)
                z, r, a = 6.02 - 0.62 * j, 1.14 + 0.2 * j, (a0 + a1) / 2
                w, f0, e = {H: 1 - k, TH: k + 1e-4}, len(m.f), 0.36 * (a1 - a0) * (r + 0.2)
                rows = [[P(q, z - h * dz, r + dz * 0.54) for q, h in ((a0, 1.0), (lerp(a0, a1, 0.25), 1.08), (a, 1.16), (lerp(a0, a1, 0.75), 1.08), (a1, 1.0))][::s] for dz in (0, 0.37, 0.74)]
                m.drape(rows, lambda p: V((-p.x, 0.05 - p.y, -0.4)).normalized() * 0.15, lambda i, k: "gold", "gold", [w] * 3, closed=False)
                # the wall runs over the plates at the side
                lines(m, m.surface(f0), wall([-e, -0.05, e], z - 0.58, 0.15), 0.045, "blue", w, view=mx((math.sin(a), -math.cos(a), 0), s), at=mx((r * math.sin(a), 0.05 - r * 0.94 * math.cos(a), 0), s))


HEM = [(-1, 0.44), (-0.72, 0.44), (-0.7, 0.22), (-0.4, 0.22), (-0.38, 0.0), (0.38, 0.0), (0.4, 0.22), (0.7, 0.22), (0.72, 0.44), (1, 0.44)]


def panel(m, a, half, top, low, weigh, r0, r1, cy=0.05, view=None):
    """One hanging cloth: a = where it hangs (0 front, pi back), its hem goes down in steps with a gold line above it."""
    rows, W, N = [], [], 6
    for i in range(N + 1):
        t = i / N
        row, w = [], []
        for u, up in HEM:
            z = lerp(top, low + up, t)
            b = a + half * u * (1 - 0.1 * t)
            f = 0.09 * (1 - abs(u)) * min(1, 3 * t)
            row.append(V(((lerp(r0[0], r1[0], t) + f) * math.sin(b), cy - (lerp(r0[1], r1[1], t) + f) * math.cos(b), z)))
            w.append(weigh(t))
        rows.append(row)
        W.append(w)
    f0 = len(m.f)
    m.drape(rows, lambda p: V((-p.x, cy - p.y, 0)).normalized() * 0.1, lambda i, k: "sash", "sash", W, closed=False)
    skin = m.surface(f0)
    o = V((math.sin(a), -math.cos(a), 0.0))
    u = V((0, 0, 1)).cross(o)
    mid = V((lerp(r0[0], r1[0], 1) * math.sin(a), cy - lerp(r0[1], r1[1], 1) * math.cos(a), 0))
    flat = lambda p: ((p - mid).dot(u), p.z + 0.17)
    pts = [flat(p) for p in rows[-1]]
    pts = sorted(pts)
    pts = [(pts[0][0] + 0.09, pts[0][1])] + pts[1:-1] + [(pts[-1][0] - 0.09, pts[-1][1])]
    path = [pts[0]]
    for p, q in zip(pts, pts[1:]):  # square corners
        if abs(p[1] - q[1]) > 0.05:
            path[-1] = (q[0] + 0.12 if q[1] < p[1] else p[0] - 0.12, p[1])
            path.append((path[-1][0], q[1]))
        else:
            path.append(q)
    lines(m, skin, path, 0.055, "gold", weigh(1.0), h=0.03, view=o, at=mid, sink=0.04)


def cloth(m):
    H, A, B = "Hips", "Cape", "CapeB"

    def hang(t, thigh=None, k=0.0):
        a, b = smooth(t / 0.45), smooth((t - 0.4) / 0.5)
        w = {H: (1 - a), A: a * (1 - b), B: a * b}
        if thigh:
            q = k * smooth(t / 0.7)
            w = {x: v * (1 - q) for x, v in w.items()}
            w[thigh] = q
        return {x: v for x, v in w.items() if v > 1e-3}
    for s, nm in ((1, "L"), (-1, "R")):
        panel(m, math.pi - 0.4 * s, 0.38, 6.02, 1.45, lambda t, n=nm: hang(t, f"Thigh_{n}", 0.15), (1.06, 1.0), (2.1, 1.9))
        panel(m, math.pi - 1.2 * s, 0.38, 6.02, 1.7, lambda t, n=nm: hang(t, f"Thigh_{n}", 0.45), (1.06, 1.0), (2.3, 1.9))
    panel(m, 0.0, 0.46, 5.9, 1.6, lambda t: {H: 1 - 0.5 * smooth(t), "Thigh_L": 0.25 * smooth(t) + 1e-4, "Thigh_R": 0.25 * smooth(t) + 1e-4}, (0.95, 0.88), (1.65, 1.3))


def shoulder(m, s, nm):
    """Three winged plates, the upper ones over the lower; each sweeps out and up into a point."""
    UA = f"UpperArm_{nm}"
    for secs, tip, k, mark in (([(1.4, 6.62, 0.86, 0.66), (1.95, 6.56, 1.0, 0.8), (2.4, 6.54, 0.92, 0.74), (2.75, 6.64, 0.76, 0.5)], (3.1, 0.12, 6.98), 0.75, None),
                               ([(1.25, 6.98, 0.96, 0.76), (1.9, 6.98, 1.14, 0.92), (2.45, 6.98, 1.04, 0.86), (2.85, 7.12, 0.86, 0.62)], (3.3, 0.14, 7.66), 0.55, [(2.05, 6.3), (2.3, 6.3), (2.3, 6.5), (2.62, 6.5), (2.8, 6.72)]),
                               ([(0.84, 7.2, 0.76, 0.5), (1.36, 7.42, 1.06, 0.94), (1.92, 7.46, 1.2, 1.12), (2.42, 7.56, 1.08, 1.04), (2.76, 7.8, 0.96, 0.84), (3.0, 8.08, 0.7, 0.54)], (3.12, 0.16, 8.56), 0.38, [(1.2, 6.76), (1.66, 6.84), (1.66, 7.04), (2.02, 7.04), (2.02, 6.92), (2.42, 7.06), (2.76, 7.42)])):
        W = {"Chest": 1 - k, UA: k}
        rings = []
        for x, z, d, drop in secs:
            T = 0.13
            rings.append([mx(p, s) for p in ((x, -d, z - drop), (x, -d * 0.94, z - drop * 0.4), (x, -d * 0.55, z), (x, d * 0.55 + 0.1, z), (x, d * 0.94 + 0.1, z - drop * 0.4), (x, d + 0.1, z - drop),
                                             (x, d - T + 0.1, z - drop + 0.02), (x, d * 0.5 + 0.1, z - T * 1.4), (x, -d * 0.5, z - T * 1.4), (x, -d + T, z - drop + 0.02))])
        rings.append([mx(tip, s)])
        f0 = len(m.f)
        m.loft(rings, "gold", W)
        if mark:
            skin = m.surface(f0)
            for view in ((0, -1, 0), (0, 1, 0)):
                lines(m, skin, [(x * s, z) for x, z in mark] if view[1] < 0 else [(-x * s, z) for x, z in mark], 0.036, "blue", W, view=view)


def arms(m):
    C = "Chest"
    left = [(0.9, 0.0, 6.7), (1.47, 0.0, 6.7), (1.82, 0.05, 6.3), (2.03, 0.1, 5.85), (2.2, 0.15, 5.45), (2.2, 0.15, 5.6), (2.37, 0.02, 5.1), (2.48, -0.1, 4.7), (2.57, -0.2, 4.25), (2.61, -0.26, 3.95)]
    right = [(0.9, 0.0, 6.7), (1.47, 0.0, 6.78), (1.84, 0.14, 6.35), (2.06, 0.26, 5.95), (2.22, 0.34, 5.65), (2.21, 0.38, 5.68), (2.43, 0.0, 5.52), (2.57, -0.32, 5.45), (2.71, -0.66, 5.38), (2.79, -0.84, 5.36)]
    sizes = [(0.52, 0.6), (0.66, 0.74), (0.6, 0.68), (0.54, 0.6), (0.5, 0.54), (0.48, 0.52), (0.52, 0.58), (0.5, 0.54), (0.44, 0.48), (0.42, 0.46)]
    for s, nm, path in ((1, "L", left), (-1, "R", right)):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand"))
        arm(m, s, nm, path, sizes, "suit")
        shoulder(m, s, nm)
        up = (0, -1, 0) if s > 0 else (0, 0, 1)
        kw = dict(up=up, n=8, rot=EIGHTH)
        a, b = V(P(path[5])[0]), V(P(path[9])[0])  # elbow to wrist
        L = lambda t: a.lerp(b, t)
        # gauntlet: wide at the elbow and drawn out into a point there
        f0 = len(m.f)
        m.limb([L(0.0), L(0.06), L(0.5), L(0.7)], [(0.66, 0.72), (0.88, 0.94), (0.74, 0.8), (0.6, 0.66)], "gold", FA, **kw)
        cuff = m.surface(f0)
        o = V((1, 0.25, 0)).normalized() if s > 0 else V((-0.85, 0.1, -0.5)).normalized()
        m.lock(L(0.72) + o * 0.34, L(0.1) + o * 0.72, L(-0.55) + o * 1.36, 0.86, 0.44, "gold", FA, out=o, seg=(0.0, 0.34, 0.68), prof=(0.5, 1.0, 0.66))
        m.limb([L(0.66), L(0.74)], [(0.7, 0.76)] * 2, "blue", FA, **kw)
        m.limb([L(0.72), L(0.76), L(1.0), L(1.04)], [(0.66, 0.72), (0.78, 0.84), (0.72, 0.78), (0.58, 0.64)], "gold", FA, **kw)
        if s > 0:
            lines(m, cuff, [(1.98, 5.0), (2.2, 5.0), (2.2, 4.8), (2.5, 4.8), (2.5, 5.02), (2.8, 5.02)], 0.034, "blue", FA)
            o, k = V((2.65, -0.3, 3.95)), 1.36
            fist4(m, 1, "L", tuple(o), k, "gold")
            m.limb([o + V((0.03, 0, -0.26)) * k, o + V((0.05, 0, -0.38)) * k], [(0.44 * k * 1.414, 0.485 * k * 1.414)] * 2, "blue", HA, up=(0, -1, 0), n=4, rot=math.pi / 4)
        else:
            c = (-AXE[0], AXE[1], 5.35)
            grip4(m, -1, "R", c, 1.36, "gold")
            r = lambda y, q: [mx(V(c) + V((x * 0.43 * q, y, z * 0.47 * q)) * 1.36, -1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            m.loft([r(0.2, 1), r(0.02, 1)], "blue", HA)


def legs(m):
    H = "Hips"
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        TH, SH, FO = (f"{b}_{nm}" for b in ("Thigh", "Shin", "Foot"))
        leg(m, s, nm, [(5.75, 0.54, 0.0, 0.5, 0.66, H), (4.4, 0.82, -0.02, 0.62, 0.72, {H: 0.3, TH: 0.7}), (3.1, 1.04, -0.05, 0.52, 0.6, {TH: 0.5, SH: 0.5}), (1.8, 1.14, 0.06, 0.5, 0.56, SH), (0.7, 1.2, 0.1, 0.48, 0.54, {SH: 0.6, FO: 0.4})], "suit")
        z = dict(up=(0, -1, 0), n=8, rot=EIGHTH)
        # greave with the blue V under a tall pointed knee plate that stands off to the side
        f0 = len(m.f)
        m.limb(P((1.05, 0.0, 3.3), (1.06, 0.0, 3.0), (1.1, 0.05, 2.3), (1.17, 0.07, 1.2), (1.19, 0.08, 0.84)), [(0.54, 0.62), (0.64, 0.72), (0.68, 0.76), (0.52, 0.6), (0.6, 0.68)], "gold", SH, **z)
        shin = m.surface(f0)
        lines(m, shin, [((x + 1.1) * s, h) for x, h in ((-0.48, 2.4), (-0.22, 2.02), (0, 1.72), (0.22, 2.02), (0.48, 2.4))], 0.048, "blue", SH, h=0.035)
        kn = lambda q, y: P(*[(1.06 + x * q, y + abs(x) * 0.55, 3.18 + h * q) for x, h in ((0, 1.16), (0.34, 0.6), (0.72, 0.14), (0.4, -0.42), (0, -0.96), (-0.4, -0.42), (-0.66, 0.14), (-0.34, 0.6))])
        ridge = P(*[(1.06 + x, y, z) for x, y, z in ((0, -0.92, 4.26), (0.06, -1.12, 3.78), (0.12, -1.18, 3.3), (0.06, -1.1, 2.8), (0, -0.9, 2.32), (-0.06, -1.1, 2.8), (-0.12, -1.18, 3.3), (-0.06, -1.12, 3.78))])
        m.loft([kn(1.0, -0.46), kn(1.0, -0.84), ridge], "gold", {TH: 0.4, SH: 0.6})
        # boot: ankle plate over a long cut point
        foot(m, s, nm, [(0.82, 1.24, 0.5, 0.56, 0.86), (0.28, 1.26, 0.6, 0.88, 0.8), (-0.4, 1.3, 0.64, 0.8, 0.76), (-1.05, 1.36, 0.52, 0.48, 0.74), (-1.85, 1.44, 0.13, 0.13, 0.7)], "gold")
        q = lambda e, y0, h=1.0: P(*[(1.29 + x * e, y0 - 0.3 * (1 - abs(x)), k * e * h) for x, k in ((-0.7, 0.1), (-0.68, 0.6), (-0.4, 0.94), (0, 1.04), (0.4, 0.94), (0.68, 0.6), (0.7, 0.1))])
        m.loft([q(0.96, -0.26), q(0.96, -0.5)], "blue", FO)
        m.loft([q(1.0, 0.52, 1.06), q(1.05, 0.36, 1.06), q(1.05, -0.32, 1.06), q(0.96, -0.42, 1.04)], "gold", FO)


def reshape(m, g):
    """Head, trunk and arms go where BONES has them: the trunk up onto the long legs, the arms with it, the face longer, the hands smaller."""
    arm = ("UpperArm", "Forearm", "Hand", "Fingers")

    def place(b, p):
        if b == "Head":
            return V(on_neck(p))
        if b.startswith(arm[2:]):
            return V(on_wrist(p, WRIST if b[-1] == "L" else FIST))
        return V((p.x, p.y, p.z + ARM)) if b.startswith(arm) else V((p.x, p.y, LIFT(p.z)))
    for d in (m, g):
        for i, w in enumerate(d.w):
            t = sum(w.values()) if isinstance(w, dict) else 1
            d.v[i] = sum((place(b, d.v[i]) * (k / t) for b, k in w.items()), V((0, 0, 0)))


def bend(a, c, b, n):
    """n points of a curve from a towards b, b left out."""
    return [tuple(a[k] * (1 - t) ** 2 + 2 * c[k] * t * (1 - t) + b[k] * t * t for k in (0, 1)) for t in (i / n for i in range(n))]


def axe(m, g):
    """One broad crescent, all gold on a dark crimson shaft; the edge looks where he looks."""
    G, (x, y) = "Hand_R", AXE
    rod = lambda rows, c, n=6: m.limb([(x, y, z) for z, _ in rows], [(r, r) for _, r in rows], c, G, up=(0, -1, 0), n=n, rot=math.pi / n)
    rod([(0.5, 0.25), (10.8, 0.25)], "suit")
    rod([(0.0, 0.36), (0.12, 0.43), (0.86, 0.43), (1.0, 0.28)], "gold")
    rod([(7.6, 0.28), (7.66, 0.39), (8.04, 0.39), (8.1, 0.28)], "gold")
    c = 9.95
    rod([(c - 0.66, 0.34), (c - 0.58, 0.5), (c + 0.5, 0.5), (c + 0.54, 0.6), (c + 0.74, 0.6), (c + 0.8, 0.36), (c + 1.08, 0.36), (c + 1.14, 0.28)], "gold")
    horn, foot_ = (1.12, 1.5), (0.98, -2.2)
    rim = bend((0.3, 0.42), (0.86, 0.46), horn, 4) + bend(horn, (3.3, -0.05), foot_, 9) + bend(foot_, (1.2, -0.62), (0.3, -0.42), 5) + [(0.3, -0.42)]
    core = [(0.0, 0.0)] * 4 + bend((1.12, 1.1), (2.1, -0.05), (1.0, -1.75), 9) + [(0.0, 0.0)] * 6
    mid = [(lerp(a, u, 0.62), lerp(b, v, 0.62)) if 4 <= i < 13 else (a, b * 0.82) for i, ((a, b), (u, v)) in enumerate(zip(rim, core))]
    at = lambda q, d: [V((x + d, y - a, c + b)) for a, b in q]
    m.loft([at(mid, -0.24), at(rim, -0.04), at(rim, 0.04), at(mid, 0.24)], "gold", G)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m, g)
    arms(m)
    reshape(m, g)
    skirt(m)
    cloth(m)
    legs(m)
    axe(m, g)
    return finish_build(m, g)
