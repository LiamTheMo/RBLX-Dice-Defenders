"""S03 Revenant: broken black crown, shadow daggers, rune portal with crystal spikes, gauntlet, chain, shadow knight, crescent cage, violet star."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT, FLAT = ((1, 0, 0), (0, 0, 1)), ((1, 0, 0), (0, 1, 0))


def crown(m):
    n = 10
    for i in range(n):
        if i == 7:
            continue  # the broken piece
        a0, a1 = math.tau * (i - 0.5) / n - math.pi / 2, math.tau * (i + 0.5) / n - math.pi / 2
        p = lambda a, r, z: V((r * math.cos(a), r * math.sin(a), z))
        am, h = (a0 + a1) / 2, 2.3 if i == 0 else (1.75 if i % 2 == 0 else 1.15)
        m.slab([p(a0, 2.05, 0), p(a1, 2.05, 0), p(a1, 2.25, 0.65), p(am, 2.55, h), p(a0, 2.25, 0.65)], 0.3, "shadow", "violet", 0.62, 0.5)
        m.gem(p(am, 2.32, 0.5), 0.2, 0.36, "violet", u=0.6)
    m.gem((0, -2.75, 1.3), 0.34, 0.8, "magenta", u=0.6)


def dagger(m):  # point down
    m.at(ROT(180, "Y"))
    m.sword(1.9, 0.62, ("purple", "shadow"), "shadow", "violet", "void", 0.9)
    m.at(ROT(0, "Z"))
    m.gem((0, 0, 0.5), 0.2, 0.45, "violet", u=0.6)


def portal(m):  # floor
    m.lathe([(0, 0.1, "void"), (2.7, 0.08, "shadow"), (3.0, 0.02, "shadow"), (0, 0, "void")], 22, u=0.3)
    m.hoop(3.35, 0.32, 0.22, "violet", 28, u=0.35)
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.slab([(0, -4.35, 0.12), (0.42, -3.5, 0.12), (0, -2.9, 0.12), (-0.42, -3.5, 0.12)], 0.2, "magenta", "violet", 0.4)
        m.ribbon([(1.0, -3.4, 0.1), (2.0, -3.3, 0.1), (3.3, -3.3, 0.1)], [0.1, 0.5, 0], (0, 0, 1), 0.3, ("violet", "purple"), 0.4, 1.0)
    m.at(ROT(0, "Z"))


def spikes(m):  # ring of black crystals leaning outwards
    for i in range(13):
        a = math.tau * i / 13 + 0.1
        d = V((math.cos(a), math.sin(a), 0))
        h = 2.0 + 1.5 * abs(math.sin(i * 1.9))
        m.spike(d * 2.7, (d * 0.42 + V((0, 0, 1))).normalized(), 0.62, h, rows=("shadow", "purple", "void"), n=5, lo=0.35)


def gauntlet(m):  # black armoured fist, closed round the enemy; wrist on the floor
    m.lathe([(0, 1.0, "shadow"), (1.0, 1.0, "purple"), (1.45, 0.2, "shadow"), (1.75, -0.4, "violet"), (1.6, -0.6, "shadow"), (0, -0.6, "shadow")], 8, u=0.5)
    m.box((0, 0.55, 2.2), (2.5, 1.1, 2.3), "shadow", 0.6, 0.5, 0.25)
    for i in range(4):
        x = -0.98 + 0.65 * i
        P = [(x, 0.4, 3.2), (x, -0.8, 3.65 - 0.1 * abs(i - 1.5)), (x, -1.75, 2.95), (x, -1.55, 1.95)]
        for j in range(3):
            a, b = V(P[j]), V(P[j + 1])
            c, L = (a + b) / 2, (b - a).length
            m.at(MOVE(*c) @ (b - a).to_track_quat("Z", "X").to_matrix().to_4x4())
            m.box((0, 0, 0), (0.56, 0.56, L + 0.12), "purple" if j == 1 else "shadow", 0.62, 0.5, 0.3)
        m.at(MOVE(*P[1]))
        m.gem((0, 0, 0.32), 0.16, 0.3, "violet", u=0.65)
    m.at(MOVE(-1.45, -0.7, 2.0) @ ROT(-30, "X") @ ROT(-18, "Y"))
    m.box((0, 0, 0), (0.62, 0.62, 1.7), "purple", 0.6, 0.5, 0.3)
    m.at(ROT(0, "Z"))
    m.gem((0, -1.5, 0.2), 0.36, 0.6, "magenta", u=0.6)


def chain(m):  # 7 studs along X
    for i in range(9):
        m.at(MOVE(-3.2 + 0.8 * i, 0, 0) @ ROT(90 * (i % 2), "X"))
        m.link(1.0, "violet", 0.12, 0.5)
    m.at(ROT(0, "Z"))


def knight(m):  # shadow soldier, foot on the floor, sword raised
    for s in (-1, 1):
        m.at(ROT(0, "Z"))
        m.box((s * 0.48, 0, 0.75), (0.62, 0.7, 1.5), "shadow", 0.62, 0.5, 0.2)
        m.box((s * 0.48, -0.15, 0.15), (0.68, 1.0, 0.32), "purple", 0.5, 0.5, 0.2)
        m.at(MOVE(s * 1.15, 0, 3.05) @ ROT(s * 22, "Y"))
        m.lathe([(0, 0.55, "purple"), (0.6, 0.25, "shadow"), (0.75, -0.25, "violet"), (0, -0.3, "shadow")], 6, u=0.5)
    m.at(ROT(0, "Z"))
    m.slab([(-0.75, 0, 1.4), (0.75, 0, 1.4), (1.05, 0, 3.2), (-1.05, 0, 3.2)], 0.95, "shadow", "purple", 0.6, 0.5)
    m.gem((0, -0.5, 2.6), 0.24, 0.42, "violet", u=0.65)
    m.box((0, 0, 3.75), (0.85, 0.85, 0.95), "shadow", 0.62, 0.5, 0.25)
    m.box((0, -0.42, 3.75), (0.6, 0.12, 0.14), "magenta", 0.85)
    for i in range(5):
        a = math.radians(-90 + 72 * i)
        m.spike((0.36 * math.cos(a), 0.36 * math.sin(a), 4.1), V((0, 0, 1)), 0.17, 0.85 if i == 0 else 0.55, rows=("violet", "purple"), n=4)
    m.tube([(-1.2, 0, 2.95), (-1.55, -0.3, 2.1), (-1.3, -0.8, 1.5)], [0.3, 0.27, 0.2], lambda t, k: m.g("shadow", 0.5 + 0.12 * k), 5)
    m.tube([(1.2, 0, 2.95), (1.75, -0.4, 2.8), (1.8, -0.9, 3.4)], [0.3, 0.27, 0.2], lambda t, k: m.g("shadow", 0.5 + 0.12 * k), 5)
    m.at(MOVE(1.8, -0.95, 3.55) @ ROT(22, "Y"))
    m.sword(3.1, 0.55, ("magenta", "violet"), "shadow", "violet", "void", 1.0)
    m.at(ROT(0, "Z"))


def cage(m):  # half shell of black crescents, opens to +x
    for i, (r, t) in enumerate(((3.6, -38), (3.75, -13), (3.75, 13), (3.6, 38))):
        m.at(ROT(t, "Z"))
        m.arc(r, 98, 262, 1.15, ("violet", "shadow") if i % 2 else ("purple", "void"), 0.6, 10, FRONT, (0, 0, 0), lo=0.75, hi=0.35, ends=(0, 0))
    m.at(ROT(0, "Z"))


def star(m):
    m.star(4, 3.4, 0.42, 0.9, "white", "magenta")
    m.star(4, 1.5, 0.4, 1.1, "magenta", "violet", 45)


def vortex(m):  # ring of crescents round the die that drinks violet ribbons
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.arc(3.2, 0, 118, 0.85, ("violet", "shadow"), 0.4, 9, FLAT, (0, 0, 0.3 * (i % 2)), grow=-0.6, lo=0.9, hi=0.3)
        m.ribbon([(3.3, 0.4, 0), (3.6, 1.2, -0.7), (3.0, 2.0, -1.3), (3.5, 2.7, -1.9)], [0.1, 0.42, 0.36, 0.05], (0, 0, 1), 0.4, ("magenta", "violet"), 1.0, 0.4)
    m.at(ROT(0, "Z"))


PROPS = {"RevCrown": crown, "RevDagger": dagger, "RevPortal": portal, "RevSpikes": spikes, "RevGauntlet": gauntlet, "RevChain": chain, "RevKnight": knight, "RevCageL": cage,
         "RevCageR": lambda m: [cage(Wrap(m))], "RevStar": star, "RevVortex": vortex}


class Wrap:
    """Draws mirrored in x."""

    def __init__(self, m):
        self.m = m

    def at(self, x):
        self.m.at(MIRROR @ x)

    def __getattr__(self, k):
        return getattr(self.m, k)
