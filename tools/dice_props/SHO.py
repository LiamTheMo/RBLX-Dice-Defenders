"""SHO: the sets of the Secret drop cutscenes (Play/RaidDropShow), built in studs with the foot at the origin and the front to -Y.
Caldera: lava pillars in two halves, throne of spikes, skull, torii, lava ground, lava falls, molten core. Sanguine: gothic pillar, round
and pointed windows, king's throne, banner in two halves, candles, broken floor, ruby heart. Soulbound: arena, golden door, curtains,
floating island, ruined column, boulder, three streams, silver halo."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def slant(m, x0, x1, y0, y1, z0, top, row, u=0.5, cap=None):
    """Box with a slanted top: top(x) -> z."""
    P = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    c = V(((x0 + x1) / 2, (y0 + y1) / 2, 0))
    lo, hi = [V((x, y, z0)) for x, y in P], [V((x, y, top(x))) for x, y in P]
    m.lit(lo, row, (0, 0, -1), u)
    m.lit(hi, cap or row, (0, 0, 1), 0.85 if cap else u, 0.2)
    for i in range(4):
        j = (i + 1) % 4
        d = (V((*P[i], 0)) + V((*P[j], 0))) / 2 - c
        m.lit([lo[i], lo[j], hi[j], hi[i]], row, d, u)


CUT = lambda x: 13 + 0.55 * x


def lava_low(m):
    m.box((0, 0, 0.9), (8.4, 8.4, 1.8), "basalt", 0.42, chamfer=0.12)
    m.box((0, 0, 2.4), (7, 7, 1.4), "basalt", 0.5, chamfer=0.12)
    slant(m, -2.7, 2.7, -2.7, 2.7, 3, CUT, "basalt", 0.46, "fire")
    for s in (-1, 1):
        slant(m, s * 1.9 - 0.75, s * 1.9 + 0.75, -3.1, -2.6, 3, lambda x: CUT(x) - 0.2, "basalt", 0.6)
        slant(m, s * 3 - 0.35, s * 3 + 0.35, -1.6, 1.6, 3, lambda x: CUT(x) - 0.4, "basalt", 0.52)
    slant(m, -0.75, 0.75, -2.85, -2.6, 3, lambda x: CUT(x) - 0.1, "fire", 0.72)


def lava_top(m):  # its origin is the foot of the whole pillar
    for x0, x1, y0, y1, row, u in ((-2.7, 2.7, -2.7, 2.7, "basalt", 0.46), (-2.65, -1.15, -3.1, -2.6, "basalt", 0.6), (1.15, 2.65, -3.1, -2.6, "basalt", 0.6), (-0.75, 0.75, -2.85, -2.6, "fire", 0.72)):
        P = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        lo, hi = [V((x, y, CUT(x) + 0.05)) for x, y in P], [V((x, y, 24)) for x, y in P]
        c = V(((x0 + x1) / 2, (y0 + y1) / 2, 0))
        m.lit(lo, "fire", (0, 0, -1), 0.8, 0.1)
        for i in range(4):
            j = (i + 1) % 4
            m.lit([lo[i], lo[j], hi[j], hi[i]], row, (V((*P[i], 0)) + V((*P[j], 0))) / 2 - c, u)
    m.box((0, 0, 24.7), (7, 7, 1.6), "basalt", 0.52, chamfer=0.12)
    m.box((0, 0, 26.5), (8.8, 8.8, 2.2), "basalt", 0.44, chamfer=0.14)


def throne(m):  # black spikes over nine steps, lava runs down the middle
    for i in range(8):
        w = 25 - 1.7 * i
        m.box((0, -4.5 + 0.0 * i + 1.25 * i, 0.55 + 1.1 * i), (w, 19 - 2.5 * i, 1.1), "basalt", 0.4 + 0.02 * i)
        m.box((0, -14.05 + 2.5 * i, 0.56 + 1.1 * i), (2.6, 0.25, 1.1), "fire", 0.75, 0.15)
        m.box((0, -12.9 + 2.5 * i, 1.14 + 1.1 * i), (2.6, 2.5, 0.12), "fire", 0.66, 0.15)
    m.box((0, 7, 11), (11, 7, 4.4), "basalt", 0.36, chamfer=0.08)
    for s in (-1, 1):
        m.box((s * 4.6, 6, 14.4), (1.9, 6.6, 3), "basalt", 0.52, chamfer=0.12)
        m.gem((s * 4.6, 3, 16.2), 0.8, 1.5, "ember", 4, u=0.7)
    for i in range(-4, 5):
        h = 17 - 1.9 * abs(i) + (1.2 if i % 2 else 0)
        m.spike((i * 1.45, 9.6 + 0.12 * i * i, 11), V((i * 0.05, 0.04, 1)).normalized(), 1.35, h, rows=("basalt", "iron"), n=4, lo=0.25)
    m.plate([(-3.4, 12.8), (3.4, 12.8), (2.8, 21), (0, 23.4), (-2.8, 21)], 1.6, "wine", 0.18, "crimson", y=8.6)


def skull(m):
    m.box((0, 0, 5.6), (7.4, 7.2, 5.4), "bone", 0.42, chamfer=0.24)
    m.box((0, -1, 2.3), (5.2, 5.2, 2.6), "bone", 0.36, chamfer=0.16)
    m.box((0, -3.7, 6.6), (6.6, 0.8, 1), "bone", 0.5, chamfer=0.3)
    for s in (-1, 1):
        m.plate([(s * 0.8, 4.2), (s * 3, 4.5), (s * 2.9, 6), (s * 1, 5.7)], 0.7, "coal", 0.1, y=-3.65, u=0.25)
        m.plate([(s * 1.4, 4.8), (s * 2.3, 4.9), (s * 2.2, 5.5), (s * 1.5, 5.4)], 0.4, "ember", 0.2, y=-4.0, u=0.7)
        m.box((s * 3.2, -2.2, 3.7), (1, 2.4, 1), "bone", 0.5, chamfer=0.25)
    m.plate([(-0.6, 3.2), (0.6, 3.2), (0, 4.3)], 0.6, "coal", 0.1, y=-3.6, u=0.25)
    for i in range(6):
        m.box((-1.95 + 0.78 * i, -3.55, 1.75), (0.62, 0.5, 1.5), "bone", 0.62, chamfer=0.2)


def torii(m):  # weathered, one beam end broken off
    for i in range(5):
        m.box((0, -3 + 1.1 * i, 0.5 + i), (24 - 1.6 * i, 10 - 2 * i + 2.2, 1), "basalt", 0.42 + 0.02 * i)
    for s in (-1, 1):
        m.box((s * 7, 1.6, 6), (3, 3, 2.4), "basalt", 0.4, chamfer=0.15)
        m.tube([(s * 7.4, 1.6, 5), (s * 6.4, 1.6, 25)], [1.15, 0.95], lambda t, k: m.g("rust", 0.32 + 0.09 * k), n=6)
    m.box((0, 1.6, 19.4), (18.4, 1.1, 1.5), "rust", 0.42)
    m.box((0, 1.6, 22.2), (1.6, 1.2, 4), "rust", 0.36)
    P = [(-13.6, 27.6), (-8, 25.8), (0, 25.2), (8, 25.8), (11.4, 26.8), (10.9, 28), (11.8, 29), (8, 28), (0, 27.3), (-8, 28), (-14.6, 30.2)]
    for a in ((0, 1, 9, 10), (1, 2, 8, 9), (2, 3, 7, 8), (3, 4, 5, 6, 7)):
        m.slab([(P[i][0], 1.6, P[i][1]) for i in a], 2.4, "rust", None, 0.46)
        m.slab([(P[i][0], 1.6, P[i][1] + (1.5 if i > 5 else 2.2 if i < 5 else 1.8)) for i in a], 3.2, "coal", None, 0.6)


def lava_ground(m):
    m.cracks(9, 46, 11, "fire", 2.2, 0.12, 2, 5)
    m.cracks(17, 40, 14, "ember", 1.1, 0.1, 5, 4)
    for i in range(20):
        a = math.tau * (i + 0.4 * math.sin(i * 5)) / 20
        r = 22 + 17 * abs(math.sin(i * 1.7))
        m.chunk((r * math.cos(a), r * math.sin(a), 0.2), 1.1 + 1.3 * abs(math.sin(i * 2.9)), "basalt", i, 0.45)


def falls(m):  # terraces of a crater wall, lava pouring over every step
    N = 15
    for t, (r, z0, z1) in enumerate(((58, 0, 9), (68, 5, 17), (79, 12, 26))):
        for i in range(N):
            a0, a1 = math.radians(200 + 140 * i / N - 0.6), math.radians(200 + 140 * (i + 1) / N + 0.6)
            h = z1 + 2.6 * math.sin(i * 2.3 + t * 1.7)
            d0, d1 = V((-math.cos(a0), -math.sin(a0), 0)), V((-math.cos(a1), -math.sin(a1), 0))
            ri = r + 2.2 * math.sin(i * 3.7 + t)
            q = [d0 * ri, d1 * ri, d1 * (r + 13), d0 * (r + 13)]
            lo, hi, c = [p + V((0, 0, z0 - 4)) for p in q], [p + V((0, 0, h)) for p in q], sum(q, V()) / 4
            m.lit(hi, "basalt", (0, 0, 1), 0.5)
            for j in range(4):
                k = (j + 1) % 4
                m.lit([lo[j], lo[k], hi[k], hi[j]], "basalt", (q[j] + q[k]) / 2 - c, 0.42)
            if (i * 2 + t) % 5 in (0, 3) or (i == 7):
                w = 0.42 if i == 7 else 0.24
                mid = lambda k: d0.lerp(d1, 0.5 + k)
                f = ri - 0.5
                m.ribbon([mid(0) * (r + 9) + V((0, 0, h + 0.3)), mid(0) * f + V((0, 0, h + 0.2)), mid(0) * (f - 0.6) + V((0, 0, h - 2)), mid(0) * (f - 0.6) + V((0, 0, z0 - 3))], [8 * w * 2, 9 * w * 2, 8 * w * 2, 10 * w * 2], mid(0) * -1, 0.5, ("fire", "sun"), 0.95, 0.45,
                         side=V((-mid(0).y, mid(0).x, 0)))


def core(m):  # crust plates over the melt
    m.orb((0, 0, 0), 4.7, "sun", 1, u=0.75, k=0.2)
    f = (1 + 5 ** 0.5) / 2
    for i, (x, y, z) in enumerate([(0, s, t * f) for s in (-1, 1) for t in (-1, 1)] + [(s, t * f, 0) for s in (-1, 1) for t in (-1, 1)] + [(t * f, 0, s) for s in (-1, 1) for t in (-1, 1)]
                                  + [(s, t, r) for s in (-1, 1) for t in (-1, 1) for r in (-1, 1)]):
        d = V((x, y, z)).normalized()
        q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        n = 5 if i < 12 else 6
        R = 2.05 if i < 12 else 1.5
        m.at(q @ MOVE(0, 0, 4.55) @ ROT(17 * i, "Z"))
        m.lathe([(0, 1.0, "fire"), (R * 0.62, 0.8, "ember"), (R, -0.2, "ember"), (0, -0.5, "ember")], n, u=0.5 + 0.1 * (i % 3))
    m.at(ROT(0, "Z"))


def goth_pillar(m):
    m.box((0, 0, 2.6), (9, 9, 5.2), "slate", 0.34, chamfer=0.06)
    m.box((0, 0, 5.8), (7.6, 7.6, 1.2), "slate", 0.5, chamfer=0.2)
    m.lathe([(0, 42, "slate"), (2.6, 42, "slate"), (2.6, 6.2, "slate"), (0, 6.2, "slate")], 8, turn=math.pi / 8, u=0.4)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        c = (2.9 * math.cos(a), 2.9 * math.sin(a), 0)
        m.lathe([(0, 42, "slate"), (0.8, 42, "slate"), (0.8, 6.2, "slate"), (0, 6.2, "slate")], 6, c, u=0.5)
    for z in (30, 41):
        m.lathe([(0, z + 1.2, "gold"), (4.5, z + 1.2, "slate"), (4.7, z + 0.6, "gold"), (4.1, z, "gold"), (0, z, "gold")], 8, turn=math.pi / 8, u=0.36)


def round_window(m):  # stands behind the throne; the pane is the full moon
    base = ROT(90, "X")
    m.at(base)
    m.lathe([(0, 0.2, "ice"), (13.6, 0.2, "ice"), (13.6, -0.4, "navy"), (0, -0.4, "navy")], 24, u=0.45, k=0.12)
    m.hoop(16.4, 3, 1.6, "slate", 24, u=0.4)
    m.hoop(14, 0.7, 1, "gold", 24, u=0.3)
    m.hoop(6.6, 0.8, 0.9, "slate", 16, u=0.36)
    for i in range(8):
        m.at(base @ ROT(45 * i + 22.5, "Z"))
        m.box((10, 0, 0.5), (7.6, 0.7, 0.8), "slate", 0.4)
    m.at(ROT(0, "Z"))


def lancet(m):  # tall pointed window
    arch = lambda w, h: [(-w, 0), (w, 0), (w, h * 0.68), (w * 0.62, h * 0.88), (0, h), (-w * 0.62, h * 0.88), (-w, h * 0.68)]
    m.plate([(x, z + 8) for x, z in arch(4.2, 24)], 0.5, "aqua", 0.02, "aqua", u=0.3, k=0.1)
    o, i = arch(5.2, 26), arch(4, 24)
    for a in range(7):
        b = (a + 1) % 7
        m.slab([(o[a][0], -0.2, o[a][1] + 7), (o[b][0], -0.2, o[b][1] + 7), (i[b][0], -0.2, i[b][1] + 8), (i[a][0], -0.2, i[a][1] + 8)], 1.6, "slate", None, 0.42)
    m.box((0, -0.4, 19), (0.6, 0.9, 23), "slate", 0.42)
    for z in (14, 20, 26):
        m.box((0, -0.4, z), (8, 0.8, 0.5), "slate", 0.42)


def king_throne(m):
    for i in range(6):
        m.box((0, -4 + 1.2 * i, 0.5 + i), (34 - 3 * i, 17 - 2.4 * i, 1), "slate", 0.4 + 0.02 * i)
    for i in range(6):
        m.box((0, -4 - (17 - 2.4 * i) / 2 + 1.2 * i - 0.02 + 1.2, 1.04 + i), (7, 2.6, 0.14), "crimson", 0.4)
        m.box((0, -4 - (17 - 2.4 * i) / 2 + 1.2 * i - 0.06, 0.55 + i), (7, 0.16, 1.1), "crimson", 0.34)
    m.box((0, 3, 8), (6.4, 5, 4), "slate", 0.5, chamfer=0.1)
    m.box((0, 0.6, 10.2), (5, 4.4, 0.8), "crimson", 0.42, chamfer=0.3)
    m.plate([(-3.4, 8), (3.4, 8), (3.4, 20.5), (1.8, 21.5), (0, 24.5), (-1.8, 21.5), (-3.4, 20.5)], 1.6, "gold", 0.14, "wine", y=5, u=0.4)
    for s in (-1, 1):
        m.box((s * 3.6, 1.4, 11.2), (1, 5, 1), "gold", 0.4, chamfer=0.25)
        m.box((s * 3.6, 5, 15), (1.1, 1.8, 14), "slate", 0.5, chamfer=0.2)
        m.gem((s * 3.6, 5, 23.4), 0.8, 1.6, "gold", 5, u=0.45)
    m.gem((0, 4, 21), 0.8, 1.2, "red", 4, u=0.6)


EDGE = lambda x: -10.6 + 0.42 * x


def banner_top(m):
    m.tube([(-4.6, 0, 0.2), (4.6, 0, 0.2)], [0.35, 0.35], lambda t, k: m.g("gold", 0.35 + 0.1 * k), n=6)
    m.slab([(-3.8, 0, 0), (3.8, 0, 0), (3.8, 0, EDGE(3.8)), (1.1, 0, EDGE(1.1) + 0.9), (-1.2, 0, EDGE(-1.2) - 0.4), (-3.8, 0, EDGE(-3.8))], 0.3, "crimson", "wine", 0.42)
    for s in (-1, 1):
        m.slab([(s * 3.85, -0.05, 0), (s * 3.25, -0.05, 0), (s * 3.25, -0.05, EDGE(s * 3.25) + 0.2), (s * 3.85, -0.05, EDGE(s * 3.85) + 0.2)], 0.42, "gold", None, 0.4)
    m.star(4, 2.3, 0.9, 0.9, "gold", "wine", c=(0, -5.2), y=-0.1)


def banner_low(m):  # hangs on from the top half: same origin
    m.slab([(-3.8, 0, EDGE(-3.8) - 0.1), (-1.2, 0, EDGE(-1.2) - 0.5), (1.1, 0, EDGE(1.1) + 0.8), (3.8, 0, EDGE(3.8) - 0.1), (3.8, 0, -18), (0, 0, -21.5), (-3.8, 0, -18)], 0.3, "crimson", "wine", 0.42)
    for s in (-1, 1):
        m.slab([(s * 3.85, -0.05, EDGE(s * 3.85) - 0.2), (s * 3.25, -0.05, EDGE(s * 3.25) - 0.2), (s * 3.25, -0.05, -17.6), (s * 3.85, -0.05, -18)], 0.42, "gold", None, 0.4)
        m.slab([(s * 3.85, -0.05, -18), (s * 3.85, -0.05, -17.3), (0, -0.05, -20.8), (0, -0.05, -21.7)], 0.42, "gold", None, 0.4)


def candles(m):
    for i, (x, y, h) in enumerate(((0, 0, 2.6), (-1.1, 0.4, 1.7), (1, -0.4, 1.9), (0.4, 1.1, 1.3), (-0.7, -0.9, 1.1))):
        m.lathe([(0, h, "bone"), (0.42, h, "bone"), (0.5, 0, "bone"), (0, 0, "bone")], 6, (x, y, 0), u=0.45)
        m.flame((x, y, h), 1.1, 0.5, 0.12, ("sun", "fire"), lo=0.5)


def broken(m):  # floor bursting outwards round the middle, red light in the gaps
    m.lathe([(0, 0.08, "red"), (24, 0.08, "red"), (24, -0.4, "wine"), (0, -0.4, "wine")], 20, u=0.5, k=0.1)
    for ring, (r0, r1, n, tilt) in enumerate(((3, 8, 7, 5), (8.6, 14.5, 11, 11), (15.2, 23.5, 15, 7))):
        for i in range(n):
            a0, a1 = math.tau * (i + 0.05) / n + ring * 0.3, math.tau * (i + 0.93) / n + ring * 0.3
            rr = r1 + 1.6 * math.sin(i * 3.3 + ring)
            up = math.tan(math.radians(tilt * (0.5 + abs(math.sin(i * 2.1 + ring)))))
            p = lambda r, a: V((r * math.cos(a), r * math.sin(a), 0.35 + (r - r0) * up))
            m.slab([p(r0, a0), p(rr, a0), p(rr * 1.03, (a0 + a1) / 2), p(rr, a1), p(r0, a1)], 0.9, "slate", "navy", 0.38)


def heart(m):
    P = [(0, -5), (-2.6, -2.4), (-4.4, 0.4), (-4.3, 2.8), (-2.9, 4.2), (-1.3, 4), (0, 2.6), (1.3, 4), (2.9, 4.2), (4.3, 2.8), (4.4, 0.4), (2.6, -2.4)]
    for s in (-1, 1):
        mid = [V((x * 0.52, s * 2.1, z * 0.5 + 0.2)) for x, z in P]
        for i in range(len(P)):
            j = (i + 1) % len(P)
            a, b = V((P[i][0], 0, P[i][1])), V((P[j][0], 0, P[j][1]))
            o = (a + b) / 2 + V((0, s * 2, 0))
            m.lit([a, b, mid[j]], "crimson" if i % 2 else "red", o, 0.5)
            m.lit([a, mid[j], mid[i]], "red" if i % 3 else "hot", o, 0.52)
            m.lit([mid[i], mid[j], V((0, s * 2.7, 0.4))], "red" if i % 2 else "hot", V((0, s, 0)) + o * 0.1, 0.6)


def arena(m):
    m.lathe([(0, 1.1, "hexrock"), (13, 1.1, "gold"), (14, 1.1, "hexrock"), (27, 1.1, "gold"), (28, 1.1, "hexrock"), (40, 1.1, "gold"), (41.4, 1.1, "hexrock"), (43, 0.2, "hexrock"), (46, 0.2, "hexrock"), (47, -1.2, "hexrock"), (0, -1.2, "hexrock")], 36, u=0.22, k=0.14)
    for i in range(12):
        m.at(ROT(30 * i, "Z"))
        m.box((20.5, 0, 1.15), (13, 0.45, 0.16), "gold", 0.35)
        m.box((34, 0, 1.15), (12, 0.45, 0.16), "gold", 0.35)
        if i % 3 == 0:
            m.gem((20.5, 0, 1.2), 1.5, 0.5, "gold", 4, u=0.55)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 1.2), 3, 0.7, "gold", 4, u=0.6)
    m.hoop(8, 0.6, 0.25, "gold", 24, z=1.05, u=0.4)


def door(m):  # its opening is lit by the show
    for i in range(4):
        m.box((0, -4 + 1.3 * i, 0.5 + i), (22 - 2 * i, 12 - 2.6 * i, 1), "hexrock", 0.34 + 0.03 * i)
    for s in (-1, 1):
        m.box((s * 6.6, 2, 5.4), (4, 4.4, 3), "hexrock", 0.45, chamfer=0.12)
        m.box((s * 6.6, 2, 15), (2.7, 3.2, 17), "hexrock", 0.34, chamfer=0.1)
        m.box((s * 5.2, 1, 15), (0.7, 3.4, 18), "gold", 0.42, chamfer=0.15)
        m.box((s * 6.6, 2, 24.4), (4, 4.4, 2), "gold", 0.36, chamfer=0.15)
        m.slab([(s * 8.6, 1.5, 25.4), (0, 1.5, 32.6), (0, 1.5, 29.8), (s * 6, 1.5, 25.4)], 3.6, "hexrock", "hexrock", 0.42)
        m.slab([(s * 8.9, 0.6, 25.8), (0, 0.6, 33.4), (0, 0.6, 32.4), (s * 7.7, 0.6, 25.8)], 3, "gold", None, 0.45)
    m.gem((0, -0.6, 30.4), 1.7, 2.4, "white", 4, u=0.6)


def curtain(m):  # tied back to the right; mirrored for the other side
    F = 9
    top = [V((-1 + 23 * i / F, -0.9 * (i % 2), 40)) for i in range(F + 1)]
    knot = [V((17.4 + 4.2 * i / F, -0.6 * (i % 2), 15)) for i in range(F + 1)]
    foot = [V((12.4 + 10.4 * i / F, -1.0 * (i % 2), 0)) for i in range(F + 1)]
    rows = []
    for t in range(6):  # sags towards the knot
        k = t / 5
        rows.append([a.lerp(b, k) + V((-5.2 * math.sin(math.pi * k) * (1 - i / F) + 0, 0, -3.5 * math.sin(math.pi * k) * (1 - i / F))) for i, (a, b) in enumerate(zip(top, knot))])
    rows.append(foot)
    for a, b in zip(rows, rows[1:]):
        for i in range(F):
            q = [a[i], a[i + 1], b[i + 1], b[i]]
            m.lit(q, "gold" if i % 2 else "sun", (0, -1, 0), 0.3, 0.45)
            m.lit([p + V((0, 0.5, 0)) for p in q], "brass", (0, 1, 0), 0.3)
    m.box((19.5, -0.4, 15), (5.6, 2.6, 1.7), "purple", 0.45, chamfer=0.25)
    m.gem((19.5, -2, 15), 0.8, 1, "gold", 4, u=0.5)


def island(m):
    m.at(MOVE(0, 0, 0) @ ROT(180, "X"))
    m.lathe([(0, 11, "hexrock"), (1.6, 8.4, "hexrock"), (4.8, 4, "hexrock"), (7.4, 0.6, "hexrock"), (6.6, -0.6, "hexrock"), (0, -0.8, "hexrock")], 7, u=0.4)
    m.at(ROT(0, "Z"))
    ruin(m, (1, 0, 0.4), 0.7)
    m.chunk((-3.4, -1, 0.8), 1.7, "hexrock", 3, 0.45)


def ruin(m, c=(0, 0, 0), k=1.0):
    x, y, z = c
    m.box((x, y, z + 1 * k), (6.6 * k, 6.6 * k, 2 * k), "hexrock", 0.42, chamfer=0.1)
    m.lathe([(0, 13 * k, "hexrock"), (1.6 * k, 14.6 * k, "hexrock"), (2.1 * k, 12 * k, "hexrock"), (2.2 * k, 2 * k, "hexrock"), (0, 2 * k, "hexrock")], 8, (x, y, z), u=0.46)
    m.box((x + 0.3 * k, y, z + 14.2 * k), (5.6 * k, 5.2 * k, 1.7 * k), "hexrock", 0.5, chamfer=0.15)


def boulder(m):
    m.at(ROT(17, "Z") @ ROT(23, "X"))
    m.box((0, 0, 0), (4.6, 4.2, 5.2), "hexrock", 0.36, chamfer=0.2)
    m.at(ROT(0, "Z"))


def stream(rows):  # a flat band, wide at the foot, that climbs one and a quarter turns to the ring over the arena
    def draw(m):
        secs, n = [], 26
        at = lambda t: V(((3.4 + 30 * (1 - t) ** 1.8) * math.cos(math.radians(-90 + 430 * t)), (3.4 + 30 * (1 - t) ** 1.8) * math.sin(math.radians(-90 + 430 * t)), 0.6 + 45 * t ** 1.7))
        for i in range(n + 1):
            t = i / n
            p = at(t)
            d = (at(min(1, t + 0.01)) - at(max(0, t - 0.01))).normalized()
            out = V((p.x, p.y, 0)).normalized()
            up = V((0, 0, 1)).lerp(out * -1, max(0, 0.75 - 1.5 * t)).normalized()  # lies on the floor first, then stands up
            s = (up - d * up.dot(d)).normalized()
            w = (6.4 - 3.4 * t) * min(1, 5 * t + 0.1) * min(1, 6 * (1 - t) + 0.05)
            secs.append((p + s * w / 2, p + d.cross(s) * 0.45, p - s * w / 2, p - d.cross(s) * 0.45, p))
        for i in range(n):
            a, b = secs[i], secs[i + 1]
            for j in range(4):
                k = (j + 1) % 4
                m.lit([a[j], a[k], b[k], b[j]], rows[0] if j in (0, 3) else rows[1], (a[j] + a[k]) / 2 - a[4], 0.55 + 0.1 * (i % 2), 0.4)
        for e in (secs[0], secs[-1]):
            m.lit(e[:4], rows[0], (0, 0, 1), 0.6)
    return draw


def halo(m):
    base = ROT(90, "X")
    m.at(base)
    m.hoop(9.6, 1.5, 0.7, "white", 32, u=0.5)
    m.hoop(9.6, 1.5, -0.7, "steel", 32, u=0.55)
    m.hoop(7.4, 0.35, 0.3, "lilac", 32, u=0.7)
    m.at(ROT(0, "Z"))
    for i in range(8):
        a = math.tau * i / 8
        big = i % 2 == 0
        m.at(MOVE(8.85 * math.cos(a), 0, 8.85 * math.sin(a)) @ ROT(90 - math.degrees(a), "Y"))
        m.gem((0, 0, 0.6 if big else 0), 1.1 if big else 0.6, 2.4 if big else 1.1, "white", 4, u=0.6)
    m.at(ROT(0, "Z"))


PROPS = {
    "ShoLavaLow": lava_low, "ShoLavaTop": lava_top, "ShoSpikeThrone": throne, "ShoSkull": skull, "ShoTorii": torii, "ShoLavaGround": lava_ground, "ShoFalls": falls, "ShoCore": core,
    "ShoGothPillar": goth_pillar, "ShoRoundWindow": round_window, "ShoLancet": lancet, "ShoKingThrone": king_throne, "ShoBannerTop": banner_top, "ShoBannerLow": banner_low,
    "ShoCandles": candles, "ShoBroken": broken, "ShoHeart": heart,
    "ShoArena": arena, "ShoDoor": door, "ShoCurtainR": curtain, "ShoCurtainL": lambda m: m.place(MIRROR, curtain), "ShoIsland": island, "ShoRuin": ruin, "ShoBoulder": boulder,
    "ShoStreamGreen": stream(("neon", "green")), "ShoStreamGold": stream(("gold", "brass")), "ShoStreamCyan": stream(("cyan", "aqua")), "ShoHalo": halo,
}
