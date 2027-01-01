"""Boss RB2 High Roller, in match studs (boss 12 tall, die 4): reel drums, gold tokens, lucky doors, the green burst of his punch."""
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
GREEN = ("neon", "green")


def star(r, k=0.45, n=5):
    return [(rr * math.sin(math.pi * i / n), rr * math.cos(math.pi * i / n)) for i, rr in ((i, r if i % 2 == 0 else r * k) for i in range(2 * n))]


def drum_body(m, face):  # upright drum (bottom rim at the origin, 6.4 wide, 7.4 tall), its picture to -Y
    m.lathe([(0, 7.1, "gold"), (2.3, 7.1, "gold"), (3.2, 7.4, "gold"), (3.3, 6.1, "gold"), (2.85, 5.9, "purple"), (2.85, 1.5, "purple"), (3.3, 1.3, "gold"), (3.2, 0, "gold"), (2.4, 0, "neon"), (0, 0.6, "neon")], 10, u=0.5)
    m.plate([(-1.75, 1.6), (1.75, 1.6), (1.75, 5.8), (-1.75, 5.8)], 0.9, "bone", 0.1, None, 0.55, 0.25, -2.6)
    m.at(MOVE(0, -3.12, 3.7))
    face(m)
    m.at(Matrix())
    for a in (0, 180, 60, 120):
        d = P(a, 1)
        m.box(d * 2.95 + V((0, 0, 3.7)), (0.5 if a in (0, 180) else 0.7, 0.7, 4.6), "gold", 0.5, chamfer=0.1)


def pips(m):
    for x, z in ((0, 0), (-0.95, 1.25), (0.95, 1.25), (-0.95, -1.25), (0.95, -1.25)):
        m.plate([(x + 0.36 * math.cos(math.tau * i / 6), z + 0.36 * math.sin(math.tau * i / 6)) for i in range(6)], 0.3, "coal", 0.2, None, 0.3, 0.1)


def drum(m):
    drum_body(m, pips)


def drum_star(m):
    drum_body(m, lambda m: m.plate(star(1.6), 0.5, "sun", 0.35, None, 0.6, 0.3))


def drum_gem(m):
    drum_body(m, lambda m: m.plate([(-1.3, 0.55), (-0.7, 1.2), (0.7, 1.2), (1.3, 0.55), (0, -1.4)], 0.6, "violet", 0.4, None, 0.5, 0.35))


def token(m):  # coin with a cut gem, lying (floor at the origin, 4.6 wide)
    m.lathe([(0, 0.8, "gold"), (1.6, 0.8, "gold"), (1.75, 1.0, "gold"), (2.15, 0.95, "gold"), (2.3, 0.7, "gold"), (2.3, 0.2, "gold"), (2.1, 0, "gold"), (0, 0, "brass")], 10, u=0.5)
    m.lathe([(0, 1.35, "violet"), (0.75, 1.35, "violet"), (1.4, 0.8, "violet"), (0, 0.7, "purple")], 6, u=0.5)


def coin(m):  # loose coin (centre at the origin)
    m.lathe([(0, 0.18, "gold"), (0.55, 0.18, "sun"), (0.62, 0.26, "gold"), (0.85, 0.2, "gold"), (0.85, -0.2, "gold"), (0, -0.2, "brass")], 8, u=0.55)


def door(m):  # one leaf (hinge foot at the origin, 7 wide to +X, 13.4 tall)
    out = [(0, 0), (7, 0), (7, 9.6), (5.2, 12.4), (0, 13.4)]
    inn = [(1, 1), (6, 1), (6, 9.2), (4.7, 11.3), (1, 12.1)]
    m.plate(inn, 0.7, "purple", 0.04, None, 0.4, 0.3)
    for i in range(5):  # thick gold frame, bar by bar
        j = (i + 1) % 5
        q = [V((out[i][0], 0, out[i][1])), V((out[j][0], 0, out[j][1])), V((inn[j][0], 0, inn[j][1])), V((inn[i][0], 0, inn[i][1]))]
        m.slab(q, 1.4, "gold", u=0.5)
    for x in (2.6, 4.3):
        m.box((x, 0, 6), (0.22, 0.86, 9), "plum", 0.45, chamfer=0)
    m.plate([(3.5, 8.4), (4.7, 6.3), (3.5, 4.2), (2.3, 6.3)], 2.0, "gold", 0.55, None, 0.55)
    m.box((5.4, 0, 6.3), (1.7, 1.6, 0.9), "gold", 0.5, chamfer=0.12)
    for z in (2.4, 10.6):
        m.box((0, 0, z), (1.5, 1.9, 1.7), "gold", 0.45, chamfer=0.14)


def burst(m):  # green splash round a die (floor at the origin; low at the viewer's side)
    for i in range(10):
        a = -90 + 36 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.spike(d * 2.9 + V((0, 0, -0.3)), d * 0.8 + V((0, 0, 1)), 0.8, (4.8 if i % 2 == 0 else 3.0) * (1 - 0.6 * front), (0, 0, 0), GREEN, 4, 0.45)


def wedge(row):
    def draw(m):  # slab torn out of the floor, leaning outwards (inner edge at the origin, points to -Y)
        a = [(-0.9, 0), (0.9, 0), (1.5, -3.6), (-1.5, -3.6)]
        top = [V((x, y, 0.6 + 1.6 * -y / 3.6)) for x, y in a]
        bot = [V((x * 0.8, y, -0.7)) for x, y in a]
        m.lit(top, row, (0, 0, 1), 0.62)
        m.lit(bot, row, (0, 0, -1), 0.3)
        c = V((0, -1.8, 0.4))
        for i in range(4):
            j = (i + 1) % 4
            m.lit([top[i], top[j], bot[j], bot[i]], row, (top[i] + bot[j]) / 2 - c, 0.42)
    return draw


def beam(m):  # light that falls out of a drum (foot at the origin, 8 tall)
    m.lathe([(0, 8, "neon"), (1.6, 8, "neon"), (2.3, 0, "neon"), (0, 0, "neon")], 8, u=0.75, k=0.12)


def flame(m):
    m.flame((0, 0, 0), 4.0, 1.7, 0.28, GREEN, lo=0.5, hi=0.9)


def crown(m):  # crown of green fire (foot at the origin, 11 wide, 8.6 tall)
    for x, h, w, s in ((0, 8.6, 3.4, 0.16), (-2.2, 6.6, 2.7, -0.3), (2.2, 6.4, 2.7, 0.3), (-4.2, 4.6, 2.1, -0.45), (4.2, 4.4, 2.1, 0.45)):
        m.flame((x, 0.2 * abs(x), 0.08 * x * x), h, w, s, GREEN, lo=0.45, hi=0.85)
        m.flame((x * 0.92, -0.7, 0.08 * x * x), h * 0.55, w * 0.62, s, ("lime", "neon"), lo=0.6, hi=1.0)


def ring(m):  # swoosh round his feet: four arcs (floor at the origin, 17 wide)
    for i in range(4):
        m.arc(8, 90 * i + 6, 90 * i + 74, 0.9, GREEN, 0.3, 9, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.2), peak=0.7, lo=0.5, hi=0.9)


def reel(m):  # breakable: a reel in its gold stand with a lever (floor at the origin, 7 wide, 8.6 tall)
    m.box((0, 0, 0.6), (6.4, 4.2, 1.2), "gold", 0.42, chamfer=0.14)
    m.box((0, 0, 1.4), (5.2, 3.2, 0.6), "purple", 0.4, chamfer=0.1)
    for s in (-1, 1):
        m.plate([(s * a, b) for a, b in ((2.3, 1.2), (3.1, 1.2), (3.1, 6.2), (2.3, 7.0))], 2.6, "gold", 0.12, None, 0.5)
    m.at(MOVE(0, 0, 4.7) @ ROT(90, "Y"))
    m.lathe([(0, 2.3, "purple"), (2.4, 2.3, "gold"), (2.5, 1.7, "gold"), (2.2, 1.6, "bone"), (2.2, -1.6, "bone"), (2.5, -1.7, "gold"), (2.4, -2.3, "gold"), (0, -2.3, "purple")], 10, u=0.55)
    m.at(MOVE(0, -2.25, 4.7) @ Matrix.Scale(0.85, 4))
    pips(m)
    m.at(Matrix())
    m.tube([(3.1, 0, 4.6), (4.1, 0, 4.8), (4.4, 0, 7.6)], [0.42, 0.42, 0.34], lambda t, k: m.g("steel", 0.4 + 0.1 * (k % 3)), 5)
    m.orb((4.4, 0, 8.1), 0.85, "crimson", 0)


def gate(m):  # breakable: a lucky door in its frame (floor at the origin, 6 wide, 8.4 tall)
    m.box((0, 0, 0.35), (6.6, 3.2, 0.7), "gold", 0.42, chamfer=0.14)
    for s in (-1, 1):
        m.box((2.6 * s, 0, 3.7), (1.0, 1.5, 6.6), "gold", 0.5, chamfer=0.12)
        m.gem((2.6 * s, 0, 7.6), 0.55, 0.9, "neon", 4, u=0.6)
    m.plate([(-2.2, 0.7), (2.2, 0.7), (2.2, 5.6), (0, 7.4), (-2.2, 5.6)], 0.8, "purple", 0.08, None, 0.42)
    m.plate([(-3.1, 6.0), (0, 8.4), (3.1, 6.0), (3.1, 6.9), (0, 9.3), (-3.1, 6.9)], 1.6, "gold", 0.08, None, 0.52)
    m.plate([(0, 6.0), (1.1, 4.0), (0, 2.0), (-1.1, 4.0)], 1.9, "gold", 0.55, None, 0.55)


def spark(m):
    m.gem((0, 0, 0), 0.42, 0.95, "neon", 4, u=0.65)


def block(row):
    def draw(m):
        m.plate([(-0.9, -0.7), (0.6, -1.0), (1.1, 0.5), (-0.3, 1.0)], 1.0, row, 0.25, None, 0.5)
    return draw


PROPS = {"RolDrum": drum, "RolDrumStar": drum_star, "RolDrumGem": drum_gem, "RolToken": token, "RolCoin": coin, "RolDoor": door, "RolBurst": burst, "RolWedge": wedge("gold"), "RolWedgeGreen": wedge("neon"),
         "RolBeam": beam, "RolFlame": flame, "RolCrown": crown, "RolRing": ring, "RolReel": reel, "RolGate": gate, "RolSpark": spark, "RolBlock": block("gold"), "RolChip": block("neon"), "RolScrap": block("purple")}
