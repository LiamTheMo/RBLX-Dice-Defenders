"""C20 Poppet: iron nail, nails on a thread ring, crossed nails, wooden hammer, bound nail."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def nail(m, k=1.0):  # tip to -Z, head on top, about 3.6 tall, tip at the origin
    m.tube([(0, 0, 0), (0, 0, 0.8 * k), (0, 0, 3.1 * k)], [0, 0.2 * k, 0.26 * k], lambda t, i: m.g("steel", 0.4 + 0.1 * i), n=6)
    m.lathe([(0, 3.55 * k, "steel"), (0.55 * k, 3.5 * k, "steel"), (0.72 * k, 3.3 * k, "steel"), (0.6 * k, 3.05 * k, "iron"), (0, 3.0 * k, "iron")], 8, u=0.55)


def wrap(m, z0, z1, r, n=3):
    for i in range(n):
        z = z0 + (z1 - z0) * i / max(1, n - 1)
        m.tube([(r * math.cos(math.tau * j / 8), r * math.sin(math.tau * j / 8), z + 0.1 * math.sin(math.tau * j / 8)) for j in range(9)], [0.1] * 9, lambda t, k: m.g("rose", 0.35 + 0.08 * k), n=4)


def ring(m):
    m.loop(3.5, 0.1, "rose", 24, 0.4)
    for i in range(3):
        m.at(ROT(120 * i + 30, "Z") @ MOVE(3.5, 0, -1.5))
        nail(m, 0.72)
    m.at(ROT(0, "Z"))


def side(m):  # one of two crossing nails, leaning over the middle (+X head)
    m.at(ROT(38, "Y") @ MOVE(0, 0, -1.9))
    nail(m, 1.05)
    wrap(m, 1.75, 2.15, 0.36, 2)
    m.at(ROT(0, "Z"))


def sideL(m):
    at = m.at
    m.at = lambda x: at(MIRROR @ x)
    side(m)
    m.at = at


def shot(m):  # nail to -Y with thread tails
    m.at(MOVE(0, -2.2, 0) @ ROT(-90, "X"))
    nail(m, 0.85)
    m.at(ROT(0, "Z"))
    for s in (-1, 1):
        m.tube([(0, 0.2, 0), (0.45 * s, 1.0, 0.15), (0.15 * s, 1.8, 0), (0.6 * s, 2.7, 0.1)], [0.09, 0.09, 0.08, 0], lambda t, k: m.g("rose", 0.45), n=4)


def hammer(m):  # head at the origin, handle down
    m.box((0, 0, 0), (2.4, 1.3, 1.3), "wood", 0.72, chamfer=0.12)
    for x in (-0.95, 0.95):
        m.box((x, 0, 0), (0.22, 1.42, 1.42), "wood", 0.4, chamfer=0.1)
    m.tube([(0, 0, -0.5), (0, 0, -3.2)], [0.24, 0.28], lambda t, k: m.g("wood", 0.55 + 0.08 * (k % 3)), n=6)
    m.at(MOVE(0, 0, -2.6))
    wrap(m, 0, 0.5, 0.33, 3)
    m.at(ROT(0, "Z"))


def bound(m):  # nail standing on z = 0 with thread round it
    nail(m, 1.0)
    wrap(m, 1.0, 1.8, 0.4, 3)
    m.at(MOVE(0, 0, 0.5) @ ROT(9, "Y"))
    m.loop(2.4, 0.09, "rose", 20, 0.4)
    m.at(MOVE(0, 0, 1.2) @ ROT(-11, "Y"))
    m.loop(2.2, 0.09, "rose", 20, 0.4)
    m.at(ROT(0, "Z"))


PROPS = {"PopNail": nail, "PopRing": ring, "PopSideR": side, "PopSideL": sideL, "PopShot": shot, "PopHammer": hammer, "PopBound": bound}
