"""L08 Arbiter: eight-spoked wheel, floor wheel, jewels of the three lessons, ivory blade, ray crown, great wheel, golden sword pillar."""
from .kit import MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))


def wheel(m, base=None, r=2.2, k=1.0, jewel="green"):  # lies flat (XY) unless base stands it up
    b = base or ROT(0, "Z")
    m.at(b)
    m.hoop(r, 0.34 * k, 0.3 * k, "sun", 24, z=-0.15 * k, u=0.42)
    m.hoop(r * 0.76, 0.3 * k, 0.22 * k, "bone", 20, z=-0.1 * k, u=0.45)
    m.hoop(r * 0.42, 0.2 * k, 0.24 * k, "gold", 16, z=-0.1 * k, u=0.42)
    m.lathe([(0, 0.4 * k, jewel), (0.24 * k, 0.32 * k, jewel), (0.36 * k, 0.2 * k, "gold"), (0.5 * k, 0.1 * k, "gold"), (0.5 * k, -0.12 * k, "gold"), (0, -0.12 * k, "gold")], 8, u=0.45)

    def spoke(i):
        m.box((r * 0.7, 0, 0.02), (r * 0.85, 0.16 * k, 0.22 * k), "sun", 0.42)
        m.orb((r * 1.06, 0, 0), 0.26 * k, "sun", 0, u=0.45)
        if i in (3, 5):
            m.orb((r * 0.42, 0, 0.14 * k), 0.17 * k, "red", 0, u=0.45)
    m.around(8, spoke, b)


def upright(m):
    wheel(m, ROT(90, "X"))


def great(m):
    wheel(m, ROT(90, "X"), 4.2, 1.5, "red")


def floor(m):  # judgement seal
    m.hoop(3.9, 0.16, 0.12, "sun", 32, u=0.35)
    m.hoop(1.4, 0.16, 0.12, "sun", 20, u=0.35)
    def ray(i):
        m.box((2.6, 0, 0.05), (2.5, 0.12, 0.1), "sun", 0.4)
        m.slab([(3.5, 0, 0.08), (4.1, 0.3, 0.08), (5.0, 0, 0.08), (4.1, -0.3, 0.08)], 0.16, "gold", "sun", 0.35)
        m.hoop(0.32, 0.12, 0.12, "gold", 8, u=0.35)
    m.around(8, ray)


def jewel(row):  # cut stone in a gold mount
    def d(m):
        m.gem((0, 0, 0.3), 0.75, 1.15, row, 6, u=0.55)
        m.star(8, 1.5, 0.75, 0.3, "sun", "gold", y=0.35, c=(0, 0.3))
    return d


def crescent(m):  # ivory blade shot, front = -Y
    m.at(ROT(-90, "Z") @ ROT(90, "X"))
    m.arc(1.6, -75, 75, 0.85, ("white", "bone"), 0.4, 10, FRONT, (-0.9, 0, 0), lo=0.5, hi=1.0)
    m.arc(1.25, -62, 62, 0.35, ("sun", "gold"), 0.5, 8, FRONT, (-0.95, 0, 0), lo=0.4, hi=0.9)
    m.at(ROT(0, "Z"))


def shard(m):  # ivory blade, point down
    m.ribbon([(0, 0, 1.7), (0, 0, 0.9), (0, 0, -0.6), (0, 0, -1.9)], [0, 0.75, 0.55, 0], (0, -1, 0), 0.5, ("white", "bone"), 0.5, 1.0)
    m.plate([(-0.5, 0.9), (0.5, 0.9), (0.3, 0.55), (-0.3, 0.55)], 0.42, "sun")


def rays(m):  # eight gold darts round the wheel, front plane
    for i in range(8):
        m.at(ROT(45 * i, "Y"))
        L = 1.9 if i % 2 == 0 else 1.3
        m.plate([(0, 2.6 + L), (0.42, 3.0), (0, 2.4), (-0.42, 3.0)], 0.4, "sun", 0.35, "gold")
    m.at(ROT(0, "Z"))


def pillar(m):  # broad golden sword, point at the origin
    m.ribbon([(0, 0, 0), (0, 0, 1.3), (0, 0, 6.6)], [0, 2.0, 2.0], (0, -1, 0), 0.4, ("white", "bone"), 0.95, 0.5)
    for s in (-1, 1):
        m.box((s * 1.04, 0, 4.0), (0.2, 0.55, 5.2), "sun", 0.45)
    m.plate([(-1.9, 7.4), (0, 7.0), (1.9, 7.4), (1.5, 6.5), (0, 6.0), (-1.5, 6.5)], 1.0, "sun", 0.25, "gold")
    m.gem((0, -0.5, 6.7), 0.4, 0.5, "green")
    m.box((0, 0, 8.0), (0.5, 0.5, 1.5), "bone", 0.45, chamfer=0.1)
    m.orb((0, 0, 9.0), 0.5, "sun", 0)


PROPS = {"ArbWheel": wheel, "ArbUpright": upright, "ArbGreat": great, "ArbFloor": floor, "ArbGreen": jewel("lime"), "ArbBlue": jewel("aqua"), "ArbRed": jewel("red"), "ArbCrescent": crescent, "ArbShard": shard, "ArbRays": rays, "ArbPillar": pillar}
