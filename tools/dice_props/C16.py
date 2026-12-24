"""C16 Echo Fist: cream fist with its flying form, orange echo rings."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def fist(m):  # knuckles to -Y, thumb below, wrist to +Y
    m.box((0, 0.35, 0), (1.95, 1.3, 1.5), "bone", 0.45, chamfer=0.14)
    for i in range(4):
        x = -0.72 + 0.48 * i
        m.box((x, -0.45, 0.3), (0.46, 0.75, 0.75), "bone", 0.55, chamfer=0.2)
        m.box((x, -0.5, -0.32), (0.44, 0.6, 0.6), "bone", 0.4, chamfer=0.2)
    m.at(MOVE(0.1, -0.75, -0.62) @ ROT(-8, "Y"))
    m.box((0, 0, 0), (1.5, 0.5, 0.45), "bone", 0.5, chamfer=0.22)
    m.at(ROT(0, "Z"))
    m.box((0, 1.25, 0), (1.55, 0.7, 1.2), "orange", 0.5, chamfer=0.14)


def flying(m):
    fist(m)
    for x, z in ((-0.7, 0.45), (0.7, 0.45), (0, -0.5)):
        m.spike((x, 1.5, z), (0, 1, 0), 0.28, 2.6 + 0.5 * (x == 0), rows=("orange", "ember"), n=4, lo=0.9)


def rings(m):  # two broken rings, front plane, closing arcs
    for r, w, a in ((2.3, 0.45, 20), (3.3, 0.55, -30)):
        m.arc(r, a, a + 300, w, ("orange", "ember"), 0.35, 18, lo=0.35, hi=0.8, ends=(0.05, 0.05))


PROPS = {"EchFist": fist, "EchFly": flying, "EchRings": rings}
