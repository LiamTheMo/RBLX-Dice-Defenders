"""L02 Warchant: tattered banner on horned poles, tusks, crossed clubs, coal comet, coal orb with fire crescents, war drum, tusk pyre, hellfire flower."""
from .kit import MIRROR, MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))
FIRE = ("orange", "ember")


def tusk(m, s=1.0):  # horn curving up and inwards (-x), foot at the origin, gold ring
    P = [(0, 0, 0), (0.7, 0, 0.9), (0.95, 0, 2.0), (0.6, 0, 3.1), (-0.35, 0, 4.0)]
    m.tube([V(p) * s for p in P], [0.8 * s, 0.72 * s, 0.56 * s, 0.34 * s, 0], lambda t, k: m.g("green" if 0.45 < t < 0.55 and k % 2 else "bone", 0.35 + 0.1 * k + 0.25 * t), 6)
    m.lathe([(0.6 * s, 0.55 * s, "gold"), (1.0 * s, 0.42 * s, "gold"), (1.02 * s, 0.05 * s, "brass"), (0.6 * s, -0.1 * s, "brass")], 8, u=0.45)


def tuskside(f):
    def d(m):
        m.at(MIRROR if f else ROT(0, "Z"))
        tusk(m)
        m.at(ROT(0, "Z"))
    return d


def banner(m):  # foot on the floor, stands behind the die
    for s in (-1, 1):
        m.tube([(s * 2.6, 0, 0), (s * 2.5, 0, 5.2)], [0.2, 0.17], lambda t, k: m.g("wood", 0.3 + 0.12 * k), 6)
        m.at((ROT(0, "Z") if s > 0 else MIRROR) @ MOVE(2.9, 0, 5.05) @ ROT(48, "Y"))
        tusk(m, 0.46)
        m.at(ROT(0, "Z"))
    m.tube([(-3.1, 0, 5.05), (3.1, 0, 5.05)], [0.22, 0.22], lambda t, k: m.g("wood", 0.35 + 0.12 * k), 6)
    X = [-2.2, -1.3, -0.4, 0.5, 1.4, 2.2]
    for i in range(5):
        a, b = X[i], X[i + 1]
        z = (1.3, 2.3, 0.9, 2.0, 1.2)[i]
        y = 0.18 * (1 if i % 2 else -1)
        m.slab([(a, 0, 5.0), (b, 0, 5.0), (b, y, 2.9), ((a + b) / 2 + 0.2, y, z), (a, -y, 2.7)], 0.14, "orange", "ember", 0.5 - 0.08 * (i % 2))
    m.gem((0, 0, 5.95), 0.3, 0.45, "fire")
    m.flame((0, 0, 5.4), 1.6, 0.7, 0.2, ("sun", "fire"))


def clubs(m):  # two bone clubs crossed in the front plane
    for s in (-1, 1):
        m.at((ROT(0, "Z") if s > 0 else MIRROR) @ MOVE(0, -0.2 * s, 0) @ ROT(48, "Y"))
        m.tube([(0, 0, -2.6), (0, 0, 0.6)], [0.24, 0.26], lambda t, k: m.g("wood", 0.35 + 0.12 * k), 6)
        m.lathe([(0, 3.0, "coal"), (0.75, 2.8, "coal"), (0.95, 2.0, "gold"), (0.9, 1.75, "coal"), (0.6, 0.7, "gold"), (0.5, 0.45, "wood"), (0, 0.4, "wood")], 7, u=0.5)
        m.lathe([(0, -2.4, "bone"), (0.42, -2.6, "bone"), (0.42, -2.95, "bone"), (0, -3.1, "bone")], 6, u=0.5)
        for t in (0, 120, 240):
            b = (ROT(0, "Z") if s > 0 else MIRROR) @ MOVE(0, -0.2 * s, 0) @ ROT(48, "Y") @ ROT(t, "Z")
            m.at(b)
            m.spike((0.75, 0, 2.35), V((1, 0, 0.35)).normalized(), 0.26, 0.8, rows=("bone", "white"), n=4)
    m.at(ROT(0, "Z"))


def coal(m, c, r):
    m.chunk(c, r, "coal", 3, 0.55)
    for i in range(6):
        a = i * 1.7
        d = V((math.cos(a) * math.cos(i), math.sin(a) * math.cos(i), math.sin(i)))
        m.ribbon([V(c) + d * r * 0.98 - d.orthogonal().normalized() * r * 0.4, V(c) + d * r * 1.03, V(c) + d * r * 0.98 + d.orthogonal().normalized() * r * 0.4], [0, 0.16, 0], d, 0.5, ("fire", "ember"), 0.7, 1.0)


def comet(m):  # front = -Y
    coal(m, (0, 0, 0), 0.8)
    for i in range(7):
        a = math.tau * i / 7
        c = V((0.55 * math.cos(a), 0.1, 0.55 * math.sin(a)))
        m.flame(c, 3.2 if i % 2 else 2.4, 0.8, 0.15, FIRE if i % 2 else ("sun", "fire"), (math.cos(a), 0, math.sin(a)), (0, 1, 0))


def orb(m):  # hanging coal star that drags fire in
    coal(m, (0, 0, 0), 1.25)
    for i in range(7):
        m.at(ROT(360 / 7 * i, "Z"))
        m.arc(3.6, 0, 75, 0.95, FIRE if i % 2 else ("sun", "fire"), 0.35, 8, FLAT, (0, 0, -0.25 * (i % 2)), grow=-1.9, peak=0.35, lo=0.15, hi=1.0)
    m.at(ROT(0, "Z"))


def drum(m):  # foot on the floor
    m.lathe([(0, 2.5, "bone"), (1.75, 2.5, "bone"), (1.95, 2.35, "gold"), (2.05, 1.95, "wood"), (2.25, 1.2, "wood"), (2.05, 0.35, "gold"), (1.95, 0.05, "gold"), (0, 0, "wood")], 12, u=0.42)
    for i in range(12):
        m.at(ROT(30 * i + 15, "Z"))
        m.slab([(2.12, -0.42, 1.8), (2.12, 0.42, 1.8), (2.12, 0, 0.55)], 0.2, "ember" if i % 2 else "green", None, 0.5)
    for i in range(4):
        m.at(ROT(90 * i + 45, "Z") @ MOVE(1.95, 0, 2.2))
        tusk(m, 0.36)
    m.at(ROT(0, "Z"))


def pyre(m):  # twisting fire column in a ring of tusks
    for i in range(6):
        a0 = math.tau * i / 6
        path = [(1.3 * (1 - 0.16 * j) * math.cos(a0 + 0.5 * j), 1.3 * (1 - 0.16 * j) * math.sin(a0 + 0.5 * j), 1.25 * j) for j in range(6)]
        m.ribbon(path, [0.9, 1.5, 1.35, 1.1, 0.75, 0], (math.cos(a0), math.sin(a0), 0.2), 0.35, FIRE if i % 2 else ("sun", "fire"), 0.1, 1.0)
    for i in range(6):
        m.at(ROT(60 * i, "Z") @ MOVE(2.5, 0, 0))
        tusk(m, 0.42)
    m.at(ROT(0, "Z"))
    m.hoop(3.2, 0.24, 0.16, "ember", 24, u=0.45)


def burst(m):  # hellfire flower, flat on the floor
    for ring, (n, r, w, h, rows) in enumerate(((11, 5.0, 1.2, 0.5, FIRE), (9, 3.7, 1.1, 1.4, ("fire", "ember")), (6, 2.2, 0.9, 2.6, ("sun", "fire")))):
        for i in range(n):
            a = math.tau * (i + 0.4 * ring) / n
            k = 0.82 + 0.18 * math.sin(i * 2.6)
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            m.leaf(d * 0.4, d * r * k + s * 0.5 + V((0, 0, h)), s, w, (0, 0, 0.35), rows, 0.25, 0.95, 0.2)


PROPS = {"WarBanner": banner, "WarTuskL": tuskside(0), "WarTuskR": tuskside(1), "WarClubs": clubs, "WarComet": comet, "WarOrb": orb, "WarDrum": drum, "WarPyre": pyre, "WarBurst": burst}
