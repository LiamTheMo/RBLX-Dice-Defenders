"""Bosses RB11 Ashtara and RB15 (she, taken by the black water), in match studs (boss 12 tall, die 4): her golden star, silk rings, silk spiral, silk wings, the gate of roses.
Names that end in T are the same shapes in tar and silver: the drowned boss draws all of them with palette_drowned.png (gold turns silver, teal turns jade). Mockups: _overhaul_v3/uruk/RB11_Ishtar.png,
RB15_IshtarDrowned.png."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import cloth, silk

rad = math.radians
SILK, TAR = (("hot", "teal", None), ("teal", "hot", None)), (("tar", "tar", "teal"),) * 2


def point(m, a, L, w, y=0.0, d=1.0, row="gold", u=0.55):  # one ray of a star: a long pyramid from the middle, ridge to the viewer
    c, s = math.cos(a), math.sin(a)
    side, tip = V((-s, 0, c)) * w / 2, V((L * c, y, L * s))
    r = w * 1.05
    A, B = V((r * c, y, r * s)) + side, V((r * c, y, r * s)) - side
    F, K, O = V((0.9 * r * c, y - d, 0.9 * r * s)), V((0.9 * r * c, y + d * 0.7, 0.9 * r * s)), V((0, y, 0))
    f0, k0 = V((0, y - d, 0)), V((0, y + d * 0.7, 0))
    for P, Q, n in ((A, F, 1), (F, B, -1)):
        o = side * n + V((0, -1, 0)) * w * 0.6
        m.lit([P, Q, tip], row, o, u)
    m.lit([O, A, F, f0], row, side + V((0, -1, 0)) * w, u)
    m.lit([O, B, F, f0], row, -side + V((0, -1, 0)) * w, u)
    for P, n in ((A, 1), (B, -1)):
        m.lit([P, K, tip], row, side * n + V((0, 1, 0)) * w * 0.6, u - 0.15)
        m.lit([O, P, K, k0], row, side * n + V((0, 1, 0)) * w, u - 0.15)


def drip(m, p, h, r=0.16, row="teal"):  # a thread that runs down and ends in a drop
    p = V(p)
    m.tube([p, p - V((0, 0, h))], [r * 0.7, r * 0.45], lambda t, q: m.g(row, 0.35 + 0.35 * t), 4)
    m.lathe([(0, 0.3, row), (r * 1.7, -0.25, row), (0, -r * 2.6, row)], 5, tuple(p - V((0, 0, h))), u=0.65)


def star(L, k, w, tar=False, gem=True):
    """Eight rays that face the viewer, middle at the origin: long ones up, down and to the sides."""
    def draw(m):
        base = m.m.copy()
        for i in range(8):
            a = rad(90 + 45 * i)
            point(m, a, L * (1.18 if i == 0 else 1.0 if i % 2 == 0 else k), w * (1 if i % 2 == 0 else 0.86), 0 if i % 2 == 0 else 0.12 * w, w * 0.42)
        if gem:
            q = 0.2 * L
            m.at(base @ ROT(90, "X"))
            m.lathe([(0, w * 0.85, "teal"), (q * 0.55, w * 0.7, "teal"), (q, w * 0.36, "teal"), (q, 0, "teal"), (0, 0, "teal")], 4, u=0.55)
            m.at(base)
        if tar:
            for i, (x, z, h) in enumerate(((-0.86, 0.0, 0.42), (-0.62, 0.0, 0.2), (-0.5, -0.42, 0.34), (0.0, -0.86, 0.4), (0.5, -0.42, 0.26), (0.64, 0.0, 0.46), (0.9, 0.0, 0.24))):
                drip(m, (x * L, -0.1 * w, z * L), h * L, 0.035 * L)
    return draw


def burst(m):  # a great star lies on the floor: eight long rays, eight short, light in its middle
    m.at(ROT(-90, "X") @ MOVE(0, 0, 0))
    for i in range(16):
        point(m, rad(22.5 * i), 15 if i % 4 == 0 else 11.5 if i % 2 == 0 else 6.8, 2.6 if i % 2 == 0 else 2.0, -0.35, 0.55, "gold", 0.5)
    m.at(Matrix())
    m.lathe([(0, 1.3, "sun"), (1.5, 1.1, "sun"), (2.6, 0.5, "sun"), (2.6, 0, "sun"), (0, 0, "sun")], 8, u=0.75)


def run(m, path, widths, normals, look, tar, drips=()):
    front, back, hem = look
    silk(m, path, widths, normals, 0.5 if tar else 0.14, front, back, hem, 0.16)
    for i, h in drips if tar else ():
        drip(m, path[i], widths[i] * 0.4 + h, 0.16)


def rings(tar=False):  # two loose rings of silk round her feet
    def draw(m):
        for (a0, a1, r0, r1, z0, z1, w), look in zip(((20, 305, 8.9, 7.9, 1.2, 5.4, 2.5), (205, 455, 6.9, 9.3, 0.9, 4.2, 2.1)), TAR if tar else SILK):
            n, P, W, N = 26, [], [], []
            for i in range(n):
                t = i / (n - 1)
                q = rad(a0 + (a1 - a0) * t)
                out = V((math.cos(q), math.sin(q), 0))
                P.append(out * (r0 + (r1 - r0) * t) + V((0, 0, z0 + (z1 - z0) * (0.5 - 0.5 * math.cos(math.pi * t)) + 0.5 * math.sin(math.tau * t))))
                N.append(out + V((0, 0, 0.45 + 0.35 * math.sin(math.tau * t))))
                W.append(w * math.sin(math.pi * (0.03 + 0.94 * t)) ** 0.6)
            run(m, P, W, N, look, tar, ((5, 0.9), (11, 1.3), (17, 0.7), (21, 1.2)))
    return draw


def helix(tar=False):  # two sashes wind up round her, wide below and above, narrow at her waist
    def draw(m):
        for k, look in enumerate(TAR if tar else SILK):
            n, P, W, N = 34, [], [], []
            for i in range(n):
                t = i / (n - 1)
                q = rad(180 * k + 40 + 500 * t)
                out = V((math.cos(q), math.sin(q), 0))
                P.append(out * (5.0 + 2.6 * abs(2 * t - 1) ** 1.4) + V((0, 0, 0.8 + 15.5 * t)))
                N.append(out + V((0, 0, 0.25)))
                W.append(2.3 * math.sin(math.pi * (0.04 + 0.92 * t)) ** 0.55)
            run(m, P, W, N, look, tar, ((6, 0.8), (13, 1.4), (20, 0.9), (27, 1.3)))
    return draw


def wing(m, x, tar=False):  # x = -1: to the viewer's left. The root is at the origin, behind her shoulder
    if tar:  # a cloak of black water: an arched rim, long drips from its hem
        rows, n, c = [], 9, 7
        for i in range(n):
            t = i / (n - 1)
            top = V((x * (0.4 + 10.5 * t), 0.5 * math.sin(3 * t), 3.6 * math.sin(math.pi * (0.12 + 0.72 * t)) - 1.4))
            deep = (1.4 + 4.6 * math.sin(math.pi * (0.1 + 0.75 * t))) * (0.82 + 0.3 * abs(math.sin(i * 1.4)))
            rows.append([top + V((-x * 0.12 * deep * s * s, 0.55 * math.sin(math.pi * s) + 0.5 * s, -deep * s)) for s in (q / (c - 1) for q in range(c))])
        cloth(m, rows, 0.45, "tar", "tar", "teal", 0.4, 0.45)
        for i in range(1, n):
            drip(m, rows[i][-1], 0.9 + 1.2 * abs(math.sin(i * 2.3)), 0.17)
        return
    look = SILK[0] if x < 0 else SILK[1]
    for L, w, lift, y in ((11.0, 3.6, 3.4, 0.0), (7.6, 2.8, 0.2, 0.5)):  # two sashes that fly out, their ends cut like a swallow's tail
        rows, n = [], 11
        for i in range(n):
            t = i / (n - 1)
            mid = V((x * (0.4 + L * t), y + 0.7 * math.sin(4.5 * t), lift * math.sin(math.pi * 0.62 * t) - 1.5 * t * t))
            ww = w * (0.35 + 0.65 * math.sin(math.pi * min(0.5, t * 0.9 + 0.08)))
            row = []
            for j in range(5):
                u = j / 4 - 0.5
                row.append(mid + V((x * (2.6 * abs(u) * 2 * t ** 6), 0.35 * math.cos(math.pi * u) * math.sin(5 * t), ww * u)))
            rows.append(row)
        cloth(m, rows, 0.14, *(look[:2] if x > 0 else look[1::-1]), None, 0.4, 0.4)


def sash(tar=False):  # one long sash along X, 12 long: it dips in the middle and curls up at both ends, where a die lies in it
    def draw(m):
        n, P, W, N = 17, [], [], []
        for i in range(n):
            t = i / (n - 1)
            c = 2 * t - 1
            P.append(V((6 * c, 1.0 * math.sin(math.pi * c), 0.4 + 2.6 * abs(c) ** 5 + 0.5 * math.sin(2 * math.pi * t))))
            N.append(V((-c * abs(c) ** 3 * 1.4, -0.75, 1)))
            W.append(2.1 * math.sin(math.pi * (0.05 + 0.9 * t)) ** 0.6)
        run(m, P, W, N, (TAR if tar else SILK)[0], tar, ((3, 0.6), (13, 0.6)))
    return draw


def rose(m, p, r, d=(0, -1, 0.3)):
    p, d = V(p), V(d).normalized()
    s = d.cross(V((0, 0, 1))).normalized()
    t = s.cross(d)
    for ring, (n, q, w, back) in enumerate(((5, 0.95, 0.95, 0.0), (4, 0.55, 0.75, 0.35))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring) / n
            o = s * math.cos(a) + t * math.sin(a)
            m.gem(tuple(p + o * r * q * 0.62 + d * r * back), r * w * 0.62, r * 0.55, "cerise" if ring == 0 else "hot", 6, i * 20, u=0.42 + 0.1 * ring)
    m.orb(tuple(p + d * r * 0.75), r * 0.34, "hot", 0, u=0.6)


def pillar(tar=False):  # the right post of the gate, its foot at the origin
    def draw(m):
        base = m.m.copy()
        if tar:  # broken silver, black water runs down over it
            for z, w, h, yaw in ((1.6, 3.2, 3.2, 0), (4.5, 2.9, 2.6, 5), (7.1, 2.7, 2.6, -4)):
                m.at(base @ MOVE(0, 0, z) @ ROT(yaw, "Z"))
                m.box((0, 0, 0), (w, w, h), "gold", 0.42, chamfer=0.08)
            m.at(base)
            m.spike((0.3, 0, 8.2), (0.15, 0, 1), 0.9, 3.4, (0, 0, 0), ("gold", "gold"), 4, 0.35)
            m.spike((2.3, -0.6, 0), (0.35, -0.1, 1), 0.8, 3.0, (0, 0, 0), ("gold", "gold"), 4, 0.3)
            for i in range(7):  # streams
                a = rad(150 + 36 * i)
                c, s = math.cos(a), math.sin(a)
                top = 7.9 - 1.3 * abs(math.sin(i * 1.9))
                m.tube([(1.35 * c, 1.35 * s, top), (1.8 * c, 1.8 * s, top - 0.8), (1.95 * c, 1.95 * s, 2.0), (2.7 * c, 2.7 * s, 0.1)], [0.35, 0.62, 0.7, 0.85], lambda t, q: m.g("tar", 0.35 + 0.16 * (q % 3)), 5)
                if i % 2 == 0:
                    m.tube([(1.95 * c, 1.95 * s - 0.62, top - 1.0), (2.15 * c, 2.15 * s - 0.68, 2.0), (2.9 * c, 2.9 * s - 0.6, 0.2)], [0.07, 0.13, 0.2], lambda t, q: m.g("teal", 0.5), 4)
            return
        m.box((0, 0, 0.6), (3.3, 3.3, 1.2), "sand", 0.42, chamfer=0.08)
        m.box((0, 0, 5.0), (2.5, 2.5, 7.8), "bone", 0.5, chamfer=0.07)
        m.box((0, 0, 9.1), (3.2, 3.2, 0.7), "gold", 0.5, chamfer=0.15)
        m.gem((0, 0, 10.9), 1.0, 1.7, "gold", 4, 45, u=0.6)
        vine = [(1.4, -1.5, 0.3), (0.2, -1.65, 2.2), (1.2, -1.6, 4.2), (-0.4, -1.6, 6.0), (0.9, -1.6, 7.6), (-0.2, -1.6, 8.8)]
        m.tube(vine, [0.3, 0.26, 0.24, 0.22, 0.2, 0.14], lambda t, q: m.g("cedar", 0.3 + 0.12 * (q % 2)), 5)
        for i, (x, z, r) in enumerate(((2.0, 0.9, 1.15), (0.3, 2.6, 1.0), (1.5, 4.5, 1.1), (-0.5, 6.2, 0.95), (1.2, 7.7, 1.05), (3.0, 0.5, 0.8))):
            rose(m, (x, -1.95, z), r)
            for s in (-1, 1):
                m.leaf((x + s * 0.5, -1.75, z - 0.3), (x + s * (1.9 + 0.2 * (i % 2)), -1.9, z - 0.9 + 0.5 * (i % 3)), (0, -1, 0.2), 0.85, rows=("jade", "cedar"))
    return draw


def door(m):  # the right leaf: hinge at the origin, 5 wide to -X, its top rises to the hinge
    top = lambda x: 9.6 - 2.6 * (x / 5.0) ** 2
    xs = [0, 1.25, 2.5, 3.75, 5.0]
    m.box((-0.3, 0, top(0) / 2), (0.6, 0.6, top(0)), "gold", 0.5, chamfer=0.15)
    m.box((-4.7, 0, top(5) / 2), (0.6, 0.6, top(5)), "gold", 0.5, chamfer=0.15)
    m.box((-2.5, 0, 0.4), (4.9, 0.55, 0.7), "gold", 0.42, chamfer=0.12)
    m.tube([(-x, 0, top(x)) for x in xs], [0.38] * 5, lambda t, q: m.g("gold", 0.45 + 0.13 * (q % 3)), 6)
    for x in xs[1:4]:
        m.box((-x, 0, top(x) / 2), (0.28, 0.28, top(x)), "copper", 0.45, chamfer=0.2)
    base = m.m.copy()
    m.at(base @ MOVE(-2.5, -0.25, 4.6))
    star(2.15, 0.66, 0.85, gem=False)(m)
    m.at(base)


def pool(m):  # black water round her feet: a flat dark pool with a spiral of light
    n = 30
    rim = [V(((12 + 1.5 * math.sin(i * 1.35) + 0.9 * math.sin(i * 0.63 + 1)) * math.cos(math.tau * i / n), (10.6 + 1.3 * math.sin(i * 1.35)) * math.sin(math.tau * i / n), 0)) for i in range(n)]
    for i in range(n):
        a, b = rim[i], rim[(i + 1) % n]
        A, B = a * 0.95 + V((0, 0, 0.35)), b * 0.95 + V((0, 0, 0.35))
        C, D = a * 0.6 + V((0, 0, 0.22)), b * 0.6 + V((0, 0, 0.22))
        m.lit([a, b, B, A], "teal" if i % 5 < 2 else "tar", a + V((0, 0, 6)), 0.45)
        m.lit([A, B, D, C], "tar", (0, 0, 1), 0.3 + 0.14 * (i % 3 == 0))
        m.lit([C, D, V((0, 0, 0.18))], "tar", (0, 0, 1), 0.16)
    flat = ((1, 0, 0), (0, 1, 0))
    for r, a0, a1, w in ((9.4, 200, 330, 0.75), (8.6, 20, 120, 0.6), (6.8, 100, 260, 0.75), (6.4, 290, 400, 0.6), (4.4, 10, 160, 0.6), (4.0, 200, 330, 0.5)):
        m.arc(r, a0, a1, w, ("teal", "teal"), 0.14, 12, flat, (0, 0, 0.42), -1.2, 0.5, 0.45, 0.75)


mirrored = lambda f: lambda m: (m.at(MIRROR), f(m))
PROPS = {"MorStar": star(11, 0.72, 4.2, gem=False), "MorStarT": star(11, 0.72, 4.2, True, gem=False), "MorLight": star(3.0, 0.74, 1.0), "MorLightT": star(3.0, 0.74, 1.0, True), "MorBurst": burst,
         "MorRings": rings(), "MorRingsT": rings(True), "MorHelix": helix(), "MorHelixT": helix(True), "MorSash": sash(), "MorSashT": sash(True),
         "MorWingL": lambda m: wing(m, -1), "MorWingR": lambda m: wing(m, 1), "MorWingLT": lambda m: wing(m, -1, True), "MorWingRT": lambda m: wing(m, 1, True),
         "MorPostL": mirrored(pillar()), "MorPostR": pillar(), "MorPostLT": mirrored(pillar(True)), "MorPostRT": pillar(True), "MorDoorL": mirrored(door), "MorDoorR": door, "MorPool": pool}
