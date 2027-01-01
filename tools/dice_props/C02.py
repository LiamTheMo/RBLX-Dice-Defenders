"""C02 Flurry: slim dart, circle of three darts, volley of darts, darts stuck in the floor."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def dart(m, k=1.0):  # to -Y
    for r in (0, 90):
        q = m.m.copy()
        m.at(q @ ROT(r, "Y"))
        m.slab([(0, -1.9 * k, 0), (0.42 * k, -0.8 * k, 0), (0, -0.55 * k, 0), (-0.42 * k, -0.8 * k, 0)], 0.16 * k, "lilac", None, 0.62)
        m.slab([(0.05 * k, 1.1 * k, 0), (0.36 * k, 1.5 * k, 0), (0.36 * k, 2.0 * k, 0), (0.05 * k, 1.6 * k, 0)], 0.1 * k, "violet", None, 0.5)
        m.slab([(-0.05 * k, 1.1 * k, 0), (-0.36 * k, 1.5 * k, 0), (-0.36 * k, 2.0 * k, 0), (-0.05 * k, 1.6 * k, 0)], 0.1 * k, "violet", None, 0.5)
        m.at(q)
    m.tube([(0, -0.7 * k, 0), (0, 1.8 * k, 0)], [0.11 * k, 0.09 * k], lambda t, i: m.g("lilac", 0.35 + 0.1 * i), n=4)


def ring(m):
    for i in range(3):
        m.at(ROT(120 * i, "Z") @ MOVE(3.5, 0, 0))
        dart(m, 0.62)
    m.at(ROT(0, "Z"))
    for i in range(3):
        m.arc(3.5, 120 * i + 25, 120 * i + 88, 0.2, ("violet", "purple"), 0.14, 7, axes=((1, 0, 0), (0, 1, 0)), lo=0.3, hi=0.9)


def volley(m):  # wedge of darts to -Y
    for x, y, z in ((0, -1.6, 0.2), (-1.1, -0.4, 0.7), (1.1, -0.4, -0.3), (-2.1, 1.0, -0.2), (2.1, 1.0, 0.6), (0, 1.2, 1.0)):
        m.at(MOVE(x, y, z))
        dart(m, 0.7)


def stuck(m):  # darts standing in the floor point, fanned
    for i, a in enumerate((-40, -15, 12, 38)):
        m.at(MOVE(0.35 * (i - 1.5), 0.1 * (i % 2), 0) @ ROT(a, "Y") @ MOVE(0, 0, 1.4) @ ROT(90, "X"))
        dart(m, 0.75)


PROPS = {"FluDart": dart, "FluRing": ring, "FluVolley": volley, "FluStuck": stuck}
