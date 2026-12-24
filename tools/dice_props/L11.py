"""L11 Framelock: film strip and steel reel, film frames, clapperboard, glass block of a frozen moment, die after-image, 24-tick ring, lightning cuts, giant frame with breaking glass."""
from .kit import MOVE, ROT, V, Matrix, math


def strip(m, pts, sides, w=1.5, step=2):
    """Film along pts; sides = width direction per point. Dark band, bright pictures, holes along both edges, glowing rims."""
    P, S, n = [V(p) for p in pts], [V(s).normalized() for s in sides], len(pts)
    for i in range(n - 1):
        a, b, s, t = P[i], P[i + 1], S[i], S[i + 1]
        N = (b - a).cross(s).normalized() * 0.07
        for k in (1, -1):
            m.lit([a - s * w / 2 + N * k, a + s * w / 2 + N * k, b + t * w / 2 + N * k, b - t * w / 2 + N * k], "navy", N * k, 0.42, 0.2)
            c, d = a.lerp(b, 0.08), a.lerp(b, 0.92)
            m.lit([c - s * w * 0.29 + N * k * 1.5, c + s * w * 0.29 + N * k * 1.5, d + t * w * 0.29 + N * k * 1.5, d - t * w * 0.29 + N * k * 1.5], "ice", N * k, 0.62, 0.2)
            for e in (-1, 1):
                for u in (0.12, 0.62):
                    c, d = a.lerp(b, u), a.lerp(b, u + 0.26)
                    m.lit([c + s * w * (e * 0.4 - 0.045) + N * k * 1.5, c + s * w * (e * 0.4 + 0.045) + N * k * 1.5, d + t * w * (e * 0.4 + 0.045) + N * k * 1.5, d + t * w * (e * 0.4 - 0.045) + N * k * 1.5], "cyan", N * k, 0.8, 0.1)
        for e in (-1, 1):
            x, y = a + s * w / 2 * e, b + t * w / 2 * e
            m.tube([x, y], [0.075, 0.075], lambda t, k: m.g("cyan", 0.85), 4)


def loop(m):  # film ring floating round the die, one wave up and down
    A = [math.tau * i / 24 for i in range(25)]
    strip(m, [(3.9 * math.cos(a), 3.9 * math.sin(a), 0.5 * math.sin(2 * a)) for a in A], [(0.25 * math.cos(a), 0.25 * math.sin(a), 1) for a in A], 1.45)


def reel(m, r=2.1):  # film reel, axle towards the viewer
    base = m.m.copy()
    for y in (-0.55, 0.55):
        m.at(base @ MOVE(0, y, 0) @ ROT(90, "X"))
        m.hoop(r, 0.42, 0.16, "steel", 20, u=0.6)
        m.hoop(r, 0.42, -0.16, "steel", 20, u=0.6)
        m.lathe([(0, 0.22, "cyan"), (0.42, 0.2, "steel"), (0.62, 0.1, "steel"), (0.62, -0.1, "steel"), (0, -0.2, "steel")], 10, u=0.6)
        for i in range(5):
            m.at(base @ MOVE(0, y, 0) @ ROT(72 * i, "Y"))
            m.slab([(-0.3, 0, 0.45), (0.3, 0, 0.45), (0.2, 0, r - 0.3), (-0.2, 0, r - 0.3)], 0.2, "steel", None, 0.52)
    m.at(base)
    A = [math.tau * i / 20 for i in range(21)]
    strip(m, [(0.86 * r * math.cos(a), 0, 0.86 * r * math.sin(a)) for a in A], [(0, 1, 0)] * 21, 0.95)


def frame(m, w=4.2, h=3.2, holes=5, glass=None):  # film frame standing in the front plane, holes above and below
    d = 0.4
    top = h / 2
    for s in (-1, 1):
        m.box((0, 0, s * (top - 0.35)), (w, d, 0.7), "navy", 0.42, chamfer=0.12)
        m.box((s * (w / 2 - 0.2), 0, 0), (0.4, d, h - 1.2), "navy", 0.42, chamfer=0.12)
        for i in range(holes):
            m.box(((i - (holes - 1) / 2) * w / holes * 0.96, 0, s * (top - 0.35)), (w / holes * 0.5, d + 0.1, 0.32), "cyan", 0.8, 0.15)
        m.box((0, 0, s * (top + 0.04)), (w + 0.1, d + 0.12, 0.14), "cyan", 0.75, 0.2)
        m.box((s * (w / 2 + 0.02), 0, 0), (0.14, d + 0.12, h), "cyan", 0.75, 0.2)
    m.outline([(-w / 2 + 0.45, -d / 2, -top + 0.75), (w / 2 - 0.45, -d / 2, -top + 0.75), (w / 2 - 0.45, -d / 2, top - 0.75), (-w / 2 + 0.45, -d / 2, top - 0.75)], 0.1, 0.14, "ice", u=0.85)


def clap(m):  # clapperboard frame, foot at the origin; the die stands inside
    for s in (-1, 1):
        m.box((s * 3.2, 0, 2.6), (0.75, 0.8, 5.2), "navy", 0.6, chamfer=0.12)
        m.box((s * 3.2, 0, 0.3), (1.2, 1.4, 0.6), "steel", 0.42, chamfer=0.2)
    m.box((0, 0, 0.35), (6.0, 0.7, 0.4), "navy", 0.6, chamfer=0.12)
    bar(m, 5.6)


def bar(m, z=0.0):  # striped bar, 7.2 wide from x = -3.6
    m.box((0, 0, z), (7.4, 0.95, 1.05), "navy", 0.45, chamfer=0.1)
    for i in range(5):
        x = -2.9 + 1.42 * i
        for y in (-0.5, 0.5):
            m.slab([(x - 0.2, y, z - 0.5), (x + 0.5, y, z - 0.5), (x + 0.95, y, z + 0.5), (x + 0.25, y, z + 0.5)], 0.08, "ice", None, 0.72)


def arm(m):  # upper bar, hinge at the origin, reaches to +X
    m.at(MOVE(3.6, 0, 0.55))
    bar(m)
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.65, "steel"), (0.42, 0.62, "steel"), (0.42, -0.62, "steel"), (0, -0.65, "steel")], 8, u=0.55)
    m.at(Matrix())


def ice(m):  # frozen moment: glass block with crystals at its foot (foot at the origin)
    m.box((0, 0, 2.1), (2.5, 2.5, 3.4), "ice", 0.55, 0.35, 0.08)
    for z in (0.45, 3.75):
        m.outline([(-1.25, -1.25, z), (1.25, -1.25, z), (1.25, 1.25, z), (-1.25, 1.25, z)], 0.12, 0.12, "white", (0, 0, 1), 0.75)
    for i in range(9):
        a = math.tau * i / 9 + 0.2
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 1.6, (d * 0.7 + V((0, 0, 1))).normalized(), 0.4, 1.3 + 0.7 * (i % 3), (0, 0, 0), ("ice", "cyan"), 4, 0.35)
    m.hoop(3.1, 0.22, 0.14, "cyan", 28, u=0.8)


def ghost(m):  # after-image of the die
    m.box((0, 0, 0), (3.5, 3.5, 3.5), "cyan", 0.42, 0.25)
    e = 1.75
    for a in range(3):
        for s in (-1, 1):
            for t in (-1, 1):
                p, z = [0, 0, 0], [0.22, 0.22, 0.22]
                p[(a + 1) % 3], p[(a + 2) % 3], z[a] = s * e, t * e, 3.72
                m.box(tuple(p), tuple(z), "ice", 0.85)
    for q in (ROT(90, "X"), ROT(-90, "X")):
        for x, y in ((-0.8, 0.8), (0.8, 0.8), (0, 0), (-0.8, -0.8), (0.8, -0.8)):
            m.at(q @ MOVE(x, y, 1.77))
            m.lathe([(0, 0.1, "white"), (0.34, 0.06, "white"), (0.34, -0.05, "white"), (0, -0.05, "white")], 8, u=0.7)
    m.at(Matrix())


def ticks(m):  # ring of twenty-four ticks on the floor, 10 wide
    m.hoop(5.0, 0.2, 0.14, "cyan", 40, u=0.85)
    for i in range(24):
        m.at(ROT(15 * i, "Z"))
        m.box((4.2 if i % 6 else 4.0, 0, 0.08), (0.75 if i % 6 else 1.15, 0.2 if i % 6 else 0.32, 0.16), "ice", 0.85, 0.12)
    m.at(Matrix())


def roll(m):  # unrolled film running to -Y from the origin, 18 long
    n = 19
    pts = [(0.5 * math.sin(i * 0.6), -i, 0.9 * math.sin(i * 0.75) * min(1, i / 4)) for i in range(n)]
    strip(m, pts, [(1, 0, 0.35 * math.sin(i * 0.75 + 1)) for i in range(n)], 2.3)


def cut(m):  # lightning cut in the front plane with two sparks
    m.slab([(-3.4, 0, -2.0), (-0.1, 0, 0.15), (-0.85, 0, 0.3), (3.4, 0, 2.1), (0.25, 0, -0.1), (1.0, 0, -0.35)], 0.4, "white", "cyan", 0.7, 0.2)
    m.slab([(-2.5, 0.25, -1.85), (0.1, 0.25, 0.05), (-0.6, 0.25, 0.65), (2.9, 0.25, 2.3), (0.55, 0.25, -0.1), (1.3, 0.25, -0.65)], 0.3, "cyan", None, 0.75)
    for x, z, a in ((-2.6, 1.0, -45), (-2.0, 1.7, -25), (2.6, -0.8, -45), (2.0, -1.6, -25)):
        m.at(MOVE(x, 0, z) @ ROT(a, "Y"))
        m.gem((0, 0, 0), 0.16, 0.6, "ice", u=0.7)
    m.at(Matrix())


def wall(m):  # giant frame over the lane, centre at the origin, 13 wide
    m.at(ROT(90, "Y"))
    frame(m, 9.0, 13.0, 7)  # turned: its holes run down both sides
    m.at(Matrix())


def shards(m):  # burst of glass from the middle, front plane
    for i in range(22):
        a = i * 2.39996
        r = 1.1 + 0.27 * i
        m.at(MOVE(r * math.cos(a), 0.9 * math.sin(i * 1.7), 0.72 * r * math.sin(a)) @ ROT(-math.degrees(a) + 90, "Y") @ ROT(30 * math.sin(i), "Z"))
        m.gem((0, 0, 0), 0.32 + 0.1 * (i % 3), 0.95 + 0.35 * (i % 3), ("ice", "cyan", "white")[i % 3], u=0.6)
    m.at(Matrix())


PROPS = {"FilmLoop": loop, "FilmReel": reel, "FilmFrame": frame, "FilmClap": clap, "FilmArm": arm, "FilmIce": ice, "FilmGhost": ghost, "FilmTicks": ticks, "FilmRoll": roll, "FilmCut": cut, "FilmWall": wall, "FilmShards": shards}
