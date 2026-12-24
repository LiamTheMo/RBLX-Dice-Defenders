"""C14 Lucky Cat: jade coin, golden bell, koban, golden paw, koban shower."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def jade(m):
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.12, "jade"), (0.85, 0.12, "jade"), (0.9, 0.24, "green"), (1.15, 0.22, "green"), (1.2, 0, "green"), (1.15, -0.22, "green"), (0.9, -0.24, "jade"), (0.85, -0.12, "jade"), (0, -0.12, "jade")], 12, u=0.55)
    m.at(ROT(0, "Z"))
    m.box((0, 0, 0), (0.62, 0.42, 0.62), "mint", 0.5)


def bell(m):
    m.orb((0, 0, 0), 0.95, "sun", 1, u=0.5)
    m.hoop(1.12, 0.3, 0.16, "gold", 14, z=0.02, u=0.55)
    m.hoop(1.12, 0.3, -0.16, "gold", 14, z=-0.02, u=0.45)
    m.box((0, -0.86, -0.55), (0.2, 0.3, 0.55), "dark", 0.4)
    m.at(MOVE(0, 0, 1.15) @ ROT(90, "X"))
    m.loop(0.26, 0.08, "gold", 8)
    m.at(ROT(0, "Z"))


def koban(m, k=1.0):  # oval gold plate, front plane
    n = 12
    P = [(0.95 * k * math.cos(math.tau * i / n), 1.5 * k * math.sin(math.tau * i / n)) for i in range(n)]
    m.plate(P, 0.42 * k, "sun", 0.16, "gold", 0.55)
    for z in (-0.5, 0, 0.5):
        m.box((0, 0, z * k), (0.75 * k, 0.5 * k, 0.16 * k), "ember", 0.72)


def shot(m):  # koban on edge to -Y
    m.at(MOVE(0, -0.4, 0) @ ROT(90, "X"))
    koban(m, 0.95)
    m.at(ROT(0, "Z"))
    for x in (-0.5, 0, 0.5):
        m.spike((x, 0.9, 0), (0, 1, 0), 0.14, 2.0 + 0.6 * (x == 0), rows=("sun",), n=3, lo=0.9)


def paw(m):  # cat paw, pads to the viewer
    m.plate([(-1.35, -0.9), (-1.2, 0.1), (-0.5, 0.75), (0.5, 0.75), (1.2, 0.1), (1.35, -0.9), (0.7, -1.4), (-0.7, -1.4)], 1.0, "sun", 0.3, "gold", 0.5)
    for x, z in ((-1.45, 0.95), (-0.55, 1.55), (0.55, 1.55), (1.45, 0.95)):
        m.orb((x, -0.05, z), 0.55, "sun", 1, sq=(1, 0.95, 1.15), u=0.55)


def rain(m):
    for i, (x, y, z) in enumerate(((-2.4, 0.4, 5.2), (0.2, -1.2, 6.2), (2.3, 0.6, 4.8), (-0.9, 1.6, 3.0), (1.3, -1.7, 2.6), (-2.6, -1.4, 1.8))):
        m.at(MOVE(x, y, z) @ ROT(37 * i, "Z") @ ROT(28 * (-1) ** i, "Y"))
        koban(m, 0.62)
        m.at(ROT(0, "Z"))
        m.spike((x, y, z + 0.9), (0, 0, 1), 0.08, 1.8, rows=("sun",), n=3, lo=0.8)


PROPS = {"CatJade": jade, "CatBell": bell, "CatKoban": koban, "CatShot": shot, "CatPaw": paw, "CatRain": rain}
