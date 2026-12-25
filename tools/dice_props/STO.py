"""Boss RB4 Storm Sovereign, in match studs (boss 12 tall, die 4): faceted cyan bolts, charge orbs, the thunder beast, the planted staff, the storm disc."""
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
BOLT = ("cyan", "aqua")


def zag(m, path, widths, rows, thick=0.7, n=(0, -1, 0)):
    m.ribbon(path, widths, n, thick, rows, 0.62, 0.5)


def bolt(m):  # bolt out of the sky (point at the origin, 34 tall)
    zag(m, [(0, 0, 0), (-2.0, 0, 7), (1.5, 0, 9.5), (-2.6, 0, 18), (2.2, 0, 21), (-0.6, 0, 34)], [0, 3.4, 4.2, 4.8, 5.4, 5.8], BOLT, 2.2)
    zag(m, [(-1.8, 0.3, 8), (-4.4, 0.3, 5.6), (-3.8, 0.3, 4.4), (-6.2, 0.3, 1.4)], [1.6, 1.3, 1.1, 0], BOLT, 0.9)
    zag(m, [(2.0, 0.3, 19), (5.0, 0.3, 16.6), (4.2, 0.3, 15.0), (6.4, 0.3, 11.4)], [1.6, 1.3, 1.1, 0], BOLT, 0.9)


def zig(row, inner):
    def draw(m):  # small bolt (centre at the origin, 5 tall)
        zag(m, [(0.7, 0, 2.6), (-0.75, 0, 0.25), (0.75, 0, -0.05), (-0.5, 0, -2.6)], [0.9, 1.5, 1.5, 0], (row, inner), 0.6)
    return draw


def orb(m):  # charge ball (centre at the origin, 3.6 wide)
    m.orb((0, 0, 0), 1.8, "cyan", 0, u=0.5)


def burst(m):  # cyan and gold splinters round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.spike(d * 2.9 + V((0, 0, -0.3)), d * (0.6 if i % 2 else 1.1) + V((0, 0, 1)), 0.7, (5.0 if i % 2 else 3.6) * (1 - 0.6 * front), (0, 0, 0), ("cyan", "aqua") if i % 2 else ("sun", "gold"), 4, 0.42)


def head(m, k=1.0):
    """Wolf head looking to -Y (neck at the origin)."""
    B = m.m.copy()
    m.at(B @ Matrix.Scale(k, 4))
    c = lambda t, j: m.g("cyan", 0.36 + 0.13 * (j % 3) + 0.05 * t)
    m.tube([(0, 0.6, -0.3), (0, -0.8, 0.5), (0, -2.0, 0.5), (0, -2.6, 0.2)], [1.5, 1.55, 1.15, 0.9], c, 6)
    m.tube([(0, -2.2, 0.35), (0, -3.6, 0.05), (0, -4.6, -0.1)], [0.85, 0.66, 0.42], c, 6)
    m.tube([(0, -2.0, -0.6), (0, -3.2, -1.0), (0, -4.1, -1.0)], [0.6, 0.42, 0.1], c, 5)
    for s in (-1, 1):
        m.spike((0.75 * s, -0.7, 1.6), (0.25 * s, 0.35, 1), 0.62, 2.3, (0, 0, 0), ("cyan", "aqua"), 4, 0.4)
        m.plate([(s * a, b) for a, b in ((0.35, 0.75), (1.05, 1.2), (0.95, 0.72))], 0.7, "white", 0.1, None, 0.9, 0.05, -2.35)
        for i, (y, z, l) in enumerate(((0.2, 0.9, 2.3), (0.5, -0.2, 2.1), (0.4, -1.1, 1.7))):
            m.spike((1.0 * s, y, z), (0.7 * s, 1.2, 0.5 - 0.45 * i), 0.55, l, (0, 0, 0), ("aqua", "cyan"), 4, 0.4)
    m.at(B)


def wolf(m):  # thunder beast in full run to -Y (floor under its paws at the origin, 15 long, 8 tall)
    c = lambda t, j: m.g("cyan", 0.34 + 0.14 * (j % 3) + 0.06 * t)
    m.tube([(0, 4.6, 4.2), (0, 3.2, 5.0), (0, 0.6, 4.8), (0, -1.8, 5.3), (0, -3.4, 6.0)], [0.9, 1.65, 1.5, 2.0, 1.3], c, 7)
    m.at(MOVE(0, -3.6, 6.4))
    head(m, 0.92)
    m.at(Matrix())
    for s in (-1, 1):
        m.tube([(1.0 * s, -2.0, 4.8), (1.3 * s, -4.2, 3.4), (1.2 * s, -5.8, 2.0), (1.2 * s, -7.0, 0.6)], [1.1, 0.8, 0.5, 0.1], c, 5)
        m.tube([(1.0 * s, 3.2, 4.8), (1.3 * s, 4.8, 3.6), (1.2 * s, 5.8, 2.4), (1.2 * s, 7.6, 0.7)], [1.25, 0.85, 0.5, 0.1], c, 5)
    for y, z, l in ((-2.6, 7.0, 2.3), (-1.2, 6.9, 2.6), (0.4, 6.2, 2.4), (2.0, 6.2, 2.0)):
        m.spike((0, y, z), (0, 1, 0.9), 0.75, l, (0, 0, 0), ("cyan", "aqua"), 4, 0.42)
    zag(m, [(0, 4.4, 4.6), (0, 6.8, 6.2), (0, 7.4, 5.2), (0, 10, 6.6)], [1.3, 1.5, 1.2, 0], BOLT, 0.8, (1, 0, 0))


def rock(m, c, s, turn, row="slate"):
    m.at(MOVE(*c) @ ROT(turn, "Z"))
    m.lathe([(0, s * 1.05, row), (0.55 * s, s, row), (0.95 * s, 0.35 * s, row), (0.8 * s, -0.4, row), (0, -0.4, row)], 5, u=0.36)
    m.at(Matrix())


def staff(m):  # his staff planted in broken stone (floor at the origin, 14 tall)
    for a, r, s in ((20, 1.7, 1.2), (95, 1.8, 1.3), (165, 1.8, 1.1), (235, 1.9, 1.35), (300, 1.8, 1.0)):
        rock(m, P(a, r), s, a, "stone")
    m.tube([(0, 0, 0), (0.1, 0, 4.4), (-0.35, 0, 6.4), (0.3, 0, 7.6), (0, 0, 9.0)], [0.5, 0.46, 0.5, 0.52, 0.6], lambda t, k: m.g("wood", 0.38 + 0.13 * (k % 3)), 6)
    m.plate([(0, 9.2), (0.8, 10.4), (0, 11.6), (-0.8, 10.4)], 1.0, "cyan", 0.45, None, 0.55)
    zag(m, [(0, 0, 8.6), (-1.5, 0, 9.6), (-1.0, 0, 10.8), (-2.7, 0, 12.4)], [1.1, 1.2, 1.1, 0], ("gold", "brass"), 0.7)
    zag(m, [(0, 0, 8.6), (1.5, 0, 9.6), (1.0, 0, 10.8), (2.7, 0, 12.4)], [1.1, 1.2, 1.1, 0], ("gold", "brass"), 0.7)
    zag(m, [(-0.5, 0.2, 11.4), (0.6, 0.2, 12.4), (-0.2, 0.2, 13.0), (0.4, 0.2, 15.0)], [1.0, 1.3, 1.0, 0], ("gold", "brass"), 0.7)


def rubble(m):  # broken floor thrown open round him (floor at the origin, 19 wide)
    for i, (r, s) in enumerate(((7.0, 2.4), (7.6, 1.8), (6.8, 2.6), (7.4, 1.9), (7.0, 2.3), (7.6, 1.7), (6.9, 2.5), (7.4, 2.0))):
        a = 45 * i + 12
        d, t = P(a, 1), P(a + 90, 1)
        q = [d * (r - 2.6) - t * s * 0.7, d * (r - 2.6) + t * s * 0.7, d * (r + 1.4) + t * s + V((0, 0, 1.9 * s * 0.8)), d * (r + 1.4) - t * s + V((0, 0, 1.9 * s * 0.7))]
        m.slab(q, 1.0, "slate", u=0.42)


def disc(m):  # storm disc over him (its under side at the origin, 21 wide)
    n = 12
    rim = [P(360 * i / n, 9.6 + (0.9 if i % 3 == 0 else -0.5 * (i % 2)), 1.0 + 0.3 * (i % 2)) for i in range(n)]
    top = [p * 0.55 + V((0, 0, 1.9 + 0.3 * (i % 3))) for i, p in enumerate(rim)]
    low = [p * 0.6 + V((0, 0, -1.0 - 0.25 * (i % 2))) for i, p in enumerate(rim)]
    for i in range(n):
        j = (i + 1) % n
        o = rim[i] + rim[j]
        m.lit([rim[i], rim[j], top[j], top[i]], "slate", o + V((0, 0, 12)), 0.36)
        m.lit([rim[i], rim[j], low[j], low[i]], "indigo", o - V((0, 0, 16)), 0.3)
        m.lit([top[i], top[j], (0, 0, 3.2)], "slate", (0, 0, 1), 0.4)
        m.lit([low[i], low[j], (0, 0, -0.7)], "cyan", (0, 0, -1), 0.5)


def ring(m):  # four jagged arcs round his feet (floor at the origin, 17 wide)
    for i in range(4):
        pts = [P(90 * i + a, r, z) for a, r, z in ((4, 8.2, 0.3), (24, 7.2, 1.3), (34, 8.4, 0.9), (56, 7.4, 2.0), (76, 8.2, 0.3))]
        m.ribbon(pts, [0, 1.2, 1.5, 1.2, 0], P(90 * i + 40, 1), 0.5, BOLT, 0.6, 0.6)


def slab(m):  # chunk of floor
    m.plate([(-1.0, -0.8), (0.8, -1.0), (1.2, 0.4), (0.2, 1.1), (-0.9, 0.7)], 1.3, "slate", 0.26, None, 0.42)


def shard(row):
    def draw(m):
        m.gem((0, 0, 0), 0.62, 1.25, row, 4, 0.4, 0.55)
    return draw


def core(m):  # breakable: the beast's head on a ring of bolts (floor at the origin, 7 wide, 8.4 tall)
    for a, r, s in ((30, 2.0, 1.2), (110, 2.0, 1.1), (190, 2.1, 1.3), (270, 1.9, 1.0), (340, 2.0, 1.1)):
        rock(m, P(a, r), s, a, "slate")
    m.at(MOVE(0, 0.6, 4.4))
    head(m, 1.35)
    m.at(Matrix())
    m.tube([(0, 1.6, 0.4), (0, 1.5, 2.4), (0, 0.8, 4.2)], [1.3, 1.6, 1.9], lambda t, k: m.g("aqua", 0.36 + 0.13 * (k % 3)), 6)


PROPS = {"StoBolt": bolt, "StoZig": zig("cyan", "aqua"), "StoZigGold": zig("sun", "gold"), "StoOrb": orb, "StoBurst": burst, "StoWolf": wolf, "StoHead": lambda m: head(m, 1.0), "StoStaff": staff, "StoRubble": rubble,
         "StoDisc": disc, "StoRing": ring, "StoRock": slab, "StoShard": shard("cyan"), "StoShardGold": shard("sun"), "StoCore": core}
