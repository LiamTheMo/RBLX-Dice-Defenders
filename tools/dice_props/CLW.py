"""Boss RB12 Enkiru, in match studs (boss 12 tall, die 4): a ring of light with grass and daisies, his clay fists, the rocks he climbs out of, two giant horns, the hill that wakes, his mound.
Mockup: _overhaul_v3/uruk/RB12_Enkidu.png. The animals and the small clay come from the die (S10.py)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .S10 import rock
from .uruk import daisy, peak, tuft

rad = math.radians
at = lambda a, r, z=0.0: (r * math.cos(rad(a)), r * math.sin(rad(a)), z)


def ring(m):  # thin line of light on the floor, tufts and daisies on it
    m.hoop(9.0, 0.5, 0.3, "lime", 40, u=0.42)
    for i in range(6):
        x, y, _ = at(60 * i + 24, 9.0)
        tuft(m, x, y, 2.3, 8, i * 1.3)
        tuft(m, x * 1.02 + 1.2 * math.sin(i), y * 1.02 + 1.2 * math.cos(i), 1.5, 6, i * 2.1)
        x, y, _ = at(60 * i - 6, 9.0)
        daisy(m, x, y, 1.5, 1.05)
        tuft(m, x + 0.6, y + 0.4, 1.2, 5, i)


def shock(m):  # grass turned to light runs out over the floor
    m.hoop(8.2, 0.45, 0.3, "lime", 40, u=0.42)
    for i in range(20):
        a = 18 * i + 5 * math.sin(i * 2.3)
        c, s = math.cos(rad(a)), math.sin(rad(a))
        L = (6.4, 3.6, 4.8)[i % 3]
        turn = rad(a + 24 * (1 if i % 2 else -1))
        p, d = V((8.1 * c, 8.1 * s, 0.15)), V((math.cos(turn), math.sin(turn), 0))
        m.ribbon([p, p + d * L * 0.4 + V((0, 0, 0.9)), p + d * L + V((0, 0, 1.0 + 0.9 * (i % 2)))], [0.6, 1.5, 0], (0, 0, 1), 0.4, ("lime", "neon" if i % 4 == 0 else "lime"), 0.5, 0.85)


def fist(m):  # right fist, knuckles to -Y, 6 wide: slabs of clay, grass between them, a yellow stone on its back
    m.box((0, 0.4, 0), (5.2, 3.6, 4.4), "loam", 0.46, chamfer=0.24)
    for i in range(4):
        x = -1.95 + 1.3 * i
        k = 1 - 0.08 * abs(i - 1.5)
        m.box((x, -1.9, 0.85), (1.24, 2.0, 2.3 * k), "loam", 0.6, chamfer=0.24)
        m.box((x, -1.6, -1.15), (1.18, 1.9, 1.7 * k), "loam", 0.44, chamfer=0.24)
    m.box((2.75, -0.7, -0.4), (1.3, 3.2, 1.8), "loam", 0.55, chamfer=0.26)
    for j, (y, r) in enumerate(((2.9, 2.45), (4.6, 2.75), (6.4, 2.9))):
        m.at(MOVE(0, y, 0) @ ROT(90, "X"))
        m.lathe([(0, 0.95, "loam"), (r * 0.86, 0.95, "loam"), (r, 0.5, "loam"), (r, -0.5, "loam"), (r * 0.86, -0.95, "loam"), (0, -0.95, "loam")], 9, u=0.42 + 0.06 * (j % 2))
        m.at(Matrix())
    for x, y, z, h, lean in ((-1.3, 0.6, 2.1, 1.9, -20), (1.2, 1.4, 2.1, 1.7, 15), (-2.2, 3.4, 1.6, 1.8, -45), (1.9, 4.8, 2.0, 2.0, 35), (-0.4, 5.6, 2.7, 1.9, -8)):
        m.at(MOVE(x, y, z) @ ROT(lean, "Y"))
        tuft(m, 0, 0, h, 6, x)
    m.at(MOVE(0.2, 0.3, 2.3) @ ROT(90, "X"))
    m.at(Matrix())
    m.gem((0.2, -0.1, 2.25), 0.75, 0.5, "yellow", 4, 0, 0.7)
    m.at(MOVE(-2.62, 0.4, 0.2) @ ROT(90, "Y"))
    m.gem((0, 0, 0), 0.8, 0.45, "yellow", 4, 0, 0.7)
    m.at(Matrix())


def rocks(m):  # the floor broken open round him: big slabs of clay lean outwards, light between them
    for i in range(9):
        a = 40 * i + 7 * math.sin(i * 2.3)
        x, y, _ = at(a, 8.0 + 0.7 * math.sin(i * 1.9))
        h = 2.6 + 1.1 * abs(math.sin(i * 1.7))
        rock(m, x, y, 0.9, (1.7, 2.6, h), i, 26, a)
        x, y, _ = at(a + 19, 9.6)
        rock(m, x, y, 0.5, (1.0, 1.3, 1.3), i + 4, 18, a)
        c, s = math.cos(rad(a + 20)), math.sin(rad(a + 20))
        m.ribbon([(5.8 * c, 5.8 * s, 0.1), (7.4 * c, 7.4 * s, 2.4), (9.0 * c, 9.0 * s, 4.6 + 1.6 * (i % 2))], [0.9, 1.1, 0], (-s, c, 0), 0.3, ("yellow", "sun"), 0.85, 0.55)


def horn(m):  # right giant horn, out of a heap of clay at the origin, 14 tall, its tip comes back over him
    P = [(0.6, 0, -0.8), (1.9, 0, 2.2), (2.5, 0, 5.4), (2.0, 0, 8.6), (0.4, -0.1, 11.6), (-1.7, -0.2, 13.8)]
    m.tube(P, [2.0, 2.15, 1.95, 1.5, 0.85, 0], lambda t, k: m.g("bone", 0.24 + 0.4 * t + 0.09 * (k % 3)), 8)
    for i, (x, y, k, h) in enumerate(((-2.2, -1.6, 1.7, 1.6), (1.0, -2.8, 2.2, 2.0), (4.2, -1.2, 1.9, 2.2), (3.6, 1.8, 1.8, 1.8), (-0.6, 2.2, 1.7, 1.7), (5.8, 0.8, 1.1, 1.0), (-3.4, 0.4, 1.0, 1.0))):
        rock(m, x, y, 0.6, (k, k * 0.9, h), i, 12, 50 * i)
    for i, (x, y, h) in enumerate(((-0.4, -1.6, 3.0), (2.8, -1.8, 3.2), (4.0, 0.4, 2.6), (0.2, 1.4, 2.4))):
        tuft(m, x, y, h, 7, i, 1.4)
    for i, (a, L) in enumerate(((200, 4.2), (238, 3.0), (300, 3.2), (335, 4.4))):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        m.ribbon([(2.2 * c, 2.2 * s, 0.1), ((2 + L * 0.5) * c, (2 + L * 0.5) * s, 0.35), ((2 + L) * c, (2 + L) * s, 0.1)], [0.7, 0.9, 0], (0, 0, 1), 0.3, ("yellow", "sun"), 0.85, 0.6)


def hill(m):  # it sits up behind him: moss on its head, two eyes, two horns (front to -Y, 26 wide, 18 tall)
    peak(m, (0, 1.6, 0), 9.6, 16.0, 1.0, moss=0.8, n=10)
    for x, y, r, h, s in ((-7.4, 2.4, 5.2, 7.4, 2.0), (7.4, 2.4, 5.2, 7.8, 5.0), (-11.0, 3.0, 3.6, 3.8, 3.0), (11.0, 3.0, 3.6, 4.0, 7.0), (-3.8, -0.8, 3.4, 5.6, 4.0), (4.0, -0.8, 3.4, 5.0, 8.0)):
        peak(m, (x, y, 0), r, h, s, moss=0.74)
    m.at(MOVE(0, 1.6, 13.2))
    m.lathe([(0, 3.6, "meadow"), (2.6, 2.6, "meadow"), (4.2, 0.4, "meadow"), (4.4, -1.0, "meadow"), (0, -0.6, "meadow")], 9, u=0.55)
    m.at(Matrix())
    for i in range(9):  # tongues of moss hang from its head
        a = -170 + 20 * i
        x, y = 4.3 * math.cos(rad(a)), 1.6 + 4.3 * math.sin(rad(a))
        L = (2.6, 1.4, 2.0)[i % 3]
        m.ribbon([(x * 0.95, y + 0.2, 12.8), (x * 1.12, y - 0.35, 12.0 - L * 0.4), (x * 1.24, y - 0.8, 12.0 - L)], [1.7, 1.3, 0], (x, y - 1.6, 0.4), 0.4, ("meadow", "lime"), 0.45, 0.7)
    for s in (-1, 1):  # eyes
        m.slab([(s * 1.1, -4.6, 8.7), (s * 3.4, -3.9, 10.3), (s * 3.1, -4.3, 8.9), (s * 2.0, -4.9, 8.0)], 0.7, "yellow", None, 0.42)
        P = [(s * 3.4, 1.2, 11.6), (s * 6.4, 1.0, 11.4), (s * 8.6, 0.6, 13.0), (s * 9.0, 0.2, 15.6), (s * 7.6, 0.0, 18.0)]
        m.tube(P, [1.7, 1.75, 1.4, 0.85, 0], lambda t, k: m.g("bone", 0.26 + 0.42 * t + 0.09 * (k % 3)), 8)
    for i in range(8):
        a = 200 + 20 * i
        c, s = math.cos(rad(a)), math.sin(rad(a))
        r0, r1 = 9.4, 12.6 + 1.8 * (i % 2)
        m.ribbon([(r0 * c, 1.6 + r0 * 0.75 * s, 0.1), (11 * c, 1.6 + 11 * 0.75 * s, 0.4), (r1 * c, 1.6 + r1 * 0.75 * s, 0.1)], [0.8, 0.8, 0], (0, 0, 1), 0.3, ("yellow", "sun"), 0.85, 0.6)
        rock(m, 10.6 * math.cos(rad(a + 9)), 1.6 + 8 * math.sin(rad(a + 9)), 0.5, (1.4, 1.2, 1.5), i, 15, 40 * i)


def mound(m):  # what stays of him: a small green hill, one daisy (12 wide)
    n, R = 11, [(5.6, 0.0), (4.9, 1.5), (3.1, 2.9), (0, 3.5)]
    pt = lambda i, r, z: V((r * (1 + 0.09 * math.sin(i * 2.3 + z)) * math.cos(math.tau * i / n), r * (1 + 0.09 * math.sin(i * 2.3 + z)) * math.sin(math.tau * i / n), z))
    for q in range(3):
        (r0, z0), (r1, z1) = R[q], R[q + 1]
        for i in range(n):
            a, b, c, d = pt(i, r0, z0), pt(i + 1, r0, z0), pt(i + 1, r1, z1), pt(i, r1, z1)
            m.lit([a, b, c] if r1 == 0 else [a, b, c, d], "meadow", a + V((0, 0, 1.5)), 0.5 + 0.07 * ((i + q) % 2))
    m.face([pt(i, 5.6, 0) for i in range(n)][::-1], m.g("meadow", 0.2))
    for i, (a, r, k) in enumerate(((205, 5.6, 1.3), (232, 6.3, 0.9), (318, 5.8, 1.2), (345, 6.6, 0.7), (20, 5.8, 1.0), (150, 5.9, 0.9), (272, 6.6, 0.6))):
        x, y, _ = at(a, r)
        rock(m, x, y, 0.35, (k, k * 0.9, k * 0.8), i, 10, 40 * i)
    m.tube([(0, 0, 3.2), (0.25, 0, 5.0), (0, -0.1, 6.6)], [0.22, 0.18, 0.15], lambda t, k: m.g("meadow", 0.4 + 0.1 * (k % 2)), 5)
    for s in (-1, 1):
        m.leaf((0.1, 0, 4.0), (s * 2.0, -0.2, 5.0), (0, 0, 1), 0.9, rows=("lime", "meadow"))
    m.at(MOVE(0, -0.1, 6.7))
    m.flower(6, 1.6, 0.95, ("white", "white"), "sun", (0, -0.65, 1), 0.2, True)
    m.at(Matrix())


PROPS = {"ClwRing": ring, "ClwShock": shock, "ClwFistR": fist, "ClwFistL": lambda m: m.place(MIRROR, fist), "ClwRocks": rocks, "ClwHornR": horn, "ClwHornL": lambda m: m.place(MIRROR, horn),
         "ClwHill": hill, "ClwMound": mound, "ClwRock": lambda m: rock(m, 0, 0, 0, (1.0, 0.85, 0.75), 3, 20, 30)}
