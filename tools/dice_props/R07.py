"""R07 Taiko: drum, tasselled drumstick, sound disc, golden waves."""
from .kit import MIRROR, MOVE, ROT, V, math


def drum(m):  # skins on +Z / -Z
    m.lathe([(0, 1.3, "bone"), (1.25, 1.3, "gold"), (1.45, 1.15, "gold"), (1.5, 0.85, "rust"), (1.75, 0.3, "crimson"), (1.75, -0.3, "rust"), (1.5, -0.85, "gold"), (1.45, -1.15, "gold"), (1.25, -1.3, "bone"), (0, -1.3, "bone")], 14, u=0.55)
    for s in (-1, 1):
        for i in range(3):  # three commas on the skin
            m.at(ROT(120 * i, "Z") @ MOVE(0, 0, 1.32 * s))
            m.arc(0.55, 0, 120, 0.42, ("rust", "crimson"), 0.1, 5, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), peak=0.3, lo=0.4, hi=0.4)
    for i in range(10):
        a = math.tau * i / 10
        for s in (-1, 1):
            m.at(MOVE(1.52 * math.cos(a), 1.52 * math.sin(a), 0.98 * s))
            m.orb((0, 0, 0), 0.13, "sun", 0, u=0.6)
    m.at(ROT(0, "Z"))


def stick(m):  # +X side, head at the origin, tassel outwards
    m.tube([(0, 0, 0), (0.3, 0, 0.03), (2.2, 0, -0.75), (2.5, 0, -0.88)], [0.18, 0.3, 0.26, 0.2], lambda t, k: m.g("wood", 0.72 + 0.1 * (k % 3)), n=6)
    m.orb((2.45, 0, -0.85), 0.36, "red", 0, u=0.55)
    for x, s in ((2.3, -0.15), (2.85, 0.25)):
        m.ribbon([(2.45, -0.05, -0.95), (x + s, 0, -1.7), (x + s * 1.6, 0, -2.4)], [0.22, 0.4, 0.6], (0, -1, 0), 0.25, ("red", "bone"), 0.4, 0.7)


def stickL(m):
    m.at(MIRROR)
    stick(m)


def disc(m):  # flies to -Y
    m.at(ROT(90, "X"))
    m.hoop(1.15, 0.26, 0.22, "sun", 16, u=0.55)
    m.lathe([(0, 0.16, "gold"), (0.8, 0.1, "gold"), (0.8, -0.1, "gold"), (0, -0.16, "gold")], 12, u=0.5)
    m.arc(0.45, 0, 300, 0.24, ("sun", "sun"), 0.5, 9, ((1, 0, 0), (0, 1, 0)))
    m.at(ROT(0, "Z"))
    for x, z in ((0, 0.9), (0.8, -0.5), (-0.8, -0.5)):
        m.spike((x, 0.2, z), (0, 1, 0), 0.14, 2.2, rows=("sun",), n=3, lo=0.9)


def waves(m):
    for i, r in enumerate((1.6, 2.7, 3.8)):
        for a in range(3):
            m.arc(r, 120 * a + 35 * i, 120 * a + 35 * i + 92, 0.42, ("sun", "gold"), 0.22, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.08))


PROPS = {"TkoDrum": drum, "TkoStickR": stick, "TkoStickL": stickL, "TkoDisc": disc, "TkoWaves": waves}
