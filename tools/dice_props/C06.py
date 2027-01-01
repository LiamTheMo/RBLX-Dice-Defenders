"""C06 Ripple: ripple rings with drops, wave crest, drop comet, water ribbon, whirlpool."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

WT = ("aqua", "blue")


def rings(m):
    m.hoop(4.2, 0.26, 0.14, "aqua", 26, z=0.02, u=0.42)
    m.hoop(3.3, 0.16, 0.12, "aqua", 24, z=0.02, u=0.5)


def drop(m):
    m.lathe([(0, 1.1, "aqua"), (0.2, 0.55, "aqua"), (0.48, 0, "aqua"), (0.42, -0.35, "aqua"), (0, -0.6, "aqua")], 8, u=0.6)


def crest(m):  # +X wave curling to -X, front plane
    P = [(3.0, 0, -2.4), (2.9, 0, -0.8), (2.3, 0, 0.6), (1.3, 0, 1.3), (0.4, 0, 1.1), (0.0, 0, 0.55)]
    m.ribbon(P, [0.9, 1.5, 1.7, 1.35, 0.75, 0], (0, -1, 0), 0.7, WT, 0.15, 1.0)
    m.ribbon([(2.2, -0.3, -2.2), (2.1, -0.3, -0.7), (1.6, -0.3, 0.3)], [0.1, 0.5, 0], (0, -1, 0), 0.3, ("ice", "aqua"), 0.5, 0.9)
    for x, z, r in ((0.9, 2.3, 0.22), (0.2, 1.9, 0.16), (1.7, 2.6, 0.14)):
        m.gem((x, 0, z), r, r * 1.6, "ice")


def crestL(m):
    m.at(MIRROR)
    crest(m)


def comet(m):  # to -Y
    m.orb((0, -0.9, 0), 0.72, "aqua", 1, u=0.6)
    for a in (30, 150, 270):
        t = math.radians(a)
        d = V((math.cos(t), 0, math.sin(t)))
        m.ribbon([d * 0.42 + V((0, -1.0, 0)), d * 0.62 + V((0, 0.2, 0)), d * 0.3 + V((0, 2.4, 0))], [0.6, 0.85, 0], d, 0.24, WT, 0.9, 0.3)


def wrap(m):
    n = 20
    P = [((2.5 + 0.35 * math.sin(i * 0.8)) * math.cos(math.tau * 1.45 * i / n), (2.5 + 0.35 * math.sin(i * 0.8)) * math.sin(math.tau * 1.45 * i / n), 3.0 * i / n) for i in range(n + 1)]
    m.ribbon(P, [0.9 * min(1, i / 4, (n - i) / 4) for i in range(n + 1)], (0, 0, 1), 0.35, WT, 0.35, 0.95)
    for i in range(5):
        a = math.tau * i / 5
        m.gem((3.2 * math.cos(a), 3.2 * math.sin(a), 0.6 + 0.6 * (i % 3)), 0.18, 0.34, "ice")


def pool(m):
    for i in range(6):
        a = math.tau * i / 6
        P = [((0.7 + 0.62 * j) * math.cos(a + 0.42 * j), (0.7 + 0.62 * j) * math.sin(a + 0.42 * j), 0.05 + 0.05 * j) for j in range(7)]
        m.ribbon(P, [0.3, 0.7, 0.95, 1.05, 0.95, 0.6, 0], (0, 0, 1), 0.3, WT, 0.2, 0.75)
    for i in range(4):
        m.arc(4.4, 90 * i, 90 * i + 62, 0.42, ("ice", "aqua"), 0.3, 7, axes=((1, 0, 0), (0, 1, 0)), c=(0, 0, 0.15), lo=0.3, hi=0.8)


PROPS = {"RipRings": rings, "RipDrop": drop, "RipCrestR": crest, "RipCrestL": crestL, "RipComet": comet, "RipWrap": wrap, "RipPool": pool}
