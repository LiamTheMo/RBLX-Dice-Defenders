"""R17 Temple Lion: warm bronze, red doors, golden light: a temple step, a gate, two paws, a roaring head, three lions that leap. After its mockup sheet (_overhaul_v3/uruk/R17_die.png)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import beast, block

BRONZE, DARK, GOLD, GLOW = "copper", "loam", "sun", ("sun", "fire")
rad = math.radians


def dais(m):  # low temple step round the die, a post on each side, two red pennants
    for k, (r, z, h, w) in enumerate(((2.45, 0.55, 0.5, 1.1), (3.2, 0.22, 0.44, 1.3))):
        for a in range(4):
            m.at(ROT(90 * a, "Z") @ MOVE(0, -r, z))
            m.box((0, 0, 0), (2 * r + w * 0.9, w, h), BRONZE, 0.3 - 0.08 * k, chamfer=0.12)
    m.at(MOVE(0, -3.75, 0.42))
    m.gem((0, 0, 0), 0.6, 0.85, GOLD, 4, u=0.5)
    for s in (-1, 1):
        m.at(MOVE(s * 2.2, -3.75, 0.62) @ ROT(-46, "X"))
        m.slab([(-0.75, 0, 0.35), (0.75, 0, 0.35), (0.75, 0, -1.6), (0, 0, -1.05), (-0.75, 0, -1.6)], 0.16, "rust", GOLD, 0.42)
        m.at(MOVE(s * 5.0, 1.2, 0))
        m.box((0, 0, 0.35), (2.0, 2.0, 0.7), BRONZE, 0.24, chamfer=0.12)
        m.box((0, 0, 0.95), (1.45, 1.45, 0.6), BRONZE, 0.32, chamfer=0.12)
        m.lathe([(0, 3.0, BRONZE), (0.62, 3.0, BRONZE), (0.85, 1.2, BRONZE), (0, 1.2, BRONZE)], 4, (0, 0, 0), 45, 0.3)
        m.box((0, 0, 2.75), (1.02, 1.02, 0.3), GOLD, 0.45)
        m.lathe([(0, 4.4, BRONZE), (0.9, 3.55, BRONZE), (0.75, 3.0, BRONZE), (0, 3.0, BRONZE)], 4, (0, 0, 0), 45, 0.42)
        m.at(MOVE(s * 4.8, 1.2, 5.6) @ ROT(s * 16, "Y") @ ROT(24, "X"))
        m.hoop(0.95, 0.3, 0.26, GOLD, 18, z=-0.1, u=0.5)
    m.at(Matrix())


def gate(m):  # stands behind it with open doors, foot at z = 0
    for s in (-1, 1):
        m.box((s * 5.0, 0.4, 0.6), (2.6, 2.4, 1.2), BRONZE, 0.18, chamfer=0.14)
        m.slab([(s * 3.9, 0.4, 1.2), (s * 6.0, 0.4, 1.2), (s * 5.5, 0.4, 7.4), (s * 3.9, 0.4, 7.4)], 1.7, BRONZE, None, 0.24)
        m.box((s * 5.0, 0.3, 4.2), (1.9, 2.1, 0.45), GOLD, 0.35, chamfer=0.1)
        m.box((s * 4.7, 0.4, 7.7), (2.6, 2.3, 0.9), BRONZE, 0.36, chamfer=0.14)
        m.at(MOVE(s * 3.8, -0.5, 0.2) @ ROT(-s * 58, "Z"))
        m.box((-s * 1.6, 0, 3.4), (3.2, 0.45, 6.6), "rust", 0.3, chamfer=0.08)
        m.box((-s * 1.6, -0.24, 3.4), (2.4, 0.2, 5.6), "rust", 0.46, chamfer=0.08)
        m.gem((-s * 1.6, -0.36, 3.7), 0.7, 1.15, GOLD, 4, u=0.5)
        m.at(Matrix())
    m.box((0, 0.4, 8.4), (8.6, 1.9, 0.9), BRONZE, 0.3, chamfer=0.14)
    m.slab([(-3.6, 0.4, 8.8), (3.6, 0.4, 8.8), (2.2, 0.4, 9.9), (0, 0.4, 10.7), (-2.2, 0.4, 9.9)], 1.7, BRONZE, None, 0.4)
    m.gem((0, -0.6, 9.55), 0.7, 0.85, GOLD, 4, u=0.55)
    for i in range(9):  # light over the floor
        a = rad(-90 + 15 * (i - 4))
        c, s, L = math.cos(a), math.sin(a), 7.8 if i % 2 == 0 else 6.2
        m.ribbon([(0.5 * (i - 4), 0, 0.08), (0.5 * (i - 4) + 0.5 * L * c, 0.5 * L * s, 0.12), (0.5 * (i - 4) + L * c, L * s, 0.08)], [0.2, 0.75, 0], (0, 0, 1), 0.12, GLOW, 0.85, 0.35)


def paw(m):  # right paw: comes in from +X, claws hang towards -X and down, front plane
    m.tube([(5.6, 0, 1.9), (4.0, 0, 1.6), (2.4, 0, 0.7), (1.4, 0, 0.1)], [1.05, 0.95, 0.9, 0.85], lambda t, k: m.g(BRONZE, 0.24 + 0.1 * (k % 3)), 7)
    m.orb((1.1, 0, 0.0), 1.25, BRONZE, 1, (1.1, 1.15, 0.85), 0.42)
    for i in range(4):
        y = -0.95 + 0.63 * i
        m.orb((0.15, y, -0.35), 0.52, BRONZE, 0, (1.15, 0.9, 1.0), 0.5)
        m.tube([(-0.2, y, -0.4), (-0.75, y, -0.75), (-0.95, y, -1.55)], [0.3, 0.24, 0], lambda t, k: m.g(GOLD, 0.5 + 0.35 * t), 5)


def mask(m):  # lion face with a mane of blades, a blue stone, a ring in the mouth
    for n, r, L, w, y, rows in ((12, 1.3, 1.9, 1.15, 0.25, (GOLD, BRONZE)), (12, 1.1, 1.2, 0.8, -0.05, (BRONZE, GOLD))):
        for i in range(n):
            a = math.tau * (i + 0.5 * (r < 1.2)) / n
            c, s = math.cos(a), math.sin(a)
            m.ribbon([(r * 0.7 * c, y, r * 0.7 * s), ((r + L * 0.35) * c, y - 0.1, (r + L * 0.35) * s), ((r + L) * c, y, (r + L) * s)], [0.4, w, 0], (0, -1, 0), 0.4, rows, 0.35, 0.7)
    m.slab([(-1.3, -0.4, 0.9), (0, -0.4, 1.35), (1.3, -0.4, 0.9), (1.15, -0.4, -0.5), (0.6, -0.4, -1.3), (-0.6, -0.4, -1.3), (-1.15, -0.4, -0.5)], 0.8, BRONZE, None, 0.42)
    m.slab([(-0.3, -0.95, 0.75), (0.3, -0.95, 0.75), (0.5, -0.95, -0.45), (-0.5, -0.95, -0.45)], 0.5, GOLD, None, 0.42)
    m.box((0, -1.05, -0.6), (1.15, 0.6, 0.45), BRONZE, 0.55, chamfer=0.25)
    for s in (-1, 1):
        m.slab([(s * 0.35, -0.86, 0.45), (s * 1.1, -0.8, 0.75), (s * 1.05, -0.8, 0.42), (s * 0.45, -0.86, 0.15)], 0.16, "pitch", None, 0.2)
    m.gem((0, -1.0, 1.15), 0.42, 0.55, "aqua", 4, u=0.5)
    m.at(MOVE(0, -1.15, -1.75) @ ROT(90, "X"))
    m.hoop(0.95, 0.34, 0.3, GOLD, 18, z=-0.15, u=0.5)
    m.at(Matrix())


def head(m):  # roars to -Y; middle of the jaws at the origin
    for ring, (y, r, L, w, n) in enumerate(((3.6, 1.9, 3.6, 1.5, 11), (2.4, 1.8, 3.1, 1.35, 11), (1.2, 1.55, 2.3, 1.1, 10))):  # mane blows back
        for i in range(n):
            a = math.tau * (i + 0.5 * (ring % 2)) / n
            d = V((math.cos(a), 0, math.sin(a)))
            b = V((0, y, 0.7)) + d * r * 0.6
            m.ribbon([b, b + d * L * 0.45 + V((0, L * 0.12, 0)), b + d * L * 0.85 + V((0, L * 0.6, 0))], [0.8, w, 0], (d + V((0, -0.8, 0))).normalized(), 0.5, (BRONZE, DARK) if ring % 2 else (BRONZE, GOLD), 0.55, 0.3)
    m.orb((0, 1.7, 0.9), 1.75, BRONZE, 1, (0.92, 1.1, 1.0), 0.4)
    m.slab([(0, 0.9, 2.3), (0, -1.6, 1.55), (0, -2.0, 0.95), (0, -1.7, 0.45), (0, 1.0, 0.35)], 1.5, BRONZE, None, 0.46)  # upper jaw
    m.box((0, -1.85, 1.35), (0.9, 0.5, 0.45), "pitch", 0.25, chamfer=0.2)
    m.slab([(0, 1.4, -0.5), (0, -0.9, -1.9), (0, -1.25, -1.55), (0, -1.0, -1.1), (0, 1.0, 0.1)], 1.25, BRONZE, None, 0.34)  # lower jaw
    m.slab([(0, 1.3, 0.35), (0, -1.2, 0.5), (0, -0.7, -1.2), (0, 1.0, 0.0)], 0.9, "pitch", None, 0.12)
    for s in (-1, 1):
        m.slab([(s * 0.72, 0.1, 1.75), (s * 0.86, -0.85, 1.5), (s * 0.86, -0.7, 1.25), (s * 0.74, 0.1, 1.4)], 0.2, GOLD, "yellow", 0.7)
        m.spike((s * 0.55, -1.55, 0.6), (0, -0.1, -1), 0.24, 0.85, (0, 0, 0), ("bone", "yellow"), 4)
        m.spike((s * 0.42, -1.0, -1.3), (0, -0.25, 1), 0.22, 0.75, (0, 0, 0), ("bone", "yellow"), 4)
        m.orb((s * 1.15, 1.9, 2.4), 0.5, BRONZE, 0, (0.6, 1, 1.1), 0.5)


def roar(m):  # three bows of sound go to -Y, they stand in the YZ plane
    for r, w in ((1.7, 0.42), (3.1, 0.6), (4.7, 0.8)):
        P = [(0, -r * math.cos(rad(a)), 1.12 * r * math.sin(rad(a))) for a in range(-48, 49, 12)]
        n = len(P)
        m.ribbon(P, [w * math.sin(math.pi * (0.06 + 0.88 * i / (n - 1))) for i in range(n)], (-1, 0, 0), 0.5, GLOW, 0.75, 0.75)


def leap(m):  # a lion leaps to -Y, light streams behind
    base = ROT(-8, "X") @ Matrix.Diagonal((1, 1.3, 1, 1))
    m.at(base)
    beast(m, "lion", (BRONZE, GOLD), glow="yellow", leap=60)
    m.at(base)
    for ring, (q, y0, L, w) in enumerate(((0.5, -2.4, 1.6, 0.8), (0.7, -1.8, 2.3, 1.0))):  # mane blows back
        for i in range(8):
            a = math.tau * (i + 0.5 * ring) / 8
            d = V((math.cos(a), 0, math.sin(a)))
            b = V((0, y0, 3.3)) + d * q
            m.ribbon([b, b + d * 0.75 + V((0, L * 0.4, 0.05)), b + d * 0.7 + V((0, L, 0.35))], [0.5, w, 0], d, 0.35, (BRONZE, GOLD) if ring else (DARK, BRONZE), 0.4, 0.75)
    for dx, dz, L in ((0.5, 2.9, 7.5), (-0.5, 2.2, 6.5), (0.1, 1.4, 5.0)):
        m.ribbon([(dx, 2.2, dz), (dx, 2.2 + L * 0.4, dz + 0.1), (dx, 2.2 + L, dz - 0.3)], [0.2, 0.5, 0], (0, 0, 1), 0.2, GLOW, 0.8, 0.4)
    m.at(Matrix())


def claw(m):  # one great claw to -Y, bronze on top, gold below
    P = [(0, 2.3, -0.2), (0, 1.2, 0.55), (0, -0.2, 0.7), (0, -1.5, 0.2), (0, -2.6, -0.9)]
    m.ribbon(P, [0.7, 1.35, 1.3, 0.8, 0], (0, 0.2, 1), 0.7, (BRONZE, GOLD), 0.4, 0.6)
    m.ribbon([(0, 1.9, -0.35), (0, 0.6, 0.15), (0, -0.8, 0.05), (0, -2.3, -0.9)], [0.3, 0.9, 0.7, 0], (0, 0, -1), 0.4, (GOLD, "yellow"), 0.5, 0.8)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.48, 0], (0, -1, 0), 0.8, GLOW, 0.8, 0.4)


PROPS = {"LioDais": dais, "LioGate": gate, "LioPawR": paw, "LioPawL": lambda m: m.place(MIRROR, paw), "LioMask": mask, "LioHead": head, "LioRoar": roar, "LioLeap": leap, "LioClaw": claw, "LioBurst": burst}
