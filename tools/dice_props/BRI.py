"""Boss W4B2 Briar Sentinel, in match studs (boss 12 tall, die 4): dark roots with crimson thorns, cut-gem lotuses with a golden heart, pale wood."""
from .FLO import petal
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def root(m, path, r0, r1, n=6, thorns=(), size=1.0, u=0.34):
    """Root along a path; thorns = [(index of the path point, direction)]."""
    path = [V(p) for p in path]
    k = len(path)
    rad = [r0 + (r1 - r0) * (i / (k - 1)) ** 0.9 for i in range(k)]
    m.tube(path, rad, lambda t, j: m.g("root", u + 0.13 * (j % 4)), n)
    for i, d in thorns:
        d = V(d).normalized()
        m.spike(path[i] + d * rad[i] * 0.5, d, 0.42 * size, 1.5 * size, (0, 0, 0), ("coral", "wine"), 4, 0.25)


def bloom(m, r, n=8, tilt=(62, 34), heart=True, front=1.0):
    """Open lotus, two rings of petals and a golden heart (base at the origin)."""
    for ring, (lean, k, w, turn) in enumerate(((tilt[0], 1.0, 0.62, 0), (tilt[1], 0.86, 0.52, 180 / n))):
        for i in range(n):
            a = turn + 360 * i / n
            f = 1 - (1 - front) * max(0.0, -math.sin(math.radians(a)))
            d, s, c = P(a, 1), math.sin(math.radians(lean)), math.cos(math.radians(lean))
            petal(m, d * r * 0.12, d * r * k * f * s + V((0, 0, r * k * f * c)), d, r * w, "crimson" if ring == 0 else "cerise", 0.24, 0.3 + 0.06 * ring)
    if heart:
        for i in range(6):
            d = P(60 * i, 1)
            m.spike(d * r * 0.1 + V((0, 0, 0.1 * r)), d * 0.35 + V((0, 0, 1)), r * 0.075, r * 0.42, (0, 0, 0), ("sun", "gold"), 4, 0.6)
        m.orb((0, 0, r * 0.16), r * 0.19, "sun", 0, u=0.75, k=0.25)


def ring_cracks(m, r0, r1, n, seed=0):
    m.cracks(r0, r1, n, "gold", 0.5, 0.08, seed)


def coil(m):  # two roots wound round a die (floor at the origin; open towards the viewer)
    for s, h, turn in ((1, 6.6, -30), (-1, 5.4, 210)):
        path = [P(turn + s * 30 * i, 3.0 + 0.35 * math.sin(i * 1.7) - 0.05 * i, -0.4 + (h + 0.4) * (i / 9) ** 1.15) for i in range(10)]
        root(m, path, 0.85, 0.16, 6, [(2, P(turn + s * 60, 1, 0.5)), (4, P(turn + s * 120, 1, 0.6)), (6, P(turn + s * 180, 1, 0.6)), (8, P(turn + s * 240, 1, 0.9))], 0.95)
    for a in (-130, -52, 30, 150):
        m.chunk(P(a, 3.6, 0.1), 0.55, "basalt", a)
    ring_cracks(m, 2.6, 4.6, 8)


def surge(m):  # a root breaking out of the floor and diving back in, along -Y (floor at the origin, 7 long)
    root(m, [(0.2, 3.4, -0.5), (0.5, 2.3, 1.5), (0.1, 0.6, 2.9), (-0.4, -1.2, 2.5), (-0.1, -2.6, 0.9), (0, -3.4, -0.5)], 0.75, 0.6, 6, [(1, (0.5, 0.7, 1)), (2, (-0.5, 0, 1)), (3, (0.4, -0.6, 1))], 1.0)
    for i, p in enumerate(((0.9, 3.2, 0.1), (-0.9, 3.4, 0.1), (0.9, -3.2, 0.1), (-1.0, -3.0, 0.1))):
        m.chunk(p, 0.55, "basalt", i)


def ball(m):  # thorn ball (centre at the origin, 5 across)
    m.orb((0, 0, 0), 2.35, "bone", 1, u=0.42, k=0.4)
    for ax, turn in (("X", 25), ("Y", 70), ("X", 115)):
        B = ROT(turn, ax) @ ROT(turn * 1.7, "Z")
        path = [B @ V((2.45 * math.cos(math.tau * i / 11), 2.45 * math.sin(math.tau * i / 11), 0.55 * math.sin(math.tau * 2 * i / 11))) for i in range(12)]
        root(m, path, 0.34, 0.34, 5)
    g = (1 + 5 ** 0.5) / 2
    for i, d in enumerate(((0, 1, g), (0, -1, g), (0, 1, -g), (0, -1, -g), (1, g, 0), (-1, g, 0), (1, -g, 0), (-1, -g, 0), (g, 0, 1), (-g, 0, 1), (g, 0, -1), (-g, 0, -1))):
        d = V(d).normalized()
        m.spike(d * 2.1, d, 0.55, 1.9, (0, 0, 0), ("coral", "wine"), 5, 0.3)


def legs(m, h, out, n=5, r=0.5, turn=54):
    for i in range(n):
        d = P(turn + 360 * i / n, 1)
        root(m, [d * 0.5 + V((0, 0, h)), d * out * 0.75 + V((0, 0, h * 1.08)), d * out + V((0, 0, h * 0.5)), d * out * 1.12 + V((0, 0, -0.1))], r, r * 0.5, 5)


def bud_at(m, z, k):
    B = m.m.copy()
    m.at(B @ MOVE(0, 0, z) @ Matrix.Scale(k, 4))
    for ring, (n, w, h, r, turn, row) in enumerate(((5, 1.75, 3.9, 0.55, 90, "cerise"), (5, 1.95, 3.1, 0.85, 54, "crimson"))):
        for i in range(n):
            d = P(turn + 360 * i / n, 1)
            petal(m, d * r * 0.5 + V((0, 0, -0.3)), d * r * 0.55 + V((0, 0, h)), d, w, row, 0.34, 0.3)
    m.orb((0, 0, 1.5), 1.15, "crimson", 0, (1, 1, 1.25), 0.25)
    m.at(B)


def bud(m):  # bud that stands over a die on root legs and drinks from it (floor at the origin, 9.6 tall)
    legs(m, 5.0, 3.0)
    bud_at(m, 5.3, 1.05)
    m.gem((0, 0, 4.7), 0.35, 0.65, "gold", 5, u=0.7)


def leech(m):  # the breakable bud (floor at the origin, 8 tall)
    legs(m, 2.4, 2.6, 6, 0.62)
    bud_at(m, 2.6, 1.35)


def knot(m):  # breakable knot of roots (floor at the origin, 7 tall)
    root(m, [(-2.8, 0, -0.2), (-2.3, -0.8, 1.6), (-0.6, -1.3, 2.4), (1.5, -0.7, 2.7), (1.9, 0.5, 4.0), (0.4, 0.8, 5.2), (0.2, 0.2, 6.3), (1.8, 0, 7.0)], 1.0, 0.3, 6, [(1, (-1, -0.3, 0.5)), (3, (0.6, -0.8, 0.5)), (5, (-0.8, 0, 0.8)), (6, (0, 0, 1))], 1.1)
    root(m, [(2.6, -0.6, -0.2), (2.2, -1.0, 1.2), (0.4, -0.4, 1.9), (-1.5, 0.6, 2.8), (-1.7, 0.1, 4.3), (-0.3, -0.9, 5.0), (1.2, -0.7, 4.7)], 0.95, 0.35, 6, [(1, (1, -0.4, 0.3)), (4, (-1, 0, 0.5)), (5, (-0.2, -1, 0.5))], 1.1)
    for i, p in enumerate(((-3.4, -0.6, 0.1), (3.4, -0.4, 0.1), (0, -2.0, 0.1), (1.2, 1.9, 0.2))):
        m.chunk(p, 0.65, "basalt", i)


def lotus(m):  # open lotus with a burning heart (floor at the origin, 9 wide)
    bloom(m, 4.8)


def beam(m):  # ten studs of light along -Y (origin = its start, 2 wide)
    for r, row, u, n, turn in ((1.0, "rose", 0.62, 6, 0.0), (0.72, "gold", 0.85, 6, 0.5)):
        ring = [V((r * math.cos(math.tau * i / n + turn), 0, r * math.sin(math.tau * i / n + turn))) for i in range(n)]
        for i in range(n):
            if row == "rose" and i % 2:
                continue
            a, b = ring[i], ring[(i + 1) % n]
            L = V((0, -10, 0))
            if row == "rose":  # loose outer slats
                q = (a + b) / 2 * 0.8
                for x, y in ((a, b), (b, q), (q, a)):
                    m.face([x, y, y + L, x + L], [m.g(row, 0.9), m.g(row, 0.9), m.g(row, 0.45), m.g(row, 0.45)])
                m.face([a, b, q], m.g(row, 0.9))
                m.face([a + L, b + L, q + L], m.g(row, 0.45))
            else:
                m.face([a, b, b + L, a + L], m.g(row, 0.78 + 0.1 * (i % 3)))
        if row == "gold":
            m.face(ring, m.g(row, 0.95))
            m.face([p + L for p in ring], m.g(row, 0.95))


def flash(m):  # crown of light where the beam lands (floor at the origin, 11 wide)
    for i in range(14):
        a = 360 * i / 14
        d = P(a, 1)
        m.spike(d * 1.6, d + V((0, 0, 0.45 + 0.6 * (i % 2))), 0.75, 4.6 if i % 2 else 3.4, (0, 0, 0), ("gold", "sun"), 4, 0.55)


def wreath(m):  # roots lying in a ring with lotuses and leaves (floor at the origin, radius 7)
    for i in range(4):
        path = [P(90 * i + 28 * j - 6, 7.0 + 0.55 * math.sin(j * 2.6 + i), 0.55 + 0.45 * math.sin(j * 1.9)) for j in range(5)]
        root(m, path, 0.72, 0.3, 5, [(1, P(90 * i + 22, 1, 0.8)), (3, P(90 * i + 78, 1, 0.8))], 0.8)
        up = P(90 * i + 38, 7.4, 0.5)
        root(m, [up, up + P(90 * i + 38, 0.7, 1.6), up + P(90 * i + 50, 1.6, 2.9)], 0.3, 0.1, 4)
        for b, t in ((1.6, (0.2, 1.5)), (2.9, (1.3, 1.4)), (2.6, (-0.7, 1.7))):
            p = up + P(90 * i + 44, 0.9, b)
            petal(m, p, p + P(90 * i + 60, t[0], t[1]), P(90 * i + 44, 1), 0.85, "coral", 0.22)
    for i in range(4):
        m.at(MOVE(*P(90 * i - 90 + 8, 7.0, 0.9)) @ ROT(20 * i, "Z") @ ROT(14, "X"))
        bloom(m, 1.9, 6)
    m.at(Matrix())


def crown(m):  # giant lotus he steps out of (floor at the origin, 24 wide, 17 tall; low at the viewer's side)
    for a, lean, h, w, row in ((90, 8, 17, 7.6, "crimson"), (52, 22, 15.5, 7.2, "crimson"), (128, 22, 15.5, 7.2, "crimson"), (18, 40, 13.5, 6.6, "crimson"), (162, 40, 13.5, 6.6, "crimson"), (72, 14, 13, 6.0, "cerise"), (108, 14, 13, 6.0, "cerise"), (-18, 58, 10.5, 5.6, "cerise"), (198, 58, 10.5, 5.6, "cerise"), (-50, 74, 7.5, 4.4, "crimson"), (230, 74, 7.5, 4.4, "crimson")):
        d = P(a, 1)
        s, c = math.sin(math.radians(lean)), math.cos(math.radians(lean))
        petal(m, d * 2.6 + V((0, 0, -0.5)), d * (2.6 + h * s) + V((0, 0, h * c)), d, w, row, 0.2, 0.28)


def tree(m):  # fan of roots behind him, leaves at every tip (floor at the origin, 26 wide, 18 tall)
    for s in (-1, 1):
        X = lambda *p: V((s * p[0], p[1], p[2]))
        limbs = (([X(1.5, 1.8, 0), X(2.6, 1.8, 4.2), X(4.4, 1.6, 7.6), X(4.0, 1.6, 11.0), X(5.4, 1.5, 13.8), X(5.0, 1.5, 17.2)], 1.5), ([X(4.2, 1.6, 7.2), X(7.0, 1.3, 9.0), X(8.6, 1.2, 11.6), X(8.2, 1.2, 14.2)], 0.9),
                 ([X(2.3, 1.8, 3.0), X(5.6, 1.2, 5.0), X(9.0, 0.8, 5.6), X(11.4, 0.6, 7.8), X(12.4, 0.6, 9.6)], 1.15), ([X(8.6, 0.8, 5.6), X(11.2, 0.2, 5.0), X(13.0, 0, 5.6)], 0.55), ([X(4.1, 1.6, 10.4), X(2.6, 1.6, 12.8), X(2.4, 1.6, 15.2)], 0.6),
                 ([X(1.6, 1.2, 0.2), X(4.6, 0.2, 1.4), X(7.6, -0.8, 0.8), X(10.4, -1.2, 0.2)], 0.95))
        for path, r in limbs:
            root(m, path, r, 0.14, 6)
        for path, _ in limbs[:5]:
            t = path[-1]
            for dx, dz, w in ((0.3, 2.3, 1.25), (1.7, 1.2, 1.1), (-1.5, 1.4, 1.05)):
                petal(m, t - V((0, 0, 0.3)), t + V((s * dx, -0.3, dz)), (0, 1, 0), w, "coral", 0.22, 0.5)
            q = path[-2]
            petal(m, q, q + X(1.7, -0.6, 1.2), (0, 1, 0), 1.05, "coral", 0.22, 0.45)
        m.at(MOVE(s * 7.4, -1.6, 1.4) @ ROT(24, "X"))
        bloom(m, 2.6, 7)
        m.at(Matrix())


def sprout(m):  # what is left of him (floor at the origin, 3.4 tall)
    m.tube([(0, 0, -0.1), (0.1, 0, 1.0), (-0.05, 0, 1.9)], [0.2, 0.17, 0.14], lambda t, k: m.g("lime", 0.4 + 0.1 * k), 5)
    for s in (-1, 1):
        petal(m, (0, 0, 1.8), (1.9 * s, -0.2, 3.1), (0, 0.4, -1), 1.15, "lime", 0.24, 0.5)
    for i, p in enumerate(((-1.0, 0.3, 0.1), (0.9, -0.5, 0.1), (0.2, 0.9, 0.1))):
        m.chunk(p, 0.7, "bone", i, 0.4)


def thorn(m):  # loose thorn
    m.spike((0, 0, -0.9), (0, 0, 1), 0.55, 2.2, (0, 0, 0), ("coral", "wine"), 5, 0.3)


def loose(m):  # loose petal
    petal(m, (0, 0, -1.2), (0, 0, 1.5), (0, 1, 0), 1.3, "rose", 0.22)


def chip(m):  # broken pale wood
    m.chunk((0, 0, 0), 0.85, "bone", 3, 0.42)


def stub(m):  # broken root
    root(m, [(-1.5, 0, -0.3), (-0.4, 0.1, 0.25), (0.6, 0, 0.1), (1.6, 0.1, 0.5)], 0.45, 0.2, 5, [(1, (0, -0.4, 1))], 0.7)


def drip(m):  # drop of stolen light
    m.gem((0, 0, 0), 0.42, 0.85, "gold", 5, u=0.75)


PROPS = {"BriCoil": coil, "BriSurge": surge, "BriOrb": ball, "BriBud": bud, "BriLeech": leech, "BriKnot": knot, "BriLotus": lotus, "BriBeam": beam, "BriFlash": flash, "BriWreath": wreath,
         "BriCrown": crown, "BriTree": tree, "BriSprout": sprout, "BriThorn": thorn, "BriPetal": loose, "BriChip": chip, "BriStub": stub, "BriDrip": drip}
