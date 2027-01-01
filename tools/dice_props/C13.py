"""C13 Paper Tag: paper tag with a red charm, ring of tags, paper dart, vermilion floor seal."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def tag(m, k=1.0):  # front plane, 1.7 x 2.8
    q = m.m.copy()
    m.slab([(-0.85 * k, 0, -1.4 * k), (0.85 * k, 0, -1.4 * k), (0.85 * k, 0, 1.4 * k), (-0.85 * k, 0, 1.4 * k)], 0.12 * k, "paper", None, 0.5)
    for s in (-1,) if k == 0.72 else (-1, 1):  # the seal's tags only show their outer side
        y = 0.1 * k * s
        m.outline([(0.42 * k * math.cos(math.tau * i / 8), y, 0.42 * k * math.sin(math.tau * i / 8)) for i in range(8)], 0.13 * k, 0.07 * k, "rust", (0, -1, 0), 0.6)
        for x, z, w, h in ((0, 0.72, 0.13, 0.5), (0, -0.72, 0.13, 0.5), (0, 1.0, 0.85, 0.13), (0, -1.0, 0.7, 0.13)):
            m.box((x * k, y, z * k), (w * k, 0.07 * k, h * k), "rust", 0.6)
    m.at(q)


def ring(m, n=3, r=3.5, k=0.62):
    for i in range(n):
        m.at(ROT(360 / n * i, "Z") @ MOVE(0, -r, 0) @ ROT(-8, "X"))
        tag(m, k)
    m.at(ROT(0, "Z"))


def dart(m):  # folded paper plane to -Y
    for s in (-1, 1):
        m.slab([(0, -2.2, 0), (1.15 * s, 1.4, 0.35), (0.12 * s, 1.4, 0)], 0.1, "paper", None, 0.55)
        m.slab([(0, -2.1, 0), (0.12 * s, 1.4, 0), (0, 1.3, -0.65)], 0.1, "paper", None, 0.35)
        m.slab([(0.25 * s, -0.4, 0.13), (0.7 * s, 1.0, 0.27), (0.5 * s, 1.0, 0.22)], 0.14, "rust", None, 0.6)


def seal(m):
    m.hoop(4.3, 0.24, 0.14, "rust", 22, z=0.02, u=0.6)
    m.hoop(3.6, 0.14, 0.12, "rust", 22, z=0.02, u=0.6)
    m.hoop(1.4, 0.2, 0.12, "rust", 16, z=0.02, u=0.6)
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.box((2.4, 0, 0.08), (2.1, 0.2, 0.12), "rust", 0.55)
        m.box((3.0, 0, 0.09), (0.2, 1.3, 0.12), "rust", 0.55)
    m.at(ROT(0, "Z"))
    ringUp = [(90 * i + 45) for i in range(4)]
    for a in ringUp:
        m.at(ROT(a, "Z") @ MOVE(0, -4.3, 1.4))
        tag(m, 0.72)
    m.at(ROT(0, "Z"))


PROPS = {"TagOne": tag, "TagRing": ring, "TagDart": dart, "TagSeal": seal}
