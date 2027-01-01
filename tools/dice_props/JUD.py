"""Boss RB3 Grand Magistrate, in match studs (boss 12 tall, die 4): the falling gavel, wax seals, the balance, the iron dock, scrolls, his court of statues."""
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def gavel(m):  # head standing on its face (middle of the face at the origin, 7.4 wide, 10 tall), handle to +X
    m.lathe([(0, 10, "gold"), (2.7, 10, "gold"), (3.5, 9.2, "gold"), (3.5, 8.0, "gold"), (3.2, 7.8, "wood"), (3.2, 6.1, "wood"), (3.7, 5.9, "gold"), (3.7, 4.3, "gold"), (3.2, 4.1, "wood"), (3.2, 2.2, "wood"), (3.5, 2.0, "gold"), (3.5, 0.8, "gold"), (2.7, 0, "gold"), (0, 0, "sun")], 8, u=0.5)
    m.tube([(3.4, 0, 5.1), (5.0, 0, 5.1)], [1.05, 0.95], lambda t, k: m.g("gold", 0.4 + 0.1 * (k % 3)), 6)
    m.tube([(5.0, 0, 5.1), (11.6, 0, 5.1)], [0.62, 0.62], lambda t, k: m.g("wood", 0.4 + 0.12 * (k % 3)), 6)
    m.tube([(11.6, 0, 5.1), (12.0, 0, 5.1), (13.2, 0, 5.1), (13.6, 0, 5.1)], [0.7, 1.05, 1.05, 0.6], lambda t, k: m.g("gold", 0.4 + 0.1 * (k % 3)), 6)


def wedge(m):  # gold slab torn out of the floor (inner edge at the origin, points to -Y)
    a = [(-0.9, 0), (0.9, 0), (1.4, -3.4), (-1.4, -3.4)]
    top = [V((x, y, 0.5 + 1.5 * -y / 3.4)) for x, y in a]
    bot = [V((x * 0.8, y, -0.7)) for x, y in a]
    m.lit(top, "gold", (0, 0, 1), 0.62)
    m.lit(bot, "brass", (0, 0, -1), 0.3)
    for i in range(4):
        j = (i + 1) % 4
        m.lit([top[i], top[j], bot[j], bot[i]], "gold", (top[i] + bot[j]) / 2 - V((0, -1.7, 0.4)), 0.42)


def balance(m, k):
    """Small scales drawn on a seal, lying (up = +Y)."""
    m.box((0, 0, 0), (0.24 * k, 2.2 * k, 0.24), "sun", 0.55, chamfer=0)
    m.box((0, 0.85 * k, 0), (2.7 * k, 0.24 * k, 0.24), "sun", 0.6, chamfer=0)
    m.box((0, -1.1 * k, 0), (1.3 * k, 0.24 * k, 0.24), "sun", 0.55, chamfer=0)
    for s in (-1, 1):
        for q in (-1, 1):
            m.slab([(1.25 * s * k, 0.85 * k, 0), ((1.25 * s + 0.5 * q) * k, -0.25 * k, 0), ((1.25 * s + 0.34 * q) * k, -0.25 * k, 0)], 0.2, "sun", u=0.6)
        m.slab([((1.25 * s - 0.62) * k, -0.22 * k, 0), ((1.25 * s + 0.62) * k, -0.22 * k, 0), ((1.25 * s + 0.35) * k, -0.6 * k, 0), ((1.25 * s - 0.35) * k, -0.6 * k, 0)], 0.24, "sun", u=0.6)


def seal(m):  # wax seal lying on a die (floor at the origin, 5 wide)
    n = 12
    rim = [P(360 * i / n, 2.5 + (0.16 if i % 2 else -0.14)) for i in range(n)]
    for i in range(n):
        a, b = rim[i], rim[(i + 1) % n]
        A, B = a * 0.8 + V((0, 0, 0.95)), b * 0.8 + V((0, 0, 0.95))
        C, D = a * 0.7 + V((0, 0, 0.7)), b * 0.7 + V((0, 0, 0.7))
        m.lit([a, b, b + V((0, 0, 0.55)), a + V((0, 0, 0.55))], "rust", a + b, 0.42)
        m.lit([a + V((0, 0, 0.55)), b + V((0, 0, 0.55)), B, A], "rust", a + b + V((0, 0, 4)), 0.5)
        m.lit([A, B, D, C], "rust", V((0, 0, 1)) - (a + b) * 0.2, 0.38)
    m.lit([p * 0.7 + V((0, 0, 0.7)) for p in rim], "rust", (0, 0, 1), 0.4)
    m.lit(list(rim), "rust", (0, 0, -1), 0.3)
    m.at(MOVE(0, 0, 0.8))
    balance(m, 0.95)
    m.at(Matrix())


def stamp(m):  # hand stamp (its face at the origin, 3.6 wide, 7 tall)
    m.lathe([(0, 7, "wood"), (1.0, 7, "wood"), (1.25, 6.4, "wood"), (1.1, 2.4, "wood"), (1.9, 1.8, "gold"), (2.0, 0.5, "gold"), (1.8, 0, "gold"), (1.5, 0, "gold"), (0, 0.35, "rust")], 8, u=0.48)


def post(m):  # foot and pillar of the balance (floor at the origin, 15 tall)
    m.lathe([(0, 1.0, "wood"), (3.6, 1.0, "wood"), (3.9, 0.6, "wood"), (3.9, 0, "wood"), (0, 0, "wood")], 8, u=0.42)
    m.lathe([(0, 12.6, "gold"), (0.7, 12.6, "gold"), (0.95, 11.6, "gold"), (0.7, 11.2, "gold"), (0.95, 4.2, "gold"), (1.6, 3.6, "gold"), (1.6, 3.0, "gold"), (2.4, 2.2, "gold"), (3.0, 1.7, "gold"), (3.0, 0.9, "gold"), (0, 0.9, "gold")], 8, u=0.5)
    m.gem((0, 0, 13.9), 0.95, 1.7, "gold", 4, u=0.6)


def arm(m):  # the balance's beam (pivot at the origin, 15 wide)
    for s in (-1, 1):
        m.slab([(0, 0, -0.9), (0, 0, 0.9), (6.6 * s, 0, 0.35), (6.6 * s, 0, -0.35)], 0.9, "gold", u=0.52)
        m.gem((7.1 * s, 0, 0), 0.8, 0.95, "gold", 6, u=0.55)
    m.plate([(0, 1.5), (1.3, 0), (0, -1.5), (-1.3, 0)], 1.8, "gold", 0.5, None, 0.6)


def pan(m):  # bowl on three rods (hook at the origin, 5.4 deep, 5.6 wide)
    for a in (90, 210, 330):
        d = P(a, 2.4, -4.4)
        m.tube([(0, 0, 0), d], [0.17, 0.17], lambda t, k: m.g("gold", 0.5 + 0.1 * (k % 3)), 4)
    m.lathe([(0, -4.7, "brass"), (2.1, -4.4, "brass"), (2.8, -4.1, "gold"), (2.8, -4.6, "gold"), (1.7, -5.6, "gold"), (0, -5.8, "gold")], 8, u=0.5)


def cage(m):  # iron dock round one die (floor at the origin, 6 wide)
    for x in (-2.7, 2.7):
        for y in (-2.7, 2.7):
            m.box((x, y, 2.0), (0.8, 0.8, 4.2), "iron", 0.3, chamfer=0.1)
            m.box((x, y, 0.7), (1.0, 1.0, 0.5), "gold", 0.45, chamfer=0.1)
            m.gem((x, y, 5.0), 0.62, 1.0, "gold", 4, math.pi / 4, 0.6)
    for a in range(4):
        m.at(ROT(90 * a, "Z"))
        for z in (0.9, 3.3):
            m.box((0, -2.7, z), (4.8, 0.3, 0.4), "iron", 0.34, chamfer=0)
        for x in (-1.5, -0.5, 0.5, 1.5):
            m.box((x, -2.7, 2.2), (0.36, 0.42, 3.8), "iron", 0.36, chamfer=0)
    m.at(Matrix())


def dock(m):  # breakable: the lock of the iron dock on its stand (floor at the origin, 6 wide, 8.6 tall)
    m.box((0, 0, 0.6), (5.8, 4.0, 1.2), "iron", 0.34, chamfer=0.14)
    m.box((0, 0, 1.35), (4.8, 3.2, 0.4), "gold", 0.45, chamfer=0.1)
    m.plate([(-2.0, 1.5), (2.0, 1.5), (2.4, 2.2), (2.4, 5.0), (1.8, 5.7), (-1.8, 5.7), (-2.4, 5.0), (-2.4, 2.2)], 2.0, "gold", 0.12, None, 0.46)
    m.tube([(-1.5, 0, 5.4), (-1.5, 0, 7.2), (-0.8, 0, 8.3), (0.8, 0, 8.3), (1.5, 0, 7.2), (1.5, 0, 5.4)], [0.45] * 6, lambda t, k: m.g("steel", 0.35 + 0.12 * (k % 3)), 6)
    m.plate([(-0.35, 3.9), (0.35, 3.9), (0.6, 4.5), (0, 5.0), (-0.6, 4.5)], 0.6, "coal", 0.2, None, 0.3, 0.1, -0.95)
    m.plate([(-0.3, 4.0), (0.3, 4.0), (0.5, 2.6), (-0.5, 2.6)], 0.6, "coal", 0.2, None, 0.3, 0.1, -0.95)
    for s in (-1, 1):
        m.box((2.5 * s, 0, 3.0), (0.6, 0.6, 3.8), "iron", 0.34, chamfer=0.1)
        m.gem((2.5 * s, 0, 5.6), 0.5, 0.9, "gold", 4, u=0.6)


def scroll(m):  # open scroll, upright (centre at the origin, 4.4 wide, 4 tall)
    pts = [(-1.8, 0.35), (-0.6, -0.1), (0.6, -0.1), (1.8, 0.35)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        m.slab([(x0, y0, -1.7), (x1, y1, -1.7), (x1, y1, 1.7), (x0, y0, 1.7)], 0.16, "paper", u=0.62)
    for s in (-1, 1):
        m.tube([(1.95 * s, 0.35, -1.9), (1.95 * s, 0.35, 1.9)], [0.42, 0.42], lambda t, k: m.g("paper", 0.42 + 0.1 * (k % 3)), 6)
        for z in (-2.1, 2.1):
            m.box((1.95 * s, 0.35, z), (0.55, 0.55, 0.5), "gold", 0.5, chamfer=0.1)


def pillar(m):  # ivory pillar of his court (floor at the origin, 5 wide, 14 tall)
    m.box((0, 0, 0.6), (5, 5, 1.3), "bone", 0.5, chamfer=0.1)
    m.box((0, 0, 1.6), (4.2, 4.2, 0.9), "bone", 0.55, chamfer=0.1)
    m.box((0, 0, 2.3), (3.6, 3.6, 0.6), "gold", 0.5, chamfer=0.1)
    m.lathe([(0, 11.2, "bone"), (1.8, 11.2, "bone"), (2.1, 2.5, "bone"), (0, 2.5, "bone")], 4, turn=math.pi / 4, u=0.55)
    m.plate([(0, 8.4), (0.8, 7.0), (0, 5.6), (-0.8, 7.0)], 0.4, "gold", 0.4, None, 0.5, 0.42, -1.45)
    m.box((0, 0, 11.4), (3.5, 3.5, 0.6), "gold", 0.5, chamfer=0.1)
    m.box((0, 0, 12.2), (4.2, 4.2, 1.0), "bone", 0.55, chamfer=0.1)
    m.box((0, 0, 13.3), (5, 5, 1.4), "bone", 0.55, chamfer=0.1)


def statue(m):  # hooded statue that offers a bowl (floor at the origin, 6 wide, 14 tall), looking to -Y
    m.box((0, 0, 0.6), (5.6, 4.6, 1.2), "iron", 0.3, chamfer=0.1)
    m.box((0, 0, 1.5), (4.8, 3.8, 0.7), "gold", 0.4, chamfer=0.1)
    m.lathe([(0, 9.6, "iron"), (1.7, 9.4, "iron"), (1.9, 7.6, "iron"), (2.3, 1.8, "iron"), (0, 1.8, "iron")], 6, u=0.52)
    m.plate([(-0.7, 1.9), (0.7, 1.9), (0.55, 6.6), (-0.55, 6.6)], 0.5, "gold", 0.1, None, 0.42, 0.4, -2.05)
    m.lathe([(0, 14.0, "iron"), (0.7, 13.2, "iron"), (1.6, 11.6, "iron"), (1.75, 10.2, "iron"), (1.3, 9.2, "iron"), (0, 9.2, "iron")], 6, u=0.5)
    m.plate([(0, 12.6), (0.75, 11.6), (0.6, 10.2), (0, 9.8), (-0.6, 10.2), (-0.75, 11.6)], 0.6, "stone", 0.3, None, 0.3, 0.3, -1.45)
    for s in (-1, 1):
        m.tube([(1.7 * s, 0, 9.0), (2.4 * s, -0.8, 7.4), (1.3 * s, -2.6, 7.6)], [0.95, 0.95, 0.85], lambda t, k: m.g("iron", 0.36 + 0.12 * (k % 3)), 6)
        m.box((1.0 * s, -2.9, 7.7), (0.8, 0.9, 0.7), "stone", 0.45, chamfer=0.15)
    m.at(MOVE(0, -3.0, 7.9))
    m.lathe([(0, 0.7, "sun"), (1.3, 0.9, "sun"), (1.7, 1.2, "gold"), (1.5, 0.3, "gold"), (0.8, -0.4, "gold"), (0, -0.5, "gold")], 8, u=0.55)
    m.at(Matrix())


def ring(m):  # gold circle on the floor (17 wide)
    m.hoop(8.2, 0.45, 0.25, "sun", 28, u=0.6)
    m.hoop(7.2, 0.2, 0.2, "gold", 28, u=0.5)


def burst(m):  # gold crown round a struck die (floor at the origin; low at the viewer's side)
    for i in range(10):
        a = -90 + 36 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.spike(d * 2.9 + V((0, 0, -0.3)), d * 0.9 + V((0, 0, 1)), 0.75, (4.0 if i % 2 == 0 else 2.6) * (1 - 0.6 * front), (0, 0, 0), ("sun", "gold"), 4, 0.4)


def arrow(m):  # flat arrow that points up (foot at the origin, 5 tall)
    m.plate([(-0.7, 0), (0.7, 0), (0.7, 2.6), (1.7, 2.6), (0, 5.0), (-1.7, 2.6), (-0.7, 2.6)], 0.5, "sun", 0.1, None, 0.62)


def plate(m):  # torn page
    pts = [(-1.3, 0.3), (0, -0.05), (1.3, 0.3)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        m.slab([(x0, y0, -0.8), (x1, y1, -0.95), (x1, y1, 0.75), (x0, y0, 0.9)], 0.18, "paper", u=0.6)


def spark(m):
    m.gem((0, 0, 0), 0.42, 0.95, "sun", 4, u=0.6)


def chunk(row):
    def draw(m):
        m.plate([(-0.9, -0.8), (0.7, -1.0), (1.1, 0.4), (0.1, 1.1), (-0.8, 0.6)], 1.1, row, 0.28, None, 0.48)
    return draw


PROPS = {"JudGavel": gavel, "JudWedge": wedge, "JudSeal": seal, "JudStamp": stamp, "JudPost": post, "JudArm": arm, "JudPan": pan, "JudCage": cage, "JudDock": dock, "JudScroll": scroll, "JudPillar": pillar,
         "JudStatue": statue, "JudRing": ring, "JudBurst": burst, "JudArrow": arrow, "JudPage": plate, "JudSpark": spark, "JudGold": chunk("gold"), "JudWood": chunk("wood"), "JudWax": chunk("rust")}
