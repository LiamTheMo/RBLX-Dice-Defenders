"""R10 Maleye: eye amulet, two eyelids, eye dart, great spiked eye, light wedge, floor eye seal."""
from .kit import MIRROR, MOVE, ROT, V, math


def eyeball(m, w, h, y=0.0, row="yellow"):  # amber almond with a slit pupil, front plane
    P = [(-w, 0), (-w * 0.5, h * 0.8), (0, h), (w * 0.5, h * 0.8), (w, 0), (w * 0.5, -h * 0.8), (0, -h), (-w * 0.5, -h * 0.8)]
    m.plate(P, 0.5, row, 0.3, "sun", 0.55, y=y)
    m.plate([(-w * 0.15, 0), (0, h * 0.8), (w * 0.15, 0), (0, -h * 0.8)], 0.7, "dark", 0.3, y=y)


def amulet(m):
    m.plate([(-1.0, 0), (-0.35, 0.45), (0, 1.35), (0.35, 0.45), (1.0, 0), (0.35, -0.45), (0, -1.35), (-0.35, -0.45)], 0.4, "purple", 0.3, "violet")
    eyeball(m, 0.68, 0.42)
    m.at(MOVE(0, 0, 1.6) @ ROT(90, "X"))
    m.loop(0.24, 0.07, "gold", 8)
    m.at(ROT(0, "Z"))


def lid(m):  # half eye, inner corner at the origin, spreads to +X
    m.plate([(0, 0), (1.0, 0.95), (2.2, 1.35), (3.6, 1.0), (2.8, 0.1), (1.8, -0.75), (0.8, -0.55)], 0.55, "violet", 0.3, "purple")
    m.plate([(0.45, 0), (1.2, 0.5), (2.2, 0.55), (2.7, 0.35), (1.9, -0.2), (1.0, -0.3)], 0.8, "yellow", 0.3, "sun", 0.6)


def lidL(m):
    m.at(MIRROR)
    lid(m)


def dart(m):  # eye gem to -Y
    for r in (0, 90):
        m.at(ROT(r, "Y"))
        m.slab([(0, -1.9, 0), (0.75, -0.5, 0), (0, 1.0, 0), (-0.75, -0.5, 0)], 0.24, "violet", None, 0.5)
        m.slab([(0, -1.2, 0), (0.4, -0.5, 0), (0, 0.2, 0), (-0.4, -0.5, 0)], 0.4, "yellow", None, 0.6)
    m.at(ROT(0, "Z"))
    for x in (-0.35, 0, 0.35):
        m.spike((x, 0.4, 0), (x * 0.3, 1, 0), 0.15, 2.6, rows=("violet", "purple"), n=3, lo=0.9)


def great(m):
    for i in range(10):
        a = math.tau * i / 10 + math.pi / 2
        d = V((math.cos(a), 0, math.sin(a)))
        m.spike(d * 1.4, d, 0.42, (1.7, 1.0)[i % 2], rows=("violet", "purple"), n=4, lo=0.3)
    m.plate([(1.75 * math.cos(math.tau * i / 12), 1.75 * math.sin(math.tau * i / 12)) for i in range(12)], 0.7, "purple", 0.25, "violet", 0.45)
    eyeball(m, 1.35, 0.85, -0.34)


def beam(m):  # light wedge from the origin, widens to -Y
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), 0, math.sin(a)))
        m.ribbon([d * 0.15, d * 0.8 + V((0, -3, 0)), d * 1.45 + V((0, -6, 0))], [0.12, 0.7, 1.0], d, 0.06, ("yellow", "sun"), 0.95, 0.5)


def seal(m):
    m.hoop(4.3, 0.24, 0.14, "violet", 30, z=0.02, u=0.36)
    for i in range(12):
        a = math.tau * i / 12
        m.at(ROT(math.degrees(a), "Z") @ MOVE(2.4, 0, 0.12))
        m.slab([(0, -0.42, 0), (1.3, 0, 0), (0, 0.42, 0)], 0.16, "purple", None, 0.5)
    m.at(MOVE(0, 0, 0.18) @ ROT(-90, "X"))
    m.plate([(-3.2, 0), (-1.5, 1.05), (0, 1.4), (1.5, 1.05), (3.2, 0), (1.5, -1.05), (0, -1.4), (-1.5, -1.05)], 0.3, "violet", 0.2, "purple", 0.35)
    m.at(MOVE(0, 0, 0.26) @ ROT(-90, "X"))
    m.plate([(1.0 * math.cos(math.tau * i / 10), 1.0 * math.sin(math.tau * i / 10)) for i in range(10)], 0.4, "yellow", 0.25, None, 0.4)
    m.plate([(-0.24, 0), (0, 0.95), (0.24, 0), (0, -0.95)], 0.6, "dark", 0.2)
    m.at(ROT(0, "Z"))


PROPS = {"MalAmulet": amulet, "MalLidR": lid, "MalLidL": lidL, "MalDart": dart, "MalGreat": great, "MalBeam": beam, "MalSeal": seal}
