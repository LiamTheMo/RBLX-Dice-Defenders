"""Boss W2B3 Rainbow Demon (Lotus Oracle), in match studs (boss 12 tall, die 4): ice fans with gold ribs, ice and rose lotus flowers, icicles, the moon mirror."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
ICE, ROSE, DEEP = ("ice", "aqua"), ("pink", "rose"), ("aqua", "blue")


def petal(m, a, r, h, out, w, rows, bend=1.0, z=0.0, thick=0.2, lo=0.42, hi=0.85):
    """One pointed petal at angle a: foot at radius r, tip `out` further out at height h."""
    d, t = P(a, 1), P(a + 90, 1)
    m.leaf(d * r + V((0, 0, z)), d * (r + out) + V((0, 0, h)), t, w, d * bend, rows, thick, lo, hi)


def ring(m, n, r, h, out, w, rows, bend=1.0, z=0.0, a0=-90.0, front=0.0, thick=0.2, lo=0.42, hi=0.85):
    """front: how much lower the petals towards the viewer are."""
    for i in range(n):
        a = a0 + 360 * i / n
        f = 1 - front * max(0.0, math.cos(math.radians(a + 90)))
        petal(m, a, r, h * f, out + (1 - f) * h * 0.45, w, rows, bend, z, thick, lo, hi)


def fan(m):  # open ice fan, hinge at the origin, spread towards +Z, 7 studs
    n, A = 8, 132
    for i in range(n):
        a0, a1 = -A / 2 + A * i / n, -A / 2 + A * (i + 1) / n
        for a, b, y, row in ((a0, (a0 + a1) / 2, 0.0, "ice"), ((a0 + a1) / 2, a1, 0.16, "aqua")):
            m.at(Matrix())
            p = lambda ang, r: (r * math.sin(math.radians(ang)), r * math.cos(math.radians(ang)))
            q = [p(a, 1.9), p(a, 6.6), p((a + b) / 2, 7.1), p(b, 6.6), p(b, 1.9)]
            m.plate(q, 0.22, row, 0.03, None, 0.52 if row == "ice" else 0.62, 0.3, y)
    for i in range(n + 1):  # ribs
        a = math.radians(-A / 2 + A * i / n)
        d = V((math.sin(a), 0, math.cos(a)))
        m.ribbon([V((0, -0.22, 0)) - d * 0.4, V((0, -0.22, 0)) + d * 2.4, V((0, -0.22, 0)) + d * (6.7 if i in (0, n) else 3.4)], [0.36, 0.34, 0.12], (0, -1, 0), 0.3, ("gold", "gold"), 0.4, 0.6)
    m.gem((0, -0.35, 0), 0.5, 0.5, "aqua", 5, u=0.6)


def sweep(m):  # the frost stream of a fan stroke: three nested ice crescents in the floor plane (centre = middle of the blade)
    X, Y = (1, 0, 0), (0, 1, 0)
    for r, w, a0, a1, row, th, z in ((9.0, 3.4, 196, 330, ICE, 0.7, 0.0), (11.2, 1.7, 206, 336, DEEP, 0.8, 0.15), (6.9, 1.2, 204, 318, ("white", "ice"), 0.7, 0.2)):
        m.arc(r, a0, a1, w, row, th, 12, (X, Y), (0, 8.6, z), peak=0.6, lo=0.4, hi=0.8)
    for i in range(6):
        a = 232 + 17 * i
        d, t = P(a, 1), P(a + 90, 1)
        b = V((0, 8.6, 0.3)) + d * (11.4 + 0.5 * (i % 2))
        m.ribbon([b, b + d * 1.0 + t * 1.1, b + d * 1.4 + t * (3.0 + 0.6 * (i % 3))], [0.5, 1.1, 0], (0, 0, 1), 0.6, ICE, 0.5, 0.9)


def lotus(m):  # opens round a slowed die (floor at the origin): rose petals on the floor, ice petals standing behind and beside it
    ring(m, 8, 2.2, 0.7, 2.5, 2.2, ROSE, 0.6, 0.15, -67.5, 0, 0.26, 0.45, 0.8)
    ring(m, 7, 2.5, 4.3, 1.3, 2.5, ICE, 1.0, 0.1, -90, 0.55, 0.24, 0.45, 0.9)


def bud(m):  # breakable bud (foot at the origin), half open: ice core, rose cup
    ring(m, 5, 0.6, 5.0, -0.5, 2.4, ICE, 1.3, 0.3, -90, 0, 0.34, 0.45, 0.88)
    ring(m, 6, 0.9, 2.7, 1.1, 2.1, ROSE, 0.9, 0.1, -60, 0, 0.28, 0.42, 0.82)
    ring(m, 6, 0.9, 0.7, 2.3, 1.7, DEEP, 0.4, 0.05, -90, 0, 0.26, 0.4, 0.7)
    m.lathe([(0, 3.6, "ice"), (0.9, 2.6, "ice"), (1.3, 1.4, "ice"), (0.9, 0.2, "ice"), (0, 0, "ice")], 7, u=0.5)


def icicle(m, h, r, row="ice", u=0.52):
    m.lathe([(0, h, row), (r, h * 0.72, row), (r * 0.8, h * 0.55, row), (0, 0, row)], 5, u=u, k=0.36)


def needle(m):  # long ice needle, point at the origin
    icicle(m, 6.4, 0.75)


def spire(m):  # needle core on a marked die (foot at the origin): one great crystal in a rose cup, four needles hanging round it
    m.lathe([(0, 6.0, "ice"), (1.15, 3.3, "ice"), (0.95, 1.6, "ice"), (0.5, 0.1, "ice"), (0, 0, "ice")], 6, u=0.52, k=0.4)
    ring(m, 5, 0.6, 2.4, 1.1, 1.7, ICE, 0.7, 0.1, -54, 0.3, 0.3, 0.45, 0.85)
    ring(m, 6, 0.8, 0.9, 2.0, 1.7, ROSE, 0.5, 0.05, -90, 0, 0.28, 0.45, 0.8)
    for a in (-160, -20, 48, 132):
        m.at(MOVE(*P(a, 2.6, 3.4 + 0.5 * math.sin(a))))
        icicle(m, 3.0, 0.42, "aqua", 0.58)
    m.at(Matrix())


def crescent(m, r, w, a0, a1, th=0.8, c=(0, 0, 0), row="gold"):
    m.arc(r, a0, a1, w, (row, row), th, 12, ((1, 0, 0), (0, 0, 1)), c, lo=0.42, hi=0.66)


def moon(m):  # gold crescent, centre at the origin, opening to the left
    crescent(m, 2.6, 1.5, -118, 118, 0.9, (-0.5, 0, 0))


def glass(m, k=1.0):
    pts = [(0, 4.0), (1.7, 2.7), (1.9, -2.3), (0, -3.9), (-1.9, -2.3), (-1.7, 2.7)]
    m.plate([(x * k, z * k) for x, z in pts], 1.1 * k, "ice", 0.32, None, 0.5, 0.36)
    m.plate([(x * k * 0.72, z * k * 0.76) for x, z in pts], 1.45 * k, "aqua", 0.2, None, 0.62, 0.3)
    for x0, w in ((-0.75, 0.3), (0.0, 0.55)):  # shine
        m.plate([(x * k, z * k) for x, z in ((x0 - 0.35, -0.9), (x0 - 0.35 + w, -0.9), (x0 + 0.75 + w, 1.5), (x0 + 0.75, 1.5))], 1.62 * k, "white", 0.04, None, 0.62, 0.2)


def mirror(m):  # breakable ice mirror held by two moons over a lotus (floor at the origin)
    m.at(MOVE(0, 0, 5.9))
    glass(m)
    m.at(Matrix())
    crescent(m, 4.2, 1.15, -168, -20, 1.0, (0, -0.1, 5.6))
    crescent(m, 4.4, 0.85, 62, 172, 0.9, (0, -0.1, 5.8))
    m.at(MOVE(0, 0, 10.0) @ Matrix.Scale(0.5, 4))
    ring(m, 6, 0.4, 2.2, 1.2, 1.7, ROSE, 0.5, 0, -90, 0, 0.3, 0.5, 0.85)
    petal(m, -90, 0.0, 2.8, 0, 1.5, ROSE, 0.2, 0, 0.5, 0.5, 0.85)
    m.at(Matrix())
    ring(m, 8, 1.3, 2.7, 1.6, 2.0, ICE, 0.8, 0.1, -90, 0.35, 0.28, 0.45, 0.85)
    ring(m, 8, 1.6, 0.8, 2.6, 1.9, ROSE, 0.5, 0.05, -67.5, 0, 0.26, 0.45, 0.8)


def shield(m):  # the glass alone with its moons: it floats before him while the ward holds (centre at the origin)
    glass(m, 0.9)
    crescent(m, 3.7, 1.0, -168, -12, 0.9, (0, -0.1, -0.1))
    crescent(m, 3.7, 1.0, 12, 168, 0.9, (0, -0.1, 0.1))


def bloom(m, k=1.0):  # great rose lotus on ice leaves, the garden's heart (floor at the origin)
    ring(m, 5, 0.5, 4.9, 0.3, 2.3, ("pink", "pink"), 1.2, 0.4, -90, 0, 0.32, 0.55, 0.97)
    ring(m, 7, 1.0, 3.9, 1.7, 2.5, ROSE, 1.2, 0.3, -64, 0.1, 0.3, 0.48, 0.92)
    ring(m, 9, 1.4, 2.2, 3.2, 2.5, ROSE, 0.9, 0.2, -90, 0, 0.26, 0.42, 0.85)
    ring(m, 8, 1.8, 0.7, 4.6, 2.6, ICE, 0.6, 0.05, -70, 0, 0.24, 0.42, 0.8)
    m.orb((0, 0, 2.2), 1.1, "white", 1, u=0.7, k=0.25)


def flower(m):  # small rose lotus that settles on a silenced die or drifts round him (foot at the origin)
    ring(m, 5, 0.25, 1.9, 0.35, 1.1, ("pink", "pink"), 0.5, 0.1, -90, 0, 0.32, 0.55, 0.95)
    ring(m, 7, 0.4, 1.1, 1.3, 1.15, ROSE, 0.45, 0.05, -64, 0, 0.28, 0.45, 0.88)
    ring(m, 6, 0.5, 0.3, 1.9, 1.2, ICE, 0.25, 0, -90, 0, 0.24, 0.45, 0.8)


def garden(m):  # ice leaves and reeds that grow round a silenced die (floor at the origin)
    for i, a in enumerate((-152, -28, 40, 140)):
        d, t = P(a, 1), P(a + 90, 1)
        c = d * (3.7 + 0.3 * (i % 2))
        m.slab([c + d * 1.4 + V((0, 0, 0.2)), c + d * 0.7 + t * 1.3 + V((0, 0, 0.2)), c - d * 0.7 + t * 1.1 + V((0, 0, 0.2)), c - d * 0.9 - t * 0.6 + V((0, 0, 0.2)), c + d * 0.3 - t * 1.4 + V((0, 0, 0.2))], 0.35, "aqua", None, 0.5, 0.4)
    for a, h in ((25, 4.6), (62, 3.6), (118, 4.0), (155, 5.0)):
        b = P(a, 3.2)
        m.tube([b, b + V((0, 0, h * 0.5)) + P(a, 0.25), b + V((0, 0, h)) + P(a, 0.7)], [0.16, 0.13, 0.05], lambda t, k: m.g("aqua", 0.5), n=4)
        for j in (0.45, 0.7, 0.95):
            q = b + V((0, 0, h * j)) + P(a, 0.6 * j)
            m.leaf(q, q + P(a + (70 if j == 0.7 else -70), 0.9) + V((0, 0, 1.1)), (0, 0, 1) if j == 0.7 else P(a, 1), 0.6, (0, 0, 0), ICE, 0.35, 0.5, 0.9)


def throne(m):  # the great lotus he steps out of (floor at the origin, radius 9, open to the viewer)
    ring(m, 10, 5.4, 1.4, 5.0, 4.6, ROSE, 1.2, 0.2, -90, 0, 0.2, 0.42, 0.8)
    for a, h in ((-150, 4.6), (-30, 4.6), (174, 7.6), (6, 7.6), (138, 10.0), (42, 10.0), (90, 11.4)):
        petal(m, a, 5.6, h, 2.7, 5.4, ICE, 1.9, 0.1, 0.24, 0.42, 0.9)
    for a in (112, 68, 158, 22):
        petal(m, a, 6.6, 7.0, 3.6, 4.0, DEEP, 1.8, 0.1, 0.22, 0.42, 0.8)


def halo(m):  # ice petals spread like a fan behind him (hinge at the origin, facing the viewer)
    for i in range(9):
        a = math.radians(-112 + 28 * i)
        d = V((math.sin(a), 0, math.cos(a)))
        s = V((math.cos(a), 0, -math.sin(a)))
        L = 10.0 if i % 2 == 0 else 8.4
        y = V((0, 0.5 * (i % 2), 0))
        m.leaf(d * 2.6 + y, d * L + y, s, 3.0 if i % 2 == 0 else 2.4, (0, -0.5, 0), ICE if i % 2 == 0 else DEEP, 0.24, 0.42, 0.9)
    m.at(Matrix())


def petal1(m):
    m.leaf((0, 0, -1.2), (0, 0, 1.3), (1, 0, 0), 1.2, (0, -0.35, 0), ROSE, 0.3, 0.5, 0.88)


def shard(m):
    m.octa((0, 0, 0), 0.5, m.g("ice", 0.62), m.g("aqua", 0.55), 1.35, 4)


PROPS = {"LotFan": fan, "LotSweep": sweep, "LotLotus": lotus, "LotBud": bud, "LotNeedle": needle, "LotSpire": spire, "LotMoon": moon, "LotMirror": mirror, "LotShield": shield, "LotBloom": bloom,
         "LotFlower": flower, "LotGarden": garden, "LotThrone": throne, "LotHalo": halo, "LotPetal": petal1, "LotShard": shard}
