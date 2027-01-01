"""E09 Snapfist: boxing glove on a spring, big spring, lattice bubble, bubble shards, impact star, floor rings, crater."""
from .kit import MOVE, ROT, V, math


def coil(m, r, z0, z1, turns, rad=0.13, per=9):
    n = int(turns * per)
    m.tube([(r * math.cos(math.tau * turns * i / n), r * math.sin(math.tau * turns * i / n), z0 + (z1 - z0) * i / n) for i in range(n + 1)], [rad] * (n + 1), lambda t, k: m.g("teal", 0.42 + 0.14 * (k % 3)), n=4)


def glove(m, spring=True):  # fist up, thumb to the left, spring below
    m.orb((0, 0, 1.35), 1.0, "ember", 1, sq=(0.98, 0.9, 0.95), u=0.42)
    m.orb((0.08, -0.35, 0.75), 0.78, "ember", 1, sq=(0.95, 0.8, 0.8), u=0.38)
    m.orb((-0.86, -0.3, 0.95), 0.46, "ember", 0, sq=(0.8, 0.9, 1.35), u=0.46)
    m.lathe([(0, 0.35, "ember"), (0.72, 0.3, "bone"), (0.8, -0.02, "bone"), (0.76, -0.36, "ember"), (0.84, -0.5, "ember"), (0.7, -0.66, "ember"), (0, -0.66, "ember")], 9, u=0.52)
    if spring:
        coil(m, 0.42, -2.3, -0.62, 3.5, 0.1, 8)


def spring(m):
    coil(m, 1.6, 0.25, 4.6, 4.5, 0.2, 11)
    m.hoop(2.6, 0.35, 0.18, "teal", 22, z=0.02, u=0.4)


def bubble(m):  # open facets: an icosphere drawn with its edges
    p = (1 + 5 ** 0.5) / 2
    vs = [V(v).normalized() * 2.7 for v in ((-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1))]
    for i in range(12):
        for j in range(i):
            if (vs[i] - vs[j]).length < 3:
                m.tube([vs[i], vs[j]], [0.09, 0.09], lambda t, k: m.g("teal", 0.6 + 0.12 * k), n=3)
    for a, z in ((200, 0.7), (20, -0.6)):
        m.arc(3.35, a, a + 150, 0.4, ("teal", "mint"), 0.2, 9, ((1, 0, 0), (0, 1, 0)), (0, 0, z))


def shards(m):
    for i in range(12):
        a, e = math.tau * i / 12 + 0.2, (0.5, -0.35, 0.05)[i % 3]
        d = V((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
        m.at(MOVE(*(d * (2.2 + 0.5 * (i % 2)))) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4())
        m.gem((0, 0, 0), 0.34, (0.95, 0.6)[i % 2], "teal", 4, i, 0.58)
    m.at(ROT(0, "Z"))
    star(m, 1.9)


def star(m, r=2.6):  # cream impact star, front plane
    m.star(9, r, r * 0.42, 0.7, "sun", "bone", u=0.42)


def rings(m):
    for r, w in ((3.6, 0.42), (2.5, 0.3)):
        for a in (10, 190):
            m.arc(r, a, a + 150, w, ("teal", "mint"), 0.25, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.08))
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        m.spike((1.5 * math.cos(a), 1.5 * math.sin(a), 0.1), V((math.cos(a), math.sin(a), 0.5)).normalized(), 0.22, 1.5, rows=("bone", "sun"), n=3, lo=0.5)


def crater(m):
    for r, w in ((4.2, 0.26), (3.3, 0.18)):
        m.hoop(r, w, 0.14, "teal", 28, z=0.02, u=0.36)
    m.hoop(1.1, 0.16, 0.12, "teal", 6, z=0.03, u=0.45)
    m.cracks(1.0, 3.2, 6, "teal", 0.26, 0.06, 2)
    for i in range(9):
        a, r = math.tau * i / 9 + 0.3, (2.4, 3.7, 3.0)[i % 3]
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 0.2) @ ROT(math.degrees(a), "Z") @ ROT(24, "Y"))
        m.box((0, 0, 0), (0.95, 0.75, 0.42), "iron", 0.5, chamfer=0.2)


PROPS = {"SnpGlove": glove, "SnpFist": lambda m: glove(m, False), "SnpSpring": spring, "SnpBubble": bubble, "SnpShards": shards, "SnpStar": star, "SnpRings": rings, "SnpCrater": crater}
