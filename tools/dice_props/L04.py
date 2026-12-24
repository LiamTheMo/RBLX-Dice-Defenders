"""L04 Dream Rail: ring track, night train, tunnel gate, spoked wheel, straight track, dream bubble, clock wheel with lamp and moon."""
from .kit import MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))


def ring(m):  # floor
    m.hoop(3.75, 0.16, 0.24, "cyan", 32, u=0.4)
    m.hoop(3.05, 0.16, 0.24, "cyan", 28, u=0.4)
    m.around(26, lambda i: m.box((3.32, 0, 0.05), (1.15, 0.26, 0.12), "navy", 0.75))


def car(m, y, loco):
    if loco:
        m.at(MOVE(0, y - 1.5, 1.05) @ ROT(90, "X"))
        m.lathe([(0, 1.0, "cyan"), (0.32, 0.95, "cyan"), (0.42, 0.85, "navy"), (0.72, 0.8, "navy"), (0.72, -1.2, "navy"), (0, -1.2, "navy")], 8, u=0.55)
        m.at(MOVE(0, y, 0))
        m.lathe([(0, 2.7, "navy"), (0.42, 2.65, "navy"), (0.3, 2.3, "navy"), (0.24, 1.6, "navy")] + [(0, 1.6, "navy")], 7, (0, -1.6, 0), u=0.55)
        m.box((0, 0.35, 1.45), (1.5, 1.4, 1.9), "navy", 0.6, chamfer=0.1)
        m.box((0, 0.35, 2.5), (1.8, 1.7, 0.24), "cyan", 0.4)
        for s in (-1, 1):
            m.box((s * 0.78, 0.35, 1.75), (0.08, 0.8, 0.7), "yellow", 0.6)
        for i in range(5):
            m.slab([(-0.7 + 0.35 * i - 0.12, -2.6, 0.5), (-0.7 + 0.35 * i + 0.12, -2.6, 0.5), (-0.9 + 0.45 * i + 0.12, -3.1, 0.05), (-0.9 + 0.45 * i - 0.12, -3.1, 0.05)], 0.12, "cyan", None, 0.5)
        W = (-1.9, -0.9, 0.5)
    else:
        m.at(MOVE(0, y, 0))
        m.box((0, 0, 1.3), (1.45, 2.5, 1.6), "navy", 0.6, chamfer=0.1)
        m.box((0, 0, 2.2), (1.7, 2.7, 0.2), "cyan", 0.4)
        for s in (-1, 1):
            for i in range(3):
                m.box((s * 0.76, -0.8 + 0.8 * i, 1.55), (0.08, 0.5, 0.6), "yellow", 0.6)
        W = (-0.8, 0.8)
    for s in (-1, 1):
        for w in W:
            m.at(MOVE(s * 0.72, y + w, 0.42) @ ROT(90, "Y"))
            m.lathe([(0, 0.12, "cyan"), (0.2, 0.12, "navy"), (0.32, 0.12, "cyan"), (0.42, 0.06, "cyan"), (0.42, -0.06, "cyan"), (0, -0.12, "navy")], 8, u=0.5)
    m.at(ROT(0, "Z"))


def loco(m):  # front = -Y
    car(m, 0.8, True)


def train(m):
    car(m, -2.6, True)
    car(m, 0.4, False)
    car(m, 3.4, False)


def tunnel(m):  # gate in the front plane, foot on the floor
    n = 9
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        p = lambda r, a: (r * math.cos(a), 0, 2.4 + r * math.sin(a))
        m.slab([p(2.3, a0 + 0.02), p(2.3, a1 - 0.02), p(3.2, a1 - 0.02), p(3.2, a0 + 0.02)], 1.5, "navy", "navy", 0.62)
    m.arc(2.25, 0, 180, 0.26, ("cyan", "cyan"), 3.4, 14, FRONT, (0, 0, 2.4), lo=0.7, hi=0.7, ends=(1, 1))
    for s in (-1, 1):
        m.box((s * 2.75, 0, 1.2), (0.95, 1.55, 2.4), "navy", 0.6, chamfer=0.08)
        m.box((s * 2.2, 0, 1.2), (0.14, 1.6, 2.4), "cyan", 0.55)
        m.box((s * 3.85, 0, 1.6), (1.0, 1.0, 3.2), "navy", 0.62, chamfer=0.1)
        m.box((s * 3.85, 0, 3.75), (0.7, 0.7, 1.0), "yellow", 0.55, chamfer=0.1)
        m.at(MOVE(s * 3.85, 0, 4.25))
        m.lathe([(0, 0.9, "navy"), (0.75, 0.1, "navy"), (0, 0, "navy")], 4, turn=math.pi / 4, u=0.62)
        m.at(ROT(0, "Z"))
    m.arc(0.75, 60, 300, 0.42, ("white", "ice"), 0.6, 9, FRONT, (0.1, -0.2, 6.5), lo=0.6, hi=1.0)


def wheel(m):  # front plane
    m.at(ROT(90, "X"))
    m.hoop(2.2, 0.5, 0.4, "navy", 18, z=-0.2, u=0.6)
    m.hoop(1.72, 0.2, 0.5, "cyan", 18, z=-0.25, u=0.5)
    m.lathe([(0, 0.4, "cyan"), (0.35, 0.35, "navy"), (0.5, 0.1, "navy"), (0.5, -0.2, "navy"), (0, -0.2, "navy")], 8, u=0.6)
    m.around(8, lambda i: m.box((1.0, 0, 0), (1.3, 0.18, 0.2), "cyan" if i % 2 else "navy", 0.6), ROT(90, "X"))


def track(m):  # 13 studs along Y
    for s in (-1, 1):
        m.box((s * 0.75, 0, 0.18), (0.2, 13, 0.24), "cyan", 0.45)
    for i in range(13):
        m.box((0, -6 + i, 0.02), (2.3, 0.36, 0.16), "navy", 0.75)


def bubble(m):  # wire globe with moon and star
    for t in (0, 60, 120):
        m.at(ROT(t, "Z") @ ROT(90, "X"))
        m.hoop(2.6, 0.1, 0.12, "cyan", 24, z=-0.05, u=0.55)
    m.at(ROT(0, "Z"))
    for z, r in ((0, 2.6), (1.5, 2.12), (-1.5, 2.12)):
        m.hoop(r, 0.1, 0.12, "aqua", 22, z=z, u=0.45)
    m.arc(0.85, 60, 300, 0.5, ("white", "ice"), 0.6, 10, FRONT, (-0.3, 0, 0.9), lo=0.6, hi=1.0)
    m.star(5, 0.55, 0.25, 0.4, "yellow", "gold", c=(1.0, 0.7))


def clock(m):  # big cogged signal wheel, front plane
    m.at(ROT(90, "X"))
    m.hoop(3.2, 0.28, 0.4, "cyan", 28, z=-0.2, u=0.5)
    m.hoop(2.6, 0.12, 0.3, "aqua", 24, z=-0.15, u=0.5)
    m.around(12, lambda i: m.box((3.42, 0, 0), (0.5, 0.42, 0.36), "navy", 0.75), ROT(90, "X"))
    m.around(6, lambda i: m.box((1.7, 0, 0), (1.9, 0.14, 0.16), "cyan", 0.6), ROT(90, "X"), a0=30)
    m.box((0, 0, 3.0), (0.62, 0.62, 0.9), "yellow", 0.55, chamfer=0.1)
    m.at(MOVE(0, 0, 3.45))
    m.lathe([(0, 0.6, "navy"), (0.6, 0.05, "navy"), (0, 0, "navy")], 6, u=0.62)
    m.at(ROT(0, "Z"))
    m.arc(0.7, 60, 300, 0.4, ("white", "ice"), 0.6, 9, FRONT, (0.1, 0, 4.9), lo=0.6, hi=1.0)


PROPS = {"RailRing": ring, "RailLoco": loco, "RailTrain": train, "RailTunnel": tunnel, "RailWheel": wheel, "RailTrack": track, "RailBubble": bubble, "RailClock": clock}
