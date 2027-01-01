"""Boss W4B3 Seam Shifter, in match studs (boss 12 tall, die 4): lilac clay, maroon stitches, cyan soul fire, smiling ghosts, the stacked idol, the cocoon."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
SOUL = ("cyan", "cyan")


def bar(m, a, b, w=0.5, d=0.5, row="wine", u=0.55):
    """Square bar between two points."""
    a, b = V(a), V(b)
    m.tube([a, b], [w * 0.7, w * 0.7], lambda t, k: m.g(row, u + 0.12 * k), 4)


def zigzag(m, path, w=0.5, row="wine", u=0.52):
    """Thick zigzag seam through the points."""
    path = [V(p) for p in path]
    m.tube(path, [w * 0.62] * len(path), lambda t, k: m.g(row, u + 0.12 * k), 4)


def hand(m):  # great clay hand with a cuff, fingers up, palm to -Y (origin = wrist, 11 tall)
    m.at(Matrix.Scale(2.5, 4))
    m.hand("slate", 14, 7, "slate", 0.5, 42)
    m.at(Matrix.Scale(2.5, 4) @ MOVE(0, 0, -0.15))
    m.lathe([(0, 0.12, "slate"), (1.12, 0.12, "slate"), (1.28, -0.2, "slate"), (1.14, -0.62, "slate"), (0, -0.62, "slate")], 8, u=0.42)
    m.at(Matrix())


def stitch(m):  # seam sewn round a die (die centre at the origin, 4.8 wide)
    n = 6
    for q in range(4):
        m.at(ROT(90 * q, "Z"))
        zigzag(m, [(-2.3 + 4.6 * i / n, -2.3, 0.62 * (1 if i % 2 else -1)) for i in range(n + 1)], 0.6)
    m.at(Matrix())


def face(m, r, y, z, mood=0, k=1.0):
    """Two eyes and a laughing mouth on a ball of radius r whose front is at y."""
    for s in (-1, 1):
        if mood == 0:
            m.plate([(s * 0.34 * r + a * 0.13 * r * k, z + 0.16 * r + b * 0.24 * r * k) for a, b in ((-1, 0), (-0.6, 0.9), (0.6, 0.9), (1, 0), (0.6, -0.9), (-0.6, -0.9))], 0.3 * r, "dark", 0.1, None, 0.25, 0.1, y)
        else:
            zz = z + 0.16 * r
            m.tube([(s * 0.34 * r - 0.2 * r, y, zz - 0.04 * r), (s * 0.34 * r, y - 0.05 * r, zz + 0.14 * r), (s * 0.34 * r + 0.2 * r, y, zz - 0.04 * r)], [0.055 * r] * 3, lambda t, j: m.g("dark", 0.2), 4)
    m.plate([(-0.24 * r, z - 0.14 * r), (0.24 * r, z - 0.14 * r), (0.16 * r, z - 0.42 * r), (0, z - 0.5 * r), (-0.16 * r, z - 0.42 * r)], 0.3 * r, "dark", 0.1, None, 0.25, 0.1, y)
    m.plate([(-0.12 * r, z - 0.33 * r), (0.12 * r, z - 0.33 * r), (0, z - 0.47 * r)], 0.34 * r, "coral", 0.1, None, 0.5, 0.1, y)


def ghost(m):  # soul of clay, 4.6 long, flying to -Y (centre of the head at the origin)
    m.orb((0, 0, 0), 1.7, "clay", 1, (1, 1, 1.02), 0.52)
    m.tube([(0, 0.7, -0.4), (0, 2.0, -0.9), (0.2, 3.1, -0.7), (0, 4.0, 0.1)], [1.35, 1.0, 0.5, 0], lambda t, k: m.g("clay", 0.5 - 0.2 * t + 0.08 * (k % 3)), 6)
    for s in (-1, 1):
        m.tube([(1.3 * s, 0, -0.5), (2.3 * s, 0.5, -0.4), (2.7 * s, 1.1, 0.4)], [0.55, 0.42, 0], lambda t, k: m.g("clay", 0.46 + 0.08 * (k % 3)), 5)
    face(m, 1.7, -1.42, 0.15)


def wave(m):  # clay thrown up along a road, running to -Y (floor at the origin, 8 wide)
    for i, (x, y, h, lean) in enumerate(((0, -2.6, 5.2, -0.9), (-1.9, -1.0, 4.4, -0.7), (1.9, -1.2, 4.6, -0.8), (-3.2, 1.0, 3.2, -0.6), (3.1, 0.9, 3.4, -0.5), (0, 0.8, 4.0, -0.5), (-1.4, 2.6, 2.6, -0.4), (1.5, 2.8, 2.8, -0.4))):
        m.spike((x, y + 1.0, -0.4), (0.12 * x, lean, 0.9), 1.25, h, (0, 0, 0), ("clay", "clay", "slate"), 5, 0.3)
    for i, p in enumerate(((-3.8, 2.6, 0.2), (3.7, 2.9, 0.2), (-2.6, -3.2, 0.2), (2.7, -3.4, 0.2))):
        m.chunk(p, 0.7, "clay", i)


def idol(m):  # three laughing heads sewn on each other (floor at the origin, 9.6 tall)
    for i, (z, r, mood) in enumerate(((1.6, 2.15, 1), (4.7, 1.85, 0), (7.6, 1.75, 1))):
        m.orb((0, 0, z), r, "clay", 1, (1.02, 0.95, 0.96), 0.5)
        face(m, r, -0.95 * r + 0.18, z, mood, 0.9)
    for z, r in ((0.35, 2.35), (3.25, 1.75), (6.25, 1.6)):
        n = 14
        zigzag(m, [P(360 * i / n, r, z + (0.36 if i % 2 else -0.36)) for i in range(n + 1)], 0.42)
    zigzag(m, [(0.5, -1.1, 9.0), (1.2, -1.15, 8.6), (0.85, -1.45, 8.0), (1.55, -1.0, 7.5), (1.2, -1.25, 6.9)], 0.36)
    for s in (-1, 1):
        m.tube([(1.3 * s, 0, 8.2), (2.6 * s, 0, 8.4), (3.2 * s, 0, 9.3), (2.9 * s, 0, 10.2)], [0.62, 0.6, 0.38, 0], lambda t, k: m.g("clay", 0.4 + 0.1 * (k % 3) + 0.1 * t), 6)


def cocoon(m):  # stitched egg with the light breaking out (floor at the origin, 10 tall, 8 wide)
    rows = [(0, 10.0), (1.7, 9.5), (3.0, 8.1), (3.9, 5.8), (4.0, 3.7), (3.3, 1.6), (2.2, 0), (0, 0)]
    m.lathe([(r, z, "clay") for r, z in rows], 9, turn=0.35, u=0.46)
    for path in ([(-1.0, 8.9), (0.2, 7.9), (-0.7, 6.9), (0.5, 5.7), (-0.3, 4.6)], [(-0.3, 4.6), (1.0, 3.7), (0.4, 2.7), (1.2, 1.6)], [(0.5, 5.7), (1.7, 5.4), (2.3, 6.0)]):
        pts = []
        for x, z in path:
            r = next(a[0] + (b[0] - a[0]) * (a[1] - z) / (a[1] - b[1]) for a, b in zip(rows, rows[1:]) if a[1] >= z >= b[1] and a[1] != b[1])
            pts.append((x, -math.sqrt(max(0.1, r * r - x * x)) * 0.99, z))
        m.ribbon(pts, [0.35] + [1.0] * (len(pts) - 2) + [0.1], (0, -1, 0.1), 0.55, SOUL, 0.72, 0.9)
    seam = []
    for i in range(9):
        a, z = -160 + 17 * i, 2.6 + 0.78 * i
        r = next(p[0] + (q[0] - p[0]) * (p[1] - z) / (p[1] - q[1]) for p, q in zip(rows, rows[1:]) if p[1] >= z >= q[1] and p[1] != q[1])
        seam.append(P(a, r + 0.05, z + (0.5 if i % 2 else -0.5)))
    zigzag(m, seam, 0.6)
    for i in range(8):
        a = 22.5 + 45 * i
        front = max(0, -math.sin(math.radians(a)))
        m.spike(P(a, 3.4, -0.4), P(a, 0.75, 1), 1.15, (5.4 if i % 2 else 3.8) * (1 - 0.55 * front), (0, 0, 0), ("clay", "clay", "slate"), 5, 0.3)


def lips(m):  # the seam in the air he opens: two lips of clay, stitches across, light inside (floor at the origin, 16 wide, 15 tall)
    zs = [-0.4, 1.6, 4.0, 7.0, 10.0, 12.6, 14.6]
    xi = [0.9, 2.3, 3.3, 3.8, 3.3, 2.2, 0.3]
    xo = [4.6, 6.2, 7.6, 8.0, 7.2, 5.2, 0.9]
    m.plate([(x * 0.96, z) for x, z in zip(xi, zs)] + [(-x * 0.96, z) for x, z in list(zip(xi, zs))[::-1]], 0.5, "cyan", 0.4, None, 0.62, 0.15, 0.7)
    for s in (-1, 1):
        for i in range(len(zs) - 1):
            a = [V((s * xi[i + j], 0, zs[i + j])) for j in (0, 1)]
            b = [V((s * xo[i + j], 0, zs[i + j] + 0.3 * math.sin(i * 2 + j * 2))) for j in (0, 1)]
            r = [(p + q) / 2 + V((0, -1.5 - 0.3 * (i % 2), 0)) for p, q in zip(a, b)]
            back = V((0, 1.2, 0))
            m.lit([a[0], a[1], r[1], r[0]], "clay", (-s, -1, 0), 0.42)
            m.lit([r[0], r[1], b[1], b[0]], "clay", (s, -1, 0), 0.46)
            m.lit([b[0], b[1], b[1] * 0.96 + back, b[0] * 0.96 + back], "clay", (s, 0, 0), 0.36)
            m.lit([a[0], a[1], a[1] + back, a[0] + back], "slate", (-s, 0, 0), 0.3)
            m.lit([a[0] + back, a[1] + back, b[1] * 0.96 + back, b[0] * 0.96 + back], "clay", (0, 1, 0), 0.3)
        zigzag(m, [(s * (x + 0.1), -0.35, z) for x, z in zip(xi, zs)], 0.55)
        for z, x in ((2.2, 2.7), (4.8, 3.5), (7.6, 3.8), (10.4, 3.1), (12.6, 2.2)):
            m.at(MOVE(s * (x + 0.5), -1.2, z) @ ROT(s * (z - 7.4) * 5, "Y"))
            m.box((0, 0, 0), (2.9, 0.8, 0.95), "wine", 0.66, chamfer=0.2)
        m.at(Matrix())
        for i, (x, z, h) in enumerate(((5.6, 0, 3.4), (7.2, 0, 2.6), (3.6, 0, 2.0))):
            m.spike((s * x, -0.8, -0.3), (s * 0.4, -0.2, 1), 1.0, h, (0, 0, 0), ("clay", "slate"), 5, 0.3)


def wings(m):  # two great hands of clay for wings (origin between his shoulder blades, 25 wide)
    for s in (1, -1):
        B = MIRROR if s < 0 else Matrix()
        m.at(B)
        X = lambda *p: V(p)
        m.tube([X(0.6, 0, -0.5), X(3.6, 0.2, 2.2), X(6.6, 0.1, 4.2)], [0.9, 1.5, 1.7], lambda t, k: m.g("clay", 0.36 + 0.1 * (k % 4)), 6)
        for i, path in enumerate(([X(6.0, 0, 4.4), X(8.2, -0.2, 6.4), X(9.8, -0.4, 6.2)], [X(6.6, 0, 4.0), X(10.0, -0.3, 4.9), X(12.6, -0.8, 3.0), X(13.0, -1.0, 0.8)], [X(6.4, 0, 3.4), X(9.4, -0.3, 2.9), X(11.2, -0.8, 0.7), X(11.0, -1.0, -1.7)], [X(5.8, 0, 2.8), X(8.0, -0.3, 1.2), X(9.0, -0.7, -1.2), X(8.4, -0.9, -3.4)], [X(4.6, 0, 2.2), X(6.2, -0.2, 0.0), X(6.6, -0.5, -2.4)])):
            r = (0.7, 0.95, 0.95, 0.9, 0.8)[i]
            m.tube(path, [r] + [r * 1.06] * (len(path) - 2) + [r * 0.62], lambda t, k: m.g("clay", 0.38 + 0.1 * (k % 4) + 0.08 * t), 6)
        for a, b in ((X(3.0, -0.2, 0.8), X(4.6, -0.4, -4.4)), (X(5.2, -0.3, 1.2), X(7.4, -0.6, -4.2)), (X(7.4, -0.3, 1.6), X(9.8, -0.8, -3.0))):
            m.spike(a, (b - a).normalized(), 0.75, (b - a).length, (0, 0, 0), SOUL, 4, 0.55)
        zigzag(m, [X(2.0, -1.35, 0.8), X(3.0, -1.65, 2.8), X(4.3, -1.75, 2.0), X(5.0, -1.85, 4.2), X(6.4, -1.9, 3.4), X(7.0, -1.8, 5.2)], 0.5)
    m.at(Matrix())


def grip(m):  # four clay fingers shut over a sewn-up die (floor at the origin, 6 tall; low at the viewer's side)
    for i in range(4):
        m.at(ROT(90 * i + 45, "Z"))
        k = 0.8 if i in (0, 3) else 1.0
        for row, path in (("clay", [(0, -3.3, -0.3), (0, -3.6, 2.6 * k), (0, -2.8, 4.7 * k), (0, -1.2, 5.6 * k)]),):
            m.tube([V(p) for p in path], [1.1, 1.0, 0.85, 0.5], lambda t, j: m.g(row, 0.34 + 0.11 * (j % 4) + 0.1 * t), 6)
        bar(m, (-1.0, -4.1, 1.7 * k), (1.0, -4.1, 2.4 * k), 0.42)
    m.at(Matrix())


def crescent(m):  # tusk of clay lying on the floor round him, radius 7
    m.arc(6.6, -70, 62, 2.3, ("clay", "slate"), 0.9, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.3), peak=0.5, lo=0.45, hi=0.6)
    zigzag(m, [P(-40 + 12 * i, 6.6 + 0.55 * (1 if i % 2 else -1), 1.15) for i in range(6)], 0.36)


def seam(m):  # loose stitch: a bar with two cross bars (centre at the origin, 4 long)
    m.box((0, 0, 0), (3.4, 0.6, 0.6), "wine", 0.66, chamfer=0.15)
    for x, t in ((-1.6, 14), (1.6, -14)):
        m.at(MOVE(x, 0, 0) @ ROT(t, "Y"))
        m.box((0, 0, 0), (0.62, 0.66, 2.3), "wine", 0.66, chamfer=0.15)
    m.at(Matrix())


def flame(m):  # tongue of soul fire (floor at the origin, 4 tall)
    m.flame((0, 0, 0), 4.0, 1.7, 0.28, SOUL, lo=0.42, hi=0.85)
    m.flame((0.5, -0.1, 0), 2.3, 1.0, -0.3, SOUL, lo=0.5, hi=0.9)


def cube(m):
    m.box((0, 0, 0), (1.5, 1.5, 1.5), "clay", 0.5, chamfer=0.1)


def shard(m):
    m.gem((0, 0, 0), 0.62, 1.15, "clay", 5)


def spark(m):  # loose soul light
    m.gem((0, 0, 0), 0.36, 1.0, "cyan", 4, u=0.7)


PROPS = {"SeaHand": hand, "SeaStitch": stitch, "SeaGhost": ghost, "SeaWave": wave, "SeaIdol": idol, "SeaCocoon": cocoon, "SeaLips": lips, "SeaWings": wings, "SeaGrip": grip, "SeaCrescent": crescent,
         "SeaSeam": seam, "SeaFlame": flame, "SeaCube": cube, "SeaShard": shard, "SeaSpark": spark}
