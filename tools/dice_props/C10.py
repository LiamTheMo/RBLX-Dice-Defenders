"""C10 Ribbonlash: rose ribbon loop with swallow tails, curl, ribbon bolt, tall ribbon spiral."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math

RS = ("pink", "rose")


def tape(m, P, w):  # cloth band whose face looks outwards
    n = len(P)
    for i in range(n - 1):
        a, b = V(P[i]), V(P[i + 1])
        o = V((a.x + b.x, a.y + b.y, 0)).normalized() * 0.07
        z = V((0, 0, w / 2))
        for s in (1, -1):
            m.lit([a + z + o * s, b + z + o * s, b - z + o * s, a - z + o * s], "rose", o * s, 0.55 if i % 3 else 0.68)
        m.lit([a + z + o, b + z + o, b + z - o, a + z - o], "pink", (0, 0, 1), 0.6)
        m.lit([a - z + o, b - z + o, b - z - o, a - z - o], "pink", (0, 0, -1), 0.5)
    for i, j in ((0, 1), (n - 1, n - 2)):  # swallow tails
        e = V(P[i])
        d = (e - V(P[j])).normalized()
        o = V((e.x, e.y, 0)).normalized() * 0.07
        for s in (1, -1):
            m.slab([e, e + V((0, 0, s * w / 2)), e + V((0, 0, s * w / 2)) + d * w * 0.9], 0.14, "rose", None, 0.6)


def helix(r, z0, z1, turns, n, a0=0.0, grow=0.0):
    return [((r + grow * i / n) * math.cos(a0 + math.tau * turns * i / n), (r + grow * i / n) * math.sin(a0 + math.tau * turns * i / n), z0 + (z1 - z0) * i / n) for i in range(n + 1)]


def loop(m):
    tape(m, helix(3.3, -1.0, 0.8, 0.42, 8, 0.2), 1.0)
    tape(m, helix(3.3, -0.8, 1.0, 0.42, 8, 0.2 + math.pi), 1.0)


def curl(m):  # +X curl in the front plane, starts at the origin
    P = [(0, 0, 0), (0.6, -0.1, 1.3), (1.7, 0, 1.75), (2.4, 0.1, 1.0), (1.9, 0, 0.3), (1.3, -0.1, 0.6)]
    m.ribbon(P, [0.3, 0.7, 0.85, 0.85, 0.6, 0.2], (0, -1, 0), 0.3, RS, 0.4, 0.85)
    m.ribbon([(0.1, -0.2, 0), (1.3, -0.1, -0.5), (2.4, 0, -0.1), (3.4, 0, -0.9)], [0.3, 0.65, 0.8, 0], (0, -1, 0), 0.25, RS, 0.4, 0.8)


def curlL(m):
    m.at(MIRROR)
    curl(m)


def bolt(m):  # twisting ribbon to -Y
    P = [(0.55 * math.sin(i * 1.25), -2.3 + 0.75 * i, 0.55 * math.cos(i * 1.25)) for i in range(7)]
    m.ribbon(P, [0, 0.75, 0.9, 0.9, 0.85, 0.7, 0.35], (0.2, 0, 1), 0.3, RS, 0.9, 0.45)


def spiral(m):
    tape(m, helix(4.2, 0.6, 5.0, 1.7, 26, 0, -0.8), 1.0)


PROPS = {"RbnLoop": loop, "RbnCurlR": curl, "RbnCurlL": curlL, "RbnBolt": bolt, "RbnSpiral": spiral}
