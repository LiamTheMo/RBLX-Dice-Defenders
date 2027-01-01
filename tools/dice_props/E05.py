"""E05 Penance: chain garland with bells, chain arch, shackle halves, flail, great bell, sound rings, chain, slate slabs, absolution seal."""
from .kit import MIRROR, MOVE, ROT, V, math


def bell(m, k=1.0):  # mouth at z = 0, open below
    b = m.m.copy()
    m.at(b)
    s = lambda *p: [(r * k, z * k, row) for r, z, row in p]
    m.lathe(s((0, 3.3, "bone"), (0.65, 3.2, "bone"), (1.05, 2.6, "bone"), (1.25, 1.5, "bone"), (1.75, 0.45, "bone"), (2.05, 0, "bone"), (1.7, 0.03, "wood"), (1.0, 1.5, "wood"), (0, 2.4, "wood")), 10, u=0.42)
    m.lathe(s((1.2, 1.75, "wood"), (1.38, 1.7, "wood"), (1.48, 1.2, "wood"), (1.3, 1.15, "wood")), 10, u=0.5)
    m.orb((0, 0, 0.1 * k), 0.4 * k, "wood", 0, u=0.6)
    m.at(b @ MOVE(0, 0, 3.6 * k) @ ROT(90, "X"))
    m.hoop(0.38 * k, 0.16 * k, 0.16 * k, "bone", 10, z=-0.08 * k, u=0.5)
    m.at(b)


def garland(m):
    n = 28
    m.chain([(3.35 * math.cos(math.tau * i / n), 3.35 * math.sin(math.tau * i / n), 0.35 * math.cos(3 * math.tau * i / n)) for i in range(n + 1)], "stone", 1.35, 0.17, 0.66)
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 3 * 1.5
        m.at(MOVE(3.35 * math.cos(a), 3.35 * math.sin(a), -1.75) @ ROT(0, "Z"))
        bell(m, 0.4)
    m.at(ROT(0, "Z"))


def arch(m):  # chain arch, feet at z = 0
    p = [(3.4 * math.cos(math.pi * i / 16), 0, 6.6 * math.sin(math.pi * i / 16)) for i in range(17)]
    m.chain(p, "stone", 1.5, 0.2, 0.75)
    for s in (-1, 1):
        for i in range(4):
            m.chunk((s * 3.4 + 0.7 * math.cos(1.6 * i), 0.7 * math.sin(1.6 * i), 0.2), 0.55, "stone", i)
    m.at(MOVE(0, 0, 4.9))
    bell(m, 0.42)
    m.at(ROT(0, "Z"))


def shackle(f):
    def d(m):
        b = MIRROR if f else ROT(0, "Z")
        pts = [(2.2 * math.cos(math.radians(t)), 2.2 * math.sin(math.radians(t))) for t in range(-85, 86, 17)]
        m.at(b @ ROT(90, "X"))
        for p, q in zip(pts, pts[1:]):
            n = lambda a, r: (a[0] * r, a[1] * r)
            m.slab([(*n(p, 1), 0), (*n(p, 1.4), 0), (*n(q, 1.4), 0), (*n(q, 1), 0)], 1.5, "stone", "stone", 0.45)
        m.at(b)
        for z in (-1.2, 1.2):
            m.gem((2.65, 0, z), 0.42, 0.7, "bone")
        m.spike((3.0, 0, 0), (1, 0, 0), 0.55, 1.3, rows=("bone", "gold"), n=4)
        m.at(ROT(0, "Z"))
    return d


def flail(m):  # ball leads (-Y)
    m.orb((0, -0.6, 0), 0.95, "stone", 1, u=0.42)
    for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, -1, 0), (0.6, -0.6, 0.6), (-0.6, -0.6, 0.6), (0.6, -0.6, -0.6), (-0.6, -0.6, -0.6)):
        v = V(d).normalized()
        m.spike(V((0, -0.6, 0)) + v * 0.8, v, 0.28, 0.75, rows=("bone", "gold"), n=4)
    m.chain([(0, 0.4, 0), (0, 3.4, 0.2)], "stone", 0.8, 0.11, 0.42)


def rings(m):
    for i, r in enumerate((2.2, 3.3, 4.6)):
        m.hoop(r, 0.28 - 0.06 * i, 0.12, "sun", 28, u=0.32)
    for i in range(8):
        a = math.tau * i / 8
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 2.4 + V((0, 0, 0.2)), (d + V((0, 0, 0.7))).normalized(), 0.2, 1.9, rows=("gold", "bone"), n=4)


def chain(m):  # 9 studs along -Y from the origin
    m.chain([(0.5 * math.sin(i * 1.1), -i * 1.0, 0.15 * math.cos(i * 1.7)) for i in range(10)], "stone", 1.3, 0.18, 0.66)
    m.at(MOVE(0, -9.2, 0))
    m.gem((0, 0, 0), 0.45, 0.8, "bone")
    m.at(ROT(0, "Z"))


def slabs(m):
    m.hoop(2.5, 0.2, 0.12, "sun", 22, u=0.35)
    m.cracks(2.6, 4.6, 8, "sun", 0.3, 0.05, 4)
    for i in range(8):
        a = math.tau * i / 8
        m.at(ROT(math.degrees(a), "Z") @ MOVE(3.4 + 0.3 * (i % 2), 0, 0.7) @ ROT(24 + 10 * (i % 3), "Y"))
        m.slab([(0, -0.9, -1.0), (0, 0.8, -1.0), (0, 1.0, 0.5), (0, 0.2, 1.7 + 0.6 * (i % 2)), (0, -0.8, 1.0)], 0.7, "stone", None, 0.4)
    m.at(ROT(0, "Z"))


def seal(m):
    for r, w in ((4.3, 0.24), (3.7, 0.12), (1.9, 0.16)):
        m.hoop(r, w, 0.12, "sun", 32, u=0.32)
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.slab([(0, 0.35, 0.09), (0.35, 0, 0.09), (0, -3.6, 0.09), (-0.35, 0, 0.09)], 0.16, "bone", "gold", 0.3)
        m.slab([(0.35, -4.7, 0.09), (0, -4.2, 0.09), (-0.35, -4.7, 0.09), (0, -5.3, 0.09)], 0.16, "gold", None, 0.3)
        m.at(ROT(90 * i + 45, "Z") @ MOVE(0, -4.4, 0.7) @ ROT(35, "Z") @ ROT(30, "Y"))
        m.link(1.7, "stone", 0.2, 0.9)
    m.at(ROT(0, "Z"))


PROPS = {"PenGarland": garland, "PenArch": arch, "PenShackL": shackle(1), "PenShackR": shackle(0), "PenFlail": flail, "PenBell": bell, "PenRings": rings, "PenChain": chain, "PenSlabs": slabs, "PenSeal": seal}
