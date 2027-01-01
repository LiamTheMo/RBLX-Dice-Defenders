"""E04 Ardent: burning ring, flame flower, spinning flame arcs, fireball, lava pool, fire spiral, horned crest, flaming spear, nova."""
from .kit import MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))
F, E = ("sun", "fire"), ("fire", "ember")


def ring(m):
    m.hoop(3.1, 0.26, 0.2, "fire", 28, u=0.42)
    for i in range(5):
        a = math.tau * i / 5
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.flame(d * 3.0, 1.9, 0.85, 0.35, F, d)
        m.flame(d * 3.0 + s * 0.5, 1.2, 0.6, 0.35, E, d)


def flower(m):
    for ring_, (n, r, w, h, rows) in enumerate(((8, 5.0, 1.7, 0.3, E), (8, 3.7, 1.3, 0.7, F))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring_) / n
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            m.leaf(d * 0.6 + V((0, 0, 0.1)), d * r + V((0, 0, h)), s, w, (0, 0, 0.5), rows, 0.22, 0.95, 0.25)


def arcs(m):  # two chasing flame crescents in the front plane, tilted
    for q in (0, 180):
        m.at(ROT(q, "Y"))
        m.arc(3.0, 20, 165, 1.3, E, 0.5, 11, peak=0.7, lo=0.1, hi=0.9)
        m.arc(2.85, 45, 158, 0.65, F, 0.65, 9, peak=0.7, lo=0.5, hi=1.0)
        for t, L in ((60, 1.0), (95, 1.2), (130, 1.0)):
            a = math.radians(t)
            c = V((3.2 * math.cos(a), 0, 3.2 * math.sin(a)))
            m.flame(c, L, 0.5, 0.2, E, (0, -1, 0), V((math.cos(a) + 0.9 * math.sin(a), 0, math.sin(a) - 0.9 * math.cos(a))))
    m.at(ROT(0, "Z"))


def ball(m):  # front = -Y
    m.orb((0, 0, 0), 0.8, "sun", 1, u=0.5)
    for i in range(8):
        a = math.tau * i / 8
        m.flame((0.5 * math.cos(a), 0, 0.5 * math.sin(a)), 3.3 if i % 2 else 2.3, 0.85, 0.12, E if i % 2 else F, (math.cos(a), 0, math.sin(a)), (0, 1, 0))


def pool(m):  # cracked lava, diameter 9
    m.lathe([(0, 0.08, "sun"), (4.1, 0.08, "fire"), (4.5, 0, "ember"), (0, 0, "ember")], 13, u=0.35, k=0.2)
    for i in range(13):
        a = math.tau * i / 13
        r = 3.2 + 0.55 * (i % 2)
        m.at(ROT(math.degrees(a), "Z") @ MOVE(r, 0, 0.16) @ ROT(25 * i, "Z"))
        m.slab([(0.8, 0.1, 0), (0.35, 0.65, 0), (-0.5, 0.55, 0), (-0.75, -0.2, 0), (-0.1, -0.7, 0), (0.6, -0.5, 0)], 0.24, "rust", "ember", 0.3)
    for i in range(6):
        a = 2.4 * i
        m.at(ROT(math.degrees(a), "Z") @ MOVE(0.75 * math.sqrt(i) + 0.3, 0, 0.14))
        m.slab([(0.6, 0.1, 0), (0.2, 0.5, 0), (-0.45, 0.35, 0), (-0.5, -0.3, 0), (0.3, -0.5, 0)], 0.2, "rust", "ember", 0.3)
    m.at(ROT(0, "Z"))
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        d = V((math.cos(a), math.sin(a), 0))
        m.flame(d * 3.6, 2.4 if i % 2 else 1.7, 0.95, 0.3, E if i % 2 else F, d)


def spiral(m):
    for q, rows in ((0, E), (180, F)):
        path, ws = [], []
        for i in range(17):
            t = i / 16
            a = math.radians(q + 560 * t)
            r = 1.9 - 0.45 * t
            path.append((r * math.cos(a), r * math.sin(a), 4.6 * t))
            ws.append(0 if i in (0, 16) else 0.75 * math.sin(math.pi * t) ** 0.5)
        m.ribbon(path, ws, (0, 0, 1), 0.2, rows, 0.15, 1.0)


def crest(m):  # charging wave: two horns of fire, front = -Y
    for s in (-1, 1):
        m.ribbon([(s * 0.2, -1.4, 0.4), (s * 1.0, -1.1, 1.2), (s * 1.7, -1.2, 2.2), (s * 1.5, -2.1, 3.1)], [0.9, 1.25, 0.8, 0], (0, -1, 0.4), 0.5, F, 0.3, 1.0)
        for i in range(4):
            m.flame((s * (0.5 + 0.55 * i), -0.9 + 1.2 * i, 0.1), 2.2 - 0.25 * i, 1.0, 0.25, E if i % 2 else F, (s, -0.4, 0.2), (0, 0.9, 1))
            m.ribbon([(s * (0.4 + 0.6 * i), 0, 0.15), (s * (0.5 + 0.62 * i), 2.5, 0.12), (s * (0.4 + 0.6 * i), 5.2 - 0.6 * i, 0.1)], [0.5, 0.45, 0], (0, 0, 1), 0.4, E, 0.9, 0.1)
    m.gem((0, -1.5, 0.8), 0.5, 0.9, "sun", 5)


def spear(m):  # point down
    m.ribbon([(0, 0, 0), (0, 0, 0.9), (0, 0, 2.2)], [0, 0.9, 0.2], (0, -1, 0), 0.5, F, 1.0, 0.6)
    for i in range(5):
        a = math.tau * i / 5
        d = V((math.cos(a), math.sin(a), 0))
        m.flame(d * 0.15 + V((0, 0, 1.0)), 3.6 if i % 2 else 2.6, 0.6, 0.1, E if i % 2 else F, d)


def nova(m):  # blazing sun on the floor + ring
    m.hoop(5.0, 0.14, 0.12, "sun", 36, u=0.35)
    for i in range(12):
        a = math.tau * i / 12
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.leaf(d * 1.0 + V((0, 0, 0.1)), d * (4.6 if i % 2 else 3.7) + V((0, 0, 0.2)), s, 1.25, (0, 0, 0.4), E if i % 2 else F, 0.25, 1.0, 0.3)
        m.leaf(d * 0.8 + V((0, 0, 0.3)), d * 2.8 + V((0, 0, 1.2)), s, 0.8, (0, 0, 0.2), F, 0.25, 1.0, 0.5)


PROPS = {"ArdRing": ring, "ArdFlower": flower, "ArdArcs": arcs, "ArdBall": ball, "ArdPool": pool, "ArdSpiral": spiral, "ArdCrest": crest, "ArdSpear": spear, "ArdNova": nova}
