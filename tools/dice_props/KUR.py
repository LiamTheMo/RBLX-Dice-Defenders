"""KUR: the set of the drop film of S11 (Play/DropFilms/S11), in studs at the scale of the bosses (Ereshka is 11.6 tall), foot at the origin, front to -Y.
The land below: a cave with a thousand small lights, still black water, her island and the way to it, seven gates with their locks and keys, owls that
beat their wings (hinge at the origin of a wing), the black wave (tar, and the same wave as ash), and the eighth gate with a morning behind it."""
import random

from .GTE import both
from .kit import MIRROR, MOVE, ROT, Matrix, V, math
from .S11 import key
from .uruk import wing

GW, GH = 5.0, 15.4  # half the opening of a gate, and its height
W = 16.0
LOCK = 7.6  # the middle of the lock
FROST = ("stone", "bark")


def ring_slabs(m, r0, r1, n, g, z=0.0, rows=("steel", "gloom"), lo=0.2, hi=0.36, gap=0.16):
    for i in range(n):
        a, b = 6.283 * i / n + gap / r1, 6.283 * (i + 1) / n - gap / r1
        k = max(int(6.283 * r1 / n / 6), 1)
        arc = [a + (b - a) * j / k for j in range(k + 1)]
        h = z + g.uniform(-0.12, 0.06)
        top = [(r1 * math.cos(t), r1 * math.sin(t), h) for t in arc] + [(r0 * math.cos(t), r0 * math.sin(t), h) for t in reversed(arc)]
        m.slab([(x, y, w - 0.3) for x, y, w in top], 0.6, rows[0] if g.random() < 0.7 else rows[1], u=g.uniform(lo, hi), k=0.12)


def isle(m):  # round, paved in rings, three steps down into the water
    g = random.Random(3)
    m.lathe([(0, 0.1, "ash"), (3.4, 0.1, "ash"), (3.4, -0.2, "gloom"), (0, -0.2, "gloom")], 14, u=0.34)
    for i, (a, b, n) in enumerate(((3.7, 8.4, 9), (8.7, 14.0, 14), (14.3, 20.4, 18), (20.7, 27.0, 22), (27.3, 33.4, 26))):
        ring_slabs(m, a, b, n, g, rows=("gloom", "steel") if i % 2 else ("steel", "gloom"), lo=0.16, hi=0.34)
    prof = [(33.6, 0.3, "ash"), (35.0, 0.3, "ash"), (35.2, -0.9, "gloom"), (37.4, -0.95, "steel"), (37.6, -2.0, "gloom"), (40.0, -2.05, "steel"), (40.2, -6.0, "tar")]
    for (r0, z0, _), (r1, z1, row) in zip(prof, prof[1:]):
        for i in range(30):
            a, b = 6.283 * i / 30, 6.283 * (i + 1) / 30
            c, d = (math.cos(a), math.sin(a)), (math.cos(b), math.sin(b))
            m.lit([(r0 * c[0], r0 * c[1], z0), (r1 * c[0], r1 * c[1], z1), (r1 * d[0], r1 * d[1], z1), (r0 * d[0], r0 * d[1], z0)], row, (c[0], c[1], 1 if abs(z1 - z0) < 0.3 else 0), 0.3 + 0.04 * (i % 3), 0.25)
    m.lathe([(0, -0.35, "tar"), (33.8, -0.35, "tar"), (33.8, -1.6, "tar"), (0, -1.6, "tar")], 34, u=0.3)  # the bed under the slabs


SPOTS = [(s * 6.9, y) for y in (-14.6, 0, 14.6) for s in (-1, 1)]


def way(m):  # 14 wide, 44 long, along y
    g = random.Random(9)
    m.box((0, 0, -3.2), (13, 44, 5.6), "tar", 0.4)
    for j in range(8):
        y = -22 + 5.5 * j + 2.75
        cuts = [-7, g.uniform(-3.4, -1.2), g.uniform(1.2, 3.6), 7]
        for a, b in zip(cuts, cuts[1:]):
            m.box(((a + b) / 2, y, -0.3 + g.uniform(-0.08, 0.05)), (b - a - 0.22, 5.28, 0.7), "steel" if g.random() < 0.6 else "gloom", g.uniform(0.2, 0.34), chamfer=0.08)
    for x, y in SPOTS:  # bowls on short posts
        m.at(MOVE(x, y, 0))
        m.box((0, 0, 0.5), (1.9, 1.9, 1.4), "gloom", 0.36, chamfer=0.12)
        m.lathe([(0, 2.5, "tar"), (0.9, 2.55, "tar"), (1.35, 2.7, "ash"), (1.25, 2.2, "ash"), (0.6, 1.4, "steel"), (0.45, 1.1, "steel")], 8, u=0.42)
        m.at(Matrix())


def flames(spots, z=2.3, h=2.5, w=1.05):
    def draw(m):
        for i, (x, y) in enumerate(spots):
            m.flame((x, y, z), h * (0.86 + 0.1 * (i % 3)), w, 0.25 if i % 2 else -0.2, ("cyan", "white"), thick=0.6)
            m.flame((x, y, z), h * 0.7, w * 0.8, -0.2, ("cyan", "white"), normal=(-1, 0, 0), thick=0.6)
    return draw


def field_spots():
    g = random.Random(21)
    out = []
    while len(out) < 26:
        p = (g.uniform(-62, 62), g.uniform(-30, 30))
        if all(math.hypot(p[0] - q[0], p[1] - q[1]) > 9 for q in out):
            out.append(p)
    return out


FIELD = field_spots()


def lamps(m):  # little boats of clay, each with somebody's light in it: they lie on the water
    for i, (x, y) in enumerate(FIELD):
        m.at(MOVE(x, y, 0) @ ROT(47 * i, "Z") @ Matrix.Diagonal((1.35, 0.9, 1, 1)))
        m.lathe([(0, 0.35, "tar"), (0.8, 0.4, "gloom"), (1.25, 0.75, "ash"), (1.1, 0.1, "steel"), (0.5, -0.3, "steel")], 8, u=0.4)
    m.at(Matrix())


def spire(seed, h=120):  # rock that has grown together from above and below
    def draw(m):
        g = random.Random(seed)
        n, zs = 9, [0, 5, 12, 22, 36, 52, 68, 84, 98, 110, h]
        rs = [13, 10.4, 8.6, 6.4, 4.8, 4.0, 4.6, 6.4, 9.4, 14, 20]
        rings = []
        for z, r in zip(zs, rs):
            rings.append([(r * g.uniform(0.82, 1.15) * math.cos(6.283 * i / n), r * g.uniform(0.82, 1.15) * math.sin(6.283 * i / n), z + g.uniform(-1.6, 1.6)) for i in range(n)])
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n
                mid = (a[i][0] + a[j][0], a[i][1] + a[j][1], 0)
                for tri in ((a[i], a[j], b[j]), (a[i], b[j], b[i])):
                    m.lit(list(tri), "gloom" if g.random() < 0.7 else "steel", mid, g.uniform(0.2, 0.36), 0.4)
        for i in range(5):
            a = 6.283 * i / 5 + seed
            m.chunk((12 * math.cos(a), 12 * math.sin(a), 0.6), g.uniform(2.4, 4.4), "gloom", i + seed, 0.28)
    return draw


def teeth(m):  # hangs from z = 0
    g = random.Random(12)
    for i in range(30):
        x, y = -70 + 140 * (i + g.random()) / 30, g.uniform(-14, 14)
        h, r = g.uniform(9, 40) * (1 - 0.35 * abs(x) / 70), g.uniform(2.4, 5.2)
        m.spike((x, y, 1.5), (g.uniform(-0.06, 0.06), g.uniform(-0.06, 0.06), -1), r, h, (0, 0, 0), ("gloom", "tar"), 6)


def cliff_point(i, j, g, nx, nz, w, h):
    ledge = j % 3
    return (-w / 2 + w * i / nx + g.uniform(-3, 3), 6.0 * (j // 3) + (0 if ledge == 0 else 0.6) + g.uniform(-2.4, 2.4) + 16 * (2 * i / nx - 1) ** 2 * -1, h * (j // 3) / (nz / 3) + (0, 1.5, h / (nz / 3) * 0.86)[ledge] + g.uniform(-1.6, 1.6) * (ledge == 2))


def cliff(m, w=300, h=170, nx=22, nz=15):  # the far wall of the cave, in terraces
    g = random.Random(6)
    p = [[cliff_point(i, j, g, nx, nz, w, h) for i in range(nx + 1)] for j in range(nz + 1)]
    for j in range(nz):
        for i in range(nx):
            a, b, c, d = p[j][i], p[j][i + 1], p[j + 1][i + 1], p[j + 1][i]
            for tri in ((a, b, c), (a, c, d)):
                m.lit(list(tri), "gloom" if g.random() < 0.6 else "pitch", (0, -1, 0.3), g.uniform(0.14, 0.26) + 0.05 * (j % 3 == 0), 0.3)


def cliff_glow(m, w=300, h=170, nz=15):
    g = random.Random(8)
    for k in range(5):
        z0 = h * k / (nz / 3) + 3
        for _ in range(34 - 5 * k):
            x = g.uniform(-w / 2 + 6, w / 2 - 6)
            y = 6.0 * k - 6.5 - 16 * (2 * x / w) ** 2
            s = g.uniform(0.8, 1.5)
            m.box((x, y, z0 + g.uniform(0, 9)), (s, 0.4, s * 1.5), "cyan", 0.6)


def frame(m):
    for s in (-1, 1):
        m.slab([(s * W * 0.5, 0, 0), (s * GW, 0, 0), (s * GW, 0, GH), (s * W * 0.44, 0, GH + 0.6)], 3.6, "gloom", "gloom", 0.34)
        m.box((s * (GW + W / 2) / 2, 0, 1.0), (4.0, 5.0, 2.0), "steel", 0.34, chamfer=0.1)
        m.spike((s * W * 0.4, 0, GH + 3.6), (s * 0.2, 0, 1), 1.0, 6.4, (0, 0, 0), ("ash", "gloom"), 5)
    m.slab([(-W * 0.5, 0, GH), (W * 0.5, 0, GH), (W * 0.45, 0, GH + 4.4), (0, 0, GH + 7.0), (-W * 0.45, 0, GH + 4.4)], 4.2, "gloom", "steel", 0.42)

    def front(q):
        for s in (-1, 1):
            for i in range(4):
                q.box((s * (GW + 1.35), -1.95, 3.6 + 3.2 * i), (2.2, 0.5, 1.5), "ash", 0.4 + 0.03 * i, chamfer=0.14)
            q.box((s * (GW + 0.24), -1.9, GH / 2 + 0.6), (0.5, 0.5, GH - 1.4), "steel", 0.5, chamfer=0.1)
            for i in range(5):  # wings over the door
                a = math.radians(8 + 15 * i)
                b = V((s * 1.5, -2.5 - 0.1 * i, GH + 2.6))
                d = V((s * math.cos(a), 0, math.sin(a)))
                L = 5.4 - 0.62 * i
                q.ribbon([b, b + d * L * 0.55, b + d * L], [0.5, 1.0, 0], (0, -1, 0), 0.35, ("ash", "white"), 0.25, 0.75)
        q.box((0, -2.15, GH + 0.5), (W * 0.94, 0.7, 0.9), "ash", 0.42, chamfer=0.12)
        q.at(MOVE(0, -2.4, GH + 2.9) @ ROT(90, "X"))
        q.hoop(1.5, 0.4, 0.5, "ash", 12)
        q.lathe([(0, 0.35, "tar"), (1.3, 0.3, "tar"), (1.3, 0, "tar")], 10, u=0.4)
        q.at(Matrix())
        q.star(8, 1.15, 0.45, 0.3, "cyan", "white", c=(0, GH + 2.9), y=-2.85)
    both(m, front)


def door(s, wood=("tar", "gloom"), band="steel", stud="ash"):
    """One leaf, hinged at the origin; s = 1 reaches to +X."""
    def f(m):
        m.box((s * GW / 2, 0, GH / 2), (GW - 0.06, 0.9, GH - 0.1), wood[0], 0.6)

        def face(q, s):
            for i in range(4):
                q.box((s * (0.7 + 1.2 * i), -0.46, GH / 2), (1.05, 0.2, GH - 0.4), wood[i % 2], 0.5 + 0.05 * (i % 2), chamfer=0.06)
            for z in (1.4, 4.7, 10.7, 13.9):
                q.box((s * GW / 2, -0.62, z), (GW - 0.2, 0.36, 0.95), band, 0.5, chamfer=0.14)
                for i in range(3):
                    q.orb((s * (0.9 + 1.6 * i), -0.85, z), 0.27, stud, 0, u=0.7)
        face(m, s)
        m.place(ROT(180, "Z"), lambda q: face(q, -s))
    return f


def disc(rows, r=2.5):  # the lock: a round plate over the crack between the leaves, keyhole in it; middle at the origin
    def f(m):
        for turn in (0, 180):
            m.at(ROT(turn, "Z") @ MOVE(0, -0.72, 0) @ ROT(90, "X"))
            m.lathe([(0, 0.4, rows[1]), (r * 0.72, 0.42, rows[1]), (r * 0.8, 0.72, rows[0]), (r, 0.6, rows[0]), (r * 1.04, 0, rows[0])], 14, u=0.5)
            for i in range(8):
                a = 6.283 * i / 8
                m.orb((r * 0.9 * math.cos(a), r * 0.9 * math.sin(a), 0.72), 0.2, "white", 0, u=0.5)
        m.at(Matrix())
    return f


def disc_glow(m, r=2.5):  # keyhole and a thin ring (Neon)
    for turn in (0, 180):
        m.at(ROT(turn, "Z") @ MOVE(0, -1.2, 0) @ ROT(90, "X"))
        m.hoop(r * 0.66, 0.12, 0.16, "cyan", 18)
        m.lathe([(0, 0.16, "cyan"), (0.52, 0.12, "cyan"), (0.52, 0, "cyan")], 10, c=(0, 0.35, 0))
        m.slab([(-0.24, 0.2, 0.08), (0.24, 0.2, 0.08), (0.46, -1.1, 0.08), (-0.46, -1.1, 0.08)], 0.16, "cyan", u=0.6, k=0)
    m.at(Matrix())


# ---- the black flood ------------------------------------------------------------------------------------------------------------
WAVE = [(-9, -3), (-1, 5), (4, 14), (6, 25), (4, 35), (-3, 43), (-12, 46.5), (-20, 44), (-25, 37), (-27, 29)]  # profile: y, z


def wave_point(u, v, long=170):  # u 0..1 along it, v 0..1 up and over
    k = v * (len(WAVE) - 1)
    i = min(int(k), len(WAVE) - 2)
    t = k - i
    y, z = WAVE[i][0] + (WAVE[i + 1][0] - WAVE[i][0]) * t, WAVE[i][1] + (WAVE[i + 1][1] - WAVE[i][1]) * t
    x = (u - 0.5) * long
    big = 0.86 + 0.13 * math.sin(9.3 * u + 0.6) + 0.07 * math.sin(23 * u + 2)
    claw = 0.5 + 0.5 * math.sin(6.283 * u * 15 + 2 * math.sin(11 * u))  # the crest reaches down in fingers
    over = max(v - 0.62, 0) / 0.38
    y = y * (0.9 + 0.2 * math.sin(7 * u)) - over * 5 * claw
    z = z * big if z > 0 else z
    z -= over ** 2 * (13 * claw - 5)
    return V((x + 1.5 * math.sin(5 * v + 40 * u), y + 1.1 * math.sin(31 * u + 9 * v), z + 0.7 * math.sin(47 * u + 5 * v)))


def wave_out(u, v):  # away from it on the hollow side, which is its front
    p = wave_point(u, v)
    a = wave_point(u + 0.01, v) - p if u < 0.98 else p - wave_point(u - 0.01, v)
    b = wave_point(u, v + 0.03) - p if v < 0.96 else p - wave_point(u, v - 0.03)
    return a.cross(b).normalized()


def wave(row, dark, lo=0.5):  # a shell, 1.6 thick: both sides are seen
    def draw(m):
        n, q = 60, 14
        g = random.Random(2)
        front = [[wave_point(i / n, j / q) for i in range(n + 1)] for j in range(q + 1)]
        rear = [[front[j][i] - wave_out(i / n, j / q) * 1.6 * (1 - 0.9 * j / q) for i in range(n + 1)] for j in range(q + 1)]
        for p, way in ((front, 1), (rear, -1)):
            for j in range(q):
                for i in range(n):
                    a, b, c, d = p[j][i], p[j][i + 1], p[j + 1][i + 1], p[j + 1][i]
                    out = wave_out((i + 0.5) / n, (j + 0.5) / q) * way
                    for tri in ((a, b, c), (a, c, d)):
                        m.lit(list(tri), row if g.random() < 0.7 else dark, out, lo + 0.3 * (j / q) * g.random(), 0.5)
        rim = [(0, i) for i in range(n + 1)] + [(j, n) for j in range(1, q + 1)] + [(q, i) for i in range(n - 1, -1, -1)] + [(j, 0) for j in range(q - 1, 0, -1)]
        for k, (j, i) in enumerate(rim):
            y, x = rim[(k + 1) % len(rim)]
            m.lit([front[j][i], front[y][x], rear[y][x], rear[j][i]], row, front[j][i] - rear[j][i], 0.7, 0)
    return draw


def veins(m):  # what burns in it (Neon): lines that wander up its front
    g = random.Random(5)
    for i in range(34):
        u, v, end = (i + 0.5 + g.uniform(-0.4, 0.4)) / 34, g.choice((0.0, 0.0, 0.2, 0.42)), g.uniform(0.6, 0.97)
        path = []
        while v < end:
            c = min(max(u, 0.01), 0.98)
            path.append(wave_point(c, v) + wave_out(c, v) * 0.4)
            u, v = u + g.uniform(-0.013, 0.013), v + g.uniform(0.035, 0.07)
        if len(path) > 3:
            wide = g.uniform(0.3, 0.62)
            m.ribbon(path, [wide * math.sin(3.1 * (k + 0.4) / len(path)) for k in range(len(path) - 1)] + [0], wave_out(min(max(u, 0.01), 0.98), 0.5), 0.2, ("red", "red"), 0.6, 0.6)


# ---- owls, keys, small things ---------------------------------------------------------------------------------------------------
def owl_body(m):  # glides towards -Y
    m.orb((0, 0.2, 0), 0.9, "stone", 1, (0.9, 1.25, 0.9), 0.5)
    m.orb((0, -0.95, 0.5), 0.74, "stone", 1, (1.1, 0.8, 0.95), 0.62)
    for s in (-1, 1):
        m.at(MOVE(s * 0.3, -1.5, 0.58) @ ROT(90, "X"))
        m.lathe([(0, 0.12, "sun"), (0.19, 0.1, "gold"), (0.33, 0, "steel"), (0, -0.05, "steel")], 8, u=0.75)
        m.at(Matrix())
        m.spike((s * 0.4, -0.85, 1.0), (s * 0.35, 0, 1), 0.16, 0.6, (0, 0, 0), FROST, 4)
    m.spike((0, -1.52, 0.42), (0, -0.7, -0.7), 0.13, 0.4, (0, 0, 0), ("brass", "gold"), 4)
    for i in range(5):
        a = 0.28 * (i - 2)
        m.ribbon([(0, 0.9, -0.1), (1.1 * math.sin(a), 0.9 + 1.0 * math.cos(a), -0.2), (1.9 * math.sin(a), 0.9 + 1.8 * math.cos(a), -0.15)], [0.25, 0.42, 0], (0, 0, 1), 0.3, FROST, 0.3, 1.0)


def owl_wing(m):  # the one to +X, nearly flat; it turns round the Y axis at its root
    m.at(ROT(-70, "X"))
    wing(m, 4.1, FROST, 7, "ash", 0.3)
    m.at(Matrix())


def pinion(m):  # one of the two that open behind her: root at the origin, 15 long, to +X and up
    wing(m, 15, ("gloom", "gloom"), 11, "gloom", 0.32)


def petal(m, k=1.0):  # flat, 1.6 long, curled like a small boat; middle at the origin
    rows = 5
    p = []
    for j in range(rows + 1):
        t = j / rows
        w = 0.62 * math.sin(math.pi * min(t * 0.92 + 0.05, 1)) ** 0.7
        y, z = -0.8 + 1.6 * t, 0.3 * (2 * t - 1) ** 2
        p.append([V((-w, y, z + 0.16)) * k, V((0, y, z)) * k, V((w, y, z + 0.16)) * k])
    for a, b in zip(p, p[1:]):
        for i in range(2):
            for up in (1, -1):
                m.lit([v + V((0, 0, 0.02 * up)) for v in (a[i], a[i + 1], b[i + 1], b[i])], "pink", (0, 0, up), 0.5 + 0.06 * (i + p.index(a)), 0.2)


def padlock(m):  # open: the shackle has swung out; stands on z = 0, 4.6 tall
    m.box((0, 0, 1.5), (3.4, 1.5, 3.0), "steel", 0.5, chamfer=0.12)
    m.box((0, 0, 2.9), (3.6, 1.7, 0.5), "ash", 0.55, chamfer=0.12)
    m.box((0, 0, 0.2), (3.6, 1.7, 0.4), "ash", 0.45, chamfer=0.12)
    m.at(MOVE(0, -0.85, 1.6) @ ROT(90, "X"))
    m.hoop(0.8, 0.2, 0.2, "white", 12)
    m.lathe([(0, 0.1, "tar"), (0.6, 0.06, "tar"), (0.6, 0, "tar")], 10)
    m.at(Matrix())
    m.tube([(-1.1, 0, 3.0), (-1.1, 0, 4.2), (-0.7, -0.2, 5.0), (0.1, -0.5, 5.3), (0.8, -0.9, 5.0), (1.0, -1.1, 4.3)], [0.3] * 6, lambda t, q: m.g("ash", 0.4 + 0.3 * t), 6)


# ---- the eighth gate --------------------------------------------------------------------------------------------------------------
def eighth(m):  # bright where the others are dark; it has grown, nobody built it
    g = random.Random(4)
    for s in (-1, 1):
        m.slab([(s * W * 0.48, 0, 0), (s * GW, 0, 0), (s * GW, 0, GH), (s * W * 0.43, 0, GH + 0.6)], 3.2, "white", "bone", 0.62)
        m.box((s * (GW + W / 2) / 2, 0, 0.8), (4.0, 4.6, 1.6), "bone", 0.6, chamfer=0.12)
    m.slab([(-W * 0.48, 0, GH), (W * 0.48, 0, GH), (W * 0.42, 0, GH + 3.8), (0, 0, GH + 6.2), (-W * 0.42, 0, GH + 3.8)], 3.6, "white", "bone", 0.68)

    def front(q):
        for s in (-1, 1):
            q.box((s * (GW + 0.3), -1.75, GH / 2), (0.6, 0.5, GH), "gold", 0.55, chamfer=0.12)
            path = [(s * 7.4, -1.9, 0), (s * 6.4, -2.1, 3.4), (s * 7.0, -2.0, 7), (s * 6.0, -2.1, 10.6), (s * 6.6, -2.2, GH), (s * 4.6, -2.3, GH + 2.6), (s * 1.6, -2.3, GH + 3.8)]
            q.tube(path, [0.36, 0.32, 0.3, 0.27, 0.24, 0.18, 0.1], lambda t, k: q.g("moss", 0.4 + 0.1 * (k % 3)), 5)
            for i, (x, y, z) in enumerate(path[1:]):
                for k in range(3):
                    a = 6.283 * g.random()
                    d = V((math.cos(a), -0.3, math.sin(a)))
                    b = V((x, y - 0.1, z)) + d * 0.2
                    q.ribbon([b, b + d * 0.9, b + d * 1.7], [0.2, 0.62, 0], (0, -1, 0), 0.25, ("green", "lime"), 0.3, 0.7)
                q.at(MOVE(x + g.uniform(-0.7, 0.7), y - 0.45, z + g.uniform(-0.9, 0.9)) @ ROT(90, "X"))
                q.flower(6, 1.05 + 0.4 * g.random(), 0.62, ("white", "pink") if i % 2 else ("pink", "pink"), "sun", (g.uniform(-0.2, 0.2), g.uniform(-0.1, 0.3), 1))
                q.at(Matrix())
        q.box((0, -1.95, GH + 0.45), (W * 0.9, 0.6, 0.8), "gold", 0.5, chamfer=0.12)
    both(m, front)


def hills(m):  # what is seen through it, 1 stud deep: two ranges one behind the other (Neon, one colour)
    for y, h, seed in ((0.2, 3.4, 1), (0.0, 2.3, 7)):
        g = random.Random(seed)
        top = [(x, y, h * (0.55 + 0.45 * math.sin(1.1 * x + seed)) + g.uniform(-0.25, 0.25) + 5) for x in [-6 + 1.2 * i for i in range(11)]]
        for a, b in zip(top, top[1:]):
            m.lit([a, b, (b[0], y, 3), (a[0], y, 3)], "pink", (0, -1, 0), 0.5, 0)


PROPS = {
    "KurIsle": isle, "KurWay": way, "KurWayFlames": flames(SPOTS), "KurLamps": lamps, "KurLampsFlames": flames(FIELD, 0.4, 2.3, 1.0),
    "KurSpireA": spire(2), "KurSpireB": spire(5), "KurTeeth": teeth, "KurCliff": cliff, "KurCliffGlow": cliff_glow,
    "KurGate": frame, "KurDoorL": door(1), "KurDoorR": door(-1), "KurLock": disc(("ash", "gloom")), "KurLockGlow": disc_glow, "KurKey": key,
    "KurWave": wave("tar", "pitch"), "KurWaveAsh": wave("gloom", "gloom", 0.26), "KurWaveVeins": veins,
    "KurOwl": owl_body, "KurWingL": owl_wing, "KurWingR": lambda m: m.place(MIRROR, owl_wing), "KurPetal": petal, "KurPinionL": pinion, "KurPinionR": lambda m: m.place(MIRROR, pinion), "KurPadlock": padlock,
    "KurEighth": eighth, "KurEighthL": door(1, ("white", "bone"), "gold", "sun"), "KurEighthR": door(-1, ("white", "bone"), "gold", "sun"),
    "KurHills": hills,
}
