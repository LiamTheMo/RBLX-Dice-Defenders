"""Boss W4B1 Flower Curse, in match studs (boss 12 tall, die 4): cut-gem lotus petals, green crosses, bone needles and violet thread, roots, antler branches, the hanging talisman."""
from .kit import CIRC, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def petal(m, base, tip, out, w, row="amethyst", d=0.28, u=0.5, k=0.42):
    """Cut-gem petal: a kite from base to tip with a raised ridge on both faces; `out` = the way its back faces."""
    a, b = V(base), V(tip)
    ax = (b - a)
    side = ax.cross(V(out)).normalized()
    n = side.cross(ax).normalized()
    edge = [a - side * w * 0.2, a + ax * 0.28 - side * w * 0.47, a + ax * 0.6 - side * w * 0.5, b, a + ax * 0.6 + side * w * 0.5, a + ax * 0.28 + side * w * 0.47, a + side * w * 0.2]
    mid = a + ax * 0.45
    for s in (1, -1):
        low, top = a + ax * 0.12 + n * s * w * d * 0.6, a + ax * 0.52 + n * s * w * d
        for i in range(len(edge)):
            p, q = edge[i], edge[(i + 1) % len(edge)]
            c = low if i in (0, 5, 6) else top
            m.lit([p, q, c], row, n * s * w + ((p + q) / 2 - mid) * 0.5, u, k)
        m.lit([edge[1], low, top], row, n * s, u, k)
        m.lit([edge[5], top, low], row, n * s, u, k)


def crown(m, n, r, h, lean, w, row, turn=0.0, z=0.0, front=1.0, u=0.5):
    """Petals standing in a ring; those at the viewer's side are `front` times as tall."""
    for i in range(n):
        a = turn + 360 * i / n
        f = 1 - (1 - front) * max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        petal(m, d * r + V((0, 0, z)), d * (r + h * f * math.sin(math.radians(lean))) + V((0, 0, z + h * f * math.cos(math.radians(lean)))), d, w * (0.6 + 0.4 * f), row, u=u)


def lotus(m):  # opens round his feet (floor at the origin, 17 wide)
    crown(m, 9, 3.6, 6.4, 48, 3.4, "magenta", 10, -0.3, 0.6, 0.55)
    crown(m, 9, 4.6, 4.4, 74, 2.8, "amethyst", 30, -0.2, 0.75)


def bud(m):  # eight petals closed round a die (floor at the origin; the die stands in it)
    crown(m, 7, 2.7, 5.4, 9, 3.3, "plum", 14, -0.2, 0.55, 0.5)
    crown(m, 7, 3.0, 4.2, 30, 3.1, "amethyst", 40, -0.2, 0.55, 0.46)


def fan(m):  # great flower standing behind him (floor at the origin, 17 tall)
    for a, h, w, row in ((0, 14, 5.6, "amethyst"), (-30, 13, 5.2, "amethyst"), (30, 13, 5.2, "amethyst"), (-60, 11, 4.6, "plum"), (60, 11, 4.6, "plum"), (-84, 8.5, 3.6, "amethyst"), (84, 8.5, 3.6, "amethyst")):
        d = V((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        y = 0.5 * abs(a) / 90
        petal(m, V((0, y, 1.2)) + d * 1.5, V((0, y + 0.8, 1.2)) + d * h, (0, 1, 0), w, row, 0.16)


def dome(m):  # cells of a shell with its front open and a flower on top (floor at the origin, 24 wide, 13 tall)
    R = V((12.0, 12.0, 11.5))
    for lat, n in ((14, 14), (36, 12), (57, 8)):
        for i in range(n):
            az = 360 * (i + 0.5 * (lat == 36)) / n
            if math.sin(math.radians(az)) < -0.5:
                continue
            f = V((math.cos(math.radians(lat)) * math.cos(math.radians(az)), math.cos(math.radians(lat)) * math.sin(math.radians(az)), math.sin(math.radians(lat))))
            z = f.normalized()
            x = V((0, 0, 1)).cross(z).normalized()
            c = V((f.x * R.x, f.y * R.y, f.z * R.z))
            m.at(Matrix((x, z, z.cross(x) * -1)).transposed().to_4x4())
            m.at(MOVE(*c) @ m.m)
            r = 2.45 if lat < 57 else 2.3
            m.plate([(px, pz) for px, pz in CIRC(r, 6, 30)], 0.5, "amethyst" if (i + lat) % 3 else "plum", 0.24, None, 0.52, 0.4)
    m.at(Matrix())
    crown(m, 8, 0.6, 4.6, 66, 2.4, "amethyst", 0, 10.9, 1, 0.55)
    crown(m, 5, 0.2, 2.9, 18, 1.7, "magenta", 20, 11, 1, 0.5)
    for a in (-32, 212, -8, 188):
        d = P(a, 1)
        petal(m, d * 11.6 + V((0, 0, -0.3)), d * 12.6 + V((0, 0, 6.2 if a in (-8, 188) else 3.6)), d, 3.4, "amethyst")


def cross(m):  # healing cross (centre at the origin, 3 tall)
    a, b, c = 0.46, 1.25, 1.55
    pts = [(-a, b), (0, c), (a, b), (a, a), (b, a), (c, 0), (b, -a), (a, -a), (a, -b), (0, -c), (-a, -b), (-a, -a), (-b, -a), (-c, 0), (-b, a), (-a, a)]
    for s in (-1, 1):  # built in quarters: the outline is not convex
        for q in range(4):
            m.at(ROT(90 * q, "Y"))
            f = 0.42 * s
            m.lit([(-a, 0, a), (-a, 0, b), (-a * 0.55, f, b * 0.92), (-a * 0.55, f, a * 0.55)], "lime", (-1, s * 0.6, 0), 0.4)
            m.lit([(a, 0, a), (a, 0, b), (a * 0.55, f, b * 0.92), (a * 0.55, f, a * 0.55)], "lime", (1, s * 0.6, 0), 0.4)
            m.lit([(-a, 0, b), (0, 0, c), (0, f, c * 0.84), (-a * 0.55, f, b * 0.92)], "lime", (-0.5, s * 0.6, 1), 0.4)
            m.lit([(a, 0, b), (0, 0, c), (0, f, c * 0.84), (a * 0.55, f, b * 0.92)], "lime", (0.5, s * 0.6, 1), 0.4)
            m.lit([(-a * 0.55, f, a * 0.55), (a * 0.55, f, a * 0.55), (a * 0.55, f, b * 0.92), (0, f, c * 0.84), (-a * 0.55, f, b * 0.92)], "lime", (0, s, 0), 0.55, 0.2)
        m.at(Matrix())
        m.lit([(x * a * 0.55, 0.42 * s, z * a * 0.55) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], "lime", (0, s, 0), 0.8, 0.1)


def needle(m):  # bone needle standing on its point (point at the origin, 6.6 tall, leaning a little)
    m.at(ROT(12, "Y"))
    m.spike((0, 0, 4.6), (0, 0, -1), 0.42, 4.7, (0, 0, 0), ("bone", "paper"), 6, 0.35)
    m.tube([(-0.36, 0, 4.4), (-0.6, 0, 5.3), (-0.42, 0, 6.2), (0, 0, 6.6), (0.42, 0, 6.2), (0.6, 0, 5.3), (0.36, 0, 4.4)], [0.3] * 7, lambda t, k: m.g("bone", 0.45 + 0.1 * k), 5)
    m.hoop(0.7, 0.35, 0.35, "amethyst", 8, z=5.0, u=0.55)
    m.at(Matrix())


def thread(m):  # ten studs of violet thread along -Y (origin = its start), sagging in the middle
    n = 13
    path = [(0.55 * math.sin(math.tau * i / (n - 1)), -10 * i / (n - 1), -1.6 * math.sin(math.pi * i / (n - 1))) for i in range(n)]
    m.tube(path, [0.24] * n, lambda t, k: m.g("amethyst", 0.4 + 0.1 * (k % 3)), 5)


def seam(m):  # stitched square burnt round a die (floor at the origin, 6 wide)
    for q in range(4):
        m.at(ROT(90 * q, "Z") @ MOVE(0, -2.9, 0.13))
        m.box((0, 0, 0), (5.8, 0.24, 0.26), "amethyst", 0.6, chamfer=0)
        for x in (-1.8, -0.6, 0.6, 1.8):
            m.at(ROT(90 * q, "Z") @ MOVE(x, -2.9, 0.18) @ ROT(24, "Z"))
            m.box((0, 0, 0), (0.24, 1.15, 0.3), "magenta", 0.55, chamfer=0)
    m.at(Matrix())


def climb(m, path, r0, r1):
    n = len(path)
    m.tube(path, [r0 + (r1 - r0) * i / (n - 1) for i in range(n)], lambda t, k: m.g("lime" if k % 2 else "green", 0.35 + 0.35 * t), 5)


def limb(m, path, r0, r1, row="bark"):
    n = len(path)
    m.tube(path, [r0 + (r1 - r0) * (i / (n - 1)) ** 0.8 for i in range(n)], lambda t, k: m.g(row, 0.3 + 0.12 * (k % 4)), 6)


def blossom(m, at, r, normal=(0, -1, 0.4), rows=("white", "white"), core="sun"):
    m.at(MOVE(*at))
    m.flower(5, r, r * 0.72, rows, core, normal, 0.3)
    m.at(Matrix())


def roots(m):  # roots arching out of the ground on both sides (floor at the origin, 19 wide)
    for s in (-1, 1):
        X = lambda *p: V((s * p[0], p[1], p[2]))
        limb(m, [X(2.6, 0.6, -0.6), X(3.6, 0.2, 2.6), X(5.4, -0.4, 4.6), X(7.2, -0.6, 4.4), X(8.3, -0.6, 6.2), X(8.9, -0.4, 8.6)], 1.25, 0.16)
        limb(m, [X(5.4, -0.4, 4.4), X(6.2, -1.4, 2.6), X(8.2, -2.4, 1.0), X(9.6, -2.8, -0.4)], 0.6, 0.32)
        limb(m, [X(3.0, 0, 1.0), X(3.6, -1.8, 1.7), X(4.2, -3.2, 0.7), X(4.6, -4.2, -0.4)], 0.6, 0.3)
        climb(m, [X(2.6, -0.4, 0.2), X(4.4, -1.2, 3.2), X(5.8, -0.2, 5.4), X(7.0, -1.5, 4.9), X(7.8, -0.2, 5.6)], 0.24, 0.12)
        for b, t in (((5.8, -0.2, 5.4), (5.2, -0.9, 7.2)), ((8.0, -0.6, 5.8), (9.8, -1.0, 6.4)), ((7.2, -1.3, 4.6), (7.9, -2.6, 3.6))):
            m.leaf(X(*b), X(*t), (0.3, 1, 0.2), 1.0, (0, 0, 0.3), ("lime", "green"), 0.2, 0.3, 0.8)
        blossom(m, X(4.6, -1.3, 4.3), 1.25)


def branches(m):  # antlers of bark that burst out behind him (floor at the origin, 18 tall)
    for s in (-1, 1):
        X = lambda *p: V((s * p[0], p[1], p[2]))
        limb(m, [X(1.2, 0.5, 5.4), X(3.6, 0.3, 7.2), X(5.8, 0.2, 7.6), X(7.4, 0, 9.4), X(7.2, 0, 12.0), X(8.6, 0, 14.0), X(8.0, 0, 16.4)], 1.35, 0.14)
        limb(m, [X(5.8, 0.2, 7.6), X(8.2, -0.3, 7.4), X(9.8, -0.4, 8.8), X(11.4, -0.4, 8.6)], 0.85, 0.14)
        limb(m, [X(7.3, 0, 10.4), X(9.4, -0.2, 11.4), X(10.2, -0.2, 13.2)], 0.45, 0.08)
        limb(m, [X(7.3, 0, 12.0), X(5.6, 0, 13.2), X(5.8, 0, 15.0)], 0.4, 0.08)
        blossom(m, X(10.2, -0.5, 13.2), 1.1, rows=("magenta", "pink"))
        blossom(m, X(7.2, -0.8, 9.6), 1.0)
        for b, t in (((8.6, 0, 14.0), (10.0, -0.4, 14.6)), ((11.0, -0.4, 8.6), (12.2, -0.8, 7.6)), ((5.7, 0, 14.4), (4.5, -0.3, 15.4))):
            m.leaf(X(*b), X(*t), (0.2, 1, 0.3), 0.9, (0, 0, 0.3), ("lime", "green"), 0.2, 0.3, 0.8)


def talisman(m):  # purple banner with a die on it, hung from a dead branch (floor at the origin, 11 tall)
    limb(m, [(-2.2, 0.3, -0.3), (-2.0, 0.3, 2.2), (-2.5, 0.3, 5.2), (-2.3, 0.3, 8.6), (-2.6, 0.3, 9.8)], 0.95, 0.75)
    limb(m, [(-2.7, 0.3, 9.4), (-0.4, 0.2, 9.8), (1.8, 0.2, 9.5), (3.6, 0, 10.8)], 0.72, 0.3)
    for t in ((-3.9, -0.6, -0.3), (-0.4, -0.9, -0.3), (-2.4, -1.7, -0.3)):
        limb(m, [(-2.2, 0.3, 1.2), V((-2.2, 0.3, 1.2)).lerp(V(t), 0.6) + V((0, 0, 0.3)), t], 0.6, 0.3)
    climb(m, [(-1.2, -0.3, 0.6), (-3.2, -0.6, 2.6), (-1.7, -0.7, 4.6), (-3.4, -0.4, 6.4), (-1.9, -0.6, 8.2)], 0.22, 0.16)
    for x in (-0.5, 1.8):
        m.box((x, 0.1, 9.55), (0.34, 1.7, 1.8), "lime", 0.5, chamfer=0.2)
    m.plate([(-1.35, 8.9), (2.65, 8.9), (2.65, 1.5), (1.65, 2.5), (0.65, 1.3), (-0.35, 2.5), (-1.35, 1.5)][::-1], 0.3, "gold", 0.02, None, 0.42, 0.3, -0.35)
    m.box((0.65, -0.4, 5.75), (3.3, 0.42, 5.9), "purple", 0.42, 0.25, chamfer=0.03)
    c, r = V((0.65, -0.66, 6.9)), 1.25
    q = [c + V((r * math.sin(math.radians(60 * i)), 0, r * math.cos(math.radians(60 * i)))) for i in range(6)]
    for a, b in [(q[i], q[(i + 1) % 6]) for i in range(6)] + [(c, q[1]), (c, q[3]), (c, q[5])]:
        m.tube([a, b], [0.13, 0.13], lambda t, k: m.g("gold", 0.6), 4)
    for x, z in ((0, 0.62), (-0.55, -0.1), (-0.55, -0.62), (0.4, 0.05), (0.7, -0.62)):
        m.octa(c + V((x, 0, z)), 0.15, m.g("gold", 0.8), m.g("gold", 0.6), 1)
    for z in (4.9, 3.7):
        for a, b in (((-0.6, 0), (0, 0.6)), ((0, 0.6), (0.6, 0)), ((0.6, 0), (0, -0.6)), ((0, -0.6), (-0.6, 0))):
            m.tube([(0.65 + a[0], -0.66, z + a[1]), (0.65 + b[0], -0.66, z + b[1])], [0.11, 0.11], lambda t, k: m.g("gold", 0.6), 4)
    blossom(m, (-2.3, -1.7, 1.5), 1.3, (0, -1, 0.5))
    for t in ((-4.4, -1.5, 1.5), (-0.6, -1.9, 0.8), (-2.6, -2.2, 0.0), (-3.6, -1.8, 0.4)):
        m.leaf((-2.3, -1.3, 1.2), t, (0, 0.4, 1), 1.2, (0, -0.2, 0.2), ("green", "blue") if t[0] < -3 else ("lime", "green"), 0.22, 0.3, 0.8)


def slab(m):  # torn piece of the floor
    m.chunk((0, 0, 0), 1.2, "basalt", 4, 0.5)


def bark(m):  # broken piece of root
    limb(m, [(-1.6, 0, -0.3), (-0.5, 0.1, 0.25), (0.6, 0, 0.1), (1.7, 0.1, 0.6)], 0.5, 0.12)


def piece(m):  # loose petal
    petal(m, (0, 0, -1.3), (0, 0, 1.6), (0, 1, 0), 1.5, "magenta", 0.24)


def shard(m):  # loose dark petal
    petal(m, (0, 0, -1.7), (0, 0, 2.0), (0, 1, 0), 1.9, "amethyst", 0.28)


def blade(m):  # loose leaf
    petal(m, (0, 0, -1.3), (0, 0, 1.6), (0, 1, 0), 1.15, "lime", 0.24, 0.42)


def swirl(m):  # two streaks of pink in the floor plane, radius 7
    for i in range(2):
        m.arc(7, 180 * i, 180 * i + 115, 0.9, ("magenta", "cerise"), 0.3, 11, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), peak=0.6, lo=0.3, hi=0.8)


PROPS = {"FloLotus": lotus, "FloBud": bud, "FloFan": fan, "FloDome": dome, "FloCross": cross, "FloNeedle": needle, "FloThread": thread, "FloSeam": seam, "FloRoots": roots, "FloBranches": branches,
         "FloTalisman": talisman, "FloSlab": slab, "FloBark": bark, "FloPetal": piece, "FloShard": shard, "FloLeaf": blade, "FloSwirl": swirl}
