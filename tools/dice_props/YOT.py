"""YOT: the props of the drop film of S05 (Play/DropFilms/S05), foot at the origin, front to -Y. The hand comes in joints (origin = the joint, it
reaches up, its inside looks to -Y) so that it can close; Glow and Eyes = the lit parts of the piece before (Neon), same origin."""
import random

from .kit import MOVE, ROT, Matrix, V, math

TILT = ROT(90, "X")  # what is turned round Z stands up and faces us
MIRROR = Matrix.Scale(-1, 4, (1, 0, 0))


def loft(m, rings, row, u=0.55, k=0.4, caps=(True, True)):
    """Skin over rings of the same number of points, from the bottom up."""
    rings = [[V(p) for p in r] for r in rings]
    mids = [sum(r, V()) / len(r) for r in rings]
    n = len(rings[0])
    for a, b, c, d in zip(rings, rings[1:], mids, mids[1:]):
        for i in range(n):
            j = (i + 1) % n
            q = [a[i], a[j], b[j], b[i]]
            out = sum(q, V()) / 4 - (c + d) / 2
            m.lit(q[:3], row, out, u, k)
            m.lit([q[0], q[2], q[3]], row, out, u, k)
    if caps[0]:
        m.lit(rings[0], row, mids[0] - mids[1], u, k)
    if caps[1]:
        m.lit(rings[-1], row, mids[-1] - mids[-2], u, k)


def oval(rx, ry, z, n=8, front=1.0, x=0.0, y=0.0):
    """front < 1 flattens the side that looks at us."""
    out = []
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        c, s = math.cos(a), math.sin(a)
        out.append((x + rx * c, y + ry * s * (front if s < 0 else 1), z))
    return out


def rim(m, r, depth, row, w=0.14, n=20):
    m.lathe([(r - w, depth / 2, row), (r, depth / 2, row), (r, -depth / 2, row), (r - w, -depth / 2, row), (r - w, depth / 2, row)], n, u=0.6)


# ---- the coin and the show -------------------------------------------------------------------------------------------------------

def pips(m, at, n, size, row="void"):
    for x, z in {1: ((0, 0),), 4: ((-1, -1), (1, -1), (-1, 1), (1, 1)), 5: ((-1, -1), (1, -1), (-1, 1), (1, 1), (0, 0))}[n]:
        m.at(at @ MOVE(x * size, 0, z * size) @ TILT)
        m.lathe([(0, 0.05, row), (size * 0.42, 0.04, row), (size * 0.42, -0.05, row), (0, -0.05, row)], 8, u=0.4)
    m.at(Matrix())


def coin(m):  # a star on this side, four pips on the other
    m.at(TILT)
    m.lathe([(0, 0.09, "brass"), (0.82, 0.09, "brass"), (0.82, -0.09, "brass"), (0, -0.09, "brass")], 24, u=0.55)
    rim(m, 1.0, 0.3, "gold", 0.2, 24)
    for i in range(24):
        m.at(TILT @ ROT(15 * i, "Z") @ MOVE(1.0, 0, 0))
        m.box((0, 0, 0), (0.07, 0.1, 0.3), "sun", 0.6)
    m.at(MOVE(0, -0.1, 0))
    m.star(5, 0.62, 0.27, 0.22, "gold", "sun", u=0.62)
    for i in range(10):
        m.at(MOVE(0, -0.1, 0) @ ROT(36 * i + 18, "Y") @ MOVE(0, 0, 0.7))
        m.gem((0, 0, 0), 0.045, 0.045, "sun", 4, u=0.8)
    pips(m, MOVE(0, 0.12, 0), 4, 0.3, "gold")


def giant(m):  # a show die, 2 wide; the star in the place of the six: towards us
    m.box((0, 0, 0), (2, 2, 2), "white", 0.6, 0.32, 0.14)
    for a in range(3):  # gold edges
        for s in (-1, 1):
            for t in (-1, 1):
                c, z = [0, 0, 0], [0.17, 0.17, 0.17]
                c[(a + 1) % 3], c[(a + 2) % 3], z[a] = s * 0.94, t * 0.94, 1.9
                m.box(tuple(c), tuple(z), "gold", 0.6, chamfer=0.2)
    m.at(MOVE(0, -1.0, 0))
    m.star(5, 0.72, 0.31, 0.34, "gold", "sun", u=0.65)
    m.at(Matrix())
    pips(m, ROT(180, "Z") @ MOVE(0, -1.02, 0), 1, 0.5, "purple")
    for face, n in ((ROT(90, "Z"), 4), (ROT(-90, "Z"), 5), (ROT(90, "X"), 5), (ROT(-90, "X"), 4)):
        pips(m, face @ MOVE(0, -1.02, 0), n, 0.46, "purple")


def _bow(a, r=6.4):
    return V((r * math.cos(math.radians(a)), 0, 6 + r * math.sin(math.radians(a))))


def arch(m):  # of his show: 16 wide, 14.5 high, open below
    for s in (-1, 1):
        m.box((s * 6.4, 0, 3), (1.1, 1.3, 6), "purple", 0.4, chamfer=0.12)
        m.box((s * 6.4, -0.68, 3), (0.5, 0.14, 5.4), "gold", 0.6, chamfer=0.2)
        for z, w in ((0.35, 2.3), (6.0, 1.9)):
            m.box((s * 6.4, 0, z), (w, w, 0.7), "gold", 0.5, chamfer=0.25)
        m.gem((s * 8.0, 0, 1.3), 0.55, 1.3, "violet", 6, u=0.6)
        for i in range(3):  # drapes
            m.ribbon([(s * (5.6 - 0.5 * i), 0.5 + 0.2 * i, 8.6 + 1.1 * i), (s * (4.6 - 0.5 * i), 0.4 + 0.2 * i, 6.5), (s * (5.4 - 0.2 * i), 0.4 + 0.2 * i, 4), (s * (5.0 - 0.5 * i), 0.3 + 0.2 * i, 0)], [1.6, 1.5, 0.7, 1.7], (0, -1, 0), 0.3, ("cerise", "wine"), 0.75, 0.3)
    m.ribbon([_bow(a) for a in range(0, 181, 12)], [1.5] * 16, (0, -1, 0), 0.8, ("purple", "plum"), 0.5, 0.5)
    for r in (5.62, 7.18):
        m.tube([_bow(a, r) for a in range(0, 181, 12)], [0.2] * 16, lambda t, k: m.g("gold", 0.5 + 0.12 * (k % 3)), 5)
    for i in range(9):
        a = 18 + 18 * i
        d = _bow(a, 1) - _bow(a, 0)
        m.spike(_bow(a, 7.2), (d.x, 0, d.z), 0.42, 2.8 if i == 4 else (1.1 if i % 2 else 1.8), (0, 0, 0), ("gold", "sun"), 4, 0.45)
    m.at(MOVE(0, -0.75, 12.4))
    m.star(5, 1.7, 0.75, 1.0, "gold", "sun", u=0.65)
    m.at(Matrix())


def bulbs(m):
    for a in range(9, 180, 9):
        if abs(a - 90) > 12:
            m.orb(_bow(a) + V((0, -0.75, 0)), 0.24, "yellow", 0, u=0.8)
    for s in (-1, 1):
        for i in range(6):
            m.orb((s * 6.4, -0.85, 1.2 + 0.86 * i), 0.22, "yellow", 0, u=0.8)


def star(m):  # in his glasses
    m.star(5, 0.3, 0.13, 0.06, "sun", "white", u=0.9)


# ---- the crowd --------------------------------------------------------------------------------------------------------------------

def _seats():
    rnd = random.Random(5)
    for row, (y, z) in enumerate(((-2.2, 2.75), (-1.25, 3.4), (-0.4, 4.0), (0.45, 4.65), (1.35, 5.25))):
        x = -5.5 + 0.5 * (row % 2)
        while x < 5.6:
            if not (abs(x) < 1.0 and row < 3) and rnd.random() < 0.86:
                yield x + rnd.uniform(-0.12, 0.12), y, z, rnd.uniform(0.86, 1.14), rnd.uniform(-16, 16), rnd.randrange(3)
            x += 1.02


def crowd(m):  # hooded figures on the five steps of a grandstand (Assets/Models/Worlds/_v2/R2_Culling)
    for x, y, z, k, turn, kind in _seats():
        m.at(MOVE(x, y, z) @ ROT(turn, "Z") @ Matrix.Scale(k, 4))
        row = ("shadow", "hexrock", "void")[kind]
        loft(m, [oval(0.46, 0.36, 0, 6), oval(0.42, 0.34, 0.6, 6), oval(0.2, 0.2, 0.92, 6)], row, 0.5)
        loft(m, [oval(0.2, 0.2, 0.86, 6), oval(0.27, 0.27, 1.1, 6), oval(0.22, 0.24, 1.36, 6, y=0.03), oval(0.05, 0.05, 1.6, 6, y=0.12)], row, 0.6)
        m.box((0, -0.22, 1.13), (0.26, 0.1, 0.26), "void", 0.1)
    m.at(Matrix())


def eyes(m):
    for x, y, z, k, turn, _ in _seats():
        m.at(MOVE(x, y, z) @ ROT(turn, "Z") @ Matrix.Scale(k, 4))
        for s in (-1, 1):
            m.box((s * 0.065, -0.28, 1.14), (0.06, 0.04, 0.045), "violet", 0.9)
    m.at(Matrix())


# ---- the court --------------------------------------------------------------------------------------------------------------------

def post(m):  # of the great scales, 27 tall; the beam turns at the top
    for i, (r, z, h) in enumerate(((5.0, 0.0, 1.0), (4.0, 1.0, 0.9), (2.9, 1.9, 1.0))):
        m.at(MOVE(0, 0, z))
        m.lathe([(0, h, "gold"), (r * 0.92, h, "gold"), (r, h * 0.7, "brass"), (r, 0, "brass"), (0, 0, "brass")], 8, turn=math.pi / 8, u=0.5)
    m.at(Matrix())
    m.lathe([(0.3, 26, "gold"), (0.75, 25.4, "gold"), (0.7, 22, "brass"), (1.15, 21.6, "gold"), (1.15, 20.8, "gold"), (0.7, 20.4, "brass"), (0.95, 9, "gold"), (1.6, 8.4, "gold"), (1.6, 7.4, "brass"),
             (1.0, 6.6, "brass"), (1.4, 3.6, "gold"), (2.4, 2.9, "gold")], 8, u=0.5)
    m.at(MOVE(0, 0, 27))
    m.star(4, 2.3, 0.62, 1.1, "gold", "sun", u=0.6)
    m.at(Matrix())


def beam(m):
    for s in (-1, 1):
        m.ribbon([(0, 0, 0), (s * 4, 0, 0.9), (s * 8, 0, 0.7), (s * 11.4, 0, -0.5)], [1.9, 1.5, 1.1, 0.7], (0, -1, 0), 0.9, ("gold", "brass"), 0.45, 0.8)
        m.orb((s * 11.4, 0, -0.5), 0.75, "gold", 1, u=0.6)
        m.arc(1.5, 0, 300, 0.45, ("gold", "sun"), 0.6, 10, c=(s * 9.6, 0, 1.6), ends=(0.4, 0.2))
    m.orb((0, -0.4, 0), 1.3, "gold", 1, u=0.6)
    m.gem((0, -1.7, 0), 0.5, 0.8, "yellow", 6, u=0.7)


def pan(m):  # hangs from the origin
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 6
        end = V((3.9 * math.cos(a), 3.9 * math.sin(a), -9.4))
        for j in range(12):
            p, q = end * (j / 12), end * ((j + 0.86) / 12)
            m.tube([p, (p + q) / 2, q], [0.09, 0.2, 0.09], lambda t, k: m.g("gold" if k % 2 else "brass", 0.6), 4)
    m.lathe([(0, -10.1, "brass"), (2.4, -9.95, "gold"), (3.9, -9.2, "gold"), (4.3, -9.2, "gold"), (3.5, -10.7, "brass"), (1.4, -11.5, "brass"), (0, -11.7, "brass")], 16, u=0.55)


def bench(m):  # three tiers of a high court, 44 wide, 15 high
    for i, (w, d, z, h) in enumerate(((44, 5, 0, 5.4), (32, 5, 5.4, 4.6), (18, 5, 10, 5))):
        y = i * 4.2
        m.box((0, y, z + h / 2), (w, d, h), "wood" if i % 2 == 0 else "bark", 0.34)
        m.box((0, y - 0.3, z + h - 0.3), (w + 0.9, d + 0.9, 0.6), "gold", 0.5, chamfer=0.2)
        n = round(w / 4.4)
        for j in range(n):
            x = (j - (n - 1) / 2) * w / n
            m.at(MOVE(x, y - d / 2, z + h * 0.46))
            m.plate([(-1.5, -h * 0.33), (1.5, -h * 0.33), (1.5, h * 0.33), (-1.5, h * 0.33)], 0.5, "bark" if i % 2 == 0 else "wood", 0.22, u=0.45)
            m.star(4, 0.62, 0.2, 0.7, "gold", "brass", u=0.55)
            m.at(Matrix())
    m.plate([(-3.4, 13.5), (3.4, 13.5), (3.8, 20), (2.2, 22.6), (0, 23.6), (-2.2, 22.6), (-3.8, 20)], 1.4, "wine", 0.16, u=0.4, y=11.6)
    m.at(MOVE(0, 10.8, 19))
    m.star(8, 2.0, 0.9, 0.8, "gold", "brass", u=0.6)
    m.at(Matrix())


def seal(m):  # lies on the floor, radius 10
    m.hoop(10, 0.5, 0.12, "gold", 48, u=0.85)
    m.hoop(8.9, 0.22, 0.1, "sun", 48, u=0.85)
    m.hoop(5.2, 0.3, 0.1, "gold", 32, u=0.85)
    m.around(24, lambda i: m.box((9.2, 0, 0.06), (0.7 if i % 2 else 1.2, 0.18, 0.1), "sun", 0.85))
    m.around(8, lambda i: m.plate([(5.4, -0.02), (7.0, -0.02), (8.7, -0.02), (8.7, 0.1), (5.4, 0.1)], 0.3, "gold", 0.1, u=0.85))
    m.at(MOVE(0, 0, 0.06) @ ROT(-90, "X"))
    m.star(8, 5.0, 1.8, 0.12, "gold", "sun", u=0.85)
    m.at(Matrix())


def page(m):  # one sheet of the law, a little curled
    m.ribbon([(0, 0.1, -1.1), (0, -0.12, -0.45), (0, -0.05, 0.35), (0, 0.3, 1.1)], [1.5, 1.5, 1.5, 1.5], (0, -1, 0), 0.05, ("paper", "bone"), 0.6, 0.9, side=(1, 0, 0))
    for i in range(4):
        m.box((0, -0.12, 0.5 - i * 0.32), (1.0 if i < 3 else 0.6, 0.03, 0.07), "wood", 0.3)


# ---- the storm --------------------------------------------------------------------------------------------------------------------

def bolt(seed, h=60, wide=5.0, forks=5):
    def f(m):
        rnd = random.Random(seed)

        def strip(p, q, w, n, sway):
            pts, side = [V(p)], 1
            for i in range(1, n):
                c = V(p).lerp(V(q), i / n)
                pts.append(c + V((side * rnd.uniform(0.45, 1) * sway, rnd.uniform(-0.3, 0.3) * sway, rnd.uniform(-0.2, 0.2) * sway)))
                side = -side
            pts.append(V(q))
            for i, (a, b) in enumerate(zip(pts, pts[1:])):
                t = i / n
                e = (b - a) * 0.06
                m.tube([a - e, b + e], [w * (1 - 0.6 * t), w * (1 - 0.6 * (t + 1 / n))], lambda *_: m.g("cyan", 0.95), 4)
            return pts
        main = strip((0, 0, h), (0, 0, 0), 0.85, 11, wide)
        for i in rnd.sample(range(2, 10), forks):
            a = main[i]
            s = 1 if a.x > 0 else -1
            strip(a, a + V((s * rnd.uniform(6, 13), rnd.uniform(-3, 3), -rnd.uniform(7, 14))), 0.4, 4, wide * 0.36)
    return f


def arc(seed):  # a small spark, about 3 long
    def f(m):
        rnd = random.Random(seed)
        p, pts = V((-1.5, 0, 0)), []
        for i in range(7):
            pts.append(p + V((i * 0.5, rnd.uniform(-0.25, 0.25), (1 if i % 2 else -1) * rnd.uniform(0.12, 0.42) + 0.5 * math.sin(math.pi * i / 6))))
        m.tube(pts, [0.02, 0.07, 0.09, 0.08, 0.09, 0.06, 0.0], lambda *_: m.g("cyan", 0.95), 4)
    return f


def _rock(m, rings, row, u=0.45):
    loft(m, rings, row, u, 0.42)


def pillar(m):  # broken off, 26 high; he stands on it at the origin of the top
    rnd = random.Random(9)
    jag = lambda r, z, n=10, w=0.6: [(r * math.cos(math.tau * (i + 0.5) / n) * rnd.uniform(1 - w * 0.12, 1.05), r * math.sin(math.tau * (i + 0.5) / n) * rnd.uniform(1 - w * 0.12, 1.05), z + rnd.uniform(-w, w)) for i in range(n)]
    _rock(m, [jag(5.6, -26, w=0), jag(5.4, -17), jag(5.2, -9)], "hexrock", 0.42)
    m.lathe([(5.9, -8.2, "gold"), (6.1, -8.6, "gold"), (6.1, -9.8, "gold"), (5.4, -10.2, "brass")], 10, turn=math.pi / 10, u=0.5)
    _rock(m, [jag(5.2, -9), jag(5.0, -5), jag(5.9, -2.6, w=0.5), jag(6.2, -0.9, w=0.35), [(x, y, 0) for x, y, _ in jag(5.7, 0, w=0)]], "stone", 0.5)
    for i in range(9):
        a = math.tau * (i + rnd.uniform(-0.3, 0.3)) / 9
        if abs(math.sin(a) + 1) < 0.35:
            continue  # nothing before his feet
        h = rnd.uniform(0.8, 3.2)
        m.at(MOVE(5.0 * math.cos(a), 5.0 * math.sin(a), 0) @ ROT(math.degrees(a), "Z") @ ROT(rnd.uniform(-8, 14), "Y"))
        _rock(m, [oval(0.95, 1.5, -0.6, 6), oval(0.8, 1.25, h * 0.6, 6), oval(0.2, 0.45, h, 6)], "stone" if i % 2 else "hexrock", 0.5)
    m.at(Matrix())
    for i in range(16):
        a, r = rnd.uniform(0, math.tau), rnd.uniform(1.8, 4.6)
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 0.1) @ ROT(rnd.uniform(0, 90), "Z"))
        m.box((0, 0, 0), (rnd.uniform(0.3, 0.9), rnd.uniform(0.3, 0.8), rnd.uniform(0.2, 0.5)), "stone", 0.5, chamfer=0.2)
    m.at(Matrix())


def cracks(m):  # what runs through the pillar when he is struck
    rnd = random.Random(4)
    for k in range(9):
        a, z, pts = math.tau * k / 9 + 0.2, 0.06, []
        r = 0.8
        while z > -20:
            pts.append((r * math.cos(a), r * math.sin(a), z))
            if r < 5.6:
                r = min(6.35, r + rnd.uniform(1.2, 1.9))
            else:
                r = 6.3 if z > -9.5 else 5.75
                z -= rnd.uniform(1.4, 2.4)
            a += rnd.uniform(-0.16, 0.16)
            if len(pts) > 9 + k % 4:
                break
        for p, q in zip(pts, pts[1:]):
            m.tube([p, q], [0.13, 0.11], lambda *_: m.g("cyan", 0.9), 4)


def rock(m):
    rnd = random.Random(3)
    ring = lambda r, z: [(r * math.cos(math.tau * i / 7) * rnd.uniform(0.75, 1.15), r * math.sin(math.tau * i / 7) * rnd.uniform(0.75, 1.15), z + rnd.uniform(-0.15, 0.15)) for i in range(7)]
    _rock(m, [ring(0.45, -1.0), ring(1.0, -0.3), ring(0.95, 0.35), ring(0.4, 0.95)], "stone", 0.5)


# ---- the spirit -------------------------------------------------------------------------------------------------------------------

PALE, VEIL, DEEP = ("white", "lilac"), ("lilac", "violet"), ("violet", "purple")


def palm(m):  # right hand: the thumb on the side of +X as we look into it. The wrist at the origin, the knuckles at z = 10
    def ring(rx, ry, z, hollow):
        pts = []
        for i in range(12):
            a = math.tau * (i + 0.5) / 12
            c, s = math.cos(a), math.sin(a)
            y = ry * s
            if s < 0 and abs(c) < 0.75:
                y *= hollow
            pts.append((rx * math.copysign(abs(c) ** 0.8, c), y, z))
        return pts
    loft(m, [ring(3.0, 1.75, -1.2, 1), ring(3.1, 1.7, 0.4, 1), ring(4.2, 1.95, 2.8, 0.9), ring(4.95, 1.95, 5.6, 0.68), ring(5.2, 1.75, 8.4, 0.75), ring(5.0, 1.35, 10.2, 1)], "white", 0.6, 0.36)
    m.at(MOVE(3.1, -0.95, 3.1) @ ROT(-24, "Y"))
    m.orb((0, 0, 0), 2.2, "white", 1, (0.85, 0.62, 1.35), 0.6, 0.36)  # ball of the thumb
    m.at(Matrix())
    m.orb((-3.2, -0.8, 3.6), 1.9, "white", 1, (0.7, 0.55, 1.5), 0.6, 0.36)
    for i in range(4):
        m.orb((-3.75 + 2.5 * i, 0.55, 9.7), 1.15, "white", 0, (1, 0.8, 0.9), 0.62, 0.36)
    for path in (((-3.9, -1.5, 8.6), (-1.6, -1.46, 7.7), (1.2, -1.42, 7.9), (3.6, -1.5, 8.9)), ((2.4, -1.5, 7.6), (0.9, -1.42, 5.9), (0.6, -1.75, 3.6))):  # the lines of life
        m.ribbon(path, [0, 0.24, 0.24, 0][: len(path)] if len(path) == 4 else [0, 0.24, 0], (0, -1, 0), 0.24, DEEP, 0.5, 0.8)
    m.lathe([(3.55, 0.5, "gold"), (3.75, 0.1, "gold"), (3.75, -0.7, "gold"), (3.5, -1.1, "brass"), (2.6, -1.1, "brass")], 12, turn=math.pi / 12, u=0.6)
    for i in range(6):
        a = math.tau * i / 6 - math.pi / 2
        m.at(MOVE(3.75 * math.cos(a), 3.75 * math.sin(a), -0.3) @ ROT(math.degrees(a) + 90, "Z"))
        m.star(4, 0.95 if i == 0 else 0.6, 0.3, 0.8, "gold", "sun", u=0.65)
    m.at(Matrix())
    for i in range(11):  # the veil she wears, down her arm
        a = math.tau * i / 11
        c, s = math.cos(a), math.sin(a)
        L = 15 + 5 * math.sin(i * 2.3)
        m.ribbon([(3.0 * c, 2.0 * s, -0.8), (4.3 * c, 3.2 * s, -4.5), (5.6 * c, 4.4 * s, -9), (7.4 * c, 6 * s + 1.4, -L)], [1.7, 2.6, 2.8, 0], (c, s, 0), 0.4, VEIL if i % 2 else PALE, 0.9, 0.35)


def joint(length, r0, r1, nail=False):
    def f(m):
        R = lambda r, z, y=0.0: oval(r, r * 0.86, z, 8, 0.92, y=y)
        if nail:
            loft(m, [R(r0 * 0.9, -0.35), R(r0 * 1.04, 0.5), R(r0 * 0.96, length * 0.45), R(r1, length * 0.8), R(r1 * 0.35, length, -0.12)], "white", 0.62, 0.36)
            m.ribbon([(0, r0 * 0.62, length * 0.42), (0, r1 * 0.98, length * 0.72), (0, r1 * 0.62, length * 1.02), (0, r1 * 0.1, length * 1.3)], [r0 * 0.9, r0 * 1.0, r0 * 0.75, 0], (0, 1, 0), 0.3, ("violet", "amethyst"), 0.5, 0.95)
        else:
            loft(m, [R(r0 * 0.9, -0.45), R(r0 * 1.1, 0.45), R(r0 * 0.9, length * 0.4), R(r1 * 0.92, length * 0.7), R(r1 * 1.08, length - 0.1), R(r1 * 0.8, length + 0.4)], "white", 0.62, 0.36)
    return f


def spirit(m):  # from the waist up, 46 high; her face at z = 33
    face = lambda rx, ry, z, f=0.94: [(x, y - 0.4, z) for x, y, _ in oval(rx, ry, z, 12, f)]
    loft(m, [face(0.8, 1.6, 26.0), face(2.3, 3.4, 27.2), face(3.9, 4.6, 29.6), face(4.7, 5.0, 32.4), face(4.8, 5.1, 35.2), face(4.2, 4.6, 37.6), face(2.4, 2.8, 39.4)], "white", 0.72, 0.28)
    m.spike((0, -5.0, 33.2), (0, -0.35, -1), 0.55, 2.4, (0, 0.3, 0), ("white", "lilac"), 4, 0.6)
    for s in (-1, 1):
        m.gem((s * 3.1, -4.3, 30.4), 0.26, 0.75, "violet", 4, u=0.7)
    m.gem((0, -5.35, 36.9), 0.45, 1.0, "violet", 4, u=0.75)
    m.tube([(0, 0.2, 21), (0, 0, 24), (0, -0.2, 28)], [2.3, 1.75, 1.7], lambda t, k: m.g("lilac", 0.62 + 0.05 * (k % 2)), 8)
    loft(m, [oval(9.4, 5.2, 0, 12), oval(7.2, 4.3, 7, 12), oval(8.6, 4.4, 13, 12), oval(11.2, 4.2, 17.6, 12), oval(8.2, 3.4, 20.6, 12), oval(2.6, 2.2, 22.6, 12)], "lilac", 0.55, 0.4)
    for i in range(13):  # the folds of her dress
        x = (i - 6) / 6
        m.ribbon([(x * 3.2, -2.5, 21.8), (x * 8.2, -4.6, 15.5), (x * 8.0, -5.0, 8), (x * 11.5, -5.8, -3)], [0.5, 1.7, 1.6, 0], (x * 0.7, -1, 0), 0.5, PALE if i % 2 else VEIL, 0.95, 0.3)
    m.lathe([(2.9, 23.2, "gold"), (3.4, 22.6, "gold"), (3.3, 21.8, "brass"), (2.6, 21.8, "brass")], 12, u=0.6)
    m.at(MOVE(0, -3.6, 21.2))
    m.star(8, 1.7, 0.7, 0.9, "gold", "sun", u=0.65)
    m.gem((0, -0.5, 0), 0.5, 0.7, "violet", 6, u=0.8)
    m.at(Matrix())
    for i in range(15):  # her hair, open before the face
        a = math.radians(-32 + 244 * i / 14)
        c, s = math.cos(a), math.sin(a)
        out, end = 1.0 + 0.3 * abs(c), 1 + 6 * (0.5 + 0.5 * math.sin(i * 1.7))
        m.ribbon([(2.6 * c, 2.3 * s, 39.8), (5.4 * c, 5.0 * s, 37), (6.4 * c, 5.6 * s, 31), (7.2 * c * out, 5.2 * s, 23), (8.6 * c * out, 5.6 * s, 14.5), (10.5 * c * out, 5.4 * s, end)], [1.5, 2.9, 2.9, 2.6, 2.2, 0], (c, s, 0), 0.5, PALE if i % 2 else VEIL, 0.95, 0.35)
    for s in (-1, 1):  # locks on both sides of the face
        m.ribbon([(s * 0.6, -4.7, 39.2), (s * 3.4, -5.5, 37.4), (s * 5.2, -5.0, 33.5), (s * 5.4, -4.9, 28), (s * 6.4, -5.2, 21)], [0.6, 1.8, 1.7, 1.3, 0], (s * 0.5, -1, 0), 0.5, PALE, 1.0, 0.5)
    m.at(MOVE(0, -0.3, 39.0))
    m.lathe([(4.5, 0.9, "gold"), (5.3, 0.6, "gold"), (5.2, -0.6, "brass"), (4.4, -0.7, "brass"), (4.5, 0.9, "gold")], 16, u=0.6)
    for i in range(12):
        a = math.tau * i / 12 - math.pi / 2
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 4.8 + V((0, 0, 0.3)), (d * 0.4 + V((0, 0, 1))).normalized(), 0.75, 7.2 if i == 0 else (3.6 if i % 2 else 5.2), (0, 0, 0), ("gold", "sun"), 4, 0.45)
    m.gem((0, -5.6, 1.9), 0.75, 1.3, "violet", 6, u=0.8)
    m.at(Matrix())


def gaze(m):  # her closed eyes and her smile
    for s in (-1, 1):
        m.arc(1.25, 200, 340, 0.42, ("white", "white"), 0.3, 8, c=(s * 2.15, -5.25, 33.9), lo=0.95)
        for a in (212, 232, 308, 328):
            q = math.radians(a)
            m.gem((s * 2.15 + 1.55 * math.cos(q), -5.15, 33.9 + 1.55 * math.sin(q)), 0.1, 0.24, "white", 4, u=0.95)
    m.arc(2.1, 218, 322, 0.36, ("white", "white"), 0.3, 9, c=(0, -4.85, 31.2), lo=0.95)


def veil(m):  # one long band of her, waving
    for k, (dz, w, rows) in enumerate(((0, 4.2, VEIL), (3.0, 2.0, PALE))):
        m.ribbon([(2.6 * i, 2.2 * math.sin(i * 0.75 + k), dz + 5.5 * math.sin(i * 0.55 + 0.4 * k) + 0.5 * i) for i in range(13)], [w * math.sin(math.pi * min(1, (i + 0.6) / 12.6)) ** 0.7 if i < 12 else 0 for i in range(13)], (0, -1, 0.2), 0.4, rows, 0.95, 0.35)


def ring(m):  # of silver, eight gold stars; it lies on the floor, radius 4.35
    m.lathe([(3.7, 0.62, "white"), (4.05, 0.72, "steel"), (4.35, 0.5, "steel"), (4.4, 0, "white"), (4.35, -0.5, "steel"), (4.05, -0.72, "steel"), (3.7, -0.62, "white"), (3.62, 0, "steel"), (3.7, 0.62, "white")], 40, u=0.62)
    for i in range(8):
        m.at(ROT(45 * i, "Z") @ MOVE(4.4, 0, 0) @ ROT(90, "Z"))
        m.star(4, 0.95 if i % 2 == 0 else 0.62, 0.27, 0.7, "gold", "sun", u=0.65)
        m.at(ROT(45 * i + 22.5, "Z") @ MOVE(4.4, 0, 0))
        m.gem((0, 0, 0), 0.13, 0.26, "violet", 4, u=0.7)
    m.at(Matrix())


def burst(m):  # the light where the three meet
    m.star(8, 6.0, 0.9, 0.5, "white", "lilac", u=0.9)
    m.at(MOVE(0, -0.2, 0) @ ROT(22, "Y"))
    m.star(4, 9.0, 0.7, 0.5, "white", "white", u=0.95)
    m.at(Matrix())


def streak(m):  # a tail of speed, 24 long, the head at the origin
    m.tube([(0, -0.6, 0), (0, 1.5, 0), (0, 9, 0), (0, 24, 0)], [0, 0.5, 0.34, 0], lambda t, k: m.g("white", 0.9), 4)


PROPS = {
    "YotCoin": coin, "YotDie": giant, "YotStar": star, "YotArch": arch, "YotBulbs": bulbs, "YotCrowd": crowd, "YotEyes": eyes,
    "YotScalePost": post, "YotScaleBeam": beam, "YotScalePan": pan, "YotBench": bench, "YotSeal": seal, "YotPage": page,
    "YotBolt1": bolt(2), "YotBolt2": bolt(7), "YotArc1": arc(1), "YotArc2": arc(6), "YotPillar": pillar, "YotCracks": cracks, "YotRock": rock,
    "YotPalmR": palm, "YotPalmL": lambda m: m.place(MIRROR, palm), "YotFinger1": joint(5.4, 1.28, 1.12), "YotFinger2": joint(3.9, 1.12, 1.0), "YotFinger3": joint(3.0, 1.0, 0.72, True),
    "YotThumb1": joint(4.6, 1.5, 1.2), "YotThumb2": joint(3.5, 1.2, 0.85, True),
    "YotSpirit": spirit, "YotGaze": gaze, "YotVeil": veil, "YotRing": ring, "YotBurst": burst, "YotStreak": streak,
}
