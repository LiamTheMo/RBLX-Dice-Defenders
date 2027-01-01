"""E12 Black Spark: black lightning with a hot pink rim and yellow tips."""
from .kit import MIRROR, MOVE, ROT, V, math


def inset(P, d):  # moves every corner of an outline inwards (mitred)
    n, out = len(P), []
    area = sum(P[i][0] * P[(i + 1) % n][1] - P[(i + 1) % n][0] * P[i][1] for i in range(n))
    s = 1 if area > 0 else -1
    for i in range(n):
        a, b, c = V((*P[i - 1], 0)), V((*P[i], 0)), V((*P[(i + 1) % n], 0))
        e, f = (b - a).normalized(), (c - b).normalized()
        n1, n2 = V((-e.y, e.x, 0)) * s, V((-f.y, f.x, 0)) * s
        k = n1 + n2
        k = k / max(0.35, 1 + n1.dot(n2))
        q = b + k * d
        out.append((q.x, q.y))
    return out


def ink(m, P, t=0.3, d=0.16, at=lambda x, z: (x, 0, z), tips=()):  # pink outline plate with a thicker black core; tips = [(outer corner, a, b)] yellow points
    m.slab([at(*p) for p in P], t, "magenta", None, 0.5, 0.25)
    m.slab([at(*p) for p in inset(P, d)], t * 1.7, "coal", None, 0.3, 0.2)
    for i in tips:
        n = len(P)
        a, b, c = V((*P[i], 0)), V((*P[i - 1], 0)), V((*P[(i + 1) % n], 0))
        L = min((b - a).length, (c - a).length) * 0.42
        q = [a, a + (b - a).normalized() * L, a + (c - a).normalized() * L]
        m.slab([at(p.x, p.y) for p in q], t * 2.0, "yellow", None, 0.55, 0.2)


ZAP = [(0.35, 2.6), (-1.05, 0.15), (-0.2, 0.2), (-0.75, -2.6), (1.05, -0.05), (0.2, 0.05)]
FLOOR = lambda x, y: (x, y, 0.1)


def bolts(m, n=4, r=3.5):  # zaps standing round the die
    for i in range(n):
        m.at(ROT(360 * i / n, "Z") @ MOVE(0, -r, 0) @ ROT(62, "Y") @ MOVE(0, 0, 0))
        ink(m, [(x * 0.82, z * 0.82) for x, z in ZAP], 0.26, 0.15, tips=(0, 3))
    m.at(ROT(0, "Z"))


def strike(m):  # tall bolt, point on z = 0
    ink(m, [(1.7, 7.6), (-0.9, 4.3), (0.35, 4.5), (-1.1, 2.1), (0.1, 2.3), (-0.35, 0), (1.35, 3.0), (0.35, 2.95), (1.75, 5.3), (0.75, 5.2)], 0.4, 0.2, tips=(5,))


def star(m):  # jagged floor star
    P = []
    for i in range(16):
        a, r = math.tau * i / 16, (4.3, 1.9, 2.9, 1.7)[i % 4]
        P.append((r * math.cos(a), r * math.sin(a)))
    ink(m, P, 0.16, 0.26, FLOOR, tips=(2, 6, 10, 14))


def half(m):  # half ring of jagged lightning, +X side
    out = [(90, 3.9), (62, 3.35), (48, 3.9), (22, 3.4), (0, 4.6), (-22, 3.4), (-48, 3.9), (-62, 3.35), (-90, 3.9)]
    inn = [(-60, 2.75), (-40, 2.5), (-20, 2.85), (0, 2.5), (20, 2.85), (40, 2.5), (60, 2.75)]
    ink(m, [(r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a, r in out + inn], 0.34, 0.17, tips=(0, 4, 8))


def spear(m):  # points to -Y
    for r in (0, 90):
        m.at(ROT(r, "Y"))
        ink(m, [(0, -3.0), (0.5, -1.2), (0.32, -1.15), (0.85, 0.4), (0.45, 0.35), (0.6, 1.6), (0.12, 1.0), (0, 2.8), (-0.12, 1.0), (-0.6, 1.6), (-0.45, 0.35), (-0.85, 0.4), (-0.32, -1.15), (-0.5, -1.2)], 0.24, 0.13, lambda x, y: (x, y, 0), tips=(0,))
    m.at(ROT(0, "Z"))


def flash(m):  # eight-point flash, front plane
    P = []
    for i in range(16):
        a, r = math.tau * i / 16 + math.pi / 2, (3.9, 1.35, 2.7, 1.35)[i % 4]
        P.append((r * math.cos(a), r * math.sin(a)))
    ink(m, P, 0.36, 0.24)
    m.star(4, 2.0, 0.45, 1.5, "yellow", "sun", u=0.62)


def cracks(m):
    for i in range(9):
        m.at(ROT(40 * i + 6 * math.sin(i * 2.4), "Z"))
        L, s = 4.4 - 0.9 * (i % 2), 1 if i % 2 else -1
        P = [(1.2, 0, 0), (2.1, 0.45 * s, 0), (2.8, -0.2 * s, 0), (L * 0.88, 0.4 * s, 0), (L + 0.6, 0, 0)]
        W = [0.8, 0.95, 0.75, 0.5, 0]
        m.ribbon([V(p) + V((0, 0, 0.05)) for p in P], W, (0, 0, 1), 0.14, ("magenta", "yellow"), 0.45, 0.75)
        m.ribbon([V(p) + V((0, 0, 0.1)) for p in P], [w * 0.55 for w in W], (0, 0, 1), 0.22, ("coal", "coal"), 0.2, 0.2)
    m.at(ROT(0, "Z"))


def halo(m):
    m.hoop(4.0, 0.36, 0.2, "magenta", 30, u=0.42)
    m.hoop(2.8, 0.26, 0.2, "yellow", 26, u=0.42)
    m.hoop(1.6, 0.18, 0.16, "magenta", 20, u=0.42)
    for a in range(4):
        m.at(ROT(90 * a, "Z") @ MOVE(3.85, 0, 0.1))
        m.gem((0, 0, 0), 0.32, 0.75, "pink", 4, 0, 0.7)
        m.at(ROT(90 * a + 45, "Z") @ MOVE(3.2, 0, -1.3))
        m.gem((0, 0, 0), 0.16, 0.7, "violet", 4, 0, 0.7)
    m.at(ROT(0, "Z"))


def halfL(m):
    m.at(MIRROR)
    half(m)


PROPS = {"BspBolts": bolts, "BspStrike": strike, "BspStar": star, "BspHalfR": half, "BspHalfL": halfL, "BspSpear": spear, "BspFlash": flash, "BspCracks": cracks, "BspHalo": halo}
