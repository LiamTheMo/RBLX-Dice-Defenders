"""Boss RB5 Humbaba, the cedar keeper, in match studs (boss 12 tall, die 4): cedar stakes out of the floor, the sap heart in its roots, the hollow tree he steps out of, his boughs, what stays of him.
Mockup: _overhaul_v3/uruk/RB5_CedarKeeper.png."""
from .kit import MOVE, ROT, V, Matrix, math
from .S10 import rock

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
BARK = lambda m, row="wood": (lambda t, k: m.g(row, 0.34 + 0.13 * (k % 3) + 0.12 * t))


def root(m, a, r0, r1, h, w=0.8, bend=22, row="wood"):
    """Root that leaves the floor at r1 and arches back in to r0 at height h."""
    m.tube([P(a + bend, r1, -0.4), P(a + bend * 0.7, r1 * 0.94, h * 0.32), P(a + bend * 0.3, (r0 + r1) / 2 + 0.3, h * 0.72), P(a, r0, h)], [w * 0.55, w, w * 0.8, w * 0.2], BARK(m, row), 6)


def sprig(m, c, d, k=1.0, n=3):  # leaves that fan from `c` along `d`
    c, d = V(c), V(d).normalized()
    side = d.cross(V((0, 0, 1))) if abs(d.z) < 0.9 else V((1, 0, 0))
    for i in range(n):
        q = i - (n - 1) / 2
        t = (d + side * 0.62 * q + V((0, 0, 0.12 * (i % 2)))).normalized()
        m.leaf(c, c + t * 2.3 * k * (1 - 0.1 * abs(q)), (0, 0, 1) if abs(d.z) < 0.9 else (0, -1, 0), 1.15 * k, (0, 0, 0.2 * k), ("meadow", "meadow"), 0.3 * k, 0.35 if i % 2 else 0.5, 0.85)


def diamond(m, c, k=1.0):  # drop of light he hangs in his boughs
    m.gem(c, 0.72 * k, 1.15 * k, "yellow", 4, 0, 0.6)


def stake(m):  # trunk that shoots up out of the floor, sawn flat (floor at the origin, 9 tall)
    m.tube([(0, 0, -1.2), (0, 0, 3.0), (0, 0, 6.0), (0, 0, 8.6)], [2.0, 1.85, 1.75, 1.8], BARK(m, "wood"), 8)
    m.lathe([(0, 8.75, "sand"), (1.45, 8.72, "sand"), (1.8, 8.45, "terra"), (0, 8.3, "terra")], 8, u=0.5)
    for r in (0.5, 1.0):
        m.at(MOVE(0, 0, 8.78))
        m.loop(r, 0.07, "terra", 8, 0.4)
    m.at(Matrix())
    for a, z in ((200, 5.6), (335, 4.4), (80, 6.4)):
        sprig(m, P(a, 1.7, z), P(a, 1) + V((0, 0, 0.35)), 0.9)
    for i in range(9):
        a = 40 * i + 10
        m.spike(P(a, 1.9, -0.2), P(a, 0.75) + V((0, 0, 0.8)), 0.6, (3.6, 2.4, 3.0)[i % 3], (0, 0, 0), ("yellow", "sun"), 4, 0.5)
        rock(m, *P(a + 20, 3.2)[:2], 0.3, (0.75, 0.65, 0.5), i, 12, a, "gloom")


def heart(m):  # breakable: a heart of golden crystal in a cradle of roots (floor at the origin, 9 wide, 10 tall)
    half = [(1.7, -1.5), (2.9, 0.4), (2.9, 1.8), (2.0, 2.8), (0.95, 2.7)]
    out = [(0, -3.2)] + half + [(0, 1.7)] + [(-x, z) for x, z in reversed(half)]
    z0 = 6.6
    for s in (-1, 1):  # facets rise to two rings of points
        mid = [V((x * 0.6, s * 0.95, z0 + 0.2 + (z - 0.2) * 0.6)) for x, z in out]
        rim = [V((x, 0, z0 + z)) for x, z in out]
        n = len(out)
        for i in range(n):
            j = (i + 1) % n
            m.lit([rim[i], rim[j], mid[j]], "sun", V((0, s * 2, 0)) + rim[i] - V((0, 0, z0)), 0.5 + 0.12 * (i % 2), 0.4)
            m.lit([rim[i], mid[j], mid[i]], "sun", V((0, s * 2, 0)) + rim[i] - V((0, 0, z0)), 0.62, 0.4)
            m.lit([mid[i], mid[j], V((0, s * 1.35, z0 + 0.3))], "yellow", (0, s, 0), 0.6 + 0.1 * (i % 2), 0.3)
    for i in range(6):
        root(m, 60 * i + 30, 2.4, 4.4 - 0.4 * (i % 2), 5.6 if i % 2 else 4.4, 0.85)
    for a in (210, 330, 90):
        sprig(m, P(a, 3.6, 0.6), P(a, 1) + V((0, 0, 0.3)), 1.0)
    m.lathe([(0, 1.6, "wood"), (1.6, 1.3, "wood"), (2.5, 0, "wood"), (0, 0, "wood")], 8, u=0.4)


def sap(m):  # drop of light (centre at the origin, 1.6 wide)
    diamond(m, (0, 0, 0), 1.1)


def hollow(m):  # the tree he steps out of: a burst trunk, open to -Y, light inside (floor at the origin, 22 wide, 17 tall)
    n, a0, a1 = 12, -44, 224
    prof = [(9.6, 0), (7.9, 3.4), (7.2, 8.5)]
    H = [13.0, 15.5, 14.2, 17.0, 15.0, 17.6, 16.0, 17.8, 15.2, 16.8, 14.0, 15.6, 12.6]
    ang = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    for i in range(n):
        a, b, ha, hb = ang[i], ang[i + 1], H[i], H[i + 1]
        o = P((a + b) / 2, 1)
        pa = [P(a, r, z) for r, z in prof] + [P(a, 7.5, ha)]
        pb = [P(b, r, z) for r, z in prof] + [P(b, 7.5, hb)]
        for q in range(3):
            m.lit([pa[q], pb[q], pb[q + 1], pa[q + 1]], "wood", o + V((0, 0, 0.3)), 0.4 + 0.1 * (i % 2))
        ia, ib = [P(a, 6.2, 0), P(a, 5.9, 6.5), P(a, 6.2, ha - 0.3)], [P(b, 6.2, 0), P(b, 5.9, 6.5), P(b, 6.2, hb - 0.3)]
        m.lit([ia[0], ib[0], ib[1], ia[1]], "sun", -o, 0.62 + 0.1 * (i % 2), 0.2)
        m.lit([ia[1], ib[1], ib[2], ia[2]], "orange", -o, 0.42 + 0.1 * (i % 2), 0.2)
        m.lit([pa[3], pb[3], ib[2], ia[2]], "terra", (0, 0, 1), 0.5)
    for a, h, s in ((a0, H[0], 1), (a1, H[-1], -1)):  # the torn edges
        t = P(a - 90 * s, 1)
        m.lit([P(a, 9.6, 0), P(a, 7.9, 3.4), P(a, 5.9, 6.5), P(a, 6.2, 0)], "terra", t, 0.5)
        m.lit([P(a, 7.9, 3.4), P(a, 7.2, 8.5), P(a, 7.5, h), P(a, 6.2, h - 0.3), P(a, 5.9, 6.5)], "terra", t, 0.56)
    m.lit([P(q, 6.2, 0.1) for q in ang], "sun", (0, 0, 1), 0.7, 0.1)
    for i, a in enumerate((-40, -8, 28, 66, 114, 152, 188, 220)):  # its roots
        k = 1 + 0.2 * math.sin(i * 2.1)
        m.tube([P(a, 7.6, 3.6), P(a + 3, 9.6, 1.7), P(a + 7, 11.8 * k, 0.6), P(a + 12, 14.4 * k, 0.0)], [1.5, 1.4, 0.9, 0], BARK(m, "wood"), 6)
    for a, z in ((-38, 9.5), (-30, 13.0), (218, 8.5), (210, 12.5), (-36, 4.6), (216, 4.4)):
        sprig(m, P(a, 7.5, z), P(a, 1) + V((0, -0.5, 0.2)), 1.5)
    for i, (x, y) in enumerate(((-9.0, -6.4), (-11.4, -4.8), (8.6, -6.8), (11.2, -5.2), (-6.4, -8.2))):
        rock(m, x, y, 0.5, (1.2, 1.0, 0.8), i, 12, 50 * i, "gloom")


def roots(m):  # roots that break out round his fist, light in the middle (floor at the origin, 28 wide)
    for i in range(10):
        a = 36 * i + 8
        m.spike(P(a, 0.8, 0.1), P(a, 1) + V((0, 0, 0.35)), 1.0, (5.6, 3.8)[i % 2], (0, 0, 0), ("yellow", "sun"), 4, 0.5)
    for i in range(9):
        a, k = 40 * i + 14, 1 + 0.18 * math.sin(i * 2.4)
        w = 12 * math.sin(i * 1.7)
        q = [P(a, 2.4, -0.3), P(a + w, 5.4 * k, 1.5), P(a, 8.6 * k, 0.8), P(a - w, 11.4 * k, 2.4), P(a - w, 13.6 * k, 4.8)]
        m.tube(q, [1.25, 1.2, 0.95, 0.62, 0], BARK(m, "wood"), 6)
        m.tube([q[2], P(a + 14, 10.6 * k, 1.4), P(a + 20, 12.6 * k, 0.6)], [0.75, 0.5, 0], BARK(m, "wood"), 5)
        sprig(m, q[3], P(a, 0.6) + V((0, 0, 0.8)), 1.0)
        if i % 2:
            sprig(m, P(a + 14, 10.6 * k, 1.6), P(a + 24, 1) + V((0, 0, 0.4)), 0.9)


def boughs(m):  # the crown that grows out of his back (floor at the origin, front to -Y, 27 wide, 20 tall)
    for s in (-1, 1):
        for x1, z1, x2, z2, x3, z3 in ((2.6, 11.0, 7.8, 12.0, 13.2, 11.4), (2.2, 12.6, 6.4, 15.6, 10.6, 17.6), (1.2, 13.6, 2.8, 17.4, 4.4, 20.4)):
            q = [(s * 0.6, 0.6, 8.6), (s * x1, 0.9, z1), (s * x2, 0.5, z2), (s * x3, 0.1, z3)]
            m.tube(q, [1.0, 0.95, 0.66, 0], BARK(m, "wood"), 6)
            for t, up_, k in ((0.35, 1, 1.0), (0.72, -1, 0.8)):
                b = V(q[2]).lerp(V(q[3]), t)
                e = b + V((s * 1.7 * k, -0.2, 1.9 * k * up_))
                m.tube([b, b.lerp(e, 0.6), e], [0.48, 0.36, 0], BARK(m, "wood"), 5)
                sprig(m, b.lerp(e, 0.7), V((s, -0.4, 0.7 * up_)), 1.05)
            sprig(m, V(q[3]) - V((s * 0.8, 0, 0)), V((s, -0.4, 0.25)), 1.15)
            diamond(m, V(q[2]).lerp(V(q[3]), 0.55) + V((0, -0.7, -2.0)), 1.0)


def pile(m):  # what stays of him: logs, his mask, one golden sprout (floor at the origin, front to -Y, 17 wide)
    for i, (x, y, z, L, r, yaw, tip) in enumerate(((0, 1.5, 1.4, 9, 1.5, 8, 8), (-2.6, -0.4, 1.0, 7, 1.2, -28, 5), (3.2, 0.2, 1.1, 7, 1.25, 34, -6), (0.6, 0.6, 3.1, 7, 1.25, -14, -10), (-0.8, 1.4, 4.4, 5, 1.0, 22, 14), (5.4, 1.4, 0.8, 6, 0.9, 62, 4), (-5.2, 1.6, 0.8, 6, 0.9, -58, 6))):
        m.at(MOVE(x, y, z) @ ROT(yaw, "Z") @ ROT(tip, "Y"))
        m.tube([(-L / 2, 0, 0), (0, 0, 0.1), (L / 2, 0, 0)], [r, r * 1.05, r * 0.9], BARK(m, "wood"), 7)
        for s in (-1, 1):
            m.at(MOVE(x, y, z) @ ROT(yaw, "Z") @ ROT(tip, "Y") @ MOVE(s * L / 2, 0, 0) @ ROT(90 * s, "Y"))
            m.lathe([(0, 0.12, "terra"), (r * 0.9, 0.08, "terra"), (r * 0.9, -0.3, "terra"), (0, -0.4, "terra")], 7, u=0.5)
    m.at(MOVE(-1.4, -0.6, 3.0) @ ROT(-20, "Y"))
    m.box((0, 0, 0), (2.4, 2.8, 1.7), "rust", 0.5, chamfer=0.2)
    m.at(Matrix())
    for x, y, z, d in ((-4.6, -1.0, 2.2, (-1, -0.4, 0.4)), (2.0, -0.6, 4.2, (0.6, -0.7, 0.4)), (6.6, -0.4, 1.6, (1, -0.3, 0.3)), (-0.4, 0.6, 5.4, (-0.3, -0.3, 1)), (0.4, -2.8, 0.6, (-0.4, -1, 0.1))):
        sprig(m, (x, y, z), d, 1.25)
    m.at(MOVE(3.8, -3.4, 1.9) @ ROT(16, "Y") @ ROT(-24, "X"))  # the mask
    m.plate([(-1.5, -1.9), (-2.0, -0.4), (-1.9, 1.3), (-1.2, 2.3), (-0.3, 1.7), (0.2, 2.5), (1.2, 2.2), (1.9, 1.3), (2.0, -0.4), (1.5, -1.9), (0, -2.3)], 1.5, "terra", 0.22, u=0.5)
    m.slab([(-1.25, -0.8, -1.35), (1.25, -0.8, -1.35), (1.4, -0.8, -0.45), (0, -0.8, -0.75), (-1.4, -0.8, -0.45)], 0.24, "white", None, 0.7)
    for i in range(5):
        m.box((-0.9 + 0.45 * i, -0.93, -0.98), (0.07, 0.1, 0.75), "wood", 0.3)
    for s in (-1, 1):
        m.slab([(s * 0.35, -0.8, 0.35), (s * 1.35, -0.8, 0.8), (s * 1.3, -0.8, 0.15), (s * 0.7, -0.8, -0.05)], 0.24, "yellow", None, 0.75)
        m.box((s * 0.85, -0.85, 1.05), (1.2, 0.3, 0.25), "wood", 0.35)
    m.at(Matrix())
    for i in range(6):  # the sprout
        rock(m, -6.0 + 0.8 * math.cos(i * 1.05), -4.4 + 0.8 * math.sin(i * 1.05), 0.3, (0.6, 0.55, 0.5), i, 10, 60 * i, "wood")
    m.tube([(-6.0, -4.4, 0.4), (-6.0, -4.5, 1.6), (-5.9, -4.6, 2.5)], [0.2, 0.18, 0.14], lambda t, k: m.g("sun", 0.6), 5)
    for s in (-1, 1):
        m.leaf((-5.9, -4.6, 2.4), (-5.9 + 1.7 * s, -4.9, 3.5), (0, -1, 0.3), 1.1, (0, 0, 0.3), ("yellow", "sun"), 0.3, 0.5, 0.8)


def ring(m):  # roots that run round his feet, light on their knots (floor at the origin, 22 wide)
    for i in range(6):
        a = 60 * i + 30
        pts = [P(a + q, r, z) for q, r, z in ((-6, 8.2, 0.3), (10, 7.6, 0.8), (26, 8.6, 0.6), (42, 7.7, 0.9), (56, 8.3, 0.3))]
        m.tube(pts, [0.5, 0.62, 0.7, 0.6, 0.45], BARK(m, "wood"), 5)
        for q, L in ((-4, 2.6), (24, 3.0)):  # they fork outwards
            m.tube([P(a + q, 8.2, 0.5), P(a + q + 5, 8.2 + L * 0.55, 0.6), P(a + q + 2, 8.2 + L, 0.1)], [0.6, 0.42, 0], BARK(m, "wood"), 5)
        diamond(m, P(a - 2, 8.2, 1.9), 1.0)
        sprig(m, P(a + 28, 8.4, 0.9), P(a + 40, 1) + V((0, 0, 0.35)), 0.95)


def needle(m):  # twig with leaves (centre at the origin, 3 long)
    m.tube([(0, 0, -1.6), (0.1, 0, 0), (0, 0, 1.4)], [0.14, 0.11, 0.05], BARK(m), 4)
    for i in range(5):
        s, z = 1 if i % 2 else -1, -0.8 + 0.5 * i
        m.leaf((0, 0, z), (s * 1.25, -0.1, z + 0.75), (0, -1, 0), 0.62, (0, 0, 0.1), ("meadow", "meadow"), 0.16, 0.35, 0.9)
    m.leaf((0, 0, 1.2), (0, -0.1, 2.5), (0, -1, 0), 0.62, (0, 0, 0), ("meadow", "meadow"), 0.16, 0.4, 0.9)


def chip(m):  # splinter of cedar (centre at the origin, 2 long)
    m.plate([(-0.45, -1.0), (0.3, -0.85), (0.5, 0.3), (0.1, 1.1), (-0.4, 0.5)], 0.6, "wood", 0.25, "sand", 0.45)


def burst(m):  # splinters and needles round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        k = 1 - 0.6 * front
        if i % 2:
            m.spike(d * 2.9 + V((0, 0, -0.3)), d * 0.6 + V((0, 0, 1)), 0.62, 5.0 * k, (0, 0, 0), ("yellow", "sun"), 4, 0.5)
        else:
            m.ribbon([d * 2.8, d * 3.6 + V((0, 0, 1.9 * k)), d * 5.0 + V((0, 0, 3.0 * k))], [0.5, 1.5, 0], (0, 0, 1), 0.4, ("meadow", "meadow"), 0.3, 0.95)


PROPS = {"KeeStake": stake, "KeeHeart": heart, "KeeSap": sap, "KeeHollow": hollow, "KeeRoots": roots, "KeeBoughs": boughs, "KeePile": pile, "KeeRing": ring, "KeeNeedle": needle, "KeeChip": chip, "KeeBurst": burst}
