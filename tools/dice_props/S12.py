"""S12 Tiamat, the first sea and the mother of dragons: teal sea glass, violet, gold horns, white foam. After her mockup sheet (_overhaul_v3/uruk/S12_die.png)."""
from .MRG import both, fangs, loft
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

SEA = ("teal", "sea")
LIGHT = ("cyan", "teal")
GOLD = lambda t, k: ("gold", 0.34 + 0.4 * t + 0.1 * (k % 3))
AXES = ((1, 0, 0), (0, 1, 0))
FRONT = V((0, -1, 0))


def body(m, path, radii, normal, row, n=8, u=0.5):
    """Round body along a path, lit facet by facet. row(i, j) = colour of ring i, facet j (0 = towards `normal`)."""
    path, N = [V(p) for p in path], V(normal).normalized()
    R = []
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        a = (N - d * N.dot(d)).normalized()
        b = d.cross(a)
        R.append([p + (a * math.cos(math.tau * j / n) + b * math.sin(math.tau * j / n)) * radii[i] for j in range(n)])
    for i in range(len(R) - 1):
        c = (path[i] + path[i + 1]) / 2
        for j in range(n):
            q = [R[i][j], R[i][(j + 1) % n], R[i + 1][(j + 1) % n], R[i + 1][j]]
            if radii[i + 1] < 1e-3:
                q = q[:3]
            elif radii[i] < 1e-3:
                q = [q[0], q[2], q[3]]
            m.lit(q, row(i, j), sum(q, V()) / len(q) - c, u)
    for i, s in ((0, -1), (len(R) - 1, 1)):
        if radii[i] > 1e-3:
            m.lit(R[i], row(min(i, len(R) - 2), 0), (path[i] - path[i - 1 if i else 1]), u)


def horn(m, P, r):
    m.tube(P, [r, r * 0.92, r * 0.62, 0] if len(P) == 4 else [r, r * 1.02, r * 0.85, r * 0.55, 0], lambda t, k: m.g(*GOLD(t, k)), 7)


def fin(m, p, d, L, w, side=(0, -1, 0), rows=("gold", "sun")):  # a golden fin that sweeps back
    p, d, s = V(p), V(d).normalized(), V(side)
    q = d.cross(s).normalized()
    m.ribbon([p - d * 0.2, p + d * L * 0.5 + q * L * 0.1, p + d * L + q * L * 0.5], [w, w * 0.8, 0], s, 0.4, rows, 0.35, 0.95)


def foam(m, pts, u=0.62):
    for i, (x, y, z, r) in enumerate(pts):
        m.chunk((x, y, z), r, "white", i * 1.7 + x, u)


def star(m, p, r):
    base = m.m.copy()
    m.at(base @ MOVE(*p))
    m.star(4, r, r * 0.26, r * 0.5, "sun", "gold", u=0.62)
    m.at(base)


def drops(m, n, r, z, seed=0.0, s=0.22):
    for i in range(n):
        a = math.tau * i / n + seed
        base = m.m.copy()
        m.at(base @ MOVE(r * math.cos(a), 0.4 * math.sin(i * 2.3), z + r * 0.7 * math.sin(a)) @ ROT(50 * math.sin(i * 3 + seed), "Y"))
        m.gem((0, 0, 0), s * (0.8 + 0.5 * (i % 2)), s * 2.2, "cyan" if i % 3 else "white", u=0.7)
        m.at(base)


def dragon(m, jaw=24, crown=False):
    """Her head, nose to -Y, neck joint at the origin, about 4.5 long: gold horns, white eyes."""
    b = m.m.copy()
    row = lambda i, j: "sea" if (i + j) % 3 == 2 else "teal"
    loft(m, [(0.9, -0.1, 0.8, 0.85, 0.75), (0.0, 0.1, 1.12, 1.0, 0.5), (-1.0, 0.12, 0.98, 0.82, 0.32), (-2.0, 0.0, 0.62, 0.5, 0.22), (-3.0, -0.02, 0.56, 0.44, 0.24), (-3.5, -0.1, 0.32, 0.26, 0.2)], row, 0.55)
    fangs(m, [(0.42, -3.1, -0.15, -0.75), (0.5, -2.4, -0.15, -0.45), (0.62, -1.7, -0.15, -0.4)], "white", 0.17)
    m.at(b @ MOVE(0, 0.2, -0.2) @ ROT(jaw, "X"))
    loft(m, [(0.2, -0.3, 0.85, 0.3, 0.42), (-1.4, -0.36, 0.6, 0.14, 0.32), (-2.8, -0.3, 0.42, 0.12, 0.26), (-3.3, -0.2, 0.2, 0.12, 0.16)], lambda i, j: "purple" if j > 2 else "sea", 0.5)
    fangs(m, [(0.32, -2.9, -0.2, 0.6), (0.44, -2.0, -0.25, 0.4)], "white", 0.15)
    m.at(b)
    m.gem((0, -0.9, -0.55), 0.55, 0.5, "cyan", 6, u=0.75)

    def side(q):
        q.slab([(0.66, -1.75, 0.42), (1.05, -0.75, 0.62), (1.08, -0.65, 0.36), (0.8, -1.5, 0.24)], 0.2, "white", None, 0.85, 0.15)
        q.slab([(0.5, -1.95, 0.62), (1.1, -0.45, 1.12), (1.12, -0.45, 0.76), (0.66, -1.8, 0.48)], 0.3, "teal", None, 0.42)
        horn(q, [(0.5, 0.1, 0.75), (0.95, 0.75, 1.5), (1.5, 1.6, 2.0), (1.6, 2.4, 2.9), (1.2, 2.9, 3.8)], 0.36)
        q.ribbon([(0.85, 0.3, 0.1), (1.6, 1.0, 0.25), (2.1, 2.2, 0.75)], [0.9, 0.8, 0], (0.4, 0, 1), 0.3, ("gold", "sun"), 0.4, 0.95)
        for i in range(3):
            q.spike((0.8, 0.3, -0.35 + 0.42 * i), V((0.55, 1, -0.35 + 0.3 * i)).normalized(), 0.3, 1.9 - 0.25 * i, (0, 0, 0.15), SEA, 4, 0.4)
        if crown:
            horn(q, [(0.95, 0.0, 0.5), (1.9, 0.35, 1.2), (2.7, 0.7, 2.3), (2.6, 0.7, 3.5)], 0.32)
            horn(q, [(0.3, -1.9, 0.4), (0.38, -1.75, 0.8), (0.4, -1.4, 1.2), (0.36, -1.05, 1.4)], 0.17)
    both(m, side)
    if crown:
        horn(m, [(0, -0.5, 0.75), (0, -0.2, 1.7), (0, 0.5, 2.7), (0, 1.4, 3.2)], 0.4)
    m.at(b)


def horns(m):  # the die's own golden horns: two beside it, one behind
    for s in (-1, 1):
        m.tube([(s * 1.85, 0, 1.0), (s * 2.75, 0, 1.05), (s * 3.45, -0.1, 1.75), (s * 3.45, -0.2, 2.85), (s * 2.95, -0.25, 3.7)], [0.62, 0.62, 0.52, 0.32, 0], lambda t, k: m.g(*GOLD(t, k)), 7)
    m.tube([(0, 1.8, 1.7), (0, 2.5, 2.3), (0, 2.6, 3.1), (0.15, 2.2, 3.8)], [0.5, 0.48, 0.32, 0], lambda t, k: m.g(*GOLD(t, k)), 7)


def stream(m):  # star-water winds once round the die, low in front, high behind; turns with the clip
    n, P, W = 22, [], []
    for i in range(n + 1):
        t = i / n
        a = math.radians(-150 + 350 * t)
        r = 3.55 + 0.35 * math.sin(t * math.tau)
        P.append((r * math.cos(a), r * math.sin(a), -1.35 + 0.4 * math.sin(t * math.tau * 1.5) + 3.1 * t * t))
        W.append(0 if i in (0, n) else 0.62 * min(1, 5 * t, 4 * (1 - t)))
    m.tube(P, W, lambda t, k: m.g("cyan" if k in (0, 3) else "teal", 0.3 + 0.35 * math.sin(math.pi * t) + 0.12 * (k % 2)), flat=((0.25, 0, 1), 0.42))
    for i in (6, 17):
        x, y, z = P[i]
        star(m, (x * 1.06, y * 1.06, z + 0.75), 0.72)


def foot(m):  # small crests and foam lie round its foot
    for a, k in ((-62, 1.15), (-118, 0.95), (8, 0.8), (172, 0.8), (70, 0.9), (118, 0.75)):
        m.at(ROT(a, "Z") @ MOVE(3.0, 0, 0) @ ROT(-20, "Z") @ Matrix.Scale(k, 4))
        m.ribbon([(-0.2, -1.5, 0.05), (0.35, -0.6, 0.35), (0.55, 0.4, 0.75), (0.2, 1.2, 0.5)], [0.35, 1.0, 1.0, 0], (0.5, 0, 1), 0.8, SEA, 0.35, 0.95)
        foam(m, [(0.35, 0.85, 0.75, 0.42), (0.75, 0.3, 0.45, 0.34), (0.85, -0.45, 0.2, 0.3), (-0.05, 1.35, 0.4, 0.28)])
    m.at(Matrix())


OUT = [(-2.6, 0), (-4.1, 1.5), (-4.6, 3.2), (-4.2, 5.0), (-2.9, 6.5), (-1.0, 7.3), (1.1, 7.2), (2.8, 6.3), (3.7, 4.9)]
INN = [(4.4, 0), (1.9, 0.55), (0.1, 1.7), (-0.95, 3.1), (-1.05, 4.5), (-0.3, 5.5), (0.9, 5.9), (2.3, 5.7), (3.7, 4.9)]
STRIPE = ((0.0, 0.1), (0.3, 1.0), (0.62, 0.62), (1.0, 0.1))  # across the glass, how far it swells


def wave(m, deep=2.2):  # one tall breaking wave seen from its side, curls to +X, foot at z = 0
    n = len(OUT)

    def pt(j, q, s):
        t, k = STRIPE[q]
        x, z = OUT[j][0] + (INN[j][0] - OUT[j][0]) * t, OUT[j][1] + (INN[j][1] - OUT[j][1]) * t
        d = deep * (1 - 0.62 * (j / (n - 1)) ** 1.6) * k
        return V((x + 0.12 * math.sin(j * 2.1 + q), s * d, z))
    for s in (-1, 1):
        for j in range(n - 1):
            for q in range(3):
                f = [pt(j, q, s), pt(j, q + 1, s), pt(j + 1, q + 1, s), pt(j + 1, q, s)]
                m.lit(f if j < n - 2 else f[:3] if q == 0 else f, ("sea", "teal", "cyan" if j % 2 else "teal")[q], (0.2 * (1 - q), s, 0.3), 0.5 + 0.03 * j - 0.06 * (q == 0), 0.36)
    for j in range(n - 1):
        for q, o in ((0, -1), (3, 1)):
            f = [pt(j, q, -1), pt(j, q, 1), pt(j + 1, q, 1), pt(j + 1, q, -1)]
            c = (V((OUT[j][0], 0, OUT[j][1])) + V((INN[j][0], 0, INN[j][1]))) / 2
            m.lit(f, "sea" if o < 0 else "cyan", sum(f, V()) / 4 - c, 0.5)
    m.lit([pt(0, 0, -1), pt(0, 1, -1), pt(0, 2, -1), pt(0, 3, -1), pt(0, 3, 1), pt(0, 2, 1), pt(0, 1, 1), pt(0, 0, 1)], "sea", (0, 0, -1), 0.3)
    m.ribbon([(-4.5, 0, 1.6), (-5.0, 0, 3.2), (-4.6, 0, 5.2), (-3.2, 0, 6.9), (-1.3, 0, 7.7)], [0, 1.3, 1.7, 1.5, 0], (0, 0, 1), 0.7, ("gold", "sun"), 0.4, 0.95, side=(0, 1, 0))
    top = []
    for i, (x, z, r) in enumerate(((-1.8, 7.1, 0.75), (-0.6, 7.5, 0.95), (0.7, 7.45, 1.0), (1.9, 7.0, 1.0), (2.9, 6.2, 0.9), (3.6, 5.2, 0.75), (3.9, 4.2, 0.5))):
        for y in (-0.95, 0.0, 0.95):
            top.append((x + 0.25 * math.sin(i * 3 + y * 2), y * (1.15 - 0.08 * i) + 0.15 * math.sin(i), z + 0.2 * math.cos(i * 2 + y), r * (0.92 - 0.12 * abs(y))))
    foam(m, top)
    foam(m, [(-3.4, -2.1, 0.4, 0.85), (-2.0, -2.5, 0.3, 0.7), (-4.3, -1.1, 0.5, 0.8), (-0.5, -2.3, 0.25, 0.55), (0.9, -2.0, 0.2, 0.42), (-3.6, 2.0, 0.4, 0.8), (-1.6, 2.3, 0.3, 0.65), (-4.7, 0.4, 0.4, 0.7)])
    for y, L in ((-1.6, 7.4), (0.0, 8.0), (1.5, 7.2)):  # tongues of water run ahead
        m.ribbon([(1.0, y, 0.25), (3.6, y * 1.15, 0.3), (L, y * 1.35, 0.1)], [0.6, 1.2, 0], (0, 0, 1), 0.4, LIGHT, 0.45, 1.0)
    for x, y, z in ((4.6, -0.6, 3.2), (5.2, 0.4, 5.6), (4.9, -0.3, 6.7), (5.8, 0.2, 4.4)):
        m.gem((x, y, z), 0.2, 0.5, "cyan", u=0.75)


def pool(m):  # a round whirlpool of star-water opens in the floor, radius 5.4
    m.lathe([(0, 0.02, "navy"), (1.7, 0.06, "sea"), (4.9, 0.1, "sea"), (5.2, 0.0, "sea"), (0, -0.06, "navy")], 22, u=0.5, k=0.25)
    for r, n, w, rows, z in ((5.0, 3, 0.95, SEA, 0.22), (3.9, 3, 0.85, LIGHT, 0.2), (2.8, 2, 0.75, SEA, 0.16), (1.8, 2, 0.55, LIGHT, 0.14)):
        for i in range(n):
            a = 360 * i / n + r * 40
            m.arc(r, a, a + 310 / n, w, rows, 0.25, 12, AXES, (0, 0, z), -0.5, peak=0.62, lo=0.35, hi=1.0)
    for a in (195, 300, 40):
        m.arc(5.45, a, a + 58, 0.6, ("gold", "sun"), 0.4, 8, AXES, (0, 0, 0.25), lo=0.4, hi=0.95)


def jet(m):  # water shoots up out of its middle
    for i in range(12):
        a = math.tau * i / 12
        k = i % 3
        d = V((0.42 * math.cos(a), 0.42 * math.sin(a), 1)).normalized()
        m.spike((0.75 * math.cos(a), 0.75 * math.sin(a), 0), d, 0.5, (3.6, 2.4, 4.6)[k], (0, 0, -0.3), (("cyan", "teal"), ("teal", "sea"), ("white", "cyan"))[k], 4, 0.35)


def ring(m):  # a slim sea dragon bites its own tail: upright ring in the front plane, radius 4.6
    R, n = 4.6, 26
    P = [V((R * math.cos(math.radians(112 - 318 * i / n)), 0, R * math.sin(math.radians(112 - 318 * i / n)))) for i in range(n + 1)]
    W = [0.72 + 0.28 * math.sin(math.pi * min(1, 2.2 * i / n)) if i < n * 0.45 else max(0, 1.0 * (1 - i / n) / 0.55) for i in range(n + 1)]
    W[-1] = 0
    body(m, P, W, FRONT, lambda i, j: "sea" if j in (1, 2, 3) and i % 2 == 0 else ("cyan" if j in (6, 7) and i % 3 else "teal"), 8, 0.54)
    for i, L in ((2, 1.5), (5, 1.9), (8, 1.9), (11, 1.6), (15, 1.2), (19, 0.9)):
        d = P[i].normalized()
        t = (P[i + 1] - P[i - 1]).normalized()
        m.ribbon([P[i] + d * W[i] * 0.7 - t * 0.5, P[i] + d * (W[i] + L * 0.45) + t * 0.3, P[i] + d * (W[i] + L) + t * 1.35], [1.25, 0.95, 0], (0, -1, 0), 0.45, ("gold", "sun"), 0.4, 0.95)
    a = math.radians(118)  # the head looks back along the ring, down to its tail
    m.at(MOVE(R * math.cos(a), 0, R * math.sin(a)) @ ROT(-34, "Y") @ ROT(90, "Z").inverted() @ ROT(6, "X") @ Matrix.Scale(0.82, 4))
    dragon(m, 26)
    m.at(Matrix())
    foam(m, [(-1.9, -0.7, -4.7, 0.75), (-0.8, -0.9, -5.0, 0.65), (0.5, -0.8, -5.0, 0.6), (1.7, -0.7, -4.7, 0.75), (2.7, -0.3, -4.2, 0.6), (-2.8, -0.3, -4.2, 0.6)])


def big_star(m):  # her golden star
    m.star(4, 2.3, 0.5, 0.9, "sun", "gold", u=0.6)
    m.star(4, 0.95, 0.34, 1.2, "white", "sun", turn=45, u=0.7)


def fang(m):  # the shot, tip to -Y: a gold barb with a tail of aqua glass
    m.tube([(0, -2.5, 0), (0, -1.3, 0), (0, -0.7, 0), (0, -0.3, 0)], [0, 0.42, 0.8, 0.2], lambda t, k: m.g("sun" if k % 2 else "gold", 0.45 + 0.4 * (1 - t)), 4)
    for s in (-1, 1):
        m.ribbon([(s * 0.3, -1.2, 0), (s * 0.95, -0.45, 0), (s * 1.35, 0.7, 0)], [0.4, 0.62, 0], (0, 0, 1), 0.5, ("gold", "sun"), 0.5, 0.95)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        L = (4.6, 3.0, 3.8)[i % 3]
        m.ribbon([(0.25 * c, -0.6, 0.25 * s), (0.62 * c, 0.6, 0.55 * s), (0.5 * c, L * 0.6, 0.42 * s), (0.75 * c, L, 0.6 * s)], [0.3, 0.8, 0.55, 0], (c, 0, s), 0.6, LIGHT if i % 2 else SEA, 0.95, 0.4)


ZIG = lambda i: 0.62 if i % 2 else -0.42  # the broken rim


def egg(top):  # half of a violet dragon egg with gold bands: bottom stands on z = 0, top sits rim down at z = 0
    def d(m):
        n = 12
        prof = [(1.35, 3.35), (2.1, 2.45), (2.55, 1.2)] if top else [(1.25, 0.05), (2.25, 1.0), (2.75, 2.4)]
        pole, rim, r1 = (4.0, 0.0, 2.6) if top else (-0.1, 3.4, 2.7)
        A = [math.tau * i / n for i in range(n)]
        P = lambda i, r, z: V((r * math.cos(A[i % n]), r * math.sin(A[i % n]), z))
        up = 1 if top else -1
        edge = [P(i, r1, rim + ZIG(i)) for i in range(n)]
        mid = V((0, 0, 1.5))
        for i in range(n):
            j = (i + 1) % n
            m.lit([P(i, *prof[0]), P(j, *prof[0]), V((0, 0, pole))], "purple", (0, 0, up), 0.5)
            for k, (a, b) in enumerate(zip(prof, prof[1:])):
                m.lit([P(i, *a), P(j, *a), P(j, *b), P(i, *b)], "violet" if (i + k) % 4 == 0 else "purple", P(i, *a) + P(j, *b) - mid * 2, 0.5)
            a = prof[-1]
            m.lit([P(i, *a), P(j, *a), edge[j], edge[i]], "purple", P(i, a[0], 0) + P(j, a[0], 0), 0.52)
            q = [V((e.x * 0.84, e.y * 0.84, e.z)) for e in (edge[i], edge[j])]
            m.lit([edge[i], edge[j], q[1], q[0]], "gold", (0, 0, -up), 0.7)
            m.lit([q[0], q[1], P(j, prof[0][0] * 0.8, prof[0][1] - 0.25 * up), P(i, prof[0][0] * 0.8, prof[0][1] - 0.25 * up)], "sun", -(q[0] + q[1]) + V((0, 0, 1)), 0.75, 0.2)
            m.lit([P(i, prof[0][0] * 0.8, prof[0][1] - 0.25 * up), P(j, prof[0][0] * 0.8, prof[0][1] - 0.25 * up), V((0, 0, prof[0][1] - 0.2 * up))], "yellow", (0, 0, -up), 0.8, 0.15)
        z = prof[1][1] + 0.3 * -up

        def width(h):  # the egg's radius at height h
            q = sorted([(b, a) for a, b in prof] + [(rim, r1)])
            for (h0, w0), (h1, w1) in zip(q, q[1:]):
                if h <= h1:
                    return w0 + (w1 - w0) * (h - h0) / (h1 - h0)
            return q[-1][1]
        band = [P(i, width(z + 0.42 * (1 if i % 2 else -1)), z + 0.42 * (1 if i % 2 else -1)) for i in range(n)]
        for i in range(n):
            a, b = band[i], band[(i + 1) % n]
            o = V((a.x + b.x, a.y + b.y, 0)).normalized()
            m.slab([a + V((0, 0, 0.28)), b + V((0, 0, 0.28)), b - V((0, 0, 0.28)), a - V((0, 0, 0.28))], 0.4, "gold", None, 0.55)
            m.gem(edge[i], 0.2, 0.32, "sun", u=0.6)
    return d


def drake(m):  # a small water dragon flies to -Y
    m.at(MOVE(0, -1.4, 0.2) @ Matrix.Scale(0.5, 4))
    dragon(m, 18)
    m.at(Matrix())
    P = [(0, -1.2, 0.2), (0, -0.2, 0.05), (0, 1.0, -0.15), (0.15, 2.3, 0.0), (-0.1, 3.7, 0.35), (0.1, 5.2, 0.1)]
    body(m, P, [0.36, 0.58, 0.62, 0.42, 0.22, 0], (0, 0, -1), lambda i, j: "purple" if j in (0, 7) else "teal" if (i + j) % 3 else "sea", 8, 0.55)

    def side(q):
        root, tip = V((0.45, -0.1, 0.35)), V((3.6, 0.9, 1.9))
        el = V((1.7, -0.5, 1.5))
        for a, b, r in ((root, el, 0.2), (el, tip, 0.16)):
            q.tube([a, (a + b) / 2, b], [r, r, r * 0.6], lambda t, k: q.g("gold", 0.45 + 0.12 * k), 5)
        fan = [tip, V((3.0, 2.0, 1.2)), V((1.9, 2.3, 0.8)), V((0.7, 1.9, 0.3))]
        for a, b in zip(fan, fan[1:]):
            q.slab([el, a, (a + b) / 2 + (el - (a + b) / 2) * 0.18, b], 0.12, "cyan", "teal", 0.55, 0.3)
        q.slab([root, el, fan[-1]], 0.12, "teal", "sea", 0.5, 0.3)
    both(m, side)
    for x in (-0.35, 0.35):  # its wake
        m.ribbon([(x, 2.0, 0), (x * 2.4, 4.0, 0.2), (x * 1.4, 6.6, 0)], [0, 0.55, 0], (0, 0, 1), 0.35, LIGHT, 0.9, 0.4)


def colossus(m):  # she rises out of the sea: neck foot at z = 0, about 15 tall, looks to the front
    P = [V((0, 3.2, 0)), V((0, 3.9, 2.4)), V((0, 3.7, 4.9)), V((0, 2.7, 7.2)), V((0, 1.3, 9.0)), V((0, 0.0, 10.2))]
    body(m, P, [3.0, 2.75, 2.4, 2.05, 1.8, 1.6], (0, -1, 0.15), lambda i, j: "purple" if j in (0, 7) else ("teal" if (i + j) % 2 else "sea"), 9, 0.52)
    for i in range(7):  # violet belly scales
        t = i / 6 * 4.6
        k = min(4, int(t))
        p = P[k].lerp(P[k + 1], t - k)
        d = (P[k + 1] - P[k]).normalized()
        o = V((0, -d.z, d.y))
        w = 1.75 - 0.13 * i
        c = p + o * (2.75 - 0.2 * i)
        m.slab([c + V((-w, 0, 0)) + d * 0.7 - o * 0.7, c + V((0, 0, 0)) + d * 0.9 + o * 0.12, c + V((w, 0, 0)) + d * 0.7 - o * 0.7, c + V((w * 0.7, 0, 0)) - d * 0.45 - o * 0.2, c - d * 1.05 + o * 0.25, c + V((-w * 0.7, 0, 0)) - d * 0.45 - o * 0.2], 0.4, "violet" if i % 2 else "purple", None, 0.52)
    for i, p in enumerate(P[1:]):  # golden fins down her neck
        d = (P[i + 1] - P[i]).normalized()
        o = V((0, d.z, -d.y))
        m.ribbon([p + o * 1.3 + d * 0.8, p + o * 2.9 + d * 0.5, p + o * 4.0 - d * 0.6], [2.0, 1.6, 0], (1, 0, 0), 0.5, ("gold", "sun"), 0.4, 0.95)
        for s in (-1, 1):
            m.spike(p + V((s * 1.5, 0.4, 0)), V((s * 1.0, 0.9, 0.25)).normalized(), 0.8, 2.9 - 0.25 * i, (0, 0, 0.5), SEA, 4, 0.35)
    m.at(MOVE(0, -0.4, 10.8) @ ROT(16, "X") @ Matrix.Scale(1.9, 4))
    dragon(m, 34, True)
    m.at(Matrix())
    foam(m, [(3.6 * math.cos(math.radians(a)), 3.2 + 3.0 * math.sin(math.radians(a)), 0.35, r) for a, r in ((-150, 1.0), (-120, 1.15), (-90, 1.2), (-60, 1.15), (-30, 1.0), (0, 0.9), (180, 0.9), (60, 0.8), (120, 0.8))])


def serpent(m):  # a water serpent strikes down: its nose at the origin, the body arcs up and away to +X
    P = [V((0, 0, 3.0)), V((0.15, 0, 4.2)), V((0.7, 0, 5.8)), V((1.8, 0.1, 7.4)), V((3.4, 0.2, 8.7)), V((5.4, 0.3, 9.5)), V((7.6, 0.4, 9.7)), V((9.8, 0.4, 9.3))]
    body(m, P, [0.62, 0.8, 0.86, 0.8, 0.66, 0.48, 0.26, 0], FRONT, lambda i, j: "sea" if j in (1, 2) else ("cyan" if (i + j) % 3 == 0 else "teal"), 8, 0.54)
    m.at(MOVE(0, 0, 3.1) @ ROT(90, "X") @ ROT(90, "Y").inverted() @ Matrix.Scale(0.78, 4))
    dragon(m, 16)
    m.at(Matrix())
    for i, L in ((1, 1.6), (3, 1.7), (5, 1.1)):
        t = (P[i + 1] - P[i - 1]).normalized()
        o = V((-t.z, 0, t.x))
        for s in (1, -1):
            m.ribbon([P[i] + o * s * 0.5 - t * 0.4, P[i] + o * s * (0.7 + L * 0.5) + t * 0.4, P[i] + o * s * (0.6 + L) + t * 1.5], [1.1, 0.85, 0], (0, -1, 0), 0.4, ("gold", "sun"), 0.4, 0.95)


def maelstrom(m):  # the whole road turns into one whirl: radius 9, its rim stands up, the middle shines
    m.lathe([(0, 0.05, "sea"), (3.0, 0.12, "sea"), (7.4, 0.5, "sea"), (8.2, 0.2, "navy"), (0, -0.05, "navy")], 26, u=0.42, k=0.25)
    for i in range(9):
        P, W = [], []
        for j in range(12):
            t = j / 11
            a = math.radians(40 * i + 175 * t)
            r = 0.7 + 7.9 * t ** 0.9
            P.append((r * math.cos(a), r * math.sin(a), 0.3 + 1.6 * t ** 2 + 0.12 * math.sin(i * 2)))
            W.append(0 if j == 11 else 0.4 + 2.3 * math.sin(math.pi * min(1, 0.95 * t + 0.03)))
        m.ribbon(P, W, (0, 0, 1), 0.5, (SEA, LIGHT, ("sea", "teal"))[i % 3], 1.0, 0.35)
    m.star(8, 0.1, 0.05, 0.1, "white")
    for i in range(8):
        a = math.radians(45 * i)
        m.ribbon([(0.2 * math.cos(a), 0.2 * math.sin(a), 0.5), (1.1 * math.cos(a + 0.25), 1.1 * math.sin(a + 0.25), 0.62), (2.3 * math.cos(a + 0.8), 2.3 * math.sin(a + 0.8), 0.55)], [0.35, 0.6, 0], (0, 0, 1), 0.3, ("white", "cyan"), 1.0, 0.7)
    for c in (28, 150, 262):  # foam rides the rim in three heaps
        foam(m, [((8.5 - 0.5 * (k % 2)) * math.cos(math.radians(c + 8 * k)), (8.5 - 0.5 * (k % 2)) * math.sin(math.radians(c + 8 * k)), 1.8 - 0.16 * abs(k - 2), 1.05 - 0.16 * abs(k - 2)) for k in range(5)])
        m.arc(9.3, c + 50, c + 92, 0.7, ("gold", "sun"), 0.5, 7, AXES, (0, 0, 1.5), lo=0.4, hi=0.95)
    for a, r, k in ((5, 6.4, 0.95), (75, 7.4, 1.1), (118, 4.2, 0.7), (205, 6.6, 1.0), (232, 3.4, 0.6), (305, 6.8, 1.05), (340, 4.4, 0.65)):
        m.at(MOVE(r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), 2.3) @ ROT(-38, "X"))
        m.star(4, k, k * 0.26, k * 0.5, "sun", "gold", u=0.62)
    m.at(Matrix())


def splash(m):  # the blow: spikes of bright water in the front plane
    for i in range(12):
        a = math.radians(30 * i + 8 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.2, 1.9, 2.5)[i % 3]
        m.ribbon([(0.25 * c, 0, 0.25 * s), (0.95 * c, 0, 0.95 * s), (L * c, 0, L * s)], [0.35, 0.62, 0], (0, -1, 0), 0.8, (("white", "cyan"), SEA, LIGHT)[i % 3], 0.95, 0.5)
    drops(m, 8, 2.5, 0, 0.4)


PROPS = {"TiaHorns": horns, "TiaStream": stream, "TiaFoot": foot, "TiaPool": pool, "TiaJet": jet, "TiaWaveL": wave, "TiaWaveR": lambda m: m.place(MIRROR, wave), "TiaRing": ring,
         "TiaStar": big_star, "TiaFang": fang, "TiaEggLow": egg(False), "TiaEggTop": egg(True), "TiaDrake": drake, "TiaMother": colossus, "TiaSerpent": serpent,
         "TiaWhirl": maelstrom, "TiaSplash": splash}
