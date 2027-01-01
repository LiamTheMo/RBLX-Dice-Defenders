"""C11 Hustle: pink rimmed lightning icon, chevron pair, triple chevron, giant bolt star."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math
from .C07 import ICON


def icon(m, k=1.0):
    m.slab([(x * k * 1.35, 0, z * k * 1.22) for x, z in ICON], 0.3 * k, "magenta", None, 0.55)
    m.slab([(x * k, 0, z * k) for x, z in ICON], 0.55 * k, "yellow", "sun", 0.6)


def chev(m, n):  # chevrons pointing to -X (from the +X side to the middle)
    for i in range(n):
        x = 1.15 * i
        m.slab([(x, 0, 0), (x + 0.75, 0, 1.15), (x + 1.35, 0, 1.15), (x + 0.6, 0, 0), (x + 1.35, 0, -1.15), (x + 0.75, 0, -1.15)], 0.4, "yellow", "sun", 0.55)


def chevL(m):
    m.at(MIRROR)
    chev(m, 2)


def rush(m):  # three chevrons to -Y, flat side up
    m.at(ROT(90, "Z") @ ROT(90, "X"))
    chev(m, 3)
    m.at(ROT(0, "Z"))


def zig(m):  # bolt shot to -Y, flat side up
    m.at(MOVE(0, 0, 0) @ ROT(-90, "X") @ ROT(180, "Y"))
    icon(m, 1.3)
    m.at(ROT(0, "Z"))


def star(m):
    for a in (0, 62, -62):
        m.at(MOVE(0, 0.35 * (a != 0), 0) @ ROT(a, "Y"))
        icon(m, 1.8 if a == 0 else 1.45)
    m.at(MOVE(0, 0.7, 0))
    m.star(8, 3.3, 1.0, 0.4, "magenta", None, u=0.5)
    m.at(ROT(0, "Z"))


PROPS = {"HusIcon": icon, "HusChevR": lambda m: chev(m, 2), "HusChevL": chevL, "HusRush": rush, "HusZig": zig, "HusStar": star}
