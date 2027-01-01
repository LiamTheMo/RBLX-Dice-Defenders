"""R01 Verdict: laurel branches, gavel, chevron arrow, amethyst eye, light beam, seal with chevrons."""
from .kit import MIRROR, MOVE, ROT, V, math


def branch(m):  # laurel arc on the +X side, front plane
    P = [(2.0 * math.cos(math.radians(a)), 0, 2.0 * math.sin(math.radians(a))) for a in range(-75, 76, 25)]
    m.tube(P, [0.12] * 7, lambda t, k: m.g("gold", 0.4 + 0.1 * k), n=4)
    for i in range(6):
        a = math.radians(-62 + 26 * i)
        for s in (-1, 1):
            b = V((2.0 * math.cos(a), 0, 2.0 * math.sin(a)))
            d = V((math.cos(a + 1.57 - s * 0.75), 0, math.sin(a + 1.57 - s * 0.75)))
            m.ribbon([b, b + d * 0.5, b + d * 1.05], [0.12, 0.42, 0], (0, -1, 0), 0.4, ("sun", "gold"), 0.35, 0.9)


def branchL(m):
    m.at(MIRROR)
    branch(m)


def gavel(m):  # striking face at z = 0, handle to -X (Roblox +X)
    m.lathe([(0, 2.9, "gold"), (0.95, 2.9, "gold"), (1.05, 2.6, "gold"), (1.05, 2.2, "wood"), (0.82, 2.1, "wood"), (0.82, 0.8, "gold"), (1.05, 0.7, "gold"), (1.05, 0.3, "gold"), (0.95, 0, "gold"), (0, 0, "gold")], 10, u=0.55)
    m.tube([(-0.6, 0, 1.45), (-3.2, 0, 1.75), (-3.3, 0, 1.76), (-3.8, 0, 1.82)], [0.24, 0.2, 0.32, 0.26], lambda t, k: m.g("wood" if t < 0.6 else "gold", 0.45 + 0.12 * (k % 3)), n=6)


def chev(m, y=0.0, k=1.0, z=0.0, row="gold"):  # V plate, point to -Y
    m.slab([(0, y - 1.3 * k, z), (1.3 * k, y + 0.3 * k, z), (1.3 * k, y + 1.1 * k, z), (0, y - 0.4 * k, z)], 0.35, row, "rust", 0.42)
    m.slab([(0, y - 1.3 * k, z), (-1.3 * k, y + 0.3 * k, z), (-1.3 * k, y + 1.1 * k, z), (0, y - 0.4 * k, z)], 0.35, row, "rust", 0.42)


def arrow(m):
    chev(m, -0.6)
    chev(m, 0.8, 0.8)
    m.spike((0, 0.2, 0), (0, 1, 0), 0.28, 2.8, rows=("sun", "gold"), n=4, lo=0.9)


def eye(m):
    P = [(-2.4, 0, 0), (-1.2, 0, 0.95), (0, 0, 1.25), (1.2, 0, 0.95), (2.4, 0, 0), (1.2, 0, -0.95), (0, 0, -1.25), (-1.2, 0, -0.95)]
    m.outline(P, 0.3, 0.3, "violet")
    m.gem((0, 0, 0), 0.55, 1.05, "violet", 6, 0, 0.62)
    for x, z in ((-2.0, 1.5), (2.0, 1.5), (0, 2.1)):
        m.gem((x, 0, z), 0.15, 0.45, "lilac", 4)


def seal(m):
    m.hoop(3.8, 0.34, 0.16, "violet", 28, z=0.02, u=0.35)
    m.hoop(3.1, 0.16, 0.12, "purple", 24, z=0.02, u=0.5)
    for i in range(8):
        a = math.tau * i / 8
        m.spike((3.7 * math.cos(a), 3.7 * math.sin(a), 0.08), (math.cos(a), math.sin(a), 0), 0.16, 1.0, rows=("violet",), n=4)
    chev(m, -0.5, 1.15, 0.22, "sun")
    chev(m, 1.0, 0.95, 0.22, "sun")


PROPS = {"VrdLaurelL": branchL, "VrdLaurelR": branch, "VrdGavel": gavel, "VrdArrow": arrow, "VrdEye": eye, "VrdBeam": lambda m: m.cone(5, 0.9, 1.7, "violet", 8), "VrdSeal": seal}
