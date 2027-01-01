"""C05 Deadeye: crosshair, its two halves, sight arrow."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def cross(m, a0=0, a1=360, arms=(0, 90, 180, 270), n=20):  # front plane
    m.at(ROT(90, "X"))
    m.hoop(1.8, 0.24, 0.12, "mint", n, a0, a1, u=0.45)
    m.hoop(1.8, 0.24, -0.12, "mint", n, a0, a1, u=0.45)
    for a in arms:
        m.at(ROT(90, "X") @ ROT(a, "Z"))
        m.box((1.72, 0, 0), (1.3, 0.28, 0.3), "mint", 0.6)
    m.at(ROT(0, "Z"))


def sight(m):
    cross(m)
    m.gem((0, 0, 0), 0.22, 0.24, "white", 4)


def half(m):
    cross(m, -84, 84, (0, 72, -72), 12)


def halfL(m):
    cross(m, 96, 264, (180, 108, 252), 12)


def arrow(m):  # to -Y
    m.slab([(0, -2.2, 0), (0.85, -0.8, 0), (0.28, -0.95, 0), (-0.28, -0.95, 0), (-0.85, -0.8, 0)], 0.35, "mint", None, 0.6)
    m.at(ROT(90, "Y"))
    m.slab([(0, -2.2, 0), (0.55, -0.9, 0), (-0.55, -0.9, 0)], 0.25, "mint", None, 0.6)
    m.at(ROT(0, "Z"))
    m.box((0, 0.5, 0), (0.42, 3.0, 0.3), "mint", 0.5)
    for x in (-0.55, 0.55):
        m.box((x, 1.3, 0), (0.12, 2.2, 0.12), "mint", 0.7)


PROPS = {"DeaSight": sight, "DeaHalfR": half, "DeaHalfL": halfL, "DeaArrow": arrow}
