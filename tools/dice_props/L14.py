"""L14 Forest Keeper: red-brown roots with amber light in their cracks, a carved mask with antlers, firs. After its mockup sheet (_overhaul_v3/uruk/L14_die.png)."""
from .kit import MOVE, ROT, V, Matrix, math

WOOD, GLOW = "copper", ("sun", "fire")
rad = math.radians


def bark(k, u=0.2):
    return u + 0.13 * (k % 3)


def root(m, P, R, u=0.2, lit=0.85, n=6):  # a root with a bright crack on the side that faces the viewer
    m.tube(P, R, lambda t, k: m.g(WOOD, bark(k, u)), n)
    if lit and len(P) > 2:
        off = V((0, -0.5, 0.85))
        a, b = 1, max(2, int(len(P) * lit))
        Q = [V(P[i]) + off * (R[i] * 0.93) for i in range(a, min(b + 1, len(P)))]
        W = [max(0.04, R[i] * (0.5 if j % 2 else 0.8)) for j, i in enumerate(range(a, min(b + 1, len(P))))]
        W[0] = W[-1] = 0.02
        if len(Q) > 1:
            m.ribbon(Q, W, off, 0.12, ("sun", "sun"), 0.55, 0.85)


def twig(m, p, d, k=1.0):  # two leaves
    p, d = V(p), V(d).normalized()
    s = V((d.z, 0, -d.x)) if abs(d.x) + abs(d.z) > 0.1 else V((1, 0, 0))
    m.leaf(p, p + (d + s * 0.35) * 1.15 * k, (0, 1, 0), 0.62 * k, rows=("meadow", "cedar"))
    m.leaf(p, p + (d * 0.7 - s * 0.75) * 0.9 * k, (0, 1, 0), 0.5 * k, rows=("meadow", "cedar"))


def ring(m):  # roots lie twined round its foot
    for q in range(3):
        n = 13
        P, R = [], []
        for j in range(n):
            t = j / (n - 1)
            a = rad(120 * q + 165 * t)
            r = 3.9 + 0.35 * math.sin(6 * t + q * 2)
            P.append((r * math.cos(a), r * math.sin(a), 0.35 + 0.42 * math.sin(math.pi * 3 * t + q)))
            R.append(0.44 * math.sin(math.pi * (0.1 + 0.88 * t)) ** 0.6)
        R[-1] = 0
        root(m, P, R, 0.16 + 0.05 * q)
    for a, z in ((200, 0.8), (320, 0.7), (75, 0.9), (262, 0.5)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        twig(m, (4.2 * c, 4.2 * s, z), (c * 0.5, -0.1, 1), 1.0)
    for i in range(6):
        a = rad(60 * i + 25)
        m.chunk((5.0 * math.cos(a), 5.0 * math.sin(a), 0.2), 0.34 + 0.1 * math.sin(i * 2), WOOD, i, 0.25)


def burst_out(m, r=2.6, h=4.2, n=8):  # roots tear out of a cracked floor that shines
    for i in range(n):
        a = rad(360 * i / n + 14)
        c, s = math.cos(a), math.sin(a)
        k = (0.55 if s < -0.4 else 1.0) * (1 + 0.18 * math.sin(i * 2.4))
        P = [(r * 0.9 * c, r * 0.9 * s, -0.2), (r * 1.35 * c, r * 1.35 * s, h * 0.28 * k), (r * 1.3 * c, r * 1.3 * s, h * 0.62 * k), (r * 1.05 * c + 0.3 * s, r * 1.05 * s, h * 0.85 * k), (r * 1.15 * c + 0.5 * s, r * 1.15 * s, h * k)]
        root(m, P, [0.72, 0.56, 0.4, 0.22, 0], 0.18 + 0.05 * (i % 2))
        b = a + 0.3
        m.tube([(r * 1.2 * math.cos(b), r * 1.2 * math.sin(b), -0.1), (r * 1.8 * math.cos(b), r * 1.8 * math.sin(b), 0.5), (r * 2.3 * math.cos(b), r * 2.3 * math.sin(b), 0)], [0.4, 0.3, 0], lambda t, q: m.g(WOOD, bark(q, 0.18)), 5)
    m.cracks(0.4, r * 2.5, 10, "sun", 0.5, 0.08, 2)


def breakout(m):
    burst_out(m)
    for i in range(8):
        a = rad(45 * i + 8)
        r = 4.8 + 0.8 * math.sin(i * 2.3)
        m.chunk((r * math.cos(a), r * math.sin(a), 1.4 + 2.4 * abs(math.sin(i * 1.9))), 0.42 + 0.16 * math.sin(i * 1.3), WOOD, i, 0.3)


def mask(m):  # carved face, looks to -Y: heavy brows, bright eyes, spirals on the cheeks, antlers and leaves
    m.plate([(-1.85, 1.0), (-1.05, 1.75), (0, 2.0), (1.05, 1.75), (1.85, 1.0), (1.85, -0.7), (1.6, -1.8), (0.8, -2.8), (-0.8, -2.8), (-1.6, -1.8), (-1.85, -0.7)], 1.5, WOOD, 0.35, u=0.36, k=0.4)
    m.gem((0, -1.0, 1.75), 0.55, 0.6, "sun", 4, u=0.7)
    m.slab([(-0.16, -0.9, 0.95), (0.16, -0.9, 0.95), (0.38, -1.15, -0.25), (-0.38, -1.15, -0.25)], 0.5, WOOD, None, 0.6)
    m.slab([(-1.0, -0.8, -1.72), (-0.6, -0.82, -1.22), (0.6, -0.82, -1.22), (1.0, -0.8, -1.72)], 0.2, "wood", None, 0.12)
    m.slab([(-1.35, -0.85, -1.75), (-0.75, -0.95, -0.82), (0, -1.0, -0.68), (0.75, -0.95, -0.82), (1.35, -0.85, -1.75), (1.0, -0.85, -1.72), (0.58, -0.95, -1.18), (-0.58, -0.95, -1.18), (-1.0, -0.85, -1.72)], 0.4, WOOD, None, 0.68)
    for s in (-1, 1):
        m.slab([(s * 0.18, -1.05, 0.62), (s * 0.3, -1.1, 1.2), (s * 1.5, -0.95, 1.65), (s * 2.0, -0.6, 1.3), (s * 1.4, -1.0, 1.05)], 0.6, WOOD, None, 0.62)
        m.slab([(s * 0.38, -0.86, 0.5), (s * 1.3, -0.82, 0.98), (s * 1.45, -0.8, 0.62), (s * 0.95, -0.84, 0.22), (s * 0.5, -0.86, 0.2)], 0.26, "sun", None, 0.8, 0.2)
        path, w = [], []
        for j in range(9):
            q, r = 0.75 * j, 0.52 - 0.05 * j
            path.append((s * (1.25 + r * math.cos(q + 2.4)), -0.86, -0.42 + r * math.sin(q + 2.4)))
            w.append(0.15)
        w[0] = w[-1] = 0.05
        m.ribbon(path, w, (0, -1, 0), 0.24, ("wood", "wood"), 0.2, 0.4)
        # antlers
        m.tube([(s * 0.95, 0, 1.45), (s * 1.75, 0.1, 2.35), (s * 2.7, 0.05, 2.75), (s * 3.1, -0.1, 3.9)], [0.38, 0.32, 0.24, 0], lambda t, k: m.g(WOOD, bark(k, 0.2)), 6)
        m.tube([(s * 1.6, 0.1, 2.2), (s * 1.55, 0, 3.3), (s * 1.95, -0.1, 4.2)], [0.27, 0.2, 0], lambda t, k: m.g(WOOD, bark(k, 0.24)), 5)
        m.tube([(s * 2.5, 0.05, 2.7), (s * 3.5, 0, 2.9), (s * 4.2, 0, 3.5)], [0.23, 0.17, 0], lambda t, k: m.g(WOOD, bark(k, 0.24)), 5)
        for x, z, dx, dz, k in ((1.9, 0.3, 1, 0.55, 1.25), (1.8, -0.6, 1, 0.0, 1.0), (1.6, 1.3, 1, 1.0, 1.1), (0.5, 2.2, 0.35, 1, 0.9)):
            twig(m, (s * x, 0.05, z), (s * dx, -0.1, dz), k)


def band(m):  # light swirls round the die
    for r, z, a, w in ((3.7, 2.6, 200, 0.6), (4.3, 1.2, 20, 0.75), (3.4, 0.1, 110, 0.55), (4.6, 0.05, 280, 0.6)):
        m.arc(r, a, a + 150, w, GLOW, 0.3, 14, ((1, 0, 0.08), (0, 1, 0.12)), (0, 0, z), lo=0.75, hi=0.45)


def lash(m):  # two roots twist round each other to a point at -Y
    n = 10
    for q in range(2):
        P, R = [], []
        for j in range(n):
            t = j / (n - 1)
            a = 7 * t + math.pi * q
            r = 0.34 * math.sin(math.pi * min(1, 0.25 + 0.75 * t))
            P.append((r * math.cos(a) + 0.25 * math.sin(4 * t), 3.0 - 5.6 * t, r * math.sin(a)))
            R.append(0.33 * math.sin(math.pi * (0.12 + 0.86 * t)) ** 0.5)
        R[-1] = 0
        root(m, P, R, 0.2 + 0.1 * q)
    twig(m, (0.1, 0.8, 0.4), (0.2, 0.4, 1), 0.9)
    m.spike((0, -1.9, 0), (0, -1, 0), 0.34, 1.3, (0, 0, 0), ("sun", "sun"), 5, 0.6)


def grab(m):  # roots close over one enemy
    for i, (a, h) in enumerate(((25, 3.4), (100, 4.6), (160, 3.0), (215, 2.4), (285, 2.0), (330, 2.8))):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        P, R = [], []
        for j in range(9):
            t = j / 8
            q = rad(a + 150 * t * t)
            r = 3.2 - 1.15 * t
            P.append((r * math.cos(q), r * math.sin(q), -0.2 + h * math.sin(math.pi * (0.02 + 0.8 * t))))
            R.append(0.74 * (1 - t) ** 0.7 + 0.02)
        R[-1] = 0
        root(m, P, R, 0.17 + 0.05 * (i % 2))
        c2, s2 = math.cos(rad(a + 45)), math.sin(rad(a + 45))
        if i % 2:
            twig(m, (2.3 * c2, 2.3 * s2, h + 0.2), (0.4 * c, 0, 1), 1.0)
    m.cracks(1.0, 5.2, 9, "sun", 0.5, 0.08, 4)


def ring_of_light(m, r):
    m.hoop(r, 0.34, 0.16, "sun", 40, z=0.02, u=0.6)


def seven(m):  # seven masks hang round the road over a ring of light
    ring_of_light(m, 8.6)
    for i in range(7):
        a = rad(360 * i / 7 + 90)
        c, s = math.cos(a), math.sin(a)
        d = V((-c * (0.85 if s > 0 else 0.5), -1, 0)).normalized()
        turn = math.degrees(math.atan2(d.x, -d.y))
        m.at(MOVE(8.6 * c, 8.6 * s, 3.0) @ ROT(turn, "Z") @ ROT(-12, "X") @ Matrix.Diagonal((0.68, 0.68, 0.68, 1)))
        mask(m)
        m.at(Matrix())
        for q in (-1, 0, 1):
            b = a + math.pi + 0.16 * q
            p = V((7.9 * c, 7.9 * s, 0.12))
            m.ribbon([p, p + V((math.cos(b), math.sin(b), 0)) * 1.4, p + V((math.cos(b), math.sin(b), 0)) * (3.6 - 0.9 * abs(q))], [0.1, 0.4, 0], (0, 0, 1), 0.12, GLOW, 0.7, 0.35)


def fir(m, h, r, tiers=4):
    base = m.m.copy()
    m.tube([(0, 0, 0), (0.05, 0, h * 0.35), (0, 0, h * 0.9)], [r * 0.24, r * 0.15, r * 0.04], lambda t, k: m.g(WOOD, bark(k, 0.18)), 6)
    for i in range(5):  # feet
        a = math.tau * i / 5
        m.tube([(0.1 * math.cos(a), 0.1 * math.sin(a), h * 0.14), (r * 0.36 * math.cos(a), r * 0.36 * math.sin(a), 0.3), (r * 0.75 * math.cos(a), r * 0.75 * math.sin(a), 0)], [r * 0.12, r * 0.12, 0], lambda t, k: m.g(WOOD, bark(k, 0.2)), 4)
    for q in range(tiers):
        z, rr = h * (0.3 + 0.62 * q / tiers), r * (1 - 0.8 * q / tiers)
        n = 7
        for i in range(n):
            a = math.tau * (i + 0.5 * (q % 2)) / n
            c, s = math.cos(a), math.sin(a)
            m.ribbon([(0, 0, z + 0.34 * h / tiers + 0.3 * rr), (rr * 0.55 * c, rr * 0.55 * s, z + 0.22 * rr), (rr * c, rr * s, z - 0.25 * rr)], [rr * 0.25, rr * 0.8, 0], (c * 0.4, s * 0.4, 1), 0.3, ("meadow", "cedar") if (i + q) % 2 else ("cedar", "meadow"), 0.62, 0.3)
    m.spike((0, 0, h * 0.86), (0, 0, 1), r * 0.24, h * 0.2, (0, 0, 0), ("meadow", "cedar"), 5)
    m.at(base)


def grove(m):  # firs and roots close the road in; low in front, tall behind
    for i in range(9):
        a = rad(40 * i + 90)
        c, s = math.cos(a), math.sin(a)
        h = 6.6 + 2.6 * (s + 1) / 2 + 0.7 * math.sin(i * 2.3)
        if i == 0:
            continue  # the mask looks through here
        m.at(MOVE((8.4 + 0.6 * math.sin(i * 1.7)) * c, 8.4 * s, 0))
        fir(m, h * (0.78 if s < -0.5 else 1.0), 2.5 if s > -0.5 else 2.1)
    m.at(Matrix())
    for q in range(9):
        P, R = [], []
        for j in range(9):
            t = j / 8
            a = rad(40 * q + 10 + 62 * t)
            r = 7.2 + 1.8 * math.sin(math.pi * t) * (1 if q % 2 else -0.35)
            P.append((r * math.cos(a), r * math.sin(a), 0.3 + 0.75 * abs(math.sin(math.pi * 2 * t + q))))
            R.append(0.55 * math.sin(math.pi * (0.1 + 0.88 * t)) ** 0.6)
        R[-1] = 0
        root(m, P, R, 0.16 + 0.05 * (q % 2))
    m.cracks(1.0, 6.4, 9, "sun", 0.45, 0.08, 3)


def splinters(m):  # the blow
    for i in range(10):
        a = rad(36 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.7, 2.4)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.5, 0], (0, -1, 0), 0.8, GLOW, 0.8, 0.4)


PROPS = {"HumRing": ring, "HumBreak": breakout, "HumMask": mask, "HumBand": band, "HumLash": lash, "HumGrab": grab, "HumSeven": seven, "HumGrove": grove, "HumBurst": splinters}
