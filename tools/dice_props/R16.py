"""R16 Vowcoin: vow coin on a wine ribbon, two coin halves, balance scale, wine seal."""
from .kit import MIRROR, MOVE, ROT, V, math


def coin(m, half=False):  # big coin with rays round the mark, front plane
    n = 16
    A = range(n // 2) if half else range(n)
    for i in A:
        a, b = math.tau * i / n - math.pi / 2, math.tau * (i + 1) / n - math.pi / 2
        P = lambda r, t, y: (r * math.cos(t), y, r * math.sin(t))
        c = V(P(1, (a + b) / 2, 0))
        for s in (-1, 1):
            m.lit([P(1.5, a, 0.2 * s), P(1.5, b, 0.2 * s), P(1.25, b, 0.26 * s), P(1.25, a, 0.26 * s)], "brass", V((0, s, 0)) + c * 0.4, 0.6)
            m.lit([P(1.25, a, 0.26 * s), P(1.25, b, 0.26 * s), P(1.15, b, 0.12 * s), P(1.15, a, 0.12 * s)], "brass", V((0, s, 0)) - c, 0.4)
            m.lit([P(1.15, a, 0.12 * s), P(1.15, b, 0.12 * s), (0, 0.12 * s, 0)], "gold", (0, s, 0), 0.32 + 0.12 * (i % 2))
        m.lit([P(1.5, a, 0.2), P(1.5, b, 0.2), P(1.5, b, -0.2), P(1.5, a, -0.2)], "brass", c, 0.5)
    if half:
        m.lit([(0, 0.2, -1.5), (0, 0.2, 1.5), (0, -0.2, 1.5), (0, -0.2, -1.5)], "sun", (-1, 0, 0), 0.6)
        m.slab([(0, 0, -0.55), (0.55, 0, 0), (0, 0, 0.55)], 0.44, "brass", None, 0.65)
    else:
        m.plate([(-0.55, 0), (0, 0.55), (0.55, 0), (0, -0.55)], 0.5, "brass", 0.35, "gold", 0.6)


def halfL(m):
    m.at(MIRROR)
    coin(m, True)


def token(m):  # coin with the wine ribbon
    coin(m)
    for s in (0, 1):
        m.at(MIRROR if s else ROT(0, "Z"))
        m.ribbon([(1.1, 0.3, 0.1), (1.9, 0.1, 0.45), (2.7, 0.2, 0.05), (3.5, 0, 0.35), (4.3, 0.1, -0.35)], [0.7, 0.95, 0.95, 0.9, 0.55], (0, -1, 0), 0.16, ("wine", "crimson"), 0.75, 0.45)
    m.at(ROT(0, "Z"))


def scale(m):
    m.tube([(0, 0, -1.5), (0, 0, 1.6)], [0.16, 0.13], lambda t, k: m.g("gold", 0.4 + 0.12 * (k % 3)), n=6)
    m.lathe([(0, -1.4, "gold"), (0.8, -1.6, "brass"), (0.95, -1.85, "brass"), (0, -1.85, "brass")], 10, u=0.5)
    m.gem((0, 0, 1.9), 0.28, 0.45, "sun", 6)
    m.ribbon([(-2.3, 0, 1.1), (-1.1, 0, 1.45), (0, 0, 1.35), (1.1, 0, 1.45), (2.3, 0, 1.1)], [0.16, 0.34, 0.42, 0.34, 0.16], (0, -1, 0), 0.6, ("sun", "gold"), 0.5, 0.7)
    for x in (-2.2, 2.2):
        for a in (30, 150, 270):
            t = math.radians(a)
            m.tube([(x, 0, 1.05), (x + 0.85 * math.cos(t), 0.85 * math.sin(t), -0.6)], [0.04, 0.04], lambda t, k: m.g("sun", 0.6), n=3)
        m.lathe([(0, -0.62, "gold"), (0.95, -0.55, "gold"), (0.7, -0.95, "brass"), (0, -1.05, "brass")], 10, (x, 0, 0), u=0.5)


def seal(m):
    n = 13
    m.slab([((4.0 + 0.28 * math.sin(i * 2.3)) * math.cos(math.tau * i / n), (4.0 + 0.28 * math.sin(i * 2.3)) * math.sin(math.tau * i / n), 0.06) for i in range(n)], 0.12, "wine", "crimson", 0.45, 0.2)
    m.hoop(3.4, 0.3, 0.2, "crimson", 24, z=0.1, u=0.45)
    m.hoop(1.5, 0.22, 0.2, "crimson", 16, z=0.1, u=0.45)
    for i in range(8):
        m.at(ROT(45 * i, "Z") @ MOVE(2.4, 0, 0.18))
        m.slab([(-0.65, 0, 0), (0, 0.3, 0), (0.7, 0, 0), (0, -0.3, 0)], 0.18, "crimson", None, 0.5)
    m.at(ROT(0, "Z"))


PROPS = {"VowToken": token, "VowCoin": coin, "VowHalfR": lambda m: coin(m, True), "VowHalfL": halfL, "VowScale": scale, "VowSeal": seal}
