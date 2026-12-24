"""Boss W4B1 Abyssal Tide, in match studs (boss 12 tall, die 4): curling waves with blocky foam, the shoal and its portal, the pearl clam, his island with the squid idol, whirlpool, crystal crown."""
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def foam(m, p, r, seed=0):
    """A block of foam."""
    m.at(m.m @ MOVE(*p) @ ROT(37 * seed, "Z") @ ROT(23 * seed, "X"))
    m.box((0, 0, 0), (1.7 * r, 1.4 * r, 1.25 * r), "white", 0.62, 0.3, chamfer=0.28)


def put(m, base, items):
    """items = [(point, size)] as foam in the frame `base`."""
    for i, (p, r) in enumerate(items):
        m.at(base)
        foam(m, p, r, i + 1)
    m.at(base)


def wave(m):  # one breaker running to -Y (floor at the origin, 9 wide, 9 tall)
    outer = [(6.2, 0), (4.6, 1.3), (3.3, 3.4), (2.0, 5.8), (0.2, 7.8), (-2.0, 8.5), (-3.9, 7.6), (-4.9, 6.0)]
    inner = [(-1.6, 0), (-0.7, 1.4), (-0.2, 3.0), (0.1, 4.7), (-0.6, 6.0), (-2.0, 6.7), (-3.4, 6.5), (-4.9, 6.0)]
    xs = (-4.6, -2.8, -1.0, 1.0, 2.8, 4.6)
    k = (0.62, 0.86, 1.0, 0.96, 0.9, 0.68)
    pt = lambda i, q, j: V((xs[i], q[j][0] * (0.8 + 0.2 * k[i]) + 0.5 * math.sin(i * 2.1), q[j][1] * k[i]))
    n = len(outer)
    for i in range(len(xs) - 1):
        for j in range(n - 1):
            m.lit([pt(i, outer, j), pt(i + 1, outer, j), pt(i + 1, outer, j + 1), pt(i, outer, j + 1)], "sea" if (i + j) % 3 else "teal", (0, 0.6, 0.8), 0.45 + 0.03 * j)
            m.lit([pt(i, inner, j), pt(i + 1, inner, j), pt(i + 1, inner, j + 1), pt(i, inner, j + 1)], "sea", (0, -0.8, -0.4), 0.3)
        m.lit([pt(i, outer, 0), pt(i + 1, outer, 0), pt(i + 1, inner, 0), pt(i, inner, 0)], "sea", (0, 0, -1), 0.3)
    for i, s in ((0, -1), (len(xs) - 1, 1)):
        for j in range(n - 1):
            m.lit([pt(i, outer, j), pt(i, outer, j + 1), pt(i, inner, j + 1), pt(i, inner, j)], "sea", (s, 0, 0), 0.42)
    put(m, Matrix(), [((x, -3.9 - 0.7 * math.sin(i * 1.7), 7.2 * kk + 0.3 * math.cos(i * 3)), 1.15 - 0.13 * (i % 3)) for i, (x, kk) in enumerate(((-3.8, 0.8), (-2.4, 0.95), (-0.9, 1.02), (0.7, 1.02), (2.2, 0.97), (3.7, 0.82)))]
        + [((-2.9, -1.9, 7.9), 0.8), ((0.2, -1.7, 8.7), 0.85), ((2.8, -2.0, 8.0), 0.75), ((-4.6, 1.0, 0.5), 0.95), ((4.6, 0.4, 0.5), 0.95), ((-4.4, -1.6, 0.4), 0.7), ((4.5, -2.0, 0.4), 0.7), ((-1.5, -2.4, 0.4), 0.75), ((1.6, -2.7, 0.4), 0.8)])


def portal(m):  # a ring of standing water, its mouth to -Y (centre at the origin, 11 across)
    m.at(ROT(90, "X"))
    m.lathe([(0, -0.6, "navy"), (3.6, -0.35, "sea"), (4.0, 0.9, "teal"), (4.9, 1.2, "sea"), (5.5, 0.2, "sea"), (5.0, -1.2, "sea"), (0, -1.5, "navy")][::1], 16, u=0.46)
    m.at(Matrix())
    for i in range(3):
        m.arc(1.2, 120 * i, 120 * i + 170, 0.8, ("sea", "teal"), 0.4, 8, ((1, 0, 0), (0, 0, 1)), (0, 0.45, 0), grow=2.1, peak=0.6, lo=0.4, hi=0.8)
    put(m, Matrix(), [((5.0 * math.cos(a), -0.9 + 0.3 * math.sin(3 * a), 5.0 * math.sin(a)), 0.65 + 0.22 * (i % 3)) for i, a in enumerate(math.tau * j / 11 for j in range(11))])


def shark(m):  # one of the shoal, 6 long, swimming to -Y (centre at the origin)
    body = [(-3.0, 0.02, 0.1), (-2.5, 0.55, 0.05), (-1.2, 0.95, 0.0), (0.4, 0.85, 0.0), (1.9, 0.42, 0.05), (2.8, 0.2, 0.1)]
    ring = lambda y, r, z: [V((r * 0.72 * math.cos(math.radians(a)), y, z + r * math.sin(math.radians(a)) * (1.05 if math.sin(math.radians(a)) > 0 else 0.8))) for a in (30, 90, 150, 210, 270, 330)]
    for (y0, r0, z0), (y1, r1, z1) in zip(body, body[1:]):
        a, b = ring(y0, r0, z0), ring(y1, r1, z1)
        for i in range(6):
            j = (i + 1) % 6
            mid = (a[i] + a[j]) / 2 - V((0, y0, z0))
            m.lit([a[i], a[j], b[j], b[i]], "ice" if i in (3, 4) else "blue", mid, 0.42)
    for (y, r, z), s in ((body[0], -1), (body[-1], 1)):
        m.lit(ring(y, r, z), "blue", (0, s, 0), 0.4)
    m.slab([(0, -0.7, 0.75), (0, 0.7, 0.7), (0, 1.0, 2.0)], 0.22, "blue", None, 0.5)
    m.slab([(0, 2.4, 0.1), (0, 3.9, 1.9), (0, 3.2, 0.1), (0, 3.7, -1.2)], 0.22, "blue", None, 0.46)
    for s in (-1, 1):
        m.slab([(0.5 * s, -0.7, -0.2), (0.55 * s, 0.4, -0.2), (2.1 * s, 0.9, -0.8)], 0.2, "blue", None, 0.44)
        m.box((0.42 * s, -2.1, 0.38), (0.2, 0.42, 0.24), "white", 0.8, chamfer=0)
        m.box((0.46 * s, -2.05, 0.36), (0.2, 0.2, 0.2), "void", 0.1, chamfer=0)
        for i in range(3):
            m.spike((0.36 * s, -2.45 + 0.42 * i, -0.18), (0.1 * s, 0, -1), 0.17, 0.5, (0, 0, 0), ("white", "white"), 4, 0.8)


def shell(m, R, H, flip=1):
    """Ribbed half of a clam: hinge at y = 0 on the back, opening to -Y; H up for the top, down with flip = -1."""
    n, rad = 12, (0, 0.34, 0.68, 0.92, 1.0)
    ht = (0.34, 0.86, 1.0, 0.62, 0.12)

    def q(i, j, inner=0):
        a = math.radians(-172 + 164 * i / n)
        rib = 1.05 if i % 2 else 0.93
        t = rad[j]
        r = R * t * (rib if j > 1 else 1) * (1 - 0.06 * inner)
        return V((1.08 * r * math.cos(a), r * math.sin(a) * 1.75 + 0.25, flip * (H * ht[j] * (1.06 if i % 2 and j < 4 else 0.95) - 0.5 * inner * (1 if j < 4 else 0.15))))

    c = V((0, -R * 0.8, 0))
    for i in range(n):
        for j in range(len(rad) - 1):
            a = [q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)]
            b = [q(i, j, 1), q(i + 1, j, 1), q(i + 1, j + 1, 1), q(i, j + 1, 1)]
            if j == 0:
                a, b = a[1:], b[1:]
            mid = sum(a, V()) / len(a)
            m.lit(a, "coral", (mid - c) + V((0, 0, flip * 3)), 0.42 + 0.12 * (i % 2))
            m.lit(b, "paper", V((0, 0, -flip)), 0.5)
        m.lit([q(i, 4), q(i + 1, 4), q(i + 1, 4, 1), q(i, 4, 1)], "coral", q(i, 4) - c, 0.7, 0.2)
    for i in (0, n):
        for j in range(len(rad) - 1):
            a = [q(i, j), q(i, j + 1), q(i, j + 1, 1), q(i, j, 1)]
            m.lit(a if j else a[1:], "coral", (0, 1, 0), 0.4)
    m.box((0, 0.1, 0.12 * flip), (R * 0.9, 0.7, 0.6), "coral", 0.35, chamfer=0.2)


def lid(m):  # top half of the clam (hinge at the origin, 8 wide, 4.4 tall)
    shell(m, 3.9, 4.0)


def dish(m):  # lower half (hinge at the origin; it lies on the floor when lifted 1.5)
    shell(m, 3.9, 1.5, -1)


def pearl(m):  # 2.4 across
    m.orb((0, 0, 0), 1.2, "paper", 1, u=0.68, k=0.3)


def branch(m, path, r0, r1, row="coral", n=5, u=0.32):
    k = len(path)
    m.tube(path, [r0 + (r1 - r0) * i / (k - 1) for i in range(k)], lambda t, j: m.g(row, u + 0.12 * (j % 4) + 0.12 * t), n)


def tree(m, base, k):
    """Coral bush at base."""
    B = m.m.copy()
    m.at(B @ MOVE(*base) @ Matrix.Scale(k, 4))
    for path in ([(0, 0, -0.2), (0.1, 0, 1.5), (-0.1, 0, 3.4), (0.2, 0, 4.4)], [(0, 0, 1.2), (1.1, -0.1, 1.9), (1.3, -0.1, 3.5)], [(0, 0, 1.8), (-1.2, 0.1, 2.4), (-1.5, 0.1, 3.8)], [(1.2, -0.1, 2.3), (2.1, -0.2, 2.6), (2.2, -0.2, 3.3)], [(-1.3, 0.1, 2.7), (-2.2, 0, 2.6), (-2.5, 0, 3.2)]):
        branch(m, path, 0.42, 0.24)
    m.at(B)


def coral(m):  # bush on two stones (floor at the origin, 4 tall)
    m.chunk((-0.8, 0, 0.3), 1.0, "stone", 1)
    m.chunk((0.9, -0.3, 0.2), 0.85, "stone", 4)
    tree(m, (0, 0.1, 0.3), 0.85)


def idol_at(m, k=1.0):
    B = m.m.copy()
    m.at(B @ Matrix.Scale(k, 4))
    m.plate([(-1.7, 1.2), (1.7, 1.2), (2.1, 3.4), (1.9, 5.6), (1.1, 6.6), (-1.1, 6.6), (-1.9, 5.6), (-2.1, 3.4)], 2.6, "coral", 0.28, None, 0.44)
    m.plate([(-0.9, 5.6), (0.9, 5.6), (0.55, 7.5), (0, 7.9), (-0.55, 7.5)], 1.7, "coral", 0.3, None, 0.52)
    for s in (-1, 1):
        m.plate([(s * a, b) for a, b in ((0.95, 5.5), (1.75, 5.2), (1.5, 6.9), (1.0, 7.1))], 1.3, "coral", 0.25, None, 0.5)
        m.plate([(s * a, b) for a, b in ((0.3, 4.05), (1.55, 4.75), (1.6, 4.2), (0.6, 3.6))], 0.4, "cyan", 0.15, None, 0.75, 0.2, -1.25)
        m.slab([(s * 0.1, -1.5, 4.35), (s * 1.8, -1.35, 5.3), (s * 1.8, -1.35, 4.9), (s * 0.15, -1.55, 3.9)], 0.5, "coral", None, 0.36)
        branch(m, [(0.65 * s, -1.2, 3.6), (0.9 * s, -1.9, 2.4), (0.75 * s, -1.8, 1.0), (1.2 * s, -2.1, 0.1)], 0.5, 0.3, u=0.4)
        branch(m, [(1.7 * s, -0.6, 3.5), (2.5 * s, -0.9, 3.7), (2.7 * s, -1.0, 2.7), (2.2 * s, -1.2, 1.4), (2.5 * s, -1.3, 0.1)], 0.5, 0.28, u=0.36)
    branch(m, [(0, -1.4, 3.7), (0, -2.1, 2.4), (0.1, -2.0, 1.1), (-0.1, -2.4, 0.1)], 0.55, 0.32, u=0.48)
    m.at(B)


def idol(m):  # breakable squid idol (floor at the origin, 7.9 tall)
    idol_at(m)
    for i, (x, y, r) in enumerate(((-2.6, -0.8, 1.0), (2.7, -0.6, 1.1), (-1.6, 0.9, 0.9), (1.5, -2.3, 0.7), (-1.4, -2.4, 0.7))):
        m.chunk((x, y, 0.3), r, "stone", i)
    tree(m, (3.6, 0.1, 0.1), 0.62)
    tree(m, (-3.6, 0.2, 0.1), 0.7)


def palm(m, x, y, lean):
    path = [V((x + lean * t * t * 2.2, y, 9.4 * t)) for t in (0, 0.25, 0.5, 0.75, 1)]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        m.tube([a, b + V((0, 0, 0.25))], [0.85 - 0.08 * i, 0.68 - 0.08 * i], lambda t, k: m.g("wood", 0.42 + 0.14 * (k % 3)), 6)
    top = path[-1]
    for i in range(7):
        d = P(20 + 360 * i / 7, 1)
        m.ribbon([top, top + d * 1.9 + V((0, 0, 0.9)), top + d * 3.8 + V((0, 0, 0.2)), top + d * 5.0 + V((0, 0, -1.9))], [0.7, 1.9, 1.7, 0], (0, 0, 1), 0.3, ("teal", "jade"), 0.3, 0.62)
    for d in ((-0.5, -0.7), (0.5, -0.6), (0, 0.6)):
        m.orb(top + V((d[0], d[1], -0.4)), 0.55, "bone", 0, u=0.5)


def island(m):  # his own shore (floor at the origin, 26 across): sea ring, sand, two palms, rocks, coral
    m.lathe([(0, 0.5, "paper"), (7.0, 0.5, "paper"), (8.6, 0.25, "teal"), (9.6, 0.6, "sea"), (11.6, 1.0, "sea"), (12.6, 0.5, "sea"), (12.8, -0.2, "sea"), (0, -0.2, "sea")], 22, u=0.46)
    m.arc(10.4, 20, 170, 0.8, ("teal", "cyan"), 0.3, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.95), lo=0.5, hi=0.8)
    m.arc(10.6, 200, 345, 0.8, ("teal", "cyan"), 0.3, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.95), lo=0.5, hi=0.8)
    put(m, Matrix(), [(P(a, 11.2 + 0.7 * math.sin(a), 0.9), 0.95 + 0.25 * (i % 3)) for i, a in enumerate((-100, -88, -55, -20, -8, 25, 60, 95, 130, 165, 178, 214, 238))])
    palm(m, -7.0, 2.2, -0.9)
    palm(m, 7.0, 2.6, 0.9)
    for i, (x, y, r) in enumerate(((-6.0, 0.6, 1.3), (-7.6, -0.2, 0.9), (5.8, 1.0, 1.2), (7.5, 0.4, 1.0), (2.6, -5.4, 0.7))):
        m.chunk((x, y, 0.6), r, "stone", i)
    tree(m, (-5.0, 3.0, 0.5), 0.9)
    tree(m, (5.2, 3.2, 0.5), 0.8)


def swirl(m):  # water dragged round him in the floor plane, radius 6.5
    for i in range(2):
        m.arc(5.8, 180 * i, 180 * i + 150, 1.9, ("teal", "sea"), 0.35, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), grow=1.2, peak=0.6, lo=0.35, hi=0.75)


def pool(m):  # whirlpool (floor at the origin, 18 across, 4 tall rim)
    for i in range(5):
        a0 = 72 * i
        path = [P(a0 + 34 * j, 9.0 - 1.15 * j, 0.5 + 0.55 * j) for j in range(6)]
        m.ribbon(path, [0, 2.0, 2.6, 2.4, 1.7, 0], (0.0, 0.0, 1), 1.3, ("teal", "sea") if i % 2 else ("sea", "teal"), 0.35, 0.7)
    m.lathe([(0, 0.35, "navy"), (3.0, 0.5, "sea"), (6.5, 0.4, "sea"), (8.6, 0.1, "sea"), (0, 0.0, "sea")], 18, u=0.4)
    put(m, Matrix(), [(P(28 * i + 8, 7.6 + 0.9 * math.sin(i * 2.2), 0.8 + 0.5 * (i % 2)), 0.8 + 0.3 * (i % 3)) for i in range(13)])


def crown(m):  # crystals of water behind and beside him (floor at the origin, 24 wide, 17 tall)
    for a, y, h, r in ((0, 3.2, 17, 2.6), (-17, 2.9, 14, 2.2), (17, 2.9, 14, 2.2), (-34, 2.2, 12.5, 2.0), (34, 2.2, 12.5, 2.0), (-54, 1.2, 10.5, 1.7), (54, 1.2, 10.5, 1.7), (-25, 1.6, 8, 1.4), (25, 1.6, 8, 1.4), (-68, 0.2, 7, 1.2), (68, 0.2, 7, 1.2)):
        s = math.sin(math.radians(a))
        m.spike((s * 4.5, y, -0.6), (s * 0.95, 0.08, math.cos(math.radians(a))), r, h, (0, 0, 0), ("teal", "sea", "sea"), 6, 0.25)
    m.lathe([(0, 0.3, "sea"), (8.4, 0.25, "sea"), (9.6, 0, "sea"), (0, -0.1, "sea")], 14, u=0.42)
    put(m, Matrix(), [((x, y, 0.8), r) for x, y, r in ((-7.4, -1.4, 1.4), (-5.6, -2.6, 1.1), (-9.0, 0.2, 1.0), (7.4, -1.4, 1.4), (5.6, -2.6, 1.1), (9.0, 0.2, 1.0), (-3.9, -3.6, 0.8), (3.9, -3.6, 0.8), (-6.4, -0.6, 1.2), (6.4, -0.6, 1.2))])


def spout(m):  # water standing up round a struck die (floor at the origin; low at the viewer's side)
    for i in range(9):
        a = -90 + 40 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        h = (5.4 if i % 2 == 0 else 3.6) * (1 - 0.62 * front)
        m.ribbon([d * 2.6 + V((0, 0, -0.2)), d * 3.1 + V((0, 0, h * 0.5)), d * 3.0 + V((0, 0, h * 0.85)), d * 2.2 + V((0, 0, h))], [1.5, 2.1, 1.3, 0], d, 0.5, ("sea", "teal") if i % 2 else ("teal", "sea"), 0.3, 0.8)
    put(m, Matrix(), [(P(-90 + 40 * i + 20, 3.4, 0.4), 0.6 + 0.12 * (i % 2)) for i in range(9)])


def puddle(m):  # spilt water with foam (floor at the origin, 9 across)
    n = 14
    pts = [P(360 * i / n, 4.4 * (0.72 + 0.28 * abs(math.sin(i * 2.3)))) for i in range(n)]
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        up = V((0, 0, 0.22))
        m.lit([a * 0.86 + up, b * 0.86 + up, up], "sea", (0, 0, 1), 0.36 + 0.08 * (i % 3), 0.2)
        m.lit([a, b, b * 0.86 + up, a * 0.86 + up], "teal", (0, 0, 1), 0.45, 0.2)
        m.lit([a, b, V((0, 0, 0))], "sea", (0, 0, -1), 0.3)
    put(m, Matrix(), [(P(40 + 97 * i, 3.4, 0.25), 0.45) for i in range(4)])


def block(m):  # loose foam
    foam(m, (0, 0, 0), 0.85, 1)


def drop(m):  # loose splash of water
    m.gem((0, 0, 0), 0.5, 1.3, "teal", 5, u=0.55)


def bubble(m):
    m.orb((0, 0, 0), 0.6, "ice", 0, u=0.62, k=0.4)


PROPS = {"TidWave": wave, "TidPortal": portal, "TidShark": shark, "TidLid": lid, "TidDish": dish, "TidPearl": pearl, "TidIdol": idol, "TidIsland": island, "TidCoral": coral, "TidSwirl": swirl,
         "TidPool": pool, "TidCrown": crown, "TidSpout": spout, "TidPuddle": puddle, "TidFoam": block, "TidDrop": drop, "TidBubble": bubble}
