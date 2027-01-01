"""E14 Storm Bird: blue feathers with white tips, white lightning, a faceted cloud. After its mockup sheet (_overhaul_v3/uruk/E14_die.png)."""
import random

from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .L15 import pinion

FEATHER, SKY, DEEP = ("aqua", "blue"), ("cyan", "white"), ("blue", "white")
rad = math.radians


def quill(m, L=2.6, w=1.15):  # feather along -Y, point first, flat in XY
    for s in (-1, 1):
        for i in range(4):
            y = L * (0.8 - 0.36 * i)
            m.ribbon([(s * 0.05, y, 0.05), (s * w * 0.55, y - 0.2 * L, 0.12), (s * w * (1.0 - 0.13 * i), y - 0.56 * L, 0.0)], [0.36, 0.52 * w, 0], (0, 0, 1), 0.28, FEATHER if i % 2 else ("blue", "aqua"), 0.35, 0.65)
    m.ribbon([(0, L * 0.9, 0.0), (0, L * 0.2, 0.1), (0, -L * 0.6, 0.1)], [w * 0.3, w * 0.85, w * 0.6], (0, 0, 1), 0.26, ("blue", "aqua"), 0.35, 0.6)
    m.ribbon([(0, -L * 0.35, 0.1), (0, -L * 0.8, 0.18), (0, -L * 1.5, 0)], [w * 0.7, w * 0.95, 0], (0, 0, 1), 0.34, ("white", "aqua"), 0.4, 0.7)
    m.ribbon([(0, L * 1.35, 0.05), (0, L * 0.3, 0.24), (0, -L * 0.8, 0.2)], [0.14, 0.2, 0], (0, 0, 1), 0.16, ("white", "white"), 0.6, 0.6)


def zap(m, p, q, w, n, k, normal, seed):
    p, q, R = V(p), V(q), random.Random(seed)
    d = q - p
    s = V(normal).cross(d).normalized()
    m.bolt([p] + [p + d * (i / n) + s * k * (1 if i % 2 else -1) * R.uniform(0.6, 1.2) for i in range(1, n)] + [q], w, SKY, normal, 0.6, 0.8)


def ring(m):  # three feathers stand round it, sparks jump between them
    for i in range(3):
        a = 120 * i + 30
        c, s = math.cos(rad(a)), math.sin(rad(a))
        m.at(MOVE(4.2 * c, 4.2 * s, 1.7) @ ROT(a, "Z") @ ROT(12, "Y") @ ROT(-8, "X"))
        quill(m, 1.8, 1.05)
        m.at(Matrix())
        P = [(4.1 * math.cos(rad(a + 32 + 11 * j)), 4.1 * math.sin(rad(a + 32 + 11 * j)), 2.0 + (0.4 if j % 2 else -0.4)) for j in range(6)]
        m.bolt(P, 0.24, SKY, (0, -0.7, 0.7), 0.6, 0.8)


def cloud(m):  # lies in the air, flat below
    R = random.Random(4)
    for x, y, z, r in ((0, 0, 0.7, 2.2), (2.4, 0.2, 0.2, 1.75), (-2.4, 0.2, 0.2, 1.8), (4.1, 0, -0.2, 1.2), (-4.0, 0, -0.1, 1.25), (1.2, 1.4, 0.4, 1.7), (-1.3, 1.4, 0.4, 1.7), (1.2, -1.3, -0.2, 1.45), (-1.4, -1.2, -0.1, 1.5)):
        m.orb((x, y, z), r, "navy", 1, (1, 1, 0.82), 0.74 + 0.1 * R.random(), 0.42)
    zap(m, (-2.6, -1.9, -0.9), (2.4, -1.9, -0.7), 0.34, 5, 0.35, (0, -1, 0), 3)


def bolt(m):  # comes down to the origin
    m.bolt([(0.3, 0, 12.5), (-0.9, 0, 9.2), (0.7, 0, 8.4), (-0.8, 0, 5.2), (0.7, 0, 4.4), (0, 0, 0)], 1.25, ("white", "cyan"), (0, -1, 0), 0.55, 0.9)
    zap(m, (0.7, 0, 8.4), (3.0, 0, 5.0), 0.42, 4, 0.4, (0, -1, 0), 5)
    zap(m, (-0.8, 0, 5.2), (-2.8, 0, 2.4), 0.38, 4, 0.35, (0, -1, 0), 6)


def splash(m):  # light and splinters burst off the floor
    for i in range(18):
        a = rad(20 * i + 5 * math.sin(i * 2.3))
        c, s, L = math.cos(a), math.sin(a), (6.4, 3.8, 5.0)[i % 3]
        up = (2.4, 0.4, 1.3)[i % 3]
        m.ribbon([(1.3 * c, 1.3 * s, 0.1), (2.9 * c, 2.9 * s, 0.2 + up * 0.35), (L * c, L * s, up)], [0.5, 1.0, 0], (-c * 0.4, -s * 0.4, 1), 0.4, DEEP if i % 2 else ("aqua", "white"), 0.9, 0.45)


def sign(m):  # wings on a gem, a yellow bolt under it
    for s in (0, 1):
        m.at((MIRROR if s else Matrix()) @ MOVE(0.55, 0, 0.1))
        pinion(m, 4.0, 0.0, (("navy", "blue"), "cyan", ("blue", "navy"), "navy"), 0.45, 0.6)
    m.at(Matrix())
    m.gem((0, -0.7, 1.2), 0.95, 1.7, "cyan", 4, u=0.55)
    m.bolt([(0.5, -0.8, -0.3), (-0.5, -0.8, -1.7), (0.55, -0.8, -1.9), (-0.35, -0.8, -4.0)], 1.0, ("sun", "yellow"), (0, -1, 0), 0.5, 0.7)
    for s in (-1, 1):
        m.gem((s * 2.1, -0.4, -1.6), 0.42, 0.85, "cyan", 4, u=0.5)


def halo(m):  # ring on the floor, splinters stand round it
    m.hoop(3.9, 0.42, 0.18, "white", 36, z=0.02, u=0.6)
    m.hoop(4.5, 0.2, 0.12, "cyan", 36, z=0.02, u=0.5)
    for i in range(12):
        a = rad(30 * i + 15)
        c, s = math.cos(a), math.sin(a)
        h = 1.5 + 0.9 * math.sin(i * 2.1)
        for q in (1, -1):
            m.spike((5.0 * c, 5.0 * s, 1.5 + 0.6 * math.sin(i * 1.7)), (q * 0.4 * c, q * 0.4 * s, q), 0.38, h * (0.8 if q > 0 else 0.5), (0, 0, 0), ("white", "aqua"), 4, 0.4)


def gust(m):  # wind and a bolt race to -X, flat over the road
    for y, z, L, w in ((-2.6, 0.5, 9, 0.7), (-1.6, 1.0, 11, 0.95), (1.6, 1.6, 10, 0.9), (2.8, 1.0, 8, 0.65), (-3.6, 0.3, 7, 0.45), (0.6, 2.4, 8, 0.6)):
        bend = -y * 0.35
        m.ribbon([(L * 0.55, y * 0.4, z * 0.6), (L * 0.2, y * 0.85, z), (-L * 0.2, y, z), (-L * 0.45, y + bend, z)], [0, w, w * 0.9, 0], (0, -0.35, 1), 0.24, ("aqua", "white"), 0.5, 0.8)
    m.bolt([(7.5, 0, 1.0), (2.6, 0.5, 1.5), (3.4, -0.5, 1.3), (-1.4, 0.5, 1.5), (-0.6, -0.5, 1.3), (-6.5, 0, 1.0)], 1.0, ("white", "cyan"), (0, -0.5, 1), 0.55, 0.9)


def wing_r(m):
    pinion(m, 9.0, 0.0, (("blue", "white"), FEATHER, ("aqua", "white"), "white"), 0.4, 0.68)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.1, 1.6, 2.4)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.48, 0], (0, -1, 0), 0.8, ("white", "aqua"), 0.7, 0.45)


PROPS = {"BirRing": ring, "BirCloud": cloud, "BirBolt": bolt, "BirSplash": splash, "BirSign": sign, "BirHalo": halo, "BirFeather": lambda m: quill(m), "BirGust": gust, "BirWingR": wing_r,
         "BirWingL": lambda m: m.place(MIRROR, wing_r), "BirBurst": burst}
