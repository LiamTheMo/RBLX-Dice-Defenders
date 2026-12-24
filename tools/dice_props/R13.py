"""R13 Hemobow: crystal bow, two limbs, crystal arrow, ruby pool, comet arrow."""
from .kit import MIRROR, MOVE, ROT, V, math

RD = ("red", "crimson")


def limb(m):  # +X half of the bow, front plane, grip at the origin, arched upwards
    P = [(0, 0, 1.6), (0.9, 0, 1.45), (1.9, 0, 0.75), (2.6, 0, -0.2), (3.4, 0, -0.35)]
    m.ribbon(P, [0.55, 0.75, 0.7, 0.45, 0], (0, -1, 0), 0.7, RD, 0.3, 0.9)
    m.spike((1.7, 0, 1.1), (0.6, 0, 1), 0.2, 0.8, rows=("hot", "red"), n=4)
    m.spike((2.5, 0, 0.1), (1, 0, 0.7), 0.18, 0.7, rows=("hot", "red"), n=4)


def limbL(m):
    m.at(MIRROR)
    limb(m)


def bow(m):
    limb(m)
    limbL(m)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 1.75), 0.42, 0.75, "hot", 6)
    for s in (-1, 1):
        m.tube([(3.2 * s, 0, -0.35), (0, 0, -0.75)], [0.05, 0.05], lambda t, k: m.g("hot", 0.7), n=3)


def arrow(m):  # to -Y
    for r in (0, 90):
        m.at(ROT(r, "Y"))
        m.slab([(0, -2.8, 0), (0.75, -1.3, 0), (0.25, -1.5, 0), (-0.25, -1.5, 0), (-0.75, -1.3, 0)], 0.24, "red", "hot", 0.55)
        for s in (-1, 1):
            m.slab([(0.1 * s, 1.0, 0), (0.7 * s, 1.7, 0), (0.7 * s, 2.6, 0), (0.1 * s, 1.9, 0)], 0.14, "red", "crimson", 0.5)
    m.at(ROT(0, "Z"))
    m.tube([(0, -1.6, 0), (0, 2.2, 0)], [0.16, 0.13], lambda t, k: m.g("crimson", 0.6 + 0.1 * k), n=5)


def pool(m, k=1.0):
    n = 11
    m.slab([((3.0 + 0.5 * math.sin(i * 2.7)) * k * math.cos(math.tau * i / n), (3.0 + 0.5 * math.sin(i * 2.7)) * k * math.sin(math.tau * i / n), 0.05) for i in range(n)], 0.1, "crimson", "red", 0.42, 0.2)
    for i in range(11):
        a, r = math.tau * i / 11, (3.1, 2.2)[i % 2]
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 0.15) @ ROT(math.degrees(a), "Z") @ ROT(60, "Y"))
        m.gem((0, 0, 0), 0.34, (1.1, 0.7)[i % 2], "red", 4, 0.4, 0.5)
    m.at(ROT(0, "Z"))


def comet(m):  # point down on z = 0, streaks above
    for r in (0, 60, 120):
        m.at(ROT(r, "Z"))
        m.slab([(0, 0, 0), (1.5, 0, 2.6), (0.6, 0, 2.2), (0, 0, 2.8), (-0.6, 0, 2.2), (-1.5, 0, 2.6)], 0.3, "red", "hot", 0.5)
    m.at(ROT(0, "Z"))
    for i in range(5):
        a = math.tau * i / 5
        m.spike((0.7 * math.cos(a), 0.7 * math.sin(a), 2.0), (0.08 * math.cos(a), 0.08 * math.sin(a), 1), 0.34, 5.0 + (i % 2), rows=("hot", "red"), n=4, lo=0.9)


PROPS = {"HemBow": bow, "HemLimbR": limb, "HemLimbL": limbL, "HemArrow": arrow, "HemPool": pool, "HemComet": comet}
