"""R09 Silkflip: two silk loops, folding fans, silk whip, bow knot, tall silk spiral with a bow."""
from .kit import MIRROR, MOVE, ROT, V, math

SILK = ("pink", "magenta")


def band(m, P, w, W=None, normal=(0, 0, 1), lo=0.45, hi=0.8):
    n = len(P)
    m.ribbon(P, W or [0.25 * w] + [w] * (n - 2) + [0.0], normal, 0.14, SILK, lo, hi)


def helix(r, z0, z1, turns, n, a0=0.0, grow=0.0):
    return [((r + grow * i / n) * math.cos(a0 + math.tau * turns * i / n), (r + grow * i / n) * math.sin(a0 + math.tau * turns * i / n), z0 + (z1 - z0) * i / n) for i in range(n + 1)]


def flat(m, P, w):  # band whose face looks outwards (like a hoop of cloth)
    for a, b, i in zip(P, P[1:], range(len(P))):
        a, b = V(a), V(b)
        k0, k1 = min(1, 0.3 + i * 0.35), min(1, 0.3 + (len(P) - 2 - i) * 0.35)
        o = V((a.x + b.x, a.y + b.y, 0)).normalized() * 0.07
        z0, z1 = V((0, 0, w / 2 * k0)), V((0, 0, w / 2 * min(k1, 1)))
        for s in (1, -1):
            m.lit([a + z0 + o * s, b + z1 + o * s, b - z1 + o * s, a - z0 + o * s], SILK[0], o * s, 0.42)
        m.lit([a + z0 + o, b + z1 + o, b + z1 - o, a + z0 - o], "rose", (0, 0, 1), 0.5)
        m.lit([a - z0 + o, b - z1 + o, b - z1 - o, a - z0 - o], "rose", (0, 0, -1), 0.4)


def loops(m):
    flat(m, helix(3.3, 0.2, 2.6, 0.72, 13, 2.6), 0.85)
    flat(m, helix(3.4, -1.2, 0.3, 0.72, 13, 5.6), 0.85)


def fan(m):  # pivot at the origin, open to +X and up
    n = 8
    for i in range(n):
        a, b = math.radians(20 + 140 * i / n), math.radians(20 + 140 * (i + 1) / n)
        P = lambda r, t, y=0: (r * math.cos(t), y, r * math.sin(t))
        y = 0.14 * (1 if i % 2 else -1)
        m.slab([P(1.0, a, y), P(2.7, a, y), P(2.7, b, -y), P(1.0, b, -y)], 0.1, "pink" if i % 2 else "hot", None, 0.62)
        m.tube([P(0, a), P(1.1, a)], [0.05, 0.08], lambda t, k: m.g("sun", 0.5), n=3)
    m.at(MOVE(0, -0.2, 1.85))
    m.flower(5, 0.5, 0.42, ("magenta", "magenta"), "sun", (0, -1, 0), 0.1, True)
    m.at(ROT(0, "Z"))
    m.orb((0.1, 0, -0.35), 0.22, "magenta", 0)
    for x in (-0.15, 0.1, 0.35):
        m.ribbon([(0.1, 0, -0.5), (x, 0, -1.0), (x * 1.6, 0, -1.6)], [0.12, 0.24, 0.3], (0, -1, 0), 0.4, SILK, 0.5, 0.8)


def fanL(m):
    m.at(MIRROR)
    fan(m)


def whip(m):  # waving ribbon, tip to -Y
    P = [(0.75 * math.sin(i * 0.95) * (i / 8), -2.6 + 0.85 * i, 0.35 * math.cos(i * 0.95)) for i in range(9)]
    band(m, P, 0.95, [0, 0.6, 0.9, 1.0, 1.0, 1.0, 0.9, 0.6, 0], (0.3, 0, 1), 0.85, 0.45)


def bow(m, k=1.0):
    for s in (1, -1):
        L = [(0, 0, 0), (1.0, -0.1, 0.9), (2.2, 0, 1.25), (2.9, 0.1, 0.6), (2.2, 0.15, 0.0), (1.0, 0.1, -0.1), (0, 0, 0)]
        m.at(MIRROR if s < 0 else ROT(0, "Z"))
        m.ribbon([(x * k, y * k, z * k) for x, y, z in L], [0.4 * k, 0.8 * k, 0.95 * k, 1.0 * k, 0.9 * k, 0.6 * k, 0.4 * k], (0, -1, 0), 0.4 * k, SILK, 0.35, 0.85)
        m.ribbon([(0, -0.1 * k, 0), (0.8 * k, -0.1 * k, -1.1 * k), (1.9 * k, 0, -2.2 * k), (2.3 * k, 0, -2.5 * k)], [0.35 * k, 0.75 * k, 1.0 * k, 0], (0, -1, 0), 0.25, SILK, 0.35, 0.8)
    m.at(ROT(0, "Z"))
    m.orb((0, -0.2 * k, 0), 0.55 * k, "pink", 1, sq=(1, 0.8, 1.1), u=0.55)


def spiral(m):
    flat(m, helix(4.0, 0.4, 5.0, 2.2, 34, 0, -0.9), 0.8)
    m.at(MOVE(0, -3.0, 5.4))
    bow(m, 0.75)


PROPS = {"SlkLoops": loops, "SlkFanR": fan, "SlkFanL": fanL, "SlkWhip": whip, "SlkBow": bow, "SlkSpiral": spiral}
