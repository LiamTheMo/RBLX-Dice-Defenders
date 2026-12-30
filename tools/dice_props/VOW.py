"""Set of the film S05 "The Promise" (docs/DROP_CUTSCENES.md, storyboard Assets/Models/Enemies/_v2/_heroes/Yotta_film.png): a rainy night at the foot of a long
stair, the gate on top of it, a lamp, pillars with banners, a ring between giant fingertips, hundreds of eyes, his sword with and without its cloth, raindrops
that are cut in two. Everything looks to -Y; the stair climbs to +Y. The swords are modelled in his closed right hand at rest."""
import os

from .kit import MOVE, ROT, V, Matrix, math

rnd = lambda i, s=0.0: (math.sin(i * 12.99 + s * 78.23) * 43758.55) % 1
STEPS, DEEP, HIGH, WIDE = 56, 3.0, 1.7, 42.0  # the stair: steps, tread, riser, half its width


# The place -----------------------------------------------------------------------------------------------------------------------------------------------------

def stair(m):
    for i in range(STEPS):
        y, z = i * DEEP, i * HIGH
        n = 6
        for k in range(n):  # slabs, every one a little different
            x0, x1 = -WIDE + 2 * WIDE * k / n, -WIDE + 2 * WIDE * (k + 1) / n
            d = 0.12 * (rnd(i * 7 + k) - 0.5)
            m.face([(x0, y, z), (x1, y, z), (x1, y, z + HIGH - 0.2), (x0, y, z + HIGH - 0.2)], m.g("basalt", 0.12 + d))
            m.face([(x0, y, z + HIGH - 0.2), (x1, y, z + HIGH - 0.2), (x1, y + 0.3, z + HIGH), (x0, y + 0.3, z + HIGH)], m.g("mauve", 0.5 + d))
            m.face([(x0, y + 0.3, z + HIGH), (x1, y + 0.3, z + HIGH), (x1, y + DEEP, z + HIGH), (x0, y + DEEP, z + HIGH)], m.g("basalt", 0.42 + d))
    L, H = STEPS * DEEP, STEPS * HIGH
    for s in (1, -1):
        for i in range(0, STEPS, 7):  # the walls beside it go up in blocks
            y, z = i * DEEP, i * HIGH
            m.box((s * (WIDE + 3), y + 3.5 * DEEP, z / 2 + 3.4), (6, 7 * DEEP, z + 7 * HIGH + 7), "basalt", 0.34, 0.34)
            m.box((s * (WIDE + 3), y + 3.5 * DEEP, z + 7 * HIGH + 7.3), (7.4, 7 * DEEP + 0.8, 1.2), "basalt", 0.52, 0.4)
    m.box((0, L + 20, H - 1), (2 * WIDE + 60, 40, 2), "basalt", 0.4, 0.4)


def shine(m, side=0, seed=0):
    """The light of the gate on the wet steps: broken dashes, most of them in the middle."""
    for i in range(STEPS):
        for k in range(3):
            j = i * 3 + k + seed
            x = (rnd(j, 1) - 0.5) * (7 + 22 * rnd(j, 2) ** 3) + side
            w = 0.8 + 5.5 * rnd(j, 3) ** 2
            y, z = i * DEEP, i * HIGH
            t = y + 0.4 + 1.9 * rnd(j, 4)
            if k == 2:
                m.box((x, y - 0.02, z + HIGH - 0.25), (w, 0.08, 0.16), "white", 0.6, 0.1)
            else:
                m.box((x, t, z + HIGH + 0.02), (w, 0.22 + 0.3 * rnd(j, 5), 0.06), "white", 0.6, 0.1)


def treads(m, x0, x1, whole):
    """What a great light does to the steps: whole = the steps burn, else only their edges."""
    for i in range(STEPS):
        y, z = i * DEEP, i * HIGH
        for s in ((1,) if x0 < 0 else (1, -1)):
            c, w = s * (x0 + x1) / 2, x1 - x0
            m.box((c, y - 0.03, z + HIGH - (HIGH / 2 if whole else 0.2)), (w, 0.1, HIGH if whole else 0.4), "white", 0.6, 0.1)
            if whole:
                m.box((c, y + DEEP / 2, z + HIGH + 0.03), (w, DEEP, 0.1), "white", 0.6, 0.1)


def glints(m):
    """The same on the wet floor: 12 wide, 60 long, thinner to the front."""
    for i in range(70):
        y = -60 * rnd(i, 1)
        x = (rnd(i, 2) - 0.5) * (3 + 9 * rnd(i, 3))
        m.box((x, y, 0.03), (0.5 + 3.2 * rnd(i, 4) ** 2, 0.16 + 0.5 * rnd(i, 5), 0.06), "white", 0.6, 0.1)


def roof(m, c, hx, hy, h, lift, row="mauve", u=0.36):
    """A hipped roof that bends up at its corners."""
    C, rings = V(c), []
    for t in (0.0, 0.16, 0.4, 0.7, 1.0):
        e = 1 - 0.82 * t ** 0.8
        r = []
        for a, b in ((-1, -1), (-0.6, -1), (0, -1), (0.6, -1), (1, -1), (1, 0), (1, 1), (0.6, 1), (0, 1), (-0.6, 1), (-1, 1), (-1, 0)):
            edge = max(0.0, abs(a) + abs(b) - 1.0)
            r.append(C + V((a * (hx * e + 0.18 * hx * t), b * hy * (1 - 0.94 * t ** 0.8), h * t ** 1.35 + lift * edge ** 2 * (1 - t) ** 2.4)))
        rings.append(r)
    n = 12
    under = [p - V((0, 0, h * 0.09)) for p in rings[0]]
    for a, b in zip([under] + rings, rings):
        for i in range(n):
            j = (i + 1) % n
            q = [a[i], a[j], b[j], b[i]]
            if (q[0] - q[3]).length + (q[1] - q[2]).length > 1e-6:
                m.lit(q, row, sum(q, V()) / 4 - C + V((0, 0, h * 0.4)), u, 0.4)
    m.lit(under, row, (0, 0, -1), 0.1, 0.1)
    m.lit(rings[-1], row, (0, 0, 1), u, 0.4)
    top = rings[-1]
    m.box((C.x, C.y, C.z + h * 1.03), (2 * abs(top[4].x - C.x) + 2.4, 1.6, 1.8), row, u + 0.12, 0.4)


def gate(m):  # 96 wide, 56 high, its foot in the middle
    m.box((0, 0, 1.5), (92, 26, 3), "basalt", 0.4, 0.4)
    m.box((0, 0, 4), (84, 22, 2), "basalt", 0.46, 0.4)
    for x in (-36, -24, -11, 11, 24, 36):
        m.lathe([(1.9, 24, "mauve"), (1.7, 23, "mauve"), (1.7, 7, "mauve"), (2.3, 6, "mauve"), (2.3, 5, "mauve")], 8, (x, -8, 0), 0.39, 0.4, 0.36)
    for s in (1, -1):
        m.box((s * 24, 2, 14), (27, 6, 19), "void", 0.36, 0.3)
    m.box((0, 2, 22.6), (22, 6, 3.4), "void", 0.36, 0.3)
    m.box((0, -7, 25.3), (84, 4, 2.4), "mauve", 0.5, 0.36)
    roof(m, (0, 0, 26.4), 50, 18, 11, 6)
    m.box((0, 0, 39), (46, 12, 7), "void", 0.4, 0.3)
    roof(m, (0, 0, 42.4), 34, 13, 10, 5)


def gate_glow(m):
    m.box((0, 2, 13), (21.6, 1, 16.2), "white", 0.6, 0.1)
    for s in (1, -1):
        for x in (17.5, 30):
            m.box((s * x, -1.4, 13), (6, 0.6, 9), "white", 0.5, 0.1)
        m.box((s * 10, -6.4, 39), (7, 0.6, 3.6), "white", 0.5, 0.1)


def pillar(m):  # 46 high
    for z, s, h, u in ((1.6, 19, 3.2, 0.36), (4.4, 15.5, 2.4, 0.44), (6.8, 13, 2.4, 0.4)):
        m.box((0, 0, z), (s, s, h), "basalt", u, 0.4, 0.06)
    for i in range(5):
        k = 10.4 - 0.25 * i
        m.box((0.2 * (rnd(i) - 0.5), 0, 11.5 + 6.4 * i), (k, k, 6.2), "basalt", 0.36 + 0.1 * rnd(i, 1), 0.4, 0.05)
    for z, s, h, u in ((41.2, 12, 1.8, 0.5), (43, 14.4, 1.8, 0.56), (45, 12.6, 2.2, 0.46)):
        m.box((0, 0, z), (s, s, h), "basalt", u, 0.4, 0.08)
    m.box((0, -7, 38.4), (9.4, 0.7, 0.7), "slate", 0.5, 0.4)


def mark(m, y, k=1.0, z=0.0, row="lilac"):
    """The sign of the die: a sword through a ring, a small wing on both sides."""
    P = lambda *p: [(k * a, y, z + k * b) for a, b in p]
    d = 0.24 * k
    for i in range(14):
        a, b = math.tau * i / 14, math.tau * (i + 1) / 14
        m.slab(P(*((r * math.cos(t), r * math.sin(t)) for r, t in ((1.5, a), (1.5, b), (1.16, b), (1.16, a)))), d, row, u=0.7, k=0.2)
    m.slab(P((-0.2, 1.9), (0.2, 1.9), (0.2, -2.3), (0, -2.9), (-0.2, -2.3)), d, row, u=0.8, k=0.2)
    m.slab(P((-0.75, 2.1), (0.75, 2.1), (0.75, 1.8), (-0.75, 1.8)), d, row, u=0.8, k=0.2)
    m.slab(P((-0.16, 3.0), (0.16, 3.0), (0.16, 2.1), (-0.16, 2.1)), d, row, u=0.7, k=0.2)
    for s in (1, -1):
        m.slab(P((s * 1.5, 0.2), (s * 2.6, 1.0), (s * 2.4, 0.2), (s * 1.9, -0.3), (s * 1.4, -0.4))[::s], d, row, u=0.7, k=0.2)


def banner(m):  # 8 wide, 21 long, hangs from its foot
    xs = [-4, -2, 0, 2, 4]
    zs = [0, -4.5, -9, -13.5, -18]
    at = lambda x, z: V((x * (1 + 0.012 * z), 0.35 * math.sin(x * 0.9 + z * 0.3) * min(1, -z / 5), z - (3.4 * (abs(x) / 4) if z < -17 else 0)))
    for i in range(4):
        for k in range(4):
            a, b, c, d = at(xs[k], zs[i]), at(xs[k + 1], zs[i]), at(xs[k + 1], zs[i + 1]), at(xs[k], zs[i + 1])
            for off in (0, 0.2):
                m.lit([p + V((0, off, 0)) for p in (a, b, c, d)], "purple", (0, -1 if off == 0 else 1, 0), 0.4 + 0.12 * (k % 2), 0.2)
    edge = [at(x, zs[0]) for x in xs] + [at(4, z) for z in zs[1:]] + [at(x, zs[-1]) for x in xs[-2::-1]] + [at(-4, z) for z in zs[-2:0:-1]]
    for a, b in zip(edge, edge[1:] + edge[:1]):
        m.face([a, b, b + V((0, 0.2, 0)), a + V((0, 0.2, 0))], m.g("purple", 0.5))
    mark(m, -0.42, 1.25, -8.4)


def ruins(m, seed=0):  # 170 wide, 34 high: what stands dark in the back
    m.box((0, 0, 4), (170, 6, 8), "void", 0.3, 0.3)
    for i in range(12):
        x = -80 + 14.5 * i + 5 * rnd(i, seed)
        h = 13 + 20 * rnd(i, seed + 1)
        w = 5 + 3 * rnd(i, seed + 2)
        m.box((x, -1, h / 2), (w, w, h), "void", 0.36, 0.34)
        m.box((x, -1, h + 0.8), (w + 2.6, w + 2.6, 1.8), "void", 0.46, 0.34)
        if rnd(i, seed + 3) > 0.5:
            m.box((x + 0.8, -1, h + 2.8), (w * 0.7, w * 0.7, 2.6), "void", 0.36, 0.34)


def lamp(m):  # a broken pillar with an iron arm; the lantern hangs at (9.5, -1, 19.6)
    for z, s, h, u in ((1.4, 17, 2.8, 0.36), (4, 13.6, 2.6, 0.44), (6.4, 11.4, 2.4, 0.4)):
        m.box((0, 0, z), (s, s, h), "basalt", u, 0.4, 0.06)
    for i in range(6):
        k = 9 - 0.2 * i
        m.box((0.3 * (rnd(i, 3) - 0.5), 0, 10.6 + 5.6 * i), (k, k, 5.4), "basalt", 0.36 + 0.1 * rnd(i, 4), 0.4, 0.05)
    m.tube([(4, -1, 26), (6.6, -1, 28.2), (9.5, -1, 27.6), (9.5, -1, 25.4)], [0.5, 0.5, 0.45, 0.35], lambda t, k: m.g("slate", 0.3 + 0.12 * k), 5)
    m.tube([(4, -1, 21.6), (7.4, -1, 26.4)], [0.36, 0.3], lambda t, k: m.g("slate", 0.3 + 0.12 * k), 5)
    c = (9.5, -1, 0)
    m.lathe([(0, 25.6, "slate"), (0.8, 25, "slate"), (1.1, 24.4, "slate"), (3.5, 22.6, "slate"), (3.3, 22, "slate"), (0, 22, "slate")], 6, c, 0, 0.45, 0.4)
    m.lathe([(0, 17.2, "slate"), (2.2, 17.2, "slate"), (2.4, 16.6, "slate"), (1.2, 15.8, "slate"), (0.4, 15, "slate"), (0, 14.6, "slate")], 6, c, 0, 0.4, 0.4)
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), math.sin(a), 0))
        m.tube([V(c) + d * 3 + V((0, 0, 22.1)), V(c) + d * 2.2 + V((0, 0, 17))], [0.26, 0.26], lambda t, k: m.g("slate", 0.35 + 0.1 * k), 4)


def lamp_glow(m):
    m.lathe([(0, 22, "white"), (2.7, 22, "white"), (1.95, 17.1, "white"), (0, 17.1, "white")], 6, (9.5, -1, 0), 0, 0.6, 0.1)


def seat(m):  # two old steps: the upper one is 3.4 high, its edge at y = -5
    m.box((0, 2, 0.8), (30, 22, 1.6), "basalt", 0.4, 0.4, 0.1)
    m.box((-1, 3.6, 2.5), (22, 17, 1.8), "basalt", 0.46, 0.4, 0.12)


def bowl(m):  # a stone post with a bowl, 9 high
    m.box((0, 0, 1), (8, 8, 2), "basalt", 0.4, 0.4, 0.08)
    m.box((0, 0, 4), (5.4, 5.4, 4.4), "basalt", 0.36, 0.4, 0.06)
    m.box((0, 0, 7), (7.4, 7.4, 1.6), "basalt", 0.52, 0.4, 0.1)
    m.lathe([(2.2, 8.9, "slate"), (3, 9, "slate"), (2.2, 7.8, "slate"), (0, 7.8, "slate")], 8, (0, 0, 0), 0, 0.5, 0.4)


def flame(m, seed=0):  # stands on its foot, 7 high
    for i, (x, y, h, w) in enumerate(((0, 0, 7, 3), (1, -0.5, 4.6, 2), (-1.1, -0.3, 5, 2.1), (0.2, 0.9, 4.2, 2.2))):
        m.flame((x, y, 0), h, w, 0.3 * (1 if (i + seed) % 2 else -1), ("white", "lilac"), (0.4 * math.sin(i), -1, 0), thick=0.6)


# The ring ------------------------------------------------------------------------------------------------------------------------------------------------------

def ring(m):  # radius 5, stands upright
    n, prof = 28, ((5.0, -1.3), (5.56, -0.8), (5.56, 0.8), (5.0, 1.3), (4.6, 1.1), (4.6, -1.1))
    P = [[V((r * math.cos(math.tau * i / n), y, r * math.sin(math.tau * i / n))) for r, y in prof] for i in range(n)]
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        mid = V((math.cos(math.tau * (i + 0.5) / n), 0, math.sin(math.tau * (i + 0.5) / n)))
        for k in range(6):
            q = (k + 1) % 6
            r0 = (prof[k][0] + prof[q][0]) / 2 - 5.02
            out = mid * r0 * 3 + V((0, (prof[k][1] + prof[q][1]) / 2, 0))
            m.lit([a[k], b[k], b[q], a[q]], "ash" if k in (1, 2) else "steel", out, 0.62 + 0.16 * (rnd(i * 6 + k) - 0.5), 0.42)


def fingers(m):
    """Thumb, first and middle finger hold it, the next one waits; warm skin, the camera is 20 away."""
    def one(a, b, r, nail, bend=(0, 0, 0)):
        a, b, B = V(a), V(b), V(bend)
        d = (b - a).normalized()
        N = V(nail)
        N = (N - d * N.dot(d)).normalized()
        S = d.cross(N)
        L = (b - a).length
        at = lambda t: a + (b - a) * t + B * math.sin(math.pi * t)
        ts = [(0, 1.0), (0.3, 1.02), (0.5, 1.1), (0.62, 1.04), (0.78, 1.0), (1 - 0.8 * r / L, 0.94), (1 - 0.4 * r / L, 0.74), (1 - 0.12 * r / L, 0.42)]
        n = 12
        rows = [[at(t) + (S * math.cos(math.tau * i / n) + N * math.sin(math.tau * i / n) * 0.92) * r * k for i in range(n)] for t, k in ts]
        for p, q, (t, _) in zip(rows, rows[1:], ts):
            c = at(t)
            for i in range(n):
                j = (i + 1) % n
                f = [p[i], p[j], q[j], q[i]]
                m.lit(f, "terra", sum(f, V()) / 4 - c, 0.66, 0.36)
        for i in range(n):
            m.lit([rows[-1][i], rows[-1][(i + 1) % n], b], "terra", d, 0.66, 0.36)
        m.lit(rows[0], "terra", -d, 0.3, 0.1)
        # the nail: a grid that follows the finger
        w = r * 0.62
        rows = []
        for y, wide, h in ((-0.95, 0.82, 0.84), (-0.2, 1.0, 0.95), (0.6, 0.94, 0.86), (1.15, 0.62, 0.62), (1.32, 0.3, 0.46)):
            rows.append([at(1 - 0.95 * r / L) + d * w * y + S * w * wide * x + N * r * (h * (0.92 - 0.2 * (wide * x) ** 2) + (0.1 if abs(x) < 1 and -0.9 < y < 1.3 else -0.02)) for x in (-1, -0.6, 0, 0.6, 1)])
        for p, q in zip(rows, rows[1:]):
            for i in range(4):
                f = [p[i], p[i + 1], q[i + 1], q[i]]
                m.lit(f, "terra", N, 0.84, 0.16)

    one((-18, 0.4, -14.5), (-4.4, -0.2, -3.2), 4.0, (-0.5, -1, 0.7), (-1.2, 0, 1.4))
    one((20, 0.6, 16.5), (4.0, 0.0, 3.7), 3.8, (0.2, -1, 0.75), (1, 0, 1.4))
    one((16, 1.6, -17), (3.0, 0.6, -5.0), 3.8, (0.7, -1, 0.2), (1.4, 0, 0.6))
    one((28, 6, -8), (11.4, 5, -1.2), 3.6, (0.4, -1, 0.5), (0, 0, 1.8))


# The eyes ------------------------------------------------------------------------------------------------------------------------------------------------------

def eye(m, x, z, w, tip=0.36, y=0.0):
    """Two angry leaves of light, w = from the middle to the outer corner."""
    for s in (1, -1):
        P = lambda *p: [(x + s * w * a, y, z + w * b) for a, b in p][::s]
        m.slab(P((0.2, -0.16), (0.52, -0.12), (0.86, 0.1), (1.0, tip + 0.06), (0.6, 0.16)), 0.12 * w, "white", u=0.7, k=0.1)


def eyes(m, seed):  # a row of pairs, 92 wide
    for i in range(11):
        eye(m, -46 + 92 * (i + 0.2 + 0.6 * rnd(i, seed)) / 11, 2.6 * (rnd(i, seed + 1) - 0.5), 1.1 + 0.9 * rnd(i, seed + 2) ** 2)


# His things ----------------------------------------------------------------------------------------------------------------------------------------------------

FIST = V((-1.8, -0.12, 4.15))  # the hollow of his right fist at rest; the blade points to -Y
HOLD = MOVE(*FIST) @ ROT(90, "X")  # +Z of a sword -> -Y


def grip(m):
    m.box((0, 0, 0), (0.3, 0.36, 1.5), "purple", 0.34, 0.4, 0.2)
    for i in range(5):
        for s in (1, -1):
            m.gem((0, s * 0.19, -0.52 + 0.26 * i), 0.09, 0.12, "lilac", u=0.6)
    m.lathe([(0, -0.78, "steel"), (0.3, -0.78, "steel"), (0.34, -0.92, "steel"), (0.3, -1.1, "steel"), (0, -1.1, "steel")][::-1], 8, (0, 0, 0), 0.39, 0.6, 0.4)
    m.lathe([(0, 0.98, "steel"), (0.34, 0.98, "steel"), (0.62, 0.88, "steel"), (0.62, 0.78, "steel"), (0, 0.72, "steel")], 10, (0, 0, 0), 0, 0.6, 0.4)


def sword(m):
    m.at(HOLD)
    grip(m)
    m.ribbon([(0, 0, 0.9), (0, 0, 2.6), (0, 0, 4.9), (0, 0, 5.9)], [0.52, 0.5, 0.44, 0], (1, 0, 0), 0.5, ("lilac", "clay"), 0.5, 1.0)
    m.at(Matrix())


def blade(m):  # the light along its edge
    m.at(HOLD)
    m.ribbon([(0, 0.17, 0.98), (0, 0.17, 2.6), (0, 0.13, 4.9), (0, 0, 6.15)], [0.24, 0.24, 0.22, 0], (1, 0, 0), 0.6, ("white", "white"), 0.5, 1.0)
    m.at(Matrix())


def wrapped(m):
    """The same sword in strips of white cloth, one end hangs loose."""
    m.at(HOLD)
    grip(m)
    n, N = 6, 9
    for i in range(N):
        z0, z1 = 0.94 + 5.0 * i / N, 0.94 + 5.0 * (i + 1) / N
        r = 0.4 * (1 - 0.72 * (i / N) ** 2)
        tilt = 0.32 * r / 0.4
        lo = [V((r * 0.92 * math.cos(math.tau * k / n), r * 0.7 * math.sin(math.tau * k / n), z0 - 0.1 + tilt * math.cos(math.tau * k / n))) for k in range(n)]
        hi = [V((r * 1.12 * math.cos(math.tau * k / n), r * 0.86 * math.sin(math.tau * k / n), z1 + 0.06 + tilt * math.cos(math.tau * k / n))) for k in range(n)]
        for k in range(n):
            j = (k + 1) % n
            q = [lo[k], lo[j], hi[j], hi[k]]
            m.lit(q, "white" if i % 2 else "lilac", (q[0] + q[1]) / 2 - V((0, 0, z0)), 0.5 if i % 2 else 0.86, 0.36)
        m.lit(hi, "white", (0, 0, 1), 0.5, 0.3)
        m.lit(lo, "white", (0, 0, -1), 0.2, 0.3)
    m.gem((0, 0, 5.9), 0.13, 0.3, "white")
    m.ribbon([(0.3, 0, 1.3), (0.66, 0.1, 1.6), (0.84, 0.2, 2.2), (0.7, 0.24, 2.9), (0.86, 0.2, 3.5)], [0.3, 0.36, 0.34, 0.3, 0], (1, 0.2, 0), 0.08, ("white", "lilac"), 0.4, 1.0)
    m.at(Matrix())


def cloth(m, seed=0, turns=1.1, L=9.0, r=5.4, w=0.95):
    """A long strip of cloth that whirls round the middle; it stands on nothing."""
    N = 18
    path, ws = [], []
    for i in range(N + 1):
        t = i / N
        a = math.tau * turns * t + seed
        k = r * (0.62 + 0.5 * t + 0.13 * math.sin(7 * t + seed))
        path.append((k * math.cos(a), k * math.sin(a), L * (t - 0.5) + 1.5 * math.sin(9 * t + 2 * seed)))
        ws.append(w * math.sin(math.pi * t) ** 0.7 if 0 < i < N else 0)
    m.ribbon(path, ws, (0, 0, 1), 0.08, ("white", "lilac"), 0.35, 1.0, side=(0.25 * math.cos(seed), 0.25 * math.sin(seed), 1))


# Rain ----------------------------------------------------------------------------------------------------------------------------------------------------------

DROP = ((0, 1.5), (0.16, 0.9), (0.42, 0.25), (0.62, -0.3), (0.58, -0.72), (0.34, -1.0), (0, -1.1))  # radius, height


def drop(m, part=0):  # part 1 = what is left above the cut, -1 = below it
    pr = [(r, z, "lilac" if i % 2 else "white") for i, (r, z) in enumerate(DROP)]
    if part > 0:
        pr = pr[:3] + [(0.5, 0.0, "white"), (0, 0.0, "white")]
    elif part < 0:
        pr = [(0, 0.0, "white"), (0.5, 0.0, "lilac")] + pr[3:]
    m.lathe(pr, 7, (0, 0, 0), 0.3, 0.66, 0.4)


PROPS = {"VowStair": stair, "VowShine": shine, "VowTreadsIn": lambda m: treads(m, -15, 15, True), "VowTreadsOut": lambda m: treads(m, 15, 41, False), "VowGlints": glints, "VowGate": gate, "VowGateGlow": gate_glow, "VowPillar": pillar,
         "VowBanner": banner, "VowRuins": ruins, "VowRuinsB": lambda m: ruins(m, 9), "VowLamp": lamp, "VowLampGlow": lamp_glow, "VowSeat": seat, "VowBowl": bowl, "VowFlame": flame, "VowFlameB": lambda m: flame(m, 1),
         "VowRing": ring, "VowFingers": fingers, "VowEyesA": lambda m: eyes(m, 3), "VowEyesB": lambda m: eyes(m, 13), "VowEyesC": lambda m: eyes(m, 27), "VowEyesBig": lambda m: eye(m, 0, 0, 9, 0.42),
         "VowSword": sword, "VowBlade": blade, "VowWrapped": wrapped, "VowClothA": cloth, "VowClothB": lambda m: cloth(m, 2.2, -0.9, 6.0, 6.0, 0.8), "VowClothC": lambda m: cloth(m, 4.0, 0.55, 4.0, 4.4, 0.75),
         "VowDrop": drop, "VowDropTop": lambda m: drop(m, 1), "VowDropLow": lambda m: drop(m, -1)}
