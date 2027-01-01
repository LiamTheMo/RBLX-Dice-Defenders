"""Boss W2B1 Scythe Demon, in match studs (boss 12 tall, die 4): faceted crimson sickles with a lime edge, thorn vines and pods, the gyre heart, torn floor."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def sickle(m, r, w, a0=-62, a1=78, th=1.0, n=9, c=(0, 0)):
    """Thick faceted sickle in the x-z plane: crimson body, lime outer edge towards the point, tip at a1."""
    def half(rr, ww, lo, hi, thick, rows, b0, b1, peak, u0, u1):
        m.arc(rr, b0, b1, ww, rows, thick, hi, ((1, 0, 0), (0, 0, 1)), (c[0], 0, c[1]), peak=peak, lo=u0, hi=u1)
    half(r, w, 0, n, 0.36 * w * th, ("crimson", "wine"), a0, a1, 0.42, 0.34, 0.8)
    half(r + 0.36 * w, 0.42 * w, 0, n, 0.3 * w * th, ("lime", "lime"), a0 + 34, a1 - 3, 0.5, 0.45, 0.8)


def blade(m):  # the big sickle, ~12 studs from heel to point; centre = middle of the back
    sickle(m, 7.0, 3.4, c=(-6.4, -0.8), n=10)


def fang(m):  # small sickle that floats beside him
    sickle(m, 3.2, 1.35, c=(-2.9, -0.3), n=7, th=1.15)


def wheel(m):  # five sickles in a pinwheel, facing the viewer (reaper's knot)
    for i in range(5):
        m.at(ROT(72 * i, "Y") @ MOVE(0, 0.18 * (i % 2), 1.0) @ ROT(-34, "Y"))
        sickle(m, 2.9, 1.5, -80, 62, 1.0, 7, (-1.1, 0.6))
    m.at(Matrix())
    m.gem((0, -0.35, 0), 0.75, 0.9, "crimson", 6, u=0.62)


def heart_shape(k):
    return [(x * k, z * k) for x, z in ((0, 1.35), (0.75, 2.15), (1.75, 2.1), (2.45, 1.2), (2.2, 0.0), (1.2, -1.45), (0, -2.75), (-1.2, -1.45), (-2.2, 0.0), (-2.45, 1.2), (-1.75, 2.1), (-0.75, 2.15))]


def heart(m):  # cut crimson heart, centre at the origin
    pts, D = heart_shape(1.0), 1.25
    for s in (-1, 1):
        c = V((0, s * D, 0.1))
        ring = [V((x * 0.52, s * D * 0.86, z * 0.52 + 0.1)) for x, z in pts]
        for i in range(12):
            a, b = pts[i], pts[(i + 1) % 12]
            A, B, q, r = V((a[0], 0, a[1])), V((b[0], 0, b[1])), ring[(i + 1) % 12], ring[i]
            m.lit([A, B, q, r], "crimson", (A + B) / 2 + V((0, s * 2, 0)), 0.52, 0.5)
            m.lit([r, q, c], "crimson", V((0, s, 0)) + (A + B) * 0.12, 0.62, 0.5)


def cradle(m):  # the heart held by two lime-edged sickles on thorn roots (floor at the origin)
    m.at(MOVE(0, 0, 5.1))
    heart(m)
    for s in (Matrix(), MIRROR):
        m.at(s @ MOVE(1.0, 0, 3.9) @ ROT(8, "Y"))
        sickle(m, 3.3, 1.5, -88, 40, 1.0, 8, (-0.6, 0.4))
    m.at(Matrix())
    for i in range(6):
        a = 60 * i + 14
        m.spike(P(a, 1.1, -0.2), (P(a, 1.0) + V((0, 0, 0.75))).normalized(), 0.5, 2.6, P(a, 0.5, -0.9), ("moss", "lime"), 4, 0.35)


def vine_ring(m, r, rad, n=18, z=0.35, row="lime", every=2):
    """Thorned bramble lying in a ring."""
    m.tube([P(360 * i / n, r * (1 + 0.07 * math.sin(i * 1.7)), z + 0.22 * math.sin(i * 2.1)) for i in range(n + 1)], [rad] * (n + 1), lambda t, k: m.g(row if k % 2 else "moss", 0.42 + 0.2 * (k % 3) / 2), n=5)
    for i in range(0, n, every):
        a = 360 * i / n + 8
        s = 1 if i % 4 else -0.6
        m.spike(P(a, r, z), (P(a, s) + V((0, 0, 0.9))).normalized(), rad * 0.85, 1.05, rows=("lime", "moss"), n=4, lo=0.5)


def pod(m):  # open thorn pod round a die: crimson petals in front, a lime thorn shell behind (floor at the origin)
    vine_ring(m, 3.5, 0.34)
    for a in (-150, -118, -62, -30):  # petals: low, so the die's face stays readable
        d, t = P(a, 1), P(a + 90, 1)
        m.leaf(d * 2.5 + V((0, 0, 0.1)), d * 3.5 + V((0, 0, 3.0)), t, 2.3, d * 0.8, ("crimson", "wine"), 0.22, 0.4, 0.85)
    for i, a in enumerate((22, 56, 90, 124, 158)):  # shell
        d, t = P(a, 1), P(a + 90, 1)
        h = 5.4 if i % 2 == 0 else 4.7
        m.leaf(d * 2.7, d * 2.2 + V((0, 0, h)), t, 2.7, d * 1.5, ("lime", "moss"), 0.3, 0.38, 0.72)
        for z, w in ((1.7, 1.0), (3.2, 0.85)):
            m.spike(d * 3.75 + V((0, 0, z)), (d + V((0, 0, 0.55))).normalized(), 0.4 * w, 1.2 * w, rows=("lime", "moss"), n=4, lo=0.5)


def seed(m):  # the closed bulb the player taps (floor at the origin)
    for layer, (n, r, h, w, row, bulge) in enumerate(((6, 1.35, 4.6, 1.9, ("lime", "moss"), 1.0), (5, 1.7, 3.0, 2.0, ("crimson", "wine"), 1.1))):
        for i in range(n):
            a = 360 * i / n + 30 * layer - 90
            d, t = P(a, 1), P(a + 90, 1)
            m.leaf(d * r * 0.7 + V((0, 0, 0.35)), d * (0.15 if layer == 0 else 1.75) + V((0, 0, h)), t, w, d * bulge, row, 0.34, 0.4, 0.8)
    m.spike((0, 0, 3.6), (0, 0, 1), 0.6, 2.2, rows=("lime", "moss"), n=5, lo=0.6)
    m.lathe([(0, 3.8, "moss"), (1.1, 3.2, "moss"), (1.7, 1.8, "moss"), (1.1, 0.4, "moss"), (0, 0.2, "moss")], 8, u=0.4)
    for i in range(5):  # curled roots with leaves
        a = 72 * i - 54
        m.tube([P(a, 0.5, 0.4), P(a + 6, 1.8, 0.55), P(a + 22, 2.9, 0.25), P(a + 40, 3.3, 0.5)], [0.42, 0.34, 0.24, 0], lambda t, k: m.g("lime" if k % 2 else "moss", 0.45), n=5)
        m.leaf(P(a + 14, 2.4, 0.4), P(a + 2, 4.1, 0.8), (0, 0, 1) if i % 2 else P(a + 90, 1), 1.0, (0, 0, 0.4), ("lime", "moss"), 0.25, 0.45, 0.75)


def bramble(m):  # one thorn runner 10 long that races over the floor towards -Y
    path = [V((0.9 * math.sin(i * 1.15), 5 - i * 1.0, 0.35 + 0.45 * abs(math.sin(i * 0.9)))) for i in range(11)]
    m.tube(path, [0.28, 0.4, 0.46, 0.5, 0.5, 0.5, 0.5, 0.46, 0.4, 0.28, 0], lambda t, k: m.g("lime" if k % 2 else "moss", 0.45 + 0.12 * (k % 3)), n=5)
    for i in range(1, 10):
        s = 1 if i % 2 else -1
        m.spike(path[i], V((0.8 * s, -0.5, 0.9)).normalized(), 0.34, 1.35, rows=("lime", "moss"), n=4, lo=0.5)


def scar(m):  # the cut left on a die's cell: a crimson crescent in the floor with lime venom in it
    X, Y = (1, 0, 0), (0, 1, 0)
    m.at(ROT(-28, "Z"))
    m.arc(9.0, 242, 298, 1.9, ("crimson", "wine"), 0.5, 9, (X, Y), (0, 6.6, 0.12), peak=0.5, lo=0.35, hi=0.8)
    m.arc(9.0, 248, 292, 0.7, ("lime", "lime"), 0.8, 8, (X, Y), (0, 6.6, 0.16), peak=0.5, lo=0.55, hi=0.8)
    for i in range(8):
        a, s = 246 + 7 * i, 1 if i % 2 else -1
        b = V((0, 6.6, 0)) + P(a, 9.0 + 1.0 * s, 0.25)
        m.chunk(b, 0.5 + 0.15 * (i % 3), "stone", i, 0.42)
    m.at(Matrix())


def ground(m):  # torn floor for the arrival
    for i in range(20):
        ring = i >= 8
        a = (360 / 12 * i if ring else 45 * i) + 9 * math.sin(i * 2.3)
        r, k, tilt = (7.4, 1.65, 17) if ring else (4.3, 1.2, 24)
        k *= 0.8 + 0.4 * abs(math.sin(i * 1.3 + 0.4))
        m.at(ROT(a, "Z") @ MOVE(r + 0.8 * math.sin(i * 1.9), 0, 0.25) @ ROT(tilt + 9 * math.sin(i * 1.7), "Y"))
        m.slab([(-0.8 * k, -1.1 * k, 0), (0.7 * k, -0.85 * k, 0), (1.0 * k, 0.35 * k, 0), (0.2 * k, 1.15 * k, 0), (-0.85 * k, 0.7 * k, 0)], 0.75 * k, "stone", None, 0.36, 0.42)
    m.at(Matrix())
    m.cracks(1.8, 9.5, 8, "lime", 0.5, 0.08, 5)


def shard(m):  # crimson plate broken off a sickle
    m.slab([(-1.5, 0, -0.7), (-0.4, 0, -1.0), (1.3, 0, -0.2), (1.7, 0, 0.7), (0.4, 0, 0.9), (-1.2, 0, 0.35)], 0.6, "crimson", None, 0.55, 0.5)


def chip(m):  # lime splinter
    m.octa((0, 0, 0), 0.42, m.g("lime", 0.72), m.g("lime", 0.48), 0.95, 4)


PROPS = {"ScyBlade": blade, "ScyFang": fang, "ScyWheel": wheel, "ScyHeart": cradle, "ScyPod": pod, "ScySeed": seed, "ScyBramble": bramble, "ScyScar": scar, "ScyGround": ground,
         "ScyShard": shard, "ScyChip": chip}
