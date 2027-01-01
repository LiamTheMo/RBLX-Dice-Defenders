"""Boss RB8 Black Ferryman, in match studs (boss 12 tall, die 4): the black wave, the drowned lantern, soul lights, his boat, dark water with cold light on its crests.
Mockup: _overhaul_v3/uruk/RB8_BlackFerryman.png. FerRing, FerDrop, FerFoam and FerBurst belong to the two drowned kings (Boss/DrownedLook.luau)."""

COLD, FLAT = ("cyan", "white"), ((1, 0, 0), (0, 1, 0))
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def wave(m):  # breaking wave that runs to -Y (floor at the origin, 11 wide, 9 tall)
    prof = [(5.6, 0), (4.2, 2.2), (2.6, 4.6), (0.9, 6.6), (-1.2, 7.9), (-3.2, 7.7), (-4.5, 6.3), (-4.2, 5.4), (-2.9, 6.0), (-1.3, 5.6), (-0.4, 4.0), (-0.5, 2.0), (-1.7, 0.5), (-3.0, 0)]
    xs = [-5.5, -3.9, -2.0, 0, 2.0, 3.9, 5.5]
    ks = [0.42, 0.74, 0.95, 1.06, 0.93, 0.78, 0.4]
    rows = [[V((x, y * (0.72 + 0.28 * k) + 0.5 * math.sin(x * 1.3), z * k)) for y, z in prof] for x, k in zip(xs, ks)]
    n = len(prof)
    for i in range(len(xs) - 1):
        for j in range(n - 1):
            a, b, c, d = rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]
            mid = V((xs[i] + xs[i + 1], 0, 0)) / 2 + V((0, 0.6, 3.6))
            o = (a + b + c + d) / 4 - mid
            if 7 <= j <= 11:  # the hollow under the crest looks forward and down
                o = V((0, -1, -0.2 if j < 9 else 0.4))
            m.lit([a, b, c, d], "cyan" if 4 <= j <= 6 else "pitch", o, 0.62 if j < 7 else 0.42)
    for r, s in ((rows[0], -1), (rows[-1], 1)):
        m.lit(r, "pitch", (s, 0, 0), 0.5)
    for i, x in enumerate((-5.0, -3.8, -2.6, -1.3, 0.0, 1.3, 2.6, 3.8, 5.0)):  # its crest burns cold
        k = 1 - 0.012 * x * x
        m.ribbon([(x, -2.4 * k, 7.6 * k), (x + 0.3, -4.4 * k, 7.9 * k), (x + 0.7, -5.6 - 0.6 * (i % 2), (6.2 + 1.2 * (i % 2)) * k)], [1.5, 1.3, 0], (0, -0.5, 1), 0.5, COLD, 0.7, 0.6)
    for s in (-1, 1):  # and runs down its ends
        m.ribbon([(s * 5.4, 0.6, 5.0), (s * 6.4, -0.6, 2.8), (s * 8.0, -1.6, 1.2), (s * 9.4, -2.0, 0.1)], [1.2, 1.4, 1.0, 0], (0, -0.6, 1), 0.5, COLD, 0.65, 0.5)
    for i, x in enumerate((-5.6, -2.2, 1.6, 5.2)):
        m.gem((x, -5.4, 9.2 + 0.8 * (i % 2)), 0.36, 0.62, "cyan", 4, 0.4, 0.75)


def lantern(m, k=1.0, z0=0.0):
    """Six-sided lamp hanging from its ring (ring at z0 + 4.6)."""
    B = m.m.copy()
    m.at(B @ MOVE(0, 0, z0) @ Matrix.Scale(k, 4))
    m.lathe([(0, 4.3, "gloom"), (0.5, 4.2, "gloom"), (1.7, 3.3, "gloom"), (1.75, 3.0, "gloom"), (0, 3.0, "gloom")], 6, u=0.5)
    m.lathe([(0, 0.6, "gloom"), (1.6, 0.6, "gloom"), (1.75, 0.2, "gloom"), (1.2, -0.3, "gloom"), (0, -0.5, "gloom")], 6, u=0.5)
    m.lathe([(0, 2.95, "cyan"), (1.12, 2.9, "cyan"), (1.12, 0.7, "cyan"), (0, 0.65, "cyan")], 6, u=0.7)
    for i in range(6):
        p = P(60 * i, 1.45)
        m.tube([p + V((0, 0, 0.5)), p + V((0, 0, 3.1))], [0.16, 0.16], lambda t, q: m.g("gloom", 0.45 + 0.14 * (q % 2)), 4)
    m.at(B)


def strokes(m, seed, r0, r1, n, w, z=0.18, L=62, grow=0.6):  # short strokes of light on the water
    for i in range(n):
        a, r = 360 * i / n + 23 * math.sin(i * 2.1 + seed), r0 + (r1 - r0) * abs(math.sin(i * 1.9 + seed))
        m.arc(r, a, a + L * (0.7 + 0.3 * math.sin(i * 2.7)), w, COLD, 0.2, 7, FLAT, (0, 0, z), grow=grow, peak=0.4, lo=0.75, hi=0.6)


def post(m):  # breakable: his crook in the black water, the lantern on it (floor at the origin, 9 wide, 14 tall)
    m.lathe([(0, 0.35, "pitch"), (3.6, 0.3, "pitch"), (4.4, 0, "pitch"), (0, -0.1, "pitch")], 14, u=0.5)
    strokes(m, 1, 3.0, 4.3, 5, 0.42, 0.4)
    m.tube([(2.2, 0.6, 0), (2.2, 0.6, 6.0), (2.1, 0.5, 11.0), (1.5, 0.3, 13.0), (0.3, 0.1, 13.4), (-0.4, 0, 12.4)], [0.62, 0.56, 0.52, 0.48, 0.42, 0.3], lambda t, k: m.g("wood", 0.45 + 0.14 * (k % 3)), 6)
    for z in (2.0, 7.4, 10.6):
        m.lathe([(0, z + 0.55, "gloom"), (0.85, z + 0.45, "gloom"), (0.85, z - 0.45, "gloom"), (0, z - 0.55, "gloom")], 4, (2.18, 0.58, 0), u=0.55)
    m.tube([(-0.2, 0, 12.6), (-0.4, 0, 11.4)], [0.12, 0.12], lambda t, k: m.g("gloom", 0.5), 4)
    m.at(MOVE(-0.4, 0, 0))
    lantern(m, 1.45, 4.9)
    m.at(Matrix())


def soul(m):  # cold flame on a crystal (its foot at the origin, 4.6 tall)
    m.gem((0, 0, 1.1), 0.85, 1.15, "cyan", 5, 0.3, 0.72)
    m.flame((0, -0.15, 0.8), 3.9, 1.5, 0.26, ("cyan", "cyan"), thick=0.6, lo=0.75, hi=0.45)
    m.flame((0.15, -0.5, 1.0), 2.1, 0.8, 0.22, ("white", "cyan"), thick=0.4, lo=0.8, hi=0.7)


def hull(m, x0, x1, n=8, torn=0):  # planked hull along X from x0 to x1 (waterline at the origin, bow and stern at +-9); torn = the broken end
    w = lambda x: 2.9 * max(1 - (abs(x) / 9.0) ** 2.4, 0.03)
    lo, hi = lambda x: -0.5 + 0.018 * x * x, lambda x: 2.2 + 0.034 * x * x
    xs = [x0 + (x1 - x0) * i / n for i in range(n + 1)]
    if torn:
        xs[-1 if torn > 0 else 0] -= 0.0
    for i in range(n):
        a, b = xs[i], xs[i + 1]
        g = 0.42 + 0.1 * (i % 2)
        m.lit([(a, -w(a) * 0.55, lo(a)), (b, -w(b) * 0.55, lo(b)), (b, w(b) * 0.55, lo(b)), (a, w(a) * 0.55, lo(a))], "bark", (0, 0, -1), 0.4)
        m.lit([(a, -w(a) * 0.5, lo(a) + 0.5), (b, -w(b) * 0.5, lo(b) + 0.5), (b, w(b) * 0.5, lo(b) + 0.5), (a, w(a) * 0.5, lo(a) + 0.5)], "bark", (0, 0, 1), g)
        for s in (-1, 1):
            o, q = lambda x, z: (x, s * w(x) * z[0], z[1]), lambda x: [(0.55, lo(x)), (0.85, (lo(x) + hi(x)) / 2), (1.0, hi(x))]
            for k in range(2):
                m.lit([o(a, q(a)[k]), o(b, q(b)[k]), o(b, q(b)[k + 1]), o(a, q(a)[k + 1])], "wood" if k else "bark", (0, s, -0.2), g + 0.06)
                m.lit([o(a, (q(a)[k][0] * 0.9, q(a)[k][1] + 0.2)), o(b, (q(b)[k][0] * 0.9, q(b)[k][1] + 0.2)), o(b, (q(b)[k + 1][0] * 0.9, q(b)[k + 1][1])), o(a, (q(a)[k + 1][0] * 0.9, q(a)[k + 1][1]))], "bark", (0, -s, 0.4), g - 0.1)
            m.tube([(a, s * w(a), hi(a)), (b, s * w(b), hi(b))], [0.34, 0.34], lambda t, k: m.g("wood", 0.55 + 0.1 * (k % 2)), 4)
    if torn:
        x = xs[-1] if torn > 0 else xs[0]
        for i in range(5):  # splinters at the break
            y = w(x) * (-0.8 + 0.4 * i)
            m.spike((x - 0.3 * torn, y, (0.2, 1.4)[i in (0, 4)]), (torn, 0, 0.1 * (i - 2)), 0.5, (2.4, 1.3, 1.9)[i % 3], (0, 0, 0), ("wood", "bark"), 4, 0.35)


def boat(m):  # his boat (18 long along X)
    hull(m, -9.0, 9.0, 10)
    for x in (-5.4, 5.4):
        m.box((x, 0, 1.7), (1.1, 4.6 * (1 - (abs(x) / 9) ** 2.4), 0.35), "wood", 0.5, chamfer=0.15)


def hat(m, c, tilt=0):  # his straw hat
    base = m.m.copy()
    m.at(base @ MOVE(*c) @ ROT(tilt, "Y"))
    m.lathe([(0, 2.7, "sand"), (1.7, 1.42, "teal"), (1.8, 1.35, "teal"), (2.2, 1.0, "sand"), (3.7, 0.1, "sand"), (3.5, -0.2, "brass"), (0, 0.6, "brass")], 9, u=0.5)
    for i in range(9):
        a = 40 * i + 20
        m.spike(P(a, 3.4, 0.0), P(a, 0.35) + V((0, 0, -1)), 0.2, 0.9, (0, 0, 0), ("sand", "brass"), 4, 0.4)
    m.at(base)


def ripple(m):  # thin rings of cold light (floor at the origin, 21 wide)
    for r, w in ((5.4, 0.42), (7.8, 0.36), (10.2, 0.3)):
        for a, b in ((8, 150), (172, 262), (280, 352)):
            m.arc(r, a + 9 * r, b + 9 * r, w, COLD, 0.16, 14, FLAT, (0, 0, 0.16), lo=0.7, hi=0.6)


def whirl(m):  # black water that turns (floor at the origin, 23 wide)
    n = 22
    rim, mid = [P(360 * i / n, 11.0 + 0.5 * math.sin(i * 2.4), 0.05) for i in range(n)], [P(360 * i / n, 9.0, 0.5) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        m.lit([rim[i], rim[j], mid[j], mid[i]], "pitch", rim[i] + V((0, 0, 6)), 0.5)
        m.lit([mid[i], mid[j], V((0, 0, 0.15))], "pitch", (0, 0, 1), 0.3 + 0.16 * (i % 2))
    for i in range(6):
        m.arc(8.8, 60 * i, 60 * i + 105, 1.5, ("pitch", "tar"), 0.8, 9, FLAT, (0, 0, 0.5), grow=-4.6, peak=0.4, lo=0.5, hi=0.9)
    for i in range(7):  # crests like flames
        a = 51.4 * i + 12
        m.arc(9.6 - 1.0 * (i % 2), a, a + 60, 1.15, COLD, 0.6, 9, FLAT, (0, 0, 0.75), grow=1.2, peak=0.35, lo=0.7, hi=0.6)
        p = P(a + 44, 10.4 - 1.0 * (i % 2), 0.8)
        m.ribbon([p, p + P(a + 100, 1.6, 0.5), p + P(a + 112, 3.2, 1.0)], [1.0, 0.8, 0], (0, 0, 1), 0.4, COLD, 0.7, 0.6)
    strokes(m, 2, 3.0, 5.6, 5, 0.5, 0.9)


def swell(m):  # the wave that lifts his boat (floor at the origin, front to -Y, 26 wide, 5 tall)
    n = 16
    top = lambda q: 3.0 + 1.5 * math.sin(q * 9.0 + 1.0) * math.sin(math.pi * q)
    X = lambda q: 13.0 * (2 * q - 1)
    k = lambda q: math.sin(math.pi * min(max(q, 0.02), 0.98)) ** 0.6
    for i in range(n):
        a, b = i / n, (i + 1) / n
        fa, fb = (X(a), -5.4 * k(a), 0), (X(b), -5.4 * k(b), 0)
        ta, tb = (X(a), -3.4 * k(a), top(a) * k(a)), (X(b), -3.4 * k(b), top(b) * k(b))
        ba, bb = (X(a), 4.4 * k(a), 0), (X(b), 4.4 * k(b), 0)
        m.lit([fa, fb, tb, ta], "pitch", (0, -1, 0.5), 0.44 + 0.12 * (i % 2))
        m.lit([ta, tb, bb, ba], "pitch", (0, 0.6, 1), 0.4)
        p = V(ta)
        m.ribbon([p + V((0, -0.2, 0)), p + V((0.9, -1.0, 0.7)), p + V((2.2, -1.5, 0.9 + 0.9 * (i % 2)))], [1.5, 1.3, 0], (0, -1, 0.6), 0.5, COLD, 0.7, 0.6)
    for s in (-1, 1):
        m.ribbon([(s * 9.6, -3.2, 1.8), (s * 11.2, -3.4, 3.2), (s * 11.0, -3.4, 5.2)], [1.6, 1.3, 0], (0, -1, 0), 0.5, COLD, 0.7, 0.6)
    strokes(m, 3, 9.0, 11.6, 6, 0.5, 0.2)


def lamps(m):  # the arc his lantern draws, four lamps on it (centre at the origin, front to -Y, 18 wide)
    m.arc(8.0, 8, 168, 2.0, COLD, 0.5, 14, lo=0.6, hi=0.75, peak=0.45, ends=(0, 0.15))
    for a in (158, 118, 78, 38):
        c = (8.0 * math.cos(math.radians(a)), -0.5, 8.0 * math.sin(math.radians(a)))
        m.at(MOVE(c[0], c[1], c[2]) @ ROT(0.35 * (90 - a), "Y") @ MOVE(0, 0, -3.2))
        lantern(m, 0.72)
    m.at(Matrix())


def tower(m):  # the river stands up and winds round him (floor at the origin, 22 wide, 19 tall); low where the viewer looks in
    n = 30
    at = lambda t, dz=0.0, dr=0.0: P(-150 + 470 * t, 9.8 - 0.6 * t + dr, 1.0 + 15.5 * t ** 1.5 + dz)
    k = lambda t: min(1.0, 5 * t, 4 * (1 - t))
    for i in range(n):
        a, b = i / n, (i + 1) / n
        ha, hb = 4.6 * k(a) + 0.02, 4.6 * k(b) + 0.02
        o = P(-150 + 470 * (a + b) / 2, 1)
        la, lb, ta, tb = at(a, -ha * 0.5, 0.9 * k(a)), at(b, -hb * 0.5, 0.9 * k(b)), at(a, ha * 0.5), at(b, hb * 0.5)
        ma, mb = at(a, 0, 1.4 * k(a)), at(b, 0, 1.4 * k(b))
        m.lit([la, lb, mb, ma], "pitch", o - V((0, 0, 0.4)), 0.4 + 0.12 * (i % 2))
        m.lit([ma, mb, tb, ta], "pitch", o + V((0, 0, 0.6)), 0.5 + 0.12 * (i % 2))
        m.lit([la, lb, tb, ta], "pitch", -o, 0.46 + 0.12 * (i % 2))
        if 0 < i < n - 1:  # crest
            q = V(ta)
            m.ribbon([q - V((0, 0, 0.5)), q + P(-150 + 470 * a + 80, 1.4, 0.7), q + P(-150 + 470 * a + 92, 3.0, 0.9 + 0.8 * (i % 2))], [1.7 * k(a), 1.4 * k(a), 0], o, 0.6, COLD, 0.7, 0.6)


def wreck(m):  # what stays of him: his boat in two, his hat, his lantern (floor at the origin, front to -Y, 24 wide)
    m.at(MOVE(7.4, 1.6, 0.9) @ ROT(-14, "Z") @ ROT(-13, "Y") @ MOVE(-4.6, 0, 0))
    hull(m, 1.4, 8.9, 5, -1)
    m.at(MOVE(-7.4, 1.6, 0.9) @ ROT(16, "Z") @ ROT(13, "Y") @ MOVE(4.6, 0, 0))
    hull(m, -8.9, -1.4, 5, 1)
    m.at(Matrix())
    m.lathe([(0, 0.25, "pitch"), (9.5, 0.2, "pitch"), (12.0, 0, "pitch"), (0, -0.1, "pitch")], 20, u=0.5)
    hat(m, (0, -2.2, 0.8), 6)
    m.at(MOVE(3.8, -4.6, 0.7) @ ROT(24, "Y"))
    lantern(m, 0.95)
    m.at(Matrix())
    strokes(m, 1, 3.6, 11.0, 11, 0.42, 0.34, 48)
    for i, (x, y) in enumerate(((-4.6, -4.6), (8.4, -4.0), (-1.6, 4.6))):
        m.at(MOVE(x, y, 0.4) @ ROT(40 * i + 20, "Z"))
        m.box((0, 0, 0), (2.0, 0.9, 0.3), "wood", 0.5, chamfer=0.15)
    m.at(Matrix())


def splash(m):  # crown of black water with cold tips round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d, k = P(a, 1), 1 - 0.6 * front
        h = (5.2 if i % 2 else 3.6) * k
        m.ribbon([d * 2.8 + V((0, 0, -0.3)), d * 3.3 + V((0, 0, h * 0.55)), d * 4.6 + V((0, 0, h))], [1.7, 1.3, 0], d + V((0, 0, 0.4)), 0.5, ("pitch", "tar") if i % 2 else COLD, 0.6, 0.75)
        if i % 3 == 0:
            m.gem(d * 5.0 + V((0, 0, h + 0.5)), 0.32, 0.55, "cyan", 4, 0.4, 0.75)


def ring(m):  # ripples of black water round his feet (floor at the origin, 17 wide)
    wob = lambda f, p: (lambda i: 1 + 0.05 * math.sin(i * f + p))
    m.hoop(8.4, 1.0, 0.6, "tar", 26, wob=wob(1.4, 0), u=0.6)
    m.hoop(6.6, 0.55, 0.5, "teal", 24, wob=wob(1.1, 1), u=0.45)
    for i in range(6):
        a = 60 * i + 12
        m.spike(P(a, 7.7, 0.3), P(a, 0.5) + V((0, 0, 1)), 0.5, 1.5, (0, 0, 0), ("ash", "teal"), 4, 0.4)


def drop(row, k=1.0):
    def draw(m):  # drop (centre at the origin)
        m.lathe([(0, 1.5 * k, row), (0.42 * k, 0.55 * k, row), (0.8 * k, -0.2 * k, row), (0.55 * k, -0.85 * k, row), (0, -1.05 * k, row)], 6, u=0.6)
    return draw


def burst(m):  # crown of black water round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d, k = P(a, 1), 1 - 0.6 * front
        h = (4.8 if i % 2 else 3.4) * k
        m.tube([d * 2.8 + V((0, 0, -0.3)), d * 3.2 + V((0, 0, h * 0.5)), d * 4.4 + V((0, 0, h))], [0.85, 0.7, 0], lambda t, q: m.g("tar", 0.4 + 0.14 * (q % 3) + 0.35 * t), 5)
        m.orb(d * 4.9 + V((0, 0, h + 0.4)), 0.4, "mint" if i % 3 == 0 else "ash", 0, u=0.6)


def pool(m):  # still black water that holds a die, rings of light on it (floor at the origin, 8.6 wide)
    m.lathe([(0, 0.2, "pitch"), (3.6, 0.18, "pitch"), (4.3, 0, "pitch"), (0, -0.1, "pitch")], 16, u=0.5)
    for r, w in ((2.95, 0.3), (3.9, 0.34)):
        for a in (10, 130, 250):
            m.arc(r, a + 30 * r, a + 30 * r + 96, w, COLD, 0.16, 8, FLAT, (0, 0, 0.3), lo=0.75, hi=0.6)


PROPS = {"FerWave": wave, "FerPost": post, "FerSoul": soul, "FerBoat": boat, "FerRing": ring, "FerDrop": drop("tar"), "FerFoam": drop("ash", 0.7), "FerBurst": burst, "FerPool": pool,
         "FerRipple": ripple, "FerWhirl": whirl, "FerSwell": swell, "FerLamps": lamps, "FerTower": tower, "FerWreck": wreck, "FerSplash": splash,
         "FerBit": lambda m: m.gem((0, 0, 0), 0.5, 0.95, "cyan", 4, 0.4, 0.75)}
