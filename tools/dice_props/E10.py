"""E10 Shadowpack: ink puddles, fangs, ink claws, jaw rows, flying jaws, claw cuts, tongue coil, violet lightning wing, fang flood, paw."""
from .kit import MIRROR, MOVE, ROT, V, math

WOB = lambda i: 1 + 0.09 * math.sin(i * 1.9) + 0.05 * math.sin(i * 3.7)


def pool(m, r, n=26):
    m.slab([(r * 0.97 * WOB(i) * math.cos(math.tau * i / n), r * 0.97 * WOB(i) * math.sin(math.tau * i / n), 0.03) for i in range(n)], 0.06, "shadow", None, 0.2, 0.1)
    m.hoop(r, 0.24, 0.12, "purple", n, z=0.03, wob=WOB, u=0.5)


def fang(m, h, w, rows=("lilac", "purple"), bend=None):  # upright, curved to the inside (-X)
    k = bend if bend is not None else -h * 0.32
    m.ribbon([(0, 0, 0), (-k * 0.35, 0, h * 0.3), (-k * 0.25, 0, h * 0.65), (k, 0, h)], [w * 0.75, w, w * 0.66, 0], (0, -1, 0), 0.75 * w, rows, 0.25, 1.0)


def ring(m, n, r, h, w, rows=("lilac", "purple"), a0=45, tilt=0, z=0.0):
    for i in range(n):
        m.at(ROT(a0 + 360 * i / n, "Z") @ MOVE(r, 0, z) @ ROT(tilt, "Y"))
        fang(m, h * (1 if i % 2 == 0 else 0.8), w, rows)
    m.at(ROT(0, "Z"))


def guard(m):
    pool(m, 3.4)
    ring(m, 4, 3.5, 2.9, 1.0)


def claws(m):
    pool(m, 3.2)
    ring(m, 6, 2.9, 4.4, 1.1, ("purple", "shadow"), 30, 8)


def row(m, up):  # half ring of fangs on a gum, opening to the viewer
    s = 1 if up else -1
    for i, a in enumerate((190, 218, 246, 270, 294, 322, 350)):
        t = math.radians(a)
        m.at(MOVE(2.7 * math.cos(t), 2.1 * math.sin(t), 0) @ ROT(a + 90, "Z"))
        h = (1.3, 1.6, 2.4, 1.5, 2.4, 1.6, 1.3)[i]
        m.ribbon([(0, 0, 0), (0, -0.25, s * h * 0.5), (0, 0.1, s * h)], [0.95, 0.75, 0], (0, -1, 0), 0.6, ("lilac", "purple"), 0.4, 1)
    m.at(ROT(0, "Z"))
    m.tube([(3.0 * math.cos(math.radians(a)), 2.4 * math.sin(math.radians(a)), -0.15 * s) for a in range(170, 371, 20)], [0.2] + [0.5] * 9 + [0.2], lambda t, k: m.g(("shadow", "purple")[k % 2], 0.4 + 0.2 * (k % 3)), n=5)


def jaws(m):  # flying jaws, mouth to -Y
    for s in (1, -1):
        for x, h in ((-1.0, 0.8), (-0.5, 1.15), (0, 0.8), (0.5, 1.15), (1.0, 0.8)):
            m.ribbon([(x, -1.7 + abs(x) * 0.5, s * 1.35), (x, -1.9 + abs(x) * 0.5, s * (1.35 - h * 0.5)), (x, -1.75 + abs(x) * 0.5, s * (1.35 - h))], [0.5, 0.4, 0], (0, -1, 0), 0.5, ("lilac", "purple"), 0.5, 1)
        m.ribbon([(0, -1.9, s * 1.5), (0, -0.6, s * 1.6), (0, 0.8, s * 0.9), (0, 2.6, s * 0.5)], [1.6, 2.6, 1.7, 0], (0, 0, s), 0.55, ("purple", "shadow"), 0.75, 0.2)
    for x in (-0.8, 0.8):
        m.spike((x, 0.4, 0), (0, 1, 0), 0.35, 2.8, rows=("purple", "violet"), n=4, lo=0.4)


def cuts(m):
    for x, z, L in ((-1.1, 0.45, 3.6), (0, 0, 4.4), (1.1, -0.45, 3.6)):
        a = V((-0.55, 0, -0.84))
        p = [V((x, 0, z)) + a * (L * t) + V((0.25 * math.sin(math.pi * (t + 0.5)), 0, 0)) for t in (-0.5, -0.2, 0.15, 0.5)]
        m.ribbon(p, [0, 0.95, 0.7, 0], (0, -1, 0), 0.4, ("violet", "purple"), 0.6, 1)
        m.ribbon([q + V((0, -0.16, 0)) for q in p], [0, 0.45, 0.3, 0], (0, -1, 0), 0.5, ("shadow", "shadow"), 0.1, 0.3)
    for i in range(6):
        m.gem((2.3 * math.cos(i * 1.05 + 0.4), 0, 2.0 * math.sin(i * 1.05 + 0.4)), 0.13, 0.42, "violet", 4, i)


def tongue(m):  # dark ribbon coil round the target
    n = 34
    P = [(1.9 * math.cos(math.tau * 2.4 * i / n), 1.9 * math.sin(math.tau * 2.4 * i / n), 0.4 + 3.4 * i / n) for i in range(n + 1)]
    m.ribbon(P, [0.3] + [0.95] * (n - 2) + [0.6, 0], (0, 0, 1), 0.6, ("purple", "shadow"), 0.35, 0.8)


def wing(m):  # forked violet lightning, spreads to +X and up
    m.bolt([(0, 0, 0), (1.3, 0, 1.2), (1.6, 0, 0.7), (3.0, 0, 2.0), (3.2, 0, 1.4), (4.8, 0, 2.9)], 0.75, ("violet", "purple"), lo=0.6)
    m.bolt([(1.6, 0, 0.9), (2.2, 0, 2.5), (2.5, 0, 2.2), (2.9, 0, 3.7)], 0.5, ("violet", "purple"), lo=0.6)
    m.bolt([(2.9, 0, 1.6), (4.0, 0, 1.0), (4.1, 0, 0.5), (5.0, 0, 0.2)], 0.5, ("violet", "purple"), lo=0.6)


def wings(m):
    wing(m)
    m.at(MIRROR)
    wing(m)


def flood(m):
    pool(m, 4.6, 34)
    ring(m, 6, 3.7, 3.4, 1.25, a0=0)
    ring(m, 7, 2.3, 1.2, 0.5, a0=25)


def paw(m):  # paw print on the floor, toes to +Y
    m.lathe([(0, 0.22, "lilac"), (0.75, 0.2, "lilac"), (1.0, 0.02, "lilac"), (0, 0.0, "lilac")], 9, (0, -0.3, 0), u=0.42)
    for x, y in ((-1.15, 0.65), (-0.45, 1.25), (0.45, 1.25), (1.15, 0.65)):
        m.lathe([(0, 0.2, "lilac"), (0.3, 0.17, "lilac"), (0.42, 0.02, "lilac"), (0, 0, "lilac")], 7, (x, y, 0), u=0.42)


PROPS = {"ShdGuard": guard, "ShdClaws": claws, "ShdRowU": lambda m: row(m, False), "ShdRowL": lambda m: row(m, True), "ShdJaws": jaws, "ShdCuts": cuts, "ShdTongue": tongue, "ShdWings": wings, "ShdFlood": flood, "ShdPaw": paw}
