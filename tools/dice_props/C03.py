"""C03 Mauler: frost hammer, ice chunk, ice cracks, row of ice spikes."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def hammer(m):  # head at the origin, handle down
    m.box((0, 0, 0), (1.7, 1.25, 1.25), "navy", 0.72, chamfer=0.1)
    for s in (-1, 1):
        m.box((1.3 * s, 0, 0), (0.95, 1.6, 1.6), "ice", 0.5, chamfer=0.24)
        m.box((0.78 * s, 0, 0), (0.18, 1.4, 1.4), "aqua", 0.6, chamfer=0.12)
    m.tube([(0, 0, -0.5), (0, 0, -1.3), (0, 0, -2.1), (0, 0, -2.9)], [0.22, 0.26, 0.22, 0.26], lambda t, k: m.g("navy", 0.5 + 0.12 * (k % 3)), n=6)
    m.gem((0, 0, -3.1), 0.32, 0.4, "ice", 5)


def chunk(m):  # to -Y
    m.at(ROT(90, "X"))
    m.gem((0, 0, 0.5), 0.85, 1.15, "ice", 5, 0, 0.48)
    m.at(ROT(0, "Z"))
    for i in range(4):
        a = math.tau * i / 4 + 0.6
        m.spike((0.5 * math.cos(a), 0.3, 0.5 * math.sin(a)), (0.1 * math.cos(a), 1, 0.1 * math.sin(a)), 0.2, 1.5 + 0.5 * (i % 2), rows=("ice", "aqua"), n=4, lo=0.8)


def crack(m):
    m.cracks(0.6, 4.2, 7, "ice", w=0.42, seed=3)
    for i in range(9):
        a = math.tau * i / 9 + 0.2
        m.spike((1.7 * math.cos(a), 1.7 * math.sin(a), 0), V((0.45 * math.cos(a), 0.45 * math.sin(a), 1)).normalized(), 0.42, (2.2, 1.3, 1.8)[i % 3], rows=("ice", "aqua"), n=4, lo=0.2)


PROPS = {"MauHammer": hammer, "MauChunk": chunk, "MauCrack": crack}
