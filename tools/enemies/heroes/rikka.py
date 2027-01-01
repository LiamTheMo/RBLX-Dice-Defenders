"""RB19 Rikka, the one who was promised: the spirit behind Yotta in film S05 (sheet Assets/Models/Enemies/_v2/_heroes/Rikka_turnaround.png), 10.4 units to the crown.
She floats: no legs, a tail of smoke (Tail1..Tail4, Curl_L / _R). Every digit has two joints (F1 outer, F2, F3, Thumb, each with a B joint); six veil ribbons R1..R3 of two bones."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "Rikka", "RB19"
PORTRAIT = ((2.4, -17.5, 9.0), (0.0, -0.2, 8.3), 66)
HERO = ((8, -23, 7.2), (0, 0.3, 5.0), 48)
PAL = {
    "veil": ("F3E0FC", "DDC2F0", "B793D6", "8A66AE"), "fold": ("DDC2F0", "C3A0E0", "9C76C2", "745196"), "plate": ("EBD3F8", "D2B2E8", "A982CC", "7C589F"), "chest": ("CDA8E6", "B189D2", "8B63B0", "664785"),
    "smoke": ("CBA4E6", "AF85D0", "8E64B4", "6B4893"), "dark": ("8C69AD", "6F5090", "543B72", "3C2A55"), "hand": ("F5E5FD", "E3CBF3", "BC9ADA", "8E6AB0"), "claw": ("5E4A7A", "45345F", "302446", "1F1730"),
    "silver": ("D6D0E2", "ABA3BE", "7E7695", "585070"), "crack": "2A2038", "eye": "C9A0FF",
}
WR = V((2.72, -0.25, 4.72))
FAN = Matrix.Rotation(-0.5, 3, "Z")  # the digits fan out sideways and to the front
DIGITS = {  # from the wrist: knuckle, middle joint, root of the claw, tip
    "F1": ((0.56, 0.1, -0.62), (1.12, 0.12, -0.92), (1.38, 0.06, -1.55), (1.2, -0.1, -2.3)), "F2": ((0.3, -0.08, -0.78), (0.66, -0.14, -1.26), (0.74, -0.2, -1.95), (0.48, -0.34, -2.7)),
    "F3": ((-0.1, -0.1, -0.76), (0.02, -0.2, -1.26), (-0.02, -0.28, -1.92), (-0.36, -0.4, -2.62)), "Thumb": ((-0.42, 0.0, -0.38), (-0.9, -0.08, -0.6), (-1.1, -0.14, -1.08), (-1.02, -0.24, -1.8)),
}
RIBBONS = {  # his left side, root to tip; `far` = the longest way behind her
    "R1": (((0.78, 0.25, 9.0), (1.45, 0.9, 8.68), (2.1, 1.6, 9.1), (3.0, 2.3, 8.45), (2.85, 2.7, 7.7), (2.2, 2.5, 6.95)), 0.29), "R2": (((0.95, 0.15, 8.35), (1.6, 0.75, 7.65), (2.7, 1.4, 7.5), (3.75, 2.0, 6.85), (3.8, 2.3, 6.2), (2.95, 2.2, 5.75)), 0.31),
    "R3": (((0.62, 0.95, 8.0), (1.2, 1.7, 7.1), (0.95, 2.3, 6.1), (1.35, 2.9, 5.3), (0.9, 2.9, 4.5), (-0.1, 2.3, 4.0)), 0.28),
}
R3_R = (((-1.5, 0.35, 7.55), (-2.2, 0.8, 7.0), (-2.6, 1.0, 6.45), (-3.6, 1.3, 6.0), (-4.15, 1.5, 5.35), (-3.7, 1.3, 4.7)), 0.29)  # on his right it blows sideways
ribbon = lambda d, s: ([V(q) for q in R3_R[0]], R3_R[1]) if d == "R3" and s < 0 else ([mx(q, s) for q in RIBBONS[d][0]], RIBBONS[d][1])
_x = {"Veil": ("Head", (0, -0.7, 9.3), (0, -1.05, 7.6)), "Tail1": ("Hips", (0, 0.45, 5.2), (0, 0.6, 3.8)), "Tail2": ("Tail1", (0, 0.6, 3.8), (0, 0.6, 2.5)), "Tail3": ("Tail2", (0, 0.6, 2.5), (0, 0.3, 1.2)), "Tail4": ("Tail3", (0, 0.3, 1.2), (0, 0.0, 0.1)),
      "Curl_L": ("Tail4", (0.5, 0.2, 0.5), (1.9, 2.0, 1.2)), "Curl_R": ("Tail4", (-0.5, -0.2, 0.5), (-2.1, -1.4, 1.1))}
for _s, _n in ((1, "L"), (-1, "R")):
    for _d, (_a, _b, _c, _t) in DIGITS.items():
        q = lambda p: tuple(mx(WR + FAN @ V(p), _s))
        _x.update({f"{_d}_{_n}": (f"Hand_{_n}", q(_a), q(_b)), f"{_d}B_{_n}": (f"{_d}_{_n}", q(_b), q(_t))})
    for _d in RIBBONS:
        _p = [tuple(q) for q in ribbon(_d, _s)[0]]
        _x.update({f"{_d}_{_n}": ("Head" if _d != "R3" else "Chest", _p[0], _p[2]), f"{_d}B_{_n}": (f"{_d}_{_n}", _p[2], _p[5])})
BONES = {"Root": (None, (0, 0, 0), (0, 0, 0.8)), "Hips": ("Root", (0, 0.3, 5.2), (0, 0.1, 5.9)), "Spine": ("Hips", (0, 0.1, 5.9), (0, 0.0, 6.6)), "Chest": ("Spine", (0, 0.0, 6.6), (0, 0.0, 7.9)), "Head": ("Chest", (0, 0.0, 7.9), (0, -0.1, 9.9))}
for _s, _n in ((1, "L"), (-1, "R")):
    q = lambda *p: tuple(mx(p, _s))
    BONES.update({f"UpperArm_{_n}": ("Chest", q(1.5, 0.05, 7.1), q(2.08, 0.1, 5.95)), f"Forearm_{_n}": (f"UpperArm_{_n}", q(2.08, 0.1, 5.95), q(*WR)), f"Hand_{_n}": (f"Forearm_{_n}", q(*WR), q(2.8, -0.35, 3.9))})
BONES.update(_x)


def chain_w(z, sharp=0.55):
    """The smoke follows the tail bones from the hips down."""
    if z > 5.4:
        t = smooth((z - 5.4) / 1.2)
        return {"Chest": t + 1e-4, "Hips": 1 - t + 1e-4}
    names, zs = ("Hips", "Tail1", "Tail2", "Tail3", "Tail4"), (5.2, 3.9, 2.5, 1.2)
    for i, c in enumerate(zs):
        if z > c - sharp:
            t = smooth((c + sharp - z) / (2 * sharp))
            return {names[i]: 1 - t + 1e-4, names[i + 1]: t + 1e-4}
    return {"Tail4": 1.0}


_C = ((7.2, 0.9, 0.7, 0.1), (6.4, 1.0, 0.8, 0.1), (5.6, 1.2, 1.0, 0.35), (4.8, 1.22, 1.0, 0.5), (4.0, 0.98, 0.82, 0.6), (3.1, 0.98, 0.84, 0.7), (2.2, 0.78, 0.7, 0.5), (1.3, 0.56, 0.52, 0.25), (0.5, 0.46, 0.42, 0.0), (0.0, 0.36, 0.34, -0.1))  # smoke core: z, half width, half depth, middle


def core(a, z, out=0.0):
    for p, q in zip(_C, _C[1:]):
        if z >= q[0]:
            break
    t = min(1.0, max(0.0, (p[0] - z) / (p[0] - q[0])))
    rx, ry, cy = (lerp(x, y, t) for x, y in zip(p[1:], q[1:]))
    return V(((rx + out) * math.sin(a), cy - (ry + out) * math.cos(a), z))


def smoke(m):
    n = 9
    zs = [c[0] for c in _C]
    m.loft([[core(math.tau * (k + 0.5 * i) / n, z, 0.07 * (-1) ** k * (0 < i < len(zs) - 1)) for k in range(n)][::-1] for i, z in enumerate(zs)], "smoke", [chain_w(z) for z in zs], colors=lambda i, k: "dark")
    # two broad bands snake down it, one in front, one behind, and meet at the sides
    for a0, z0, a1, z1, wide in ((0.0, 5.7, 1.0, 0.5, 0.62), (math.pi, 5.3, -1.0, 0.62, 0.6)):
        N = 27
        pts, sizes, ups = [], [], []
        for i in range(N + 1):
            t = i / N
            a, z = a0 + a1 * 1.42 * math.cos(math.pi * 4 * t), lerp(z0, z1, t ** 0.95)
            k = min(1.0, 3.2 * t + 0.12, 4.0 * (1 - t) + 0.12)
            p = core(a, z, 0.2)
            pts.append(p)
            ups.append((p - core(a, z, -0.4)).normalized())
            sizes.append((wide * k * (0.62 + 0.38 * smooth((z - 0.4) / 2.2)), 0.34 * (0.35 + 0.65 * k) * (0.7 + 0.3 * smooth(z / 2.5))) if 0 < i < N else (0, 0))
        m.limb(pts, sizes, "smoke", [chain_w(p.z) for p in pts], up=ups, n=6, cap0=False, cap1=False)
    # two curls lift off the ground
    for bone, pts in (("Curl_R", ((0.1, 0.0, 0.32), (-0.5, -0.3, 0.42), (-1.3, -0.95, 0.72), (-2.05, -1.5, 0.95), (-2.35, -1.7, 1.32), (-2.12, -1.6, 1.78), (-1.7, -1.3, 2.02), (-1.2, -0.95, 2.02))),
                      ("Curl_L", ((-0.1, 0.0, 0.3), (0.5, 0.3, 0.45), (0.95, 1.1, 0.85), (1.45, 1.9, 1.32), (2.05, 2.55, 1.42), (2.45, 2.75, 1.05), (2.2, 2.45, 0.62)))):
        N = len(pts)
        k = lambda i: math.sin(math.pi * min(1.0, 0.42 + 0.6 * i / (N - 1))) ** 0.8
        m.limb(pts, [(0.27 * k(i) + 0.03, 0.36 * k(i) + 0.03) if i < N - 1 else (0, 0) for i in range(N)], "smoke", [{"Tail4": 1 - smooth(i / 3) + 1e-4, bone: smooth(i / 3) + 1e-4} for i in range(N)], up=(0, 0, 1), n=6, cap1=False)


def armour(m):
    """Zigzag plates one under the other: W in front, V behind."""
    m.loft([ring(z, rx, f, b, 10) for z, rx, f, b in ((7.95, 0.5, 0.45, 0.5), (7.55, 0.95, 0.75, 0.75), (6.6, 0.95, 0.98, 0.7), (5.8, 0.74, 0.8, 0.62), (4.9, 0.72, 0.72, 0.6), (4.3, 0.5, 0.4, 0.5))][::-1], "dark", ["Tail1", "Hips", {"Hips": 0.5, "Spine": 0.5}, "Chest", "Chest", "Chest"])
    A = (0, 0.45, 0.95, 1.57, 2.2, 2.7)
    A = A + (math.pi,) + tuple(math.tau - a for a in A[:0:-1])
    W = (0.0, -0.24, 0.16, 0.26, 0.14, -0.06, -0.26)
    W = W + W[-2:0:-1]
    collar = (-0.46, -0.12, 0.36, 0.5, 0.3, 0.0, -0.3)
    collar = collar + collar[-2:0:-1]
    for top, low, r0, r1, f0, f1, b0, b1, off, bone in ((7.75, 7.0, 0.92, 1.36, 0.62, 1.28, 0.6, 1.0, collar, "Chest"), (7.0, 6.42, 0.98, 1.2, 0.96, 1.34, 0.7, 0.92, W, "Chest"), (6.45, 5.9, 0.88, 1.06, 0.9, 1.22, 0.62, 0.82, W, {"Chest": 0.5, "Spine": 0.5}), (5.95, 5.42, 0.74, 0.88, 0.76, 1.04, 0.54, 0.7, W, "Spine")):
        rows = []
        for t in (0.0, 0.55, 1.0):
            e = t ** 0.7
            rx, f, b = lerp(r0, r1, e), lerp(f0, f1, e), lerp(b0, b1, e)
            rows.append([V((rx * math.sin(a), 0.05 - (f if math.cos(a) > 0 else b) * math.cos(a), lerp(top, low, t) + o * (0.45 + 0.55 * t))) for a, o in zip(A, off)])
        m.drape(rows, lambda p: V((-p.x, -p.y, 0.1)).normalized() * 0.16, lambda i, k: "chest", "dark", [bone] * 3)


def arms(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA = f"UpperArm_{nm}", f"Forearm_{nm}", f"Hand_{nm}"
        kw = dict(up=(0, -1, 0), n=10)
        m.limb(P((1.0, 0.05, 7.42), (1.36, 0.05, 7.4), (1.72, 0.06, 7.02), (1.84, 0.08, 6.5)), [(0.36, 0.46), (0.5, 0.6), (0.56, 0.62), (0.48, 0.54)], "chest", ["Chest", {"Chest": 0.5, UA: 0.5}, UA, UA], **kw)
        m.limb(P((1.8, 0.08, 6.7), (2.05, 0.1, 6.0), (2.5, -0.1, 5.1), tuple(WR)), [(0.4, 0.44), (0.4, 0.44), (0.36, 0.4), (0.3, 0.32)], "dark", [UA, {UA: 0.5, FA: 0.5}, FA, FA], **kw)
        for a, b, r0, r1, w in (((1.76, 0.07, 6.88), (1.98, 0.09, 6.12), 0.46, 0.76, UA), ((2.02, 0.1, 6.26), (2.38, -0.02, 5.28), 0.48, 0.86, {UA: 0.25, FA: 0.75}), ((2.36, -0.03, 5.42), (2.68, -0.2, 4.62), 0.44, 0.74, FA)):
            a, b = V(a), V(b)
            at = lambda t: a.lerp(b, t)
            m.limb(P(at(0), at(0.3), at(0.86), at(1.0), at(0.97), at(0.7)), [(r0 * 0.8, r0 * 0.88), (r0 * 1.12, r0 * 1.22), (r1, r1 * 1.08), (r1 * 0.98, r1 * 1.06), (r1 * 0.82, r1 * 0.9), (r0 * 0.7, r0 * 0.8)], "plate", w, colors=lambda i, k: "dark" if i >= 2 else "plate", **kw)
        # the hand: a slim palm with cords to three long fingers and a thumb
        H = lambda p: mx(WR + FAN @ V(p), s)
        m.limb([H(p) for p in ((0.0, 0, 0.3), (0.02, 0, -0.1), (0.1, -0.03, -0.56), (0.14, -0.05, -0.86))], [(0.34, 0.36), (0.46, 0.38), (0.66, 0.32), (0.5, 0.2)], "hand", [FA, {FA: 0.4, HA: 0.6}, HA, HA], up=FAN @ V((0, -1, 0)) if s > 0 else mx(FAN @ V((0, -1, 0)), -1), n=8, rot=math.pi / 8)
        for d, (k1, k2, c, t) in DIGITS.items():
            k1, k2, c, t = map(V, (k1, k2, c, t))
            A, B = f"{d}_{nm}", f"{d}B_{nm}"
            root = k1 * 0.45
            up = mx(FAN @ V((0, -1, 0)), s)
            m.limb([H(p) for p in (root, k1, k1.lerp(k2, 0.86), k2 + (k2 - c) * 0.04, k2.lerp(c, 0.2), c)], [(0.14, 0.2), (0.225, 0.24), (0.185, 0.2), (0.205, 0.215), (0.18, 0.19), (0.155, 0.165)], "hand", [HA, {HA: 0.5, A: 0.5}, A, {A: 0.5, B: 0.5}, B, B], up=up, n=6)
            m.limb([H(p) for p in (c + (k2 - c) * 0.1, c + (t - c) * 0.1, c.lerp(t, 0.5) + (c - k2).normalized() * 0.1, t)], [(0.14, 0.15), (0.185, 0.19), (0.13, 0.135), (0, 0)], "claw", B, up=up, n=6, cap1=False)


# the cloth over her head: t -> height, half width, front, back
_H = ((9.62, 0.72, 0.74, 0.7), (9.1, 0.92, 0.84, 0.92), (8.45, 1.22, 0.86, 1.2), (7.85, 1.56, 0.8, 1.42), (7.35, 1.84, 0.72, 1.74))


def hood(a, z, out=0.0):
    for p, q in zip(_H, _H[1:]):
        if z >= q[0]:
            break
    t = min(1.3, max(0.0, (p[0] - z) / (p[0] - q[0])))
    rx, f, b = (lerp(x, y, t) + out for x, y in zip(p[1:], q[1:]))
    c = math.cos(a)
    return V((rx * math.sin(a), 0.06 - (f if c > 0 else b) * c, z))


def cloth(m, g):
    P, H = math.pi, "Head"
    lay = lambda i: [H, H, {H: 0.75, "Chest": 0.25}, {H: 0.35, "Chest": 0.65}, "Chest"][i]
    # the veil before her face: deep pleats, a torn hem that ends in a point
    U = [k / 5 for k in range(-5, 6)]
    hem = (0.42, 0.34, 0.5, 0.16, 0.2, 0.0, 0.2, 0.16, 0.5, 0.34, 0.42)
    rows = []
    for z, half, y, deep in ((9.55, 0.56, -0.72, 0.03), (8.95, 0.62, -0.9, 0.06), (8.3, 0.74, -1.04, 0.1), (7.35, 0.96, -1.24, 0.17)):
        rows.append([V((half * u, y + 0.42 * abs(u) ** 2.2 + deep * (k % 2), z + (hem[k] if z < 8 else 0) + (0.16 * u * u if z > 9.5 else 0))) for k, u in enumerate(U)])
    f0 = len(m.f)
    m.drape(rows, lambda p: V((0, 0.08, 0)), lambda i, k: "veil" if k % 2 else "fold", "dark", [H, H, {H: 0.4, "Veil": 0.6}, "Veil"], closed=False)
    m.limb([(0, -0.1, 9.5), (0, -0.25, 8.6), (0, -0.2, 7.7)], [(0.5, 0.5), (0.56, 0.52), (0.6, 0.5)], "dark", [H, H, {H: 0.5, "Chest": 0.5}], up=(0, -1, 0), n=8)
    front = m.surface(f0, f0 + 60)
    for s in (1, -1):
        e = [(0.19 * s + x, 8.93 + z) for x, z in ((-0.12, 0.0), (-0.06, -0.1), (0.06, -0.1), (0.12, 0.0), (0.06, 0.1), (-0.06, 0.1))]
        g.decal(front, e, 0.05, "eye", H, sink=0.02)
    # the hood: from the crown over the shoulders, open in front
    N = 18
    rows = []
    for i, z in enumerate((9.62, 9.1, 8.45, 7.85, 7.35)):
        a0 = (0.12, 0.52, 0.8, 1.02, 1.18)[i]
        r = []
        for k in range(N + 1):
            a = lerp(a0, 2 * P - a0, k / N)
            back = max(0.0, -math.cos(a))
            drop = 0 if i < 4 else -0.5 * back ** 2 + 0.24 * (k % 2) - 0.1 * (k in (0, N))
            r.append(hood(a, z + drop, (0.02, 0.05, 0.08, 0.11, 0.13)[i] * (1 if k % 2 == 0 else -0.7)))
        rows.append(r)
    m.drape(rows, lambda p: V((-p.x, -p.y, 0)).normalized() * 0.08, lambda i, k: "veil" if k % 2 else "fold", "dark", [lay(i) for i in range(5)], closed=False)
    # the long ribbons that stream from it
    for s, nm in ((1, "L"), (-1, "R")):
        for d in RIBBONS:
            p, wide = ribbon(d, s)
            fine, ups = [], []
            for i in range(len(p) - 1):  # Catmull-Rom, two steps a span
                a, b, c, e = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
                for t in (0.0, 0.5):
                    fine.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
            fine.append(p[-1])
            M = len(fine) - 1
            up = V((0.35 * s, -0.55, 1)).normalized()
            for i in range(M + 1):  # the flat side is carried along the curve, so it never folds over
                t = (fine[min(i + 1, M)] - fine[max(i - 1, 0)]).normalized()
                up = (up - t * up.dot(t)).normalized()
                ups.append(Matrix.Rotation(s * 0.35 * math.sin(i * 0.6), 3, t) @ up)
            root = "Chest" if d == "R3" else "Head"
            w = [{root: 1 - smooth(i / 2.2) + 1e-4, f"{d}_{nm}": smooth(i / 2.2) * (1 - smooth((i - 3) / 3.0)) + 1e-4, f"{d}B_{nm}": smooth((i - 3) / 3.0) + 1e-4} for i in range(M + 1)]
            size = [(wide * (0.75 + 0.5 * math.sin(math.pi * i / M)) * min(1.0, 3 * (1 - i / M) + 0.1), 0.055) if i < M else (0, 0) for i in range(M + 1)]
            m.limb(fine, size, "veil", w, up=ups, n=4, rot=0.0, cap1=False)


def crown(m):
    """A silver ring that leans back, cracked in front, with bent points."""
    R = Matrix.Rotation(-0.2, 3, "X")
    c = V((0, 0.02, 9.62))
    at = lambda r, a, z: c + R @ V((r * math.sin(a), -r * math.cos(a), z))
    n, H = 16, "Head"
    ids = [m.verts([at(r, math.tau * (k + 0.5) / n, z) for k in range(n)], H) for r, z in ((0.88, -0.16), (0.92, 0.14), (0.78, 0.17), (0.76, -0.18))]
    for i in range(4):
        for k in range(n):
            j, e = (k + 1) % n, (i + 1) % 4
            m.face((ids[i][k], ids[i][j], ids[e][j], ids[e][k]), "silver")
    # the crack
    q = [(0.0, -0.17), (0.05, -0.05), (-0.04, 0.03), (0.04, 0.17)]
    m.loft([[at(0.93, a - 0.035, z), at(0.93, a + 0.035, z), at(0.86, a + 0.035, z), at(0.86, a - 0.035, z)] for a, z in q], "crack", H)
    for a, h, lean, k in ((-1.25, 0.72, 0.3, 1.0), (-0.32, 0.78, 0.05, 1.0), (0.62, 0.7, 0.16, 0.92), (1.3, 0.42, 0.26, 0.72), (2.15, 0.62, 0.2, 0.9), (3.0, 0.78, 0.08, 1.0), (4.15, 0.46, 0.24, 0.75)):
        w = 0.13 * k
        r = 0.84
        sec = lambda d, z, ww, th, sh=0.0: [at(r + d + y, a + (x + sh) / r, z) for x, y in ((-ww, -th), (ww, -th), (ww, th), (-ww, th))]
        m.loft([sec(0, 0.1, w * 0.85, 0.055), sec(lean * 0.6, h * 0.62, w * 0.72, 0.05), sec(lean * 0.72, h * 0.72, w * 1.02, 0.065, 0.05 * k), sec(lean * 0.3, h * 1.18, 0.012, 0.012, 0.17 * k)], "silver", H)


def build():
    m, g = Mesh(), Mesh()
    smoke(m)
    armour(m)
    arms(m)
    cloth(m, g)
    crown(m)
    return finish_build(m, g)
