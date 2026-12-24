"""R15 Clapswap: golden gloves, clap ring shot, swap arrows, clap waves, clap star."""
from .kit import MIRROR, MOVE, ROT, V, math


def glove(m):  # +X hand, palm to -X, fingers up
    m.at(ROT(-90, "Z"))
    m.hand("sun", 5, 3, "ember", 0.42)


def gloveL(m):
    m.at(MIRROR @ ROT(-90, "Z"))
    m.hand("sun", 5, 3, "ember", 0.42)


def ring(m):  # to -Y
    m.at(MOVE(0, -0.6, 0) @ ROT(90, "X"))
    m.hoop(1.25, 0.34, 0.26, "sun", 18, u=0.5)
    m.hoop(1.25, 0.34, -0.26, "gold", 18, u=0.5)
    m.at(ROT(0, "Z"))
    for a in (90, 210, 330):
        t = math.radians(a)
        m.spike((1.05 * math.cos(t), -0.3, 1.05 * math.sin(t)), (0, 1, 0), 0.15, 2.8, rows=("sun",), n=3, lo=0.9)


def swap(m):  # two curved arrows chasing each other on the floor plane
    for k in (0, 180):
        m.at(ROT(k, "Z"))
        P = [(3.1 * math.cos(math.radians(a)), 3.1 * math.sin(math.radians(a)), 0.3 + 0.9 * math.sin(math.radians((a - 10) * 1.3))) for a in range(10, 126, 19)]
        m.ribbon(P, [0.3, 0.5, 0.65, 0.75, 0.8, 0.8, 0.8], (0, 0, 1), 0.3, ("sun", "gold"), 0.4, 0.75)
        e, d = V(P[-1]), (V(P[-1]) - V(P[-2])).normalized()
        s = V((d.y, -d.x, 0)).normalized()
        m.slab([e - d * 0.1 + s * 1.0, e + d * 1.6, e - d * 0.1 - s * 1.0], 0.32, "sun", "gold", 0.45)
    m.at(ROT(0, "Z"))


def waves(m):
    for i, r in enumerate((2.0, 3.0, 4.0)):
        m.hoop(r, 0.2, 0.14, "sun", 26, 20 * i, 20 * i + 320, z=0.02, u=0.4)
    for i in range(8):
        a = math.tau * i / 8 + 0.2
        m.spike((1.0 * math.cos(a), 1.0 * math.sin(a), 0.1), V((math.cos(a), math.sin(a), 0.6)).normalized(), 0.16, 1.3, rows=("sun",), n=3, lo=0.5)


PROPS = {"ClpHandR": glove, "ClpHandL": gloveL, "ClpRing": ring, "ClpSwap": swap, "ClpWaves": waves, "ClpStar": lambda m: m.star(10, 2.4, 0.9, 0.5, "sun", "yellow", u=0.5)}
