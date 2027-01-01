"""E11 Soulmold: twisted soul ribbon, soul flames, clay column, two soul drops, soul comet, stitched crack, pyre, burst."""
from .kit import MOVE, ROT, V, math

RW = ("magenta", "violet")


def twist(m, r, z0, z1, turns, w, n, wob=0.0, taper=True, rows=RW, a0=0.0):  # ribbon whose flat side turns slowly
    P, W = [], []
    for i in range(n + 1):
        t = i / n
        a = a0 + math.tau * turns * t
        P.append((r * math.cos(a), r * math.sin(a), z0 + (z1 - z0) * t + wob * math.sin(a * 2)))
        W.append(w * (math.sin(math.pi * min(1, max(0, t))) ** 0.5 if taper else 1))
    W[0] = W[-1] = 0
    m.ribbon(P, W, (0, 0, 1), 0.45, rows, 0.45, 0.95)


def ribbon(m):
    twist(m, 3.4, -0.5, 0.5, 0.52, 0.85, 14, 0.35)
    twist(m, 3.4, 0.5, -0.5, 0.52, 0.85, 14, 0.35, a0=math.pi)


def soul(m, h=2.6, w=1.5):  # flame drop with a bright core
    m.flame((0, 0, 0), h, w, 0.28, RW, thick=0.55, lo=0.35)
    m.flame((0, -0.3, 0.12), h * 0.58, w * 0.55, 0.2, ("pink", "pink"), thick=0.5, lo=0.6)


def column(m):
    twist(m, 2.7, 0.2, 5.6, 2.0, 0.95, 30, rows=RW)
    for i in range(9):
        a = math.tau * i / 9
        m.chunk((3.3 * math.cos(a), 3.3 * math.sin(a), 0.3), 0.55 + 0.15 * (i % 3), "rose", i, 0.6)


def drop(m, rows, core):  # curled soul, tail up and outwards (+X), head at the origin
    p = [(0, 0, 0), (0.7, 0, 0.35), (1.7, 0, 1.0), (2.6, 0, 1.9), (2.9, 0, 2.9), (2.3, 0, 3.5), (1.5, 0, 3.3)]
    m.ribbon(p, [0.2, 1.2, 1.7, 1.2, 0.7, 0.4, 0], (0, -1, 0), 0.6, rows, 0.95, 0.35)
    m.ribbon([(x, -0.35, z) for x, _, z in p[:4]], [0.1, 0.6, 0.7, 0], (0, -1, 0), 0.5, core, 1, 0.6)


def comet(m):
    m.orb((0, -1.2, 0), 0.72, "magenta", 1, sq=(1, 1.25, 1), u=0.68)
    for a, l, w in ((0, 4.4, 0.7), (120, 3.4, 0.55), (240, 3.4, 0.55)):
        t = math.radians(a + 90)
        m.spike((0.3 * math.cos(t), -0.9, 0.3 * math.sin(t)), V((0.1 * math.cos(t), 1, 0.1 * math.sin(t))).normalized(), w, l, rows=RW, n=4, lo=0.9)
    m.arc(1.2, -40, 110, 0.35, RW, 0.2, 7, ((1, 0, 0), (0, 0.6, 1)))


def stitch(m):  # crack along X with four pink stitches
    P = [(-4.2, 0.2, 0.05), (-3.1, -0.25, 0.05), (-2.0, 0.3, 0.05), (-0.8, -0.2, 0.05), (0.5, 0.25, 0.05), (1.7, -0.25, 0.05), (2.9, 0.25, 0.05), (4.2, -0.1, 0.05)]
    m.ribbon(P, [0, 0.8, 1.0, 1.1, 1.1, 1.0, 0.8, 0], (0, 0, 1), 0.1, ("violet", "violet"), 0.5, 0.5)
    m.ribbon([(x, y, 0.12) for x, y, _ in P], [0, 0.4, 0.55, 0.6, 0.6, 0.55, 0.4, 0], (0, 0, 1), 0.16, ("shadow", "shadow"), 0.1, 0.1)
    for x in (-2.6, -0.9, 0.9, 2.6):
        for s in (45, -45):
            m.at(MOVE(x, 0, 0.32) @ ROT(s, "Z"))
            m.box((0, 0, 0.03 * (s > 0)), (1.5, 0.32, 0.26), "pink", 0.55, chamfer=0.25)
    m.at(ROT(0, "Z"))


def pyre(m):
    for i in range(7):
        a = math.radians(25 + 130 * i / 6)
        m.flame((2.7 * math.cos(a), 1.2 * math.sin(a), 0), 3.6 + 3.2 * math.sin(math.pi * i / 6), 2.0, 0.22 * (1 if i % 2 else -1), RW, lo=0.3)
    for x, h in ((-0.9, 3.4), (0, 4.8), (0.9, 3.6)):
        m.flame((x, 0.4, 0), h, 1.3, 0.2 * (1 if x else -1), ("pink", "pink"), lo=0.45)
    ribbon2 = ((3.9, 200), (3.9, 20))
    for r, a in ribbon2:
        m.arc(r, a, a + 150, 0.8, RW, 0.35, 11, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.25))


def burst(m):
    for i in range(10):
        a = math.tau * i / 10
        m.spike((0.9 * math.cos(a), 0.9 * math.sin(a), 0), V((math.cos(a), math.sin(a), 0.35 + 0.5 * (i % 2))).normalized(), 0.42, 2.6 + 0.6 * (i % 3), rows=("magenta", "pink"), n=4, lo=0.3)
    twist(m, 1.9, 0.3, 3.4, 1.4, 0.7, 20)


PROPS = {"SmdRibbon": ribbon, "SmdSoul": soul, "SmdColumn": column, "SmdDropV": lambda m: drop(m, ("violet", "purple"), ("lilac", "violet")), "SmdDropP": lambda m: drop(m, ("pink", "magenta"), ("hot", "pink")), "SmdComet": comet, "SmdStitch": stitch, "SmdPyre": pyre, "SmdBurst": burst}
