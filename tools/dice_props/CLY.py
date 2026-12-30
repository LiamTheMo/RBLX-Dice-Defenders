"""CLY: the set of the drop film of S10 (Play/DropFilms/S10), in studs at the scale of the bosses (Enkiru is 10.2 tall), foot at the origin, front to -Y.
A dry plain, the mound he sleeps in (five shells round one core of light), what grows where he touches it, his animals (body and legs apart so that they
can run: hips at the origin of a thigh, knee at the origin of a shin), the giant that stands up behind him. City and hills: URK.py; gates: GIL.py."""
import random

from .kit import MOVE, ROT, Matrix, V, math
from .uruk import cedar


def plain(m, size=126, cell=9.6, seed=4):  # mud plates with cracks between them; the ground below shows as the crack
    g = random.Random(seed)
    nx, ny = int(size / cell) + 1, int(size / (cell * 0.866)) + 1
    at = {}
    for j in range(-1, ny + 1):
        for i in range(-1, nx + 1):
            at[i, j] = ((i + 0.5 * (j % 2)) * cell - size / 2 + g.uniform(-2.2, 2.2), j * cell * 0.866 - size / 2 + g.uniform(-2.2, 2.2))
    for j in range(ny):
        for i in range(nx):
            k = j % 2
            ring = [(i + 1, j), (i + k, j + 1), (i + k - 1, j + 1), (i - 1, j), (i + k - 1, j - 1), (i + k, j - 1)]
            c = at[i, j]
            pts = []
            for a, b in zip(ring, ring[1:] + ring[:1]):
                x, y = (c[0] + at[a][0] + at[b][0]) / 3, (c[1] + at[a][1] + at[b][1]) / 3
                d = math.hypot(x - c[0], y - c[1]) or 1
                q = 1 - 0.32 / d
                pts.append((c[0] + (x - c[0]) * q, c[1] + (y - c[1]) * q))
            u, h, t = g.uniform(0.34, 0.5), g.uniform(0.22, 0.42), g.uniform(-0.012, 0.012)
            row = "wood" if g.random() < 0.1 else "bark"
            top = [(x, y, h + t * (x - c[0])) for x, y in pts]
            m.lit(top, row, (0, 0, 1), u, 0.1)
            for a, b in zip(top, top[1:] + top[:1]):
                m.lit([a, b, (b[0], b[1], -0.2), (a[0], a[1], -0.2)], row, ((a[0] + b[0]) / 2 - c[0], (a[1] + b[1]) / 2 - c[1], 0), u - 0.12, 0.2)


R, H = (10.6, 9.2, 6.2, 2.4), (0.0, 3.1, 5.4, 6.5)  # the rings of the mound


def shell(n):  # one fifth of the mound: thick plates, a gap round every one
    def draw(m):
        g = random.Random(20 + n)
        a0 = 72 * n
        for q in range(3):
            cuts = 3 - (q == 2) - (q == 1)
            for i in range(cuts):
                lo, hi = a0 + 72 * i / cuts + g.uniform(0.6, 1.6), a0 + 72 * (i + 1) / cuts - g.uniform(0.6, 1.6)
                p = []
                for a, r, z in ((lo, R[q], H[q]), (hi, R[q], H[q]), (hi, R[q + 1], H[q + 1]), (lo, R[q + 1], H[q + 1])):
                    b, k = math.radians(a), g.uniform(0.94, 1.07)
                    p.append(V((r * k * math.cos(b), r * k * math.sin(b), z * g.uniform(0.9, 1.1))))
                mid = sum(p, V()) / 4
                bump = mid * g.uniform(-0.01, 0.09)
                m.slab([mid + (v - mid) * 0.96 + bump for v in p], g.uniform(0.9, 1.5), "bark" if (q + i + n) % 3 == 0 else "wood", "wood", g.uniform(0.24, 0.36), 0.36)
            if q == 0:  # it has lain there so long that the plain has grown up its sides
                for k in range(5):
                    b, r = math.radians(a0 + 7 + 14.5 * k + g.uniform(-3, 3)), g.uniform(10.6, 12.2)
                    m.chunk((r * math.cos(b), r * math.sin(b), 0.2), g.uniform(0.7, 1.7), "wood" if k % 2 else "bark", k + n, 0.28)
            if q == 1:
                a = math.radians(a0 + 36 + g.uniform(-12, 12))
                for k in range(5):  # dead grass on its back
                    b = a + 0.05 * (k - 2)
                    s = (R[1] - 1.2) * V((math.cos(b), math.sin(b), 0)) + V((0, 0, H[1] + 1.5))
                    m.leaf(s, s + V((0.7 * math.cos(b) + 0.4 * (k - 2), 0.7 * math.sin(b), 1.5 + 0.3 * (k % 2))), (-math.sin(b), math.cos(b), 0), 0.34, rows=("reed", "wood"))
    return draw


def core(m):  # what glows between them (Neon)
    prof = [(0, H[3] - 0.7, "lime"), (R[3], H[3] - 0.75, "lime"), (R[2] - 0.5, H[2] - 0.6, "lime"), (R[1] - 0.6, H[1] - 0.2, "lime"), (R[0] - 0.7, 0, "lime")]
    m.lathe(prof, 15, u=0.5)


def clod(seed, r=2.4):  # a lump of clay, crusted
    def draw(m):
        m.chunk((0, 0, r * 0.72), r, "wood", seed, 0.26)
        for i in range(6):
            a = 1.05 * i + seed
            m.chunk((r * 0.8 * math.cos(a), r * 0.8 * math.sin(a), r * (0.5 + 0.4 * (i % 3) / 2)), r * 0.34, "bark" if i % 2 else "wood", i + seed, 0.24)
    return draw


def blades(m, c, n, h, w=0.36, spread=0.9, rows=("meadow", "reed"), seed=0, lo=0.25, hi=0.75):
    g = random.Random(seed)
    for i in range(n):
        a, k = 6.283 * i / n + g.uniform(-0.3, 0.3), g.uniform(0.62, 1.05)
        d = V((math.cos(a), math.sin(a), 0)) * spread * g.uniform(0.5, 1.2)
        b = V(c) + d * 0.25
        m.ribbon([b, b + d * 0.45 + V((0, 0, h * k * 0.62)), b + d * 1.2 + V((0, 0, h * k))], [w * 0.8, w, 0], (math.sin(a), -math.cos(a), 0.2), 0.2, rows, lo, hi)


def tuft(seed, n=11, h=3.0, blooms=0):
    def draw(m):
        g = random.Random(seed)
        for k in range(3):
            blades(m, (g.uniform(-1.6, 1.6), g.uniform(-1.6, 1.6), 0), n - 3 * k, h * (1 - 0.18 * k), seed=seed + k, rows=("meadow", "reed") if k % 2 == 0 else ("lime", "meadow"))
        for k in range(blooms):
            a = 2.1 * k + seed
            c = V((1.5 * math.cos(a), 1.5 * math.sin(a), h * (0.86 + 0.14 * (k % 2))))
            m.tube([(c.x * 0.5, c.y * 0.5, 0), c], [0.09, 0.07], lambda t, q: m.g("meadow", 0.3 + 0.2 * t), 4)
            m.at(MOVE(*c))
            m.flower(6, 0.95, 0.5, (("white", "pink"), ("sun", "yellow"), ("lilac", "violet"))[(k + seed) % 3], "sun", (0.3 * math.cos(a), 0.3 * math.sin(a) - 0.5, 1))
            m.at(Matrix())
    return draw


def turf(m, r=60, n=40):  # the green that runs over the plain: flat, its edge all blades
    g = random.Random(5)
    rim = [g.uniform(0.86, 1.0) for _ in range(n)]
    p = lambda i, q: (r * q * (rim[i % n] if q > 0.7 else 1) * math.cos(6.283 * i / n), r * q * (rim[i % n] if q > 0.7 else 1) * math.sin(6.283 * i / n), 0.62 - 0.2 * q)
    qs = (0.0, 0.18, 0.4, 0.62, 0.82, 1.0)
    for a, b in zip(qs, qs[1:]):
        for i in range(n):
            pts = [p(i, a), p(i, b), p(i + 1, b)] + ([p(i + 1, a)] if a else [])
            m.lit(pts, "meadow", (0, 0, 1), 0.27, 0)
    for i in range(46):  # patches: a colour per tile would draw a fan
        a, q, w = g.uniform(0, 6.28), math.sqrt(g.uniform(0.004, 0.62)), g.uniform(2.5, 7)
        c = V((r * q * math.cos(a), r * q * math.sin(a), 0.64 - 0.2 * q + 0.002 * i))
        k = g.randint(6, 9)
        m.lit([c + V((w * g.uniform(0.6, 1.1) * math.cos(6.283 * j / k), 0.7 * w * g.uniform(0.6, 1.1) * math.sin(6.283 * j / k), 0)) for j in range(k)], "meadow", (0, 0, 1), 0.24 if i % 2 else 0.3, 0)
    for i in range(n * 3):
        a, q = 6.283 * i / (n * 3), rim[(i // 3) % n]
        c = V((r * q * math.cos(a), r * q * math.sin(a), 0.2)) * 0.985
        d = V((math.cos(a), math.sin(a), 0))
        m.ribbon([c, c + d * 1.6 + V((0, 0, 1.1)), c + d * 3.6 + V((0, 0, 1.4 + 0.8 * (i % 3)))], [1.5, 1.2, 0], (0, 0, 1), 0.2, ("lime", "meadow"), 0.3, 0.85)


def bloom(m):  # one flower on its stem, 2.6 high
    m.tube([(0, 0, -0.2), (0.12, 0, 1.0), (0, -0.1, 2.1)], [0.17, 0.13, 0.11], lambda t, k: m.g("meadow", 0.3 + 0.3 * t), 5)
    for s in (-1, 1):
        m.leaf((0, 0, 0.5), (s * 1.2, -0.2, 1.2), (0, 1, 0), 0.6, rows=("meadow", "reed"))
    m.at(MOVE(0, -0.1, 2.1))
    m.flower(7, 1.35, 0.72, ("white", "pink"), "sun", (0, -0.75, 0.66), 0.4)
    m.at(Matrix())


def sprout(m):  # two young leaves, 1.6 high
    m.tube([(0, 0, -0.2), (0.05, 0, 0.9)], [0.13, 0.1], lambda t, k: m.g("lime", 0.4 + 0.3 * t), 5)
    for s in (-1, 1):
        m.ribbon([(0, 0, 0.8), (s * 0.7, 0, 1.5), (s * 1.4, -0.1, 1.45)], [0.2, 0.72, 0], (0, -0.3, 1), 0.16, ("lime", "meadow"), 0.5, 0.9)


# ---- the animals ----------------------------------------------------------------------------------------------------------------

def hide(m, a="terra", lo=0.26, hi=0.46):  # one row only: a face with corners in two rows would show every row between them
    return lambda t, k: m.g(a, (lo if (int(t * 7) + k) % 4 else hi) + 0.05 * (k % 3))


def gazelle(m):  # body, neck and head; hips 4.1 high, fore at y = -1.9, hind at y = 2.2; the horns end at 10.6
    m.tube([(0, 3.3, 4.5), (0, 2.6, 4.6), (0, 1.0, 4.6), (0, -0.7, 4.35), (0, -2.0, 4.5), (0, -2.75, 4.9)], [0.25, 1.0, 1.0, 1.1, 1.05, 0.35], hide(m), 8)
    m.tube([(0, -1.7, 4.7), (0, -2.7, 6.0), (0, -3.05, 7.2)], [0.88, 0.52, 0.42], hide(m), 7)
    m.tube([(0, -2.6, 7.5), (0, -3.1, 7.55), (0, -3.9, 7.15), (0, -4.6, 6.8), (0, -4.8, 6.7)], [0.22, 0.6, 0.46, 0.27, 0.12], hide(m), 7)
    m.box((0, -4.72, 6.75), (0.36, 0.3, 0.26), "wood", 0.3, chamfer=0.3)
    for s in (-1, 1):
        m.gem((s * 0.5, -3.45, 7.5), 0.16, 0.2, "lime", 5, u=0.8)
        m.ribbon([(s * 0.4, -2.9, 7.8), (s * 1.1, -2.6, 8.3), (s * 1.7, -2.4, 8.35)], [0.3, 0.55, 0], (0, -1, 0.3), 0.16, ("wood", "terra"), 0.3, 0.7)
        P = [(s * 0.24, -2.85, 7.95), (s * 0.42, -2.45, 8.9), (s * 0.85, -2.2, 9.7), (s * 0.7, -2.65, 10.6)]
        m.tube(P, [0.2, 0.17, 0.12, 0], lambda t, k: m.g("bone", 0.25 + 0.6 * t), 6)
        for k in range(4):
            t = 0.12 + 0.15 * k
            m.box(tuple(P[0][i] + (P[1][i] - P[0][i]) * t * 1.6 for i in range(3)), (0.5, 0.5, 0.1), "wood", 0.5, chamfer=0.3)
    m.tube([(0, 3.1, 4.8), (0, 3.7, 4.5), (0, 3.8, 3.7)], [0.2, 0.14, 0.1], hide(m), 5)
    blades(m, (0, 3.8, 3.75), 5, -0.9, 0.24, 0.3, seed=3)
    for i in range(7):  # grass has begun to grow on its back
        y = 2.4 - 0.75 * i
        m.leaf((0.1 * (-1) ** i, y, 5.35), (0.45 * (-1) ** i, y + 0.5, 6.3 + 0.25 * (i % 2)), (1, 0, 0), 0.3, rows=("meadow", "reed"))


def ox(m):  # hips 4.4 high, fore at y = -2.6, hind at y = 3.0
    m.tube([(0, 4.4, 5.0), (0, 3.6, 5.2), (0, 1.4, 5.2), (0, -1.0, 5.5), (0, -2.8, 6.0), (0, -4.0, 5.6)], [0.6, 1.7, 1.8, 2.05, 2.15, 1.0], hide(m, "wood", 0.36, 0.52), 9)
    for i in range(5):
        m.chunk((0, -3.2 + 1.2 * i, 7.7 - 0.3 * i), 0.95 - 0.09 * i, "terra", i + 3, 0.5)
    m.tube([(0, -3.2, 6.0), (0, -4.6, 5.7)], [1.5, 1.05], hide(m, "wood", 0.36, 0.52), 8)
    m.box((0, -5.1, 5.6), (1.9, 1.7, 1.8), "wood", 0.5, chamfer=0.22)
    m.box((0, -6.1, 5.1), (1.4, 1.1, 1.1), "terra", 0.5, chamfer=0.25)
    for s in (-1, 1):
        m.gem((s * 0.8, -5.9, 5.95), 0.17, 0.2, "lime", 5, u=0.8)
        P = [(s * 0.7, -5.0, 6.4), (s * 2.1, -5.1, 6.7), (s * 2.9, -5.7, 7.7), (s * 2.5, -6.1, 8.9)]
        m.tube(P, [0.5, 0.42, 0.28, 0], lambda t, k: m.g("bone", 0.22 + 0.6 * t), 6)
        m.leaf((s * 0.9, -4.7, 6.0), (s * 2.0, -4.5, 5.7), (0, 0, 1), 0.7, rows=("wood", "terra"))
    m.tube([(0, 4.4, 5.6), (0, 5.2, 4.8), (0, 5.3, 3.2)], [0.24, 0.16, 0.12], hide(m), 5)
    for i in range(9):
        y = 3.2 - 0.8 * i
        m.leaf((0.5 * (-1) ** i, y, 6.9 + 0.12 * i), (1.0 * (-1) ** i, y + 0.6, 8.0 + 0.14 * i), (1, 0, 0), 0.42, rows=("meadow", "reed"))


def thigh(m):  # 2.1 long, down
    m.tube([(0, 0, 0.55), (0, 0, 0), (0, 0.05, -1.1), (0, 0, -2.2)], [0.3, 0.62, 0.46, 0.27], hide(m), 6)


def shin(m):  # 2.0 long, down
    m.tube([(0, 0, 0.15), (0, 0, -0.9), (0, -0.05, -1.65)], [0.29, 0.2, 0.18], hide(m), 6)
    m.box((0, -0.1, -1.78), (0.5, 0.62, 0.4), "wood", 0.35, chamfer=0.2)


# ---- the giant --------------------------------------------------------------------------------------------------------------------

def giant(m):  # a hill that stands up: about 110 wide, 84 high
    g = random.Random(8)
    for c, r, row, s in (((0, 10, 14), 36, "bark", 2), ((-30, 6, 20), 22, "wood", 5), ((30, 6, 20), 22, "wood", 8), ((0, -2, 40), 21, "bark", 3), ((-44, -4, 7), 15, "bark", 4), ((44, -4, 7), 15, "bark", 9)):
        m.chunk(c, r, row, s, 0.42)
    for i in range(40):  # loose rock and slabs on him, so that his size can be read
        a, z = g.uniform(3.4, 6.0), g.uniform(4, 44)
        r = 34 - 0.35 * z
        m.chunk((r * math.cos(a) * 1.15, 6 + r * math.sin(a) * 0.95, z), g.uniform(2.0, 5.4), "wood" if i % 3 == 0 else "bark", i, 0.4)
    # the head
    m.chunk((0, -10, 57), 17, "bark", 11, 0.5)
    m.chunk((0, -17, 53), 11.5, "bark", 3, 0.46)
    m.box((0, -18, 62.5), (23, 17, 5), "wood", 0.5, chamfer=0.25)
    m.box((0, -23, 56), (5, 11, 9), "bark", 0.55, chamfer=0.25)
    m.box((0, -16, 47.5), (17, 20, 7), "wood", 0.44, chamfer=0.25)
    for s in (-1, 1):
        m.box((s * 9.5, -16, 54), (6, 16, 8), "bark", 0.48, chamfer=0.25)
        P = [(s * 9, -10, 66), (s * 21, -9, 70), (s * 30, -12, 79), (s * 27, -18, 90)]
        m.tube(P, [5.4, 4.4, 2.9, 0], lambda t, k: m.g("bone", 0.2 + 0.62 * t), 8)
        for k in range(4):
            t = 0.15 + 0.22 * k
            c = V(P[0]).lerp(V(P[1]), t)
            m.at(MOVE(*c) @ ROT(s * 72, "Y"))
            m.hoop(5.5 - 0.7 * k, 1.2, 1.1, "wood", 9)
            m.at(Matrix())
        # an arm that props him up, fingers in the ground
        m.tube([(s * 34, -2, 28), (s * 50, -14, 22), (s * 47, -28, 7)], [12, 10.5, 9], hide(m, "bark", 0.36, 0.5), 8)
        m.chunk((s * 47, -30, 6), 11, "wood", 6, 0.5)
        for k in range(4):
            m.box((s * (39 + 5.4 * k), -40, 3), (4.7, 11, 7), "bark" if k % 2 else "wood", 0.5, chamfer=0.24)
        for k in range(3):  # cedars on his shoulders
            m.at(MOVE(s * (24 + 8 * k), 4 - 5 * k, 37 - 5.5 * k) @ ROT(s * (6 + 5 * k), "Y"))
            cedar(m, 17 - 2 * k, 6.5, 3)
        m.at(Matrix())
    for i in range(34):  # his mane and his back are grass
        a = 0.35 + 2.45 * i / 33
        x, z = 15.5 * math.cos(a), 58 + 13.5 * math.sin(a)
        m.leaf((x, -8 + 6 * (i % 3), z), (x * 1.55, -4 + 7 * (i % 3), z + 9 * math.sin(a) - 1), (math.sin(a), 0, -math.cos(a)), 3.4, rows=("meadow", "reed"))


def giant_eyes(m):  # Neon
    for s in (-1, 1):
        m.slab([(s * 3.6, -25.6, 57.6), (s * 9.2, -24.4, 59.2), (s * 8.8, -24.4, 56.6), (s * 4.4, -25.4, 55.6)], 1.4, "lime", None, 0.7)


PROPS = {
    "ClyPlain": plain, **{f"ClyShell{n + 1}": shell(n) for n in range(5)}, "ClyCore": core, "ClyClodA": clod(2), "ClyClodB": clod(7, 2.8),
    "ClyTuftA": tuft(1), "ClyTuftB": tuft(4, 9, 2.3), "ClyTuftC": tuft(9, 9, 2.6, 3), "ClyTurf": turf, "ClyBloom": bloom, "ClySprout": sprout,
    "ClyGazelle": gazelle, "ClyOx": ox, "ClyThigh": thigh, "ClyShin": shin, "ClyGiant": giant, "ClyGiantEyes": giant_eyes,
}
