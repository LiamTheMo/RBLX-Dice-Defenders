"""L15 Winged Bull: tan stone with teal glaze and gold: tiles, a gate, wings on plinths, a leg like a tower, the bull itself. After its mockup sheet (_overhaul_v3/uruk/L15_die.png)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import ox

STONE, GLAZE, GOLD, GLOW = "sand", "teal", "sun", ("teal", "white")
rad = math.radians


def pinion(m, L=5.0, y=0.0, rows=(STONE, GLAZE, STONE, GOLD), lo=0.26, hi=0.56):  # right wing carved from stone: root at the origin, tip up and out to +X, faces -Y
    A = [V((0, 0, 0)), V((L * 0.2, 0, L * 0.5)), V((L * 0.5, 0, L * 0.74))]
    at = lambda t: A[0].lerp(A[1], t * 2) if t < 0.5 else A[1].lerp(A[2], t * 2 - 1)
    for layer, (n, l0, l1, w, row, y0) in enumerate(((8, 0.52, 0.98, 0.2, rows[0], 0.0), (6, 0.4, 0.62, 0.17, rows[1], -0.26), (5, 0.24, 0.36, 0.17, rows[2], -0.5))):
        for i in range(n):
            t = i / (n - 1)
            q = rad(-52 + 112 * t)
            d = V((math.cos(q), 0, math.sin(q)))
            bend = V((-d.z, 0, d.x)) * 0.09 * L * (l0 + (l1 - l0) * t)
            p = at(t) + V((0, y + y0 - 0.03 * i, 0))
            ln = L * (l0 + (l1 - l0) * t)
            m.ribbon([p, p + d * ln * 0.42 - bend * 0.6, p + d * ln * 0.8, p + d * ln + bend], [L * 0.1, L * w, L * w * 0.8, 0], (0, -1, 0), 0.42, (row, row) if isinstance(row, str) else row, lo + 0.05 * (i % 2), hi)
    m.ribbon([A[0] + V((0.1, y - 0.75, -0.1)), A[1] + V((0.0, y - 0.8, 0)), A[2] + V((0.2, y - 0.72, 0.1)), A[2] + V((L * 0.2, y - 0.55, L * 0.14))], [L * 0.05, L * 0.075, L * 0.07, 0], (0, -1, 0), 0.34, (rows[3], rows[3]), 0.45, 0.7)


def square(m, prof):  # tower with four sides
    m.lathe([(r * 1.414, z, row) for r, z, row in prof], 4, turn=45, u=0.4, k=0.42)


def wing_r(m):  # stands on a plinth, foot at z = 0
    base = m.m.copy()
    m.at(base @ MOVE(1.6, 0, 0))
    square(m, [(0, 3.4, STONE), (0.75, 3.4, STONE), (0.95, 2.0, STONE), (1.1, 2.0, GOLD), (1.1, 1.7, GOLD), (1.02, 1.7, GLAZE), (1.08, 1.25, GLAZE), (1.5, 1.25, STONE), (1.6, 0, STONE), (0, 0, STONE)])
    m.at(base @ MOVE(0.2, -0.2, 1.9))
    pinion(m, 7.6)
    m.at(base)


def tiles(m):  # half a ring of paving, bent round the front
    for i in range(9):
        a = 200 + 17.5 * i
        m.at(ROT(a, "Z") @ MOVE(4.5, 0, 0.32) @ ROT(8 * math.sin(i * 2.1), "X"))
        g = i % 2 == 0
        m.box((0, 0, 0), (1.15, 1.22, 0.6), STONE, 0.42, chamfer=0.18)
        m.box((0, 0, 0.3), (0.82, 0.92 if g else 0.3, 0.16), GLAZE if g else GOLD, 0.46, chamfer=0.1)
    m.at(Matrix())


def rubble(m):  # blocks break up round it and lean out
    for i in range(12):
        a = 30 * i + 6
        c, s = math.cos(rad(a)), math.sin(rad(a))
        h = 2.6 + 1.1 * math.sin(i * 2.4) - (0.9 if s < -0.4 else 0)
        m.at(MOVE(4.2 * c, 4.2 * s, 0) @ ROT(a, "Z") @ ROT(24, "Y"))
        m.box((0, 0, h * 0.4), (1.5, 1.6, h), STONE, 0.36 + 0.08 * (i % 2), chamfer=0.14)
        if i % 3 == 0:
            m.box((0, 0, h * 0.62), (1.58, 1.68, 0.5), GLAZE, 0.42, chamfer=0.1)
        if i % 2:
            m.at(MOVE(6.2 * c, 6.2 * s, 2.0 + 1.6 * abs(math.sin(i * 1.7))) @ ROT(a, "Z") @ ROT(40 + 20 * i, "Y"))
            m.box((0, 0, 0), (0.7, 0.8, 1.3), STONE, 0.6, chamfer=0.25)
    m.at(Matrix())
    for i in range(10):
        a = rad(36 * i + 18)
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(1.6 * c, 1.6 * s, 0.05), (2.6 * c, 2.6 * s, 0.2), (6.4 * c, 6.4 * s, 0.05)], [0.4, 0.7, 0], (0, 0, 1), 0.3, GLOW, 0.75, 0.45)


def crown(m):  # helmet with two pairs of horns, a star and wings
    m.lathe([(0, 1.75, STONE), (0.8, 1.5, STONE), (1.35, 0.8, STONE), (1.5, 0, STONE), (1.62, 0, GOLD), (1.62, -0.42, GOLD), (0, -0.42, GOLD)], 10, u=0.42)
    for s in (-1, 1):
        for z, k in ((0.25, 1.0), (0.95, 0.72)):
            m.tube([(s * 0.35, -1.3 * (0.8 + 0.2 * k), z), (s * 1.3 * k, -1.45 * k, z - 0.12), (s * 1.95 * k, -0.95 * k, z + 0.3), (s * 1.85 * k, -0.85 * k, z + 1.15 * k)], [0.34 * k, 0.42 * k, 0.3 * k, 0], lambda t, q: m.g("bone", 0.35 + 0.1 * (q % 3) + 0.2 * t), 6)
        m.at((MIRROR if s < 0 else Matrix()) @ MOVE(1.15, 0.35, 0.7))
        pinion(m, 2.9)
        m.at(Matrix())
    m.star(6, 1.0, 0.5, 0.4, GOLD, None, c=(0, 0.75), y=-1.5, u=0.6)
    m.gem((0, -1.8, 0.75), 0.42, 0.34, "cyan", 6, u=0.7)


def feather(m):  # to -Y
    L, w = 2.5, 1.15
    m.ribbon([(0, L, 0), (0, L * 0.5, 0.14), (0, -L * 0.35, 0.16), (0, -L, 0)], [w * 0.35, w, w * 0.92, 0], (0, 0, 1), 0.42, (STONE, "bone"), 0.4, 0.75)
    for s, y in ((-1, 0.35), (1, 0.1), (-1, -0.3), (1, 0.62)):
        m.ribbon([(s * w * 0.12, y * L, 0.15), (s * w * 0.42, (y + 0.12) * L, 0.12), (s * w * 0.8, (y + 0.32) * L, 0.02)], [0.14, 0.34 * w, 0], (0, 0, 1), 0.3, ("bone", STONE), 0.4, 0.6)
    m.ribbon([(0, L * 1.3, 0.1), (0, L * 0.3, 0.42), (0, -L * 0.85, 0.3)], [0.16, 0.3, 0], (0, 0, 1), 0.16, (GLAZE, GLAZE), 0.6, 0.8)


def gate(m, w=6.4, h=6.2):  # shut: two towers, an arch with a star, doors with carved wings, light between the leaves
    for s in (-1, 1):
        m.at(MOVE(s * (w / 2 + 1.35), 0, 0))
        square(m, [(0, h + 2.0, STONE), (0.8, h + 2.0, STONE), (1.05, h + 1.35, STONE), (1.05, h + 1.35, GLAZE), (1.1, h + 0.75, GLAZE), (1.2, h + 0.7, GOLD), (1.2, h + 0.3, GOLD), (0.98, h + 0.3, STONE), (1.25, 1.75, STONE), (1.42, 1.7, GLAZE), (1.45, 1.3, GLAZE), (1.65, 1.25, STONE), (1.7, 0, STONE), (0, 0, STONE)])
        m.at(MOVE(s * (w / 2 + 1.35), -1.22, h * 0.6))
        m.gem((0, 0, 0), 0.5, 0.3, "cyan", 4, u=0.6)
        m.at(MOVE(s * 0.06, 0, 0) @ (MIRROR if s < 0 else Matrix()))
        P = [(0, 0), (w / 2, 0), (w / 2, h * 0.66)] + [(w / 2 * math.cos(rad(q)), h * 0.66 + h * 0.22 * math.sin(rad(q))) for q in (30, 60, 90)]
        m.slab([(x, 0, z) for x, z in P], 0.5, STONE, None, 0.26)
        m.at(MOVE(s * 0.5, -0.3, h * 0.2) @ (MIRROR if s < 0 else Matrix()) @ Matrix.Diagonal((1, 0.35, 1, 1)))
        pinion(m, 2.7)
        m.at(Matrix())
        for q in range(4):  # arch: a gold line inside, stones outside
            a0, a1 = rad(90 - s * 24 * q), rad(90 - s * 24 * (q + 1))
            f = lambda a, r: (r * w / 2 * math.cos(a), 0, h * 0.66 + (r - 1) * w / 2 + h * 0.22 * math.sin(a) + (r - 1) * 0.6 * math.sin(a))
            m.slab([f(a0, 1.0), f(a1, 1.0), f(a1, 1.1), f(a0, 1.1)], 0.95, GOLD, None, 0.5)
            m.slab([f(a0, 1.1), f(a1, 1.1), f(a1, 1.38), f(a0, 1.38)], 1.3, STONE, None, 0.34 + 0.1 * (q % 2))
    m.star(6, 1.35, 0.68, 0.5, GOLD, None, c=(0, h + 1.15), y=-0.75, u=0.55)
    m.gem((0, -1.15, h + 1.15), 0.6, 0.45, "cyan", 6, u=0.65)
    m.box((0, -0.12, h * 0.44), (0.16, 0.6, h * 0.86), "cyan", 0.85)
    for x, L in ((-2.6, 2.4), (-1.2, 3.4), (0.2, 4.6), (1.4, 3.2), (2.7, 2.2)):
        m.ribbon([(x, -0.6, 0.06), (x * 1.08, -1.4, 0.12), (x * 1.3, -0.6 - L, 0.06)], [0.5, 0.42, 0], (0, 0, 1), 0.14, GLOW, 0.7, 0.45)


def leg(m):  # comes down on the origin, as tall as a house
    n = 10
    P = [(0, 1.0, 10.5), (0, 0.5, 7.6), (0, 0, 5.2), (0, 0, 3.9)]
    m.tube(P, [1.7, 1.45, 1.55, 1.7], lambda t, k: m.g(STONE, 0.32 + 0.09 * (k % 3)), n)
    for i in range(n):  # hoof: glazed panels between stone
        a0, a1 = rad(36 * i), rad(36 * (i + 1))
        g = GLAZE if i % 2 else STONE
        for (r0, z0), (r1, z1), row in (((1.75, 4.0), (2.45, 0.9), g), ((2.55, 0.95), (2.7, 0.0), STONE)):
            c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
            m.slab([(r0 * c0, r0 * s0, z0), (r0 * c1, r0 * s1, z0), (r1 * c1, r1 * s1, z1), (r1 * c0, r1 * s0, z1)], 0.5, row, None, 0.38 + 0.06 * (i % 3))
        z = (4.7, 3.7)
        am = (a0 + a1) / 2
        r = 1.95
        for qa, za, qb, zb in ((a0, z[0], am, z[1]), (am, z[1], a1, z[0])):
            m.slab([(r * math.cos(qa), r * math.sin(qa), za), (r * math.cos(qb), r * math.sin(qb), zb), (r * math.cos(qb), r * math.sin(qb), zb + 0.6), (r * math.cos(qa), r * math.sin(qa), za + 0.6)], 0.4, GOLD, None, 0.55)
    m.lathe([(0, 0.9, STONE), (2.4, 0.9, STONE), (2.4, 0, STONE), (0, 0, STONE)], n, u=0.4)


def crack(m):  # the floor splits and shines
    m.cracks(1.2, 7.4, 9, "teal", 0.62, 0.1, 5)
    for i in range(14):
        a = rad(360 / 14 * i + 9)
        c, s, L = math.cos(a), math.sin(a), (5.6, 3.6, 4.6)[i % 3]
        m.ribbon([(2.0 * c, 2.0 * s, 0.1), (3.0 * c, 3.0 * s, 0.7), (L * c, L * s, 1.9)], [0.3, 0.55, 0], (0, 0, 1), 0.3, GLOW, 0.7, 0.45)
    for i in range(7):
        a = rad(51 * i + 25)
        r = 5.2 + 0.9 * math.sin(i * 2.2)
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 0.5 + 0.8 * abs(math.sin(i * 1.7))) @ ROT(51 * i, "Z") @ ROT(18, "X"))
        m.box((0, 0, 0), (1.1, 0.8, 0.4), STONE, 0.5, chamfer=0.2)
    m.at(Matrix())


def bull(m):  # lands with its wings up, horns of gold
    ox(m, (STONE, "bone"), GOLD, "cyan", 0.36, 0, 1.15, 0.35)
    for s in (0, 1):
        m.at(MIRROR if s else Matrix())
        for x, y in ((1.4, -1.68), (1.15, 2.42)):  # bands on the legs, glazed hooves
            m.lathe([(0, 1.35, GOLD), (0.62, 1.35, GOLD), (0.66, 1.1, GOLD), (0.62, 1.08, GLAZE), (0.84, 0.22, GLAZE), (0.95, 0.2, STONE), (0.98, 0, STONE), (0, 0, STONE)], 8, c=(x, y, 0), u=0.42)
        m.ribbon([(0.2, -0.9, 5.2), (1.2, -1.1, 4.7), (1.72, -1.2, 3.6), (1.6, -1.3, 2.8)], [0.2, 0.34, 0.34, 0], (0.6, -0.3, 0.6), 0.3, (GOLD, GOLD), 0.45, 0.6)
        m.at((MIRROR if s else Matrix()) @ MOVE(0.75, 0.4, 4.0) @ ROT(-10, "Z") @ ROT(30, "Y"))
        pinion(m, 4.8)
    m.at(Matrix())
    m.ribbon([(0, -1.7, 5.12), (0, -0.6, 5.28), (0, 0.7, 4.45), (0, 2.4, 4.1)], [0.4, 1.0, 0.95, 0], (0, 0, 1), 0.34, (GLAZE, GLAZE), 0.4, 0.5)
    m.gem((0, -3.45, 3.42), 0.34, 0.3, "cyan", 4, u=0.7)


def ray(m):  # light where the wings meet, foot at the origin
    m.ribbon([(0, 0, 0), (0, 0, 2.6), (0, 0, 10.5)], [0.3, 0.9, 0], (0, -1, 0), 0.8, GLOW, 0.8, 0.5)
    for s in (-1, 1):
        for x, z, L in ((0.6, 1.0, 5.4), (0.5, 3.2, 4.4), (0.4, 5.4, 3.4)):
            m.ribbon([(s * x, 0, z), (s * (x + L * 0.35), 0, z + L * 0.3), (s * (x + L * 0.62), 0, z + L)], [0.2, 0.42, 0], (0, -1, 0), 0.4, GLOW, 0.6, 0.45)
    for i in range(10):
        a = rad(36 * i)
        m.ribbon([(0.4 * math.cos(a), 0.4 * math.sin(a), 0.08), (1.6 * math.cos(a), 1.6 * math.sin(a), 0.2), ((5.2 - 1.6 * (i % 2)) * math.cos(a), (5.2 - 1.6 * (i % 2)) * math.sin(a), 0.08)], [0.3, 0.6, 0], (0, 0, 1), 0.25, GLOW, 0.75, 0.45)


def burst(m):
    for i in range(10):
        a = rad(36 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.1, 1.7, 2.5)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.46, 0], (0, -1, 0), 0.8, GLOW, 0.75, 0.45)


PROPS = {"LamTiles": tiles, "LamPinR": lambda m: pinion(m, 2.6), "LamPinL": lambda m: m.place(MIRROR, lambda q: pinion(q, 2.6)), "LamRubble": rubble, "LamCrown": crown, "LamFeather": feather, "LamGate": gate,
         "LamWingR": wing_r, "LamWingL": lambda m: m.place(MIRROR, wing_r), "LamRay": ray, "LamHoof": leg, "LamCrack": crack, "LamBull": bull, "LamBurst": burst}
