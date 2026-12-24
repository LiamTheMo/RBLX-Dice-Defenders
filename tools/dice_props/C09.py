"""C09 Corvid: black feather with a violet edge, feather wing, feather ring, feather whirl."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def feather(m, k=1.0):  # tip to -Y, flat side up
    O = [(0, -2.0), (0.55, -1.0), (0.42, -0.8), (0.72, -0.1), (0.5, 0.1), (0.55, 0.9), (0.12, 1.5), (0, 2.2), (-0.12, 1.5), (-0.5, 0.9), (-0.62, 0.0), (-0.42, 0.15), (-0.6, -0.8)]
    m.slab([(x * k, y * k, 0) for x, y in O], 0.12 * k, "violet", None, 0.5)
    m.slab([(x * k * 0.68, y * k * 0.8 + 0.02, 0) for x, y in O], 0.24 * k, "void", None, 0.65)
    m.slab([(-0.04 * k, -1.5 * k, 0), (0.04 * k, -1.5 * k, 0), (0.06 * k, 1.9 * k, 0), (-0.06 * k, 1.9 * k, 0)], 0.32 * k, "violet", None, 0.6)


def wing(m):  # +X wing in the front plane, root at the origin
    for i in range(6):
        a = 58 - 22 * i
        m.at(MOVE(0.25 + 0.42 * i * 0.5, -0.05 * i, 0.5 - 0.14 * i) @ ROT(-a, "Y") @ ROT(90, "Z") @ ROT(90, "Y") @ MOVE(0, -1.7 + 0.12 * i, 0))
        feather(m, 0.95 - 0.08 * i)
    m.at(ROT(0, "Z"))
    m.ribbon([(0, -0.3, 0), (0.7, -0.3, 0.75), (1.5, -0.3, 1.5), (2.3, -0.3, 2.4)], [0.5, 0.6, 0.45, 0], (0, -1, 0), 0.3, ("violet", "purple"), 0.4, 0.9)


def wingL(m):
    m.at(MIRROR)
    # feather() places through m.at, so the mirror goes on every matrix
    at = m.at
    m.at = lambda x: at(MIRROR @ x)
    wing(m)
    m.at = at


def ring(m):  # seven feathers pointing at the centre, floor plane
    for i in range(7):
        m.at(ROT(360 / 7 * i, "Z") @ MOVE(0, 2.9, 0.3) @ ROT(12, "X"))
        feather(m, 0.75)
    m.at(ROT(0, "Z"))
    m.loop(1.5, 0.08, "violet", 20)


def whirl(m):
    for i in range(3):
        a = 120 * i
        m.arc(4.0, a, a + 100, 0.7, ("violet", "purple"), 0.3, 8, axes=((1, 0, 0), (0, 1, 0)), c=(0, 0, 0.5 + 0.9 * i), lo=0.25, hi=0.95)
        m.at(ROT(a + 108, "Z") @ MOVE(4.0, 0, 0.6 + 0.9 * i) @ ROT(35, "Y") @ ROT(180, "Z"))
        feather(m, 0.95)
        m.at(ROT(0, "Z"))


PROPS = {"CorFeather": feather, "CorWingR": wing, "CorWingL": wingL, "CorRing": ring, "CorWhirl": whirl}
