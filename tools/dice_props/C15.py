"""C15 Shapeling: clay ball, clay cube, clay pyramid, clay shot, clay hammer, violet splat."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def ball(m):
    m.orb((0, 0, 0), 0.95, "teal", 1, u=0.5)


def cube(m):
    m.box((0, 0, 0), (1.5, 1.5, 1.5), "teal", 0.5, chamfer=0.12)


def pyramid(m):
    P = [(-0.95, -0.8, -0.8), (0.95, -0.8, -0.8), (0, 0.9, -0.8)]
    T = (0, 0, 1.0)
    for i in range(3):
        a, b = P[i], P[(i + 1) % 3]
        m.lit([a, b, T], "teal", ((a[0] + b[0]), (a[1] + b[1]), 0.3), 0.55)
    m.lit(P, "teal", (0, 0, -1), 0.4)


def shot(m):  # to -Y
    m.orb((0, -0.7, 0), 0.85, "teal", 1, u=0.55)
    for a in (90, 210, 330):
        t = math.radians(a)
        m.spike((0.5 * math.cos(t), -0.3, 0.5 * math.sin(t)), (0, 1, 0), 0.34, 2.6, rows=("teal",), n=4, lo=0.85)


def hammer(m):  # head at the origin, handle down
    m.at(ROT(90, "Y"))
    m.lathe([(0, 1.8, "teal"), (1.0, 1.7, "teal"), (1.25, 1.3, "teal"), (1.0, 0.7, "teal"), (0.9, 0, "teal"), (1.0, -0.7, "teal"), (1.25, -1.3, "teal"), (1.0, -1.7, "teal"), (0, -1.8, "teal")], 8, u=0.5)
    m.at(ROT(0, "Z"))
    m.tube([(0, 0, -0.6), (0, 0, -2.0), (0, 0, -3.6)], [0.3, 0.26, 0.4], lambda t, k: m.g("teal", 0.4 + 0.06 * k), n=6)


def splat(m):  # violet star on the floor
    n = 11
    m.slab([((3.4 if i % 2 else 1.7) * (1 + 0.12 * math.sin(i * 2.4)) * math.cos(math.tau * i / (2 * n)), (3.4 if i % 2 else 1.7) * (1 + 0.12 * math.sin(i * 2.4)) * math.sin(math.tau * i / (2 * n)), 0.08) for i in range(2 * n)], 0.16, "violet", "purple", 0.42, 0.2)


PROPS = {"ShaBall": ball, "ShaCube": cube, "ShaPyramid": pyramid, "ShaShot": shot, "ShaHammer": hammer, "ShaSplat": splat}
