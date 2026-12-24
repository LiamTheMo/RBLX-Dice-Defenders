"""Boss W1B1 King Ant, in match studs (boss 12 tall, die 4): wings, gusts, egg sac, chrysalis, jaws, red spikes, hive, crown, plates."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

FRONT = ((1, 0, 0), (0, 0, 1))
FLOOR = ((1, 0, 0), (0, 1, 0))
UPDOWN = Matrix.Scale(-1, 4, (0, 0, 1))
P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def wing(side):
    def d(m):  # three broad blades fanned out from the shoulder at the origin
        m.at(side)
        for tip, w in (((6.4, 0.6, 4.6), 2.1), ((8.2, 0.5, 1.7), 2.5), ((6.8, 0.4, -1.4), 2.2), ((4.0, 0.3, -3.6), 1.5)):
            t = V(tip)
            m.ribbon([t * 0.04, t * 0.3, t * 0.68, t * 0.9, t], [0.35, w * 0.8, w, w * 0.5, 0], (0, -1, 0), 0.35, ("lilac", "mauve"), 0.25, 0.9)
        m.orb((0.2, 0, 0.2), 0.7, "chitin", 0)
    return d


def gust(m):  # rolling wind crescents, flat on the floor plane, open to +Y
    m.arc(5.2, 200, 345, 2.3, ("lilac", "mauve"), 1.1, 12, FLOOR, (0, 0, 0.9), grow=-0.8, peak=0.4, lo=0.35, hi=0.95)
    m.arc(6.9, 215, 300, 0.8, ("lilac", "mauve"), 0.8, 8, FLOOR, (0, 0, 0.5), peak=0.45, lo=0.4, hi=0.9)
    m.arc(3.1, 230, 330, 0.7, ("white", "lilac"), 0.7, 7, FLOOR, (0, 0, 1.4), peak=0.5, lo=0.4, hi=0.8)


def spiral(m):  # solid wind blades winding up round a lifted enemy (foot at the origin)
    for i in range(5):
        z, a = 0.5 + 1.35 * i, 95 * i
        X, Y = V((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)), V((-math.sin(math.radians(a)), math.cos(math.radians(a)), 0.3))
        m.arc(3.3 - 0.1 * i, 0, 165, 0.95, ("lilac", "mauve"), 0.9, 10, (X, Y), (0, 0, z), peak=0.55, lo=0.3, hi=0.95)


def leg(m, a, r0=1.7, reach=3.6, knee=2.6, row="chitin"):
    m.at(ROT(a, "Z"))
    m.tube([(r0, 0, 1.0), (reach * 0.72, 0, knee), (reach, 0, knee * 0.55), (reach * 1.02, 0, 0)], [0.34, 0.42, 0.28, 0.0], lambda t, k: m.g(row, 0.3 + 0.18 * (k % 3)), n=5)
    m.at(Matrix())


def sac(m):  # ribbed green egg on chitin legs, cracked open rim on top
    prof = [(0, 5.1, "lime")]
    for i in range(1, 11):
        z = 5.1 - 0.42 * i
        r = 2.25 * math.sqrt(max(0, 1 - ((z - 2.5) / 2.75) ** 2))
        prof.append((r * (1.0 if i % 2 else 0.88), z, "lime"))
    m.lathe(prof, 12, u=0.52, k=0.5)
    for i in range(8):  # jagged crown line
        a = 45 * i
        m.at(ROT(a, "Z") @ MOVE(1.38, 0, 4.15) @ ROT(-24, "Y"))
        m.slab([(0, -0.55, 0), (0, 0.55, 0), (0, 0.08, 1.05 + 0.25 * (i % 2))], 0.24, "lime", None, 0.62, 0.35)
    m.at(Matrix())
    for i in range(6):
        leg(m, 30 + 60 * i)
        m.at(ROT(30 + 60 * i, "Z"))
        m.slab([(1.75, -0.65, 0.2), (1.75, 0.65, 0.2), (2.42, 0.35, 1.9), (2.36, 0, 2.7), (2.42, -0.35, 1.9)], 0.3, "chitin", "orange", 0.5, 0.45)
    m.at(Matrix())


def shell(m):  # one curved piece of egg shell
    m.slab([(-0.9, 0, -0.6), (0.1, 0.25, -0.9), (0.95, 0, -0.2), (0.6, -0.1, 0.8), (-0.2, 0.2, 0.5), (-0.7, 0, 0.9)], 0.3, "lime", "green", 0.6, 0.45)


def chrysalis(m):  # tall cocoon of overlapping plates with an amber seam in front
    H = 9.0
    rad = lambda z: 2.35 * math.sqrt(max(0.02, 1 - ((z - 3.6) / 5.6) ** 2)) if z > 3.6 else 2.35 * (0.62 + 0.38 * z / 3.6)
    m.lathe([(0, H - 0.3, "sun")] + [(rad(z) * 0.86, z, "sun") for z in (7.6, 6.0, 4.2, 2.4, 0.6, 0.0)] + [(0, 0, "sun")], 10, u=0.6, k=0.2)
    for j in range(6):
        z = 0.0 + 1.32 * j
        n = 6
        for i in range(n):
            a = 360 / n * (i + 0.5 * (j % 2)) + 90
            if j in (1, 3, 5) and i == 3:
                pass
            r0, r1 = rad(z) * 1.02, rad(min(z + 2.5, H)) * 0.95
            w = math.radians(360 / n * 0.62)
            p = lambda s, r, h: V((r * math.cos(math.radians(a) + s * w), r * math.sin(math.radians(a) + s * w), h))
            gap = 0.86 if j < 5 else 0.6
            m.slab([p(-0.7 * gap, r0, z), p(0.7 * gap, r0, z), p(gap * 0.95, (r0 + r1) / 2 + 0.28, z + 1.2), p(0, r1 + 0.32, z + 2.55), p(-gap * 0.95, (r0 + r1) / 2 + 0.28, z + 1.2)], 0.34, "chitin", None, 0.46, 0.5)
    m.gem((0, 0, H - 0.4), 0.6, 1.3, "chitin", 5)
    f = -2.75
    m.bolt([(0.1, f + 0.95, 8.2), (-0.7, f + 0.35, 6.7), (0.75, f, 5.3), (-0.65, f - 0.05, 3.7), (0.5, f + 0.1, 2.3), (0, f + 0.3, 0.7)], 0.5, ("sun", "gold"), lo=0.8, hi=0.95)


def blob(m):
    m.orb((0, 0, 0), 0.62, "lime", 0, sq=(1.15, 0.95, 0.9), u=0.6)


def gem(m):
    m.lathe([(0, 1.1, "red"), (0.55, 0.72, "red"), (0.85, 0.15, "red"), (0, -1.25, "red")], 6, u=0.5, k=0.55)


def jaw(flip):
    def d(m):  # half a maw: shell plates round a cup open to the front, amber rim, fangs along the edge (rim at z 0.4, apex at z 4)
        base = UPDOWN if flip else Matrix()
        n = 8
        a0, sweep = -35, 250
        for i in range(n):
            a, b = a0 + sweep * i / n, a0 + sweep * (i + 1) / n
            mid = (a + b) / 2
            m.at(base)
            lift = 0.5 if i % 2 else 0.0
            for r0, z0, r1, z1, u in ((4.6 + lift * 0.3, 0.5, 4.2, 2.2, 0.42), (4.2, 2.2, 2.3, 3.7, 0.55), (2.3, 3.7, 0.3, 4.3, 0.66)):
                m.slab([P(a, r0, z0), P(b, r0, z0), P(b, r1, z1), P(a, r1, z1)], 0.38, "chitin", None, u, 0.45)
            m.slab([P(a, 4.75 + lift * 0.3, 0.35), P(b, 4.75 + lift * 0.3, 0.35), P(b, 4.7 + lift * 0.3, 0.75), P(a, 4.7 + lift * 0.3, 0.75)], 0.3, "orange", None, 0.6, 0.3)
            m.spike(P(mid, 4.35, 0.6), (V((0, 0, -1)) - P(mid, 0.25)).normalized(), 0.62, 2.1 if i % 2 else 1.5, rows=("chitin", "mauve"), n=5, lo=0.35)
        m.at(Matrix())
    return d


def spikes(m):  # wedge of red crystals torn out of the floor, leaning back (+Y)
    for x, y, h, r, lx, ly in ((0, 0.4, 6.2, 1.15, 0.0, 0.62), (-1.7, 0.2, 4.3, 0.95, -0.35, 0.5), (1.8, 0.5, 4.8, 0.95, 0.38, 0.55), (-2.9, 1.0, 2.6, 0.7, -0.6, 0.4), (3.0, 1.1, 2.9, 0.7, 0.6, 0.45), (-0.8, -1.2, 2.4, 0.6, -0.15, 0.35), (1.0, -1.1, 2.0, 0.55, 0.2, 0.3)):
        m.spike((x, y, -0.3), V((lx, ly, 1)).normalized(), r, h, rows=("crimson", "red", "crimson"), n=5, lo=0.4)


def hive(m):  # ring of broken hexagon cells full of amber light, rocks outside; the boss stands in the middle
    for i, (a, r, h, s) in enumerate(((270, 4.9, 2.7, 1.9), (322, 5.2, 2.1, 1.8), (18, 5.1, 2.9, 1.7), (72, 5.0, 3.6, 1.9), (128, 5.1, 3.2, 1.8), (182, 5.2, 2.4, 1.8), (224, 5.1, 1.9, 1.7))):
        c = P(a, r)
        m.lathe([(0, h - 0.7, "sun"), (s * 0.72, h - 0.7, "chitin"), (s * 0.78, h, "chitin"), (s * 0.95, h, "chitin"), (s, h - 0.18, "chitin"), (s * 1.12, 0, "chitin")], 6, (c.x, c.y, 0), 0.3 * i, 0.5, 0.45)
    for i in range(9):
        c = P(40 * i + 12, 7.2 + 0.5 * math.sin(i * 2.1))
        m.chunk((c.x, c.y, 0.35), 0.75 + 0.35 * abs(math.sin(i * 1.7)), "chitin", i, 0.45)


def crown(m):  # great curved horns behind the boss, amber edges, ruby on top; centre = the boss's chest
    for s in (Matrix(), MIRROR):
        m.at(s)
        for tip, bend, w in (((7.6, 0, 3.4), (0.6, 0, -1.3), 1.7), ((6.2, 0, 5.9), (1.4, 0, -1.2), 1.8), ((3.6, 0, 7.6), (1.7, 0, -0.5), 1.6)):
            T, B = V(tip), V(bend)
            path = [T * t + B * math.sin(math.pi * t) for t in (0.12, 0.35, 0.6, 0.82, 1)]
            m.ribbon(path, [w * 0.7, w, w * 0.92, w * 0.55, 0], (0, -1, 0), 0.55, ("mauve", "chitin"), 0.35, 0.8)
            m.ribbon([p + V((0.32, -0.3, -0.42)) * w * 0.55 for p in path], [0.1, 0.24, 0.24, 0.2, 0], (0, -1, 0), 0.5, ("orange", "gold"), 0.5, 0.9)
    m.at(MOVE(0, -0.1, 7.6))
    m.lathe([(0, 1.5, "red"), (0.72, 0.9, "red"), (1.05, 0.15, "red"), (0, -1.6, "red")], 6, u=0.5, k=0.55)
    m.at(Matrix())


def plate(m):  # broken armour plate with an amber edge
    m.plate([(-1.5, -0.9), (0.9, -1.2), (1.7, 0.1), (0.8, 1.1), (-1.0, 0.9)], 0.6, "chitin", 0.35, "mauve", 0.42)
    m.slab([(-1.55, 0, -0.98), (0.92, 0, -1.3), (1.0, 0, -1.02), (-1.45, 0, -0.7)], 0.66, "orange", None, 0.6, 0.3)


def flare(m):  # amber light breaking out: long shards in the front plane
    for i in range(12):
        a = math.radians(30 * i + 6)
        d = V((math.cos(a), 0, math.sin(a)))
        L = 5.4 if i % 2 else 3.4
        m.ribbon([d * 0.5, d * L * 0.4, d * L], [0.5, 1.0 if i % 2 else 0.8, 0], (0, -1, 0), 0.6, ("sun", "gold"), 0.95, 0.45)
    m.orb((0, 0, 0), 1.0, "sun", 0, u=0.75, k=0.2)


PROPS = {"AntWingR": wing(Matrix()), "AntWingL": wing(MIRROR), "AntGust": gust, "AntSpiral": spiral, "AntSac": sac, "AntShell": shell, "AntChrysalis": chrysalis, "AntBlob": blob,
         "AntGem": gem, "AntJawU": jaw(False), "AntJawL": jaw(True), "AntSpikes": spikes, "AntHive": hive, "AntCrown": crown, "AntPlate": plate, "AntFlare": flare}
