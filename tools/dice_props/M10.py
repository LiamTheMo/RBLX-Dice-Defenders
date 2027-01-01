"""M10 Bull of Heaven: red clay hide, horns and hooves of lightning, gold rings, seven stars, floor that splits and glows. After its mockup sheet (_overhaul_v3/uruk/M10_die.png)."""
import random

from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import ox

HIDE, ROCK, GOLD, SKY, GLOW = "loam", "root", "sun", ("cyan", "white"), ("sun", "fire")
rad = math.radians


def zap(m, p, q, w=0.32, n=5, k=0.55, normal=(0, -1, 0), seed=0):  # a bolt from p to q
    p, q, R = V(p), V(q), random.Random(seed)
    d = q - p
    s = V(normal).cross(d).normalized()
    pts = [p] + [p + d * (i / n) + s * k * (1 if i % 2 else -1) * R.uniform(0.6, 1.2) for i in range(1, n)] + [q]
    m.bolt(pts, w, SKY, normal, 0.55, 0.8)


def curl(m, k=1.0, tip=True):  # horn from the origin out to +X and up; ring at its root, tip of light
    skin = lambda t, q: m.g(HIDE, 0.28 + 0.1 * (q % 3))
    m.tube([(0, 0, 0), (1.3 * k, 0, 0.1 * k), (2.25 * k, 0, 0.95 * k), (2.45 * k, 0, 2.0 * k)], [0.72 * k, 0.76 * k, 0.66 * k, 0.5 * k], skin, 7)
    m.tube([(2.42 * k, 0, 1.75 * k), (2.4 * k, 0, 2.6 * k), (1.9 * k, 0, 4.1 * k)], [0.62 * k, 0.46 * k, 0], lambda t, q: m.g("cyan", 0.42 + 0.12 * (q % 3) + 0.2 * t), 6)
    for x, z, h in ((2.75, 1.7, 1.3), (2.15, 1.75, 0.9)):
        m.spike((x * k, 0, z * k), (0.25, 0, 1), 0.28 * k, h * k, (0, 0, 0), ("cyan", "white"), 4, 0.5)
    base = m.m.copy()
    m.at(base @ MOVE(0.1 * k, 0, 0) @ ROT(90, "Y"))
    m.lathe([(0, 0.42 * k, GOLD), (0.98 * k, 0.42 * k, GOLD), (1.02 * k, 0, GOLD), (0.98 * k, -0.42 * k, GOLD), (0, -0.42 * k, GOLD)], 9, u=0.45)
    m.at(base)


def horn(m):
    curl(m)
    zap(m, (3.1, -0.1, 3.2), (3.7, -0.1, 5.6), 0.26, 4, 0.42, seed=3)


def star4(m, r, x=0.0, z=0.0, y=0.0):
    m.star(4, r, r * 0.3, r * 0.55, GOLD, None, c=(x, z), y=y, u=0.62)


def crest(m):  # horns on a shield with a star of light, seven gold stars above
    m.plate([(-1.0, 0.7), (0, 1.05), (1.0, 0.7), (0.85, -0.55), (0, -1.35), (-0.85, -0.55)], 0.9, ROCK, 0.25, u=0.35)
    m.star(4, 0.85, 0.26, 0.4, "cyan", "white", c=(0, 0), y=-0.75, u=0.6)
    for s in (0, 1):
        m.at((MIRROR if s else Matrix()) @ MOVE(1.25, 0, 0.1))
        curl(m, 0.86)
        m.at(Matrix())
        zap(m, (-0.9 if s else 0.9, -0.3, -0.7), (-1.5 if s else 1.5, -0.3, -2.3), 0.26, 3, 0.3, seed=5 + s)
    for i in range(7):
        q = rad(150 - 20 * i)
        star4(m, 0.62 + (0.22 if i == 3 else 0), 4.0 * math.cos(q), 1.2 + 3.6 * math.sin(q))


def rays(m):  # gold light flat on the floor
    for i in range(16):
        a = rad(22.5 * i)
        c, s, L = math.cos(a), math.sin(a), 6.6 if i % 2 else 4.6
        m.ribbon([(1.6 * c, 1.6 * s, 0.05), (2.6 * c, 2.6 * s, 0.2), (L * c, L * s, 0.05)], [0.5, 0.85, 0], (0, 0, 1), 0.25, GLOW, 0.75, 0.4)


def plate(m, x, y, r, R, z=0.0, tilt=(0, 0), h=0.6, n=6):  # one broken piece of floor
    base = m.m.copy()
    m.at(base @ MOVE(x, y, z) @ ROT(tilt[0], "X") @ ROT(tilt[1], "Y"))
    a0 = R.uniform(0, 60)
    m.slab([(r * R.uniform(0.82, 1.1) * math.cos(rad(a0 + 360 * i / n)), r * R.uniform(0.82, 1.1) * math.sin(rad(a0 + 360 * i / n)), 0) for i in range(n)], h, ROCK, HIDE, 0.34 + R.uniform(-0.06, 0.1))
    m.at(base)


def breakout(m):  # floor bursts under it, light between the stones
    R = random.Random(4)
    m.lathe([(0, 0.1, GOLD), (3.6, 0.1, GOLD), (4.7, 0.05, "fire"), (4.7, 0, "fire"), (0, 0, "fire")], 14, u=0.28)
    m.cracks(3.6, 7.4, 11, "fire", 0.6, 0.08, 3)
    for i in range(13):
        a = rad(360 / 13 * i)
        r = 3.7 + 0.5 * R.uniform(-1, 1)
        plate(m, r * math.cos(a), r * math.sin(a), 1.0 + 0.25 * R.random(), R, 0.45 + 0.3 * R.random(), (22 * math.sin(a), -22 * math.cos(a)), 0.9)
    for i in range(8):
        a = rad(45 * i + 10)
        r = 5.0 + R.uniform(-0.6, 0.8)
        m.chunk((r * math.cos(a), r * math.sin(a), 1.6 + 3 * R.random()), 0.34 + 0.24 * R.random(), HIDE, i, 0.3)


def strike(m):  # three bolts come down on the origin
    zap(m, (0.4, 0, 0), (-0.8, 0, 13), 0.75, 7, 0.9, seed=1)
    zap(m, (1.6, -0.4, 0.2), (4.0, 0, 11), 0.42, 7, 0.7, seed=2)
    zap(m, (-1.4, -0.4, 0.2), (-3.8, 0.3, 12), 0.42, 7, 0.7, seed=6)


def shot(m):  # horn, tip first to -Y
    base = m.m.copy()
    m.at(base @ MOVE(0, 1.3, 0) @ ROT(-90, "Z") @ ROT(90, "X"))
    curl(m, 0.72)
    m.at(base)
    for x, z, L in ((0, 0.2, 4.2), (0.35, -0.2, 3.0), (-0.3, 0.0, 3.4)):
        m.ribbon([(x, 1.4, z), (x * 1.3, 2.4, z), (x * 0.6, 1.4 + L, z)], [0.4, 0.5, 0], (0, 0, 1), 0.25, GLOW, 0.7, 0.4)


def streaks(m, n, spread, L, z0, z1, seed, y=2.0):  # light that trails behind a running body
    R = random.Random(seed)
    for i in range(n):
        x, z = R.uniform(-spread, spread), z0 + (z1 - z0) * i / max(1, n - 1)
        q = R.uniform(0.7, 1.1) * L
        if i % 2:
            zap(m, (x, y, z), (x * 1.2, y + q, z + 0.4), 0.3, 4, 0.35, (1, 0, 0), i + seed)
        else:
            m.ribbon([(x, y, z), (x, y + q * 0.3, z + 0.05), (x, y + q, z + 0.1)], [0.2, 0.4, 0], (1, 0, 0), 0.25, GLOW, 0.7, 0.35)


def head(m):  # neck and head low, horns first, to -Y
    skin = lambda t, q: m.g(HIDE, 0.24 + 0.1 * (q % 3))
    m.tube([(0, 3.8, 3.0), (0, 2.0, 2.9), (0, 0.2, 2.4), (0, -1.2, 1.9)], [0.7, 1.9, 1.75, 1.2], skin, 9)
    m.tube([(0, -0.8, 2.0), (0, -1.9, 1.75), (0, -3.0, 0.9), (0, -3.5, 0.5)], [1.15, 1.12, 0.78, 0.62], lambda t, q: m.g(HIDE, 0.34 + 0.1 * (q % 3)), 7)
    m.box((0, -3.5, 0.5), (1.1, 0.6, 0.8), HIDE, 0.6, chamfer=0.25)
    m.at(MOVE(0, 0.0, 2.35) @ ROT(72, "X"))
    m.lathe([(0, 0.45, GOLD), (1.95, 0.45, GOLD), (2.05, 0, GOLD), (1.95, -0.45, GOLD), (0, -0.45, GOLD)], 11, u=0.45)
    m.at(Matrix())
    for s in (-1, 1):
        m.gem((s * 0.86, -2.2, 2.05), 0.27, 0.24, "cyan", 5, u=0.8)
        m.tube([(s * 0.7, -1.4, 2.7), (s * 1.9, -1.5, 3.1), (s * 2.5, -2.3, 3.7), (s * 2.1, -3.5, 4.4)], [0.5, 0.52, 0.36, 0], lambda t, q: m.g("cyan", 0.38 + 0.12 * (q % 3) + 0.25 * t), 6)
        m.leaf((s * 0.9, -1.2, 2.4), (s * 2.0, -0.7, 2.2), (0, 0, 1), 0.7, rows=(HIDE, "copper"))
    streaks(m, 8, 1.9, 5.5, 0.6, 4.4, 2, 2.4)


def cracked(m):  # dry floor, long along X, light in the cracks
    R = random.Random(9)
    for rx, ry, row, z in ((9.4, 4.7, "ember", 0.03), (7.2, 2.9, "fire", 0.07), (5.4, 1.5, GOLD, 0.11)):
        m.slab([(rx * math.cos(math.tau * i / 22) * (1 + 0.1 * math.sin(i * 2.7)), ry * math.sin(math.tau * i / 22) * (1 + 0.1 * math.sin(i * 3.1)), z) for i in range(22)], 0.06, row, None, 0.3)
    a = 1.72
    for ix in range(-6, 7):
        for iy in range(-3, 4):
            x, y = ix * a * 0.9 + 0.2 * R.uniform(-1, 1), (iy + 0.5 * (ix % 2)) * a + 0.2 * R.uniform(-1, 1)
            e = (x / 9.8) ** 2 + (y / 5.0) ** 2
            if e < 1:
                plate(m, x, y, 1.02 - 0.06 * (1 - e) - 0.14 * max(0, 1 - abs(y) / 1.3), R, 0.16, (5 * R.uniform(-1, 1), 5 * R.uniform(-1, 1)), 0.34)
    m.cracks(5.0, 9.5, 12, "fire", 0.4, 0.06, 7)


def leg(m):  # one step of the bull, on the origin
    m.tube([(0.3, 1.0, 11), (0.1, 0.5, 7.6), (0, 0.1, 5.2), (0, 0, 3.6)], [1.9, 1.6, 1.3, 1.5], lambda t, k: m.g(HIDE, 0.26 + 0.1 * (k % 3)), 9)
    m.lathe([(0, 4.3, GOLD), (1.75, 4.3, GOLD), (1.9, 3.85, GOLD), (1.75, 3.3, GOLD), (0, 3.3, GOLD)], 10, u=0.45)
    for s in (-1, 1):  # cloven hoof
        m.at(MOVE(s * 0.1, 0, 0) @ (MIRROR if s < 0 else Matrix()))
        for q in range(5):
            a0, a1 = rad(-90 + 36 * q), rad(-54 + 36 * q)
            f = lambda a, r, z: (0.12 + r * math.cos(a), r * math.sin(a), z)
            m.slab([f(a0, 1.45, 3.4), f(a1, 1.45, 3.4), f(a1, 2.35, 0), f(a0, 2.35, 0)], 0.6, "pitch" if q % 2 else ROCK, None, 0.5)
        m.lathe([(0, 3.3, ROCK), (1.3, 3.3, ROCK), (2.0, 0.1, ROCK), (0, 0.1, ROCK)], 10, u=0.3)
    m.at(Matrix())
    m.ribbon([(0, -1.5, 3.3), (0, -2.0, 1.6), (0, -2.42, 0.1)], [0.1, 0.32, 0.44], (0, -1, 0.3), 0.2, ("pitch", "pitch"), 0.1, 0.2)
    zap(m, (1.7, -1.7, 4.4), (3.0, -1.4, 9.8), 0.5, 5, 0.55, seed=8)
    for i in range(14):
        a = rad(360 / 14 * i)
        c, s, L = math.cos(a), math.sin(a), (5.0, 3.6, 4.3)[i % 3]
        m.ribbon([(1.9 * c, 1.9 * s, 0.1), (2.7 * c, 2.7 * s, 0.4), (L * c, L * s, 0.7)], [0.4, 0.7, 0], (0, 0, 1), 0.3, GLOW, 0.8, 0.4)


def seven(m):  # seven stars on a ring of light
    m.hoop(6.2, 0.3, 0.14, "fire", 40, z=0.02, u=0.55)
    for i in range(7):
        a = rad(360 * i / 7 - 90)
        m.at(MOVE(6.2 * math.cos(a), 6.2 * math.sin(a), 1.5) @ ROT(-18, "X"))
        star4(m, 1.5)
    m.at(Matrix())


def bull(m):  # leaps to -Y, stars in its flank, lightning behind
    ox(m, (HIDE, "root"), "cyan", "cyan", 0.32, 48, 1.15, -0.1)
    m.at(MOVE(0, -2.25, 3.3) @ ROT(72, "X"))
    m.lathe([(0, 0.32, GOLD), (1.2, 0.32, GOLD), (1.28, 0, GOLD), (1.2, -0.32, GOLD), (0, -0.32, GOLD)], 10, u=0.45)
    m.at(Matrix())
    for s in (-1, 1):
        for i, (y, z) in enumerate(((-0.9, 4.1), (-0.1, 3.6), (0.7, 3.95), (1.4, 3.4), (-0.7, 2.9), (0.4, 2.8), (1.9, 2.8))):
            m.at(MOVE(s * (1.62 - 0.22 * abs(y + 0.8) - 0.12 * abs(z - 3.4)), y, z) @ ROT(s * 90, "Z"))
            m.star(4, 0.46, 0.15, 0.3, GOLD, None, u=0.65)
        m.at(Matrix())
        for y, z in ((-3.6, 1.0), (4.2, 1.1)):  # light under the hooves
            zap(m, (s * 1.3, y, z), (s * 1.5, y + 3.0, z - 0.7), 0.34, 4, 0.35, (1, 0, 0), int(y))
    m.ribbon([(0, 1.6, 4.25), (0, 0.2, 4.5), (0, -1.2, 5.2)], [0.5, 1.2, 0], (0, 0, 1), 0.3, (ROCK, "pitch"), 0.3, 0.5)
    streaks(m, 6, 1.3, 5.0, 2.0, 5.0, 11, 2.8)


def chasm(m):  # the road splits along X: raised broken edges, light out of the gap
    R = random.Random(6)
    edge = lambda x: 0.55 * math.sin(x * 1.15)
    X = [-9 + 1.5 * i for i in range(13)]
    for i in range(12):
        x0, x1 = X[i], X[i + 1]
        w0, w1 = 1.5 * math.cos(x0 / 9.4 * math.pi / 2) ** 0.5, 1.5 * math.cos(x1 / 9.4 * math.pi / 2) ** 0.5
        m.slab([(x0, edge(x0) - w0, 0.06), (x1, edge(x1) - w1, 0.06), (x1, edge(x1) + w1, 0.06), (x0, edge(x0) + w0, 0.06)], 0.1, GOLD if 2 < i < 9 else "fire", None, 0.3)
    for i in range(24):
        s = 1 if i % 2 else -1
        x = -8.4 + 0.73 * i
        k = math.cos(x / 9.8 * math.pi / 2) ** 0.5
        h = (1.5 if s > 0 else 0.8) * (0.7 + 0.5 * R.random()) * k
        y = edge(x) + s * (1.5 * k + 0.95)
        base = m.m.copy()
        m.at(base @ MOVE(x, y, h * 0.5) @ ROT(s * 13, "X"))
        n = 6
        r = 1.05
        pts = [(r * R.uniform(0.85, 1.1) * math.cos(rad(60 * j)), r * R.uniform(0.9, 1.25) * math.sin(rad(60 * j)), h * 0.5) for j in range(n)]
        m.slab(pts, 0.5, ROCK, HIDE, 0.36 + 0.08 * R.random())
        m.slab([(p[0] * 0.94, p[1] * 0.94, 0) for p in pts], max(0.3, h), "ember", None, 0.55)
        m.at(base)
        if i % 3 == 0:
            m.chunk((x, y + s * 1.8, 1.2 + 1.8 * R.random()), 0.3 + 0.25 * R.random(), HIDE, i, 0.3)
    for i in range(9):  # light stands in the gap
        x = -6.4 + 1.6 * i
        m.ribbon([(x, edge(x), 0), (x + 0.1, edge(x), 1.4), (x + 0.3 * math.sin(i * 2), edge(x), 2.6 + 1.5 * abs(math.sin(i * 1.9)))], [0.5, 0.9, 0], (0, -1, 0), 0.4, GLOW, 0.8, 0.35)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.5, 0], (0, -1, 0), 0.8, GLOW if i % 3 != 1 else SKY, 0.8, 0.4)


PROPS = {"GugHornR": horn, "GugHornL": lambda m: m.place(MIRROR, horn), "GugBreak": breakout, "GugStrike": strike, "GugCrest": crest, "GugRays": rays, "GugShot": shot, "GugHead": head, "GugCracked": cracked,
         "GugLeg": leg, "GugSeven": seven, "GugBull": bull, "GugChasm": chasm, "GugBurst": burst}
