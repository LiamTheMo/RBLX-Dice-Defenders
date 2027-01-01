"""C01 Manacite: long mana crystal, two crystal halves, shard shot, crystal burst."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def crystal(m):
    m.gem((0, 0, 0), 0.75, 1.7, "violet", 6)


def half(m):  # +X half: flat cut face at x = 0
    P = [(0, 0, 1.8), (0, 0.55, 0.3), (0, 0.4, -0.7), (0, 0, -1.7), (0, -0.4, -0.7), (0, -0.55, 0.3)]
    m.lit(P, "purple", (-1, 0, 0), 0.7)
    A, B = (0.85, 0, 0.45), (0.6, 0, -0.7)
    for q in ([P[0], P[1], A], [P[0], P[5], A], [P[1], P[2], B, A], [P[5], P[4], B, A], [P[2], P[3], B], [P[4], P[3], B]):
        m.lit(q, "violet", (1, sum(p[1] for p in q), 0), 0.5)


def halfL(m):
    m.at(MIRROR)
    half(m)


def shard(m):  # to -Y
    m.at(ROT(90, "X"))
    m.gem((0, 0, 0.7), 0.55, 1.1, "violet", 5, 0.0, 0.6)
    m.at(ROT(0, "Z"))
    for a in (90, 210, 330):
        t = math.radians(a)
        m.spike((0.3 * math.cos(t), 0.2, 0.3 * math.sin(t)), (0, 1, 0), 0.16, 2.4, rows=("violet", "purple"), n=3, lo=0.9)


def burst(m):  # one tall crystal with two pairs leaning out, on z = 0
    m.spike((0, 0, 0), (0, 0, 1), 0.62, 3.6, rows=("violet", "purple"), n=6, lo=0.25)
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        m.spike((0.7 * math.cos(a), 0.7 * math.sin(a), 0), V((0.75 * math.cos(a), 0.75 * math.sin(a), 1)).normalized(), 0.4, (2.4, 1.6)[i % 2], rows=("violet", "purple"), n=5, lo=0.25)


PROPS = {"ManCrystal": crystal, "ManHalfR": half, "ManHalfL": halfL, "ManShard": shard, "ManBurst": burst}
