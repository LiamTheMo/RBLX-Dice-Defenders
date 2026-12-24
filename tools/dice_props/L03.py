"""L03 Lunaris: pearl crescent, sapphire arc, full moon star, moon seal, moon dial, crescent fan, dark moon with crimson rim, crimson blade."""
from .kit import MOVE, ROT, V, math

FRONT, FLAT = ((1, 0, 0), (0, 0, 1)), ((1, 0, 0), (0, 1, 0))
PEARL, SAPH = ("lilac", "indigo"), ("ice", "aqua")


def crescent(m, r=3.2, w=1.5, rows=("white", "lilac"), c=(0, 0, 0)):  # opens to +x
    m.arc(r, 52, 308, w, rows, 0.55, 16, FRONT, c, lo=0.55, hi=1.0)


def moon(m):
    crescent(m)


def slip(m):  # sapphire sliver
    m.arc(1.6, 40, 300, 0.7, SAPH, 0.5, 11, FRONT, lo=0.3, hi=1.0)


def full(m):  # disc with a four-point star, front plane
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.35, "white"), (1.2, 0.33, "lilac"), (1.9, 0.26, "white"), (2.7, 0.1, "lilac"), (2.9, 0, "indigo"), (2.7, -0.15, "indigo"), (0, -0.2, "indigo")], 14, u=0.35)
    m.at(MOVE(0, 0.15, 0))
    m.star(4, 4.6, 0.6, 0.6, "white", "ice")
    m.star(4, 3.6, 0.55, 0.5, "ice", "aqua", 45)
    m.at(ROT(0, "Z"))


def seal(m):  # floor ring with four diamonds
    m.hoop(3.4, 0.22, 0.16, "ice", 30, u=0.4)
    m.hoop(2.9, 0.1, 0.1, "aqua", 26, u=0.5)
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.slab([(0, -4.3, 0.1), (0.36, -3.4, 0.1), (0, -2.6, 0.1), (-0.36, -3.4, 0.1)], 0.2, "white", "ice", 0.45)
    m.at(ROT(0, "Z"))


def dial(m):  # ring with a crescent inside, front plane
    m.at(ROT(90, "X"))
    m.hoop(2.1, 0.24, 0.18, "ice", 26, z=-0.09, u=0.5)
    m.at(ROT(0, "Z"))
    crescent(m, 1.15, 0.75, c=(-0.1, 0, 0))
    for i in range(8):
        a = math.radians(45 * i)
        m.gem((2.0 * math.cos(a), 0, 2.0 * math.sin(a)), 0.2 if i % 2 else 0.3, 0.32 if i % 2 else 0.6, "white" if i % 2 == 0 else "aqua")


def fan(m):  # growing crescents, one after the other to -Y
    for i in range(5):
        k = 0.4 + 0.27 * i
        m.at(MOVE(0, -0.9 - 1.15 * i, 0) @ ROT(-90, "Z"))
        m.arc(2.2 * k, 118, 242, 0.85 * k, ("white", "ice") if i % 2 else ("white", "lilac"), 0.5, 8, FRONT, lo=0.5, hi=1.0)
    m.at(ROT(0, "Z"))


def dark(m):  # eclipse
    m.orb((0, 0, 0), 2.6, "void", 1, u=0.45, k=0.5)
    m.arc(2.95, -100, 70, 0.7, ("hot", "red"), 0.6, 14, FRONT, lo=0.4, hi=1.0)
    m.arc(3.05, 100, 220, 0.25, ("red", "crimson"), 0.6, 9, FRONT, lo=0.3, hi=0.9)


def blade(m):  # crimson crescent falling point first, with its streak
    m.arc(1.5, 170, 350, 0.75, ("hot", "red"), 0.5, 10, FRONT, (0, 0, 0), lo=0.4, hi=1.0, peak=0.6)
    for x, h in ((-0.3, 2.8), (0.2, 3.6), (0.7, 2.2)):
        m.ribbon([(x, 0, -0.6), (x, 0, h * 0.4), (x, 0, h)], [0.05, 0.2, 0], (0, -1, 0), 0.5, ("red", "crimson"), 0.9, 0.2)


PROPS = {"LunCrescent": moon, "LunSlip": slip, "LunFull": full, "LunSeal": seal, "LunDial": dial, "LunFan": fan, "LunDark": dark, "LunBlade": blade}
