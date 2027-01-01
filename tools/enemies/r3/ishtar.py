"""RB11 Ashtara, the Morning Star: the figure behind die S09 (sheet References/R3_Uruk/RB11_Ishtar.png). Two long tails of black hair tied with rose
ribbons, an eight-pointed gold star behind her head and on her mace, a white war dress over navy, one rose and one teal ribbon at her shoulders."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "Ishtar", "RB11"
PORTRAIT = ((3.0, -13.4, 9.2), (0.0, -0.1, 9.0), 48)
HERO = ((8, -21, 8.2), (-0.1, 0, 5.7), 50)
PAL = {"skin": ("FFE0C6", "FBCBA8", "D69A78", "9A664C"), "hair": ("54465A", "3A3042", "271F2E", "17121C"), "rose": ("EE5C88", "D64678", "A2325C", "6A203E"), "teal": ("3CC4C6", "22A6AE", "157C88", "0D515B"), "gold": ("FFCF58", "F8B22E", "C07E1E", "805015"),
       "silk": ("F6F0F0", "EAE2E4", "C4B9C6", "948A9E"), "silkD": ("B9B0C0", "9C93A6", "746C80", "504A5C"), "navy": ("36407E", "272F64", "1B2048", "10132E"), "wood": ("80523C", "643E2E", "462A20", "2C1A14"),
       "ink": "1E1014", "white": "FFF8F0", "iris": "E2283E", "irisD": "8E1026", "lip": "8E3A3A", "lash": "1C1420", "star": "20D8D8"}
_x = {}
for _s, _n in ((1, "L"), (-1, "R")):
    _x.update({f"Tail_{_n}": ("Head", (1.15 * _s, 0.3, 9.3), (2.35 * _s, 0.8, 7.6)), f"TailB_{_n}": (f"Tail_{_n}", (2.35 * _s, 0.8, 7.6), (2.5 * _s, 1.05, 5.8)), f"TailC_{_n}": (f"TailB_{_n}", (2.5 * _s, 1.05, 5.8), (2.9 * _s, 1.1, 3.2)),
               f"Veil_{_n}": ("Chest", (0.8 * _s, 0.5, 6.7), (1.9 * _s, 0.66, 5.0)), f"VeilB_{_n}": (f"Veil_{_n}", (1.9 * _s, 0.66, 5.0), (3.1 * _s, 0.9, 1.6))})
_arm = {"UpperArm_R": ("Chest", (-1.12, 0.0, 6.6), (-1.66, 0.3, 5.66)), "Forearm_R": ("UpperArm_R", (-1.66, 0.3, 5.66), (-2.12, -0.66, 5.6)), "Hand_R": ("Forearm_R", (-2.12, -0.66, 5.6), (-2.22, -1.22, 5.6)), "Fingers_R": ("Hand_R", (-2.22, -1.22, 5.6), (-1.98, -1.32, 5.6))}
_h = human((0, 0.0, 4.7), (0, 0.0, 5.95), (0, -0.05, 7.1), (0, -0.2, 9.4), (1.12, 0.0, 6.6), (1.68, 0.12, 5.64), (1.98, -0.2, 4.7), (2.04, -0.28, 4.0), (1.8, -0.28, 3.5),
           (0.62, 0.0, 4.5), (1.02, -0.05, 2.5), (1.16, 0.1, 0.8), (1.24, -1.0, 0.25), spine=(0, 0.0, 5.3), extra=_arm)
BONES = {**_h, **_x}
MACE = (-2.26, -1.22)
EIGHTH = math.pi / 8


def arc(a, rx, ry, z, cy=0.0):
    return V((rx * math.sin(a), cy - ry * math.cos(a), z))


def star8(m, c, r, col, w, depth=0.3, q=0.4, n=8, long=1.0, back=None, turn=0.0):
    """A solid star facing the front: every ray has a ridge. long = the rays between the four main ones."""
    c = V(c)
    out = []
    for k in range(2 * n):
        a = turn + math.pi * k / n
        l = r * (q if k % 2 else (1.0 if k % 4 == 0 else long))
        out.append(c + V((l * math.sin(a), 0, l * math.cos(a))))
    ids = m.verts(out, w)
    (f,), (b,) = m.verts([c - V((0, depth, 0))], w), m.verts([c + V((0, back or depth, 0))], w)
    for k in range(2 * n):
        j = (k + 1) % (2 * n)
        m.face((f, ids[j], ids[k]), col)
        m.face((b, ids[k], ids[j]), col)


def visage(m):
    """Her head: the block head of the family with a small chin."""
    H = "Head"
    m.limb([(0, 0.08, 6.7), (0, -0.05, 7.85)], [(0.46, 0.46), (0.42, 0.42)], "skin", ["Chest", H], up=(0, 1, 0), n=8, rot=EIGHTH)
    f0 = len(m.f)
    hull(m, [(7.42, [(0, -1.02), (0.2, -0.98), (0.34, -0.5), (0.3, 0.1), (0, 0.2)]), (7.66, [(0, -1.08), (0.42, -0.96), (0.62, -0.4), (0.5, 0.4), (0, 0.5)]), (8.0, [(0, -1.09), (0.62, -0.95), (0.82, -0.3), (0.6, 0.56), (0, 0.68)]),
             (8.45, [(0, -1.07), (0.64, -0.96), (0.86, -0.2), (0.64, 0.62), (0, 0.76)]), (9.0, [(0, -1.03), (0.6, -0.92), (0.84, -0.2), (0.62, 0.64), (0, 0.76)]), (9.4, [(0, -0.6), (0.36, -0.5), (0.5, 0), (0.36, 0.4), (0, 0.5)])], "skin", H)
    return m.surface(f0)


def head(m, g):
    H = "Head"
    skin = visage(m)
    m.loft([[(-0.05, -1.03, 8.2), (0.05, -1.03, 8.2), (0, -1.09, 8.2)], [(-0.1, -1.03, 7.98), (0.1, -1.03, 7.98), (0, -1.2, 7.99)], [(-0.06, -1.03, 7.93), (0.06, -1.03, 7.93), (0, -1.08, 7.93)]], "skin", H)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        D = lambda pts, h, c: m.decal(skin, side(pts), h, c, H)
        D([(0.18, 8.2), (0.32, 8.06), (0.56, 8.08), (0.7, 8.26), (0.68, 8.42), (0.4, 8.4), (0.2, 8.28)], 0.04, "white")
        D([(0.33, 8.07), (0.53, 8.085), (0.58, 8.25), (0.54, 8.42), (0.36, 8.4), (0.29, 8.22)], 0.06, "iris")
        D([(0.385, 8.17), (0.485, 8.17), (0.495, 8.4), (0.385, 8.4)], 0.08, "irisD")
        D([(0.14, 8.22), (0.4, 8.36), (0.64, 8.38), (0.72, 8.28), (0.84, 8.53), (0.68, 8.5), (0.38, 8.45), (0.14, 8.31)], 0.11, "lash")
        D([(0.14, 8.47), (0.44, 8.6), (0.76, 8.64), (0.75, 8.7), (0.42, 8.68), (0.14, 8.55)], 0.1, "hair")
        ear(m, s)
        P = lambda *q: [mx(p, s) for p in q]
        o = lambda x, y, z: mx((x, y, z), s)
        for b, q, t, w, th in (((0.8, -0.74, 9.2), (1.06, -0.9, 8.4), (0.9, -0.86, 7.25), 0.27, 0.2), ((0.94, -0.32, 9.1), (1.12, -0.36, 8.5), (1.02, -0.36, 7.85), 0.24, 0.18)):
            m.lock(*P(b, q, t), w, th, "hair", H, out=o(0.5, -1, 0), seg=(0.0, 0.4, 0.75), prof=(0.9, 1.0, 0.85))
        # the bow: pointed loops round the root of the tail
        c = V((1.02, 0.02, 9.16))
        for d, l, w in (((-0.18, -0.35, 0.92), 0.95, 0.4), ((0.62, -0.42, 0.72), 1.15, 0.46), ((0.95, -0.42, -0.1), 1.0, 0.4), ((0.55, -0.5, -0.85), 1.2, 0.34), ((-0.05, -0.62, -0.8), 1.05, 0.3), ((0.5, 0.6, 0.7), 0.95, 0.42)):
            d = V(d).normalized()
            m.lock(*P(c + d * 0.05, c + d * l * 0.6 + V((0.02, -0.1, 0.0)), c + d * l), w, 0.17, "rose", H, out=o(0.3, -1, 0.1), seg=(0.0, 0.62), prof=(0.3, 1.0))
        stud(m, mx(c + V((0.1, -0.42, 0.02)), s), o(0.4, -1, 0.1), 0.2, 0.16, "rose", H)
    # a small smile that shows her teeth
    m.decal(skin, [(-0.2, 7.79), (0.02, 7.66), (0.24, 7.72), (0.38, 7.92), (0.18, 7.84), (-0.02, 7.8)], 0.035, "lip", H)
    m.decal(skin, [(-0.09, 7.775), (0.03, 7.705), (0.2, 7.745), (0.27, 7.835), (0.17, 7.81), (0.0, 7.775)], 0.055, "white", H)
    haircap(m, "hair", low=8.75, rx=0.9, ry=0.96)
    hairback(m, "hair", low=7.45)
    # the fringe: one cut sheet
    A = [-1.36, -0.94, -0.66, -0.3, 0, 0.3, 0.66, 0.94, 1.36]
    hem = (8.4, 8.5, 8.62, 8.52, 8.68, 8.56, 8.66, 8.52, 8.42)
    rows = [[arc(a, 0.62, 0.66, 9.7, -0.06) for a in A], [arc(a, 1.12, 1.2 + 0.14 * (abs(a) == 0.66), 9.22, -0.06) for a in A], [arc(a, 1.16, 1.27 + 0.16 * (abs(a) == 0.66), h, -0.06) for k, (a, h) in enumerate(zip(A, hem))]]
    m.drape(rows, lambda p: V((-p.x, -p.y, -0.3)).normalized() * 0.16, lambda i, k: "hair", "hair", [H] * len(rows), closed=False)
    crown(m, g)


def crown(m, g):
    """The brow band over her fringe, a kite with her stone, the star behind her head."""
    H, n, cy = "Head", 14, -0.06
    r = lambda z, e: [V(((1.13 + e) * math.sin(math.tau * k / n), cy - (1.29 + e) * math.cos(math.tau * k / n), z)) for k in range(n)]
    m.loft([r(8.94, -0.14), r(8.94, 0.05), r(9.2, 0.03), r(9.2, -0.16)], "gold", H)
    kite = lambda q, y, w=0.42, h=0.52: [V((x * q, y, 9.08 + z * q)) for x, z in ((0, -h * 0.9), (w, 0), (0, h), (-w, 0))]
    m.loft([kite(1.0, -1.22), kite(1.0, -1.45), kite(0.84, -1.53)], "gold", H)
    g.loft([kite(1.0, -1.49, 0.24, 0.33), kite(1.0, -1.55, 0.24, 0.33), kite(0.2, -1.69, 0.24, 0.33)], "star", H)
    star8(m, (0, 0.66, 9.0), 2.55, "gold", H, depth=0.4, q=0.37, long=0.94)


def tails(m):
    """Two long tails, cut like folded paper: every bulge leans the other way."""
    rows = ((9.66, 1.02, 1.5, 0.3), (9.3, 1.1, 2.2, 0.42), (8.5, 1.36, 2.5, 0.6), (7.7, 1.42, 2.36, 0.72), (6.95, 1.6, 3.22, 0.84), (6.25, 1.95, 3.0, 0.92), (5.5, 2.02, 3.62, 1.0), (4.85, 2.36, 3.34, 1.04), (4.3, 2.5, 3.5, 1.06), (3.1, 3.02, 3.02, 1.06))
    for s, n in ((1, "L"), (-1, "R")):
        A, B, C = f"Tail_{n}", f"TailB_{n}", f"TailC_{n}"
        ws = (A, A, A, {A: 0.6, B: 0.4}, B, {B: 0.6, C: 0.4}, C, C, C, C)
        rings = []
        for z, a, b, y in rows:
            w = b - a
            d = 0.16 + 0.34 * w
            rings.append([mx(p, s) for p in ((a, y, z + 0.12), (a + 0.3 * w, y - d, z), (a + 0.72 * w, y - d * 0.8, z), (b, y, z - 0.1), (a + 0.66 * w, y + d, z), (a + 0.2 * w, y + d * 0.7, z))] if w else [mx((a, y, z), s)])
        m.loft(rings, "hair", list(ws))


def bodice(m, g):
    C, S, H = "Chest", "Spine", "Hips"
    m.limb([(0, 0.05, 6.5), (0, 0.0, 7.0)], [(0.62, 0.56), (0.42, 0.42)], "skin", C, up=(0, 1, 0), n=8, rot=EIGHTH)
    f0 = len(m.f)
    hull(m, [(6.86, [(0, -0.52), (0.5, -0.5), (0.74, -0.1), (0.52, 0.44), (0, 0.46)]), (6.5, [(0, -0.8), (0.58, -0.76), (0.98, -0.2), (0.74, 0.58), (0, 0.58)]), (6.1, [(0, -0.82), (0.54, -0.76), (0.9, -0.22), (0.7, 0.54), (0, 0.54)]), (5.6, [(0, -0.66), (0.44, -0.62), (0.76, -0.12), (0.6, 0.46), (0, 0.48)]), (4.9, [(0, -0.76), (0.5, -0.72), (0.98, -0.1), (0.78, 0.6), (0, 0.6)])], "navy", [C, C, C, S, H])
    sk = m.surface(f0)
    m.decal(sk, [(-0.5, 6.74), (0.5, 6.74), (0.56, 6.4), (0.4, 5.72), (-0.4, 5.72), (-0.56, 6.4)], 0.07, "silk", C)
    b = lambda y, k: [(-0.46 * k, y, 6.78), (0.46 * k, y, 6.78), (0.36 * k, y - 0.06, 5.7), (-0.36 * k, y - 0.06, 5.7)]
    m.loft([b(0.45, 1), b(0.7, 1)], "silk", C)
    # the collar: two rows of cut gold plates, a point on her chest
    N = 12
    for z, r0, r1, dz, tip, q in ((7.02, 0.52, 1.16, 0.4, 0.34, 0.12), (7.3, 0.46, 0.92, 0.36, 0.24, 0.2)):
        rows = []
        for t in (0, 1):
            rr = []
            for k in range(N):
                a = math.tau * k / N
                f = max(0, math.cos(a)) ** 4
                r = lerp(r0, r1, t)
                rr.append(V((r * math.sin(a), 0.02 - r * (0.86 + 0.14 * f) * math.cos(a), z - t * (dz + tip * f) + 0.05 * t * (k % 2))))
            rows.append(rr)
        m.drape(rows, lambda p, q=q: V((-p.x, -p.y, -0.9)).normalized() * q, lambda i, k: "gold", "gold", [C, C])
    ring_ = lambda z, a, d: ring(z, a, d, d, 14, 0.9)
    m.loft([ring_(5.22, 0.7, 0.6), ring_(5.22, 1.0, 0.88), ring_(5.38, 0.98, 0.86), ring_(5.38, 0.7, 0.6)], "gold", S)
    m.loft([ring_(5.36, 0.7, 0.6), ring_(5.36, 0.91, 0.8), ring_(5.6, 0.89, 0.78), ring_(5.6, 0.7, 0.6)], "wood", S)
    m.loft([ring_(5.58, 0.66, 0.56), ring_(5.58, 0.94, 0.83), ring_(5.74, 0.92, 0.81), ring_(5.74, 0.66, 0.56)], "gold", S)
    star8(m, (0, -0.92, 5.48), 0.62, "gold", S, depth=0.22, q=0.52, n=6)


# The dress lies on this surface: height -> (rx, ry).
_S = ((5.4, 0.9, 0.8), (4.4, 1.26, 1.1), (3.2, 1.66, 1.38), (2.0, 2.02, 1.58), (1.0, 2.24, 1.7))


def on(a, z, out=0.0):
    for (z0, x0, y0), (z1, x1, y1) in zip(_S, _S[1:]):
        if z >= z1:
            break
    t = min(1.2, max(0, (z0 - z) / (z0 - z1)))
    return arc(a, lerp(x0, x1, t) + out, lerp(y0, y1, t) + out, z, 0.04)


def width(z):
    return on(math.pi / 2, z).x


def gown_w(a, z):
    k = 0.62 * smooth((5.0 - z) / 3.4) * (0.5 + 0.5 * abs(math.sin(a)))
    return {"Hips": 1 - k, "Thigh_L" if math.sin(a) >= 0 else "Thigh_R": k + 1e-4}


def panel(m, a0, a1, z0, hem, out, color, cols=4, rows=5, trim=(True, True), half=0.1, lay=0.13, inner="silkD"):
    """A piece of the gown between two edges a0(z), a1(z), from z0 to hem(u), its border laid with gold."""
    uv = lambda u, t: (lambda z: (lerp(a0(z), a1(z), u), z))(lerp(z0, hem(u), t))
    grid = [[uv(k / cols, i / rows) for k in range(cols + 1)] for i in range(rows + 1)]
    fold = lambda i, k: 0.05 * ((k + i) % 2) if 0 < i < rows and 0 < k < cols else 0
    m.drape([[on(a, z, out - fold(i, k)) for k, (a, z) in enumerate(r)] for i, r in enumerate(grid)], lambda p: V((-p.x, -p.y, 0)).normalized() * lay, lambda i, k: color, inner, [[gown_w(a, z) for a, z in r] for r in grid], closed=False)
    edge = ([(0, 0.0), (0, 0.33), (0, 0.66), (0, 1)] if trim[0] else [(0, 1)]) + [(k / cols, 1) for k in range(1, cols)] + ([(1, 1), (1, 0.66), (1, 0.33), (1, 0)] if trim[1] else [(1, 1)])
    q = [uv(*e) for e in edge]
    strip(m, [on(a, z, out + 0.03) for a, z in q], [V((math.sin(a), -math.cos(a), 0)) for a, _ in q], half, 0.1, "gold", [gown_w(a, z) for a, z in q])


def gown(m):
    ang = lambda x, z: math.asin(min(0.98, x / width(z)))
    v = lambda side, tip: (lambda u: lerp(tip, side, abs(2 * u - 1)))
    wide = lambda z, k0, k1, z0, z1: lerp(k0, k1, min(1, max(0, (z0 - z) / (z0 - z1))))
    # navy pleats under everything
    n = 20
    row = lambda z, o: [on(math.tau * k / n, z, o * (1 if k % 2 else -1)) for k in range(n)]
    m.drape([row(5.35, -0.06), row(4.3, 0.02), row(3.35, 0.05)], lambda p: V((-p.x, -p.y, 0)).normalized() * 0.1, lambda i, k: "navy", "navy", [[gown_w(math.tau * k / n, z) for k in range(n)] for z in (5.35, 4.3, 3.35)])
    f = lambda z: ang(wide(z, 0.28, 0.64, 5.3, 3.4), z)
    panel(m, lambda z: -f(z), f, 5.3, v(3.35, 2.55), 0.36, "silk", cols=4, rows=3)
    for s in (1, -1):
        for lo0, lo1, hi, z0, hem, out in ((0.6, 0.86, 1.9, 4.9, (3.2, 2.9, 2.35, 2.7), 0.18), (0.5, 0.74, 1.76, 5.3, (4.35, 4.1, 3.65, 4.0), 0.32)):
            lo = lambda z, lo0=lo0, lo1=lo1, z0=z0: lerp(lo0, lo1, min(1, (z0 - z) / 1.6))
            h = lambda u, hem=hem: lerp(hem[min(2, int(u * 3))], hem[min(2, int(u * 3)) + 1], u * 3 - min(2, int(u * 3)))
            if s > 0:
                panel(m, lo, lambda z, hi=hi: hi, z0, h, out, "silk", cols=3, rows=3)
            else:
                panel(m, lambda z, hi=hi: -hi, lambda z, lo=lo: -lo(z), z0, lambda u, h=h: h(1 - u), out, "silk", cols=3, rows=3)
        a, b = (1.95, math.pi - 0.3) if s > 0 else (math.pi + 0.3, math.tau - 1.95)
        panel(m, lambda z, a=a: a, lambda z, b=b: b, 5.3, lambda u, s=s: lerp(3.0, 2.3, u if s > 0 else 1 - u), 0.12, "silk", cols=3, rows=3, trim=(False, False))
    k = lambda z: lerp(0.36, 0.56, min(1, (5.3 - z) / 3))
    panel(m, lambda z: math.pi - k(z), lambda z: math.pi + k(z), 5.3, v(2.3, 1.45), 0.36, "silk", cols=4, rows=4)


def limbs(m):
    C, H = "Chest", "Hips"
    left = [(0.66, 0.0, 6.56), (1.08, 0.0, 6.6), (1.34, 0.05, 6.22), (1.54, 0.1, 5.9), (1.7, 0.12, 5.6), (1.78, 0.02, 5.36), (1.9, -0.1, 5.0), (1.97, -0.19, 4.7)]
    right = [(0.66, 0.0, 6.56), (1.08, 0.02, 6.6), (1.34, 0.14, 6.22), (1.52, 0.26, 5.9), (1.66, 0.3, 5.66), (1.8, 0.0, 5.62), (1.98, -0.36, 5.6), (2.12, -0.66, 5.6)]
    for s, nm, path in ((1, "L", left), (-1, "R", right)):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        up = [(0, -1, 0)] * 8 if s > 0 else [(0, -1, 0)] * 3 + [(0, -0.6, 0.8), (0, -0.3, 1), (0, 0, 1), (0, 0, 1), (0, 0, 1)]
        q = P(*path)
        flesh(m, q[:4], [(0.34, 0.38), (0.44, 0.48), (0.42, 0.46), (0.36, 0.4)], "skin", [C, {C: 0.4, UA: 0.6}, UA, UA], up=up[:4], n=7)
        flesh(m, q[3:], [(0.42, 0.46), (0.42, 0.46), (0.46, 0.5), (0.42, 0.46), (0.36, 0.4)], "navy", [UA, {UA: 0.5, FA: 0.5}, FA, FA, FA], up=up[3:], n=7)
        e, f = V(q[2]), V(q[3])
        m.limb([e.lerp(f, 0.62), e.lerp(f, 1.12)], [(0.52, 0.56), (0.5, 0.54)], "gold", UA, up=(0, -1, 0), n=8, rot=EIGHTH)
        a, b = V(q[5]), V(q[7])
        u1, L = (0, -1, 0) if s > 0 else (0, 0, 1), lambda t: a.lerp(b, t)
        m.limb([L(0.22), L(0.32), L(0.86), L(0.98)], [(0.56, 0.6), (0.68, 0.72), (0.62, 0.66), (0.48, 0.52)], "gold", FA, up=u1, n=8, rot=EIGHTH)
        if s > 0:
            fist4(m, 1, "L", (2.0, -0.23, 4.68), 1.12, "navy")
        else:
            grip4(m, -1, "R", (2.26, -1.22, 5.6), 1.08, "navy")
        leg(m, s, nm, [(4.7, 0.42, 0.0, 0.5, 0.6, H), (3.9, 0.7, 0.0, 0.7, 0.8, {H: 0.35, TH: 0.65}), (3.15, 0.92, -0.02, 0.86, 0.92, TH), (2.6, 0.99, -0.02, 0.76, 0.82, {TH: 0.55, SH: 0.45}), (2.2, 1.03, 0.0, 0.5, 0.56, SH)], "navy")
        m.limb(P((1.0, -0.02, 2.86), (1.01, -0.02, 2.62), (1.05, 0.03, 1.8), (1.12, 0.1, 0.95), (1.16, 0.06, 0.5)), [(0.78, 0.86), (0.86, 0.94), (0.72, 0.78), (0.54, 0.6), (0.6, 0.7)], "silk", [{TH: 0.35, SH: 0.65}, SH, SH, {SH: 0.7, FO: 0.3}, FO], up=(0, -1, 0), n=8, rot=EIGHTH)
        star8(m, mx((1.02, -0.92, 2.32), s), 0.66, "gold", SH, depth=0.18, q=0.3, n=4, long=0.72)
        sec = lambda y, hw, z0, z1, k: P((1.24 - hw, y, z0), (1.24 + hw, y, z0), (1.24 + hw * k, y, z1), (1.24 - hw * k, y, z1))
        m.loft([sec(0.86, 0.6, 0, 0.34, 0.97), sec(0.1, 0.7, 0, 0.34, 0.97), sec(-0.9, 0.82, 0, 0.34, 0.97), sec(-1.46, 0.64, 0, 0.34, 0.97)], "gold", FO)
        foot(m, s, nm, [(0.78, 1.22, 0.54, 0.95, 0.9), (0.1, 1.22, 0.62, 1.15, 0.86), (-0.5, 1.24, 0.74, 0.98, 0.84), (-0.98, 1.24, 0.74, 0.76, 0.84), (-1.36, 1.24, 0.56, 0.5, 0.88)], "silk")


def veil(m, s, color, pts, half, bones):
    """A flat folded ribbon with a swallow tail. pts: (centre, side direction, width factor, weight of the lower bone)."""
    A, B, C = bones
    rings, ws = [], []
    for i, (c, d, k, w) in enumerate(pts):
        c, d = V(c), V(d).normalized() * half * k
        t = (V(pts[min(i + 1, len(pts) - 1)][0]) - V(pts[max(i - 1, 0)][0])).normalized()
        n = t.cross(d).normalized() * 0.075
        q = [c - d - n, c + d - n, c + d + n, c - d + n]
        rings.append([mx(p, s) for p in q])
        ws.append(C if w < 0 else {A: 1 - w, B: w + 1e-4})
    m.loft(rings, color, ws)
    (c, d, k, _), (c1, *_r) = pts[-1], pts[-2]
    c, d = V(c), V(d).normalized() * half * k
    t = (c - V(c1)).normalized()
    n = t.cross(d).normalized() * 0.075
    for e, l in ((-1, 1.15), (1, 1.35)):
        a, b = c + d * e, c + d * e * 0.04
        tip = c + d * e * 1.35 + t * l
        r0 = [a - n, b - n, b + n, a + n]
        r1 = [tip + d * -0.06 * e - n * 0.4, tip + d * 0.06 * e - n * 0.4, tip + d * 0.06 * e + n * 0.4, tip + d * -0.06 * e + n * 0.4]
        m.loft([[mx(p + -t * 0.02, s) for p in r0], [mx(p, s) for p in r1]], color, B)


def veils(m):
    d = (0.86, 0.12, 0.5)
    path = [((0.6, 0.5, 6.95), (0.9, 0.1, 0.35), 0.7, -1), ((1.0, 0.7, 6.5), d, 0.85, 0.0), ((1.5, 0.92, 5.8), d, 0.95, 0.2), ((1.92, 0.94, 5.0), d, 1.0, 0.5), ((2.3, 0.86, 4.1), (0.93, 0.12, 0.36), 1.0, 0.85), ((2.62, 0.8, 3.3), (0.95, 0.2, 0.3), 1.05, 1.0), ((2.82, 0.86, 2.6), (0.95, 0.3, 0.2), 1.08, 1.0), ((3.08, 0.86, 2.1), (0.9, 0.25, 0.4), 1.1, 1.0)]
    for s, c, n in ((1, "teal", "L"), (-1, "rose", "R")):
        veil(m, s, c, path, 0.48, (f"Veil_{n}", f"VeilB_{n}", "Chest"))


def mace(m, g):
    G, (x, y) = "Hand_R", MACE
    T = lambda z0, z1, r0, r1, c, n=8: m.limb([(x, y, z0), (x, y, z1)], [(r0, r0), (r1, r1)], c, G, up=(0, -1, 0), n=n, rot=math.pi / n)
    T(4.3, 6.75, 0.23, 0.23, "wood", 6)
    m.limb([(x, y, z) for z in (3.5, 4.08, 4.36, 4.52)], [(0.05, 0.05), (0.42, 0.42), (0.3, 0.3), (0.32, 0.32)], "gold", G, up=(0, -1, 0), n=8, rot=EIGHTH)
    T(6.62, 6.86, 0.36, 0.36, "gold")
    m.limb([(x, y, 6.8), (x, y, 7.7)], [(0.24, 0.24), (0.4, 0.3)], "gold", G, up=(0, -1, 0), n=6)
    star8(m, (x, y, 8.15), 1.36, "gold", G, depth=0.42, q=0.42, long=0.82)
    for e in (1, -1):
        g.octa((x, y - 0.36 * e, 8.15), 0.32, 0.2, 0.42, "star", G)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    tails(m)
    bodice(m, g)
    gown(m)
    limbs(m)
    veils(m)
    mace(m, g)
    grow_head(m, g, 1.14)
    return finish_build(m, g)
