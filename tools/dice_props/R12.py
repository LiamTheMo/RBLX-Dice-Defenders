"""R12 Brolly: open umbrella, closed umbrella spear, two umbrella halves, gold impact."""
from .kit import MIRROR, MOVE, ROT, V, math


def canopy(m, a0=0, n=12, seg=30):  # apex z = 1.5, rim r = 2.6
    for i in range(n):
        a, b = math.radians(a0 + seg * i), math.radians(a0 + seg * (i + 1))
        c = (a + b) / 2
        P = lambda r, t, z: V((r * math.cos(t), r * math.sin(t), z))
        up = P(1, c, 1)
        rows = ("green", "jade")[i % 2]
        T, A, B, C, D = V((0, 0, 1.5)), P(1.5, a, 0.98), P(1.5, b, 0.98), P(2.6, b, 0.0), P(2.6, a, 0.0)
        M = P(2.45, c, 0.08)
        for q in ([T, A, B], [A, B, C, M], [A, M, D]):
            m.lit(q, rows, up, 0.26, 0.3)
            m.lit([p - V((0, 0, 0.12)) for p in q], "green", -up, 0.3)
        for p, q in ((D, M), (M, C)):
            m.tube([p, q], [0.08, 0.08], lambda t, k: m.g("sun", 0.55), n=3)


def pole(m):
    m.tube([(0, 0, 2.0), (0, 0, 1.6), (0, 0, 1.45), (0, 0, -1.6), (0, 0, -1.7), (0, 0, -2.3)], [0.16, 0.24, 0.1, 0.1, 0.2, 0.2], lambda t, k: m.g("sun", 0.45 + 0.1 * (k % 3)), n=6)


def openU(m):
    canopy(m)
    pole(m)


def closed(m):  # tip to -Y
    m.at(ROT(90, "X"))
    n = 9
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1) / n
        c = (a + b) / 2
        P = lambda r, t, z: V((r * math.cos(t), r * math.sin(t), z))
        row = ("green", "jade")[i % 2]
        for (r0, z0), (r1, z1) in zip(((0.05, 2.2), (0.55, 0.6), (0.8, -0.9)), ((0.55, 0.6), (0.8, -0.9), (0.5, -1.5))):
            m.lit([P(r0, a, z0), P(r0 * 0.75, c, z0), P(r1 * 0.75, c, z1), P(r1, a, z1)], row, P(1, a, 0), 0.45)
            m.lit([P(r0 * 0.75, c, z0), P(r0, b, z0), P(r1, b, z1), P(r1 * 0.75, c, z1)], row, P(1, b, 0), 0.35)
        m.lit([P(0.5, a, -1.5), P(0.37, c, -1.5), P(0.5, b, -1.5), V((0, 0, -1.4))], row, (0, 0, -1), 0.3)
    m.tube([(0, 0, 3.2), (0, 0, 2.0), (0, 0, 1.9)], [0, 0.26, 0.2], lambda t, k: m.g("sun", 0.6), n=6)
    m.tube([(0, 0, -1.3), (0, 0, -2.2), (0, 0, -2.3), (0, 0, -2.9)], [0.12, 0.12, 0.28, 0.24], lambda t, k: m.g("sun", 0.45 + 0.1 * (k % 3)), n=6)
    m.at(ROT(0, "Z"))


def half(m):  # half canopy, opening to -X; stands at +X
    m.at(ROT(-90, "Y") @ ROT(180, "Z"))
    m.at(MOVE(0, 0, 0) @ ROT(90, "Y"))
    canopy(m, 0, 12)
    pole(m)
    m.at(ROT(0, "Z"))


def halfL(m):
    m.at(MIRROR @ ROT(90, "Y"))
    canopy(m, 0, 12)
    pole(m)


def impact(m):
    for i in range(12):
        a = math.tau * i / 12
        m.spike((0.7 * math.cos(a), 0.7 * math.sin(a), 0.05), V((math.cos(a), math.sin(a), 0.22 + 0.3 * (i % 2))).normalized(), 0.26, (2.8, 1.7)[i % 2], rows=("yellow", "sun"), n=4, lo=0.35)


PROPS = {"BroOpen": openU, "BroClosed": closed, "BroSideR": half, "BroSideL": halfL, "BroImpact": impact}
