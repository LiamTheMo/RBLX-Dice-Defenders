"""C21 Clay Scribe: sun-baked clay tablets with pressed wedges, a cut reed pen, bricks, amber light. After its mockup sheet (_overhaul_v3/uruk/C21_die.png)."""
import random

from .kit import MOVE, ROT, V, Matrix, math

CLAY, DARK, REED, GLOW = "loam", "rust", "sand", ("sun", "fire")
rad = math.radians


def mark(m, x, y, k):  # pressed wedge on a face that looks to +Z of the frame
    m.slab([(x - 0.42 * k, y + 0.3 * k, 0), (x + 0.42 * k, y + 0.08 * k, 0), (x - 0.36 * k, y - 0.32 * k, 0)], 0.1, CLAY, None, 0.03, 0.05)


def tablet(m, w=3.2, d=2.3, h=0.7, rows=2, n=3, seed=0, u=0.44):  # lies flat, top at z = h / 2
    R = random.Random(seed)
    c = 0.26 * d
    P = [(-w / 2 + c, -d / 2), (w / 2 - c * 0.7, -d / 2), (w / 2, -d / 2 + c * 0.8), (w / 2 - 0.05 * w, d / 2 - c * 0.6), (w / 2 - c, d / 2), (-w / 2 + c * 0.7, d / 2), (-w / 2, d / 2 - c), (-w / 2, -d / 2 + c)]
    P = [(x + R.uniform(-0.06, 0.06) * w, y + R.uniform(-0.05, 0.05) * d) for x, y in P]
    q = 0.86
    N = len(P)
    A, B, C = [(x, y, -h / 2) for x, y in P], [(x, y, h * 0.18) for x, y in P], [(x * q, y * q, h / 2) for x, y in P]
    for i in range(N):
        j = (i + 1) % N
        o = V((P[i][0] + P[j][0], P[i][1] + P[j][1], 0))
        m.lit([A[i], A[j], B[j], B[i]], CLAY, o, u - 0.16)
        m.lit([B[i], B[j], C[j], C[i]], CLAY, o.normalized() + V((0, 0, 1)), u + 0.16)
    m.lit(C, CLAY, (0, 0, 1), u)
    m.lit(A[::-1], CLAY, (0, 0, -1), 0.1)
    base = m.m.copy()
    m.at(base @ MOVE(0, 0, h / 2 + 0.01))
    for r in range(rows):
        for i in range(n):
            mark(m, (i - (n - 1) / 2) * w * 0.24, (0.5 * (rows - 1) - r) * d * 0.34, min(w, d) * 0.28)
    m.at(base)


def pen(m, k=1.0):  # cut reed along X, point to +X
    base = m.m.copy()
    m.at(base @ Matrix.Diagonal((k, k, k, 1)) @ ROT(90, "Y"))
    m.tube([(0, 0, -2.0), (0, 0, 0), (0, 0, 1.1)], [0.36, 0.34, 0.33], lambda t, q: m.g(REED, 0.42 + 0.12 * (q % 3)), 7)
    m.tube([(0, 0, 1.05), (0.02, 0, 1.6), (0.12, 0, 2.6)], [0.33, 0.27, 0], lambda t, q: m.g(REED, 0.6 + 0.1 * (q % 3)), 7)
    m.lathe([(0, -0.7, DARK), (0.44, -0.7, DARK), (0.44, -0.25, DARK), (0, -0.25, DARK)], 7, u=0.4)
    m.at(base)


def desk(m):  # two tablets and the pen lie round the die
    m.at(MOVE(-4.0, -1.4, 0.4) @ ROT(18, "Z"))
    tablet(m, 3.0, 2.0, 0.8, 1, 3, 3)
    m.at(MOVE(3.4, -3.3, 0.45) @ ROT(-10, "Z"))
    tablet(m, 3.7, 2.7, 0.9, 2, 3, 5)
    m.at(MOVE(-1.4, -4.6, 0.36) @ ROT(-26, "Z"))
    pen(m, 0.95)
    m.at(MOVE(4.4, 1.5, 0.35) @ ROT(40, "Z"))
    tablet(m, 2.4, 1.7, 0.7, 1, 3, 8, 0.36)
    m.at(Matrix())


def breakout(m):  # a slab of clay breaks open round the die
    R = random.Random(4)
    n = 9
    for i in range(n):
        a0, a1 = rad(360 * i / n + 3), rad(360 * (i + 1) / n - 2)
        lift = 0.16 + 0.26 * R.random()
        r0, r1 = 1.7 + 0.5 * R.random(), 4.7 + 0.7 * R.random()
        P = [(r0 * math.cos(a0), r0 * math.sin(a0)), (r1 * math.cos(a0), r1 * math.sin(a0)), (r1 * 1.04 * math.cos((a0 + a1) / 2), r1 * 1.04 * math.sin((a0 + a1) / 2)), (r1 * math.cos(a1), r1 * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))]
        top = [(x, y, 1.0 + lift * (r1 - math.hypot(x, y))) for x, y in P]
        bot = [(x * 1.02, y * 1.02, 0) for x, y in P]
        for k in range(5):
            j = (k + 1) % 5
            mid = V(((P[k][0] + P[j][0]) / 2, (P[k][1] + P[j][1]) / 2, 0))
            ctr = V((sum(p[0] for p in P) / 5, sum(p[1] for p in P) / 5, 0))
            m.lit([bot[k], bot[j], top[j], top[k]], CLAY, mid - ctr, 0.2)
        m.lit(top, CLAY, (0, 0, 1), 0.34 + 0.1 * (i % 3))
        m.lit(bot[::-1], CLAY, (0, 0, -1), 0.1)
    m.cracks(0.3, 6.4, 9, "sun", 0.7, 0.1, 2)
    for i in range(9):
        a = rad(40 * i + 15)
        c, s = math.cos(a), math.sin(a)
        r, z = 4.6 + R.random(), 1.6 + 3.0 * R.random()
        m.spike((r * c, r * s, z), (-c, -s, -0.6), 0.42, 1.2 + 0.5 * R.random(), (0, 0, 0), (CLAY, "terra"), 3, 0.4)
    m.at(Matrix())


def rays(m, n, r, L, y=0.6):
    for i in range(n):
        a = rad(360 * i / n + 8)
        c, s, q = math.cos(a), math.sin(a), L if i % 2 else L * 0.55
        m.ribbon([(r * c, y, r * s), ((r + 0.65 * q) * c, y - 0.1, (r + 0.65 * q) * s), ((r + q) * c, y, (r + q) * s)], [0.05, 0.42, 0.12], (0, -1, 0), 0.26, GLOW, 0.75, 0.45)


def sign(m):  # tablet with the pen across it, wedges of light
    m.at(ROT(12, "Y") @ ROT(90, "X"))
    tablet(m, 4.0, 3.2, 0.9, 2, 3, 5)
    m.at(MOVE(0.7, -0.85, -1.0) @ ROT(-32, "Y") @ ROT(180, "Z"))
    pen(m, 0.95)
    m.at(Matrix())
    rays(m, 12, 3.4, 2.1)


def halo(m):  # ring of light with eight points on the floor
    m.hoop(3.8, 0.3, 0.14, "yellow", 32, z=0.02, u=0.5)
    for i in range(8):
        a = rad(45 * i)
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(3.7 * c, 3.7 * s, 0.08), (4.0 * c, 4.0 * s, 0.14), (5.3 * c, 5.3 * s, 0.08)], [0.3, 0.44, 0], (0, 0, 1), 0.14, GLOW, 0.75, 0.4)


def shot(m):  # one wedge of clay to -Y
    m.spike((0, 0.9, 0), (0, -1, 0), 0.95, 2.6, (0, 0, 0), (CLAY, "terra"), 3, 0.4)
    m.spike((0, 0.9, 0), (0, 1, 0), 0.95, 0.35, (0, 0, 0), (CLAY, DARK), 3, 0.3)


def slap(m):  # the great tablet, lies flat, middle at the origin
    tablet(m, 5.4, 4.0, 1.2, 2, 3, 5)


def bricks(m):  # a file of bricks tumbles down along X, foot at z = 0
    for i, (x, y, z, a, b, c) in enumerate(((-6.6, 0.5, 0.75, 14, 0, 4), (-2.4, -0.9, 0.75, -20, 0, -6), (1.4, 0.8, 1.2, 10, 24, 10), (5.2, -0.4, 2.3, -14, -26, 16))):
        m.at(MOVE(x, y, z) @ ROT(a, "Z") @ ROT(b, "Y") @ ROT(c, "X"))
        m.box((0, 0, 0), (3.5, 2.0, 1.45), CLAY, 0.3 + 0.06 * (i % 3), chamfer=0.22)
        m.at(MOVE(x, y, z) @ ROT(a, "Z") @ ROT(b, "Y") @ ROT(c, "X") @ MOVE(0, 0, 0.74))
        for q in (-1, 0, 1):
            mark(m, 0.85 * q, 0, 0.85)
    m.at(Matrix())
    R = random.Random(7)
    for i in range(10):
        m.chunk((-8 + 1.7 * i, R.uniform(-2.2, 2.2), 0.6 + 2.6 * R.random()), 0.3, CLAY, i, 0.42)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.48, 0], (0, -1, 0), 0.8, GLOW, 0.8, 0.4)


PROPS = {"ScrDesk": desk, "ScrBreak": breakout, "ScrSign": sign, "ScrHalo": halo, "ScrWedge": shot, "ScrTablet": slap, "ScrBricks": bricks, "ScrBurst": burst}
