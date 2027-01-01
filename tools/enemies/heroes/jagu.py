"""RB16 Jagu, the Mountain that woke: the figure behind die S06 (sheets Assets/Models/Enemies/_v2/_heroes/Jagu_*.png), 10 units to the crater rim, front -Y.
Extra bones for his acting: LidUp / LidLow close the one eye (rx +62 / -34), Eye turns the pupil, Jaw opens (rx +), Fingers + FingersB + Thumb open the fist
(see palm() in tools/enemies/anim/Jagu.py), Mantle_L / _R lift the roof tiles over a raised arm."""
exec(open(os.path.join(HERE, "..", "r2", "folk.py"), encoding="utf8").read())

NAME, ID = "Jagu", "RB16"
PORTRAIT = ((2.6, -15.5, 9.6), (0.0, -0.5, 8.45), 70)
HERO = ((8, -21, 8.6), (0, 0, 4.9), 50)
PAL = {
    "stone": ("B3A0A7", "98868E", "74656E", "524751"), "brow": ("BDAAB0", "A08E95", "7B6B74", "584C55"), "ash": ("857A82", "6B6169", "50474F", "39323A"), "rock": ("544B55", "3D363F", "2A252C", "1B181D"),
    "basalt": ("48414A", "332E36", "242027", "171419"), "roof": ("8E3444", "7A2B3A", "632130", "4A1722"), "sand": ("E8C695", "D3AC79", "AC865A", "7C5E40"), "rope": ("E4AE62", "C89246", "9B6B2F", "6D491E"),
    "iron": ("66636C", "4B4952", "35333A", "242228"), "glass": ("57525E", "37323D", "25212A", "18151B"), "tooth": ("6E6570", "554D58", "3C3540", "29242C"), "mouth": "17110F", "ink": "2A2027", "lava": "FF8A1E", "slit": "3A0D08",
}
EYE = (0.0, -1.0, 9.06)
HEADS = {"Head", "Jaw", "LidUp", "LidLow", "Eye", "Beard", "BeardB", "BeardC"}


def big(p):
    """The head is drawn round (0, 0, 8) and set in place here: larger, further forward and lower."""
    return V((p[0] * 1.12, p[1] * 1.12 - 0.3, 7.78 + (p[2] - 8.0) * 1.12))


_x = {"Jaw": ("Head", (0.0, 0.0, 8.5), (0.0, -1.2, 8.05)), "LidUp": ("Head", EYE, (0.0, -1.0, 9.5)), "LidLow": ("Head", EYE, (0.0, -1.0, 8.35)), "Eye": ("Head", EYE, (0.0, -1.6, 8.92)),
      "Beard": ("Jaw", (0.0, -1.3, 8.0), (0.0, -1.5, 7.25)), "BeardB": ("Beard", (0.0, -1.5, 7.25), (0.0, -1.52, 6.7)), "BeardC": ("BeardB", (0.0, -1.52, 6.7), (0.0, -1.52, 5.6)),
      "MantleB": ("Chest", (0.0, 1.0, 8.4), (0.0, 2.6, 6.0))}
KN, MID, TIP = V((0.6, 0.0, -1.24)), V((-0.5, 0.0, -1.64)), V((-0.7, 0.0, -0.66))  # knuckle, middle joint and finger tip under the wrist
WR = V((3.72, -0.12, 4.68))
for _s, _n in ((1, "L"), (-1, "R")):
    q = lambda p: tuple(mx(WR + p, _s))
    _x.update({f"Mantle_{_n}": ("Chest", (1.3 * _s, 0.2, 8.2), (4.0 * _s, 0.3, 6.5)), f"Tassel_{_n}": ("Hips", (2.35 * _s, -0.75, 4.3), (2.5 * _s, -0.85, 2.8)),
               f"FingersB_{_n}": (f"Fingers_{_n}", q(MID), q(TIP)), f"Thumb_{_n}": (f"Hand_{_n}", q(V((-0.15, -1.0, -0.3))), q(V((-0.55, -1.3, -1.3))))})
_x = {n: (p, tuple(big(a)), tuple(big(b))) if n in HEADS else (p, a, b) for n, (p, a, b) in _x.items()}
BONES = human((0, 0.0, 3.9), (0, 0.0, 5.7), (0, 0.0, 7.7), (0, -0.3, 10.0), (2.05, 0.1, 7.1), (3.1, 0.25, 5.85), tuple(WR), tuple(WR + KN), tuple(WR + MID),
              (1.1, 0.0, 3.8), (1.55, -0.1, 2.5), (1.75, 0.15, 1.0), (1.95, -1.4, 0.3), spine=(0, 0.0, 4.8), extra=_x)


def ellipse(a, rx, front, back, z, cy=0.0):
    """a = 0 in front, then to his left."""
    c = math.cos(a)
    return V((rx * math.sin(a), cy - (front if c > 0 else back) * c, z))


def ball(m, c, r, color, w, squash=1.0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r)
    ids = m.verts([V(c) + V((v.co.x, v.co.y * squash, v.co.z)) for v in bm.verts], w)
    for q in bm.faces:
        m.face([ids[v.index] for v in q.verts], color)
    bm.free()


def brick(m, a, b, half, h0, h1, color, w, side=(0, 1, 0), k=0.88):
    """A block with cut ends from a to b; half = half width along `side`, h0 / h1 = half thickness at each end."""
    a, b, u = V(a), V(b), V(side)
    d = (b - a).normalized()
    v = d.cross(u).normalized()
    c = 0.2
    sec = lambda p, q, h: [p + u * half * q * x + v * h * q * y for x, y in ((-1, -1 + c), (-1 + c, -1), (1 - c, -1), (1, -1 + c), (1, 1 - c), (1 - c, 1), (-1 + c, 1), (-1, 1 - c))]
    L = (b - a).length
    e = min(0.12, L * 0.2)
    m.loft([sec(a, k, h0), sec(a + d * e, 1, h0), sec(b - d * e, 1, h1), sec(b, k, h1)], color, w)


def head(m, g):
    H, J = "Head", "Jaw"
    m.limb([(0, 0.15, 7.0), (0, 0.0, 8.2)], [(1.25, 1.1), (1.0, 0.95)], "ash", ["Chest", {"Chest": 0.2, H: 0.8}], up=(0, 1, 0), n=8, rot=math.pi / 8)
    f0 = len(m.f)
    back = lambda i, k, s: "ash" if k >= 3 else "stone"
    hull(m, [(8.46, [(0, -1.24, 0.27), (0.8, -1.22, 0.33), (0.98, -1.12, 0.04), (1.46, -0.36, -0.16), (1.2, 0.8, -0.3), (0, 1.15, -0.3)]), (8.86, [(0, -1.29, 0.0), (0.72, -1.26, 0.03), (1.0, -1.08, 0), (1.42, -0.3, 0), (1.18, 0.82, 0), (0, 1.14, 0)]),
             (9.36, [(0, -1.22), (0.66, -1.18), (0.92, -0.98), (1.2, -0.2), (1.0, 0.76), (0, 1.02)]), (9.82, [(0, -0.98), (0.52, -0.94), (0.76, -0.74), (0.96, -0.1), (0.8, 0.66), (0, 0.84)])], "stone", H, colors=back)
    skin = m.surface(f0)
    # the crater: a pool of lava inside a broken black rim, low in front so one sees the glow
    n = 9
    for k in range(n):
        a = math.tau * (k + 0.5) / n
        r = lambda q: math.sin(12.9 * k + 78.2 * q) * 0.5 + 0.5
        h, w = 10.06 + 0.14 * r(1) - 0.2 * max(0, math.cos(a)) + 0.12 * abs(math.sin(a)), 0.38 + 0.05 * r(2)
        P = lambda out, z, b: ellipse(a + b, 0.8 * out, 0.82 * out, 0.74 * out, z, -0.06)
        m.loft([[P(1.24, 9.56, -w), P(1.24, 9.56, w), P(0.8, 9.6, w), P(0.8, 9.6, -w)], [P(1.21, 9.84, -w * 1.02), P(1.23, 9.82, w * 0.98), P(0.76, 9.86, w), P(0.76, 9.86, -w)], [P(1.08, h - 0.05, -w * 0.62), P(1.1, h, w * 0.4), P(0.86, h - 0.05, w * 0.42), P(0.86, h - 0.1, -w * 0.5)]], "rock", H)
    pool = lambda q, z: [ellipse(math.tau * k / 9, 0.66 * q, 0.66 * q, 0.6 * q, z, -0.06) for k in range(9)]
    g.loft([pool(1, 9.76), pool(0.95, 9.92), pool(0.45, 10.02)], "lava", H)
    # the brow: one heavy slab, low in the middle
    path = [(1.17, 0.3, 9.36, 9.74), (1.32, -0.35, 9.3, 9.78), (1.02, -1.1, 9.26, 9.82), (0.5, -1.38, 9.25, 9.7), (0, -1.48, 9.19, 9.54)]
    secs = []
    for x, y, lo, hi in path + [(-x, y, lo, hi) for x, y, lo, hi in path[-2::-1]]:
        d = V((x * 0.8, y, 0)).normalized()
        p = lambda o, z: V((x, y, z)) + d * o
        secs.append([p(-0.5, lo + 0.04), p(-0.04, lo), p(0.05, lo + 0.1), p(0.02, hi - 0.16), p(-0.2, hi), p(-0.5, hi)])
    m.loft(secs, "brow", H)
    # the eye: a glowing dome in a dark socket, two stone lids that turn round its middle
    E = V(EYE)
    m.decal(skin, [(0.84, 9.14), (0.66, 9.34), (-0.66, 9.34), (-0.84, 9.14), (-0.62, 8.88), (-0.24, 8.8), (0.24, 8.8), (0.62, 8.88)], 0.035, "ink", H)
    flat = lambda u: abs(math.cos(u)) ** 0.55
    dome = lambda u, f, rx, r: E + V((rx * math.sin(u), -r * flat(u) * math.cos(f), r * flat(u) * math.sin(f)))
    U = [math.radians(a) for a in (-80, -58, -38, -18, 0, 18, 38, 58, 80)]
    g.drape([[dome(u, math.radians(f), 0.66, 0.37) for u in U] for f in (-70, -35, 0, 35, 70)], lambda p: (E - p) * 0.4, lambda i, k: "lava", "lava", [H] * 5, closed=False)
    m.loft([[dome(x / 0.66, f, 0.66, 0.4) for x in (-w, w)] + [dome(x / 0.66, f, 0.66, 0.3) for x in (w, -w)] for f, w in ((-0.5, 0.012), (-0.2, 0.04), (0.2, 0.07), (0.75, 0.05))], "slit", "Eye")
    for b, angles, r in (("LidUp", (35, 55, 78, 100, 125), 0.45), ("LidLow", (-30, -38, -46, -54, -62), 0.41)):
        m.drape([[dome(u, math.radians(f), 0.74, r) for u in U] for f in angles], lambda p: (E - p) * 0.12, lambda i, k: "stone", "ink", [b] * 5, closed=False)
    # cracks of lava down the cheeks
    for s in (1, -1):
        for pts, q in (([(0.44, 9.14), (0.62, 8.96), (0.54, 8.8), (0.86, 8.46)], 0.036), ([(0.62, 8.96), (0.84, 8.86), (0.95, 8.66)], 0.026)):
            g.decal(skin, band([(x * s, z) for x, z in pts], q), 0.03, "lava", H, view=(0.62 * s, -1, 0))
    # the mouth: black inside, two rows of dark teeth; the lower one goes with the jaw
    box(m, (0, -0.66, 8.62), (1.62, 0.9, 0.34), "mouth", H, k=1)
    zl, zu = lambda x: 8.26 + 0.13 * (x / 0.78) ** 2, lambda x: 8.73 + 0.05 * (x / 0.78) ** 2
    for row, bone in ((0, J), (1, H)):
        N = 5 - row
        for i in range(N):
            a, b = lerp(-0.76, 0.76, (i + 0.04) / N), lerp(-0.76, 0.76, (i + 0.96) / N)
            mid = lambda x: (zl(x) + zu(x)) / 2
            lo, hi = (zl, mid) if row == 0 else (mid, zu)
            e = 0.012
            y = lambda x, d: -1.21 + 0.1 * abs(x) ** 2 + d
            ringat = lambda d, q: [(lerp((a + b) / 2, x, q), y(x, d), lerp((lo(x) + hi(x)) / 2, z, q)) for x, z in ((a, lo(a) + e), (b, lo(b) + e), (b, hi(b) - e), (a, hi(a) - e))]
            m.loft([ringat(0.3, 1), ringat(0.02, 1), ringat(-0.03, 0.8)], "tooth", bone)
    hull(m, [(7.72, [(0, -0.72), (0.3, -0.68), (0.5, -0.5), (0.6, -0.1), (0.4, 0.3), (0, 0.35)]), (7.98, [(0, -1.18), (0.52, -1.12), (0.86, -0.8), (1.0, -0.2), (0.6, 0.4), (0, 0.45)]), (8.21, [(0, -1.3, 0.03), (0.74, -1.27, 0.12), (1.04, -0.98, 0.18), (1.2, -0.3, 0.1), (0.7, 0.4, 0.06), (0, 0.5, 0.06)])], "stone", J)
    box(m, (0, -0.55, 8.24), (1.5, 1.0, 0.1), "mouth", J, k=1)


def beard(m, g):
    y = lambda z: lerp(-1.36, -1.52, smooth((8.1 - z) / 1.2))
    w = lambda z: "Beard" if z > 7.25 else "BeardB" if z > 6.7 else "BeardC"
    # two lobes under the chin, then the plait: strands that cross from side to side
    for s in (1, -1):
        m.limb([(0.16 * s, -1.2, 8.12), (0.33 * s, -1.42, 7.96), (0.34 * s, -1.56, 7.64), (0.08 * s, -1.54, 7.2)], [(0.2, 0.2), (0.33, 0.3), (0.34, 0.32), (0.16, 0.2)], "basalt", ["Jaw", "Beard", "Beard", "Beard"], up=(0, -1, 0), n=6)
    z, s, q = 7.3, 1, 1.0
    for i in range(4):
        a = 0.36 * q
        m.limb([(a * 0.8 * s, y(z + 0.3) + 0.1, z + 0.32), (a * 0.72 * s, y(z) - 0.07, z + 0.04), (a * 0.3 * s, y(z) - 0.05, z - 0.24), (-a * 0.4 * s, y(z) + 0.06, z - 0.46)], [(0.14 * q, 0.16 * q), (0.31 * q, 0.3 * q), (0.3 * q, 0.28 * q), (0.12 * q, 0.14 * q)], "basalt", w(z), up=(0, -1, 0), n=6)
        z -= 0.265
        s, q = -s, q * 0.92
    e = y(5.4)
    c = lambda r, z, o=0.0: [(r * math.cos(math.tau * (k + o) / 6), e + r * math.sin(math.tau * (k + o) / 6), z) for k in range(6)]
    m.loft([c(0.2, 6.5), c(0.3, 6.32), c(0.22, 6.18)], "basalt", "BeardC")
    g.loft([c(0.22, 6.32), c(0.285, 6.12), [(0, e, 5.5)]], "lava", "BeardC")
    for k in range(6):  # black runs down into the glow
        a = math.tau * (k + 0.5) / 6
        p = lambda r, z, d=0.0: (r * math.cos(a + d), e + r * math.sin(a + d), z)
        m.loft([[p(0.31, 6.24, -0.42), p(0.31, 6.24, 0.42), p(0.2, 6.24, 0.42), p(0.2, 6.24, -0.42)], [p(0.27, 5.96)]], "basalt", "BeardC")


def mantle(m):
    """Three rows of roof tiles round the neck, open in front."""
    P = math.pi
    side = lambda a: math.sin(a) ** 2
    #        tiles  opening  inner edge (rx, front, back)  its height front / side / back   hem (rx, front, back)  its height front / side / back   share of the arm bones
    lie = lambda h, a: lerp(h[0] if math.cos(a) > 0 else h[2], h[1], side(a))
    for n, op, i0, z0, i1, z1, share in ((9, 0.46, (1.25, 1.15, 1.25), (8.12, 8.5, 8.74), (3.2, 1.95, 2.0), (6.95, 8.0, 7.55), 0.55), (10, 0.5, (2.35, 1.5, 1.6), (7.5, 8.0, 7.9), (3.82, 2.15, 2.5), (6.35, 7.22, 6.45), 0.8), (11, 0.68, (3.0, 1.7, 2.05), (6.95, 7.3, 6.9), (4.4, 2.25, 2.8), (5.85, 6.36, 5.35), 1.0)):
        for k in range(n):
            a0, a1 = lerp(op, math.tau - op, k / n), lerp(op, math.tau - op, (k + 1) / n)
            c, h = (a0 + a1) / 2, (a1 - a0) / 2
            up, long = (0.0, 0.09)[k % 2], 1 + 0.05 * math.sin(7.3 * k + n)
            p = lambda a, t: ellipse(a, *(lerp(x, y, t) for x, y in zip(i0, i1)), lerp(lie(z0, a), lie(z1, a), t) + up)
            q = [p(c - h * 0.92, 0), p(c + h * 0.92, 0), p(c + h * 1.02, long), p(c - h * 1.02, long)]
            nr = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
            nr = nr if nr.z < 0 else -nr
            x = math.sin(c)
            arm = share * smooth((abs(x) - 0.25) / 0.5)
            bk = (1 - arm) * share * smooth(-math.cos(c) * 1.4 - 0.2)
            sd = "L" if x > 0 else "R"
            w = {"Chest": 1 - arm - bk + 1e-4, f"Mantle_{sd}": arm * 0.72 + 1e-4, f"UpperArm_{sd}": arm * 0.28 + 1e-4, "MantleB": bk + 1e-4}
            a, b = (q[0] + q[1]) / 2, (q[2] + q[3]) / 2  # a low ridge down the middle catches the light
            o = m.verts([q[0], a - nr * 0.06, q[1], q[2], b - nr * 0.06, q[3]], w)
            i = m.verts([v + nr * 0.24 for v in (q[0], a, q[1], q[2], b, q[3])], w)
            for r in ((0, 1, 4, 5), (1, 2, 3, 4)):
                m.face([o[j] for j in r], "roof")
                m.face([i[j] for j in r[::-1]], "roof")
            for j in range(6):
                m.face((o[j], i[j], i[(j + 1) % 6], o[(j + 1) % 6]), "roof")


def trunk_w(z):
    t = lambda a, b: smooth((z - a) / (b - a))
    c, h = t(5.2, 6.1), 1 - t(4.4, 5.2)
    return {"Chest": c + 1e-4, "Hips": h + 1e-4, "Spine": max(0, 1 - c - h) + 1e-4}


TRUNK = ((7.95, 1.2, 0.95, 1.0), (7.2, 2.1, 1.4, 1.5), (6.3, 2.3, 1.64, 1.6), (5.4, 2.36, 1.76, 1.62), (4.7, 2.3, 1.74, 1.6), (4.0, 2.3, 1.7, 1.6))


def on_trunk(a, z, out=0.0):
    for (z0, *p), (z1, *q) in zip(TRUNK, TRUNK[1:]):
        if z >= z1:
            break
    t = min(1, max(0, (z0 - z) / (z0 - z1)))
    r = [lerp(x, y, t) + out for x, y in zip(p, q)]
    return ellipse(a, *r, z)


def trunk(m):
    N = 14
    loops(m, [[ellipse(math.tau * (k + 0.5 * (i % 2)) / N, rx, f, b, z) for k in range(N)] for i, (z, rx, f, b) in enumerate(TRUNK)], "sand", [trunk_w(z) for z, *_ in TRUNK])
    # the wrap: broad folds of cloth laid across the chest, each one over the last
    def fold(a0, z0, a1, z1, w0, w1, out, n=7):
        """A band from angle/height 0 to 1; w = its width downwards."""
        rows = [[], []]
        for k in range(n + 1):
            t = k / n
            a, z, w = lerp(a0, a1, t), lerp(z0, z1, t), lerp(w0, w1, t)
            rows[0].append(on_trunk(a, min(7.6, z + w / 2), out))
            rows[1].append(on_trunk(a, max(4.5, z - w / 2), out + 0.05))
        m.drape(rows, lambda p: V((-p.x, -p.y, 0)).normalized() * 0.2, lambda i, k: "sand", "sand", [[trunk_w(p.z) for p in r] for r in rows], closed=False)
    fold(1.75, 7.5, -1.3, 4.9, 1.0, 0.9, 0.02)
    fold(1.7, 6.5, -0.7, 4.75, 0.9, 0.6, 0.08)
    fold(-1.75, 7.55, 1.5, 5.2, 1.0, 1.0, 0.14)
    fold(-1.75, 6.55, 1.2, 4.75, 0.85, 0.6, 0.2)
    fold(math.tau - 1.55, 6.1, 1.7, 5.0, 0.95, 0.8, 0.05, 10)


def skirt_w(a, z):
    k = 0.8 * smooth((4.3 - z) / 2.0) * (0.55 + 0.45 * abs(math.sin(a)))
    return {"Hips": 1 - k, "Thigh_L" if math.sin(a) >= 0 else "Thigh_R": k + 1e-4}


def skirt(m):
    def sheet_(a0, a1, hem0, hem1, out, n, top=4.45):
        """Cloth between two edges (angle at the belt, angle at the hem); hem0 / hem1 = its height at each end."""
        rows, ws = [], []
        for t in (0, 0.4, 1):
            r, w = [], []
            for k in range(n + 1):
                u = k / n
                a = lerp(lerp(a0[0], a0[1], t), lerp(a1[0], a1[1], t), u)
                z = lerp(top, lerp(hem0, hem1, u), t)
                e = out + 0.05 * (k % 2) * t
                r.append(ellipse(a, lerp(2.26, 2.72, t) + e, lerp(1.66, 2.02, t) + e, lerp(1.58, 2.05, t) + e, z))
                w.append(skirt_w(a, z))
            rows.append(r)
            ws.append(w)
        m.drape(rows, lambda p: V((-p.x, -p.y, 0)).normalized() * 0.15, lambda i, k: "sand", "sand", ws, closed=False)
    P = math.pi
    sheet_((0.35, 0.05), (P + 0.3, P + 0.05), 1.86, 1.86, 0.0, 9)
    sheet_((P - 0.3, P + 0.15), (math.tau - 0.3, math.tau - 0.1), 1.8, 1.8, 0.03, 9)
    sheet_((-0.95, -1.2), (1.05, -0.32), 1.92, 1.5, 0.17, 7)  # the front flap, its edge cuts across to the other side
    sheet_((0.2, 0.3), (1.25, 1.35), 1.62, 1.9, 0.1, 5)
    sheet_((P - 1.1, P - 1.25), (P + 0.5, P - 0.2), 1.9, 1.56, 0.16, 6)
    sheet_((P + 0.2, P + 0.0), (P + 1.1, P + 1.2), 1.62, 1.86, 0.08, 5)


def belt(m):
    H = "Hips"
    at = lambda a, o, z: ellipse(a, 2.42 + o, 1.86 + o, 1.72 + o, z)
    core = [[at(math.tau * k / 18, o, z) for k in range(18)] for o, z in ((-0.2, 4.2), (0.02, 4.24), (0.1, 4.48), (0.02, 4.72), (-0.2, 4.78))]
    m.loft(core, "rope", H)
    N = 22
    for k in range(N):  # the strands of the rope
        a = math.tau * (k + 0.5) / N
        o = lambda d: tuple(at(a + d, 0, 0) - at(a + d, -1, 0))
        m.limb([at(a - 0.2, 0.0, 4.13), at(a - 0.09, 0.17, 4.28), at(a + 0.09, 0.17, 4.68), at(a + 0.2, 0.0, 4.83)], [(0.16, 0.09), (0.25, 0.17), (0.25, 0.17), (0.16, 0.09)], "rope", H, up=[o(-0.2), o(-0.09), o(0.09), o(0.2)], n=6)
    ball(m, (0, -2.22, 4.42), 0.64, "glass", H, squash=0.8)
    for s, nm in ((1, "L"), (-1, "R")):
        ball(m, (1.2 * s, -1.98, 4.46), 0.44, "glass", H, squash=0.8)
        for x, y, L, r in ((2.12, -1.12, 1.5, 0.24), (2.5, -0.66, 1.35, 0.22)):
            P = lambda *q: [mx(p, s) for p in q]
            m.limb(P((x, y, 4.42), (x + 0.04, y - 0.06, 4.12), (x + 0.05, y - 0.08, 3.95), (x + 0.12, y - 0.12, 4.3 - L), (x + 0.12, y - 0.12, 4.22 - L)), [(r * 0.8, r * 0.8), (r, r), (r * 0.72, r * 0.72), (r * 1.35, r * 1.2), (r * 1.1, r)], "rope", [H, f"Tassel_{nm}"] + [f"Tassel_{nm}"] * 3, up=(0, -1, 0), n=6)


def hand_(m, s, nm):
    """The fist: a palm block, four fingers of two blocks each and a thumb, every block on its own bone so the hand can open."""
    HA, FA, FI, FB, TH = (f"{b}_{nm}" for b in ("Hand", "Forearm", "Fingers", "FingersB", "Thumb"))
    P = lambda p: mx(WR + V(p), s)
    def r(z, a, b, x=0.0, c=0.34):
        return [P((x + i * a, j * b, z)) for i, j in ((-1, -1 + c), (-1 + c, -1), (1 - c, -1), (1, -1 + c), (1, 1 - c), (1 - c, 1), (-1 + c, 1), (-1, 1 - c))]
    m.loft([r(0.16, 0.62, 0.68), r(-0.3, 0.88, 1.02, 0.08), r(-1.05, 0.92, 1.14, 0.1), r(-1.46, 0.7, 1.08, 0.14)], "stone", [{FA: 0.4, HA: 0.6}, HA, HA, HA])
    side = (0, 1, 0)
    for i in range(4):
        y, q = -0.81 + 0.54 * i, (1.0, 1.06, 1.0, 0.88)[i]
        a, b, t = (V((p.x * (q if p.x < 0 else 1), y, p.z * (0.5 + 0.5 * q))) for p in (KN, MID, TIP))
        brick(m, P(a + V((0.12, 0, 0.06))), P(b + V((-0.16, 0, -0.03))), 0.262, 0.36, 0.33, "stone", FI, side)
        brick(m, P(b + V((-0.1, 0, -0.14))), P(t), 0.25, 0.27, 0.22, "stone", FB, side)
    th = [V((-0.05, -0.98, -0.3)), V((-0.5, -1.24, -0.85)), V((-0.3, -1.34, -1.42))]
    brick(m, P(th[0]), P(th[1] + (th[1] - th[0]) * 0.12), 0.3, 0.3, 0.3, "stone", TH, mx((0.5, 0, -0.4), s).normalized())
    brick(m, P(th[1]), P(th[2]), 0.28, 0.27, 0.22, "stone", TH, mx((1, 0, 0.3), s).normalized())


def limbs(m, g):
    C, H = "Chest", "Hips"
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        f0 = len(m.f)
        flesh(m, P((1.6, 0.1, 6.95), (2.25, 0.14, 6.55), (2.8, 0.22, 6.1), (3.14, 0.2, 5.75), (3.42, 0.06, 5.3), (3.64, -0.06, 4.86), (3.72, -0.12, 4.6)), [(0.6, 0.7), (0.78, 0.9), (0.92, 1.02), (0.98, 1.06), (1.08, 1.16), (0.84, 0.9), (0.66, 0.72)], "stone", [C, {C: 0.35, UA: 0.65}, UA, {UA: 0.5, FA: 0.5}, FA, FA, {FA: 0.6, HA: 0.4}], n=8)
        arm_ = m.surface(f0)
        for pts in ([(0.55, 6.1), (0.36, 5.76), (0.6, 5.42), (0.42, 5.04)], [(0.36, 5.76), (-0.2, 5.6), (-0.42, 5.2)], [(0.6, 5.42), (0.84, 5.14)]):
            g.decal(arm_, band([(x * s, z) for x, z in pts], 0.05), 0.035, "lava", FA, view=(0.75 * s, -1, 0.1), at=(3.05 * s, 0, 0), sink=0.06)
        hand_(m, s, nm)
        flesh(m, P((1.0, 0.0, 4.1), (1.3, -0.02, 3.4), (1.55, -0.08, 2.5), (1.68, 0.06, 1.7), (1.74, 0.14, 0.95)), [(0.85, 0.9), (0.88, 0.92), (0.82, 0.84), (0.84, 0.88), (0.9, 0.94)], "ash", [H, {H: 0.4, TH: 0.6}, {TH: 0.5, SH: 0.5}, SH, {SH: 0.5, FO: 0.5}], n=8)
        rg = lambda z, r: [mx((1.72 + r * math.cos(math.tau * (k + 0.5) / 10), 0.1 - r * math.sin(math.tau * (k + 0.5) / 10), z + 0.03 * math.cos(math.tau * k / 10)), s) for k in range(10)]
        m.loft([rg(0.98, 0.86), rg(1.0, 1.08), rg(1.1, 1.14), rg(1.44, 1.14), rg(1.54, 1.08), rg(1.56, 0.84)], "iron", SH)
        foot(m, s, nm, [(1.15, 1.76, 0.62, 0.7, 0.86), (0.6, 1.78, 0.86, 1.08, 0.86), (-0.3, 1.86, 1.0, 1.06, 0.84), (-1.0, 1.94, 1.1, 0.8, 0.88), (-1.25, 1.95, 1.06, 0.66, 0.9)], "stone")
        for i in range(5):
            x, L, w = 1.95 - 0.88 + 0.44 * i, (0.72, 0.8, 0.76, 0.66, 0.5)[i], (0.25, 0.215, 0.21, 0.205, 0.2)[i]
            t = lambda y, h, k: P((x - w * k, y, 0), (x + w * k, y, 0), (x + w * k, y, h * 0.72), (x + w * k * 0.62, y, h), (x - w * k * 0.62, y, h), (x - w * k, y, h * 0.72))
            m.loft([t(-0.95, 0.74, 1), t(-1.1 - L * 0.6, 0.62, 1), t(-1.1 - L, 0.44, 0.9)], "stone", FO)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    beard(m, g)
    mantle(m)
    trunk(m)
    skirt(m)
    belt(m)
    limbs(m, g)
    for d in (m, g):
        for i, w in enumerate(d.w):
            if set(w) <= HEADS:
                d.v[i] = big(d.v[i])
    return finish_build(m, g)
