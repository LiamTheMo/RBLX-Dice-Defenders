"""L06 Phantom: spirit flame, wire cube, lantern lotus, flame comet, ghost die, floor seal with lanterns, spirit coil, ghost lotus."""
from .kit import MOVE, ROT, V, math

MT = ("mint", "teal")


def wisp(m, c=(0, 0, 0), k=1.0):  # teardrop spirit flame
    C = V(c)
    m.orb(C, 0.55 * k, "mint", 1, (1, 1, 1.05), 0.55)
    for i in range(5):
        a = math.tau * i / 5
        m.flame(C + V((0.3 * k * math.cos(a), 0.3 * k * math.sin(a), -0.15 * k)), (1.9 if i % 2 else 1.5) * k, 0.72 * k, 0.3, MT if i % 2 else ("white", "mint"), (math.cos(a), math.sin(a), 0), (0, 0, 1), lo=0.3)


def cube(m, s=1.0, dots=False, row="mint"):  # hollow cube, side 2.6
    h = 1.3 * s
    w = 0.16 * s
    for a in (-1, 1):
        for b in (-1, 1):
            m.box((a * h, b * h, 0), (w, w, 2 * h), row, 0.55)
            m.box((a * h, 0, b * h), (w, 2 * h, w), row, 0.55)
            m.box((0, a * h, b * h), (2 * h, w, w), row, 0.55)
            for c in (-1, 1):
                m.box((a * h, b * h, c * h), (w * 1.7,) * 3, "white", 0.5)
    if dots:
        for f, pts in ((0, [(0, 0), (-1, 1), (1, -1), (-1, -1), (1, 1)]), (90, [(-1, 1), (0, 0), (1, -1)]), (-90, [(-1, -1), (1, 1)])):
            m.at(ROT(f, "Z") @ MOVE(0, -h, 0) @ ROT(90, "X"))
            for x, y in pts:
                m.lathe([(0, 0.1 * s, "white"), (0.26 * s, 0.07 * s, "mint"), (0.26 * s, -0.07 * s, "mint"), (0, -0.07 * s, "mint")], 6, (x * 0.62 * s, y * 0.62 * s, 0), u=0.55)
        m.at(MOVE(0, 0, h))
        for x, y in ((0, 0), (-1, 1), (1, -1), (-1, -1), (1, 1)):
            m.lathe([(0, 0.1 * s, "white"), (0.26 * s, 0.07 * s, "mint"), (0.26 * s, -0.07 * s, "mint"), (0, -0.07 * s, "mint")], 6, (x * 0.62 * s, y * 0.62 * s, 0), u=0.4)
        m.at(ROT(0, "Z"))


def lotus(m):  # stone lantern petals round the die
    for ring, (n, r, h, w, rows) in enumerate(((8, 2.5, 1.7, 1.5, ("jade", "navy")), (8, 2.2, 1.0, 1.1, ("lime", "jade")))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring) / n
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            m.leaf(d * r * 0.6, d * (r + 1.5 - 0.5 * ring) + V((0, 0, h)), s, w, d * 0.3 + V((0, 0, -0.3)), rows, 0.35, 0.15, 0.95)
    m.hoop(2.1, 0.2, 0.14, "mint", 20, u=0.5)


def comet(m):  # front = -Y
    m.orb((0, 0, 0), 0.7, "mint", 1, u=0.6)
    for i in range(7):
        a = math.tau * i / 7
        m.flame((0.4 * math.cos(a), 0.05, 0.4 * math.sin(a)), 3.6 if i % 2 else 2.6, 0.72, 0.16, MT if i % 2 else ("white", "mint"), (math.cos(a), 0, math.sin(a)), (0, 1, 0), lo=0.35, hi=0.8)


def seal(m):  # floor: outer ring, two crossed ellipses, four lanterns
    m.hoop(4.0, 0.2, 0.14, "mint", 30, u=0.4)
    for t in (35, -35):
        pts = []
        for i in range(25):
            a = math.tau * i / 24
            p = ROT(t, "Z") @ V((3.5 * math.cos(a), 1.7 * math.sin(a), 0.1))
            pts.append(p)
        m.ribbon(pts, [0.24] * 25, (0, 0, 1), 0.5, ("mint", "teal"), 0.7, 0.7)
    for i in range(4):
        m.at(ROT(90 * i + 45, "Z") @ MOVE(4.0, 0, 0))
        m.box((0, 0, 0.3), (0.8, 0.8, 0.5), "navy", 0.6, chamfer=0.15)
        wisp(m, (0, 0, 0.95), 0.62)
        m.at(ROT(90 * i, "Z"))
        m.slab([(3.5, 0, 0.1), (4.05, 0.32, 0.1), (4.7, 0, 0.1), (4.05, -0.32, 0.1)], 0.2, "white", "mint", 0.45)
    m.at(ROT(0, "Z"))


def coil(m):  # spirit ribbon round the die
    for q in (0, 180):
        path, ws = [], []
        for i in range(19):
            t = i / 18
            a = math.radians(q + 470 * t)
            r = 2.75 - 0.5 * t
            path.append((r * math.cos(a), r * math.sin(a), -2.2 + 5.4 * t))
            ws.append(1.15 * math.sin(math.pi * min(1, t * 1.02)) ** 0.6 if 0 < i < 18 else 0)
        m.ribbon(path, ws, (0, 0, 1), 0.12, MT if q else ("white", "mint"), 0.25, 1.0)


def bloom(m):  # ghost lotus burst on the floor
    for ring, (n, r, w, h, rows) in enumerate(((12, 4.8, 1.2, 0.5, ("teal", "jade")), (10, 3.8, 1.1, 1.7, MT), (7, 2.5, 0.95, 2.7, ("white", "mint")))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring) / n
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            m.leaf(d * 0.5, d * r * (0.86 + 0.14 * math.sin(i * 2.6)) + V((0, 0, h)), s, w, (0, 0, -0.2), rows, 0.25, 0.25, 0.95)
    m.hoop(4.6, 0.18, 0.12, "mint", 30, u=0.4)


PROPS = {"PhaWisp": wisp, "PhaCube": cube, "PhaDie": lambda m: cube(m, 1.0, True), "PhaLotus": lotus, "PhaComet": comet, "PhaSeal": seal, "PhaCoil": coil, "PhaBloom": bloom}
