"""M09 Sevensplit: wide blunt cleaver in spotted cloth, gold measuring bars with ten ticks and a diamond at seven, a cut block, closing-time clock, falling concrete, a measured floor grid."""
from .kit import MOVE, ROT, V, Matrix, math

GOLD = ("gold", "sun")


def sword(m):  # guard at the origin, blade along +Z, flat side to the viewer, 4.6 long
    m.plate([(-0.62, 0.15), (0.62, 0.15), (0.78, 3.3), (0.62, 4.0), (-0.7, 4.6), (-0.74, 3.2)], 0.42, "slate", 0.2, "steel", 0.55)
    for i, (z, t) in enumerate(((0.55, 12), (1.2, -14), (1.85, 13), (2.5, -12))):  # cloth bands
        m.at(MOVE(0.02, 0, z) @ ROT(t, "Y"))
        m.box((0, 0, 0), (1.62, 0.62, 0.52), "bone", 0.62, chamfer=0.12)
        for j in range(3):
            for s in (-1, 1):
                x = -0.5 + 0.5 * j + 0.12 * (i % 2)
                m.box((x, s * 0.31, 0.08 * (-1) ** (i + j)), (0.2, 0.08, 0.17), "coal", 0.5)
    m.at(Matrix())
    m.ribbon([(0.6, 0.1, 2.5), (1.1, 0.15, 2.0), (1.0, 0.2, 1.3), (1.5, 0.2, 0.7)], [0.3, 0.42, 0.4, 0.5], (0, -1, 0), 0.12, ("bone", "paper"), 0.9, 0.55)
    m.box((0, 0, 0), (1.75, 0.55, 0.3), "gold", 0.55, chamfer=0.2)
    m.box((0, 0, -0.75), (0.3, 0.3, 1.3), "navy", 0.6, chamfer=0.15)
    for z in (-0.35, -0.75, -1.15):
        m.box((0, 0, z), (0.36, 0.36, 0.14), "bone", 0.55)
    m.box((0, 0, -1.5), (0.55, 0.45, 0.34), "gold", 0.6, chamfer=0.25)


def diamond(m, c=(0, 0, 0), r=0.55):
    m.gem(c, r, r * 1.7, "sun", u=0.7)


def ring(m):  # measuring bar bent round the die, foot at the origin
    m.hoop(4.0, 0.5, 0.26, "gold", 40, u=0.62)
    for i in range(10):
        m.at(ROT(36 * i, "Z") @ MOVE(3.75, 0, 0.25))
        if i == 7:
            diamond(m, (0, 0, 0.75), 0.42)
        else:
            m.box((0, 0, 0.3), (0.24, 0.3, 0.62), "gold", 0.66, chamfer=0.15)
    m.at(Matrix())


def piece(m, a, b):  # part of the ten-tick bar along X between ticks a and b (one unit = one stud, centred on 5)
    m.box(((a + b) / 2 - 5, 0, 0), (b - a, 0.5, 0.42), "gold", 0.6, chamfer=0.15)
    for i in range(a, b + 1):
        if i != 7:
            m.box((i - 5 + (0.12 if i == a else -0.12 if i == b else 0), 0, 0.48), (0.2, 0.32, 0.6 if i % 5 else 0.85), "sun", 0.6)


def bar(m):
    piece(m, 0, 10)
    diamond(m, (2, 0, 0.75), 0.5)


def long(m):
    piece(m, 0, 7)


def short(m):
    piece(m, 7, 10)


def mark(m):  # diamond with four rays hanging over a marked enemy
    diamond(m, (0, 0, 0), 0.62)
    for i in range(4):
        m.at(ROT(90 * i + 45, "Y"))
        m.spike((0, 0, 0.75), (0, 0, 1), 0.16, 0.95, (0, 0, 0), GOLD, 4, 0.6)
    m.at(Matrix())


def cut_long(m):  # seven tenths of a cut block
    m.plate([(-1.2, 0), (0.95, 0), (0.55, 3.4), (-1.2, 3.4)], 2.2, "slate", 0.1, "stone", 0.5)
    m.slab([(1.0, -1.1, 0), (1.0, 1.1, 0), (0.6, 1.1, 3.4), (0.6, -1.1, 3.4)], 0.1, "sun", None, 0.7)


def cut_short(m):
    m.plate([(-0.5, 0), (0.6, 0), (0.6, 2.0), (-0.75, 2.0)], 2.2, "slate", 0.1, "stone", 0.5)
    m.slab([(-0.55, -1.1, 0), (-0.55, 1.1, 0), (-0.8, 1.1, 2.0), (-0.8, -1.1, 2.0)], 0.1, "sun", None, 0.7)


def slash(m):  # straight measured cut in the front plane
    d, n = V((0.5, 0, -0.866)), V((0.866, 0, 0.5))
    m.ribbon([d * -4.2, d * -1.4 + n * 0.1, d * 1.6 + n * 0.1, d * 4.2], [0, 0.62, 0.55, 0], (0, -1, 0), 0.4, ("white", "gold"), 0.8, 1.0)
    for i in range(6):
        s = 1 if i % 2 else -1
        q = d * (-1.8 + 0.8 * i)
        m.ribbon([q + n * s * 0.5, q + n * s * 1.2 - d * 0.2, q + n * s * (1.9 + 0.3 * (i % 3)) - d * 0.5], [0, 0.26, 0], (0, -1, 0), 0.2, GOLD, 1.0, 0.5)


def clock(m):  # wall clock facing the viewer, centre at the origin; the hands stand past six
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.2, "navy"), (3.0, 0.2, "navy"), (3.1, 0.42, "gold"), (3.5, 0.42, "gold"), (3.7, 0.1, "gold"), (3.7, -0.2, "brass"), (0, -0.3, "slate")], 24, u=0.5)
    m.at(Matrix())
    for i in range(12):
        m.at(ROT(30 * i, "Y"))
        m.box((0, -0.3, 2.55), (0.24 if i % 3 else 0.38, 0.2, 0.55 if i % 3 else 0.8), "sun", 0.65)
    for a, L, w in ((196, 1.6, 0.42), (48, 2.3, 0.3)):
        m.at(ROT(a, "Y"))
        m.plate([(-w / 2, -0.3), (w / 2, -0.3), (w * 0.42, L * 0.75), (0, L), (-w * 0.42, L * 0.75)], 0.2, "paper", 0.2, "white", 0.6, y=-0.42)
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.62, "sun"), (0.28, 0.55, "gold"), (0.32, 0.3, "gold"), (0, 0.3, "gold")], 8, u=0.6)
    m.at(Matrix())


def rubble(m):  # broken concrete with steel bars, foot at the origin, about 5 wide
    for i, (x, y, z, r, t) in enumerate(((0, 0, 1.0, 1.7, 18), (-1.7, 0.5, 0.7, 1.15, -34), (1.6, -0.4, 0.75, 1.25, 40), (0.4, 1.3, 0.5, 1.0, -15), (-0.6, -1.3, 0.45, 0.95, 25))):
        m.at(MOVE(x, y, z) @ ROT(t, "Y") @ ROT(t * 0.7, "X") @ ROT(50 * i, "Z"))
        m.slab([(r * math.cos(math.tau * j / 6) * (1 if j % 2 else 0.8), r * math.sin(math.tau * j / 6), 0) for j in range(6)], 0.75, "stone", "slate", 0.55)
        if i < 3:
            for k in (-0.35, 0.2):
                m.tube([(r * 0.3, k * r, 0), (r * 1.25, k * r, 0.1), (r * 1.55, k * r + 0.1, 0.55)], [0.09, 0.09, 0.07], lambda t, q: m.g("copper", 0.4 + 0.1 * q), 4)
    m.at(Matrix())
    for i in range(6):
        a = math.tau * i / 6 + 0.4
        m.chunk((2.7 * math.cos(a), 2.3 * math.sin(a), 0.25), 0.36, "stone", i, 0.5)


def grid(m):  # gold measuring lines on the floor, 14 across
    for i in range(5):
        p = -5.6 + 2.8 * i
        for q in (Matrix(), ROT(90, "Z")):
            m.at(q)
            m.box((0, p, 0.06), (14, 0.22, 0.14), "gold", 0.62)
    m.at(Matrix())
    for x, y in ((-2.8, -2.8), (2.8, 0), (-5.6, 2.8), (0, 5.6), (5.6, -5.6), (0, 0)):
        m.gem((x, y, 0.6), 0.36, 0.6, "sun", u=0.7)


def split(m):  # floor broken open along X under the great cut
    m.ribbon([(-8, 0, 0.08), (-3, 0.25, 0.08), (2, -0.2, 0.08), (8, 0, 0.08)], [0, 1.0, 1.3, 0], (0, 0, 1), 0.25, ("sun", "white"), 0.9, 0.9)
    for i in range(10):
        s = 1 if i % 2 else -1
        x = -6.4 + 1.42 * i
        m.at(MOVE(x, s * 1.35, 0.45 + 0.2 * (i % 3)) @ ROT(s * 24, "X") @ ROT(9 * math.sin(i * 2.3), "Y"))
        m.slab([(-0.95, -0.8, 0), (0.85, -0.95, 0), (1.0, 0.7, 0), (-0.7, 0.95, 0)], 0.62, "stone", "slate", 0.5)
    m.at(Matrix())


PROPS = {"SevSword": sword, "SevRing": ring, "SevBar": bar, "SevLong": long, "SevShort": short, "SevMark": mark, "SevCutA": cut_long, "SevCutB": cut_short, "SevSlash": slash, "SevClock": clock, "SevRubble": rubble, "SevGrid": grid, "SevSplit": split}
