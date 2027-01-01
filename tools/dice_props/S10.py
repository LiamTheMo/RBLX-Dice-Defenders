"""S10 Enkiru, made of red clay, with grass and yellow-green light. After his mockup sheet (_overhaul_v3/uruk/S10_die.png)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import beast, block, daisy, peak, tuft

GLOW = ("lime", "yellow")


def poly(r, seed, n=7):
    return [(r * (1 + 0.24 * math.sin(i * 2.3 + seed)) * math.cos(math.tau * i / n), r * (1 + 0.24 * math.sin(i * 2.3 + seed)) * math.sin(math.tau * i / n)) for i in range(n)]


def mud(m, x, y, r, seed, tilt=0):  # a wet lump of clay, flat on the floor
    base = m.m.copy()
    m.at(base @ MOVE(x, y, 0.12) @ ROT(tilt, "Y") @ ROT(-90, "X"))
    m.plate(poly(r, seed), 0.5, "loam", 0.24, u=0.52)
    m.at(base @ MOVE(x - 0.2 * r, y + 0.1 * r, 0.38) @ ROT(-90, "X"))
    m.plate([(p[0] * 1.6, p[1] * 0.55) for p in poly(r * 0.24, seed + 2, 6)], 0.06, "white", 0.3, u=0.35)
    m.at(base)


def turf(m):  # what lies round the die
    for i, (x, y, r) in enumerate(((-3.7, 0.9, 1.25), (-3.2, -2.3, 1.35), (0.3, -3.8, 1.45), (3.0, -2.9, 0.95), (4.2, 0.7, 1.05), (2.2, 3.5, 1.2), (-1.8, 3.6, 1.1))):
        mud(m, x, y, r, i * 1.7)
    for i, (x, y, h) in enumerate(((-3.0, 2.3, 2.5), (-4.4, -0.8, 1.4), (-1.6, -3.3, 1.6), (3.3, 2.1, 2.4), (3.5, -1.4, 1.5), (1.9, -3.7, 1.1), (0.4, 4.0, 1.9))):
        tuft(m, x, y, h, 9, i)
    daisy(m, -4.1, 1.7, 1.5, 0.75)
    daisy(m, -3.4, 2.9, 1.2, 0.5)
    daisy(m, 3.9, -2.0, 1.2, 0.72)
    daisy(m, 4.6, 1.9, 1.2, 0.45)


def rock(m, x, y, z, k, seed, tilt=0.0, turn=0.0, row="loam"):
    base = m.m.copy()
    m.at(base @ MOVE(x, y, z) @ ROT(turn, "Z") @ ROT(tilt, "Y") @ Matrix.Diagonal((k[0], k[1], k[2], 1)))
    m.chunk((0, 0, 0), 1, row, seed, 0.5)
    m.at(base)


def crater(m):  # clay bursts up out of the floor in a ring
    for i in range(10):
        a = 36 * i + 9 * math.sin(i * 2.1)
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        r, h = 3.6 + 0.5 * math.sin(i * 1.7), 1.7 + 0.7 * abs(math.sin(i * 2.6))
        rock(m, r * c, r * s, 0.5, (1.0, 1.2, h), i, 34, a)
        rock(m, (r + 1.7) * c, (r + 1.7) * s, 0.1, (0.7, 0.8, 0.5), i + 4, 20, a)
        m.spike(((r + 1.6) * c, (r + 1.6) * s, 0.1), (c, s, 0.25), 0.4, 2.0, (0, 0, 0), ("loam", "loam"), 4, 0.3)


def lumps(m):  # what flies up out of it
    for i in range(9):
        a = math.radians(40 * i + 15 * math.sin(i * 3))
        r = 2.8 + 1.5 * abs(math.sin(i * 1.9))
        k = 0.34 + 0.4 * abs(math.sin(i * 2.7 + 1))
        rock(m, r * math.cos(a), r * math.sin(a), 1.2 + 3.2 * abs(math.sin(i * 1.3)), (k, k * 0.8, k * 1.2), i * 2, 30 * i, 50 * i)


def fist(m):  # right clay fist, knuckles to -Y, the arm behind it with a creeper round it
    m.box((0, 0.1, 0), (3.1, 2.3, 2.7), "loam", 0.5, chamfer=0.2)
    for i in range(4):
        x = -1.17 + 0.78 * i
        m.box((x, -1.35, 0.5), (0.74, 1.15, 1.35), "loam", 0.6, chamfer=0.22)
        m.box((x, -1.15, -0.65), (0.7, 1.1, 0.95), "loam", 0.46, chamfer=0.22)
    block(m, (-1.75, 0.2, -0.1), (-1.0, -1.7, -0.25), 0.85, "loam", 0.55)
    arm = [(0, 1.0, 0), (0, 2.2, -0.05), (0, 4.4, -0.6), (0, 6.8, -1.9)]
    m.tube(arm, [1.1, 1.45, 1.75, 1.3], lambda t, k: m.g("loam", 0.34 + 0.12 * (k % 3)), 8)
    P = [(1.85 * math.cos(q), 1.6 + 3.6 * t, -0.1 - 0.9 * t * t + 1.85 * math.sin(q)) for t in [i / 15 for i in range(16)] for q in [math.tau * 1.4 * t + 0.6]]
    m.tube(P, [0.2 - 0.006 * i for i in range(16)], lambda t, k: m.g("meadow", 0.4 + 0.12 * (k % 3)), 5)
    for i in (2, 5, 8, 11, 14):
        d = V((P[i][0], 0, P[i][2] + 0.4)).normalized()
        m.ribbon([V(P[i]), V(P[i]) + d * 0.8 + V((0, 0.3, 0)), V(P[i]) + d * 1.6 + V((0, 0.9, 0.1))], [0.15, 0.95, 0], d.cross(V((0, 1, 0))), 0.25, ("lime", "meadow"), 0.35, 0.9)


def horn(m, s, k=1.0, z=0.0):  # a ram's horn in facets: out, up and round
    P = [(0.4, 0, 0.1), (1.5, 0.1, 0.75), (2.6, 0, 0.7), (3.15, -0.2, -0.2), (2.8, -0.4, -1.15), (2.05, -0.5, -1.3)]
    m.tube([(s * p[0] * k, p[1] * k, z + p[2] * k) for p in P], [0.55 * k, 0.62 * k, 0.55 * k, 0.4 * k, 0.24 * k, 0], lambda t, q: m.g("bone", 0.32 + 0.4 * t + 0.07 * (q % 3)), 7)


def sign(m):  # his mark: a raised fist between two horns
    for s in (-1, 1):
        horn(m, s, 1.0, 1.4)
    m.tube([(0, 0.1, -1.4), (0, 0.1, 0.2)], [0.95, 0.72], lambda t, k: m.g("loam", 0.36 + 0.1 * (k % 3)), 8)
    m.box((0, 0, 1.0), (1.9, 1.3, 1.7), "loam", 0.5, chamfer=0.2)
    for i in range(4):
        block(m, (-0.72 + 0.48 * i, -0.75, 1.75), (-0.72 + 0.48 * i, -0.85, 0.85), 0.47, "loam", 0.6, 0.6)
    block(m, (-0.95, -0.7, 0.4), (0.35, -1.0, 0.75), 0.5, "loam", 0.66)
    for i in range(6):
        a = math.radians(-160 + 28 * i)
        m.ribbon([(0.6 * math.cos(a), -0.3, -1.0), (1.3 * math.cos(a), -0.6, -0.9 + 0.3 * math.sin(a * 2)), (2.0 * math.cos(a), -0.8, -0.5)], [0.2, 0.6, 0], (0, -1, 0.3), 0.25, ("lime", "meadow"), 0.3, 0.9)


def ball(m):  # a lump of wet clay in flight, to -Y
    m.at(Matrix.Diagonal((1, 1.12, 1, 1)))
    m.orb((0, 0, 0), 1.25, "loam", 1, u=0.55)
    m.at(Matrix())
    for i in range(6):
        a = math.tau * i / 6 + 0.4
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(0.8 * c, 0.1, 0.8 * s), (1.25 * c, 0.9, 1.25 * s), (1.15 * c, 1.7 + 0.3 * (i % 2), 1.15 * s), (0.8 * c, 2.5 + 0.7 * (i % 3) / 2, 0.8 * s)], [0.7, 0.85, 0.5, 0], (c, 0, s), 0.6, ("loam", "loam"), 0.65, 0.35)
    m.gem((-0.45, -0.9, 0.75), 0.28, 0.16, "white", 6, u=0.5)
    for x, y, z, r in ((1.5, 1.5, 0.4, 0.26), (-1.2, 2.3, -0.5, 0.3), (0.3, 3.1, 0.9, 0.2)):
        m.chunk((x, y, z), r, "loam", x)


def gazelle(m, leap=58):
    m.at(MOVE(0, 0, 0.4) @ ROT(-13, "X") @ Matrix.Diagonal((1, 1.05, 1.1, 1)))
    beast(m, "gazelle", ("loam", "loam"), "bone", "sun", 0, 1.0, leap)
    m.at(MOVE(0, 0, 0.4) @ ROT(-13, "X") @ Matrix.Diagonal((1, 1.05, 1.1, 1)))
    m.ribbon([(0, -1.9, 3.0), (0, -1.8, 2.1), (0, -0.6, 1.62), (0, 0.8, 1.55)], [0.2, 0.62, 0.6, 0], (0, -0.6, -1), 0.3, ("bone", "bone"), 0.5, 0.6)
    for x in (-1, 1):  # leaves on the flank
        for y, z, k in ((1.2, 2.8, 1.0), (0.5, 3.1, 0.8)):
            m.ribbon([(x * 0.6, y, z), (x * 0.95, y + 0.4 * k, z + 0.25), (x * 0.8, y + 1.1 * k, z + 0.5)], [0.1, 0.5 * k, 0], (x, 0, 0.2), 0.2, ("lime", "meadow"), 0.4, 0.95)
    m.at(Matrix())


def ox(m):
    k = MOVE(0, 0, 0.2) @ ROT(9, "X") @ Matrix.Diagonal((1.12, 1.08, 1, 1))
    m.at(k)
    beast(m, "bull", ("loam", "loam"), "bone", "sun", 12, 1.0, 30)
    m.at(k)
    m.chunk((0, -1.0, 3.35), 1.25, "loam", 3, 0.52)
    for x in (-1, 1):
        for y, z, a in ((-0.9, 3.0, 0.9), (-0.6, 2.4, 0.2), (1.3, 3.0, 0.7)):
            m.ribbon([(x * 1.25, y, z), (x * 1.6, y + 0.5, z + 0.5 * a), (x * 1.4, y + 1.2, z + 1.1 * a)], [0.12, 0.65, 0], (x, 0, 0.2), 0.2, ("lime", "meadow"), 0.4, 0.95)
    m.at(Matrix())


def trail(m):  # trampled ground along X with flowers at its edges
    for i in range(13):
        x = -10.8 + 1.8 * i
        mud(m, x, 0.7 * math.sin(i * 2.2), 1.35 + 0.3 * math.sin(i * 1.3), i * 1.3)
        s = 1 if i % 2 else -1
        if i % 3 != 1:
            tuft(m, x + 0.4, s * (2.0 + 0.3 * math.sin(i)), 1.3, 7, i)
        else:
            daisy(m, x, s * 2.1, 0.9, 0.62)
            tuft(m, x + 0.9, s * 2.3, 0.9, 5, i)


def hill(m):  # the mountain that wakes: horns on the summit, light in its cracks
    peak(m, (0, 1.2, 0), 7.4, 9.2, 1.0, moss=0.72)
    for x, y, r, h, s in ((-6.6, 1.8, 4.6, 5.4, 2.0), (6.6, 1.8, 4.6, 5.6, 5.0), (-10.4, 2.6, 3.0, 4.2, 3.0), (10.4, 2.6, 3.0, 4.0, 7.0), (-3.4, 2.8, 3.2, 6.6, 4.0), (3.6, 2.8, 3.2, 6.2, 8.0)):
        peak(m, (x, y, 0), r, h, s, moss=0.78)
    for s in (-1, 1):
        horn(m, s, 1.75, 7.7)
    for pts in (((-0.6, 6.6), (0.3, 5.4), (-0.5, 4.4), (0.6, 3.2), (0.1, 2.0)), ((0.3, 5.4), (1.7, 5.0), (2.4, 3.8)), ((-0.5, 4.4), (-2.0, 4.0), (-2.5, 2.8), (-3.4, 2.2))):
        n = len(pts)
        path = [(x, 1.2 - 0.8 * 7.4 * (1.02 - z / 9.2) - 1.0, z) for x, z in pts]
        m.ribbon(path, [0.0 if i in (0, n - 1) else 0.62 for i in range(n)], (0, -1, 0.6), 0.5, GLOW, 0.8, 0.7)
    for i in range(7):
        tuft(m, -4.6 + 1.5 * i, -4.2 - 0.6 * math.sin(i * 2), 1.5, 6, i)


def claw(m):  # a giant left hand of clay, its fingers grip into the ground towards the viewer
    m.box((0, 1.1, 2.5), (4.4, 3.2, 1.7), "loam", 0.48, chamfer=0.2)
    m.tube([(0, 1.6, 2.4), (0, 4.0, 2.0), (0, 6.4, 0.2)], [1.7, 1.9, 1.7], lambda t, k: m.g("loam", 0.32 + 0.1 * (k % 3)), 8)
    for i in range(4):
        x = -1.65 + 1.1 * i
        dx = 0.28 * (i - 1.5)
        P = [(x, -0.2, 2.75), (x + dx * 0.6, -1.9, 3.0 + 0.2 * (i in (1, 2))), (x + dx, -3.1, 1.7), (x + dx * 1.1, -3.5, 0.1)]
        for j in range(3):
            block(m, P[j], P[j + 1], 1.08 - 0.1 * j, "loam", 0.62 - 0.06 * j, chamfer=0.22)
        m.at(MOVE(P[3][0], P[3][1] - 0.1, 0.12))
        m.box((0, 0, 0.12), (1.15, 1.2, 0.5), "lime", 0.7, chamfer=0.2)
        m.at(Matrix())
        m.ribbon([(P[3][0], -3.6, 0.1), (P[3][0] + 0.35, -4.6, 0.1), (P[3][0] - 0.1, -5.5 - 0.4 * (i % 2), 0.08)], [0.6, 0.45, 0], (0, 0, 1), 0.2, GLOW, 0.8, 0.6)
    block(m, (2.2, 0.4, 2.3), (3.2, -1.2, 1.3), 1.1, "loam", 0.55)
    block(m, (3.2, -1.2, 1.3), (3.0, -2.2, 0.1), 0.95, "loam", 0.5)
    for i in range(6):  # moss on the back of it
        tuft(m, -1.8 + 0.72 * i, 1.2 + 0.7 * math.sin(i * 2.1), 1.0, 5, i, 3.2)


def horns(m):  # two great horns ram up through the clay
    for s in (-1, 1):
        P = [(1.3, 0, -0.6), (3.3, 0.1, 1.2), (4.9, 0.1, 3.5), (4.9, -0.1, 5.9), (3.5, -0.3, 7.6), (1.9, -0.4, 8.3)]
        m.tube([(s * p[0], p[1], p[2]) for p in P], [1.25, 1.35, 1.25, 0.95, 0.5, 0], lambda t, k: m.g("bone", 0.26 + 0.42 * t + 0.08 * (k % 3)), 8)
    for i in range(11):
        a = math.tau * i / 11
        c, s = math.cos(a), math.sin(a)
        r = 2.1 + 0.7 * math.sin(i * 2.3)
        rock(m, r * 1.5 * c, r * 0.9 * s, 0.3, (1.3, 1.1, 1.5 + 0.9 * abs(math.sin(i * 1.7))), i, 20, math.degrees(a))
        m.spike((r * 2.0 * c, r * 1.3 * s, 0.1), (c, s, 0.2), 0.55, 2.6, (0, 0, 0), ("loam", "loam"), 4, 0.3)


def rays(m):  # yellow-green light out of the ground
    for a, L, w in ((90, 11.0, 0.95), (76, 6.5, 0.7), (104, 6.8, 0.7), (60, 4.4, 0.6), (120, 4.6, 0.6), (42, 5.0, 0.45), (138, 5.0, 0.45), (22, 3.0, 0.4), (158, 3.0, 0.4)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.ribbon([(0, 0, 0), (L * 0.22 * c, 0, L * 0.22 * s), (L * c, 0, L * s)], [w * 0.8, w, 0], (0, -1, 0), 0.7, GLOW, 0.85, 0.6)


def grass(m):  # a wide ring of tall grass
    for i in range(46):
        a = math.tau * i / 46
        r = (6.5, 7.4, 5.8)[i % 3] + 0.4 * math.sin(i * 1.9)
        c, s, h = math.cos(a), math.sin(a), (3.9, 3.0, 2.3)[i % 3] + 0.5 * math.sin(i * 2.7)
        for k in range(5):  # long blades that lean outwards, a few across the ring
            q = 0.8 * (k - 2) / 2 + 0.25 * math.sin(i * 3 + k)
            d = V((c * math.cos(q) - s * math.sin(q), s * math.cos(q) + c * math.sin(q), 0))
            d.y *= 0.2 if d.y < 0 else 1  # the front of the ring stands up: the viewer looks down on it
            b = V((r * c, r * s, 0)) + V((-s, c, 0)) * 0.34 * (k - 2)
            hh = h * (1 - 0.16 * abs(k - 2))
            m.ribbon([b, b + d * 0.2 * h + V((0, 0, hh * 0.6)), b + d * 0.62 * h + V((0, 0, hh))], [0.42, 0.62, 0], d + V((0, 0, 0.4)), 0.25, ("meadow", "lime") if (i + k) % 3 else ("meadow", "meadow"), 0.1 + 0.05 * (k % 3), 0.85)
    for a in (35, 118, 205, 262, 320):
        daisy(m, 5.2 * math.cos(math.radians(a)), 5.2 * math.sin(math.radians(a)), 1.9, 0.72)


def burst(m):  # the blow: light and crumbs of clay
    for i in range(9):
        a = math.radians(40 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.8, 2.4)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (0.9 * c, 0, 0.9 * s), (L * c, 0, L * s)], [0.3, 0.5, 0], (0, -1, 0), 0.8, GLOW, 0.9, 0.5)
        rock(m, 1.7 * math.cos(a + 0.35), -0.3, 1.7 * math.sin(a + 0.35), (0.42, 0.36, 0.5), i, 40 * i)


PROPS = {"EnkTurf": turf, "EnkCrater": crater, "EnkLumps": lumps, "EnkFistR": fist, "EnkFistL": lambda m: m.place(MIRROR, fist), "EnkSign": sign, "EnkBall": ball,
         "EnkGazelle": gazelle, "EnkBull": ox, "EnkTrail": trail, "EnkMountain": hill, "EnkHandR": lambda m: m.place(MIRROR, claw), "EnkHandL": claw, "EnkHorns": horns,
         "EnkRays": rays, "EnkGrass": grass, "EnkBurst": burst}
