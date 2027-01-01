"""Boss RB6 Scorpion Guard, in match studs (boss 12 tall, die 4): the two stingers, the venom sac, venom, sand and shell.
Mockup: _overhaul_v3/uruk/RB6_ScorpionGuard.png."""
from .S10 import rock

SAND, FLAT = ("brass", "sand"), ((1, 0, 0), (0, 1, 0))
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def seg(m, a, b, r, row="wine"):
    """One plated tail link from a to b, a bronze band at its end."""
    a, b = V(a), V(b)
    d = b - a
    m.tube([a, a + d * 0.25, a + d * 0.8, b], [r * 0.6, r, r * 0.92, r * 0.55], lambda t, k: m.g(row, 0.45 + 0.16 * (k % 3)), 7)
    m.tube([a + d * 0.42, a + d * 0.6], [r * 1.1, r * 1.1], lambda t, k: m.g("brass", 0.5 + 0.14 * (k % 3)), 7)


def tail(m):  # tail that stabs down (point at the origin, 17 tall, comes from behind)
    path = [(0, 9.0, 15.0), (0, 6.6, 16.6), (0, 3.6, 16.2), (0, 1.3, 14.0), (0, 0.5, 11.0), (0, 0.5, 8.0)]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        seg(m, a, b, 1.15 + 0.12 * i)
    m.orb((0, 0.4, 6.2), 2.0, "wine", 1, (0.9, 0.95, 1.1), 0.5)
    for s in (-1, 1):
        m.gem((1.35 * s, -0.9, 6.3), 0.62, 1.15, "magenta", 4, u=0.62)
    m.tube([(0, 0.3, 4.6), (0, 0.9, 3.0), (0, 0.6, 1.4), (0, 0, 0)], [1.1, 0.85, 0.48, 0], lambda t, k: m.g("gold", 0.4 + 0.12 * (k % 3) + 0.2 * t), 7)
    for i, (y, z) in enumerate(((6.6, 18.0), (3.0, 17.4), (1.3, 14.0))):
        m.spike((0, y, z - 0.9), (0, -0.5 * i, 1), 0.5, 2.0, (0, 0, 0), ("gold", "brass"), 4, 0.45)


def sac(m):  # breakable: a ball of venom over its own splash (the die's top at the origin, 5 wide, 6 tall)
    m.orb((0, 0, 4.0), 1.85, "yellow", 1, u=0.5)
    m.gem((-0.65, -1.45, 4.8), 0.36, 0.2, "white", 5, u=0.7)
    m.tube([(0, 0, 0.2), (0, 0, 1.2), (0, 0, 2.6)], [1.3, 0.62, 0.8], lambda t, k: m.g("yellow", 0.42 + 0.1 * (k % 3)), 7)
    for i in range(9):
        a = 40 * i - 90
        m.spike(P(a, 0.9, 0.1), P(a, 1) + V((0, 0, 0.75)), 0.55, (3.2, 2.1)[i % 2], (0, 0, 0), ("yellow", "yellow"), 4, 0.45)
    for a, r, z, k in ((200, 2.6, 4.4, 0.4), (330, 2.7, 5.2, 0.46), (80, 2.4, 5.6, 0.36)):
        m.orb(P(a, r, z), k, "yellow", 0, u=0.65)


def drop(m):  # drop of venom (centre at the origin, 1.6 wide)
    m.lathe([(0, 1.7, "yellow"), (0.34, 0.8, "yellow"), (0.8, -0.1, "yellow"), (0.62, -0.8, "yellow"), (0, -1.1, "yellow")], 7, u=0.5)
    m.gem((-0.3, -0.66, 0.1), 0.17, 0.26, "white", 5, u=0.7)


def shell(m):  # piece of plate (centre at the origin, 2 wide)
    m.plate([(-1.0, -0.6), (0.2, -0.95), (1.05, -0.2), (0.6, 0.85), (-0.7, 0.75)], 0.55, "wine", 0.3, "crimson", 0.5)


def coin(m):  # bronze scrap (centre at the origin)
    m.plate([(-0.7, -0.5), (0.5, -0.7), (0.8, 0.3), (-0.2, 0.8)], 0.4, "brass", 0.3, "gold", 0.5)


def ring(m):  # sand that drifts round him in strokes (floor at the origin, 21 wide)
    for r, w, parts in ((5.4, 0.7, ((20, 120), (150, 215), (240, 330))), (7.6, 1.15, ((-30, 60), (85, 165), (190, 290))), (9.8, 0.8, ((40, 100), (130, 205), (230, 262), (285, 350)))):
        for a, b in parts:
            m.arc(r, a, b, w, SAND, 0.55, 9, FLAT, (0, 0, 0.35), grow=0.7, peak=0.6, lo=0.45, hi=0.85)


def slabs(m):  # plates of hard sand he breaks through (floor at the origin, 22 wide)
    for i in range(9):
        a = 40 * i + 8 * math.sin(i * 2.3) - 90
        front = max(0.0, -math.sin(math.radians(a)))
        h = (4.6 + 1.6 * math.sin(i * 1.9)) * (1 - 0.72 * front)
        rock(m, *P(a, 7.6)[:2], 0.6, (1.9, 2.8, max(h, 1.0)), i, 30, a, "sand")
        rock(m, *P(a + 20, 9.8)[:2], 0.4, (1.3, 1.7, 0.8), i + 5, 16, a, "sand")
        rock(m, *P(a + 9, 5.4)[:2], 0.3, (1.0, 1.5, 0.9 + 0.5 * h * 0.4), i + 3, 34, a, "brass")


def helix(m, turns, a0, r0, r1, z0, z1, w0, w1, n=18, thick=0.7):  # band of sand that winds up
    at = lambda t: P(a0 + 360 * turns * t, r0 + (r1 - r0) * t, z0 + (z1 - z0) * t)
    W = [(w0 + (w1 - w0) * i / (n - 1)) * min(1.0, 5 * i / (n - 1), 5 * (1 - i / (n - 1))) for i in range(n)]
    path = [at(i / (n - 1)) for i in range(n)]
    O = [V((p.x, p.y, 0)).normalized() for p in path]
    U = [V((0, 0, 1)) - o * 0.35 for o in O]
    top, low = [p + u * w / 2 for p, u, w in zip(path, U, W)], [p - u * w / 2 for p, u, w in zip(path, U, W)]
    mid = [p + o * thick * min(w, 1) for p, o, w in zip(path, O, W)]
    for i in range(n - 1):
        o = O[i] + O[i + 1]
        m.lit([top[i], top[i + 1], mid[i + 1], mid[i]], "sand", o + V((0, 0, 1)), 0.5)
        m.lit([mid[i], mid[i + 1], low[i + 1], low[i]], "brass", o - V((0, 0, 1)), 0.55)
        m.lit([top[i], top[i + 1], low[i + 1], low[i]], "brass", -o, 0.4)


def swirl(m):  # sand stands round him like a shield (floor at the origin, 22 wide, 13 tall)
    helix(m, 0.95, 200, 10.6, 8.6, 1.2, 6.2, 1.6, 3.6)
    helix(m, 0.85, 20, 9.6, 7.0, 4.4, 12.2, 1.4, 3.2)
    helix(m, 0.8, 100, 10.2, 9.4, 0.7, 1.6, 1.4, 1.8)
    for i in range(7):
        rock(m, *P(51 * i, 10.6 + math.sin(i * 2))[:2], 2.0 + 1.5 * (i * 2.3 % 6), (0.6, 0.5, 0.42), i, 30, 40 * i, "sand")


def twister(m):  # a pillar of sand (floor at the origin, 10 wide, 15 tall)
    for q in range(3):
        helix(m, 1.35, 120 * q, 1.3, 5.0, 0.8, 12.6, 1.4, 3.4, 16, 0.6)
    m.lathe([(0, 13.0, "brass"), (3.6, 13.0, "brass"), (1.9, 7.0, "brass"), (0.9, 0.6, "brass"), (0, 0.4, "brass")], 9, u=0.4)
    for a in (10, 130, 250):
        m.arc(4.2, a, a + 95, 0.9, SAND, 0.45, 8, FLAT, (0, 0, 0.3), grow=1.0, peak=0.6, lo=0.45, hi=0.85)


def clash(m):  # his claws strike together (centre at the origin, front to -Y, 17 wide)
    m.star(9, 3.4, 1.4, 1.6, "yellow", "white", u=0.62)
    for i, a in enumerate((28, 62, 118, 152, 200, 232, 308, 340)):
        d, L = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))), (2.8, 2.1)[i % 2]
        c = d * (6.0 + 0.9 * (i % 2))
        m.ribbon([c - d * L * 0.5, c, c + d * L * 0.25, c + d * L], [0, 0.45, 1.0, 0], (0, -1, 0), 0.45, ("yellow", "yellow"), 0.55, 0.85)


def mound(m):  # the sand he sinks into (floor at the origin, 19 wide, 4 tall)
    n, R = 13, [(9.4, 0.0), (6.6, 1.6), (4.3, 3.6), (2.6, 4.0), (0, 3.6)]
    pt = lambda i, r, z: V((r * (1 + 0.1 * math.sin(i * 2.3 + z)) * math.cos(math.tau * i / n), r * (1 + 0.1 * math.sin(i * 2.3 + z)) * math.sin(math.tau * i / n), z))
    for q in range(4):
        (r0, z0), (r1, z1) = R[q], R[q + 1]
        for i in range(n):
            a, b, c, d = pt(i, r0, z0), pt(i + 1, r0, z0), pt(i + 1, r1, z1), pt(i, r1, z1)
            m.lit([a, b, c] if r1 == 0 else [a, b, c, d], "sand", a + V((0, 0, 2.5)), 0.42 + 0.07 * ((i + q) % 2))
    m.face([pt(i, 9.4, 0) for i in range(n)][::-1], m.g("sand", 0.2))
    for i in range(7):
        rock(m, *P(51 * i + 200, 9.6)[:2], 0.35, (1.0, 0.8, 0.55), i, 12, 40 * i, "sand")


def burst(m):  # crown of venom round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d, k = P(a, 1), 1 - 0.6 * front
        m.tube([d * 2.8 + V((0, 0, -0.3)), d * 3.3 + V((0, 0, 1.8 * k)), d * 4.5 + V((0, 0, (4.2 if i % 2 else 3.0) * k))], [0.75, 0.6, 0], lambda t, q: m.g("yellow", 0.35 + 0.12 * (q % 3) + 0.3 * t), 5)
        if i % 2 == 0:
            m.orb(d * 5.0 + V((0, 0, 3.7 * k)), 0.42, "yellow", 0, u=0.65)


def pool(m):  # puddle of venom (floor at the origin, 7 wide)
    n = 14
    rim = [P(360 * i / n, 3.4 + 0.5 * math.sin(i * 2.4)) for i in range(n)]
    top = [p * 0.86 + V((0, 0, 0.4)) for p in rim]
    for i in range(n):
        j = (i + 1) % n
        m.lit([rim[i], rim[j], top[j], top[i]], "yellow", rim[i] + V((0, 0, 2)), 0.42)
    m.lit(top, "yellow", (0, 0, 1), 0.36)
    m.lit(rim, "yellow", (0, 0, -1), 0.2)
    for a, r, s in ((30, 1.6, 0.5), (150, 1.9, 0.38), (255, 1.5, 0.45)):
        m.orb(P(a, r, 0.45), s, "yellow", 0, u=0.7)


PROPS = {"StgTail": tail, "StgSac": sac, "StgDrop": drop, "StgShell": shell, "StgScrap": coin, "StgRing": ring, "StgSlabs": slabs, "StgSwirl": swirl, "StgTwister": twister, "StgClash": clash, "StgMound": mound, "StgBurst": burst, "StgPool": pool}
