"""R08 Bamboo: bent bamboo ring with sakura, two bamboo halves, pink flame shot, fire ring, blossom, bamboo spears."""
from .kit import MIRROR, MOVE, ROT, V, math

FR = ("pink", "magenta")


def cane(m, P, r=0.32):  # jointed cane along the points
    n = len(P)
    m.tube(P, [r] * n, lambda t, k: m.g("lime", 0.32 + 0.1 * (k % 3) + 0.05 * (round(t * 9) % 2)), n=6)
    for i in range(1, n - 1, 2):
        d = (V(P[i + 1]) - V(P[i - 1])).normalized() * 0.09
        m.tube([V(P[i]) - d, V(P[i]) + d], [r * 1.22] * 2, lambda t, k: m.g("sun", 0.6), n=6)


def leaves(m, p, d):
    p, d = V(p), V(d).normalized()
    s = d.cross(V((0, 1, 0))).normalized()
    for k in (-1, 0.2, 1):
        q = (d + s * k).normalized()
        m.ribbon([p, p + q * 0.55, p + q * 1.25], [0.12, 0.36, 0], (0, -1, 0), 0.3, ("lime", "green"), 0.35, 0.95)


def sakura(m, r=1.0, normal=(0, -1, 0)):
    m.flower(5, r, r * 0.85, ("pink", "pink"), "sun", normal, 0.18, True)


def ring(m):
    for i in range(3):
        a0 = 120 * i
        cane(m, [(3.6 * math.cos(math.radians(a0 + t)), 3.6 * math.sin(math.radians(a0 + t)), 0.35 * math.sin(math.radians(t * 2 + 60 * i))) for t in (0, 17, 34, 51, 68)], 0.26)
        a = math.radians(a0 + 84)
        m.at(MOVE(3.6 * math.cos(a), 3.6 * math.sin(a), 0.2))
        sakura(m, 0.8)
        m.at(ROT(0, "Z"))
        b = math.radians(a0)
        leaves(m, (3.6 * math.cos(b), 3.6 * math.sin(b), 0.2), (math.sin(b), 0, 0.8))


def half(m):
    cane(m, [(0, 0, 0.5), (0.7, 0, 0.45), (1.4, 0, 0.2), (2.0, 0, -0.25), (2.5, 0, -0.9)], 0.38)
    leaves(m, (1.6, 0, 0.5), (0.7, 0, 1))


def halfL(m):
    m.at(MIRROR)
    half(m)


def shot(m):  # pink fire bolt to -Y
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), 0, math.sin(a)))
        m.ribbon([V((0, -1.2, 0)), d * 0.55 + V((0, -0.5, 0)), d * 0.6 + V((0, 0.8, 0)), d * 0.95 + V((0, 2.4 - 0.5 * (i % 2), 0))], [0.2, 0.75, 0.6, 0], d, 0.35, FR, 0.95, 0.45)
    m.at(MOVE(0, -0.9, 0))
    sakura(m, 0.8)
    m.at(ROT(0, "Z"))


def fire(m):
    for i in range(7):
        a = math.tau * i / 7
        m.flame((2.1 * math.cos(a), 2.1 * math.sin(a), 0), (3.4, 2.2, 2.8)[i % 3], 1.35, 0.3 * (1 if i % 2 else -1), FR, (math.cos(a), math.sin(a), 0), thick=0.35, lo=0.4)
    m.arc(2.9, 200, 340, 0.7, FR, 0.25, 10, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.1))
    m.arc(2.9, 20, 160, 0.7, FR, 0.25, 10, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.1))


def spears(m):
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        d = V((0.3 * math.cos(a), 0.3 * math.sin(a), 1))
        b = V((3.0 * math.cos(a), 3.0 * math.sin(a), -0.2))
        h = (4.6, 3.4)[i % 2]
        cane(m, [b + d * h * t for t in (0, 0.22, 0.44, 0.66, 0.85)], 0.24)
        m.spike(b + d * h * 0.84, d.normalized(), 0.26, h * 0.28, rows=("lime", "sun"), n=5, lo=0.6)
        leaves(m, b + d * h * 0.5, (math.cos(a), 0, 0.7))


PROPS = {"BmbRing": ring, "BmbHalfR": half, "BmbHalfL": halfL, "BmbShot": shot, "BmbFire": fire, "BmbSakura": lambda m: sakura(m, 1.9), "BmbSpears": spears}
