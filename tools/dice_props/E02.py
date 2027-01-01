"""E02 Effigy: sun halo, praying hands, stone slabs, gold-edged shard, stone palm, mandala, coin, judgement mark, pillar."""
from .kit import MIRROR, MOVE, ROT, V, math


def halo(m):  # front plane
    m.at(ROT(90, "X"))
    m.hoop(2.5, 0.3, 0.22, "sun", 28, z=-0.11, u=0.5)
    m.around(12, lambda i: m.slab([(2.7, -0.2, 0), (2.7, 0.2, 0), (3.9 if i % 3 == 0 else 3.3, 0, 0)], 0.2, "sun", "gold", 0.5), ROT(90, "X"))


def pray(m, k=1.0):  # two palms together, narrow side to the viewer
    for s in (-1, 1):
        m.at(MOVE(0, 0, -1.6) @ ROT(-90 * s, "Z") @ MOVE(0, 0.36, 0) @ ROT(4, "X"))
        m.hand("stone", 0, 1.5, "sun", 0.5, 12)
    m.at(ROT(0, "Z"))


def side(f):  # praying hand of one side, leaning in over the die
    def d(m):
        m.at((MIRROR if f else ROT(0, "Z")) @ MOVE(1.9, 0, -0.4) @ ROT(-38, "Y") @ ROT(90, "Z"))
        m.hand("stone", 4, 2, "sun", 0.5, 15)
        m.at(ROT(0, "Z"))
    return d


def slabs(m):  # broken stones round a gold light
    m.cracks(1.2, 4.2, 9, "sun", 0.4, 0.05)
    for i in range(9):
        a = math.tau * i / 9
        r = 2.9 + 0.5 * (i % 2)
        m.at(ROT(math.degrees(a), "Z") @ MOVE(r, 0, 0.55) @ ROT(18 + 14 * (i % 3), "Y") @ ROT(20 * i, "Z"))
        m.box((0, 0, 0), (1.1 + 0.3 * (i % 2), 1.4, 1.2 + 0.3 * (i % 3)), "stone", 0.45, chamfer=0.16)
    m.at(ROT(0, "Z"))


def shard(m):  # front = -Y
    m.at(ROT(90, "X"))
    m.gem((0, 0, 0.3), 0.5, 1.6, "stone", 5, u=0.4)
    for s in (-1, 1):
        m.slab([(s * 0.15, 0, 1.2), (s * 0.95, 0, -0.9), (s * 0.55, 0, -1.0), (s * 0.15, 0, 0.1)], 0.24, "sun", "gold", 0.5)
    m.at(ROT(0, "Z"))


def palm(m):  # pressing down: palm faces the floor (z = 0), fingers to the viewer
    m.at(MOVE(0, 1.9, 0.4) @ ROT(90, "X"))
    m.hand("stone", 5, 5, "sun", 0.52, 30)
    m.at(ROT(0, "Z"))


def mandala(m):
    m.hoop(3.4, 0.16, 0.12, "sun", 30, u=0.35)
    m.hoop(2.9, 0.1, 0.1, "gold", 26, u=0.4)
    m.hoop(1.1, 0.14, 0.12, "sun", 16, u=0.35)

    def petal(i):
        m.ribbon([(1.1, 0, 0.06), (1.9, 0.5, 0.06), (2.8, 0, 0.06)], [0.05, 0.18, 0.05], (0, 0, 1), 0.6, ("sun", "gold"), 0.5, 0.8)
        m.ribbon([(1.1, 0, 0.06), (1.9, -0.5, 0.06), (2.8, 0, 0.06)], [0.05, 0.18, 0.05], (0, 0, 1), 0.6, ("sun", "gold"), 0.5, 0.8)
        if i % 2 == 0:
            m.slab([(3.5, 0, 0.08), (4.0, 0.32, 0.08), (4.7, 0, 0.08), (4.0, -0.32, 0.08)], 0.16, "gold", "sun", 0.35)
    m.around(8, petal)


def coin(m):  # front plane
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.12, "gold"), (0.62, 0.12, "sun"), (0.72, 0.2, "sun"), (0.95, 0.16, "sun"), (0.95, -0.16, "sun"), (0.72, -0.2, "sun"), (0.62, -0.12, "gold"), (0, -0.12, "gold")], 10, u=0.5)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 0), 0.24, 0.45, "bone")


def mark(m):  # cross-hair of judgement, front plane
    m.at(ROT(90, "X"))
    m.hoop(1.3, 0.18, 0.16, "sun", 20, z=-0.08, u=0.5)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 0), 0.32, 0.95, "gold")
    for i in range(4):
        m.at(ROT(90 * i, "Y"))
        m.plate([(0, 2.2), (0.26, 1.5), (0, 0.95), (-0.26, 1.5)], 0.3, "sun")
    m.at(ROT(0, "Z"))


def pillar(m):  # leaning obelisk with a gold chevron
    m.lathe([(0, 5.6, "stone"), (0.75, 4.7, "stone"), (0.95, 0, "stone"), (0, 0, "stone")], 4, turn=math.pi / 4, u=0.45)
    for s in (-1, 1):
        m.slab([(0, -0.66, 4.0), (s * 0.7, -0.62, 3.5), (s * 0.72, -0.62, 3.05), (0, -0.66, 3.5)], 0.24, "sun", None, 0.5)
    for i in range(5):
        a = math.tau * i / 5
        m.chunk((1.2 * math.cos(a), 1.2 * math.sin(a), 0.2), 0.42, "stone", i)


PROPS = {"EffHalo": halo, "EffPray": pray, "EffHandL": side(1), "EffHandR": side(0), "EffSlabs": slabs, "EffShard": shard, "EffPalm": palm, "EffMandala": mandala, "EffCoin": coin, "EffMark": mark, "EffPillar": pillar}
