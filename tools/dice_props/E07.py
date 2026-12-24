"""E07 Grasp: energy hands, ringed orb, tilted rings, ring funnel, gravity well, crossed ring cage."""
from .kit import MIRROR, MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))


def hand(m):  # cupped upwards, wrist at the origin
    m.at(ROT(-12, "X"))
    m.hand("cyan", 26, 9, None, 0.42, 42)
    m.at(ROT(0, "Z"))


def side(f):  # hand of one side, palm to the die
    def d(m):
        m.at((MIRROR if f else ROT(0, "Z")) @ MOVE(3.1, 0, -1.6) @ ROT(-8, "Y") @ ROT(-90, "Z"))
        m.hand("cyan", 13, 5, None, 0.42, 38)
        m.at(ROT(0, "Z"))
    return d


def planet(m):
    m.orb((0, 0, 0), 0.75, "cyan", 1, u=0.42)
    m.at(ROT(24, "Y") @ ROT(14, "X"))
    m.hoop(1.35, 0.26, 0.1, "aqua", 20, z=-0.05, u=0.4)
    m.at(ROT(0, "Z"))


def rings(m):
    for q, r in ((14, 3.5), (-16, 3.15)):
        m.at(ROT(q, "Y") @ ROT(q * 0.6, "X"))
        m.hoop(r, 0.18, 0.14, "cyan", 32, z=-0.07, u=0.36)
        m.gem((r - 0.1, 0, 0), 0.32, 0.45, "ice")
    m.at(ROT(0, "Z"))


def funnel(m):  # stacked rings, foot at z = 0
    for i, (z, r) in enumerate(((0.1, 1.6), (1.0, 1.75), (2.1, 2.1), (3.4, 2.6), (4.9, 3.2))):
        m.hoop(r, 0.2, 0.16, "cyan" if i % 2 else "aqua", 26, z=z, u=0.38)
    for i in range(6):
        a = math.tau * i / 6
        m.tube([(1.55 * math.cos(a), 1.55 * math.sin(a), 0.1), (1.9 * math.cos(a), 1.9 * math.sin(a), 2.3), (2.9 * math.cos(a), 2.9 * math.sin(a), 4.9)], [0.05, 0.05, 0.02], lambda t, k: m.g("cyan", 0.6), n=3)


def well(m):  # deep spiral, 10 wide
    m.lathe([(4.6, 0.12, "navy"), (4.9, 0.02, "teal"), (0, 0.02, "void"), (0, 0.05, "void"), (3.0, 0.07, "navy")], 26, u=0.35)
    for i in range(6):
        m.at(ROT(60 * i, "Z"))
        m.arc(4.6, 0, 150, 1.0, ("cyan", "aqua") if i % 2 else ("aqua", "teal"), 0.2, 11, FLAT, (0, 0, 0.18), grow=-3.7, peak=0.25, lo=0.1, hi=0.6)
    m.at(ROT(0, "Z"))
    m.hoop(0.75, 0.16, 0.16, "ice", 14, z=0.2, u=0.4)
    for i in range(7):
        a = math.tau * i / 7
        m.gem((4.4 * math.cos(a), 4.4 * math.sin(a), 0.7 + 0.35 * (i % 3)), 0.3, 0.3 * 1.4, "cyan", 4, i)


def cage(m):  # atom of three crossed rings
    for i in range(3):
        m.at(ROT(60 * i, "Z") @ ROT(62, "X"))
        m.hoop(2.35, 0.16, 0.14, "cyan", 26, z=-0.07, u=0.42)
        m.gem((2.3, 0, 0), 0.26, 0.38, "ice")
    m.at(ROT(0, "Z"))


PROPS = {"GrsHand": hand, "GrsHandL": side(1), "GrsHandR": side(0), "GrsOrb": planet, "GrsRings": rings, "GrsFunnel": funnel, "GrsWell": well, "GrsCage": cage}
