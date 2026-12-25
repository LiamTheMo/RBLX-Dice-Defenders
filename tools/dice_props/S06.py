"""S06 Caldera: broken crater rim, puffing cones, the big volcano, lava bomb with its flame tail, magma balls, lava pool with flames, magma beetle, lava column over a crack, crater with lava falls, burning meteor."""
from .kit import MOVE, ROT, V, Matrix, math

LAVA = ("ember", "fire")
HOT = ("fire", "sun")


def cone(m, h, r, streams=3, n=8, seed=0):  # volcano, foot at the origin: faceted rock, open crater, lava over the lip
    m.lathe([(0, h - 0.16 * h, "sun"), (r * 0.26, h - 0.14 * h, "fire"), (r * 0.34, h, "basalt"), (r * 0.44, h * 0.93, "basalt"), (r * 0.62, h * 0.5, "coal"), (r, 0, "coal"), (0, -0.02, "coal")], n, turn=0.2 + seed, u=0.55)
    for i in range(streams):
        a = math.tau * i / streams - math.pi / 2 + 0.35 * math.sin(i * 2.2 + seed)
        P = lambda q, z, b=0.0: (q * r * math.cos(a + b), q * r * math.sin(a + b), z * h)
        m.ribbon([P(0.2, 0.9), P(0.42, 0.97), P(0.6, 0.55, 0.12), P(0.82, 0.27, -0.06), P(1.06, 0.03, 0.05)], [0.3 * r, 0.24 * r, 0.2 * r, 0.24 * r, 0.12 * r], (math.cos(a), math.sin(a), 0.7), 0.12 * r, LAVA if i % 2 else HOT, 1.0, 0.35)


def rim(m):  # low broken ring of crater rock with lava in its gaps
    m.hoop(4.3, 1.5, 0.16, "fire", 24, z=0.02, u=0.3, wob=lambda i: 1 + 0.05 * math.sin(i * 2.3))
    for i in range(10):
        a = 36 * i + 7 * math.sin(i * 2.9)
        if i in (3, 7):
            continue
        m.at(ROT(a, "Z") @ MOVE(3.65 + 0.15 * math.sin(i), 0, 0.3) @ ROT(12 * math.sin(i * 1.7), "X"))
        m.chunk((0, 0, 0), 0.95 + 0.22 * math.sin(i * 2.1), "basalt" if i % 3 else "coal", i, 0.55)
    m.at(Matrix())


def puffer(m):  # little cone with three smoke balls
    cone(m, 2.1, 1.5, 3, 7)
    for i, (x, z, r) in enumerate(((0.1, 2.9, 0.42), (-0.25, 3.8, 0.56), (0.2, 4.95, 0.72))):
        m.orb((x, 0, z), r, "stone", 0, u=0.5 - 0.08 * i)


def volcano(m):
    cone(m, 4.6, 4.4, 5, 10, 0.3)
    for i in range(6):
        a = 60 * i + 20
        m.at(ROT(a, "Z") @ MOVE(3.9, 0, 0.2))
        m.chunk((0, 0, 0), 0.8, "basalt", i, 0.5)
    m.at(Matrix())
    for i in range(5):  # splashes over the crater
        a = math.tau * i / 5
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(0.6 * c, 0.6 * s, 4.2), (1.2 * c, 1.2 * s, 5.8), (2.0 * c, 2.0 * s, 6.1), (2.6 * c, 2.6 * s, 5.3)], [0.5, 0.75, 0.55, 0], (0, 0, 1), 0.4, HOT, 0.95, 0.4)


def magma(m, r=1.0, seed=0):  # ball of black plates over a glowing core
    m.orb((0, 0, 0), 0.86 * r, "fire", 1, u=0.42, k=0.25)
    for i in range(12):
        z = 1 - 2 * (i + 0.5) / 12
        a = i * 2.39996 + seed
        q = math.sqrt(1 - z * z)
        d = V((q * math.cos(a), q * math.sin(a), z))
        X = d.cross(V((0.2, 0.3, 0.93))).normalized()
        Y = d.cross(X)
        k = 0.43 * r
        m.slab([d * 0.9 * r + (X * math.cos(math.tau * j / 5 + i) + Y * math.sin(math.tau * j / 5 + i)) * k * (1 if j % 2 else 0.85) for j in range(5)], 0.24 * r, "basalt", "coal", 0.55)


def tail(m, r, L, n, axis):  # torn flame tail; axis(p, q, t) -> point
    for i in range(n):
        a = math.tau * i / n
        c, s = math.cos(a), math.sin(a)
        ln = L * (0.65 + 0.35 * (i % 3) / 2)
        m.ribbon([axis(0.75 * r * c, 0.75 * r * s, -0.2 * r), axis(1.0 * r * c, 1.0 * r * s, 0.25 * ln), axis(0.7 * r * c, 0.7 * r * s, 0.6 * ln), axis(0.2 * r * c, 0.2 * r * s, ln)], [0.5 * r, 0.95 * r, 0.6 * r, 0], axis(c, s, 0), 0.4 * r, HOT if i % 2 else LAVA, 1.0, 0.1)


def bomb(m):  # flies to -Y
    magma(m, 1.0)
    tail(m, 0.95, 4.6, 7, lambda p, q, t: (p, t, q))


def ball(m):
    magma(m, 1.35, 1)


def shards(m):  # black shards thrown outwards over a hot ring
    m.hoop(3.9, 0.45, 0.2, "fire", 30, u=0.42)
    for i in range(14):
        a = math.tau * (i + 0.25 * math.sin(i * 2)) / 14
        d = V((math.cos(a), math.sin(a), 0.18 * math.sin(i * 1.7)))
        m.spike(d * (3.6 + 0.5 * (i % 3)), d, 0.42, 2.0 + 0.6 * (i % 2), (0, 0, 0), ("coal", "basalt") if i % 3 else LAVA, 4, 0.4)


def flames(m, r, h, n=3):
    for i in range(n):
        a = math.tau * i / n - math.pi / 2 + 0.5
        m.flame((r * math.cos(a), r * math.sin(a), 0.05), h * (1 + 0.2 * (i % 2)), h * 0.42, 0.3 if i % 2 else -0.3, ("fire", "sun"))


def pool(m):  # round lava pool, rock rim, three tongues of fire
    m.lathe([(0, 0.2, "sun"), (0.9, 0.18, "fire"), (2.0, 0.14, "ember"), (2.8, 0, "ember"), (0, -0.02, "ember")], 14, u=0.4, k=0.2)
    for i in range(9):
        a = 40 * i + 6 * math.sin(i * 2.4)
        m.at(ROT(a, "Z") @ MOVE(2.75, 0, 0.18))
        m.chunk((0, 0, 0), 0.52 + 0.14 * math.sin(i * 2.6), "basalt", i, 0.5)
    m.at(Matrix())
    flames(m, 1.5, 2.6)


def beetle(m):  # magma beetle, head to -Y, wings half open
    m.orb((0, 0.35, 0), 0.62, "coal", 1, (0.95, 1.35, 0.75), 0.55)
    m.orb((0, -0.75, 0.02), 0.42, "basalt", 0, (1, 0.9, 0.8), 0.55)
    for y in (-0.15, 0.3, 0.75):  # glowing seams
        m.at(MOVE(0, y, 0) @ ROT(90, "X"))
        m.hoop(0.66 - 0.12 * abs(y - 0.3), 0.14, 0.09, "fire", 10, u=0.75)
    m.at(Matrix())
    for s in (-1, 1):
        m.spike((s * 0.16, -1.05, 0.05), (s * 0.5, -1, 0.1), 0.13, 0.7, (0, 0, 0), ("coal", "ember"), 4, 0.5)
        m.gem((s * 0.27, -0.95, 0.16), 0.13, 0.13, "sun", u=0.75)
        m.ribbon([(s * 0.25, -0.2, 0.45), (s * 1.0, 0.2, 1.0), (s * 1.5, 0.9, 1.15), (s * 1.3, 1.7, 0.9)], [0.35, 0.75, 0.7, 0], (0, 0, 1), 0.2, HOT, 1.0, 0.35)
        for y in (-0.25, 0.25, 0.7):
            m.tube([(s * 0.45, y, -0.15), (s * 0.95, y - 0.1, 0.0), (s * 1.15, y - 0.15, -0.55)], [0.1, 0.09, 0.03], lambda t, k: m.g("coal", 0.35 + 0.3 * t), 4)
    m.ribbon([(0, 1.1, 0), (0, 2.0, 0.1), (0, 3.4, 0)], [0.5, 0.4, 0], (0, 0, 1), 0.4, LAVA, 1.0, 0.15)


def column(m):  # lava bursts out of a floor crack, foot at the origin
    m.cracks(0.3, 3.4, 7, "fire", 0.55, 0.06, 2)
    for i in range(6):
        m.at(ROT(60 * i + 15, "Z") @ MOVE(1.35, 0, 0.3) @ ROT(-28, "Y"))
        m.slab([(-0.5, -0.5, 0), (0.6, -0.7, 0), (0.8, 0.1, 0), (0.4, 0.6, 0), (-0.5, 0.4, 0)], 0.4, "basalt", "coal", 0.5)
    m.at(Matrix())
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        h = (6.4, 4.2, 5.4)[i % 3]
        m.flame((0.55 * math.cos(a), 0.55 * math.sin(a), 0), h, 1.35, 0.12 if i % 2 else -0.12, HOT if i % 2 else LAVA, normal=(math.cos(a), math.sin(a), 0), lo=1.0, hi=0.2)


def crater(m):  # wide ring of rock walls with lava falls round a lava floor, about 15 across
    m.lathe([(0, 0.12, "fire"), (3.0, 0.12, "ember"), (6.6, 0.08, "ember"), (6.8, 0, "ember"), (0, -0.02, "ember")], 20, u=0.4, k=0.2)
    m.cracks(0.6, 5.8, 9, "sun", 0.5, 0.18, 1)
    for i in range(16):
        a = 22.5 * i
        h = 2.4 + 0.9 * math.sin(i * 2.7)
        if math.sin(math.radians(a)) < -0.75:
            h *= 0.35  # open towards the viewer
        m.at(ROT(a, "Z") @ MOVE(6.9, 0, 0))
        w = 1.55
        m.slab([(0, -w, h * 0.45), (0.2, w, h * 0.45), (0.5, w * 0.7, h * 1.0), (0.45, -w * 0.4, h * 1.12)], 0.7, "basalt", "coal", 0.5)
        m.chunk((0.35, 0, 0.35), 1.15, "coal" if i % 2 else "basalt", i, 0.5)
        if i % 4 == 2 and h > 1.5:
            m.ribbon([(0.9, 0, h * 0.95), (-0.35, 0, h * 1.02), (-0.55, 0, h * 0.5), (-1.3, 0, 0.2)], [1.0, 1.1, 0.95, 1.5], (1, 0, 0.3), 0.3, HOT, 1.0, 0.5)
    m.at(Matrix())


def meteor(m):  # giant burning rock, falls along -Z
    magma(m, 2.5, 0.4)
    for i in range(7):
        a = i * 2.39996
        z = 1 - 2 * (i + 0.5) / 7
        q = math.sqrt(1 - z * z)
        d = V((q * math.cos(a), q * math.sin(a), z))
        m.chunk(d * 2.3, 0.75, "coal", i, 0.5)
    tail(m, 2.3, 11.5, 9, lambda p, q, t: (p, q, t))


PROPS = {"CalRim": rim, "CalPuffer": puffer, "CalVolcano": volcano, "CalBomb": bomb, "CalBall": ball, "CalShards": shards, "CalPool": pool, "CalBeetle": beetle, "CalColumn": column, "CalCrater": crater, "CalMeteor": meteor}
