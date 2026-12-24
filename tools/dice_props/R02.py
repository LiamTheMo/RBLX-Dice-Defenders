"""R02 Bounty: coin, chest base and lid, open treasure chest, coin fountain, coin spill."""
from .kit import MOVE, ROT, V, math


def base(m, z=0.0):  # box 3.2 x 2 x 1.4 on z
    m.box((0, 0, z + 0.7), (3.0, 1.9, 1.4), "purple", 0.38)
    for x in (-1.5, 1.5):
        for y in (-0.95, 0.95):
            m.box((x, y, z + 0.7), (0.34, 0.34, 1.5), "gold", 0.5)
    for y in (-0.98, 0.98):
        m.box((0, y, z + 1.38), (3.2, 0.26, 0.28), "gold", 0.55)
        m.box((0, y, z + 0.1), (3.2, 0.26, 0.24), "gold", 0.5)
    for x in (-1.5, 1.5):
        m.box((x, 0, z + 1.38), (0.28, 2.0, 0.28), "gold", 0.55)


def lid(m):  # half barrel, hinge edge at the back of z = 0
    A = [math.radians(a) for a in (0, 36, 72, 108, 144, 180)]
    P = [(1.05 * math.cos(a), 0.95 * math.sin(a)) for a in A]
    for x0, x1, k, row in ((-1.5, 1.5, 1, "purple"), (-1.75, -1.3, 1.09, "gold"), (1.3, 1.75, 1.09, "gold"), (-0.2, 0.2, 1.06, "gold")):
        for (y, z), (v, w) in zip(P, P[1:]):
            m.lit([(x0, y * k, z * k), (x1, y * k, z * k), (x1, v * k, w * k), (x0, v * k, w * k)], row, (0, y + v, z + w), 0.48)
        for x, s in ((x0, -1), (x1, 1)):
            m.lit([(x, y * k, z * k) for y, z in P], row, (s, 0, 0), 0.45)
        m.lit([(x0, 1.05 * k, 0), (x1, 1.05 * k, 0), (x1, -1.05 * k, 0), (x0, -1.05 * k, 0)], row, (0, 0, -1), 0.4)
    m.box((0, -1.1, 0.05), (0.6, 0.25, 0.7), "gold", 0.6)
    m.box((0, -1.24, 0), (0.18, 0.06, 0.3), "dark", 0.3)


def heap(m, pts, r=0.42):
    for i, (x, y, z) in enumerate(pts):
        m.at(MOVE(x, y, z) @ ROT(i * 53, "Z") @ ROT(25 + 40 * (i % 3), "X"))
        m.lathe([(0, 0.09, "sun"), (r * 0.7, 0.07, "gold"), (r, 0.09, "gold"), (r, -0.09, "gold"), (0, -0.09, "gold")], 8, u=0.5)
    m.at(ROT(0, "Z"))


def chest(m):
    base(m)
    m.at(MOVE(0, 1.0, 1.5) @ ROT(-68, "X") @ MOVE(0, -1.05, 0))
    lid(m)
    m.at(ROT(0, "Z"))
    heap(m, [(0.9 * math.cos(i * 2.4) * (i % 3) * 0.6, 0.35 * math.sin(i * 2.4) * (i % 3), 1.55 + 0.12 * (i % 4)) for i in range(11)])


def spill(m):  # river of coins to -Y
    heap(m, [((0.35 + 0.13 * i) * math.sin(i * 2.1), -0.35 * i, 0.12 + 0.1 * (i % 3)) for i in range(15)], 0.5)


def fountain(m):
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), 0.7 * math.sin(a), 0))
        m.ribbon([d * 0.2, d * 0.5 + V((0, 0, 1.6)), d * 1.2 + V((0, 0, 2.7)), d * 2.0 + V((0, 0, 3.0))], [0.3, 0.26, 0.16, 0], (d.y, -d.x, 0), 0.5, ("sun", "gold"), 0.95, 0.5)
    heap(m, [(2.1 * math.cos(math.tau * i / 6), 1.5 * math.sin(math.tau * i / 6), 3.0 + 0.5 * (i % 2)) for i in range(6)] + [(0.4, 0, 4.0), (-0.5, 0.2, 3.4)], 0.5)


PROPS = {"BtyCoin": lambda m: m.coin(0.95), "BtyLid": lid, "BtyBase": base, "BtyChest": chest, "BtySpill": spill, "BtyFountain": fountain}
