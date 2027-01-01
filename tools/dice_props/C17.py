"""C17 Hushword: violet sound arcs, sound wedge, sound cone with orange chips, ringed field."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


def arcs(m, n=3, k=1.0):  # sound sign opening upwards, root at the origin, front plane
    for i in range(n):
        r = (0.55 + 0.8 * i) * k
        A = [math.radians(a) for a in range(38, 143, 13)]
        for a, b in zip(A, A[1:]):
            P = lambda q, t: (q * math.cos(t), 0, q * math.sin(t))
            m.slab([P(r, a), P(r + 0.45 * k, a), P(r + 0.45 * k, b), P(r, b)], 0.34 * k, "violet", None, 0.38 + 0.1 * i)


def side(m, s):
    m.at(ROT(90 * s, "Y"))
    arcs(m)
    m.at(ROT(0, "Z"))
    for a in (25, 0, -25):
        m.at(ROT(-a, "Y") if s > 0 else MIRROR @ ROT(-a, "Y"))
        m.slab([(3.1, 0, 0), (3.95, 0, 0.2), (3.95, 0, -0.2)], 0.25, "orange", None, 0.6)
    m.at(ROT(0, "Z"))


def cone(m, L=4.4, chips=True):  # sound cone from the origin to -Y
    for i in range(4):
        y = L * (0.25 + 0.25 * i)
        m.at(MOVE(0, -y, 0) @ ROT(90, "X"))
        m.hoop(0.42 * y + 0.12, 0.36, 0.2, "violet", 14, u=0.35 + 0.1 * i)
        m.hoop(0.42 * y + 0.12, 0.36, -0.2, "violet", 14, u=0.35 + 0.1 * i)
    m.at(ROT(0, "Z"))
    if chips:
        for i in range(6):
            a = math.tau * i / 6
            d = V((math.cos(a), 0, math.sin(a)))
            m.spike(d * 2.2 + V((0, -L, 0)), (d + V((0, -0.8, 0))).normalized(), 0.22, 1.1, rows=("orange",), n=3, lo=0.5)


def field(m):
    m.hoop(4.4, 0.3, 0.2, "violet", 28, z=0.02, u=0.42)
    m.hoop(3.7, 0.16, 0.14, "violet", 26, z=0.02, u=0.5)
    for i in range(6):
        a = math.tau * i / 6
        m.at(ROT(math.degrees(a), "Z") @ MOVE(4.3, 0, 1.2))
        m.slab([(0, -0.35, -1.1), (0, 0.35, -1.1), (0, 0.28, 1.0 + 0.6 * (i % 2)), (0, -0.28, 1.0 + 0.6 * (i % 2))], 0.12, "purple", None, 0.55)
    m.at(ROT(0, "Z"))


PROPS = {"HswArcs": arcs, "HswSideR": lambda m: side(m, 1), "HswSideL": lambda m: side(m, -1), "HswShot": lambda m: cone(m, 2.6, False), "HswCone": cone, "HswField": field}
