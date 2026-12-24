"""R03 Swarmer: claw drone, two mandibles, dart, jaws, hexagon hive with darts."""
from .kit import MIRROR, MOVE, ROT, V, math


def drone(m):  # faceted claw head flying to -Y
    m.plate([(-0.6, 0), (0, 0.42), (0.6, 0), (0, -0.42)], 1.5, "crimson", 0.55, "red")
    for s in (-1, 1):
        m.ribbon([(0.45 * s, 0.5, 0), (1.0 * s, -0.2, 0.05), (0.85 * s, -1.0, 0.05), (0.25 * s, -1.6, 0)], [0.3, 0.5, 0.36, 0], (0, 0, 1), 0.6, ("red", "crimson"), 0.3, 0.9)
    m.spike((0, 0.6, 0), (0, 1, 0), 0.3, 1.4, rows=("red", "crimson"), n=4, lo=0.8)


def mand(m):  # curved mandible with thorns, +X side, front plane
    P = [(2.3 * math.cos(math.radians(a)), 0, 2.3 * math.sin(math.radians(a))) for a in range(-55, 86, 20)]
    m.ribbon(P, [0.5, 0.95, 1.15, 1.2, 1.05, 0.8, 0.45, 0], (0, -1, 0), 0.7, ("red", "crimson"), 0.35, 0.8)
    for a in (-20, 8, 36, 60):
        d = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        m.spike(d * 2.7, d, 0.22, 0.7, rows=("red", "crimson"), n=4)


def mandL(m):
    m.at(MIRROR)
    mand(m)


def dart(m):
    for r in (0, 120, 240):
        m.at(ROT(r, "Y"))
        m.slab([(0, -1.9, 0), (0.7, 0.3, 0), (0.3, 0.2, 0), (0, 0.9, 0)], 0.22, "red", "crimson", 0.55)
    m.at(ROT(0, "Z"))
    m.spike((0, 0.3, 0), (0, 1, 0), 0.24, 2.4, rows=("red",), n=4, lo=0.9)


def jaw(m, s):  # s = 1 lower (teeth up), -1 upper
    P = [(2.2 * math.cos(math.radians(a)), 1.6 * math.sin(math.radians(a)), -0.25 * s) for a in range(180, 361, 20)]
    m.ribbon(P, [0.3] + [0.95] * 8 + [0.3], (0, 0, 1), 0.7, ("red", "crimson"), 0.5, 0.5)
    for i in range(7):
        a = math.radians(192 + 28 * i)
        m.spike((2.1 * math.cos(a), 1.5 * math.sin(a), 0), (-0.15 * math.cos(a), -0.15 * math.sin(a), s), 0.26, 0.9 + 0.5 * (i % 2), rows=("hot", "red"), n=4, lo=0.4)


def hive(m):  # seven hexagons overhead
    for i in range(7):
        a = math.radians(60 * i + 30)
        c = (0, 0) if i == 6 else (1.75 * math.cos(a), 1.75 * math.sin(a))
        m.at(MOVE(c[0], c[1], 0))
        m.hoop(1.0, 0.22, 0.24, "red", 6, u=0.4)
    m.at(ROT(0, "Z"))


PROPS = {"SwmDrone": drone, "SwmMandR": mand, "SwmMandL": mandL, "SwmDart": dart, "SwmJawU": lambda m: jaw(m, -1), "SwmJawL": lambda m: jaw(m, 1), "SwmHive": hive}
