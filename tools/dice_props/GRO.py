"""Boss W4B3 Hollow Cocoon Colossus, in match studs (boss 12 tall, die 4): roots, bark with moss on it, saplings, the white and pink lotus."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, Matrix, math
from .FLO import petal

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def limb(m, path, r0, r1, u=0.36, mid=1.0, n=6, row="wood"):
    k = len(path)
    m.tube(path, [(r0 + (r1 - r0) * i / (k - 1)) * (1 + (mid - 1) * math.sin(math.pi * i / (k - 1))) for i in range(k)], lambda t, j: m.g(row, u + 0.1 * (j % 4)), n)


def leaf(m, a, b, w=1.0, row="lime", out=(0, -0.5, 1), u=0.42):
    petal(m, a, b, out, w, row, 0.16, u)


def moss(m, at, r, seed=0):
    m.at(MOVE(*at))
    m.orb((0, 0, 0), r, "lime", 0, sq=(1.25, 1.1, 0.42), u=0.38)
    m.at(Matrix())


def stones(m, spots):
    for i, (x, y, r) in enumerate(spots):
        m.chunk((x, y, r * 0.35), r, "stone", i, 0.42)


def roots(m):  # roots looped over a die (floor at the origin; the die stands in them, 9 wide)
    limb(m, [(-4.0, 0.6, -0.4), (-3.7, 0.0, 2.6), (-2.2, -0.6, 5.0), (0.4, -0.7, 5.7), (2.8, -0.6, 4.4), (3.7, -0.9, 1.8), (3.5, -1.2, -0.3)], 0.95, 0.5)
    limb(m, [(3.9, 1.6, -0.4), (3.8, 1.4, 2.8), (2.2, 1.0, 5.6), (-0.6, 0.9, 6.3), (-2.8, 1.0, 4.8), (-3.4, 1.6, 2.4), (-3.2, 2.2, -0.3)], 0.95, 0.5)
    limb(m, [(-3.0, -2.6, -0.4), (-3.1, -2.0, 1.6), (-2.6, -1.0, 3.4), (-1.6, 0.6, 5.0), (0.2, 2.2, 5.2), (2.0, 3.0, 3.4), (2.6, 3.2, -0.3)], 0.62, 0.45)
    limb(m, [(3.4, -2.8, -0.4), (2.6, -3.2, 0.7), (0.6, -3.3, 0.55), (-1.6, -3.2, 0.7), (-3.4, -2.6, -0.3)], 0.5, 0.4)
    for a, b in (((-3.8, 0, 2.8), (-5.4, -0.4, 4.0)), ((3.0, 1.2, 4.8), (4.6, 0.6, 6.2)), ((-0.6, 0.9, 6.6), (-1.6, 0.4, 8.3)), ((3.7, -0.9, 1.8), (5.2, -1.6, 2.6))):
        leaf(m, a, b, 1.0)
    moss(m, (-3.4, -0.4, 3.9), 0.8)
    moss(m, (1.6, 1.0, 6.2), 0.9)
    stones(m, ((-4.4, -1.6, 0.7), (4.6, 0.4, 0.8), (1.6, -4.1, 0.5), (4.0, -2.2, 0.55)))


def tendril(m):  # ten studs of root along -Y (origin = its thick end), humped over the floor
    limb(m, [(0, 0, 0), (0.7, -1.6, 1.0), (-0.4, -3.4, 0.5), (0.5, -5.2, 1.2), (-0.5, -7.0, 0.4), (0.3, -8.6, 0.9), (0, -10, 0)], 0.85, 0.45)
    for a, b in (((0.6, -2.0, 1.4), (1.9, -2.6, 2.3)), ((-0.4, -6.4, 1.0), (-1.7, -6.0, 1.9))):
        leaf(m, a, b, 0.8)


def sapling(m):  # young tree on its mound (floor at the origin, 6 tall)
    m.lathe([(0, 0.95, "moss"), (1.35, 0.75, "wood"), (1.9, -0.2, "wood"), (0, -0.2, "wood")], 7, u=0.45)
    moss(m, (0.2, -0.3, 0.85), 0.95)
    stones(m, ((-1.9, -0.8, 0.6), (1.9, -0.7, 0.55), (0.4, -2.0, 0.45), (1.6, 1.2, 0.6)))
    limb(m, [(0, 0, 0.6), (0.45, 0, 1.9), (-0.15, 0, 3.0), (0.1, 0, 4.1)], 0.42, 0.18)
    limb(m, [(-0.1, 0, 2.9), (-0.9, 0, 3.6)], 0.2, 0.1)
    for a, b, w in (((0.1, 0, 4.0), (0.6, -0.1, 6.3), 1.2), ((0.1, 0, 4.0), (2.4, -0.3, 4.9), 1.2), ((0.0, 0, 3.8), (-1.6, -0.2, 5.4), 1.15), ((-0.9, 0, 3.6), (-2.6, -0.4, 3.7), 1.05), ((0.1, 0, 3.7), (1.7, -0.9, 3.5), 0.95)):
        leaf(m, a, b, w)


def plate(m, h, w, seed=0, green=True):
    """One bark shell standing at the current matrix, its back to +Y, tip leaning over the origin side (-Y is outside)."""
    q = lambda x, y, z: V((x * w, y, z * h))
    prof = [(0.0, -0.25), (0.3, -0.75), (0.62, -0.85), (0.86, -0.35), (1.0, 0.35)]
    ws = [0.62, 1.0, 0.95, 0.62, 0.05]
    row = lambda i: "wood"
    L, M, R, B = [], [], [], []
    for i, ((z, y), s) in enumerate(zip(prof, ws)):
        j = 0.06 * math.sin(3.1 * i + seed)
        L.append(q(-0.5 * s + j, y + 0.45, z)); R.append(q(0.5 * s + j, y + 0.45, z)); M.append(q(0.06 * (-1) ** i + j, y, z)); B.append(q(j, y + 0.95, z))
    for i in range(4):
        r = "lime" if green and i >= 2 else "wood"
        u = 0.36 if r == "lime" else 0.42
        m.lit([L[i], M[i], M[i + 1], L[i + 1]], r, (-0.6, -1, 0.1), u, 0.42)
        m.lit([M[i], R[i], R[i + 1], M[i + 1]], r, (0.6, -1, 0.1), u, 0.42)
        m.lit([L[i], B[i], B[i + 1], L[i + 1]], "wood", (-0.4, 1, 0), 0.3, 0.3)
        m.lit([B[i], R[i], R[i + 1], B[i + 1]], "wood", (0.4, 1, 0), 0.3, 0.3)
    m.lit([L[0], M[0], R[0], B[0]], "wood", (0, 0, -1), 0.2, 0.2)
    m.lit([L[4], M[4], R[4], B[4]], "lime" if green else "wood", (0, 0, 1), 0.4, 0.3)


def shell(m):  # bark standing shut round him (floor at the origin, 15 wide, 9 tall)
    for i in range(9):
        a = 40 * i + 10
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 6.2 + 0.5 * (i % 2))
        m.at(MOVE(d.x, d.y, -0.3) @ ROT(a + 90, "Z") @ ROT(-9, "X"))
        plate(m, (8.8 + 1.0 * (i % 3)) * (1 - 0.42 * front), 4.7, i)
    m.at(Matrix())
    for a, b in (((-6.4, -2.2, 6.4), (-8.6, -3.0, 7.6)), ((6.6, -1.6, 6.8), (8.6, -2.2, 8.4)), ((-2.6, -6.8, 1.4), (-4.2, -8.0, 2.4)), ((3.6, -6.4, 1.6), (5.4, -7.6, 1.2))):
        leaf(m, a, b, 1.3)


def bloom(m):  # the great lotus open under him (floor at the origin, 23 wide)
    for n, r, h, lean, w, row, turn, z, u in ((8, 2.6, 7.4, 46, 4.2, "bone", 10, 0.3, 0.62), (8, 3.6, 6.8, 72, 4.0, "rose", 32, 0.1, 0.52)):
        for i in range(n):
            a = turn + 360 * i / n
            f = 1 - 0.45 * max(0.0, -math.sin(math.radians(a))) * (row == "bone")
            d, s, c = P(a, 1), math.sin(math.radians(lean)), math.cos(math.radians(lean))
            petal(m, d * r + V((0, 0, z)), d * (r + h * f * s) + V((0, 0, z + h * f * c)), d, w * (0.5 + 0.5 * f), row, 0.24, u)
    for i in range(6):
        d = P(60 * i + 4, 1)
        leaf(m, d * 5 + V((0, 0, 0.1)), d * 11.6 + V((0, 0, 0.9)), 3.2, "lime", (0, 0, 1), 0.36)
    m.lathe([(0, 1.1, "gold"), (1.9, 0.9, "sun"), (2.6, 0.2, "sun")], 9, u=0.6)


def bud(m):  # closed flower on a stump (floor at the origin, 10 tall)
    m.lathe([(0, 3.4, "moss"), (2.35, 3.2, "wood"), (2.5, 1.2, "wood"), (3.1, 0, "wood"), (0, 0, "wood")], 8, u=0.45)
    for a in (-120, -60, 10, 80, 150, 215):
        d = P(a, 1)
        m.spike(d * 1.9 + V((0, 0, 1.2)), d * 0.85 + V((0, 0, -0.5)), 0.8, 2.4, (0, 0, 0), ("wood", "wood"), 5, 0.3)
    for a, r in ((-100, 1.9), (-40, 1.8), (170, 1.7), (60, 1.8)):
        moss(m, P(a, r, 3.25), 0.95)
    for i in range(6):
        d = P(60 * i - 90, 1)
        petal(m, d * 1.0 + V((0, 0, 3.3)), d * 0.5 + V((0, 0, 10.0)), d, 3.3, "bone", 0.36, 0.62)
    for i in range(3):
        d = P(120 * i - 60, 1)
        petal(m, d * 0.9 + V((0, 0, 5.6)), d * 0.25 + V((0, 0, 10.7)), d, 2.3, "rose", 0.4, 0.55)
    for i in range(5):
        d = P(72 * i - 54, 1)
        leaf(m, d * 1.3 + V((0, 0, 3.2)), d * 3.7 + V((0, 0, 6.6)), 2.3, "lime", d, 0.4)
    stones(m, ((-3.7, -1.4, 0.8), (3.7, -1.6, 0.9), (1.2, -3.8, 0.6), (-3.2, 2.0, 0.8)))


def arcs(m):  # roots that rear out of the floor in a ring (floor at the origin, 21 wide)
    for i, (a, h, w) in enumerate(((-150, 4.8, 1.25), (-30, 4.4, 1.2), (-95, 2.6, 0.95), (172, 9.5, 1.3), (8, 9.8, 1.35), (125, 7.4, 1.2), (55, 7.0, 1.2))):
        d, t = P(a, 1), P(a + 90, 1)
        tall = h > 6
        if tall:  # a horn curling over the ring
            path = [d * 8.4 + V((0, 0, -0.5)), d * 9.6 + t * 0.6 + V((0, 0, h * 0.35)), d * 9.0 + t * 0.2 + V((0, 0, h * 0.75)), d * 7.0 + V((0, 0, h)), d * 5.0 - t * 0.3 + V((0, 0, h * 0.96))]
            limb(m, path, w, 0.15)
            moss(m, d * 9.0 + V((0, 0, h * 0.86)), 1.05)
        else:  # a hump
            path = [d * 8.8 - t * 3.0 + V((0, 0, -0.5)), d * 9.2 - t * 2.2 + V((0, 0, h * 0.75)), d * 9.2 + V((0, 0, h)), d * 8.8 + t * 2.2 + V((0, 0, h * 0.7)), d * 8.4 + t * 3.0 + V((0, 0, -0.5))]
            limb(m, path, w, w * 0.7)
            moss(m, d * 9.2 + V((0, 0, h + w * 0.6)), 1.15)
        leaf(m, path[2], path[2] + d * 1.6 + V((0, 0, 1.9)), 1.2)
    stones(m, ((-6.5, -7.4, 1.0), (6.0, -7.8, 1.1), (1.6, -9.8, 0.9), (-10.2, -1.6, 1.0), (10.4, -1.2, 1.1), (-3.4, -9.4, 0.7)))


def tree(m):  # branches in flower behind him, the great blossom on top (floor at the origin, 24 wide, 19 tall)
    for s in (-1, 1):
        X = lambda *p: V((s * p[0], p[1], p[2]))
        limb(m, [X(0.8, 0.6, 5), X(3.0, 0.4, 8.6), X(6.0, 0.2, 9.6), X(8.2, 0, 11.6), X(8.8, 0, 14.4)], 1.35, 0.3)
        limb(m, [X(5.6, 0.2, 9.5), X(8.0, 0, 8.8), X(10.0, 0, 9.4)], 0.75, 0.25)
        for a, b, w in (((3.4, 0.2, 9.4), (4.4, -0.2, 12.4), 1.7), ((8.8, 0, 14.2), (10.8, -0.3, 16.0), 1.5), ((8.8, 0, 14.0), (7.0, -0.2, 16.4), 1.5), ((8.3, 0, 11.8), (11.8, -0.3, 12.4), 1.8),
                        ((10.0, 0, 9.4), (12.8, -0.4, 8.0), 1.8), ((7.4, 0, 8.8), (8.4, -0.6, 5.8), 1.8), ((4.6, 0.2, 9.0), (4.8, -0.6, 6.2), 1.7)):
            leaf(m, X(*a), X(*b), w, "lime", (0, -1, 0.2), 0.4)
        for at, r in (((6.4, -0.8, 10.4), 1.3), ((10.0, -0.6, 9.5), 1.35)):
            m.at(MOVE(*X(*at)))
            m.flower(6, r, r * 0.75, ("bone", "rose"), "gold", (0, -1, 0.35), 0.3)
        m.at(Matrix())
        petal(m, X(8.8, 0, 14.0), X(9.0, -0.1, 16.8), (0, -1, 0), 1.5, "rose", 0.45, 0.55)
    for n, r0, r1, w, row, y, turn in ((8, 1.0, 5.6, 3.0, "rose", 0.3, 0), (8, 0.8, 4.4, 2.5, "bone", -0.35, 22.5)):
        for i in range(n):
            a = math.radians(turn + 360 * i / n)
            d = V((math.sin(a), 0, math.cos(a)))
            petal(m, V((0, y, 14.6)) + d * r0, V((0, y - 0.9, 14.6)) + d * r1, (0, 1, 0), w, row, 0.2, 0.56)
    m.at(MOVE(0, -0.7, 14.6))
    m.orb((0, 0, 0), 1.25, "gold", 1, sq=(1, 0.7, 1), u=0.55)
    m.at(Matrix())


def husk(m):  # loose piece of the bark shell
    m.at(MOVE(0, 0, -1.7))
    plate(m, 3.6, 2.2, 2)
    m.at(Matrix())


def blade(m):  # loose leaf
    petal(m, (0, 0, -1.4), (0, 0, 1.7), (0, 1, 0), 1.25, "lime", 0.2, 0.42)


def piece(m):  # loose petal
    petal(m, (0, 0, -1.2), (0, 0, 1.5), (0, 1, 0), 1.4, "rose", 0.26, 0.58)


def bead(m):  # drop of gold light
    m.orb((0, 0, 0), 0.42, "gold", 0, u=0.6)


def rock(m):
    m.chunk((0, 0, 0), 1.0, "stone", 5, 0.42)


def breeze(m):  # thin gold and green streaks in the floor plane, radius 7
    for i in range(3):
        m.arc(7, 120 * i, 120 * i + 75, 0.7, ("lime", "gold"), 0.3, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), peak=0.6, lo=0.35, hi=0.8)


PROPS = {"GroRoots": roots, "GroTendril": tendril, "GroSapling": sapling, "GroShell": shell, "GroBloom": bloom, "GroBud": bud, "GroArcs": arcs, "GroTree": tree, "GroHusk": husk, "GroLeaf": blade,
         "GroPetal": piece, "GroBead": bead, "GroRock": rock, "GroBreeze": breeze}
