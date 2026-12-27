"""JAG: the domain of the drop film of S06 (Play/DropFilms/S06), in studs, foot at the origin, front to -Y. The shrine is 130 wide and 120 tall (the man in
front of it is 11): three curved roofs, horns, a skull for a gate; its lights are a mesh of their own (Neon). Ribs and causeway stand in the black water."""
from .kit import MOVE, ROT, V, Matrix, math

TIERS = ((128, 74, 10, 20), (92, 54, 43, 16), (58, 38, 71, 14))  # width and depth of the hall's roof, foot of the hall, height of its walls


def roof(m, w, d, z, h, lift, tile="basalt", rim="wine", nx=10, ny=4):
    """Curved temple roof: eaves w x d at height z, ridge h higher, corners swept up by lift."""
    def at(i, j, s, drop=0.0):
        a, t = 2 * i / nx - 1, j / ny
        x = w / 2 * a * (1 - 0.34 * t)
        return V((x, s * d / 2 * (1 - 0.96 * t), z + lift * abs(a) ** 3 * (1 - 0.45 * t) + h * t ** 1.55 - drop))
    th = 0.028 * w
    for s in (-1, 1):
        for i in range(nx):
            for j in range(ny):
                m.lit([at(i, j, s), at(i + 1, j, s), at(i + 1, j + 1, s), at(i, j + 1, s)], tile, (0, s, 1.1), 0.4 + 0.08 * (i % 2))
                m.lit([at(i, j, s, th), at(i + 1, j, s, th), at(i + 1, j + 1, s, th), at(i, j + 1, s, th)], "coal", (0, -s * 0.4, -1), 0.5)
            m.lit([at(i, 0, s), at(i + 1, 0, s), at(i + 1, 0, s, th), at(i, 0, s, th)], rim, (0, s, 0), 0.62)
            m.tube([at(i + 0.5, j / 2, s) + V((0, 0, 0.2)) for j in range(0, ny * 2 + 1, 2)], [0.012 * w] * (ny + 1), lambda t, k: m.g(tile, 0.3 + 0.12 * (k % 3)), 4)
    for i, e in ((0, -1), (nx, 1)):  # gable ends
        for j in range(ny):
            m.lit([at(i, j, -1), at(i, j + 1, -1), at(i, j + 1, 1), at(i, j, 1)], rim, (e, 0, 0.2), 0.3)
            m.lit([at(i, j, -1, th), at(i, j + 1, -1, th), at(i, j + 1, 1, th), at(i, j, 1, th)], "coal", (-e, 0, -1), 0.4)
        for s in (-1, 1):
            m.tube([at(i, 0, s), at(i, 0, s) + V((e * 0.035 * w, s * 0.02 * w, 0.05 * w)), at(i, 0, s) + V((e * 0.045 * w, s * 0.022 * w, 0.11 * w))], [0.02 * w, 0.014 * w, 0], lambda t, k: m.g(rim, 0.45 + 0.3 * t), 5)
    m.tube([at(i, ny, 1) + V((0, -0.02 * d, 0.3)) for i in range(nx + 1)], [0.017 * w] * (nx + 1), lambda t, k: m.g(tile, 0.5 + 0.12 * (k % 2)), 6)


def bays(w, n):
    """Centres and width of the window bays of a hall w wide."""
    step = w / n
    return [(-w / 2 + step * (i + 0.5), step) for i in range(n)]


def horn(m, path, r, row="basalt", tip="bone"):
    """Curved horn; the last third is a tube of its own, since one tube cannot change its colour row half way."""
    n = len(path) - 1
    P, R = [V(p) for p in path], [r * (1 - (i / n) ** 1.5) for i in range(n + 1)]
    k = n - 1
    m.tube(P[:k + 1], R[:k + 1], lambda t, q: m.g(row, 0.34 + 0.12 * (q % 3) + 0.2 * t), 7)
    m.tube(P[k:], [R[k] * 1.04, 0], lambda t, q: m.g(tip, 0.3 + 0.1 * (q % 3) + 0.3 * t), 7)


def shrine(m):
    for i, (w, d, h) in enumerate(((150, 104, 4), (138, 92, 3.4), (126, 80, 3.2))):  # stone steps out of the water
        z = sum((4, 3.4, 3.2)[:i])
        m.box((0, 0, z + h / 2), (w, d, h), "basalt", 0.34 + 0.05 * i, chamfer=0.12)
    for i in range(7):
        m.box((0, -40 - 2.4 * i, 9.4 - 1.35 * i), (34 + 1.2 * i, 2.6, 1.5), "basalt", 0.5 + 0.04 * (i % 2))
    for n, (w, d, z, h) in enumerate(TIERS):
        hw, hd = w * 0.8, d * 0.78
        m.box((0, 0, z + h / 2), (hw - 3, hd - 3, h), "coal", 0.42)
        m.box((0, 0, z + 0.7), (hw + 3, hd + 3, 1.6), "wine", 0.46, chamfer=0.1)
        for zz, row, u in ((0.36, "bark", 0.4), (0.8, "bark", 0.46), (0.95, "wine", 0.5)):
            m.box((0, 0, z + h * zz), (hw + 1.2, hd + 1.2, 1.3), row, u, chamfer=0.1)
        k = (9, 7, 5)[n]
        for s in (-1, 1):
            for x, st in bays(hw, k):
                m.box((x - st / 2, s * hd / 2, z + h / 2), (1.9, 1.9, h), "bark", 0.42, chamfer=0.15)
                for q in (-0.17, 0.17):
                    m.box((x + q * st, s * (hd / 2 - 0.6), z + h * 0.58), (0.5, 0.7, h * 0.42), "coal", 0.5)
            m.box((s * hw / 2, s * hd / 2, z + h / 2), (1.9, 1.9, h), "bark", 0.42, chamfer=0.15)
            for y, st in bays(hd, 5):
                m.box((s * hw / 2, y - st / 2, z + h / 2), (1.9, 1.9, h), "bark", 0.36, chamfer=0.15)
            for x, st in bays(hw, k):  # brackets under the eaves
                m.box((x - st / 2, s * (hd / 2 + 2.4), z + h - 1.2), (1.2, 5, 1.2), "wine", 0.4)
        roof(m, w, d, z + h, (13, 12, 19)[n], w * 0.085)
    for s in (-1, 1):  # horns: two great pairs from the ground, a pair on each roof
        horn(m, [(s * 58, -22, 2), (s * 78, -30, 14), (s * 88, -32, 34), (s * 86, -30, 56), (s * 74, -26, 74)], 6.4)
        horn(m, [(s * 64, 18, 2), (s * 92, 16, 20), (s * 106, 14, 46), (s * 104, 12, 74), (s * 90, 10, 98)], 7.6)
        horn(m, [(s * 44, -20, 42), (s * 58, -26, 48), (s * 66, -28, 60), (s * 63, -27, 74), (s * 54, -25, 84)], 4.2)
        horn(m, [(s * 26, -12, 70), (s * 37, -15, 76), (s * 43, -16, 88), (s * 40, -15, 101), (s * 33, -14, 110)], 3.2)
        horn(m, [(s * 17, 0, 100), (s * 26, 0, 104), (s * 31, 0, 113), (s * 28, 0, 124), (s * 22, 0, 131)], 2.6)


def glow(m):  # the lights of the shrine, same origin
    for n, (w, d, z, h) in enumerate(TIERS):
        hw, hd = w * 0.8, d * 0.78
        k = (9, 7, 5)[n]
        for i, (x, st) in enumerate(bays(hw, k)):
            if n == 0 and abs(x) < 17:
                continue  # the skull stands there
            if (i * 7 + n * 3) % 5 != 1:
                m.box((x, -hd / 2 + 0.9, z + h * 0.58), (st * 0.72, 0.4, h * 0.4), "fire", 0.5)
        for s in (-1, 1):
            for i, (y, st) in enumerate(bays(hd, 5)):
                if (i + n) % 3 != 1:
                    m.box((s * (hw / 2 - 0.9), y, z + h * 0.58), (0.4, st * 0.66, h * 0.4), "fire", 0.5)


def skull(m):  # the gate: 30 wide, 34 tall, chin at the origin, the mouth open
    m.orb((0, 3.4, 20.6), 13.4, "bone", 1, (1, 1, 0.76), 0.42)
    m.box((0, -6.4, 17.4), (22, 6, 3.4), "bone", 0.44, chamfer=0.3)  # brow
    for s in (-1, 1):
        m.box((s * 9.6, -5.4, 9.8), (6.4, 7, 5), "bone", 0.42, chamfer=0.32)  # cheek
        m.box((s * 8.8, 1.5, 4.2), (4.4, 13, 10), "bone", 0.34, chamfer=0.24)  # jaw
        m.plate([(s * a, b) for a, b in ((1.9, 11.2), (3.4, 16.4), (8.6, 16.2), (9.6, 12.4), (6.2, 9.8))], 3, "coal", 0.12, None, 0.2, 0.1, -8.4)
        m.tube([V((s * 11, 2, 25)), V((s * 19, 0, 24)), V((s * 26, -3, 30)), V((s * 27, -4, 40)), V((s * 21, -4, 49))], [3.6, 3.4, 2.7, 1.6, 0], lambda t, k: m.g("bone", 0.26 + 0.12 * (k % 3) + 0.2 * t), 7)
    m.box((0, -7.2, 7.7), (13, 4.4, 3.2), "bone", 0.44, chamfer=0.25)  # upper jaw
    m.plate([(-1.7, 9.2), (1.7, 9.2), (0, 12.6)], 2, "coal", 0.1, None, 0.2, 0.1, -9)
    for i in range(6):
        m.box((-5.5 + 2.2 * i, -8.9, 5.2), (1.8, 1.7, 3.6), "bone", 0.62, chamfer=0.22)
        m.box((-5.5 + 2.2 * i, -8.6, -0.2), (1.8, 1.6, 2.6), "bone", 0.54, chamfer=0.22)
    m.box((0, -6.6, -2.2), (15.5, 6, 3), "bone", 0.36, chamfer=0.25)
    m.box((0, 4, 5), (12, 6, 14), "coal", 0.2)


def skull_glow(m):  # fire in its eyes and its throat
    for s in (-1, 1):
        m.gem((s * 5.7, -9.3, 13.2), 1.5, 1.5, "fire", 6, u=0.6)
    m.box((0, 0.4, 3), (11.5, 1, 7), "fire", 0.6)


def rib(m):  # one rib of something huge, 46 tall, leaning over the water to -X
    p = [V((0, 0, -4)), V((5, 0, 12)), V((4, 0, 28)), V((-5, 0, 40)), V((-17, 0, 46))]
    m.tube(p, [3.2, 3.0, 2.5, 1.7, 0], lambda t, k: m.g("bone", 0.24 + 0.1 * (k % 3) + 0.22 * t), 6)


def causeway(m):  # 26 wide, 210 long, from the steps to -Y
    for i in range(15):
        m.box((0, -7 - 14 * i, -0.9 + 0.12 * (i % 2)), (26 - 0.8 * (i % 3), 13.6, 2.2), "basalt", 0.44 + 0.05 * (i % 3), chamfer=0.1)
        for s in (-1, 1):
            if i % 2 == 0:
                m.box((s * 12.2, -7 - 14 * i, 1.6), (2, 2, 4), "basalt", 0.5, chamfer=0.2)


def arrow(m):  # the fire arrow: 17 long, tip at -Y, middle of the head at the origin
    E = [(0, -8.4), (3.6, 1.2), (5.4, 5.2), (2.1, 3.2), (0.9, 5.4)]  # half outline of the head
    for s in (-1, 1):
        for f in (-1, 1):
            q = [V((s * x, y, 0)) for x, y in E]
            r = [V((0, -8.4, 0)), V((0, -1.5, f * 1.5)), V((0, 5.4, f * 0.9))]
            m.face([q[0], q[1], r[1]], m.g("fire", 0.95))
            m.face([q[1], q[3], r[1]], m.g("fire", 0.8))
            m.face([q[1], q[2], q[3]], m.g("fire", 0.55))
            m.face([q[3], q[4], r[2], r[1]], m.g("fire", 0.7))
    m.tube([(0, 4.5, 0), (0, 13, 0)], [0.8, 0.35], lambda t, k: m.g("fire", 0.8 - 0.4 * t), 5)


def bow(m):  # the bow of fire, in the YZ plane, shooting to -Y, grip at the origin, 15 tall
    n = 20
    path, w = [], []
    for i in range(n + 1):
        a = 2 * i / n - 1
        bend = 4.6 * a * a - 1.7 * max(0, abs(a) - 0.78) * 5  # recurved tips
        path.append(V((0, bend + 0.16 * math.sin(i * 2.4), 7.6 * a)))
        w.append(0 if i in (0, n) else 0.55 + 0.75 * (1 - abs(a)) ** 0.7)
    m.ribbon(path, w, (1, 0, 0), 0.8, ("fire", "orange"), 0.6, 0.75)
    for i in range(2, n - 1, 2):
        d = V((0, -0.55, (1 if path[i].z > 0 else -1) * 0.9))
        m.spike(path[i] + V((0, -0.2, 0)), d, 0.4, 1.5 + 0.7 * (i % 4 == 0), (0, 0, 0), ("fire", "sun"), 4, 0.5)


def finger(m, pts, r0, r1, row="clay"):
    m.tube([V(p) for p in pts], [r0 + (r1 - r0) * i / (len(pts) - 1) for i in range(len(pts))], lambda t, k: m.g(row, 0.5), 5)


def palms(m):  # his palms pressed together before his chin, seen in close-up (man 10.3 tall; the wrists at the origin; plain colour)
    for s in (-1, 1):
        for i, (tip, y) in enumerate(((2.0, -0.42), (2.22, -0.1), (2.08, 0.22), (1.75, 0.52))):
            finger(m, [(s * 0.72, y, 0.35), (s * 0.55, y, 1.0), (s * 0.3, y, 1.6), (s * 0.1, y, tip)], 0.27 - 0.02 * i, 0.12)
        m.slab([(s * 0.98, -0.5, -0.5), (s * 1.0, 0.65, -0.5), (s * 0.74, 0.7, 0.55), (s * 0.7, -0.62, 0.55)], 0.5, "clay")
        finger(m, [(s * 0.75, -0.55, -0.3), (s * 0.5, -0.82, 0.2), (s * 0.2, -0.86, 0.75), (s * 0.08, -0.8, 1.05)], 0.26, 0.14)
        m.slab([(s * 0.72, -0.35, -1.5), (s * 0.72, 0.5, -1.5), (s * 0.95, 0.6, -0.45), (s * 0.95, -0.45, -0.45)], 0.62, "clay")


def two(m):  # two raised fingers, their root at the origin (plain colour)
    finger(m, [(-0.2, 0, -0.25), (-0.24, 0, 0.35), (-0.3, -0.03, 0.95)], 0.21, 0.13)
    finger(m, [(0.18, 0, -0.25), (0.22, 0, 0.32), (0.3, -0.03, 0.86)], 0.21, 0.13)


PROPS = {"JagShrine": shrine, "JagShrineGlow": glow, "JagSkull": skull, "JagSkullGlow": skull_glow, "JagRib": rib, "JagCauseway": causeway, "JagArrow": arrow, "JagBow": bow, "JagPalms": palms, "JagTwo": two}
