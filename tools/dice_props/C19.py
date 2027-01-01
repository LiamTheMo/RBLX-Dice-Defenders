"""C19 Mender: healing plus, clock face, half clocks, plus shot, clock circle with pluses."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def plus(m, k=1.0):  # front plane
    a, b = 0.42 * k, 1.25 * k
    m.plate([(-a, -b), (a, -b), (a, -a), (b, -a), (b, a), (a, a), (a, b), (-a, b), (-a, a), (-b, a), (-b, -a), (-a, -a)], 0.5 * k, "mint", 0.12, None, 0.5)


def ticks(m, r, n, a0=0, a1=360, base=None, row="mint"):
    base = base or ROT(90, "X")
    m.at(base)
    m.hoop(r, 0.2, 0.12, row, 24 if a1 - a0 == 360 else 12, a0, a1, u=0.45)
    m.hoop(r, 0.2, -0.12, row, 24 if a1 - a0 == 360 else 12, a0, a1, u=0.45)
    for i in range(n + (a1 - a0 != 360)):
        m.at(base @ ROT(a0 + (a1 - a0) * i / n, "Z"))
        m.box((r - 0.42, 0, 0), (0.5 if i % 3 == 0 else 0.3, 0.14, 0.2), row, 0.6)


def clock(m):  # front plane with two hands
    ticks(m, 2.4, 12)
    m.at(ROT(-52, "Y"))
    m.slab([(-0.12, -0.05, 0), (0.12, -0.05, 0), (0.06, -0.05, 1.75), (-0.06, -0.05, 1.75)], 0.16, "mint", None, 0.65)
    m.at(ROT(30, "Y"))
    m.slab([(-0.14, -0.05, 0), (0.14, -0.05, 0), (0.08, -0.05, 1.2), (-0.08, -0.05, 1.2)], 0.16, "mint", None, 0.65)
    m.at(ROT(0, "Z"))
    m.gem((0, -0.1, 0), 0.26, 0.26, "white", 6)


def half(m):
    ticks(m, 2.3, 6, -80, 80)
    m.at(ROT(0, "Z"))
    m.slab([(0.15, 0, 0), (0.75, 0, 0.5), (0.75, 0, 0.18), (1.35, 0, 0.18), (1.35, 0, -0.18), (0.75, 0, -0.18), (0.75, 0, -0.5)], 0.24, "mint", None, 0.6)


def halfL(m):
    at = m.at
    m.at = lambda x: at(MIRROR @ x)
    half(m)
    m.at = at


def shot(m):  # to -Y
    m.at(MOVE(0, -0.5, 0))
    plus(m, 0.85)
    m.at(ROT(0, "Z"))
    for x, z in ((-0.7, 0), (0.7, 0), (0, 0.7), (0, -0.7)):
        m.spike((x, -0.2, z), (0, 1, 0), 0.16, 2.4, rows=("mint", "green"), n=3, lo=0.9)


def field(m):
    ticks(m, 4.3, 12, base=MOVE(0, 0, 0.12))
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        m.at(MOVE(4.2 * math.cos(a), 4.2 * math.sin(a), 1.5))
        plus(m, 0.62)
    m.at(ROT(0, "Z"))


PROPS = {"MndPlus": plus, "MndClock": clock, "MndHalfR": half, "MndHalfL": halfL, "MndShot": shot, "MndField": field}
