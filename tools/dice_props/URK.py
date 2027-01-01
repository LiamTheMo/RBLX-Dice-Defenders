"""URK: the set of the drop film of S08 (Play/DropFilms/S08), in studs at the scale of the bosses (the king is 12.8 tall with his crown), foot at the
origin, front to -Y. A plain by a river, one brick, and the wall that grows out of it: bays 40 wide, towers 22, the gate 44; a wall comes in tiers
(1 = lowest, same origin) that slide up out of each other. Glow / Prints = lights of the piece before (Neon), same origin."""
import random

from .kit import MOVE, ROT, Matrix, V, math
from .uruk import rosette

BAY, TIER = 40, 15


# ---- the hand -----------------------------------------------------------------------------------------------------------------

def palm(m, s=1.0, row="sun", t=0.12, u=0.75):
    """Print of a left hand in the front plane, middle at the origin, about 2 s high."""
    p = lambda *q: [(x * s, 0, z * s) for x, z in q]
    m.slab(p((-0.42, -0.95), (0.4, -0.95), (0.56, -0.5), (0.52, 0.05), (-0.52, 0.05), (-0.56, -0.5)), t, row, None, u)
    for i, (h, a) in enumerate(((0.78, 9), (0.98, 3), (0.92, -3), (0.66, -10))):
        x = -0.41 + 0.27 * i
        dx = -math.sin(math.radians(a)) * h
        m.slab(p((x - 0.1, 0.13), (x + 0.1, 0.13), (x + 0.1 + dx, 0.13 + h * 0.8), (x + 0.05 + dx, 0.13 + h), (x - 0.05 + dx, 0.13 + h), (x - 0.1 + dx, 0.13 + h * 0.8)), t, row, None, u)
    m.slab(p((0.62, -0.46), (0.98, 0.02), (1.0, 0.2), (0.86, 0.22), (0.6, -0.08)), t, row, None, u)


def _brick(m, print_):
    m.box((0, 0, 0.9), (4.4, 3.0, 1.8), "terra", 0.5, chamfer=0.1)
    for x in (-1.96, 1.96):
        m.box((x, 0, 1.72), (0.3, 2.5, 0.26), "sand", 0.5, chamfer=0.2)
    if print_:  # pressed in: a dark hand on the top, its fingers away from him
        m.place(MOVE(0, 0, 1.79) @ ROT(-90, "X") @ ROT(180, "Y"), lambda q: palm(q, 1.02, "wood", 0.06, 0.2))


def brick_print(m):
    m.place(MOVE(0, 0, 1.83) @ ROT(-90, "X") @ ROT(180, "Y"), lambda q: palm(q, 0.98, "sun", 0.07, 0.8))


# ---- the plain -----------------------------------------------------------------------------------------------------------------

def reeds(m, n=16, h=15, r=4.5, seed=1):
    g = random.Random(seed)
    for i in range(n):
        a, q = g.uniform(0, 6.28), r * math.sqrt(g.random())
        x, y, k = q * math.cos(a), q * math.sin(a), g.uniform(0.6, 1.05)
        dx, dy = g.uniform(-2.2, 2.2), g.uniform(-1.2, 1.2)
        top = (x + dx * k, y + dy * k, h * k)
        m.tube([(x, y, 0), (x + dx * 0.3 * k, y + dy * 0.3 * k, h * 0.55 * k), top], [0.17, 0.13, 0.07], lambda t, j: m.g("reed", 0.25 + 0.4 * t), 4)
        if i % 2:  # a cattail
            m.tube([(top[0] - dx * 0.08, top[1], top[2] - 1.9), top, (top[0] + dx * 0.03, top[1], top[2] + 0.5)], [0.3, 0.32, 0.06], lambda t, j: m.g("wood", 0.35 + 0.12 * (j % 2)), 6)
        for s in (-1, 1):  # long leaves that hang over
            z = h * k * g.uniform(0.15, 0.4)
            c = g.uniform(1.6, 3.4) * s
            m.ribbon([(x, y, z), (x + c * 0.4, y + 0.3 * s, z + 3.4), (x + c, y + 0.5 * s, z + 4.0), (x + c * 1.6, y + 0.6 * s, z + 2.4)], [0.2, 0.5, 0.42, 0], (0, -1, 0.2), 0.2, ("reed", "cedar"), 0.2, 0.8)


def ground(m, seed=2):  # patches, stones and tufts of a dry plain, 120 x 120, flat
    g = random.Random(seed)
    for i in range(20):
        x, y, r = g.uniform(-56, 56), g.uniform(-56, 56), g.uniform(5, 13)
        n = 7
        pts = [(x + r * g.uniform(0.7, 1.15) * math.cos(6.283 * j / n), y + 0.7 * r * g.uniform(0.7, 1.15) * math.sin(6.283 * j / n), 0.05 + 0.004 * i) for j in range(n)]
        m.slab(pts, 0.1, "sand" if i % 3 else "wood", None, g.uniform(0.14, 0.3), 0.05)
    for i in range(34):
        x, y = g.uniform(-58, 58), g.uniform(-58, 58)
        m.chunk((x, y, 0.15), g.uniform(0.3, 1.1), "sand" if i % 2 else "terra", i, 0.35)
    for i in range(26):
        x, y = g.uniform(-58, 58), g.uniform(-58, 58)
        for j in range(5):
            a = 6.283 * j / 5 + i
            h = g.uniform(1.2, 2.8)
            m.ribbon([(x, y, 0), (x + 0.4 * math.cos(a), y + 0.4 * math.sin(a), h * 0.7), (x + 1.1 * math.cos(a), y + 1.1 * math.sin(a), h)], [0.22, 0.26, 0], (math.sin(a), -math.cos(a), 0.2), 0.3, ("reed", "cedar"), 0.15, 0.65)


def hills(m, seed=3, w=520, h=62):  # a far ridge of flat-topped hills
    g = random.Random(seed)
    for q in range(3):
        y, k = 26 * (1 - q), (1.0, 0.7, 0.42)[q]
        x = -w / 2
        pts = [(x, 0)]
        while x < w / 2:
            step = g.uniform(16, 46)
            z = h * k * g.uniform(0.35, 1.0) * (0.55 + 0.45 * math.sin((x + w / 2) / w * math.pi))
            pts += [(x + step * 0.3, z), (x + step * 0.75, z * g.uniform(0.9, 1.0))]
            x += step
        pts += [(w / 2, 0)]
        for a, b in zip(pts, pts[1:]):
            if b[0] - a[0] > 0.1:
                m.lit([(a[0], y, a[1]), (b[0], y, b[1]), (b[0] + 6, y - 24, 0), (a[0] - 6, y - 24, 0)], "slate", (0.3 * (a[1] - b[1]), -1, 0.8), 0.34 + 0.08 * q, 0.5)
                m.lit([(a[0], y, a[1]), (b[0], y, b[1]), (b[0], y + 2, 0), (a[0], y + 2, 0)], "slate", (0, 1, 0), 0.2, 0.1)


def date_palm(m, h=34):
    P = [(0, 0, 0), (0.8, 0, h * 0.35), (2.6, 0, h * 0.7), (5, 0, h)]
    m.tube(P, [1.5, 1.05, 0.9, 0.8], lambda t, k: m.g("bark", 0.35 + 0.14 * (k % 2)), 7)
    for i in range(9):
        t = (i + 1) / 10
        x = 5 * t * t
        m.hoop(1.5 - 0.6 * t, 0.5, 0.5, "wood", 7, z=h * t, u=0.4) if i < 3 else m.box((x, 0, h * t), (2.1, 2.1, 0.5), "wood", 0.4, chamfer=0.2)
    for i in range(12):
        a = 6.283 * i / 12
        c, s, L, up = math.cos(a), math.sin(a), 13 + 2 * (i % 3), 3.5 - 2.5 * (i % 2)
        m.ribbon([(5, 0, h), (5 + c * L * 0.35, s * L * 0.35, h + up), (5 + c * L * 0.75, s * L * 0.75, h + up * 0.4 - 1), (5 + c * L, s * L, h - 6)], [0.7, 2.7, 2.2, 0], (0, 0, 1), 0.25, ("cedar", "reed"), 0.15, 0.8)
    for i in range(3):
        a = 2.1 * i + 0.4
        m.orb((5 + 1.7 * math.cos(a), 1.7 * math.sin(a), h - 1.8), 1.1, "orange", 0, (0.8, 0.8, 1.5), 0.35)


def camp(m):  # what one man needs: his bricks, their mould, clay, water, a mat
    for r, (n, w) in enumerate(((4, 3), (3, 3), (3, 2), (2, 1))):
        for i in range(n):
            for j in range(w):
                m.box((-8 + 4.4 * i + 1.1 * (r % 2), -2.8 + 2.9 * j, 0.85 + 1.65 * r), (4.1, 2.7, 1.55), "terra", 0.4 + 0.05 * ((i * 2 + j + r) % 4), chamfer=0.12)
    m.at(MOVE(13, -4, 0) @ ROT(18, "Z"))  # the mould, half full of wet clay
    for s in (-1, 1):
        m.box((0, s * 1.8, 0.7), (6.4, 0.5, 1.4), "wood", 0.5, chamfer=0.1)
        m.box((s * 3.0, 0, 0.7), (0.5, 3.4, 1.4), "wood", 0.42, chamfer=0.1)
    m.box((0, 0, 0.45), (5.6, 3.2, 0.9), "terra", 0.3)
    m.at(Matrix())
    m.lathe([(1.0, 5.4, "terra"), (1.3, 5.2, "lapis"), (0.9, 4.5, "terra"), (2.2, 3.4, "sand"), (2.4, 2.4, "terra"), (1.3, 0.1, "terra"), (0, 0, "terra")], 12, (14, 4, 0))
    m.lathe([(0.0, 5.0, "dark"), (1.0, 5.4, "dark")], 12, (14, 4, 0), u=0.3)
    m.lathe([(0, 2.0, "terra"), (2.0, 2.4, "wood"), (2.4, 2.6, "wood"), (1.8, 0, "wood"), (0, 0, "wood")], 10, (19, 0, 0))
    for i in range(5):
        m.chunk((19 + 0.9 * math.cos(i * 1.3), 0.9 * math.sin(i * 1.3), 2.5), 0.8, "terra", i, 0.35)
    m.slab([(-20, -5, 0.15), (-12, -5, 0.15), (-12, 6, 0.15), (-20, 6, 0.15)], 0.2, "crimson", None, 0.3)
    for i in range(4):
        m.slab([(-19.6, -3.8 + 2.6 * i, 0.28), (-12.4, -3.8 + 2.6 * i, 0.28), (-12.4, -3.2 + 2.6 * i, 0.28), (-19.6, -3.2 + 2.6 * i, 0.28)], 0.1, "gold" if i % 2 else "lapis", None, 0.4)


def shelter(m):  # a cloth on four poles, open to the front
    for x in (-8, 8):
        for y, h in ((-6, 13), (6, 9)):
            m.tube([(x, y, 0), (x * 1.02, y, h + 1)], [0.34, 0.26], lambda t, k: m.g("wood", 0.4 + 0.12 * (k % 2)), 5)
    n = 6
    for i in range(n):
        a, b = -9 + 18 * i / n, -9 + 18 * (i + 1) / n
        sag = lambda x, y: (13 if y < 0 else 9) - 1.3 * (1 - (x / 9) ** 2)
        m.slab([(a, -7.4, sag(a, -1)), (b, -7.4, sag(b, -1)), (b, 7, sag(b, 1)), (a, 7, sag(a, 1))], 0.25, "crimson" if i % 2 else "bone", None, 0.42)
        m.slab([(a, -7.5, sag(a, -1)), (b, -7.5, sag(b, -1)), ((a + b) / 2, -7.7, sag(a, -1) - 2.4)], 0.2, "gold", None, 0.45)


def lamp(m):
    m.lathe([(0, 1.0, "terra"), (0.8, 1.15, "copper"), (1.1, 0.9, "copper"), (0.7, 0.1, "copper"), (0, 0, "copper")], 10)
    m.box((0, -1.2, 0.9), (0.6, 1.1, 0.42), "copper", 0.5, chamfer=0.2)


def lamp_fire(m):
    m.flame((0, -1.6, 1.0), 1.9, 0.8, 0.14, ("sun", "fire"), lo=0.5)
    m.flame((0, -1.6, 1.0), 1.6, 0.7, -0.1, ("sun", "fire"), normal=(1, 0, 0), lo=0.5)


def torch(m):  # a bowl on a post, 14 high
    m.tube([(0, 0, 0), (0, 0, 11)], [0.7, 0.5], lambda t, k: m.g("wood", 0.4 + 0.1 * (k % 2)), 6)
    m.lathe([(0, 12.4, "coal"), (1.9, 13.2, "brass"), (2.3, 12.9, "brass"), (1.0, 11.0, "brass"), (0, 10.8, "brass")], 10)
    m.lathe([(0.9, 6.2, "lapis"), (0.95, 5.6, "gold"), (0.9, 5.0, "lapis"), (0.4, 4.9, "lapis")], 8)


def torch_fire(m):
    for a in (0, 60, 120):
        m.at(ROT(a, "Z"))
        m.flame((0, 0, 12.4), 5.4 - 0.01 * a, 2.6, 0.16 if a else -0.14, ("sun", "fire"), lo=0.45)
    m.at(Matrix())


def road(m, w=26, L=120, seed=4):  # packed earth and paving that leads to the gate, along Y
    g = random.Random(seed)
    m.slab([(-w / 2, -L / 2, 0.1), (w / 2, -L / 2, 0.1), (w / 2, L / 2, 0.1), (-w / 2, L / 2, 0.1)], 0.2, "sand", None, 0.24, 0.1)
    for i in range(12):
        for j in range(5):
            if g.random() < 0.72:
                x, y = -w / 2 + w * (j + 0.5) / 5 + g.uniform(-0.4, 0.4), -L / 2 + L * (i + 0.5) / 12 + g.uniform(-0.6, 0.6)
                m.box((x, y, 0.22), (w / 5 * g.uniform(0.7, 0.94), L / 12 * g.uniform(0.7, 0.94), 0.3), "sand", 0.3 + 0.12 * g.random(), chamfer=0.3)
    for s in (-1, 1):
        for i in range(15):
            m.box((s * w / 2, -L / 2 + L * (i + 0.5) / 15, 0.5), (1.6, L / 15 * 0.9, 1.2), "terra" if i % 3 else "lapis", 0.4, chamfer=0.16)


# ---- the wall ------------------------------------------------------------------------------------------------------------------

def _face(m, x0, x1, z0, z1, y, g, row="terra", u=0.4, bw=5.0, bh=2.5, share=0.62):
    """Bricks that stand proud of a flat face at y."""
    rows = round((z1 - z0) / bh)
    for r in range(rows):
        n = max(1, round((x1 - x0) / bw))
        off = 0.5 * (r % 2)
        for i in range(n + (r % 2)):
            a, b = max(x0, x0 + (i - off) * (x1 - x0) / n), min(x1, x0 + (i + 1 - off) * (x1 - x0) / n)
            if b - a > 1 and g.random() < share:
                d = g.uniform(0.25, 0.6)
                m.box(((a + b) / 2, y - d / 2 + 0.1, z0 + bh * (r + 0.5)), (b - a - 0.3, d + 0.2, bh - 0.3), row, u + g.uniform(-0.05, 0.12))


def bay(t):
    def f(m):
        g = random.Random(40 + t)
        z0, z1, d = TIER * (t - 1), TIER * t, 7.2 - 0.35 * t
        m.box((0, 1, (z0 + z1) / 2), (BAY, 2 * d, z1 - z0), "terra", 0.3)
        for x in (-13.3, 0, 13.3):  # buttresses
            m.box((x, -d - 0.7, (z0 + z1) / 2), (6.0, 2.2, z1 - z0), "terra", 0.42)
            _face(m, x - 3, x + 3, z0, z1, -d - 1.8, g, u=0.46, bw=3.0)
        for x in (-20 + 3.4 / 2, -6.65, 6.65, 20 - 3.4 / 2):
            w = 3.3 if abs(x) > 10 else 7.2
            _face(m, x - w / 2, x + w / 2, z0, z1, -d + 0.4, g, u=0.32, share=0.5)
        if t == 1:  # plinth of dressed stone
            for i in range(8):
                m.box((-17.5 + 5 * i, -d - 1.5, 2), (4.7, 4.2, 4.0), "sand", 0.36 + 0.05 * (i % 3), chamfer=0.08)
        if t == 4:  # the glazed frieze
            m.box((0, -d - 1.3, z0 + 6.5), (BAY, 1.8, 7.4), "lapis", 0.4)
            for s in (-1, 1):
                m.box((0, -d - 1.7, z0 + 6.5 + s * 4.2), (BAY, 2.2, 1.0), "gold", 0.5, chamfer=0.1)
            for x in (-15, -5, 5, 15):
                m.at(MOVE(x, -d - 2.3, z0 + 6.5) @ ROT(90, "X"))
                rosette(m, 2.9, ("bone", "gold"), 8)
            m.at(Matrix())
    return f


def teeth(m, w=BAY, z=TIER * 4, d=5.6, n=4):
    m.box((0, 1, z + 0.8), (w, 2 * d + 1.6, 1.6), "sand", 0.42, chamfer=0.1)
    for i in range(n):
        x = -w / 2 + w * (i + 0.5) / n
        for k, (a, h) in enumerate(((0.66, 3.2), (0.42, 2.6), (0.2, 2.2))):
            m.box((x, -d + 1.4, z + 1.6 + (1.6, 4.4, 6.8)[k]), (w / n * a, 3.0, h), "terra", 0.42 + 0.05 * k, chamfer=0.06)
        m.box((x, -d + 1.4, z + 9.6), (1.2, 2.4, 0.9), "gold", 0.55, chamfer=0.2)


def prints(m, w=BAY, z0=5, z1=50, y=-9.6, n=30, seed=9, s=1.5, gap=None):
    """Hands of everyone who built it."""
    g, put = random.Random(seed), []
    for _ in range(4000):
        x, z = g.uniform(-w / 2 + 1.6, w / 2 - 1.6), g.uniform(z0, z1)
        if gap and abs(x) < gap[0] and z < gap[1]:
            continue
        if all((x - a) ** 2 + (z - b) ** 2 > (2.3 * s) ** 2 for a, b in put):
            put.append((x, z))
            m.at(MOVE(x, y, z) @ ROT(g.uniform(-24, 24), "Y"))
            palm(m, s * g.uniform(0.72, 1.12), "sun", 0.16, 0.7)
            if len(put) >= n:
                break
    m.at(Matrix())


def tower(t):
    def f(m):
        g = random.Random(60 + t)
        h = 18
        z0, z1, w = h * (t - 1), h * t, 24 - 0.5 * t
        m.box((0, 0, (z0 + z1) / 2), (w, w, z1 - z0), "terra", 0.36)
        for a in (0, 90, -90):
            m.at(ROT(a, "Z"))
            for x in (-w / 2 + 2.2, w / 2 - 2.2):
                m.box((x, -w / 2 - 0.5, (z0 + z1) / 2), (4.4, 1.8, z1 - z0), "terra", 0.46)
            _face(m, -w / 2 + 4.4, w / 2 - 4.4, z0, z1, -w / 2 + 0.05, g, u=0.4, share=0.6)
            if t in (2, 4):
                m.box((0, -w / 2 - 0.9, z1 - 3.4), (w + 1.8, 2.4, 4.6), "lapis", 0.42, chamfer=0.04)
                m.box((0, -w / 2 - 1.2, z1 - 0.8), (w + 2.4, 2.6, 1.0), "gold", 0.5, chamfer=0.1)
            if t in (3, 5):
                m.box((0, -w / 2 - 0.2, (z0 + z1) / 2), (3.6, 1.0, 9.4), "dark", 0.35, chamfer=0.1)
        m.at(Matrix())
        if t == 1:
            m.box((0, 0, 2.2), (w + 3.6, w + 3.6, 4.4), "sand", 0.38, chamfer=0.1)
    return f


def tower_top(m):
    z, w = 90, 21.5
    m.box((0, 0, z + 1), (w + 4, w + 4, 2), "sand", 0.44, chamfer=0.1)
    for a in range(4):
        m.at(ROT(90 * a, "Z"))
        for i in range(3):
            x = -w / 2 + w * (i + 0.5) / 3
            for k, (b, h) in enumerate(((0.62, 3.4), (0.38, 2.8), (0.18, 2.4))):
                m.box((x, -w / 2, z + 2 + (1.7, 4.6, 7.2)[k]), (w / 3 * b, 2.6, h), "terra", 0.44 + 0.05 * k, chamfer=0.06)
    m.at(Matrix())
    m.lathe([(0, 13, "coal"), (4.0, 14, "brass"), (4.8, 13.2, "brass"), (2.0, 9, "brass"), (2.6, 0, "brass"), (0, 0, "brass")], 10, (0, 0, z + 1))


def tower_fire(m):  # its beacon and the light in its slits
    for a in (0, 60, 120):
        m.at(ROT(a, "Z"))
        m.flame((0, 0, 104), 13, 6.5, 0.16 if a else -0.14, ("sun", "fire"), lo=0.45)
    for a in (0, 90, -90):
        for z, w in ((45, 22.5), (81, 21.5)):
            m.at(ROT(a, "Z"))
            m.box((0, -w / 2 - 0.62, z), (1.7, 0.3, 7.2), "sun", 0.5)
    m.at(Matrix())


GW, GH = 9, 30  # half width and height of the opening


def gate(t):
    def f(m):
        g = random.Random(80 + t)
        z0, z1, d = TIER * (t - 1), TIER * t, 7.2 - 0.35 * t
        if t <= 2:
            for s in (-1, 1):
                m.box((s * (GW + 6.5), 1, (z0 + z1) / 2), (13, 2 * d, z1 - z0), "terra", 0.34)
                _face(m, s * (GW + 6.5) - 6.5, s * (GW + 6.5) + 6.5, z0, z1, -d, g, u=0.42)
                m.box((s * (GW + 1.4), -d - 0.6, (z0 + z1) / 2), (2.8, 2.6, z1 - z0), "lapis", 0.42)
                for k in range(3):
                    m.box((s * (GW + 1.4), -d - 1.95, z0 + 2.5 + 5 * k), (1.7, 0.4, 1.7), "gold", 0.55, chamfer=0.2)
            if t == 2:  # stepped arch
                for k in range(3):
                    for s in (-1, 1):
                        m.box((s * (GW - 1.2 - 2.4 * k), 0, GH - 4.5 + 2.2 * k), (2.6, 2 * d - 1, 1.6 + 4.4 * (1 - k / 3) * 0.5), "terra", 0.44)
        else:
            m.box((0, 1, (z0 + z1) / 2), (44, 2 * d, z1 - z0), "terra", 0.34)
            _face(m, -22, 22, z0, z1, -d, g, u=0.42)
            if t == 3:
                m.box((0, -d - 0.6, z0 + 1.4), (2 * GW + 5.6, 2.6, 2.8), "lapis", 0.42)
                m.box((0, -d - 0.9, z0 + 3.4), (2 * GW + 7, 2.8, 1.2), "gold", 0.5, chamfer=0.1)
                m.at(MOVE(0, -d - 1.2, z0 + 11.4))  # the hand over the gate
                m.slab([(6.4 * math.cos(6.283 * i / 12), 0.2, 6.4 * math.sin(6.283 * i / 12)) for i in range(12)], 1.0, "lapis", "gold", 0.42)
                m.at(MOVE(0, -d - 1.9, z0 + 11.4))
                palm(m, 4.6, "gold", 0.9, 0.5)
                m.at(Matrix())
            else:
                for s in (-1, 1):
                    m.box((s * 14.6, -d - 1.3, z0 + 6.5), (14.8, 1.8, 7.4), "lapis", 0.4)
                    for q in (-1, 1):
                        m.box((s * 14.6, -d - 1.7, z0 + 6.5 + q * 4.2), (14.8, 2.2, 1.0), "gold", 0.5, chamfer=0.1)
                    m.at(MOVE(s * 14.6, -d - 2.3, z0 + 6.5) @ ROT(90, "X"))
                    rosette(m, 2.9, ("bone", "gold"), 8)
                    m.at(Matrix())
    return f


def door(s):
    """One leaf, hinged at the origin, closed towards the middle; s = 1: the leaf at x = -GW reaches to +X."""
    def f(m):
        m.box((s * GW / 2, 0, GH / 2 - 1), (GW - 0.15, 1.6, GH - 2), "cedar", 0.4)
        for i in range(3):
            m.box((s * (1.6 + 2.9 * i), -0.9, GH / 2 - 1), (2.4, 0.5, GH - 3), "wood", 0.42 + 0.05 * i)
        for z in (4, 13, 22):
            m.box((s * GW / 2, -1.2, z), (GW - 0.6, 0.6, 1.5), "gold", 0.45, chamfer=0.1)
            for i in range(3):
                m.orb((s * (1.6 + 2.9 * i), -1.55, z), 0.55, "brass", 0)
        m.hoop(1.0, 0.36, 0.3, "gold", 10) if False else m.at(MOVE(s * (GW - 1.6), -1.7, 15) @ ROT(90, "X"))
        m.hoop(1.5, 0.5, 0.4, "gold", 12)
        m.at(Matrix())
    return f


def banner(m):  # 9 wide, hangs 30 down from the origin
    n = 6
    for i in range(n):
        z0, z1 = -30 * i / n, -30 * (i + 1) / n
        b0, b1 = 0.7 * math.sin(i * 1.1), 0.7 * math.sin((i + 1) * 1.1)
        for s in (-1, 1):
            m.slab([(0, -b0, z0), (s * 4.5, -b0 * 0.4, z0), (s * 4.5, -b1 * 0.4, z1), (0, -b1, z1)], 0.3, "lapis", None, 0.42)
            m.slab([(s * 3.8, -b0 * 0.4 - 0.25, z0), (s * 4.5, -b0 * 0.4 - 0.25, z0), (s * 4.5, -b1 * 0.4 - 0.25, z1), (s * 3.8, -b1 * 0.4 - 0.25, z1)], 0.2, "gold", None, 0.5)
    for s in (-1, 1):
        m.slab([(0, 0, -30), (s * 4.5, 0, -30), (s * 4.5, 0, -34.5)], 0.3, "lapis", None, 0.36)
    m.at(MOVE(0, -1.2, -12))
    palm(m, 3.4, "gold", 0.4, 0.55)
    m.at(Matrix())
    m.tube([(-5.6, 0, 0.3), (5.6, 0, 0.3)], [0.5, 0.5], lambda t, k: m.g("brass", 0.5), 6)


def scaffold(m, w=36, h=45):
    g = random.Random(5)
    for x in (-w / 2, 0, w / 2):
        for y in (-13, -19):
            m.tube([(x + g.uniform(-0.6, 0.6), y, 0), (x + g.uniform(-0.6, 0.6), y, h + g.uniform(2, 6))], [0.5, 0.4], lambda t, k: m.g("wood", 0.42 + 0.12 * (k % 2)), 5)
    for q in range(3):
        z = h * (q + 1) / 3
        for y in (-13, -19):
            m.tube([(-w / 2 - 2, y, z), (w / 2 + 2, y, z + 0.4)], [0.36, 0.36], lambda t, k: m.g("wood", 0.5), 5)
        for i in range(4):
            if (i + q) % 4 != 3:
                m.box((-w / 2 + w * (i + 0.5) / 4, -16, z + 0.6), (w / 4 - 0.4, 6, 0.5), "wood", 0.5 + 0.05 * (i % 2), chamfer=0.1)
        s = 1 if q % 2 else -1  # a ladder and a brace
        for d in (-1, 1):
            m.tube([(s * 12 + d, -20, z - h / 3), (s * 9 + d, -17.4, z + 3)], [0.24, 0.24], lambda t, k: m.g("wood", 0.6), 4)
        for i in range(6):
            t = (i + 0.5) / 6
            m.box((s * (12 - 3 * t), -20 + 2.6 * t, z - h / 3 + (h / 3 + 3) * t), (2.2, 0.36, 0.36), "wood", 0.6)
        m.tube([(-w / 2, -19.4, z - h / 3), (0, -19.4, z)], [0.28, 0.28], lambda t, k: m.g("wood", 0.36), 4)
        for x in (-w / 2, 0, w / 2):
            m.box((x, -19, z), (1.5, 1.5, 1.1), "sand", 0.4, chamfer=0.2)


def worker(pose):
    """A small figure in a kilt, 8 tall: 0 carries bricks on his shoulder, 1 bends down and lays one."""
    def f(m):
        skin, cloth = "copper", ("bone", "crimson")[pose]
        if pose == 0:
            for s in (-1, 1):
                m.tube([(s * 0.7, 0.5 * s, 3.2), (s * 0.75, 0.9 * s, 1.6), (s * 0.75, 0.7 * s, 0)], [0.5, 0.42, 0.36], lambda t, k: m.g(skin, 0.42), 6)
            m.lathe([(1.0, 4.4, cloth), (1.5, 2.3, cloth), (0, 2.4, cloth)], 8, u=0.45)
            m.box((0, 0, 5.2), (2.1, 1.3, 2.0), skin, 0.45, chamfer=0.2)
            m.orb((0, -0.1, 7.0), 0.95, skin, 1)
            m.orb((0, 0.15, 7.35), 0.95, "coal", 0, u=0.4)
            m.tube([(1.1, 0, 5.9), (1.9, -0.3, 6.4), (1.3, -0.4, 7.9)], [0.36, 0.33, 0.3], lambda t, k: m.g(skin, 0.45), 5)
            for i in range(3):
                m.box((1.9, 0, 8.2 + 0.85 * i), (3.4 - 0.2 * i, 1.6, 0.8), "terra", 0.5 + 0.04 * i, chamfer=0.1)
        else:
            for s in (-1, 1):
                m.tube([(s * 0.7, 0.6, 2.7), (s * 0.95, -0.9, 1.7), (s * 0.9, 0.3, 0)], [0.52, 0.42, 0.36], lambda t, k: m.g(skin, 0.42), 6)
            m.box((0, 0.4, 2.9), (1.9, 1.9, 1.3), cloth, 0.45, chamfer=0.2)
            m.at(ROT(48, "X"))
            m.box((0, 2.1, 3.4), (2.0, 1.2, 2.2), skin, 0.45, chamfer=0.2)
            m.at(Matrix())
            m.orb((0, -2.4, 4.7), 0.95, skin, 1)
            m.orb((0, -2.2, 5.05), 0.92, "coal", 0, u=0.4)
            for s in (-1, 1):
                m.tube([(s * 1.0, -1.4, 4.1), (s * 1.2, -2.6, 2.8), (s * 0.7, -3.4, 1.7)], [0.34, 0.3, 0.28], lambda t, k: m.g(skin, 0.45), 5)
            m.box((0, -3.6, 0.9), (2.8, 1.6, 1.2), "terra", 0.5, chamfer=0.1)
    return f


# ---- the city behind it -------------------------------------------------------------------------------------------------------

def city(glow, seed=7, w=300):
    def f(m):
        g = random.Random(seed)
        for q in range(3):
            y, x = 26 * q, -w / 2 + 9 * q
            while x < w / 2:
                a, h = g.uniform(14, 26), g.uniform(20, 38) + 13 * q
                c = x + a / 2
                lit = [(g.uniform(-a / 2 + 2, a / 2 - 2), g.uniform(h * 0.35, h * 0.9), g.random() < 0.7) for _ in range(5)]
                if glow:
                    for i, j, on in lit:
                        if on:
                            m.box((c + i, y - 8.2, j), (1.6, 0.4, 2.6), "sun", 0.55)
                else:
                    m.box((c, y, h / 2), (a, 16, h), "terra" if g.random() < 0.6 else "sand", 0.32 + 0.1 * g.random())
                    m.box((c, y, h + 0.7), (a + 1.4, 17.4, 1.4), "sand", 0.42)
                    if g.random() < 0.4:
                        m.box((c - a * 0.2, y + 2, h + 5), (a * 0.45, 9, 8), "terra", 0.4)
                        m.box((c - a * 0.2, y + 2, h + 9.4), (a * 0.5, 10, 0.9), "lapis", 0.45)
                x += a + g.uniform(1, 5)
    return f


def big_tower(m):  # the stepped temple of the city, 190 wide, 150 high
    z = 0
    for i, (w, h) in enumerate(((190, 34), (150, 32), (112, 30), (74, 28), (38, 26))):
        m.box((0, 0, z + h / 2), (w, w, h), "terra" if i < 4 else "lapis", 0.34 + 0.03 * i)
        m.box((0, 0, z + h - 1), (w * 1.02, w * 1.02, 3), "gold" if i == 4 else "sand", 0.45)
        if i < 4:
            m.box((0, 0, z + h - 6), (w * 1.008, w * 1.008, 5), "lapis", 0.38)
            for k in range(9):
                x = -w * 0.42 + w * 0.84 * k / 8
                m.box((x, -w / 2 - 0.8, z + h * 0.4), (w * 0.05, 2.4, h * 0.74), "terra", 0.46)
        z += h
    for i in range(26):
        m.box((0, -128 + 4.6 * i, 2 + 4.4 * i), (22, 6, 5), "sand", 0.36 + 0.05 * (i % 2))
    for s in (-1, 1):
        for i in range(13):
            m.box((s * 13, -126 + 9.2 * i, 6 + 8.8 * i), (4, 9.4, 9), "terra", 0.44)
    m.box((0, -19.6, z - 15), (9, 1.4, 16), "dark", 0.3)


def big_tower_fire(m):
    m.box((0, -20.6, 135), (6, 0.6, 14), "sun", 0.6)
    for s in (-1, 1):
        for i in range(5):
            m.flame((s * 13, -128 + 23 * i, 9 + 22 * i), 7, 3.6, 0.16, ("sun", "fire"), lo=0.45)
        for i, (w, z) in enumerate(((150, 34), (112, 66), (74, 96))):
            m.flame((s * w * 0.62, -w * 0.62, z), 10, 5, 0.16, ("sun", "fire"), lo=0.45)


# ---- what the bull is made of ------------------------------------------------------------------------------------------------

def shards(seed, n=22, r=16):
    def f(m):
        g = random.Random(seed)
        for i in range(n):
            d = V((g.gauss(0, 1), g.gauss(0, 1), g.gauss(0, 1))).normalized() * r * g.uniform(0.25, 1)
            s = g.uniform(1.6, 5.0)
            m.at(MOVE(*d) @ ROT(g.uniform(0, 360), "Z") @ ROT(g.uniform(0, 360), "X"))
            if i % 6 == 5:
                m.star(8, s * 0.7, s * 0.28, s * 0.4, "gold", "sun")
            else:
                m.plate([(-s, -0.3 * s), (0.1 * s, -0.8 * s), (0.9 * s, 0.1 * s), (0.2 * s, 0.9 * s)], s * 0.5, "lapis" if i % 3 else "navy", 0.4, "blue" if i % 4 == 0 else None, 0.45)
        m.at(Matrix())
    return f


def sky_stars(seed, w=600, h=240, n=70):  # Neon; a flat field of stars facing -Y, middle of its foot at the origin
    def f(m):
        g = random.Random(seed)
        for i in range(n):
            x, z, s = g.uniform(-w / 2, w / 2), h * g.random() ** 0.8, g.choice((0.8, 0.8, 1.1, 1.5, 2.4))
            m.plate([(x - s, z), (x, z - s), (x + s, z), (x, z + s)], 0.6, "white", 0.5, None, 0.8, y=0)
    return f


def bull_stars(m):  # Neon; the bull as he stands in the sky afterwards: 120 wide, 80 high, stars and thin lines
    P = {"nose": (-58, 34), "brow": (-46, 50), "hornA": (-60, 68), "hornB": (-34, 74), "neck": (-26, 50), "hump": (-8, 60), "back": (24, 52), "rump": (46, 46), "tail": (60, 26), "hipA": (42, 26), "footA": (52, 0),
         "hipB": (30, 24), "footB": (22, 2), "belly": (0, 28), "chest": (-20, 28), "footC": (-34, 6), "footD": (-12, 0)}
    for a, b in (("nose", "brow"), ("brow", "hornA"), ("brow", "hornB"), ("brow", "neck"), ("neck", "hump"), ("hump", "back"), ("back", "rump"), ("rump", "tail"), ("rump", "hipA"), ("hipA", "footA"), ("hipA", "hipB"), ("hipB", "footB"),
                 ("hipB", "belly"), ("belly", "chest"), ("chest", "footC"), ("chest", "footD"), ("chest", "neck"), ("nose", "chest")):
        p, q = V((P[a][0], 0, P[a][1])), V((P[b][0], 0, P[b][1]))
        d = (q - p).normalized() * 3
        m.tube([p + d, q - d], [0.2, 0.2], lambda t, k: m.g("ice", 0.6), 4)
    for i, (x, z) in enumerate(P.values()):
        s = (2.6, 1.8, 2.2)[i % 3]
        m.star(4, s, s * 0.36, 0.8, "white", None, c=(x, z), u=0.8)


def pebbles(seed):
    def f(m):
        g = random.Random(seed)
        for i in range(9):
            m.chunk((g.uniform(-7, 7), g.uniform(-4, 4), 0.2), g.uniform(0.2, 0.55), "sand" if i % 2 else "terra", i + seed, 0.42)
    return f


def rubble(m):
    g = random.Random(12)
    for i in range(14):
        a, q = g.uniform(0, 6.28), g.uniform(1, 9)
        m.at(MOVE(q * math.cos(a), q * math.sin(a), 0.8) @ ROT(g.uniform(0, 180), "Z") @ ROT(g.choice((0, 0, 24, 70)), "X"))
        m.box((0, 0, 0), (4.0, 2.6, 1.6), "terra", 0.36 + 0.14 * g.random(), chamfer=0.14)
    m.at(Matrix())


PROPS = {
    "UrkBrick": lambda m: _brick(m, True), "UrkBrickRaw": lambda m: _brick(m, False), "UrkPrint": brick_print,
    "UrkReeds": reeds, "UrkReedsB": lambda m: reeds(m, 11, 10, 6, 8), "UrkGround": ground, "UrkHills": hills, "UrkHillsB": lambda m: hills(m, 11, 420, 44), "UrkPalm": date_palm,
    "UrkCamp": camp, "UrkShelter": shelter, "UrkLamp": lamp, "UrkLampGlow": lamp_fire, "UrkTorch": torch, "UrkTorchGlow": torch_fire, "UrkRoad": road,
    **{f"UrkBay{t}": bay(t) for t in (1, 2, 3, 4)}, "UrkBayTop": teeth, "UrkBayPrints": lambda m: prints(m, y=-9.75), "UrkBayPrintsB": lambda m: prints(m, y=-9.75, seed=23),
    **{f"UrkTower{t}": tower(t) for t in (1, 2, 3, 4, 5)}, "UrkTowerTop": tower_top, "UrkTowerGlow": tower_fire, "UrkTowerPrints": lambda m: prints(m, 19, 6, 84, -13.4, 26, 31),
    **{f"UrkGate{t}": gate(t) for t in (1, 2, 3, 4)}, "UrkGateTop": lambda m: teeth(m, 44), "UrkGatePrints": lambda m: prints(m, 44, 4, 44, -8.4, 26, 17, gap=(13, 46)),
    "UrkDoorL": door(1), "UrkDoorR": door(-1), "UrkBanner": banner, "UrkScaffold": scaffold, "UrkWorkerA": worker(0), "UrkWorkerB": worker(1),
    "UrkCity": city(False), "UrkCityGlow": city(True), "UrkTemple": big_tower, "UrkTempleGlow": big_tower_fire,
    "UrkShardsA": shards(1), "UrkShardsB": shards(2), "UrkStars": sky_stars(3), "UrkBullStars": bull_stars, "UrkPebbles": pebbles(1), "UrkPebblesB": pebbles(2), "UrkRubble": rubble,
}
