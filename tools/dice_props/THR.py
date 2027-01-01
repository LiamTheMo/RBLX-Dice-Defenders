"""Set of the film S08 "The King Stands Up" (docs/DROP_CUTSCENES.md): a throne of gold on a tower of dark red stone, his cup, an army of shadow with red
eyes, the giant of black stone in its joints, the red spiral that splits ground and sky. The king is 13 high; he looks to -Y, the army comes from there."""
from .GIL import blade
from .kit import MOVE, ROT, V, Matrix, math


def throne(m):  # the seat is 3.5 high, 3 deep, its back a sun of blades; his feet stand on z = 0
    m.box((0, 1.1, 1.55), (6.6, 5.2, 3.1), "brass", 0.5, chamfer=0.08)
    m.box((0, -1.55, 1.5), (5.2, 0.4, 2.0), "crimson", 0.45, chamfer=0.1)
    m.box((0, 0.7, 3.3), (4.7, 4.4, 0.5), "crimson", 0.55, chamfer=0.3)
    for s in (-1, 1):  # arms: a block, a cushion, a flame that rolls over in front
        m.box((s * 3.05, 0.9, 4.4), (1.1, 4.8, 2.4), "brass", 0.55, chamfer=0.12)
        m.box((s * 3.05, 0.7, 5.72), (0.9, 4.2, 0.36), "crimson", 0.6, chamfer=0.3)
        m.tube([(s * 3.05, -1.4, 3.2), (s * 3.05, -2.3, 4.1), (s * 3.05, -2.2, 5.3), (s * 3.05, -1.4, 5.8)], [0.36, 0.52, 0.56, 0.42], lambda t, k: m.g("sun", 0.35 + 0.1 * (k % 3)), 6)
        m.gem((s * 3.05, -2.62, 4.9), 0.3, 0.42, "crimson", u=0.62)
        m.box((s * 3.0, -1.6, 0.3), (1.5, 1.4, 0.6), "brass", 0.44, chamfer=0.14)
    m.plate([(-2.6, 3.2), (2.6, 3.2), (3.0, 9.0), (1.9, 12.2), (0, 13.4), (-1.9, 12.2), (-3.0, 9.0)], 1.2, "brass", 0.16, y=3.3)
    m.plate([(-1.9, 3.6), (1.9, 3.6), (2.2, 8.8), (1.4, 11.0), (0, 11.8), (-1.4, 11.0), (-2.2, 8.8)], 0.5, "crimson", 0.1, u=0.42, y=2.62)
    for i in range(11):  # the rays: long blades, the longest in the middle
        a = 90 - 74 + 148 * i / 10
        m.at(MOVE(0, 3.5, 9.4) @ ROT(90 - a, "Y"))
        L = 7.6 - 0.62 * abs(i - 5) - (1.3 if i % 2 else 0)
        blade(m, 2.0, L, 0.78, 0.3, 0.2)
    m.at(MOVE(0, 2.5, 9.4) @ ROT(90, "X"))
    m.hoop(1.5, 0.5, 0.4, "gold", 14, u=0.6)
    m.at(Matrix())
    m.gem((0, 2.3, 9.4), 0.62, 0.9, "crimson", 6, u=0.6)
    # his back is seen too: a red field, and on it his crown of flames
    m.plate([(-2.2, 3.4), (2.2, 3.4), (2.6, 9.0), (1.65, 11.6), (0, 12.7), (-1.65, 11.6), (-2.6, 9.0)], 0.7, "crimson", 0.1, u=0.34, y=3.95)
    for x, h in ((-1.4, 1.9), (-0.7, 2.7), (0, 3.6), (0.7, 2.7), (1.4, 1.9)):
        m.slab([(x - 0.36, 4.36, 6.9), (x + 0.36, 4.36, 6.9), (x * 1.32, 4.36, 6.9 + h)], 0.3, "gold", None, 0.5)
    m.slab([(-1.9, 4.36, 6.0), (1.9, 4.36, 6.0), (1.9, 4.36, 6.75), (-1.9, 4.36, 6.75)], 0.34, "gold", None, 0.46)


def tower(m):  # four storeys of dark red stone with gold edges, the stairs run down towards -Y; the top is z = 0, the foot z = -50
    for i, (w, d, z0, z1) in enumerate(((30, 24, -2.2, 0), (44, 36, -14, -2.2), (66, 54, -27, -14), (90, 74, -40, -27), (118, 98, -52, -40))):
        m.box((0, 3 + 0.9 * i, (z0 + z1) / 2 + 0.05), (w, d, z1 - z0), "wine", 0.46 - 0.03 * i, chamfer=0.02)
        m.box((0, 3 + 0.9 * i, z1 - 0.4), (w + 0.8, d + 0.8, 0.8), "gold", 0.4, chamfer=0.1)
        if i:
            for k in range(-3, 4):  # buttresses on the front and both sides
                if abs(k) > 0:
                    m.box((k * w / 7.4, 3 + 0.9 * i - d / 2 - 0.5, (z0 + z1) / 2 - 0.6), (w * 0.05, 1.6, z1 - z0 - 1.4), "wine", 0.62)
                for s in (-1, 1):
                    m.box((s * (w / 2 + 0.5), 3 + 0.9 * i + k * d / 7.4, (z0 + z1) / 2 - 0.6), (1.6, d * 0.05, z1 - z0 - 1.4), "wine", 0.62)
    n = 40  # the stairs: a carpet in the middle, a golden wall on both sides
    top, foot = V((0, -9, 0)), V((0, -68, -51))
    for i in range(n):
        p = top.lerp(foot, (i + 0.5) / n)
        m.box((0, p.y, p.z - 1.6), (13, 1.8, 2.4), "wine", 0.62 if i % 2 else 0.52)
        m.box((0, p.y - 0.05, p.z - 1.5), (6.4, 1.86, 2.44), "crimson", 0.5 if i % 2 else 0.4)
    for s in (-1, 1):
        a, b = V((s * 7.4, -8, 0.2)), V((s * 7.4, -69, -50.6))
        m.slab([a + V((0, 0, 1.5)), b + V((0, 0, 1.5)), b - V((0, 0, 4)), a - V((0, 0, 4))], 1.7, "gold", None, 0.42)
    for s in (-1, 1):  # where the bowls stand
        m.box((s * 12.2, -6.2, 0.7), (3.4, 3.4, 1.4), "gold", 0.42, chamfer=0.1)


def cup(m):  # 1.9 high, held at its stem; its foot at z = 0
    m.lathe([(0, 1.62, "wine"), (0.5, 1.7, "wine"), (0.62, 1.95, "sun"), (0.72, 1.95, "gold"), (0.72, 1.62, "crimson"), (0.68, 1.22, "gold"), (0.5, 0.92, "gold"), (0.16, 0.8, "gold"), (0.13, 0.62, "sun"), (0.26, 0.5, "sun"), (0.13, 0.38, "gold"),
             (0.16, 0.2, "gold"), (0.52, 0.1, "gold"), (0.56, 0.0, "gold"), (0, 0.0, "gold")], 12, u=0.55)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        m.gem((0.73 * math.cos(a), 0.73 * math.sin(a), 1.42), 0.1, 0.15, "sun" if i % 2 else "crimson", u=0.7)


def flagpole(m):  # 21 high
    m.tube([(0, 0, 0), (0, 0, 20)], [0.24, 0.2], lambda t, k: m.g("gold", 0.36 + 0.1 * (k % 3)), 6)
    m.tube([(-2.9, 0, 18.4), (0, 0, 18.8), (2.9, 0, 18.4)], [0.12, 0.2, 0.12], lambda t, k: m.g("gold", 0.42 + 0.1 * (k % 2)), 5)
    m.box((0, 0, 0.4), (1.6, 1.6, 0.8), "gold", 0.4, chamfer=0.14)
    m.at(MOVE(0, 0, 19.6))
    blade(m, 0, 3.0, 0.9, 0.3)
    m.at(Matrix())


def flag(m, w=5.0, h=13.0):  # hangs from z = 0
    m.ribbon([(0, 0, 0), (0, -0.3, -h * 0.3), (0, 0.25, -h * 0.62), (0, -0.1, -h * 0.86), (0, 0, -h)], [w, w, w * 0.96, w * 0.86, 0], (0, -1, 0), 0.3, ("crimson", "crimson"), 0.62, 0.3)
    for y in (-0.42, 0.34):
        for i in range(5):  # his crown
            x = -1.2 + 0.6 * i
            hh = (1.0, 1.4, 1.8, 1.4, 1.0)[i]
            m.slab([(x - 0.3, y, -5.6), (x + 0.3, y, -5.6), (x + 0.42, y, -5.6 + hh)], 0.16, "gold", None, 0.55)
        m.slab([(-1.6, y, -6.5), (1.6, y, -6.5), (1.6, y, -5.8), (-1.6, y, -5.8)], 0.18, "gold", None, 0.5)


def bowl(m):
    m.lathe([(0, 1.9, "wine"), (1.5, 2.1, "sun"), (1.75, 2.3, "gold"), (1.85, 1.9, "gold"), (1.3, 0.9, "gold"), (0.4, 0.5, "gold"), (0.8, 0.0, "gold"), (0, 0, "gold")], 12, u=0.5)


def bowl_fire(m):
    for i, (x, y, h, w) in enumerate(((0, 0, 4.2, 1.9), (-0.7, -0.3, 2.8, 1.3), (0.75, 0.1, 3.0, 1.3), (0.1, -0.7, 2.2, 1.1))):
        m.flame((x, y, 1.9), h, w, 0.25 if i % 2 else -0.25, ("sun", "sun"))


# The army -----------------------------------------------------------------------------------------------------------------------------------------------------

def spots(nx, ny, dx, dy):
    for i in range(nx):
        for j in range(ny):
            k = i * 7 + j * 13
            yield (i - (nx - 1) / 2 + 0.24 * math.sin(k * 2.1)) * dx, (j - (ny - 1) / 2 + 0.24 * math.sin(k * 3.3)) * dy, k


def soldier(m, x, y, k):  # 6.4 high with its helmet
    s = 0.94 + 0.12 * abs(math.sin(k))
    m.at(MOVE(x, y, 0) @ ROT(7 * math.sin(k * 1.7), "Z") @ Matrix.Scale(s, 4))
    m.tube([(0, 0, 0), (0, 0, 2.2), (0, 0, 4.0)], [1.15, 0.72, 0.95], lambda t, q: m.g("dark", 0.3 + 0.5 * t + 0.08 * (q % 2)), 6)
    m.box((0, 0, 3.9), (2.5, 1.1, 0.7), "coal", 0.75)
    m.orb((0, -0.1, 4.95), 0.62, "coal", 0, (0.9, 1, 1.1), 0.45)
    m.spike((0, 0.05, 5.2), (0, 0.12, 1), 0.66, 1.5, (0, 0.2, 0), ("coal", "dark"), 5, 0.4)
    m.tube([(1.5, -0.5, 0), (1.5, -0.5, 7.4)], [0.09, 0.09], lambda t, q: m.g("coal", 0.6), 3)
    m.spike((1.5, -0.5, 7.2), (0, 0, 1), 0.26, 1.2, (0, 0, 0), ("iron", "iron"), 4, 0.5)
    m.slab([(-1.5 + 0.95 * math.cos(math.tau * a / 6), -0.95, 2.8 + 1.15 * math.sin(math.tau * a / 6)) for a in range(6)], 0.24, "wine", "iron", 0.35)


def rank(m):  # 5 x 3 men, 24 x 15
    for x, y, k in spots(5, 3, 4.8, 5.2):
        soldier(m, x, y, k)
    m.at(Matrix())


def rank_eyes(m):
    for x, y, k in spots(5, 3, 4.8, 5.2):
        s = 0.94 + 0.12 * abs(math.sin(k))
        m.at(MOVE(x, y, 0) @ ROT(7 * math.sin(k * 1.7), "Z") @ Matrix.Scale(s, 4))
        for q in (-0.24, 0.24):
            m.gem((q, -0.72, 5.0), 0.15, 0.13, "red", 4, u=0.7)
    m.at(Matrix())


def host(m):  # far away: 12 x 8 men, 96 x 56
    for x, y, k in spots(12, 8, 8.0, 7.0):
        m.tube([(x, y, 0), (x, y, 6.6)], [1.9, 0], lambda t, q: m.g("dark" if q % 2 else "coal", 0.3 + 0.4 * t), 4)
        m.tube([(x + 1.6, y, 2), (x + 1.6, y, 9.2)], [0.16, 0], lambda t, q: m.g("coal", 0.5 + 0.4 * t), 3)
    for x, y in ((-30, -8), (14, 12)):
        m.at(MOVE(x, y, 0))
        war_flag(m)
        m.at(Matrix())


def host_eyes(m):
    for x, y, k in spots(12, 8, 8.0, 7.0):
        if k % 3:
            m.gem((x, y - 1.1, 5.0), 0.34, 0.24, "red", 4, u=0.7)


def war_flag(m):  # torn, with one red mark
    base = m.m.copy()
    m.tube([(0, 0, 0), (0, 0, 16)], [0.16, 0.12], lambda t, k: m.g("coal", 0.6), 4)
    m.slab([(0.1, 0, 15.6), (5.2, 0, 14.8), (3.9, 0, 13.0), (5.6, 0, 11.4), (3.4, 0, 10.2), (0.1, 0, 10.8)], 0.2, "dark", None, 0.5)
    m.slab([(1.4, 0, 13.2), (2.2, 0, 14.4), (3.0, 0, 13.2), (2.2, 0, 11.8)], 0.32, "crimson", None, 0.55)
    m.spike((0, 0, 15.8), (0, 0, 1), 0.3, 1.8, (0, 0, 0), ("iron", "iron"), 4, 0.5)
    m.at(base)


# The giant: black stone with red cracks. The body stands on z = 0, 84 to its shoulders; arm and forearm start in their joint and point up -----------------------------

def rocks(m, path, r0, r1, n, seed, row=("coal", "basalt")):
    a, b = V(path[0]), V(path[1])
    for i in range(n):
        t = i / (n - 1)
        q = r0 + (r1 - r0) * t
        m.chunk(a.lerp(b, t) + V((math.sin(i * 2.2 + seed), math.cos(i * 1.7 + seed), 0)) * q * 0.16, q, row[(i + seed) % 2], i + seed, 0.42)


def giant(m):
    for s in (-1, 1):
        rocks(m, ((s * 11, 0, 5), (s * 8, 0, 36)), 9, 8, 4, 2 + s)
        m.chunk((s * 12, -4, 3), 9, "coal", 5 + s, 0.4)
        m.chunk((s * 21, 0, 77), 12.5, "basalt", 8 + s, 0.45)
        m.spike((s * 24, 1, 84), (s * 0.45, 0.1, 1), 4.6, 15, (s * 2, 0, 0), ("basalt", "coal"), 5, 0.3)
    m.chunk((0, 0, 42), 15, "coal", 3, 0.42)
    m.chunk((0, -1, 57), 17, "basalt", 4, 0.42)
    m.chunk((-7, -3, 71), 15, "coal", 6, 0.45)
    m.chunk((8, -3, 71), 15, "basalt", 7, 0.42)
    for i in range(5):
        m.spike((-12 + 6 * i, 9, 74 + 3 * (i % 2)), (0.1 * (i - 2), 0.75, 0.8), 3.4, 13, (0, 2, 0), ("coal", "basalt"), 5, 0.3)


def giant_glow(m):  # what burns inside
    for s, seed in ((-1, 0), (1, 2)):
        m.bolt([(s * 2, -19.5, 70), (s * 6, -20, 65), (s * 3, -20, 60), (s * 9, -19, 54), (s * 5, -17, 47)], 2.0, ("crimson", "red"), lo=0.6, hi=0.9)
        m.bolt([(s * 18, -13.5, 82), (s * 21, -14, 76), (s * 17, -14, 71)], 1.5, ("crimson", "red"), lo=0.6, hi=0.9)
    m.bolt([(0, -20, 74), (1.5, -20.5, 66), (-1.5, -20.5, 59), (1, -18.5, 50)], 2.6, ("red", "red"), lo=0.6, hi=0.9)


def giant_head(m):  # origin = the neck
    m.chunk((0, 0, 6), 9, "basalt", 11, 0.45)
    m.box((0, -6.6, 2.4), (10, 6, 5), "coal", 0.42, chamfer=0.2)
    m.box((0, -7.8, 10.4), (13, 4, 3.6), "coal", 0.5, chamfer=0.2)
    for i, (x, h) in enumerate(((-6.5, 13), (-2.2, 17), (2.4, 15), (6.8, 11))):
        m.spike((x, 0, 11), (0.09 * x / 2, 0.2, 1), 2.8, h, (0, 2, 0), ("coal", "basalt"), 5, 0.3)
    for i in range(4):
        m.spike((-3.6 + 2.4 * i, -9.4, 3.8), (0, -0.2, -1), 1.0, 3.4, (0, 0, 0), ("iron", "coal"), 4, 0.3)


def giant_eye(m):
    m.gem((0, -10.2, 7.4), 2.6, 1.6, "red", 6, u=0.75)


def giant_arm(m):  # 38 long
    rocks(m, ((0, 0, 3), (0, 0, 33)), 9, 7, 5, 1)


def giant_fore(m):  # 36 to the knuckles
    rocks(m, ((0, 0, 2), (0, 0, 22)), 7, 8.5, 4, 3)
    m.box((0, 0, 30), (15, 13, 11), "coal", 0.46, chamfer=0.22)
    for i in range(4):
        m.box((-5.6 + 3.75 * i, -5.4, 34), (3.4, 6.4, 7.4), "basalt", 0.44 + 0.04 * (i % 2), chamfer=0.24)
    m.box((8.4, -3, 28.5), (4, 5, 8), "coal", 0.5, chamfer=0.24)
    m.bolt([(2, -6.4, 6), (-2, -7.0, 12), (1.5, -7.2, 18), (-1, -6.6, 24)], 1.8, ("crimson", "red"), lo=0.6, hi=0.9)


def long_chain(m):  # 40 long from z = 0, links 3 studs
    m.chain([(0, 0, 0), (0, 0, 40)], "gold", 3.2, 0.36, 1.7)


# The one swing -----------------------------------------------------------------------------------------------------------------------------------------------

def drill(m, L=60.0, r=7.0, turns=1.0):  # a piece of the red spiral along z, fits onto itself
    for i in range(6):
        gold, n = i % 2, 14
        path = []
        for j in range(n + 1):
            a = math.tau * (i / 6 + turns * j / n)
            q = r * (0.72 if gold else 1.0)
            path.append((q * math.cos(a), q * math.sin(a), L * j / n))
        m.ribbon(path, [1.1 if gold else 4.4] * (n + 1), (0, 0, 1), 0.3, ("sun", "gold") if gold else ("crimson", "rust"), 0.55, 0.55)


def scar(m, L=260.0, w=22.0):  # a trench along Y, with what it threw up on both sides
    n = 13
    m.ribbon([(2.5 * math.sin(i * 1.9), L * (i / n - 0.5), 0.3) for i in range(n + 1)], [0] + [w * (0.72 + 0.28 * math.sin(i * 2.3)) for i in range(1, n)] + [0], (0, 0, 1), 0.05, ("coal", "coal"), 0.2, 0.2)
    for i in range(34):
        s = -1 if i % 2 else 1
        y = L * (0.94 * (i + 0.5) / 34 - 0.47)
        q = 2.2 + 2.6 * abs(math.sin(i * 1.7))
        m.at(MOVE(s * w * (0.46 + 0.1 * math.sin(i * 2.9)), y, q * 0.3) @ ROT(s * 34 + 20 * math.sin(i), "Y") @ ROT(40 * math.sin(i * 1.3), "Z"))
        m.box((0, 0, 0), (q * 1.1, q * 1.5, q * 1.5), "rust" if i % 3 else "wine", 0.34, chamfer=0.18)
    m.at(Matrix())


def scar_glow(m, L=236.0, w=7.0):
    n = 13
    m.ribbon([(2.5 * math.sin(i * 1.9), L * (i / n - 0.5), 0.75) for i in range(n + 1)], [0] + [w * (0.6 + 0.4 * math.sin(i * 1.3)) for i in range(1, n)] + [0], (0, 0, 1), 0.05, ("fire", "fire"), 0.4, 0.4)


def torn(L, w, n=34):  # the outline of the hole in the sky: (x, upper z, lower z), pointed at both ends, no two teeth alike
    rnd = lambda i, k: (math.sin(i * 12.99 + k * 78.23) * 43758.55) % 1
    out = []
    for i in range(n + 1):
        t = min(max((i + (0.75 * rnd(i, 1) if 0 < i < n else 0)) / (n + (0.4 if i < n else 0)), 0), 1)
        q = w / 2 * math.sin(math.pi * t) ** 0.8
        tooth = lambda k: q * (0.55 + 0.35 * rnd(i, k) + (0.9 * rnd(i, k + 5) if rnd(i, k + 9) > 0.66 else 0))
        lean = 0.3 * w * math.sin(t * 4.4 - 0.6)
        out.append((L * (t - 0.5), lean + tooth(2), lean - 0.85 * tooth(3)))
    return out


def rift(m, L=640.0, w=104.0):  # the hole in the sky, front to -Y: night, and pieces of the sky that broke off
    e = torn(L, w)
    for (x0, a0, b0), (x1, a1, b1) in zip(e, e[1:]):
        for y in (-1, 1):
            m.lit([(x0, y, b0), (x1, y, b1), (x1, y, a1), (x0, y, a0)], "navy", (0, y, 0), 0.3, 0.05)
    for i in range(30):
        x, a, b = e[2 + (i * 7) % (len(e) - 4)]
        up = 1 if i % 2 else -1
        z = (a if up > 0 else b) + up * (10 + 34 * abs(math.sin(i * 2.7)))
        q = 5 + 9 * abs(math.sin(i * 1.3))
        k = i * 1.1
        m.slab([(x + q * math.cos(k), -6, z + q * math.sin(k)), (x + 0.8 * q * math.cos(k + 2), -9, z + 0.8 * q * math.sin(k + 2)), (x + 0.6 * q * math.cos(k + 4), -3, z + 0.6 * q * math.sin(k + 4))], 1.6, "rust" if i % 3 else "crimson", None, 0.42)


def rift_stars(m, L=640.0, w=104.0):  # what glows: its edge and the stars in it
    e = torn(L, w)
    for i, ((x0, a0, b0), (x1, a1, b1)) in enumerate(zip(e, e[1:])):
        for p, q, up in (((x0, a0), (x1, a1), 1), ((x0, b0), (x1, b1), -1)):
            t0, t1 = 5.5 * math.sin(math.pi * i / (len(e) - 1)) + 0.6, 5.5 * math.sin(math.pi * (i + 1) / (len(e) - 1)) + 0.6
            m.lit([(p[0], -3, p[1]), (q[0], -3, q[1]), (q[0], -3, q[1] + up * t1), (p[0], -3, p[1] + up * t0)], "white", (0, -1, 0), 0.6, 0.05)
    for i in range(54):
        t = 0.08 + 0.84 * ((i * 0.618) % 1)
        x, a, b = e[round(t * (len(e) - 1))]
        m.star(4, 1.6 + 2.0 * abs(math.sin(i * 1.3)) ** 2, 0.5, 0.6, "white", None, c=(x + 9 * math.sin(i * 3.1), b + (a - b) * (0.2 + 0.6 * ((i * 0.37) % 1))), y=-5)


def stones(m, seed=1):  # what hops on the steps
    for i in range(4):
        m.chunk((0.9 * math.sin(i * 2.4 + seed), 0.7 * math.cos(i * 3.1 + seed), 0.16), 0.17 + 0.07 * (i % 2), "rust", i + seed, 0.42)


PROPS = {"ThrThrone": throne, "ThrTower": tower, "ThrCup": cup, "ThrPole": flagpole, "ThrFlag": flag, "ThrBowl": bowl, "ThrBowlFire": bowl_fire, "ThrRank": rank, "ThrRankEyes": rank_eyes, "ThrHost": host,
         "ThrHostEyes": host_eyes, "ThrWarFlag": war_flag, "ThrGiant": giant, "ThrGiantGlow": giant_glow, "ThrGiantHead": giant_head, "ThrGiantEye": giant_eye, "ThrGiantArm": giant_arm, "ThrGiantFore": giant_fore,
         "ThrLongChain": long_chain, "ThrDrill": drill, "ThrScar": scar, "ThrScarGlow": scar_glow, "ThrRift": rift, "ThrRiftStars": rift_stars, "ThrStones": stones, "ThrStonesB": lambda m: stones(m, 4)}
