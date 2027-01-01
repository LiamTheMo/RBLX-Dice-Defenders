"""Set of the film S03 "The Kneeling Army" (docs/DROP_CUTSCENES.md, storyboard Assets/Models/Enemies/_v2/_heroes/Jino_film.png): a battlefield at night long
after the battle, a great fallen helmet, torn banners with a crown, spears, rubble; his shadow with its two eyes; the far rows of the shadow army; the cut in
the air and splinters of iron. Everything looks to -Y. The posed soldiers and the giant in three pieces come from tools/film/shades.py."""
from .kit import MOVE, ROT, V, Matrix, math

rnd = lambda i, s=0.0: (math.sin(i * 12.99 + s * 78.23) * 43758.55) % 1


def night(draw, k=0.4):
    """The set in the colours of the night: only the dark part of every ramp."""
    def run(m):
        g, m.g = m.g, lambda row, u: g(row, k * u)
        draw(m)
        m.g = g
    return run


# The battlefield ----------------------------------------------------------------------------------------------------------------------------------------------

def helm(m):  # 15 wide, 13 high; it lies on its neck, the film tips it over
    n, t = 8, math.pi / 8
    rows = [(7.0, 0.0), (7.5, 1.2), (7.1, 6.2), (6.6, 8.6), (4.4, 11.4), (0, 12.6)]
    P = [[V((r * math.cos(t + math.tau * i / n), 1.12 * r * math.sin(t + math.tau * i / n), z)) for i in range(n)] for r, z in rows[:-1]]
    for k, (a, b) in enumerate(zip(P, P[1:])):
        for i in range(n):
            j = (i + 1) % n
            q = [a[i], a[j], b[j], b[i]]
            m.lit(q, "slate" if k > 1 else "void", sum(q, V()) / 4 - V((0, 0, 5)), 0.36, 0.4)
    for i in range(n):
        q = [P[-1][i], P[-1][(i + 1) % n], V((0, 0, 12.6))]
        m.lit(q, "slate", sum(q, V()) / 3 - V((0, 0, 5)), 0.36, 0.4)
    m.lit(P[0], "void", (0, 0, -1), 0.05, 0.1)
    # the brow, the ridge over the top, the face with its slit
    m.at(Matrix.Diagonal((1, 1.12, 1, 1)))
    m.hoop(8.0, 1.3, 1.5, "slate", 8, 22.5, 382.5, 7.6, u=0.5)
    m.at(Matrix())
    path = [(0, -8.6, 7.4), (0, -7.6, 9.4), (0, -5.0, 11.9), (0, 0, 13.3), (0, 5.0, 11.9), (0, 7.9, 8.6)]
    m.tube(path, [0.75] * 6, lambda i, k: m.g("slate", 0.32 + 0.14 * k), 4)
    y = -7.75
    m.box((0, y + 0.35, 4.2), (5.4, 0.7, 7), "navy", 0.05, 0.05)
    for s in (1, -1):
        m.plate([(s * 0.55, 0.2), (s * 3.3, 0.6), (s * 3.3, 5.2), (s * 0.55, 4.6)], 1.1, "slate", 0.14, u=0.44, y=y)
        q = [V((s * 3.2, y - 0.2, 0.6)), V((s * 6.9, -3.6, 0.8)), V((s * 7.0, -3.6, 5.6)), V((s * 3.2, y - 0.2, 5.2))]
        m.slab(q, 0.9, "slate", u=0.42)
        m.box((s * 7.5, 0.4, 5.6), (1.6, 3.4, 3.4), "void", 0.4, 0.4, 0.2)
    m.box((0, y - 0.2, 6.6), (1.4, 1.5, 2.6), "slate", 0.5, 0.4, 0.2)


def crown(m, c, k, row="purple", u=0.5):
    """The sign of the shadows: a crown of three points."""
    P = lambda *p: [(c[0] + k * a, c[1], c[2] + k * b) for a, b in p]
    m.slab(P((-2, -1.2), (2, -1.2), (2.5, 1.5), (1.15, 0.2), (0, 2.1), (-1.15, 0.2), (-2.5, 1.5)), 0.3, row, u=u, k=0.2)
    m.slab(P((-2, -2.0), (2, -2.0), (2, -1.55), (-2, -1.55)), 0.3, row, u=u, k=0.2)


def cloth(m, w, h, seed, row, cols=5, rows=5):
    """A torn flag that hangs from (0, 0, 0): its lower edge is in rags."""
    X = [w * (i / cols - 0.5) for i in range(cols + 1)]
    at = lambda i, j: V((X[i] * (1 - 0.05 * j), 0.05 * w * math.sin(i * 1.3 + j * 0.9 + seed) * min(1, j / 2), -h * (j / rows) * (1 if j < rows else 0.72 + 0.5 * rnd(i, seed)) - (0 if j else 0)))
    for j in range(rows):
        for i in range(cols):
            if j == rows - 1:  # rags
                a, b = at(i, j), at(i + 1, j)
                t = (a + b) / 2 + V((0.12 * w * (rnd(i, seed + 2) - 0.5), 0.02 * w, -h / rows * (0.7 + 1.5 * rnd(i, seed + 1))))
                q = [a, b, t]
            elif j == rows - 2 and rnd(i, seed + 3) > 0.8:
                continue  # a hole
            else:
                q = [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
            for s in (-1, 1):
                m.lit([p + V((0, 0.06 * s, 0)) for p in q], row, (0, s, 0), 0.5 + 0.09 * math.sin(1.9 * i + seed) - 0.03 * j, 0.2)


def pole(m, h, r=0.5):
    m.tube([(0, 0, -4), (0, 0, h * 0.5), (0, 0, h)], [r, r * 0.9, r * 0.8], lambda i, k: m.g("navy", 0.35 + 0.2 * k), 5)
    m.gem((0, 0, h + 1.6 * r), 1.4 * r, 4 * r, "slate", 4)


def banner(m):  # 46 high, its cloth 15 wide; the crown looks to -Y
    pole(m, 46, 0.85)
    m.tube([(-9, -1.2, 41), (9, -1.2, 41)], [0.6, 0.6], lambda i, k: m.g("navy", 0.35 + 0.2 * k), 5)
    for s in (1, -1):
        m.gem((s * 9, -1.2, 41), 0.9, 1.4, "slate", 4)
    m.at(MOVE(0, -1.6, 40.6))
    cloth(m, 15, 25, 3, "shadow")
    crown(m, (0, -1.0, -9.0), 1.7, u=0.55)
    m.at(Matrix())


def spear(m):  # stuck in the ground, 22 high
    m.tube([(0, 0, -3), (0, 0, 18)], [0.26, 0.24], lambda i, k: m.g("navy", 0.35 + 0.2 * k), 5)
    m.lathe([(0, 22.6, "slate"), (0.75, 19.2, "slate"), (0.34, 18.2, "slate"), (0.4, 17.4, "slate"), (0, 17.4, "slate")], 4, (0, 0, 0), 0, 0.45, 0.4)


def flags(m, seed):  # a line of small torn flags and spears for the back, 180 wide
    for i in range(9):
        x, h = -84 + 21 * i + 9 * rnd(i, seed), 17 + 15 * rnd(i, seed + 1)
        y = 12 * (rnd(i, seed + 4) - 0.5)
        m.at(MOVE(x, y, 0) @ ROT(22 * (rnd(i, seed + 2) - 0.5), "Y") @ ROT(12 * (rnd(i, seed + 5) - 0.5), "X"))
        pole(m, h, 0.34)
        if i % 3 != 2:
            m.tube([(-4, -0.4, h * 0.9), (4, -0.4, h * 0.9)], [0.3, 0.3], lambda a, k: m.g("navy", 0.3 + 0.15 * k), 4)
            m.at(m.m @ MOVE(0, -0.6, h * 0.89))
            cloth(m, 7, h * 0.5, seed + i, "shadow", 4, 4)
    m.at(Matrix())


def rubble(m, seed):  # 34 wide, 6 high: broken slabs and armour plates
    for i in range(9):
        x, y = -15 + 3.7 * i + 2 * rnd(i, seed), 7 * (rnd(i, seed + 1) - 0.5)
        s = 2.4 + 3.6 * rnd(i, seed + 2) * (1 - abs(i - 4) / 6)
        m.at(MOVE(x, y, 0.32 * s) @ ROT(70 * (rnd(i, seed + 3) - 0.5), "Y") @ ROT(50 * (rnd(i, seed + 4) - 0.5), "X") @ ROT(180 * rnd(i, seed + 5), "Z"))
        if i % 3 == 0:
            m.box((0, 0, 0), (2.4 * s, 1.5 * s, 0.7 * s), "slate", 0.34, 0.4, 0.14)
        else:
            m.chunk((0, 0, 0), s, "void" if i % 2 else "slate", seed + i, 0.32)
    m.at(Matrix())
    for i in range(12):
        m.chunk((-20 + 40 * rnd(i, seed + 7), 14 * (rnd(i, seed + 8) - 0.6), 0.2), 0.5 + 0.8 * rnd(i, seed + 9), "void", i, 0.34)


def ridge(m, seed=0):  # 320 wide, up to 22 high: the heaps of the battle far behind
    N = 26
    H = [3 + 15 * rnd(i, seed) ** 1.6 for i in range(N + 1)]
    X = [-160 + 320 * i / N for i in range(N + 1)]
    for i in range(N):
        a, b, h0, h1 = X[i], X[i + 1], H[i], H[i + 1]
        m.lit([(a, -10, 0), (b, -10, 0), (b, 0, h1), (a, 0, h0)], "navy", (0, -1, 0.5), 0.3, 0.4)
        m.lit([(a, 10, 0), (b, 10, 0), (b, 0, h1), (a, 0, h0)], "navy", (0, 1, 0.5), 0.2, 0.3)
        if i % 2:
            h = 12 + 14 * rnd(i, seed + 1)
            m.tube([(a, -2, h0 * 0.6), (a + 7 * (rnd(i, seed + 2) - 0.5), -2, h0 * 0.6 + h)], [0.4, 0.25], lambda j, k: m.g("navy", 0.15 + 0.1 * k), 3)


def ground(m):  # 90 x 70 of broken wet stone, seen from a hand above it
    nx, ny = 30, 24
    P = [[V((-45 + 90 * (i + 0.6 * (rnd(i + 37 * j, 1) - 0.5)) / nx, -35 + 70 * (j + 0.6 * (rnd(i + 37 * j, 2) - 0.5)) / ny, -0.05 - 0.5 * rnd(i + 37 * j, 3) ** 2)) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]
            for q in ((a, b, c), (a, c, d)):
                n = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
                m.face(q, m.g("slate", 0.2 + 2.6 * abs(n.x + 0.6 * n.y) * (0.4 + 0.6 * rnd(i * 3 + j * 91, 5))))


def gleam(m):  # the wet edges of the same stones: thin broken dashes, 90 x 70
    for i in range(150):
        x, y = -45 + 90 * rnd(i, 1), -35 + 70 * rnd(i, 2)
        a = 0.5 * (rnd(i, 3) - 0.5)
        w = 0.2 + 1.2 * rnd(i, 4) ** 3
        m.at(MOVE(x, y, 0.02) @ ROT(math.degrees(a), "Z"))
        m.box((0, 0, 0), (w, 0.04 + 0.07 * rnd(i, 5), 0.04), "white", 0.6, 0.1)
    m.at(Matrix())


# His shadow ----------------------------------------------------------------------------------------------------------------------------------------------------

def shadow(m):
    """Lies on the floor from his feet to -Y, 30 long: legs, the coat, the feathers, the ragged hair."""
    R = [(-1.7, 0), (-2.0, 4), (-3.4, 6.5), (-3.0, 11), (-2.3, 15.5), (-3.6, 19.5), (-4.6, 20.4), (-3.4, 22), (-1.5, 22.6), (-1.9, 24.4), (-3.2, 25.6), (-2.2, 26.6), (-2.6, 28.6), (-1.0, 28.4), (-0.4, 30.4)]
    L = [(1.7, 0), (2.0, 4), (3.6, 6.2), (3.1, 11), (2.4, 15.5), (4.9, 18), (4.4, 19.2), (5.6, 20.6), (3.6, 22.3), (1.5, 22.6), (2.0, 24.4), (3.0, 26), (2.0, 27), (2.0, 29), (0.7, 28.8)]
    for a, b, c, d in zip(R, R[1:], L[1:], L):
        m.face([V((a[0], -a[1], 0.03)), V((b[0], -b[1], 0.03)), V((c[0], -c[1], 0.03)), V((d[0], -d[1], 0.03))][::-1], m.g("void", 0.0))


def eyes(m):
    """Two narrow slanted eyes that lie flat, 5 wide: the outer corners higher (further to -Y)."""
    for s in (1, -1):
        m.slab([V((s * a, -b, 0.08)) for a, b in ((0.55, -0.1), (1.3, -0.28), (2.6, 0.75), (1.5, 0.42))], 0.08, "white", u=0.7, k=0.1)


# The army ------------------------------------------------------------------------------------------------------------------------------------------------------

def spots(seed):  # 32 soldiers on 46 x 26: where, turn, size, spear?
    for j in range(4):
        for i in range(8):
            k = i + 8 * j
            yield k, -20.1 + 5.75 * i + 2.6 * (rnd(k, seed) - 0.5) + (2.8 if j % 2 else 0), -9.75 + 6.5 * j + 2.2 * (rnd(k, seed + 1) - 0.5), 22 * (rnd(k, seed + 2) - 0.5), 0.92 + 0.16 * rnd(k, seed + 3), rnd(k, seed + 4) > 0.45


def crowd(m, seed):
    for k, x, y, a, s, armed in spots(seed):
        m.at(MOVE(x, y, 0) @ ROT(a, "Z") @ Matrix.Scale(s, 4))
        m.lathe([(0, 11.1, "slate"), (0.95, 9.5, "slate"), (0.98, 8.3, "void"), (0.6, 7.7, "void"), (0, 7.7, "void")], 6, (0, 0, 0), 0, 0.42, 0.4)
        m.lathe([(0.7, 8.0, "void"), (2.1, 7.5, "slate"), (2.3, 6.4, "slate"), (1.4, 5.6, "void"), (1.3, 4.4, "void"), (1.9, 0, "void"), (0, 0, "void")], 6, (0, 0, 0), 0, 0.38, 0.4)
        if armed:
            m.tube([(-2.5, -0.6, 0), (-2.5, -0.6, 13)], [0.16, 0.16], lambda i, q: m.g("navy", 0.3 + 0.2 * q), 3)
            m.lathe([(0, 15.6, "slate"), (0.45, 13.6, "slate"), (0, 12.8, "slate")], 4, (-2.5, -0.6, 0), 0, 0.45, 0.4)
    m.at(Matrix())


def crowd_glow(m, seed):
    for k, x, y, a, s, armed in spots(seed):
        m.at(MOVE(x, y, 0) @ ROT(a, "Z") @ Matrix.Scale(s, 4))
        for d in (1, -1):
            m.face([V((d * u, -0.98, v)) for u, v in ((0.12, 8.62), (0.72, 8.95), (0.6, 8.66), (0.2, 8.46))][::-d], m.g("white", 0.7))
            h = 1.1 + 1.5 * rnd(k, 7 + d)
            m.leaf((d * 1.9, 0.2, 6.8), (d * (2.4 + 0.4 * rnd(k, 9)), 0.4, 7.2 + h), (0, 1, 0) if False else (1, 0, 0), 0.75, rows=("white", "white"), lo=0.5, hi=0.8)
    m.at(Matrix())


# The cut -------------------------------------------------------------------------------------------------------------------------------------------------------

def cut(m):  # 60 long, a needle at both ends
    m.ribbon([(-30, 0, 0), (-14, 0, 0.35), (4, 0, 0.45), (18, 0, 0.3), (30, 0, 0)], [0, 0.34, 0.5, 0.32, 0], (0, -1, 0), 0.4, ("white", "white"), 0.5, 1.0)


def plate(m, seed):  # a splinter of armour, 3 wide
    n = 5
    P = [(1.5 * (0.7 + 0.5 * rnd(i, seed)) * math.cos(math.tau * i / n), 1.7 * (0.7 + 0.5 * rnd(i, seed + 1)) * math.sin(math.tau * i / n)) for i in range(n)]
    m.plate(P, 0.9, "slate", 0.3, u=0.42)


PROPS = {"KnlHelm": night(helm, 0.8), "KnlBanner": night(banner, 0.85), "KnlSpearStuck": night(spear, 0.7), "KnlFlags": night(lambda m: flags(m, 1)), "KnlFlagsB": night(lambda m: flags(m, 21)), "KnlRubble": night(lambda m: rubble(m, 2), 0.75), "KnlRubbleB": night(lambda m: rubble(m, 14), 0.75),
         "KnlRidge": ridge, "KnlGround": ground, "KnlGleam": gleam, "KnlShadow": shadow, "KnlShadowEyes": eyes, "KnlCrowd": night(lambda m: crowd(m, 3), 0.45), "KnlCrowdB": night(lambda m: crowd(m, 33), 0.45),
         "KnlCrowdGlow": lambda m: crowd_glow(m, 3), "KnlCrowdBGlow": lambda m: crowd_glow(m, 33), "KnlCut": cut, "KnlPlateA": night(lambda m: plate(m, 2), 0.5), "KnlPlateB": night(lambda m: plate(m, 8), 0.5), "KnlPlateC": night(lambda m: plate(m, 17), 0.5)}
