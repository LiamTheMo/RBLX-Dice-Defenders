"""C18 Glaive: steel glaive, crescent blade pair, crescent shot, green sweep, circle sweep."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

ST, GR = ("white", "steel"), ("mint", "green")


def glaive(m):  # shaft along Z, crescent on top
    m.tube([(0, 0, -2.6), (0, 0, -0.9), (0, 0, 0.7)], [0.13, 0.17, 0.15], lambda t, k: m.g("coal", 0.5 + 0.15 * (k % 2)), n=6)
    for z in (-1.9, -1.0, -0.1):
        m.tube([(0, 0, z), (0, 0, z + 0.3)], [0.24, 0.24], lambda t, k: m.g("bone", 0.5), n=6)
    m.arc(1.35, -60, 130, 0.95, ST, 0.35, 11, c=(-0.75, 0, 1.4), peak=0.45, lo=0.4, hi=0.95)
    m.gem((0, 0, 0.85), 0.3, 0.4, "green", 5)


def blade(m):  # +X blade: root at the origin, sweeps up and out
    m.arc(2.6, 95, 175, 1.05, ST, 0.4, 10, c=(2.7, 0, -0.3), peak=0.35, lo=0.95, hi=0.5)
    m.arc(3.0, 95, 175, 0.24, GR, 0.18, 10, c=(2.7, 0, -0.3), lo=0.9, hi=0.5)


def bladeL(m):
    m.at(MIRROR)
    blade(m)


def shot(m):  # spinning crescent to -Y
    m.arc(1.4, 200, 340, 0.95, ST, 0.4, 10, axes=((1, 0, 0), (0, 1, 0)), lo=0.6, hi=0.9)
    for x in (-0.8, 0, 0.8):
        m.spike((x, 0.2 - 0.6 * (x == 0), 0), (0, 1, 0), 0.16, 2.3, rows=("mint", "green"), n=3, lo=0.9)


def sweep(m):  # broad green crescent on the floor plane, front edge to -Y
    m.arc(3.0, 195, 345, 1.5, GR, 0.4, 14, axes=((1, 0, 0), (0, 1, 0)), c=(0, 0.6, 0), lo=0.35, hi=0.95)
    m.arc(2.1, 205, 320, 0.4, ST, 0.25, 10, axes=((1, 0, 0), (0, 1, 0)), c=(0, 0.6, 0.1), lo=0.5, hi=0.9)


def circle(m):
    for k in (0, 180):
        m.arc(3.9, k, k + 165, 0.95, GR, 0.35, 14, axes=((1, 0, 0), (0, 1, 0)), lo=0.3, hi=0.95)
        m.arc(3.1, k + 50, k + 190, 0.35, ST, 0.22, 11, axes=((1, 0, 0), (0, 1, 0)), c=(0, 0, 0.3), lo=0.4, hi=0.9)


PROPS = {"GlvGlaive": glaive, "GlvBladeR": blade, "GlvBladeL": bladeL, "GlvShot": shot, "GlvSweep": sweep, "GlvCircle": circle}
