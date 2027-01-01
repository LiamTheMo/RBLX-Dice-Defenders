"""C04 Venomfang: curved fang, upper and lower fang plate, poison drop."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

LG = ("lime", "green")


def fang(m):  # curved tooth to -Y
    P = [(0.75, 1.75, 0), (0.25, 0.95, 0), (0, 0, 0), (0.12, -1.0, 0), (0.6, -2.0, 0)]
    m.tube(P, [0.42, 0.72, 0.6, 0.34, 0], lambda t, k: m.g("lime" if t > 0.15 else "green", 0.4 + 0.5 * t + 0.05 * (k % 2)), n=6)
    m.ribbon([(-0.95, 1.2, 0), (-0.85, 0.1, 0), (-0.5, -0.9, 0)], [0, 0.24, 0], (0, 0, 1), 0.14, LG, 0.6, 0.9)
    m.ribbon([(1.45, 1.5, 0), (0.95, 0.4, 0), (0.95, -0.7, 0)], [0, 0.24, 0], (0, 0, 1), 0.14, LG, 0.6, 0.9)


def gum(m, s):  # s = 1 upper (teeth down), -1 lower
    P = [(2.2 * math.cos(math.radians(a)), -1.7 * math.sin(math.radians(a)), 0.35 * s) for a in range(10, 171, 20)]
    m.ribbon(P, [0.35, 0.65, 0.8, 0.85, 0.85, 0.85, 0.8, 0.65, 0.35], (0, 0, 1), 0.5, LG, 0.4, 0.75)
    for a, h in ((35, 1.0), (62, 2.0), (90, 0.8), (118, 2.0), (145, 1.0)):
        t = math.radians(a)
        m.spike((2.05 * math.cos(t), -1.6 * math.sin(t), 0.2 * s), (0, 0, -s), 0.34, h, rows=("lime", "green"), n=5, lo=0.35)


def drop(m):
    m.lathe([(0, 1.5, "lime"), (0.3, 0.7, "lime"), (0.62, 0, "lime"), (0.55, -0.45, "lime"), (0, -0.8, "lime")], 8, u=0.6)


PROPS = {"VenFang": fang, "VenJawU": lambda m: gum(m, 1), "VenJawL": lambda m: gum(m, -1), "VenDrop": drop}
