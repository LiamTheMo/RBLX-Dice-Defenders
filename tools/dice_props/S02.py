"""S02 Ruinshrine: red torii with black roof (whole and split), relic posts, cleaving crescents, fire arrow, furnace, cracked floor, X of cuts."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))


def half(m, base):  # the x > 0 half of the gate, foot on the floor, emblem side cut at x = 0.55
    m.at(base)
    m.slab([(2.75, 0, 0.5), (3.35, 0, 0.5), (2.95, 0, 5.4), (2.35, 0, 5.4)], 0.8, "crimson", "wine", 0.55)
    m.box((3.05, 0, 0.75), (1.1, 1.15, 0.55), "bone", 0.5, chamfer=0.15)
    for i, (x, y, r) in enumerate(((2.35, -0.55, 0.62), (3.85, -0.35, 0.8), (3.2, 0.75, 0.7), (3.1, -0.95, 0.5))):
        m.chunk((x, y, 0.3), r, "coal", i, 0.55)
    m.slab([(0.3, 0, 4.1), (3.75, 0, 4.35), (3.7, 0, 4.95), (0.3, 0, 4.7)], 0.65, "crimson", "wine", 0.6)
    m.box((3.75, 0, 4.65), (0.22, 0.72, 0.66), "bone", 0.55)
    m.slab([(0.3, 0, 5.3), (2.4, 0, 5.45), (4.3, 0, 6.1), (4.45, 0, 6.75), (2.4, 0, 6.0), (0.3, 0, 5.85)], 0.85, "crimson", "wine", 0.62)
    m.slab([(0.3, 0, 5.8), (2.4, 0, 5.95), (4.5, 0, 6.72), (4.65, 0, 7.05), (2.4, 0, 6.3), (0.3, 0, 6.15)], 1.25, "coal", "coal", 0.6)
    m.at(base @ MOVE(4.55, 0, 6.8) @ ROT(28, "Y"))
    m.gem((0, 0, 0.35), 0.42, 0.85, "gold")
    m.at(base)
    m.tube([(1.75, -0.4, 4.3), (1.95, -0.45, 4.05), (2.2, -0.4, 4.3)], [0.12, 0.16, 0.12], lambda t, k: m.g("gold", 0.6), 5)
    for j in range(3):
        m.slab([(1.75 + 0.1 * (j % 2), -0.5, 3.85 - j * 0.38), (2.15 + 0.1 * (j % 2), -0.5, 3.75 - j * 0.38), (2.1 + 0.1 * (j % 2), -0.5, 3.4 - j * 0.38), (1.7 + 0.1 * (j % 2), -0.5, 3.5 - j * 0.38)], 0.08, "white", None, 0.6)


def emblem(m):
    m.lathe([(0, 0.55, "white"), (0.95, 0.55, "red"), (1.1, 0.4, "crimson"), (1.1, -0.4, "crimson"), (0, -0.4, "crimson")], 14, u=0.6)


def gate(m):
    half(m, ROT(0, "Z"))
    half(m, MIRROR)
    m.at(ROT(0, "Z"))
    m.box((0, 0, 4.4), (0.8, 0.6, 0.6), "crimson", 0.48)
    m.box((0, 0, 5.75), (0.8, 0.85, 0.6), "crimson", 0.5)
    m.at(MOVE(0, 0, 5.1) @ ROT(90, "X"))
    emblem(m)
    m.star(4, 0.75, 0.28, 0.3, "red", "crimson", 90, y=0)
    m.at(MOVE(0, -0.62, 5.1))
    m.star(4, 0.72, 0.26, 0.24, "hot", "crimson", 90)
    m.at(ROT(0, "Z"))


def side(s):
    def d(m):
        half(m, ROT(0, "Z") if s > 0 else MIRROR)
        m.at(ROT(0, "Z"))
        m.bolt([(s * 0.35, -0.2, 6.6), (s * 0.05, -0.2, 5.3), (s * 0.5, -0.2, 4.4), (s * 0.2, -0.2, 3.2)], 0.4, ("white", "hot"))
    return d


def relic(m):  # one red post with rope and paper, floats upright
    m.box((0, 0, 0), (0.8, 0.8, 2.7), "crimson", 0.55, chamfer=0.12)
    m.box((0, 0, 1.45), (0.6, 0.6, 0.3), "crimson", 0.6)
    m.lathe([(0.45, 0.62, "gold"), (0.72, 0.5, "gold"), (0.72, 0.3, "gold"), (0.45, 0.18, "gold")], 8, u=0.6)
    for j in range(3):
        m.slab([(-0.2 + 0.1 * (j % 2), -0.62, 0.2 - j * 0.36), (0.2 + 0.1 * (j % 2), -0.62, 0.1 - j * 0.36), (0.16 + 0.1 * (j % 2), -0.62, -0.24 - j * 0.36), (-0.24 + 0.1 * (j % 2), -0.62, -0.14 - j * 0.36)], 0.09, "white", None, 0.62)


def relics(m):  # ring of ten round the die
    m.around(10, lambda i: None)
    for i in range(10):
        a = math.tau * i / 10
        m.at(MOVE(4.0 * math.cos(a), 4.0 * math.sin(a), 0.35 * math.sin(i * 2.1)) @ ROT(math.degrees(a) + 90, "Z") @ ROT(8 * math.sin(i * 3.3), "Y"))
        relic(m)
    m.at(ROT(0, "Z"))


def cut(m):  # one great crescent, white core
    m.arc(3.1, -72, 72, 1.0, ("hot", "red"), 0.5, 14, FRONT, lo=0.45, hi=0.95)
    m.arc(3.35, -52, 52, 0.42, ("white", "hot"), 0.9, 10, FRONT, lo=0.8, hi=1.0)
    m.arc(2.35, -40, 30, 0.2, ("red", "crimson"), 0.6, 7, FRONT, lo=0.3, hi=0.9)


def cuts(m):  # storm of slashes on a target
    for i, (a, L, x, z) in enumerate(((38, 3.6, 0, 0), (-36, 3.4, 0.2, 0.1), (8, 3.0, -0.2, 0.9), (72, 2.6, 0.9, -0.3), (-68, 2.6, -0.9, -0.2), (-6, 2.7, 0.2, -1.0))):
        d, c = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))), V((x, -0.1 * i, z))
        n = V((-d.z, 0, d.x))
        m.ribbon([c - d * L, c - d * L * 0.4 + n * 0.25, c + d * L * 0.4 + n * 0.25, c + d * L], [0, 0.42, 0.42, 0], (0, -1, 0), 0.45, ("white", "hot") if i % 2 else ("hot", "red"), 0.6, 1.0)


def arrow(m):  # fire arrow, front = -Y
    m.ribbon([(0, 0.4, 0), (0, -1.1, 0), (0, -2.3, 0)], [1.5, 0.9, 0], (0, 0, 1), 0.6, ("fire", "ember"), 0.5, 1.0)
    m.at(ROT(90, "Y"))
    m.ribbon([(0, 0.4, 0), (0, -1.1, 0), (0, -2.3, 0)], [1.2, 0.7, 0], (0, 0, 1), 0.6, ("sun", "fire"), 0.6, 1.0)
    m.at(ROT(0, "Z"))
    for i in range(5):
        a = math.tau * i / 5
        x, z = 0.45 * math.cos(a), 0.45 * math.sin(a)
        m.flame((x, 0.2, z), 2.8 + 0.5 * (i % 2), 0.75, 0.2, ("fire", "ember") if i % 2 else ("orange", "red"), (x, 0, z), (0, 1, 0))


def furnace(m):  # pillar of fire on black rocks
    for i in range(9):
        a = math.tau * i / 9
        m.flame((1.5 * math.cos(a), 1.5 * math.sin(a), 0), 3.0 + 1.0 * (i % 2), 1.3, 0.16 * (1 if i % 2 else -1), ("fire", "ember") if i % 2 else ("orange", "red"), (math.cos(a), math.sin(a), 0))
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        m.flame((0.5 * math.cos(a), 0.5 * math.sin(a), 0), 5.0 + 0.6 * i, 1.3, 0.12, ("sun", "fire"), (math.cos(a), math.sin(a), 0))
    for i in range(8):
        a = math.tau * i / 8 + 0.2
        m.chunk((2.4 * math.cos(a), 2.4 * math.sin(a), 0.1), 0.5 + 0.2 * (i % 3), "coal", i, 0.55)


def floor(m):  # cracked domain disc
    m.hoop(4.6, 0.26, 0.2, "red", 36, u=0.3)
    m.cracks(0.5, 4.4, 11, "hot", 0.5)
    m.lathe([(0, 0.12, "hot"), (0.75, 0.1, "red"), (0.9, 0, "red"), (0, -0.02, "red")], 9, u=0.7)


PROPS = {"RuinGate": gate, "RuinGateL": side(-1), "RuinGateR": side(1), "RuinRelic": relic, "RuinRelics": relics, "RuinCut": cut, "RuinCuts": cuts, "RuinArrow": arrow, "RuinFurnace": furnace, "RuinFloor": floor}
