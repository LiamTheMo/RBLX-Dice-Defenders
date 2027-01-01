"""R06 Papilio: butterfly, two great wings, four-petal flower, petal ring, giant night flower."""
from .kit import MIRROR, MOVE, ROT, V, math


def wing(m, k=1.0):  # +X wing pair, front plane
    m.plate([(0.1 * k, 0), (0.9 * k, 1.9 * k), (2.5 * k, 2.4 * k), (2.3 * k, 0.9 * k), (0.9 * k, 0.05 * k)], 0.4 * k, "violet", 0.42, "pink", 0.55)
    m.plate([(0.1 * k, -0.05 * k), (1.1 * k, -0.15 * k), (1.9 * k, -0.9 * k), (1.4 * k, -1.9 * k), (0.5 * k, -1.2 * k)], 0.36 * k, "violet", 0.42, "magenta", 0.5)


def fly(m):  # butterfly, flat in the front plane
    for x in (0, 1):
        m.at(MIRROR if x else ROT(0, "Z"))
        wing(m, 0.62)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 0), 0.16, 1.0, "purple", 4, 0, 0.45)


def shot(m):  # butterfly lying flat, head to -Y
    m.at(ROT(90, "X"))
    for x in (0, 1):
        m.at(ROT(90, "X") @ (MIRROR if x else ROT(0, "Z")))
        m.at(ROT(90, "X") @ (MIRROR if x else ROT(0, "Z")) @ ROT(-20, "Z"))
        wing(m, 0.62)
    m.at(ROT(0, "Z"))
    m.spike((0, -1.2, 0), (0, 1, 0), 0.24, 3.4, rows=("purple", "violet"), n=4)


def wingR(m):
    wing(m, 1.5)


def wingL(m):
    m.at(MIRROR)
    wing(m, 1.5)


def petals(m):
    for i in range(8):
        a = math.tau * i / 8
        m.at(ROT(math.degrees(a), "Z") @ MOVE(2.9, 0, 0.5 * math.sin(i * 2.2)) @ ROT(65 + 20 * (i % 3), "Z"))
        m.ribbon([(-0.7, 0, 0), (-0.1, 0.12, 0.1), (0.8, 0, 0.3)], [0, 0.6, 0], (0, 0, 1), 0.4, ("pink", "violet"), 0.4, 0.95)
    m.at(ROT(0, "Z"))


def bloom(m):
    for i in range(6):
        m.at(ROT(60 * i, "Z"))
        m.ribbon([(0.5, 0, 0.1), (1.8, 0, 0.35), (3.3, 0, 0.5), (4.8, 0, 0.25)], [0.7, 2.3, 2.1, 0], (0, 0, 1), 0.2, ("violet", "purple"), 0.25, 0.8)
    m.at(ROT(30, "Z"))
    m.flower(6, 2.2, 1.1, ("pink", "magenta"), "sun", lift=0.6)


PROPS = {"PapFly": fly, "PapShot": shot, "PapWingR": wingR, "PapWingL": wingL, "PapFlower": lambda m: m.flower(4, 1.5, 1.15, ("pink", "violet"), "sun", (0, -1, 0), 0.25), "PapPetals": petals, "PapBloom": bloom}
