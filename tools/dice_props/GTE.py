"""GTE: the set of the drop films of S09 and S11 (Play/DropFilms), in studs at the scale of the bosses (she is 12.1 tall), foot at the origin, front to -Y.
A stair into the earth and seven gates: a gate is 22 wide with an opening of 11 x 17, one stretch of floor is 18 long and drops 3; it runs to -Y.
...Glow = the lights of the piece before (Neon), same origin."""
import random

from .kit import MIRROR, MOVE, ROT, Matrix, V, math
from .uruk import beast, rosette

W, GW, GH = 22, 5.5, 17  # the passage; half width and height of an opening
LOCK = 8.2  # the star lock of a door


def star8(m, r, row, face=None, c=(0, 0), y=0.0, depth=0.8, u=0.55, keep=0):
    """Eight rays, the four main ones longer; keep = only the half at -x / +x."""
    for i in range(8):
        a = math.radians(45 * i + (22.5 if keep else 0))
        s, k = math.cos(a), math.sin(a)
        if keep and s * keep < 0:
            continue
        L, w = (r, 0.34 * r) if i % 2 == 0 or keep else (0.68 * r, 0.28 * r)
        m.ribbon([(c[0] + 0.1 * r * s, y, c[1] + 0.1 * r * k), (c[0] + 0.34 * r * s, y, c[1] + 0.34 * r * k), (c[0] + L * s, y, c[1] + L * k)], [0.12 * r, w, 0], (0, -1, 0), depth / w, (row, face or row), 0.45, 0.95)


def both(m, draw):
    """The same on the front and on the back."""
    draw(m)
    m.place(ROT(180, "Z"), draw)


def tiles(m, x0, x1, z0, z1, y, g, row="stone", bw=3.0, bh=1.5, u=0.36, share=0.6):
    """Glazed bricks that stand proud of a face at y."""
    for r in range(round((z1 - z0) / bh)):
        n = max(1, round((x1 - x0) / bw))
        off = 0.5 * (r % 2)
        for i in range(n + r % 2):
            a, b = max(x0, x0 + (i - off) * (x1 - x0) / n), min(x1, x0 + (i + 1 - off) * (x1 - x0) / n)
            if b - a > 0.6 and g.random() < share:
                d = g.uniform(0.12, 0.34)
                m.box(((a + b) / 2, y - d / 2 + 0.05, z0 + bh * (r + 0.5)), (b - a - 0.16, d + 0.1, bh - 0.16), row, u + g.uniform(-0.06, 0.14))


def lion(m):
    beast(m, "lion", ("gold", "sun"), run=20)
    for r, x, n in ((1.3, 0.0, 14), (0.8, 0.3, 11)):  # his mane as a relief shows it: locks all round the neck, seen from the side
        for i in range(n):
            a = 6.283 * i / n
            if math.cos(a) < -0.45:  # his face stays free
                continue
            m.spike((-x - 0.5, -1.8 + 0.55 * r * math.cos(a), 3.2 + 0.55 * r * math.sin(a)), (-0.3, math.cos(a), math.sin(a)), 0.3, 0.75 * r, (0, 0, 0), ("rust", "sun"), 4, 0.4)
            m.spike((x + 0.5, -1.8 + 0.55 * r * math.cos(a), 3.2 + 0.55 * r * math.sin(a)), (0.3, math.cos(a), math.sin(a)), 0.3, 0.75 * r, (0, 0, 0), ("rust", "sun"), 4, 0.4)


# ---- the passage ---------------------------------------------------------------------------------------------------------------

def side(kind):
    def f(m):
        g = random.Random(5 + kind)
        L = 18
        m.box((0, 1.6, 15), (L, 3.2, 36), "bark", 0.4)
        m.box((0, -0.3, 0.2), (L, 1.6, 6.4), "stone", 0.3)
        for i in range(4):
            m.box((-L / 2 + L * (i + 0.5) / 4, -0.7, 1.7), (L / 4 - 0.2, 1.6, 3.2), "stone", 0.38 + 0.05 * (i % 2), chamfer=0.08)
        for z in (4.0, 15.6):
            m.box((0, -0.45, z), (L, 1.3, 0.8), "gold", 0.45, chamfer=0.1)
        tiles(m, -L / 2, L / 2, 4.4, 15.2, 0, g)
        if kind == 0:  # a lion walks with her
            m.place(MOVE(0.3, -0.5, 4.5) @ ROT(-90, "Z") @ Matrix.Scale(0.5, 4, V((1, 0, 0))) @ Matrix.Scale(2.0, 4), lion)
        else:  # a tree of life between two rosettes
            m.tube([(0, -0.5, 4.4), (0, -0.7, 12)], [0.7, 0.4], lambda t, k: m.g("gold", 0.4 + 0.1 * (k % 2)), 6)
            for i in range(9):
                a = math.radians(180 * i / 8)
                m.ribbon([(0, -0.6, 11), (2.2 * math.cos(a), -0.9, 11 + 1.6 * math.sin(a)), (4.2 * math.cos(a), -0.6, 11 + 3.4 * math.sin(a) - 0.6)], [0.3, 1.0, 0], (0, -1, 0), 0.4, ("brass", "gold"), 0.3, 0.9)
            for s in (-1, 1):
                m.at(MOVE(s * 6.3, -0.35, 8) @ ROT(90, "X"))
                rosette(m, 2.0, ("brass", "gold"), 8)
                m.at(Matrix())
        m.box((0, -1.5, 19.2), (L, 4.4, 1.6), "stone", 0.42, chamfer=0.1)  # the ledge where the owls sit
        for i in range(6):
            m.box((-L / 2 + 3 * (i + 0.5), -1.3, 17.7), (1.3, 3.4, 1.4), "bark", 0.55, chamfer=0.1)
        tiles(m, -L / 2, L / 2, 21, 30, 0, g, "stone", 4.5, 2.2, 0.5, 0.35)
    return f


def side_glow(m):  # a line of small stars over the frieze
    for i in range(6):
        star8(m, 0.85 if i % 2 else 0.6, "sun", None, (-7.5 + 3 * i, 16.9), -0.15, 0.3)


def floor(m):
    g = random.Random(3)
    m.box((0, -6, -3), (W + 4, 12, 6), "stone", 0.24)
    for i in range(5):
        for j in range(4):
            m.box((-8.8 + 4.4 * i, -1.5 - 3 * j, -0.1), (4.2, 2.8, 0.5), "stone", 0.36 + g.uniform(-0.06, 0.1), chamfer=0.12)
    for k in range(3):
        m.box((0, -13 - 2 * k, -4 - k), (W + 4, 2, 6), "stone", 0.32)
        m.box((0, -13.05 - 2 * k, -1.15 - k), (W + 4, 2.2, 0.5), "stone", 0.32, chamfer=0.15)


def flat(m):  # level floor, 22 x 12, its middle at the origin
    g = random.Random(9)
    m.box((0, 0, -1), (W + 4, 12, 2), "stone", 0.24)
    for i in range(5):
        for j in range(4):
            m.box((-8.8 + 4.4 * i, 4.5 - 3 * j, -0.1), (4.2, 2.8, 0.5), "stone", 0.36 + g.uniform(-0.06, 0.1), chamfer=0.12)


def gate(m):
    m.box((0, 0, 21.5), (W, 4.0, 9), "bark", 0.4)
    for s in (-1, 1):
        m.box((s * (GW + W / 2) / 2, 0, GH / 2), (W / 2 - GW, 4.0, GH), "bark", 0.4)

    def front(q):
        g = random.Random(8)
        for s in (-1, 1):
            c = s * (GW + W / 2) / 2
            q.box((c, -2.2, 1.6), (6.2, 1.8, 3.2), "stone", 0.42, chamfer=0.08)
            q.box((s * (GW + 0.5), -2.2, 10), (1.0, 1.0, 14), "gold", 0.5, chamfer=0.12)
            q.box((s * (W / 2 - 0.5), -2.2, 10), (1.0, 1.0, 14), "gold", 0.42, chamfer=0.12)
            tiles(q, min(s * 6.6, s * 9.9), max(s * 6.6, s * 9.9), 3.4, 16.6, -2.0, g, bw=1.65)
            for z in (6.4, 12.6):
                q.at(MOVE(c, -2.45, z) @ ROT(90, "X"))
                rosette(q, 1.35, ("brass", "gold"), 8)
                q.at(Matrix())
        q.box((0, -2.3, GH + 0.5), (W + 0.6, 1.4, 1.2), "gold", 0.5, chamfer=0.12)
        q.box((0, -2.3, 25.7), (W + 1.4, 1.8, 1.2), "gold", 0.45, chamfer=0.12)
        tiles(q, -10.8, 10.8, 18.2, 25, -2.0, g, bw=2.2)
        q.at(MOVE(0, -2.2, 21.6) @ ROT(90, "X"))  # an empty place for a star
        q.hoop(3.9, 0.8, 0.7, "gold", 20)
        q.lathe([(0, 0.25, "dark"), (3.2, 0.25, "dark"), (3.2, -0.1, "dark"), (0, -0.1, "dark")], 16, u=0.5)
        q.at(Matrix())
    both(m, front)
    m.at(ROT(0, "Z"))
    m.plate([(-11.6, 26.2), (11.6, 26.2), (11.6, 27.6), (0, 32.0), (-11.6, 27.6)], 4.2, "bark", 0.3, u=0.46)  # a pointed roof, gold along its edge
    for s in (-1, 1):
        for y in (-2.2, 2.2):
            m.tube([(s * 11.6, y, 27.6), (0, y, 32.0)], [0.5, 0.5], lambda q, k: m.g("gold", 0.42 + 0.08 * (k % 2)), 5)


def gate_glow(m):
    both(m, lambda q: star8(q, 2.9, "sun", None, (0, 21.6), -2.6, 0.7))
    for y in (-2.5, 2.5):
        for s in (-1, 1):
            m.box((s * (GW + 0.02), y, 9), (0.22, 0.5, 15.6), "sun", 0.6)


def door(s):
    """One leaf, hinged at the origin; s = 1 reaches to +X."""
    def f(m):
        m.box((s * GW / 2, 0, GH / 2), (GW - 0.08, 0.9, GH - 0.1), "wood", 0.42)

        def face(q, s):
            for z in (1.2, 5.0, 11.4, 15.8):
                q.box((s * GW / 2, -0.5, z), (GW - 0.3, 0.4, 1.0), "brass", 0.42, chamfer=0.15)
                for i in range(3):
                    q.orb((s * (0.9 + 1.7 * i), -0.75, z), 0.3, "gold", 0)
            q.box((s * (GW - 0.35), -0.5, GH / 2), (0.5, 0.36, GH - 0.6), "brass", 0.4)
            q.at(MOVE(s * GW, -0.45, LOCK) @ ROT(90, "X"))
            q.hoop(2.9, 0.5, 0.5, "gold", 10, 90 if s > 0 else -90, 270 if s > 0 else 90)
            q.at(Matrix())
        face(m, s)
        m.place(ROT(180, "Z") @ MOVE(0, 0, 0), lambda q: face(q, -s))
    return f


def door_glow(s):
    """Its half of the star lock, and thin rays from it over the leaf."""
    def f(m):
        for y in (-0.72, 0.72):
            star8(m, 2.3, "sun", None, (s * GW, LOCK), y, 0.36, keep=-s)
            for a, L in ((14, 4.2), (38, 5.4), (62, 6.6), (-14, 4.2), (-38, 5.4), (-62, 6.6)):
                c, k = -s * math.cos(math.radians(a)), math.sin(math.radians(a))
                m.ribbon([(s * GW + 3.1 * c, y * 0.85, LOCK + 3.1 * k), (s * GW + L * c, y * 0.85, LOCK + L * k)], [0.24, 0.1], (0, -1, 0), 0.4, ("sun", "sun"), 0.6, 0.9)
    return f


def stair(m, n=16, h=1.5, d=2.2):  # rises to +Y
    g = random.Random(4)
    for i in range(n):
        y, z = d * (i + 0.5), h * (i + 1)
        m.box((0, y, z - 2.5), (W, d, 5), "stone", 0.3)
        m.box((0, y - 0.15, z - 0.2), (W, d + 0.3, 0.5), "stone", 0.5, chamfer=0.15)
        for s in (-1, 1):
            m.box((s * 12.4, y, z + 8), (2.8, d, 26), "bark", 0.38 + 0.03 * (i % 2))
            m.box((s * 11.1, y, z + 0.9), (0.9, d, 2.4), "stone", 0.42)
            m.box((s * 11.0, y, z + 4.4), (0.5, d, 0.9), "gold", 0.45)
            m.box((s * 11.0, y, z + 13.6), (0.5, d, 0.9), "gold", 0.4)
            if i % 4 == 1:
                m.at(MOVE(s * 10.95, y, z + 9) @ ROT(-90 * s, "Z") @ ROT(90, "X"))
                rosette(m, 2.3, ("brass", "gold"), 8)
                m.at(Matrix())
            tiles_n = g.random()
            m.box((s * 11.0, y, z + 6.4 + 5 * tiles_n), (0.4, d - 0.2, 1.4), "stone", 0.4, chamfer=0.1)
        m.box((0, y, z + 23), (W + 6, d, 6), "bark", 0.24)


def mouth(m):
    """The way in, seen from the plain: opening 14 x 20."""
    for s in (-1, 1):
        m.box((s * 11.5, 2, 11), (9, 9, 22), "bark", 0.42)
        m.box((s * 11.5, -2.4, 1.8), (10, 2.4, 3.6), "stone", 0.44, chamfer=0.08)
        m.box((s * 7.6, -2.9, 11.5), (1.2, 1.4, 17), "gold", 0.52, chamfer=0.12)
        m.box((s * 15.4, -2.9, 11.5), (1.2, 1.4, 17), "gold", 0.45, chamfer=0.12)
        for z in (7, 12.4, 17.8):
            m.at(MOVE(s * 11.5, -2.9, z) @ ROT(90, "X"))
            rosette(m, 2.3, ("brass", "gold"), 8)
            m.at(Matrix())
    m.box((0, 2, 27), (34, 9, 12), "bark", 0.42)
    m.box((0, -3.0, 21), (33, 1.8, 1.6), "gold", 0.5, chamfer=0.12)
    m.box((0, -3.0, 33.4), (36, 2.4, 1.8), "gold", 0.46, chamfer=0.12)
    m.at(MOVE(0, -2.8, 27.2) @ ROT(90, "X"))
    m.hoop(5.4, 1.0, 0.8, "gold", 24)
    m.at(Matrix())
    star8(m, 4.6, "gold", "sun", (0, 27.2), -3.2, 1.2)
    for s in (-1, 1):
        for k in range(2):
            star8(m, 1.7, "bone", "gold", (s * (9 + 4.4 * k), 27.2), -2.8, 0.7)
    for i in range(7):
        x = -15 + 5 * i
        m.box((x, 0, 36), (3.2, 4.4, 3.4), "bark", 0.5, chamfer=0.1)
        m.box((x, 0, 38.6), (1.7, 3.4, 2.2), "gold", 0.5, chamfer=0.15)
    for k in range(3):
        m.box((0, -5.5 - 2.4 * k, -0.4 - 0.7 * k), (24 + 6 * k, 5, 1.6), "stone", 0.5 - 0.04 * k, chamfer=0.08)


def hill(m):  # rock and grass round the way in; leaves 36 x 40 in the middle free
    g = random.Random(21)
    for s in (-1, 1):
        for x, y, z, r, row in ((26, 4, 6, 15, "slate"), (34, 14, 22, 20, "slate"), (22, 12, 34, 14, "stone"), (52, 12, 8, 24, "slate"), (60, 26, 26, 24, "stone"), (82, 20, 2, 24, "slate"), (96, 34, 14, 22, "stone"), (30, 26, 46, 20, "stone")):
            m.chunk((s * x, y, z), r * g.uniform(0.92, 1.1), row, x + s, 0.34)
        for x, y, z, r in ((32, 14, 39, 11), (60, 24, 46, 14), (84, 20, 22, 12), (44, 6, 27, 9), (100, 34, 32, 12)):
            m.at(MOVE(s * x, y, z) @ Matrix.Scale(0.45, 4, V((0, 0, 1))))
            m.chunk((0, 0, 0), r, "cedar", x, 0.4)
            m.at(Matrix())
    m.chunk((0, 24, 50), 22, "stone", 3, 0.36)
    m.at(MOVE(0, 20, 66) @ Matrix.Scale(0.4, 4, V((0, 0, 1))))
    m.chunk((0, 0, 0), 17, "cedar", 8, 0.4)
    m.at(Matrix())


def column(m, h=70):
    m.lathe([(4.6, h, "gold"), (5.4, h - 2, "bark"), (4.0, h - 7, "gold"), (3.8, h - 8, "stone"), (4.0, 34, "gold"), (4.0, 32.6, "stone"), (4.2, 5, "gold"), (5.0, 4, "stone"), (6.0, 0, "stone"), (0, 0, "stone")], 10, u=0.45)
    for i in range(5):
        m.box((0, 0, 9 + 11 * i), (8.6, 2.2, 1.2), "bark", 0.45, chamfer=0.1)
        m.box((0, 0, 9 + 11 * i), (2.2, 8.6, 1.2), "bark", 0.45, chamfer=0.1)


# ---- who watches ---------------------------------------------------------------------------------------------------------------

def owl(m):  # sits, 5 tall
    m.orb((0, 0.2, 2.0), 1.5, "bark", 1, (0.95, 0.85, 1.3), 0.45)
    m.orb((0, -0.1, 4.0), 1.15, "bark", 1, (1.15, 0.95, 0.9), 0.62)
    for s in (-1, 1):
        m.spike((s * 0.75, 0, 4.7), (s * 0.4, 0, 1), 0.28, 1.0, (0, 0, 0), ("bark", "stone"), 4)
        m.ribbon([(s * 1.0, 0.1, 3.1), (s * 1.6, 0.0, 1.8), (s * 0.9, 0.3, 0.0)], [0.5, 1.2, 0], (s, -0.3, 0), 0.4, ("bark", "stone"), 0.2, 0.8)
        m.at(MOVE(s * 0.5, -1.05, 4.05) @ ROT(90, "X"))
        m.hoop(0.6, 0.2, 0.16, "ash", 10)
        m.at(Matrix())
    m.spike((0, -1.1, 3.8), (0, -0.6, -0.8), 0.18, 0.5, (0, 0, 0), ("gold", "brass"), 4)
    for i in range(3):
        for s in (-1, 1):
            m.ribbon([(s * 0.4, -1.05 - 0.05 * i, 2.9 - 0.7 * i), (s * 0.4, -1.15, 2.4 - 0.7 * i)], [0.5, 0], (0, -1, 0), 0.4, ("bark", "bark"), 0.62, 0.85)


def owl_eyes(m):
    for s in (-1, 1):
        m.at(MOVE(s * 0.5, -1.22, 4.05) @ ROT(90, "X"))
        m.lathe([(0, 0.14, "cyan"), (0.36, 0.06, "cyan"), (0.36, -0.06, "cyan"), (0, -0.06, "cyan")], 10, u=0.7)
        m.at(Matrix())


# ---- what she is ---------------------------------------------------------------------------------------------------------------

def big_star(short):  # Neon; middle at the origin, 60 studs from the middle to a tip
    def f(m):
        for i in range(8):
            a = math.radians(90 * (i // 2) + (45 if short else 0))
            if i % 2:
                a += math.radians(22.5)
            L = (34, 20)[i % 2] if short else (60, 26)[i % 2]
            w = (6, 3)[i % 2] if short else (8, 3.4)[i % 2]
            c, s = math.cos(a), math.sin(a)
            m.ribbon([(3 * c, 0, 3 * s), (9 * c, 0, 9 * s), (L * c, 0, L * s)], [2, w, 0], (0, -1, 0), 0.2, ("yellow", "yellow"), 0.5, 1.0)
    return f


def silk(seed, rows):  # a long ribbon of cloth that flies in a curve round the origin
    def f(m):
        n = 16
        P = []
        for i in range(n):
            t = i / (n - 1)
            a = seed * 3.1 + 3.6 * t
            r = 12 + 10 * t
            P.append((r * math.cos(a), r * math.sin(a), -9 + 22 * t + 2.2 * math.sin(5 * t + seed)))
        ws = [3.4 * math.sin(math.pi * min(1, 0.12 + 0.88 * i / (n - 1))) + 0.5 for i in range(n)]
        ws[-1] = 0
        m.ribbon(P, ws, None or (0, 0, 1), 0.12, rows, 0.3, 1.0, side=(0.25, 0.1, 1))
    return f


def stole(s, rows):  # a long scarf in the wind, from the origin to the viewer's right (s = 1) or left, 28 long, its end forked
    def f(m):
        n = 11
        T = [i / (n - 1) for i in range(n)]
        P = [V((s * 27 * q, -1.6 * math.sin(4.2 * q), (0.8 + 2.4 * q) * math.sin(7.0 * q + (0 if s > 0 else 1.1)) - 2.0 * q)) for q in T]
        W = [0.9 + 3.4 * min(1.0, 1.7 * q) for q in T]
        m.ribbon(P, W, (0, -1, 0.15), 0.14, rows, 0.2, 0.52)
        d = (P[-1] - P[-2]).normalized()
        up = V((0, 0, 1)) - d * d.z
        for q in (-1, 1):
            b = P[-1] + up * 1.05 * q - d * 0.2
            m.ribbon([b, b + d * 1.6 + up * 0.3 * q, b + d * 4.2 + up * 0.9 * q], [2.1, 1.7, 0], (0, -1, 0.15), 0.14, rows, 0.4, 0.52)
    return f


def dawn(m):  # the morning star, solid and cut like a jewel: eight points, 92 across, its middle at the origin
    m.star(8, 46, 19, 12, "paper", "gold", u=0.66)


def gaze(m):  # Neon: two huge eyes that look down (27 wide), their middle at the origin
    for s in (-1, 1):
        m.slab([(s * x, 0, z) for x, z in ((2.8, -1.4), (5.6, -2.7), (10.0, -1.6), (13.6, 2.8), (8.2, 1.5))], 0.5, "sun", None, 0.6, 0.2)


def brow(m):  # what is seen of the head they belong to
    for s in (-1, 1):
        m.plate([(s * x, z) for x, z in ((1.2, -2.6), (8.6, 2.2), (15.5, 5.8), (17.5, 8.6), (8.0, 5.6), (0.4, 0.4))], 1.4, "bark", 0.4, u=0.4)
    m.plate([(-2.4, 0.6), (2.4, 0.6), (0, -8.6)], 1.8, "bark", 0.5, u=0.5)


def cloud(seed, w=90):
    def f(m):
        g = random.Random(seed)
        for i in range(11):
            t = i / 10
            r = (5 + 10 * math.sin(math.pi * t)) * g.uniform(0.8, 1.15)
            m.orb((-w / 2 + w * t, g.uniform(-5, 5), 0.35 * r), r, "rose" if i % 3 == 0 else "white", 1, (1.35, 0.9, 0.62), 0.9 if i % 3 == 0 else 0.55, 0.12 if i % 3 == 0 else 0.4)
    return f


# ---- the meadow ----------------------------------------------------------------------------------------------------------------

def bloom(m, x, y, h, r, rows, core="sun", a=0):
    m.tube([(x, y, 0), (x + 0.15, y, h * 0.6), (x, y, h)], [0.09, 0.07, 0.06], lambda t, k: m.g("cedar", 0.45), 4)
    m.at(MOVE(x, y, h) @ ROT(a, "Z") @ ROT(18, "X"))
    m.flower(6, r, r * 0.62, rows, core, lift=0.4)
    m.at(Matrix())
    for s in (-1, 1):
        m.ribbon([(x, y, 0.1), (x + s * 0.7, y - 0.3, h * 0.4), (x + s * 1.4, y - 0.4, h * 0.25)], [0.16, 0.42, 0], (0, -0.3, 1), 0.3, ("cedar", "reed"), 0.3, 0.9)


def flowers(seed):
    def f(m):
        g = random.Random(seed)
        for i in range(13):
            a, q = g.uniform(0, 6.28), 6 * math.sqrt(g.random())
            rows = (("white", "bone"), ("rose", "hot"), ("white", "dawn"), ("white", "bone"), ("dawn", "rose"))[i % 5]
            bloom(m, q * math.cos(a), q * math.sin(a), g.uniform(0.9, 2.2), g.uniform(0.8, 1.35), rows, "sun", g.uniform(0, 360))
    return f


def meadow(m):  # tufts, 80 x 80
    g = random.Random(6)
    for i in range(90):
        x, y = g.uniform(-40, 40), g.uniform(-40, 40)
        for j in range(4):
            a = 1.57 * j + i
            h = g.uniform(0.8, 2.2)
            m.ribbon([(x, y, 0), (x + 0.3 * math.cos(a), y + 0.3 * math.sin(a), h * 0.7), (x + 0.9 * math.cos(a), y + 0.9 * math.sin(a), h)], [0.2, 0.24, 0], (math.sin(a), -math.cos(a), 0.2), 0.3, ("cedar", "reed"), 0.2, 0.9)
    for i in range(12):
        m.chunk((g.uniform(-38, 38), g.uniform(-38, 38), 0.1), g.uniform(0.3, 1.0), "slate", i, 0.4)


def path(m):  # flat stones, 10 x 60
    g = random.Random(7)
    for j in range(12):
        for i in range(2 + j % 2):
            n = 2 + j % 2
            m.at(MOVE(-4.6 + 9.2 * (i + 0.5) / n + g.uniform(-0.3, 0.3), 30 - 5 * (j + 0.5), 0.05) @ ROT(g.uniform(-5, 5), "Z"))
            m.box((0, 0, 0), (9.2 / n - 0.6, 4.4, 0.6), "ash", 0.36 + 0.05 * (i + j) % 0.12, chamfer=0.16)
    m.at(Matrix())


def shards(m):  # what is left of a door
    g = random.Random(17)
    for i in range(16):
        d = V((g.gauss(0, 1), g.gauss(0, 0.5), g.gauss(0, 1))).normalized() * 7 * g.uniform(0.2, 1)
        s = g.uniform(0.8, 2.0)
        m.at(MOVE(*d) @ ROT(g.uniform(0, 360), "Z") @ ROT(g.uniform(0, 360), "X"))
        m.plate([(-s, -0.4 * s), (0.2 * s, -0.8 * s), (0.9 * s, 0.2 * s), (0.1 * s, 0.9 * s)], 0.7, "wood" if i % 3 else "brass", 0.3, None, 0.35)
    m.at(Matrix())


PROPS = {
    "GteWallA": side(0), "GteWallB": side(1), "GteWallGlow": side_glow, "GteFloor": floor, "GteFlat": flat, "GteGate": gate, "GteGateGlow": gate_glow, "GteDoorL": door(1), "GteDoorR": door(-1), "GteDoorGlowL": door_glow(1), "GteDoorGlowR": door_glow(-1),
    "GteStair": stair, "GteMouth": mouth, "GteHill": hill, "GteColumn": column, "GteOwl": owl, "GteOwlEyes": owl_eyes, "GteToll": lambda m: star8(m, 1.0, "sun", None, depth=0.5), "GteStarBig": big_star(False), "GteStarShort": big_star(True),
    "GteSilkA": silk(0, ("rose", "dawn")), "GteSilkB": silk(1, ("wood", "cyan")), "GteCloudA": cloud(1), "GteCloudB": cloud(2, 60), "GteFlowersA": flowers(1), "GteFlowersB": flowers(2), "GteMeadow": meadow, "GtePath": path, "GteShards": shards,
    "GteStoleA": stole(-1, ("teal", "teal")), "GteStoleB": stole(1, ("rose", "rose")), "GteDawn": dawn, "GteGaze": gaze, "GteBrow": brow,
}
