"""RB13 Ereshka, Queen of the Eighth Gate: the figure behind die S11 (sheet References/R3_Uruk/RB13_Ereshkigal.png). Golden side tails with black bows, a silver
crescent with a cyan flame for a crown, a black dress with a silver band, a floor-long cloak of ash owl feathers lined with crimson, seven keys at her belt,
a giant key for a staff with a caged flame on it."""
exec(open(os.path.join(HERE, "..", "r3", "ishtar.py"), encoding="utf8").read())  # the face, the cut dress panels and the hands of her sister

NAME, ID = "Ereshkigal", "RB13"
PORTRAIT = ((3.0, -13.4, 9.6), (-0.3, -0.1, 9.15), 67)
HERO = ((8, -22, 9.0), (-0.2, 0, 6.2), 56)
PAL = {"skin": ("FFE4D2", "FBCFB4", "D89E84", "9A684E"), "hair": ("FFD070", "F2B04C", "C68232", "865220"), "gold": ("EEF0F6", "C6C8D2", "92949F", "5E606E"), "steel": ("6C6E7C", "50525E", "363842", "22232B"), "black": ("44424E", "302E38", "201F27", "121117"), "blackD": ("2C2A34", "201F27", "16151B", "0C0B10"),
       "silk": ("DAD6E2", "BEBAC8", "928E9E", "646070"), "silkD": ("7E7A8A", "5E5A6A", "46424E", "302D36"), "ash": ("A29CAE", "857F92", "625D70", "423E4C"), "ashD": ("8E889C", "716B7F", "514C5E", "35313E"), "wine": ("D83A5C", "B02846", "7E1A34", "4C0E20"),
       "ink": "1A1016", "white": "FFF4F2", "iris": "F01E36", "irisD": "8E0A1C", "lip": "A04A4A", "lash": "1C1418", "brow": "8A5A28", "flame": "5CEAFF"}
_x = {"Cape": ("Chest", (0, 1.0, 6.6), (0, 1.75, 4.2)), "CapeB": ("Cape", (0, 1.75, 4.2), (0, 2.6, 0.9)), "Keys": ("Hips", (0, -0.98, 5.3), (0, -1.12, 4.2)), "Gown": ("Hips", (0, -0.9, 4.6), (0, -1.5, 1.2)),
      "Lamp": ("Hand_R", (-3.62, -1.5, 9.1), (-3.62, -1.5, 7.8)), "Chain": ("Forearm_L", (2.06, -0.55, 4.45), (2.12, -0.6, 3.0))}
for _s, _n in ((1, "L"), (-1, "R")):
    _x.update({f"Tail_{_n}": ("Head", (1.12 * _s, 0.3, 8.0), (1.75 * _s, 0.66, 6.5)), f"TailB_{_n}": (f"Tail_{_n}", (1.75 * _s, 0.66, 6.5), (2.2 * _s, 0.7, 4.2)),
               f"Side_{_n}": ("Chest", (1.5 * _s, 0.1, 6.5), (2.2 * _s, 0.1, 4.0)), f"SideB_{_n}": (f"Side_{_n}", (2.2 * _s, 0.1, 4.0), (2.85 * _s, 0.0, 0.8))})
_arm = {"UpperArm_R": ("Chest", (-1.05, 0.0, 6.6), (-1.6, 0.15, 5.7)), "Forearm_R": ("UpperArm_R", (-1.6, 0.15, 5.7), (-2.5, -0.95, 5.65)), "Hand_R": ("Forearm_R", (-2.5, -0.95, 5.65), (-2.72, -1.5, 5.65)), "Fingers_R": ("Hand_R", (-2.72, -1.5, 5.65), (-2.48, -1.6, 5.65))}
BONES = {**human((0, 0.0, 4.7), (0, 0.0, 5.95), (0, -0.05, 7.1), (0, -0.2, 9.4), (1.05, 0.0, 6.6), (1.72, -0.1, 5.6), (2.0, -0.5, 4.6), (2.06, -0.58, 3.9), (1.8, -0.58, 3.4),
                 (0.6, 0.0, 4.5), (0.84, -0.05, 2.5), (0.9, 0.1, 0.8), (1.0, -1.0, 0.25), spine=(0, 0.0, 5.3), extra=_arm), **_x}
STAFF = (-2.76, -1.5)
_S = ((5.4, 0.84, 0.76), (4.4, 1.06, 0.96), (3.2, 1.36, 1.2), (2.0, 1.66, 1.46), (0.6, 2.0, 1.72))  # her dress (on() of ishtar.py reads it)
_K = ((7.0, 0.9, 0.82), (6.5, 1.5, 1.14), (5.7, 1.98, 1.55), (4.6, 2.16, 1.86), (3.0, 2.42, 2.2), (1.6, 2.72, 2.56), (0.1, 3.1, 2.98))  # her cloak


def gown_w(a, z):
    t = smooth((4.9 - z) / 3.6)
    f = max(0, math.cos(a)) ** 2
    side = 0.6 * t * abs(math.sin(a)) ** 0.7
    return {"Hips": max(1 - side - 0.7 * t * f, 0) + 1e-4, "Thigh_L" if math.sin(a) >= 0 else "Thigh_R": side + 1e-4, "Gown": 0.7 * t * f + 1e-4}


def cl(a, z, out=0.0):
    for (z0, x0, y0), (z1, x1, y1) in zip(_K, _K[1:]):
        if z >= z1:
            break
    t = max(0, (z0 - z) / (z0 - z1))
    return arc(a, lerp(x0, x1, t) + out, lerp(y0, y1, t) + out, z, 0.08)


def cloak_w(a, z):
    u, v = smooth((6.7 - z) / 1.4), smooth((4.9 - z) / 2.6)
    s = 1.0 if math.cos(a) > 0 else smooth(abs(math.sin(a)) * 1.15)
    n = "L" if math.sin(a) >= 0 else "R"
    w = {"Chest": 1 - u, "Cape": (1 - s) * u * (1 - v), "CapeB": (1 - s) * u * v, f"Side_{n}": s * u * (1 - v), f"SideB_{n}": s * u * v}
    return {k: q + 1e-4 for k, q in w.items() if q > 0.01}


def edge(z):
    """Where the cloak opens: narrow at the throat, behind the arms, a little forward again at the hem."""
    return lerp(0.55, 1.5, smooth((6.9 - z) / 0.9)) - 0.2 * smooth((3.6 - z) / 3.0)


def crescent(m, c, r, thick, deep, color, w, turn=0.0, open_=0.62, n=9):
    """A crescent moon facing the front, its horns up. turn leans it."""
    c, T = V(c), turn * math.pi
    F = lambda a, l, y: c + V((l * math.sin(a + T), y, -l * math.cos(a + T)))
    rings = []
    for k in range(n):
        q = lerp(-1, 1, k / (n - 1))
        a, t = q * math.pi * open_, max(1 - abs(q) ** 1.8, 0.0)
        d, lo, hi = deep * (0.3 + 0.7 * t), r - 2 * thick * t - 0.03, r
        mid = (lo + hi) / 2
        rings.append([F(a, hi, -d * 0.35), F(a, mid, -d), F(a, lo, -d * 0.35), F(a, lo, d * 0.35), F(a, mid, d), F(a, hi, d * 0.35)])
    m.loft(rings, color, w)


def link(m, c, long, wide, th, w, color="gold", turn=0.0, n=6, up=None):
    """One link of a chain (or the bow of a key): a ring in the plane of `up` and a direction turned round it."""
    c, u = V(c), V(up or (0, 0, 1)).normalized()
    s = Matrix.Rotation(turn, 3, u) @ (V((1, 0, 0)) - u * u.x).normalized()
    f = u.cross(s)
    q = lambda k, d: [c + s * (wide + k) * math.cos(math.tau * i / n) + u * (long + k) * math.sin(math.tau * i / n) + f * d for i in range(n)]
    ids = [m.verts(q(k, d), w) for k, d in ((0, th / 2), (0, -th / 2), (-th, -th / 2), (-th, th / 2))]
    for a in range(4):
        for i in range(n):
            j, b = (i + 1) % n, (a + 1) % 4
            m.face((ids[a][i], ids[a][j], ids[b][j], ids[b][i]), color)


def plume(m, root, d, n, l, w, bone, color):
    """An owl feather: folded along its shaft, wide in the middle, ending in a point."""
    root, d = V(root), V(d).normalized()
    n = (V(n) - d * V(n).dot(d)).normalized()
    u = d.cross(n)
    p = lambda t, x, h: root + d * l * t + u * w * x + n * w * h
    r = m.verts([p(0, -0.34, 0), p(0.42, -0.5, 0), p(0.76, -0.36, -0.02), p(1, 0, -0.04), p(0.76, 0.36, -0.02), p(0.42, 0.5, 0), p(0, 0.34, 0)], bone)
    a, b, c = m.verts([p(0, 0, 0.1), p(0.42, 0, 0.2), p(0.76, 0, 0.14)], bone)
    for f in ((r[0], r[1], b, a), (r[1], r[2], c, b), (r[2], r[3], c), (r[3], r[4], c), (r[4], r[5], b, c), (r[5], r[6], a, b)):
        m.face(f, color)
    m.face(tuple(reversed(r)), "ashD")


def head(m, g):
    H = "Head"
    skin = visage(m)
    m.loft([[(-0.05, -1.03, 8.2), (0.05, -1.03, 8.2), (0, -1.09, 8.2)], [(-0.09, -1.03, 7.98), (0.09, -1.03, 7.98), (0, -1.2, 7.99)], [(-0.06, -1.03, 7.93), (0.06, -1.03, 7.93), (0, -1.08, 7.93)]], "skin", H)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        D = lambda pts, h, c: m.decal(skin, side(pts), h, c, H)
        D([(0.18, 8.17), (0.32, 8.06), (0.56, 8.09), (0.7, 8.26), (0.68, 8.38), (0.4, 8.34), (0.2, 8.24)], 0.04, "white")
        D([(0.32, 8.075), (0.54, 8.09), (0.59, 8.25), (0.55, 8.38), (0.36, 8.33), (0.28, 8.21)], 0.06, "iris")
        D([(0.385, 8.15), (0.485, 8.16), (0.495, 8.36), (0.385, 8.34)], 0.08, "irisD")
        D([(0.13, 8.17), (0.4, 8.29), (0.64, 8.35), (0.72, 8.28), (0.83, 8.52), (0.68, 8.5), (0.38, 8.41), (0.13, 8.27)], 0.11, "lash")
        D([(0.12, 8.4), (0.42, 8.55), (0.76, 8.68), (0.74, 8.76), (0.4, 8.65), (0.12, 8.5)], 0.1, "brow")
        ear(m, s)
        P = lambda *q: [mx(p, s) for p in q]
        o = lambda x, y, z: mx((x, y, z), s)
        for b, q, t, w, th in (((0.86, -0.7, 9.0), (1.16, -0.86, 8.2), (0.98, -0.84, 7.1), 0.32, 0.2), ((0.98, -0.3, 9.1), (1.2, -0.36, 8.5), (1.06, -0.32, 7.75), 0.3, 0.2)):
            m.lock(*P(b, q, t), w, th, "hair", H, out=o(0.5, -1, 0), seg=(0.0, 0.4, 0.75), prof=(0.9, 1.0, 0.85))
        # a stiff black bow at the root of the tail, its ends hanging
        c = V((1.2, 0.16, 8.12))
        for d, l, w in (((0.86, -0.5, 0.04), 1.05, 0.62), ((0.12, 0.9, 0.12), 1.05, 0.56), ((0.42, -0.62, -0.95), 1.3, 0.36), ((0.05, 0.5, -1.0), 1.15, 0.32)):
            d = V(d).normalized()
            m.lock(*P(c + d * 0.05, c + d * l * 0.55 + V((0.03, -0.02, 0.02)), c + d * l), w, 0.17, "black", H, out=o(0.8, -0.5, 0.2), seg=(0.0, 0.7), prof=(0.35, 1.15))
        stud(m, mx(c + V((0.12, -0.1, 0.0)), s), o(1, -0.3, 0.1), 0.22, 0.2, "black", H)
    m.decal(skin, [(-0.17, 7.765), (0.0, 7.815), (0.17, 7.765), (0.15, 7.735), (0.0, 7.775), (-0.15, 7.735)], 0.04, "lip", H)
    haircap(m, "hair", low=8.75, rx=0.94, ry=0.98)
    hairback(m, "hair", low=7.6)
    # the fringe falls from a parting to both sides
    A = [-1.5, -1.24, -1.02, -0.78, -0.56, -0.34, -0.14, 0, 0.14, 0.34, 0.56, 0.78, 1.02, 1.24, 1.5]
    hem = (8.45, 7.75, 8.3, 7.98, 8.72, 8.44, 9.0, 9.16, 8.98, 8.4, 8.7, 7.94, 8.32, 7.7, 8.45)
    out = lambda a, z: 0.07 + 0.1 * (0.1 < abs(a) < 0.9) - 0.1 * smooth((8.6 - z) / 0.9)
    rows = [[arc(a, 0.56, 0.6, 9.82, -0.06) for a in A], [arc(a, 0.92, 0.98, 9.6, -0.06) for a in A], [arc(a, 1.1, 1.17, 9.26 + 0.06 * (a == 0), -0.06) for a in A], [arc(a, 1.12 + out(a, 9) * 0.6, 1.16 + out(a, 9), min(h + 0.35, 9.12), -0.06) for a, h in zip(A, hem)], [arc(a * 1.03, 1.12 + out(a, h) * 0.6, 1.16 + out(a, h), h, -0.06) for a, h in zip(A, hem)]]
    m.drape(rows, lambda p: V((-p.x, -p.y, -0.3)).normalized() * 0.15, lambda i, k: "hair", "hair", [H] * len(rows), closed=False)
    # the crescent, a bowl for the flame
    n = 8
    r = lambda z, q: [V((q * math.sin(math.tau * k / n), -0.1 - q * math.cos(math.tau * k / n), z)) for k in range(n)]
    m.loft([r(9.56, 0.7), r(9.7, 0.78), r(9.9, 0.5), r(9.98, 0.42)], "gold", H)
    crescent(m, (0, -0.12, 10.66), 1.16, 0.31, 0.36, "gold", H, open_=0.7, n=11)
    flame(g, (0, -0.12, 10.02), 1.0, H)


def flame(g, c, k, w):
    """A cut flame: a fat drop with a bent tip and a small tongue at its side."""
    c = V(c)
    q = lambda rows: [[c + V((x + r * math.cos(math.tau * i / 6 + 0.3 * j), r * 0.72 * math.sin(math.tau * i / 6 + 0.3 * j), z)) * k for i in range(6)] if r else [c + V((x, 0, z)) * k] for j, (z, x, r) in enumerate(rows)]
    g.loft(q(((0, 0, 0.2), (0.32, 0.0, 0.42), (0.68, -0.06, 0.36), (1.02, 0.03, 0.22), (1.3, 0.14, 0.1), (1.56, 0.08, 0))), "flame", w)
    g.loft(q(((0.5, 0.3, 0.12), (0.74, 0.4, 0.13), (1.05, 0.36, 0))), "flame", w)


def tails(m):
    rows = ((8.35, 0.98, 1.3, 0.26), (8.0, 1.0, 1.8, 0.3), (7.3, 1.12, 2.5, 0.42), (6.75, 1.5, 2.36, 0.56), (6.05, 1.62, 3.12, 0.62), (5.4, 2.05, 2.86, 0.64), (4.85, 2.12, 2.98, 0.62), (3.6, 2.66, 2.66, 0.6))
    for s, n in ((1, "L"), (-1, "R")):
        A, B = f"Tail_{n}", f"TailB_{n}"
        ws = ("Head", {"Head": 0.5, A: 0.5}, A, {A: 0.6, B: 0.4}, {A: 0.2, B: 0.8}, B, B, B)
        rings = []
        for z, a, b, y in rows:
            w = b - a
            d = 0.16 + 0.38 * w
            rings.append([mx(p, s) for p in ((a, y, z + 0.12), (a + 0.3 * w, y - d, z), (a + 0.72 * w, y - d * 0.8, z), (b, y, z - 0.1), (a + 0.66 * w, y + d, z), (a + 0.2 * w, y + d * 0.7, z))] if w else [mx((a, y, z), s)])
        m.loft(rings, "hair", list(ws))


def bodice(m, g):
    C, S, H = "Chest", "Spine", "Hips"
    m.limb([(0, 0.05, 6.7), (0, 0.0, 7.0), (0, -0.06, 7.42)], [(0.8, 0.68), (0.56, 0.54), (0.6, 0.58)], "black", C, up=(0, 1, 0), n=8, rot=EIGHTH)
    f0 = len(m.f)
    hull(m, [(6.86, [(0, -0.52), (0.5, -0.5), (0.74, -0.1), (0.52, 0.44), (0, 0.46)]), (6.5, [(0, -0.78), (0.58, -0.74), (0.96, -0.2), (0.74, 0.58), (0, 0.58)]), (6.1, [(0, -0.8), (0.52, -0.74), (0.86, -0.22), (0.7, 0.54), (0, 0.54)]), (5.6, [(0, -0.64), (0.42, -0.6), (0.72, -0.12), (0.6, 0.46), (0, 0.48)]), (4.9, [(0, -0.72), (0.5, -0.68), (0.92, -0.1), (0.78, 0.6), (0, 0.6)])], "black", [C, C, C, S, H])
    sk = m.surface(f0)
    m.decal(sk, [(-0.16, 6.8), (0.16, 6.8), (0.14, 5.72), (-0.14, 5.72)], 0.07, "silk", C)
    ring_ = lambda z, a, d: ring(z, a, d, d, 12, 0.9)
    m.loft([ring_(5.24, 0.7, 0.62), ring_(5.24, 0.96, 0.86), ring_(5.58, 0.92, 0.82), ring_(5.58, 0.7, 0.62)], "gold", S)
    # seven keys
    for k in range(7):
        a = (k - 3) * 0.36
        o = V((math.sin(a), -math.cos(a), 0))
        c, L = arc(a, 1.34, 1.36, 5.06), 0.56 + 0.16 * (k == 3)
        link(m, c, 0.2, 0.17, 0.1, "Keys", turn=a, n=7)
        t = V((math.cos(a), math.sin(a), 0))
        p = c + o * 0.05
        m.limb([p - V((0, 0, 0.17)), p - V((0, 0, 0.18 + L))], [(0.08, 0.08), (0.08, 0.08)], "gold", "Keys", n=4)
        for z in (0.0, 0.2):
            box(m, p + t * 0.13 - V((0, 0, 0.14 + L - z)), (0.24, 0.12, 0.11), "gold", "Keys", rot=Matrix.Rotation(a, 3, "Z"), k=0.95)
    # the moon that holds her cloak
    crescent(m, (0, -1.5, 6.6), 0.54, 0.15, 0.13, "gold", C, turn=-0.13, open_=0.76, n=9)


def gown(m):
    n = 18
    row = lambda z, o: [on(math.tau * k / n, z, o * (1 if k % 2 else -1)) for k in range(n)]
    zs = (5.35, 4.2, 3.0, 1.8, 0.8)
    m.drape([row(z, o) for z, o in zip(zs, (-0.05, 0.02, 0.05, 0.08, 0.1))], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.1, lambda i, k: "blackD" if k % 2 else "black", "blackD", [[gown_w(math.tau * k / n, z) for k in range(n)] for z in zs])
    ang = lambda x, z: math.asin(min(0.98, x / width(z)))
    f = lambda z: ang(lerp(0.2, 0.36, (5.3 - z) / 4.6), z)
    panel(m, lambda z: -f(z), f, 4.42, lambda u: 0.52, 0.3, "silk", cols=2, rows=5, trim=(False, False), half=0.05)
    for s in (1, -1):
        lo, hi = (lambda z: f(z) * 0.8), (lambda z: lerp(0.62, 0.74, (5.3 - z) / 4.6))
        h = lambda u: lerp(1.12, 0.86, u)
        if s > 0:
            panel(m, lo, hi, 5.3, h, 0.17, "black", cols=3, rows=5, trim=(False, False), half=0.11)
        else:
            panel(m, lambda z: -hi(z), lambda z: -lo(z), 5.3, lambda u: h(1 - u), 0.17, "black", cols=3, rows=5, trim=(False, False), half=0.11)
        # the crimson lining falls forward from the belt
        a0, a1 = (lambda z: lerp(0.66, 0.74, (5.3 - z) / 4.6)), (lambda z: lerp(1.05, 1.32, (5.3 - z) / 4.6))
        q = lambda u: lerp(0.62, 0.3, u)
        grid = [[(lerp(a0(z), a1(z), u) * s, z) for u in ((0, 0.5, 1) if s > 0 else (1, 0.5, 0)) for z in (lerp(5.25, q(u), t),)] for t in (0, 0.25, 0.5, 0.75, 1)]
        m.drape([[on(a, z, 0.42 + 0.1 * (i % 2 == k % 2)) for k, (a, z) in enumerate(r)] for i, r in enumerate(grid)], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.12, lambda i, k: "wine", "wine", [[gown_w(a, z) for a, z in r] for r in grid], closed=False)


def cloak(m):
    C = "Chest"
    zs = (6.9, 6.3, 5.5, 4.4, 3.2, 2.0, 0.95)
    A = [k / 14 for k in range(15)]
    ang = lambda u, z: lerp(edge(z), math.tau - edge(z), u)
    m.drape([[cl(ang(u, z), z, 0.03 * (-1) ** k) for k, u in enumerate(A)] for z in zs], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.14, lambda i, k: "ashD", "wine", [[cloak_w(ang(u, z), z) for u in A] for z in zs], closed=False)
    rows = ((1.9, 12, 2.0), (3.1, 11, 2.2), (4.3, 10, 2.25), (5.5, 9, 2.2))
    for i, (z, n, l) in enumerate(rows):
        for k in range(n):
            u = (k + (0.5 if i % 2 else 0.15 + 0.7 * k / (n - 1) if n > 1 else 0.5)) / n if i % 2 else k / (n - 1)
            a = ang(min(max(u, 0.012), 0.988), z)
            p, q = cl(a, z, 0.1), cl(a, z - 1.0, 0.24)
            o = V((math.sin(a), -math.cos(a), 0.25))
            wide = (math.tau - 2 * edge(z)) * (cl(a, z).xy.length) / n * 1.32
            L = l * (1 + 0.09 * math.sin(7.3 * k + 3.1 * i))
            plume(m, p, q - p, o, L, wide, cloak_w(a, z - 0.6), "ash" if (k * 2 + i) % 3 else "ashD")
    # the mantle on her shoulders: two rows of long feathers, a folded cowl over them
    for z, out, n, l, a0 in ((6.62, 0.12, 11, 1.95, 0.66), (6.92, 0.2, 9, 1.35, 0.44)):
        for k in range(n):
            a = lerp(a0, math.tau - a0, k / (n - 1))
            p = cl(a, z, out)
            q = cl(a, z - 0.7, out + 0.3)
            plume(m, p, q - p, V((math.sin(a), -math.cos(a), 0.6)), l * (1.0 + 0.12 * (k % 2)), 1.16 if n > 10 else 1.0, C, "ash" if k % 2 else "ashD")
    N = 14
    cow = lambda z, rx, ry, dip: [V((rx * math.sin(math.tau * k / N), 0.06 - ry * math.cos(math.tau * k / N), z - dip * max(0, math.cos(math.tau * k / N)) ** 2 + 0.05 * (k % 2))) for k in range(N)]
    m.drape([cow(7.24, 0.62, 0.6, 0.2), cow(7.3, 0.86, 0.8, 0.3), cow(6.94, 1.2, 1.08, 0.42), cow(6.62, 1.42, 1.16, 0.46)], lambda p: V((-p.x, -p.y, -0.7)).normalized() * 0.13, lambda i, k: "ash", "ashD", [C] * 4)


def limbs(m):
    C, H = "Chest", "Hips"
    left = [(0.62, 0.0, 6.5), (1.02, 0.0, 6.55), (1.36, -0.02, 6.1), (1.58, -0.06, 5.8), (1.74, -0.12, 5.55), (1.86, -0.28, 5.15), (2.0, -0.5, 4.62)]
    right = [(0.62, 0.0, 6.5), (1.02, 0.0, 6.55), (1.36, 0.08, 6.1), (1.5, 0.14, 5.84), (1.7, 0.08, 5.68), (2.06, -0.4, 5.66), (2.48, -0.95, 5.65)]
    for s, nm, path in ((1, "L", left), (-1, "R", right)):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        up = [(0, -1, 0)] * 7 if s > 0 else [(0, -1, 0)] * 3 + [(0, -0.6, 0.8), (0, 0, 1), (0, 0, 1), (0, 0, 1)]
        flesh(m, P(*path), [(0.36, 0.4), (0.46, 0.5), (0.44, 0.48), (0.4, 0.44), (0.42, 0.46), (0.46, 0.5), (0.5, 0.54)], "black", [C, {C: 0.4, UA: 0.6}, UA, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=up, n=7)
        a, b = V(P(path[5])[0]), V(P(path[6])[0])
        u1 = (0, -1, 0) if s > 0 else (0, 0, 1)
        m.limb([a.lerp(b, 0.42), a.lerp(b, 0.5), a.lerp(b, 1.02), a.lerp(b, 1.06)], [(0.62, 0.66), (0.78, 0.82), (0.74, 0.78), (0.56, 0.6)], "gold", FA, up=u1, n=4, rot=math.pi / 4)
        if s > 0:
            fist4(m, 1, "L", (2.04, -0.56, 4.58), 0.9, "skin")
        else:
            grip4(m, -1, "R", (2.76, -1.5, 5.65), 0.86, "skin")
        leg(m, s, nm, [(4.7, 0.4, 0.0, 0.46, 0.56, H), (3.6, 0.62, 0.05, 0.42, 0.46, {H: 0.35, TH: 0.65}), (2.5, 0.78, 0.05, 0.38, 0.4, {TH: 0.5, SH: 0.5}), (1.4, 0.88, 0.06, 0.42, 0.46, SH), (0.6, 0.9, 0.08, 0.52, 0.56, {SH: 0.6, FO: 0.4})], "blackD")
        sec = lambda y, hw, z0, z1, k: P((1.0 - hw, y, z0), (1.0 + hw, y, z0), (1.0 + hw * k, y, z1), (1.0 - hw * k, y, z1))
        m.loft([sec(0.7, 0.5, 0, 0.7, 0.9), sec(0.0, 0.6, 0, 0.95, 0.86), sec(-0.7, 0.7, 0, 0.74, 0.8), sec(-1.36, 0.66, 0, 0.5, 0.74), sec(-1.72, 0.4, 0, 0.32, 0.8)], "blackD", FO)
    # a broken chain on her free wrist
    m.limb([(2.05, -0.57, 4.42), (2.08, -0.58, 4.2)], [(0.52, 0.56), (0.52, 0.56)], "gold", "Hand_L", up=(0, -1, 0), n=8, rot=EIGHTH)
    for k in range(4):
        link(m, (2.52, -0.68, 4.14 - 0.36 * k), 0.24, 0.16, 0.085, "Chain", turn=(k % 2) * math.pi / 2 + 0.3)


def staff(m, g):
    """The key of the eighth gate: seven square teeth, a crescent for a bow, the lamp hanging from it."""
    G, (x, y) = "Hand_R", STAFF
    T = lambda z0, z1, r0, r1, c, n=8: m.limb([(x, y, z0), (x, y, z1)], [(r0, r0), (r1, r1)], c, G, up=(0, -1, 0), n=n, rot=math.pi / n)
    T(0.75, 9.1, 0.22, 0.22, "gold", 6)
    m.limb([(x, y, z) for z in (0.02, 0.62, 0.82, 0.96)], [(0.03, 0.03), (0.4, 0.4), (0.4, 0.4), (0.26, 0.26)], "gold", G, up=(0, -1, 0), n=8, rot=EIGHTH)
    for k in range(7):
        box(m, (x - 0.42, y, 4.7 - 0.52 * k), (0.56, 0.32, 0.3), "gold", G, k=0.94)
    m.limb([(x, y, z) for z in (8.7, 8.82, 9.14, 9.26)], [(0.28, 0.28), (0.42, 0.42), (0.5, 0.5), (0.3, 0.3)], "gold", G, up=(0, -1, 0), n=6)
    crescent(m, (x - 0.04, y, 10.26), 1.22, 0.36, 0.26, "gold", G, turn=-0.1, open_=0.7, n=11)
    L, lx = "Lamp", x - 0.86
    for k in range(3):
        link(m, (lx, y, 9.36 - 0.34 * k), 0.23, 0.15, 0.085, G if k == 0 else L, "steel", turn=(k % 2) * math.pi / 2)
    hexa = lambda z, r: [V((lx + r * math.sin(math.tau * i / 6), y - r * math.cos(math.tau * i / 6), z)) for i in range(6)]
    m.loft([[V((lx, y, 8.6))], hexa(8.3, 0.42), hexa(8.22, 0.46), hexa(8.18, 0.3)], "steel", L)
    m.loft([[V((lx, y, 7.08))], hexa(7.38, 0.42), hexa(7.46, 0.46), hexa(7.5, 0.3)], "steel", L)
    for a, b in zip(hexa(8.22, 0.42), hexa(7.44, 0.42)):
        m.limb([a, b], [(0.055, 0.055), (0.055, 0.055)], "steel", L, n=4)
    g.octa((lx, y, 7.84), 0.26, 0.26, 0.4, "flame", L)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    tails(m)
    bodice(m, g)
    gown(m)
    cloak(m)
    limbs(m)
    staff(m, g)
    grow_head(m, g, 1.03)
    return finish_build(m, g)
