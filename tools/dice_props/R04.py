"""R04 GateHound: spiked collar with a blue flame, steel jaws with ice fangs, triple fang shot, row of fangs for the lane."""
from .kit import MOVE, ROT, V, math


def collar(m):
    m.lathe([(1.0, 0.24, "navy"), (1.2, 0.24, "steel"), (1.2, -0.24, "navy"), (1.0, -0.24, "navy"), (1.0, 0.24, "navy")], 12, u=0.55)
    for i in range(8):
        a = math.tau * i / 8
        m.spike((1.15 * math.cos(a), 1.15 * math.sin(a), 0), (math.cos(a), math.sin(a), 0), 0.18, 0.62, rows=("white", "ice"), n=4)
    m.flame((0, 0, 0.1), 1.9, 0.9, 0.25, ("aqua", "blue"), thick=0.6, lo=0.4)
    m.flame((0, -0.2, 0.1), 1.1, 0.45, 0.2, ("ice", "ice"), thick=0.6, lo=0.5)


def jaw(m, s):  # s = 1 lower, -1 upper
    for i in range(6):
        a, b = math.radians(180 + 30 * i), math.radians(210 + 30 * i)
        P = lambda r, t, z: (r * math.cos(t), 0.8 * r * math.sin(t), z * s)
        o = V((math.cos((a + b) / 2), math.sin((a + b) / 2), 0))
        m.lit([P(3.2, a, -0.1), P(3.2, b, -0.1), P(2.7, b, -1.0), P(2.7, a, -1.0)], "navy", o - V((0, 0, 0.4 * s)), 0.62)
        m.lit([P(3.2, a, -0.1), P(3.2, b, -0.1), P(2.1, b, -0.1), P(2.1, a, -0.1)], "steel", (0, 0, s), 0.4)
        m.lit([P(2.1, a, -0.1), P(2.1, b, -0.1), P(2.7, b, -1.0), P(2.7, a, -1.0)], "navy", -o, 0.4)
    for a, k in ((180, 1), (360, -1)):
        t = math.radians(a)
        m.lit([P(3.2, t, -0.1), P(2.1, t, -0.1), P(2.7, t, -1.0)], "navy", (0, 1, 0), 0.4)
    for i in range(8):
        t = math.radians(188 + 23.5 * i)
        h = 1.7 if i in (2, 5) else 1.15
        m.spike((2.65 * math.cos(t), 2.12 * math.sin(t), -0.1 * s), (-0.1 * math.cos(t), -0.1 * math.sin(t), s), 0.34, h, rows=("ice", "aqua"), n=4, lo=0.45)


def fangs(m):  # three fang arcs flying to -Y
    for k, (y, r) in enumerate(((-1.2, 1.25), (0.5, 1.05), (2.0, 0.8))):
        m.arc(r, 20, 160, 0.42 * r, ("ice", "aqua"), 0.4, 8, ((1, 0, 0), (0, -1, 0)), (0, y, 0.1))
        for a in (45, 75, 105, 135):
            t = math.radians(a)
            m.spike((r * 0.95 * math.cos(t), y - r * 0.95 * math.sin(t), 0.1), (0.1 * math.cos(t), -0.4, -0.9), 0.17 * r, 0.75 * r, rows=("white", "ice"), n=4, lo=0.4)


def row(m):  # wall of ice fangs along X
    for i in range(9):
        x = -4 + i
        m.spike((x, 0.25 * math.sin(i * 2.1), 0), V((0.12 * x / 4, 0, 1)).normalized(), 0.5, (2.6, 1.3, 1.9)[i % 3] + 0.5 * abs(x) / 4, rows=("ice", "aqua"), n=5, lo=0.25)
    m.ribbon([(-4.8, 0, 0.05), (-2, 0.15, 0.05), (2, -0.15, 0.05), (4.8, 0, 0.05)], [0, 0.9, 0.9, 0], (0, 0, 1), 0.2, ("aqua", "blue"), 0.6, 0.6)


PROPS = {"HndCollar": collar, "HndJawU": lambda m: jaw(m, -1), "HndJawL": lambda m: jaw(m, 1), "HndFangs": fangs, "HndRow": row}
