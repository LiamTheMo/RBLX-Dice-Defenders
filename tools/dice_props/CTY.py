"""CTY: what fills the street and the domain of the drop film of S06 (Play/DropFilms/S06), in studs at the scale of the bosses (a man is 11 tall),
foot at the origin, front to -Y. Names ending in Glow are lights of the piece before them (Neon), same origin."""
import random

from .kit import MOVE, ROT, V, math

SPAN = 90  # studs between two power poles


def wheel(m, x, y, r=2.3, w=2):
    m.tube([(x - w / 2, y, r), (x + w / 2, y, r)], [r, r], lambda t, k: m.g("coal", 0.3 + 0.1 * (k % 2)), 9)
    m.tube([(x - w / 2 - 0.15, y, r), (x + w / 2 + 0.15, y, r)], [r * 0.52, r * 0.52], lambda t, k: m.g("iron", 0.5 + 0.12 * (k % 2)), 6)


def car(m):  # a dead sedan, 26 long: smashed windows, the hood up
    for s in (-1, 1):
        for y in (-8.2, 8.2):
            wheel(m, s * 5.2, y)
    m.slab([(0, -13, 2.2), (0, -13.2, 4.4), (0, -12.2, 5.5), (0, -5, 6), (0, 12, 6.1), (0, 13, 5.2), (0, 13, 2.2)], 11.2, "steel", "steel", 0.34)
    m.slab([(0, -5.4, 5.9), (0, -2, 9.1), (0, 6, 9.1), (0, 9.8, 6)], 9.6, "navy", "navy", 0.42)
    m.box((0, 2, 9.35), (9.4, 8.6, 0.6), "steel", 0.42, chamfer=0.3)
    for s in (-1, 1):
        for a, b in (((-5.4, 6), (-2, 9.2)), ((2, 6), (2, 9.2)), ((9.8, 6), (6, 9.2))):
            m.tube([(s * 4.8, a[0], a[1]), (s * 4.7, b[0], b[1])], [0.32, 0.32], lambda t, k: m.g("steel", 0.36), 4)
        m.box((s * 5.66, 2, 4.4), (0.2, 7.6, 2.4), "steel", 0.44)
        m.box((s * 5.7, 5, 5.1), (0.3, 1.2, 0.3), "iron", 0.7)
        m.box((s * 3.9, -13.2, 4.2), (2.4, 0.5, 1.1), "paper", 0.55)
        m.box((s * 3.9, 13.05, 4.6), (2.6, 0.4, 1.1), "red", 0.45)
        m.slab([(s * 4.86, -3.4, 6.6), (s * 4.86, -1.8, 8.6), (s * 4.86, 0.4, 8.5), (s * 4.86, -0.6, 7.2), (s * 4.86, 1.2, 6.5)], 0.12, "blue", None, 0.3)
    m.at(MOVE(0, -5.2, 6) @ ROT(-34, "X"))
    m.box((0, -3.6, 0.2), (10, 7.4, 0.5), "steel", 0.46, chamfer=0.3)
    m.at(MOVE(0, 0, 0))
    m.box((0, -8.8, 5.6), (7.4, 5, 0.9), "coal", 0.4)
    m.box((0, -13.4, 2.6), (11.6, 1.1, 1.5), "iron", 0.5, chamfer=0.3)
    m.box((0, 13.3, 2.6), (11.6, 1, 1.5), "iron", 0.46, chamfer=0.3)


def van(m):  # a delivery van on its side of the road, 28 long
    for s in (-1, 1):
        for y in (-8.6, 9):
            wheel(m, s * 5.4, y, 2.4)
    m.slab([(0, -14, 2.4), (0, -14, 7.4), (0, -11.6, 12.6), (0, 14, 13), (0, 14, 2.4)], 12, "white", "white", 0.24)
    m.slab([(0, -14.15, 7.6), (0, -11.75, 12.2), (0, -11.6, 12.2), (0, -14, 7.6)], 10.4, "navy", "navy", 0.5)
    for s in (-1, 1):
        m.slab([(s * 6.06, -11.4, 7.6), (s * 6.06, -10.2, 11.8), (s * 6.06, -5.4, 11.8), (s * 6.06, -5.4, 7.6)], 0.15, "navy", None, 0.46)
        m.box((s * 6.06, 4.6, 7.8), (0.16, 16, 5.4), "crimson", 0.36)
        m.box((s * 6.1, 0, 4), (0.2, 27, 0.5), "iron", 0.6)
        m.box((s * 4.2, -14.2, 4.8), (2.2, 0.4, 1.6), "paper", 0.5)
        m.box((s * 4.8, 14.1, 5), (1, 0.4, 3), "red", 0.42)
    m.box((0, -14.4, 3), (12.4, 1, 1.8), "iron", 0.48, chamfer=0.3)
    m.box((0, 2, 13.5), (9, 14, 0.7), "iron", 0.4, chamfer=0.2)


def pole(m):  # concrete power pole, 62 tall; its cables hang at the points of cables()
    m.tube([(0, 0, 0), (0, 0, 30), (0, 0, 62)], [1.5, 1.25, 0.9], lambda t, k: m.g("stone", 0.32 + 0.09 * (k % 3)), 8)
    for z, w in ((56, 15), (50, 12)):
        m.box((0, 0, z), (w, 1.1, 1.1), "bark", 0.5, chamfer=0.2)
        for x in (-w / 2 + 0.8, 0 if w > 13 else 2.6, w / 2 - 0.8):
            m.tube([(x, 0, z + 0.5), (x, 0, z + 1.4), (x, 0, z + 2.2)], [0.35, 0.62, 0.3], lambda t, k: m.g("white", 0.3 + 0.2 * (k % 2)), 6)
        for s in (-1, 1):
            m.tube([(s * w * 0.32, 0, z - 0.4), (0, 0, z - 4.4)], [0.22, 0.22], lambda t, k: m.g("iron", 0.5), 4)
    for s, z in ((-1, 41), (1, 38)):  # transformer cans
        m.tube([(s * 3.6, 0, z), (s * 3.6, 0, z + 7)], [2, 2], lambda t, k: m.g("steel", 0.26 + 0.12 * (k % 3)), 8)
        m.tube([(s * 3.6, 0, z + 7), (s * 3.6, 0, z + 8)], [2.2, 1.2], lambda t, k: m.g("steel", 0.44), 8)
        m.box((s * 1.7, 0, z + 3.5), (2.4, 0.8, 0.8), "iron", 0.5)
    m.box((0, -1.6, 14), (5, 0.5, 8), "iron", 0.44, chamfer=0.2)  # a notice board, and the steel band round the foot
    m.box((0, -1.9, 14), (4.2, 0.3, 7), "paper", 0.34)
    m.box((0, -2.1, 15.6), (3.2, 0.2, 1.6), "crimson", 0.4)
    for i in range(3):
        m.box((0, -2.1, 13.6 - 1.1 * i), (3.2, 0.2, 0.4), "coal", 0.4)
    for i in range(6):  # yellow and black band
        m.tube([(0, 0, 2 + i), (0, 0, 3 + i)], [1.56, 1.55], lambda t, k, i=i: m.g("yellow" if (i + k) % 2 else "coal", 0.42), 8)
    for i in range(9):
        m.tube([(1.1 if i % 2 else -1.1, 0, 20 + 3 * i), (2.5 if i % 2 else -2.5, 0, 20 + 3 * i)], [0.16, 0.16], lambda t, k: m.g("iron", 0.6), 4)


def wire(m, a, b, sag, r=0.17, n=9, row="coal"):
    a, b = V(a), V(b)
    m.tube([a.lerp(b, i / n) - V((0, 0, sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)], [r] * (n + 1), lambda t, k: m.g(row, 0.34), 3)


def cables(m):  # from a pole at the origin to the next one at +Y
    for x, z, sag in ((-6.7, 58, 5), (0, 58, 6.4), (6.7, 58, 5.6), (-5.2, 52, 7), (2.6, 52, 8), (5.2, 52, 6.6)):
        wire(m, (x, 0, z), (x, SPAN, z), sag)
    wire(m, (0.6, 0, 36), (-0.6, SPAN, 35), 6, 0.42)
    for y, x in ((17, 0.5), (34, 0.2), (58, -0.2), (75, -0.5)):  # paper lanterns on the lowest one
        t = y / SPAN
        z = 36 - t - 24 * t * (1 - t)
        m.tube([(x, y, z), (x, y, z - 0.9)], [0.12, 0.12], lambda t, k: m.g("coal", 0.4), 3)
        m.tube([(x, y, z - 0.9), (x, y, z - 1.5), (x, y, z - 3.1), (x, y, z - 4.7), (x, y, z - 5.3)], [0.7, 1.5, 1.8, 1.5, 0.7], lambda t, k: m.g("rust", 0.5 + 0.12 * (k % 2)), 8)


def cut_cables(m):  # torn off the pole and hanging down, two on the road
    for i, (x, z, y) in enumerate(((-6, 58, 26), (0.4, 58, 34), (5.4, 52, 22), (2.6, 52, 40))):
        p = [V((x, 0, z)), V((x * 0.9, y * 0.16, z * 0.7)), V((x * 0.7 + 1, y * 0.34, z * 0.36)), V((x * 0.4 + 2, y * 0.6, 3)), V((x + 3, y * 0.85, 0.4)), V((x + 1, y, 0.4))]
        m.tube(p, [0.2] * 6, lambda t, k: m.g("coal", 0.36), 3)


def vend(m):  # a drinks machine, 11 tall
    m.box((0, 0, 5.8), (6.4, 4.6, 11), "crimson", 0.38, chamfer=0.1)
    m.box((0, 0, 0.3), (6, 4.2, 0.8), "coal", 0.4)
    m.box((0, -2.4, 7.4), (5.4, 0.3, 5.8), "coal", 0.3)
    rows = ("blue", "yellow", "green", "white", "red", "orange", "teal")
    for r in range(3):
        for i in range(6):
            x = -2.2 + 0.88 * i
            m.tube([(x, -2.75, 5.1 + 1.9 * r), (x, -2.75, 6.1 + 1.9 * r), (x, -2.75, 6.5 + 1.9 * r)], [0.3, 0.3, 0.15], lambda t, k, c=rows[(i * 3 + r) % 7]: m.g(c, 0.6), 5)
    m.box((0, -2.5, 2.4), (4.6, 0.4, 1.7), "coal", 0.25)
    m.box((2.4, -2.5, 3.8), (0.8, 0.4, 0.9), "steel", 0.6)


def vend_glow(m):
    for r in range(4):
        m.box((0, -2.62, 4.6 + 1.9 * r), (5.2, 0.14, 0.24), "white", 0.6)


STROKES = (  # four made-up signs of three to six strokes: (x, z, width, height) in a square of 4
    ((0, 1.5, 3.4, 0.5), (0, 0, 0.5, 3.4), (-1.1, -0.6, 0.5, 1.6), (1.2, -0.3, 0.5, 2.2)),
    ((-1.3, 0, 0.5, 3.4), (1.3, 0, 0.5, 3.4), (0, 1.5, 3, 0.5), (0, 0.1, 2, 0.5), (0, -1.5, 3, 0.5)),
    ((0, 1.3, 2.6, 0.5), (0, 0.2, 3.6, 0.5), (-0.9, -1, 0.5, 1.6), (0.9, -1, 0.5, 1.6)),
    ((0, 0.4, 0.5, 2.8), (0, -1.4, 3.4, 0.5), (-1.3, 0.6, 0.5, 1.6), (1.3, 0.6, 0.5, 1.6), (0, 1.6, 1.4, 0.4)),
)


def sign(m):  # hangs off a wall at +Y: 31 tall, its foot at the origin
    m.box((0, 0, 15.5), (7, 2.2, 31), "coal", 0.42, chamfer=0.12)
    for s in (-1, 1):
        m.box((s * 3.4, 0, 15.5), (0.5, 2.7, 31.4), "iron", 0.5)
    for z in (0.3, 30.8):
        m.box((0, 0, z), (7.4, 2.7, 0.7), "iron", 0.55)
    for z in (5, 26):
        m.box((0, 3, z), (1, 4.4, 1), "iron", 0.4)


def sign_glow(m):
    for i, s in enumerate(STROKES):
        for x, z, w, h in s:
            for f in (-1, 1):
                m.box((x * 1.25 * -f, f * 1.2, 26.4 - 7.2 * i + z * 1.25), (w * 1.25, 0.3, h * 1.25), "white", 0.6)
    for x in (-3, 3):
        for f in (-1, 1):
            m.box((x, f * 1.25, 15.5), (0.22, 0.24, 29), "white", 0.6)


def cone(m):
    m.box((0, 0, 0.25), (3, 3, 0.5), "coal", 0.4, chamfer=0.2)
    for z0, z1, r0, r1, row in ((0.5, 1.8, 1.1, 0.82, "orange"), (1.8, 2.6, 0.82, 0.65, "white"), (2.6, 3.6, 0.65, 0.42, "orange"), (3.6, 4.5, 0.42, 0.22, "orange")):
        m.tube([(0, 0, z0), (0, 0, z1)], [r0, r1], lambda t, k: m.g(row, 0.4 + 0.14 * (k % 2)), 8)


def skyline(seed, wide, tall):
    """Far houses in a row, `wide` studs, lit windows and roof clutter; only their fronts are ever seen."""
    def houses():
        r = random.Random(seed)
        x = -wide / 2
        while x < wide / 2:
            w = r.uniform(20, 46)
            h = tall * r.uniform(0.32, 0.72) if r.random() < 0.72 else tall * r.uniform(0.78, 1)
            yield r, x + w / 2, r.uniform(-14, 14), w, r.uniform(20, 34), h
            x += w * r.uniform(0.86, 1.1)

    def windows(r, x, y, w, d, h):
        nx, nz = max(3, int(w / 7)), max(4, int(h / 11))
        lit = []
        for j in range(nz):
            row = r.random() < 0.3
            for i in range(nx):
                if r.random() < (0.55 if row else 0.13):
                    lit.append((x - w / 2 + w * (i + 0.5) / nx, y - d / 2 - 0.25, 7 + (h - 12) * (j + 0.5) / nz, w / nx * 0.6, (h - 12) / nz * 0.5))
        return lit

    def draw(m):
        for r, x, y, w, d, h in houses():
            row = r.choice(("navy", "basalt", "slate"))
            u = {"navy": 0.44, "basalt": 0.34, "slate": 0.16}[row]
            m.box((x, y, h / 2), (w, d, h), row, u, 0.3)
            for z in range(12, int(h) - 4, 22):
                m.box((x, y, z), (w + 1.2, d + 1.2, 1), row, u + 0.08, 0.3)
            m.box((x, y, h + 0.8), (w + 1.6, d + 1.6, 1.8), row, u + 0.1, 0.3)
            if r.random() < 0.6:
                m.box((x + r.uniform(-w, w) * 0.25, y, h + 4), (w * 0.34, d * 0.4, 6), row, u - 0.04, 0.3)
            if r.random() < 0.45:
                q = x + r.uniform(-w, w) * 0.3
                m.tube([(q, y, h), (q, y, h + r.uniform(14, 30))], [0.7, 0.2], lambda t, k: m.g("iron", 0.4), 4)
            if h > tall * 0.75:  # a crown on the towers
                m.box((x, y, h + 6), (w * 0.62, d * 0.62, 10), row, u, 0.3)
                m.box((x, y, h + 11.5), (w * 0.7, d * 0.7, 1.4), row, u + 0.12, 0.3)
            windows(r, x, y, w, d, h)

    def glow(m):
        for r, x, y, w, d, h in houses():
            r.choice(("navy", "basalt", "slate"))
            if r.random() < 0.6:
                r.uniform(-w, w)
            if r.random() < 0.45:
                r.uniform(-w, w), r.uniform(14, 30)
            for wx, wy, wz, ww, wh in windows(r, x, y, w, d, h):
                m.lit([(wx - ww / 2, wy, wz - wh / 2), (wx + ww / 2, wy, wz - wh / 2), (wx + ww / 2, wy, wz + wh / 2), (wx - ww / 2, wy, wz + wh / 2)], "fire", (0, -1, 0), 0.4, 0)
    return draw, glow


SKY_A, SKY_A_GLOW = skyline(3, 430, 150)
SKY_B, SKY_B_GLOW = skyline(11, 430, 110)


def shards(m, r, c, s, row):
    """An irregular broken block round c."""
    c, k = V(c), [V((r.uniform(0.6, 1), r.uniform(0.6, 1), r.uniform(0.6, 1))) for _ in range(8)]
    p = [c + V(((1 if i & 1 else -1) * s[0] / 2 * k[i].x, (1 if i & 2 else -1) * s[1] / 2 * k[i].y, (1 if i & 4 else -1) * s[2] / 2 * k[i].z)) for i in range(8)]
    for f in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)):
        m.lit([p[i] for i in f], row, sum((p[i] for i in f), V()) / 4 - c, 0.36)


def litter(m):  # 44 x 44 studs of what a broken street leaves on the road: stones, bricks, glass, cans, papers
    r = random.Random(5)
    for i in range(46):
        a, d = r.uniform(0, math.tau), 22 * math.sqrt(r.random())
        x, y, s = d * math.cos(a), d * math.sin(a), r.uniform(0.35, 1) ** 2 * 1.9
        k = i % 6
        if k == 4:
            m.slab([(x - 0.8, y - 0.5, 0.12), (x + 0.7, y - 0.7, 0.3), (x + 0.9, y + 0.5, 0.12), (x - 0.6, y + 0.8, 0.4)], 0.06, "paper", None, 0.4)
        elif k == 5:
            m.tube([(x, y, 0.35), (x + 0.9 * math.cos(a), y + 0.9 * math.sin(a), 0.35)], [0.33, 0.33], lambda t, q: m.g("red" if i % 4 else "steel", 0.4), 6)
        else:
            shards(m, r, (x, y, s * 0.35), (s * 1.6, s * 1.3, s), ("stone", "basalt", "rust", "stone")[k])


def debris(m):  # a cloud of broken storeys, 60 wide round the origin: blown apart by scaling it up
    r = random.Random(9)
    for i in range(34):
        d = V((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() * 30 * r.uniform(0.3, 1)
        s = r.uniform(1.4, 6.5)
        if i % 5 == 0:  # a piece of window front
            m.at(MOVE(*d) @ ROT(r.uniform(0, 360), "X") @ ROT(r.uniform(0, 360), "Z"))
            m.box((0, 0, 0), (s * 1.8, 0.8, s * 1.3), "basalt", 0.4)
            m.box((-s * 0.42, 0, 0), (s * 0.6, 1, s * 0.8), "fire", 0.42)
            m.box((s * 0.42, 0, 0), (s * 0.6, 1, s * 0.8), "coal", 0.4)
            m.at(MOVE(0, 0, 0))
        else:
            shards(m, r, d, (s * r.uniform(0.7, 1.7), s, s * r.uniform(0.5, 1.2)), r.choice(("basalt", "stone", "bark")))


def crater(m):  # slabs of road broken up round the die, inner edge 5.5 from the middle
    r = random.Random(4)
    n = 13
    for i in range(n):
        a0, a1 = math.tau * (i + 0.06) / n, math.tau * (i + 0.94) / n
        r0, r1, up = r.uniform(5.2, 6.4), r.uniform(8.6, 12), r.uniform(0.5, 2)
        q = [V((r0 * math.cos(a0), r0 * math.sin(a0), up)), V((r1 * math.cos(a0), r1 * math.sin(a0), 0.05)), V((r1 * 1.04 * math.cos((a0 + a1) / 2), r1 * 1.04 * math.sin((a0 + a1) / 2), 0)),
             V((r1 * math.cos(a1), r1 * math.sin(a1), 0.05)), V((r0 * math.cos(a1), r0 * math.sin(a1), up * r.uniform(0.6, 1.2)))]
        m.slab(q, 1, "basalt", "stone", 0.42)


def crater_glow(m):  # fire in the cracks: jagged rays on the road from the middle
    r = random.Random(8)
    for i in range(11):
        a = math.tau * (i + r.uniform(-0.2, 0.2)) / 11
        far, p, k = r.uniform(12, 24), V((1.5 * math.cos(a), 1.5 * math.sin(a), 0)), 6
        path = [p]
        for j in range(1, k + 1):
            b, d = a + r.uniform(-0.22, 0.22), 1.5 + (far - 1.5) * j / k
            path.append(V((d * math.cos(b), d * math.sin(b), 0)))
        for j in range(k):
            w0, w1 = 0.5 * (1 - j / k), 0.5 * (1 - (j + 1) / k)
            s = (path[j + 1] - path[j]).cross(V((0, 0, 1))).normalized()
            m.face([path[j] + s * w0, path[j + 1] + s * w1, path[j + 1] - s * w1, path[j] - s * w0] if w1 > 0 else [path[j] + s * w0, path[j + 1], path[j] - s * w0], m.g("fire", 0.55))


def torii(m):  # a gate over the causeway: 40 wide, 46 tall, a rope with paper strips under its beam
    for s in (-1, 1):
        m.tube([(s * 15.5, 0, 0), (s * 14.4, 0, 40)], [2.2, 1.8], lambda t, k: m.g("crimson", 0.24 + 0.1 * (k % 3)), 8)
        m.tube([(s * 15.6, 0, 0), (s * 15.5, 0, 3.4)], [2.8, 2.6], lambda t, k: m.g("coal", 0.4), 8)
    top = [V((x, 0, 42.6 + 3.2 * abs(x / 21) ** 2.2)) for x in (-21, -14, -7, 0, 7, 14, 21)]
    for a, b in zip(top, top[1:]):
        for dz, h, w, row, u in ((0, 2, 3.6, "crimson", 0.3), (1.9, 1.7, 5, "coal", 0.42)):
            m.slab([a + V((0, 0, dz - h / 2)), b + V((0, 0, dz - h / 2)), b + V((0, 0, dz + h / 2)), a + V((0, 0, dz + h / 2))], w, row, None, u)
    m.box((0, 0, 34), (36, 2, 2.4), "crimson", 0.3)
    m.box((0, 0, 38.4), (3.4, 2, 6.4), "coal", 0.45)
    m.box((0, -1.2, 38.4), (2.4, 0.4, 5), "gold", 0.35)
    path = [V((x, -1.5, 32 - 3.4 * (1 - (x / 14) ** 2))) for x in range(-14, 15, 4)]
    m.tube(path, [0.5, 0.75, 0.95, 1.05, 1.05, 0.95, 0.75, 0.5][: len(path)], lambda t, k: m.g("paper", 0.24 + 0.16 * (k % 2)), 6)
    for i in range(1, len(path) - 1):
        zigzag(m, path[i] - V((0, 0.1, 0.8)), 1.1)


def zigzag(m, p, k):  # a folded paper strip
    for j in range(4):
        x = p.x + (0.55 if j % 2 else -0.35) * k
        z = p.z - 1.5 * k * j
        m.slab([(x - 0.7 * k, p.y, z), (x + 0.7 * k, p.y, z - 0.35 * k), (x + 0.7 * k, p.y, z - 1.85 * k), (x - 0.7 * k, p.y, z - 1.5 * k)], 0.12, "white", None, 0.42)


def lantern(m):  # stone lantern, 14 tall
    m.box((0, 0, 0.8), (6, 6, 1.6), "stone", 0.36, chamfer=0.2)
    m.tube([(0, 0, 1.4), (0, 0, 7)], [1.5, 1.2], lambda t, k: m.g("stone", 0.34 + 0.1 * (k % 2)), 6)
    m.box((0, 0, 7.6), (5, 5, 1.2), "stone", 0.42, chamfer=0.25)
    for x in (-1.7, 1.7):
        for y in (-1.7, 1.7):
            m.box((x, y, 9.7), (0.7, 0.7, 3.2), "stone", 0.36)
    for i in range(4):  # the roof
        a = math.pi / 2 * i
        c, s = math.cos(a), math.sin(a)
        p, q = V((3.8 * (c - s), 3.8 * (s + c), 11.6)), V((3.8 * (-c - s), 3.8 * (-s + c), 11.6))
        m.lit([p, q, V((0, 0, 14))], "basalt", (-s, c, 0.6), 0.44)
        m.lit([p, q, V((0, 0, 11.1))], "basalt", (0, 0, -1), 0.3)
    m.orb((0, 0, 14.2), 0.7, "stone", 0, u=0.5)


def lantern_glow(m):
    m.box((0, 0, 9.7), (2.5, 2.5, 2.9), "fire", 0.5)


def skulls(m):  # a heap of skulls, 44 wide and 15 tall
    r = random.Random(12)
    spots = []
    for ring, (n, rad, z) in enumerate(((13, 17, 1.6), (9, 11, 5.4), (6, 6.4, 9), (1, 0, 12.4))):
        for i in range(n):
            a = math.tau * (i + 0.5 * (ring % 2)) / n + r.uniform(-0.1, 0.1)
            spots.append((rad * math.cos(a) * 1.2, rad * math.sin(a) * 0.62, z + r.uniform(-0.4, 0.6), r.uniform(2.9, 3.7)))
    for x, y, z, s in spots:
        front = y < 1
        m.at(MOVE(x, y, z) @ ROT(r.uniform(-34, 34) + x * 1.4, "Z") @ ROT(r.uniform(-24, 16), "X"))
        m.orb((0, 0, 0), s, "bone", 1 if front else 0, (0.86, 1, 0.84), 0.34)
        if front:
            m.box((0, -s * 0.62, -s * 0.72), (s * 1.0, s * 0.7, s * 0.7), "bone", 0.36, chamfer=0.25)
            for q in (-1, 1):
                m.orb((q * s * 0.36, -s * 0.78, -s * 0.06), s * 0.27, "coal", 0, u=0.12, k=0.1)
            m.box((0, -s * 0.99, -s * 0.78), (s * 0.78, s * 0.08, s * 0.1), "coal", 0.12)
        m.at(MOVE(0, 0, 0))


def arrow_fire(m):  # flames that stream back off the fire arrow (JagArrow: tip at -Y)
    for i in range(12):
        a = math.tau * i / 12
        c, s = math.cos(a), math.sin(a)
        k = 0.7 + 0.3 * ((i * 5) % 7) / 6
        m.flame((c * 3.4 * k, -1.5 + 3 * ((i * 3) % 4) / 3, s * 1.7), 15 + 11 * k, 3.6 * k, 0.12 if i % 2 else -0.12, ("sun", "fire") if i % 3 else ("fire", "ember"), (s, 0, -c), (c * 0.24, 1, s * 0.2), 0.45, 0.35)


def arrow_core(m):  # its white heart
    m.tube([(0, -9.6, 0), (0, -3, 0), (0, 3, 0), (0, 15, 0)], [0, 1.5, 1.15, 0], lambda t, k: m.g("white", 0.8), 6)


def bow_fire(m):  # flames on the limbs of JagBow, blown forward and up
    for i in range(1, 20):
        a = 2 * i / 20 - 1
        y = 4.6 * a * a - 1.7 * max(0, abs(a) - 0.78) * 5
        h = 1.7 + 1.7 * ((i * 7) % 5) / 4
        m.flame(((i % 3 - 1) * 0.25, y - 0.1, 7.6 * a), h, 0.95, 0.2 if i % 2 else -0.2, ("sun", "fire") if i % 2 else ("fire", "ember"), (1, 0, 0), (0, -0.75, 0.8), 0.5, 0.3)


def rope(m):  # the holy rope of the domain, 60 wide, thick as a man, paper strips hanging from it
    n = 14
    path = [V((-30 + 60 * i / n, 0, -7 * (1 - (2 * i / n - 1) ** 2))) for i in range(n + 1)]
    for q in (0, math.pi):  # two strands round each other
        m.tube([p + V((0, 0.75 * math.cos(q + i * 1.3), 0.75 * math.sin(q + i * 1.3))) for i, p in enumerate(path)], [0.7 + 0.6 * math.sin(math.pi * i / n) for i in range(n + 1)],
               lambda t, k: m.g("paper", 0.2 + 0.14 * (k % 3)), 6)
    for i in range(2, n - 1, 2):
        zigzag(m, path[i] - V((0, 0.4, 1.6)), 1.9)


PROPS = {"CtyCar": car, "CtyVan": van, "CtyPole": pole, "CtyCables": cables, "CtyCablesCut": cut_cables, "CtyVend": vend, "CtyVendGlow": vend_glow, "CtySign": sign, "CtySignGlow": sign_glow, "CtyCone": cone,
         "CtySkyA": SKY_A, "CtySkyAGlow": SKY_A_GLOW, "CtySkyB": SKY_B, "CtySkyBGlow": SKY_B_GLOW, "CtyLitter": litter, "CtyDebris": debris, "CtyCrater": crater, "CtyCraterGlow": crater_glow,
         "CtyTorii": torii, "CtyLantern": lantern, "CtyLanternGlow": lantern_glow, "CtySkulls": skulls, "CtyArrowFire": arrow_fire, "CtyArrowCore": arrow_core, "CtyBowFire": bow_fire, "CtyRope": rope}
