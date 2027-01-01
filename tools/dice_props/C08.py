"""C08 Feral: red and blue triple claws, claw shot, crossed cut, storm of cuts."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

RED, BLU = ("red", "crimson"), ("aqua", "blue")


def cut(m, a, b, w, rows, bend=0.5, thick=0.3):  # curved slash a -> b in the front plane
    a, b = V(a), V(b)
    s = V((-(b - a).z, 0, (b - a).x)).normalized() * bend
    P = [a.lerp(b, t) + s * (4 * t * (1 - t)) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)]
    m.ribbon(P, [0, 0.6 * w, w, w, 0.6 * w, 0], (0, -1, 0), thick, rows, 0.35, 1.0)


def claw(m, rows):  # three cuts beside the die (+X)
    for i in range(3):
        cut(m, (0.75 * i - 0.7, 0, -1.6 + 0.2 * i), (0.75 * i - 0.2, 0, 1.6 + 0.2 * i), 0.5, rows, -0.7)


def shot(m):  # three claws to -Y
    for i in (-1, 0, 1):
        m.ribbon([(0.7 * i, 2.2, 0.2 * i), (0.85 * i, 0.4, 0.2 * i + 0.25), (0.6 * i, -1.9, 0.2 * i)], [0, 0.6, 0], (0, 0, 1), 0.3, RED, 0.3, 1.0)


def cross(m):
    cut(m, (-2.7, 0, 2.2), (2.7, 0, -2.2), 0.75, RED, 0.5)
    cut(m, (2.7, -0.2, 2.2), (-2.7, -0.2, -2.2), 0.75, BLU, -0.5)
    for x, z, r in ((-2.6, -0.4, BLU), (2.5, 0.6, RED), (0.6, 2.7, BLU)):
        cut(m, (x - 0.4, 0, z - 0.4), (x + 0.4, 0, z + 0.4), 0.2, r, 0.1)


def storm(m):
    for i in range(8):
        cut(m, (-3.6 + 0.9 * (i % 4), 0.7 * (i % 3) - 0.6, -2.2 + 0.9 * (i // 2) - 1.0), (-0.6 + 1.1 * (i % 4), 0.7 * (i % 3) - 0.6, 0.4 + 0.9 * (i // 2) - 1.0), 0.5, (RED, BLU)[i % 2], 0.4)


PROPS = {"FerClawR": lambda m: claw(m, RED), "FerClawB": lambda m: claw(m, BLU), "FerShot": shot, "FerCross": cross, "FerStorm": storm}
