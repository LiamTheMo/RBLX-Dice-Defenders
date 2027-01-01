"""C07 Voltnap: lightning icon, bolt half, bolt shot, sky strike, jagged floor ring."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

YL = ("yellow", "sun")
ICON = [(0.35, 1.6), (-0.75, -0.15), (-0.12, -0.15), (-0.4, -1.6), (0.75, 0.3), (0.12, 0.3), (0.75, 1.6)]


def icon(m, k=1.0, row="yellow", edge="sun"):
    m.slab([(x * k, 0, z * k) for x, z in ICON], 0.4 * k, row, edge, 0.6)


def wing(m):  # +X lightning wing: tip at the origin
    m.plate([(0, 0), (1.5, 0.75), (1.25, 0.95), (3.4, 2.1), (2.1, 0.75), (2.45, 0.6), (1.2, -0.1)], 0.45, "yellow", 0.2, "sun", 0.6)


def wingL(m):
    m.at(MIRROR)
    wing(m)


def zig(m):  # to -Y
    m.bolt([(0, 2.4, 0), (0.45, 1.2, 0), (-0.35, 0.7, 0), (0.4, -0.5, 0), (-0.2, -0.9, 0), (0, -2.4, 0)], 0.85, YL, normal=(0, 0, 1))


def strike(m):  # sky bolt down to z = 0
    m.bolt([(0.9, 0, 9.0), (-0.3, 0, 6.6), (0.75, 0, 6.0), (-0.55, 0, 3.4), (0.45, 0, 2.9), (0, 0, 0)], 1.7, YL)
    for i in range(7):
        a = math.tau * i / 7
        m.spike((0.4 * math.cos(a), 0.4 * math.sin(a), 0), V((math.cos(a), math.sin(a), 0.9)).normalized(), 0.26, 1.9 + 0.7 * (i % 2), rows=("yellow", "sun"), n=4, lo=0.4)


def jag(m):
    n = 22
    m.outline([((3.4 + 0.42 * (-1) ** i) * math.cos(math.tau * i / n), (3.4 + 0.42 * (-1) ** i) * math.sin(math.tau * i / n), 0.08) for i in range(n)], 0.3, 0.14, "yellow", (0, 0, 1), 0.45)


PROPS = {"VolIcon": icon, "VolWingR": wing, "VolWingL": wingL, "VolZig": zig, "VolStrike": strike, "VolJag": jag}
