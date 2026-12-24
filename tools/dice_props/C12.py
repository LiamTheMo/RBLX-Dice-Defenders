"""C12 Telekin: crossed cyan and magenta orbits, half orbits, force cube, twisted ring, lifting pillar."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def edges(m, s, r, row, c=(0, 0, 0)):  # cube frame
    P = [V((x, y, z)) * s + V(c) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    for i in range(8):
        for j in range(i + 1, 8):
            if bin(i ^ j).count("1") == 1:
                m.tube([P[i], P[j]], [r, r], lambda t, k: m.g(row, 0.65), n=3)


def orbits(m):
    m.at(ROT(24, "Y"))
    m.loop(3.7, 0.11, "cyan", 26)
    m.at(ROT(-24, "Y"))
    m.loop(3.7, 0.11, "pink", 26, 0.5)
    m.at(ROT(0, "Z"))
    for c, r in (((3.3, -0.8, 1.9), "cyan"), ((-3.3, 0.8, 1.9), "pink")):
        edges(m, 0.42, 0.07, r, c)


def half(m, row="pink"):  # +X arc with an arrow head at the middle, front plane
    m.arc(2.4, -20, 74, 0.6, (row, row), 0.4, 9, peak=0.6, lo=0.35, hi=0.9, ends=(0.4, 0.5))
    m.slab([(0.95, 0, 3.0), (0.95, 0, 1.6), (-0.05, 0, 2.4)], 0.45, row, None, 0.6)


def halfL(m):
    m.at(MIRROR)
    half(m, "cyan")


def cube(m):  # to -Y
    m.box((0, -0.5, 0), (1.35, 1.35, 1.35), "cyan", 0.45)
    edges(m, 0.78, 0.11, "pink", (0, -0.5, 0))
    for x, z in ((-0.6, 0.6), (0.6, 0.6), (-0.6, -0.6), (0.6, -0.6)):
        m.spike((x, 0.3, z), (0, 1, 0), 0.14, 2.6, rows=("cyan",) if x < 0 else ("pink",), n=3, lo=0.9)


def twist(m):
    for k, row in ((0, "cyan"), (1, "pink")):
        m.arc(2.9, 180 * k, 180 * k + 200, 0.75, (row, row), 0.25, 14, axes=((1, 0, 0.3), (0, 1, 0)), lo=0.35, hi=0.75, ends=(0, 0))


def pillar(m):
    m.hoop(1.9, 0.18, 0.14, "cyan", 20, z=0.02, u=0.5)
    m.hoop(1.3, 0.14, 0.12, "pink", 16, z=0.02, u=0.45)
    for i in range(6):
        a = math.tau * i / 6
        m.spike((1.5 * math.cos(a), 1.5 * math.sin(a), 0), (0, 0, 1), 0.16, 3.4 + 0.8 * (i % 2), rows=(("cyan",), ("pink",))[i % 2], n=4, lo=0.8)


PROPS = {"TelOrbits": orbits, "TelHalfR": half, "TelHalfL": halfL, "TelCube": cube, "TelTwist": twist, "TelPillar": pillar}
