"""Boss W1B3 Crimson Knight, in match studs (boss 12 tall, die 4): great crescent slash, forged swords, winged shield, shadow knight, wax oath seal, blade flames."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

FRONT = ROT(90, "X")
P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def rubble(m, r, n, s, row="wine", a0=0.0, a1=360.0, tilt=26, z=0.3, u=0.3):
    """Broken floor slabs standing up in a ring."""
    for i in range(n):
        a = a0 + (a1 - a0) * i / n + 9 * math.sin(i * 2.3)
        k = s * (0.8 + 0.45 * abs(math.sin(i * 1.3 + 0.4)))
        m.at(ROT(a, "Z") @ MOVE(r + 0.22 * r * math.sin(i * 1.9) * 0.6, 0, z) @ ROT(tilt + 10 * math.sin(i * 1.7), "Y"))
        m.slab([(-0.8 * k, -1.1 * k, 0), (0.7 * k, -0.85 * k, 0), (1.0 * k, 0.35 * k, 0), (0.2 * k, 1.15 * k, 0), (-0.85 * k, 0.7 * k, 0)], 0.75 * k, row, None, u, 0.42)
    m.at(Matrix())


def slash(m):  # the great cleave: a layered crescent in the floor plane, hollow towards +Y, its rim torn into spikes (centre = middle of the blade)
    C = (0, 6.4, 0)
    X, Y = (1, 0, 0), (0, 1, 0)
    m.arc(8.2, 172, 368, 6.6, ("crimson", "crimson"), 0.5, 18, (X, Y), C, peak=0.5, lo=0.42, hi=0.7)
    m.arc(9.9, 180, 360, 2.6, ("crimson", "crimson"), 1.1, 18, (X, Y), C, peak=0.5, lo=0.75, hi=0.95)
    m.arc(11.2, 190, 350, 0.8, ("red", "crimson"), 1.2, 16, (X, Y), C, peak=0.5, lo=0.5, hi=0.75)
    m.arc(6.2, 184, 356, 1.6, ("wine", "crimson"), 1.3, 16, (X, Y), C, peak=0.5, lo=0.3, hi=0.6)
    for a, h, w in ((200, 4.0, 1.5), (222, 3.0, 1.2), (243, 4.6, 1.6), (268, 3.4, 1.3), (292, 4.6, 1.6), (314, 3.2, 1.3), (333, 2.6, 1.0)):
        b = V(C) + P(a, 10.8)
        d = (P(a, 1) * 0.5 + P(a + 90, 1) * 0.9).normalized()
        m.ribbon([b - d * 1.4, b + d * h * 0.35, b + d * h], [w * 0.6, w, 0], (0, 0, 1), 0.6, ("crimson", "crimson"), 0.4, 0.95)


def crack(m):  # slabs forced up round a struck die, red light in the seams (floor at the origin)
    m.hoop(3.5, 0.8, 0.1, "red", 12, z=0.03, wob=lambda i: 1.0 + 0.1 * (i % 2), u=0.42, k=0.1)
    rubble(m, 4.0, 8, 0.85)
    m.cracks(2.6, 6.6, 7, "crimson", 0.5, 0.08, 2)


def forged(m, L, w, blade, edge, y=0.36, u=0.5):
    """Great sword with its point at the origin and the pommel up; flat side to the viewer."""
    T = L * 0.16
    out = [(-w / 2, L), (-w * 0.44, T), (0, 0), (w * 0.44, T), (w / 2, L)]
    for s in (Matrix(), MIRROR):
        m.at(BASE[0] @ s)
        m.slab([(w * 0.27, 0, L), (w * 0.5, 0, L), (w * 0.44, 0, T), (0, 0, 0), (0, 0, T * 1.5), (w * 0.24, 0, T * 1.55)], y * 1.15, edge, None, u + 0.12, 0.35)
    m.at(BASE[0])
    m.plate([(out[0][0] * 0.62, L), (out[1][0] * 0.62, T * 1.35), (0, T * 0.6), (out[3][0] * 0.62, T * 1.35), (out[4][0] * 0.62, L)], y * 1.7, blade, 0.42, None, u, 0.42)
    g = w * 0.95
    for s in (Matrix(), MIRROR):
        m.at(BASE[0] @ s)
        m.plate([(0, L + 0.42 * w), (g * 0.7, L + 0.3 * w), (g * 1.45, L + 0.62 * w), (g * 1.62, L + 0.2 * w), (g * 1.1, L - 0.18 * w), (0, L - 0.28 * w)], y * 2.4, "gold", 0.22, None, 0.42)
    m.at(BASE[0])
    m.gem((0, -y * 1.1, L + 0.08 * w), w * 0.3, w * 0.36, "sun", 4, u=0.62)
    m.lathe([(0, L + 1.7 * w, "wine"), (w * 0.17, L + 1.7 * w, "wine"), (w * 0.2, L + 1.0 * w, "wine"), (w * 0.17, L + 0.3 * w, "wine"), (0, L + 0.3 * w, "wine")], 6, u=0.45)
    m.gem((0, 0, L + 2.02 * w), w * 0.3, w * 0.42, "gold", 4, u=0.5)


BASE = [Matrix()]


def placed(m, at, draw, *a):
    BASE[0] = m.m @ at
    m.at(BASE[0])
    draw(m, *a)
    BASE[0] = Matrix()
    m.at(BASE[0])


def guard(m):  # the parry sword: dark blade with gold edges standing in cracked, glowing ground
    placed(m, MOVE(0, 0, -0.9), forged, 7.4, 1.7, "dark", "gold")
    rubble(m, 1.9, 6, 0.62)
    m.cracks(0.6, 4.6, 8, "crimson", 0.55, 0.08, 1)
    m.lathe([(0, 0.34, "red"), (0.9, 0.18, "red"), (1.35, 0.04, "red"), (0, 0.0, "red")], 7, u=0.45, k=0.1)


def blade(m):  # crimson sword with gold guard, point at the origin
    forged(m, 6.4, 1.6, "wine", "crimson", 0.34, 0.66)


KITE = [(0, 4.6), (1.5, 4.0), (2.35, 3.9), (2.45, 0.9), (1.55, -1.7), (0, -3.6)]


def kite(m, k=1.0, face="wine", rim="gold", u=0.42):
    pts = [(x * k, z * k) for x, z in KITE]
    pts += [(-x, z) for x, z in reversed(pts[1:-1])]
    m.plate(pts, 0.9 * k, rim, 0.17, None, 0.48)
    m.plate([(x * 0.82, z * 0.82 + 0.1 * k) for x, z in pts], 1.25 * k, face, 0.22, None, u)
    c = m.m.copy()
    m.at(c @ MOVE(0, -0.62 * k, 0.55 * k))
    m.gem((0, 0, 0), 0.8 * k, 1.45 * k, "gold", 4, u=0.55)
    m.at(c)


def shield(m):  # winged shield, centre at the origin
    kite(m, 1.0, "crimson")
    for s in (Matrix(), MIRROR):
        m.at(s)
        for i, (z, L, up) in enumerate(((3.0, 3.6, 0.95), (1.5, 3.2, 0.7), (0.1, 2.6, 0.5), (-1.2, 1.9, 0.35))):
            d = V((1, 0, up)).normalized()
            b = V((1.0 - 0.12 * i, -0.62 + 0.1 * i, z - 0.6))
            m.ribbon([b, b + d * L * 0.35, b + d * L * 0.75, b + d * L + V((0, 0, 0.35))], [0.7, 1.15, 0.95, 0], (0, -1, 0), 0.5, ("sun", "gold"), 0.35, 0.8)
    m.at(Matrix())


def rank(m):  # armoured shadow rising out of black spikes behind a kite shield (floor at the origin, front -Y)
    m.lathe([(0, 5.4, "wine"), (1.5, 5.2, "wine"), (2.3, 4.4, "wine"), (2.0, 2.4, "dark"), (2.6, 0, "dark"), (0, 0, "dark")], 8, u=0.4)
    for s in (Matrix(), MIRROR):  # shoulders
        m.at(s @ MOVE(2.75, 0, 4.45) @ ROT(20, "Y"))
        m.lathe([(0, 0.85, "crimson"), (1.0, 0.65, "crimson"), (1.55, -0.1, "gold"), (1.6, -0.4, "wine"), (0, -0.4, "wine")], 7, u=0.38)
        m.at(s)
        m.box((2.7, -0.4, 3.0), (1.05, 1.1, 2.4), "wine", 0.35, chamfer=0.2)
    m.at(MOVE(0, -0.15, 6.4))  # helmet
    m.lathe([(0, 1.7, "crimson"), (0.95, 1.35, "crimson"), (1.45, 0.45, "crimson"), (1.4, -0.7, "wine"), (1.0, -1.25, "wine"), (0, -1.25, "wine")], 8, turn=math.pi / 8, u=0.42)
    for s in (Matrix(), MIRROR):  # visor
        m.at(MOVE(0, -1.45, 6.35) @ s)
        m.slab([(0, 0, 0.15), (1.05, 0.35, 0.75), (1.1, 0.4, 0.25), (0.28, 0.0, -0.3), (0.24, 0.05, -1.15), (0, 0, -1.3)], 0.34, "sun", None, 0.7, 0.2)
    m.at(Matrix())
    m.spike((0, 0.1, 7.6), (0, 0.12, 1), 0.62, 3.0, rows=("crimson", "red"), n=4, lo=0.3)
    m.at(MOVE(2.35, -2.6, 3.3) @ ROT(-8, "Z") @ ROT(-7, "X"))
    kite(m, 0.98)
    m.at(Matrix())
    for i in range(16):
        a = 22.5 * i + 6 * math.sin(i * 2.7)
        r = 3.9 + 0.9 * (i % 2)
        m.spike(P(a, r, -0.4), (V((0, 0, 1)) + P(a, 0.85 + 0.3 * math.sin(i))).normalized(), 0.95 + 0.2 * (i % 3), 3.3 + 1.6 * abs(math.sin(i * 1.7)), rows=("wine", "dark", "wine"), n=4, lo=0.12)
    m.hoop(5.6, 2.2, 0.12, "red", 16, z=0.04, wob=lambda i: 1 + 0.16 * (i % 2), u=0.42, k=0.1)


def seal(m):  # wax oath seal for the top of a die: gold sword pressed in, drips, four chains down to the floor (die top at the origin)
    m.lathe([(0, 0.5, "crimson"), (1.35, 0.5, "crimson"), (1.5, 0.78, "crimson"), (1.95, 0.7, "crimson"), (2.3, 0.35, "crimson"), (2.35, 0.0, "crimson"), (0, 0, "wine")], 14, u=0.46)
    for a, L, w in ((262, 1.9, 0.42), (292, 1.2, 0.36), (238, 0.9, 0.34), (20, 1.5, 0.38), (150, 1.3, 0.38), (90, 1.6, 0.4), (200, 0.8, 0.32)):
        b = P(a, 2.2, 0.15)
        m.tube([b - P(a, 0.5), b + V((0, 0, -0.1)) + P(a, 0.08), b + P(a, 0.1, -L * 0.7), b + P(a, 0.1, -L)], [w, w, w * 0.75, w * 0.9], lambda t, k: m.g("crimson", 0.35 + 0.15 * (k % 3)), n=6)
    placed(m, MOVE(0, 0, 0.66) @ ROT(-90, "X") @ MOVE(0, 0, -1.55), forged, 1.9, 0.62, "gold", "gold", 0.17, 0.6)
    for a in (45, 135, 225, 315):
        m.chain([P(a, 1.9, 0.3), P(a, 3.1, -0.15), P(a, 4.4, -2.0), P(a, 5.4, -3.85)], "gold", 1.4, 0.17, 0.72)
        m.chunk(P(a, 5.5, -3.85), 0.42, "crimson", a, 0.45)


def fury(m):  # crown of blade flames cutting out of the floor (the knight stands inside; radius 7)
    m.hoop(8.4, 2.0, 0.16, "red", 20, z=0.04, wob=lambda i: 1 + 0.12 * (i % 2), u=0.42, k=0.1)
    for i in range(30):
        a = 12 * i + 4 * math.sin(i * 1.9)
        front = max(0.0, math.cos(math.radians(a + 90)))  # keep the blades low where the viewer looks in
        h = (9.0 if i % 3 == 0 else 6.0 if i % 3 == 1 else 3.8) * (1 - 0.62 * front)
        d, t, up = P(a, 1), P(a + 90, 1) * (1 if math.cos(math.radians(a)) > 0 else -1), V((0, 0, 1))
        b = P(a, (6.3, 7.4, 8.3)[i % 3], -0.3)
        m.ribbon([b, b + d * 1.0 + up * h * 0.3, b + d * 1.5 + t * 0.5 + up * h * 0.62, b + d * 0.9 + t * 1.3 + up * h], [1.9, 2.7, 1.7, 0], d, 0.8, ("crimson", "wine") if i % 3 == 0 else ("crimson", "crimson"), 0.3, 1.0)


def shard(m):  # curved crimson splinter
    m.arc(3.0, -48, 52, 1.05, ("crimson", "crimson"), 0.55, 5, ((1, 0, 0), (0, 0, 1)), (-2.6, 0, 0), peak=0.45, lo=0.35, hi=0.95)


def gem(m):
    m.gem((0, 0, 0), 0.6, 0.95, "crimson", 5, u=0.62)


def grave(m):  # torn floor for the arrival: slabs in two rings, burning seams
    rubble(m, 4.6, 10, 1.25, "wine", tilt=20, u=0.32)
    rubble(m, 7.6, 14, 1.6, "dark", 12, 372, 15, 0.2, 0.42)
    m.cracks(2.2, 10.5, 9, "crimson", 0.7, 0.1, 4)


def helm(m):  # his empty helmet with the long plume (centre at the origin)
    m.lathe([(0, 1.7, "crimson"), (0.95, 1.35, "crimson"), (1.45, 0.45, "crimson"), (1.4, -0.7, "crimson"), (1.0, -1.3, "wine"), (0, -1.0, "dark")], 8, turn=math.pi / 8, u=0.48)
    for s in (Matrix(), MIRROR):
        m.at(MOVE(0, -1.42, 0) @ s)
        m.slab([(0, 0, 0.15), (1.05, 0.35, 0.75), (1.1, 0.4, 0.25), (0.28, 0.0, -0.3), (0.24, 0.05, -1.15), (0, 0, -1.3)], 0.34, "sun", None, 0.7, 0.2)
    m.at(Matrix())
    for dy, w, h in ((0, 1.2, 0), (0.25, 0.9, -0.6)):
        m.ribbon([(0, dy, 1.4), (0.3, dy, 2.8), (1.6, dy, 3.9 + h), (3.3, dy, 3.6 + h), (4.8, dy, 4.3 + h)], [0.5, w, w * 1.1, w * 0.75, 0], (0, -1, 0), 0.5, ("red", "crimson"), 0.35, 0.9)


def pauldron(m):  # one shoulder plate
    m.at(ROT(15, "Y"))
    m.lathe([(0, 1.0, "crimson"), (1.0, 0.75, "crimson"), (1.6, 0.0, "gold"), (1.75, -0.35, "gold"), (1.5, -0.5, "wine"), (0, -0.2, "dark")], 7, u=0.45)
    m.gem((0, 0, 1.05), 0.35, 0.4, "gold", 4)
    m.at(Matrix())


def greave(m):  # a boot plate
    m.lathe([(0, 1.5, "dark"), (0.75, 1.5, "gold"), (0.95, 1.1, "crimson"), (0.7, -0.6, "crimson"), (0.9, -1.1, "wine"), (0, -1.1, "wine")], 6, u=0.45)
    m.gem((0, -0.85, 1.0), 0.42, 0.7, "gold", 4)
    m.slab([(-0.7, 0.5, -1.35), (0.7, 0.5, -1.35), (0.6, -1.5, -1.35), (-0.6, -1.5, -1.35)], 0.6, "crimson", None, 0.42)


PROPS = {"CriSlash": slash, "CriCrack": crack, "CriGuard": guard, "CriBlade": blade, "CriShield": shield, "CriRank": rank, "CriSeal": seal, "CriFury": fury, "CriShard": shard, "CriGem": gem,
         "CriGrave": grave, "CriHelm": helm, "CriPauldron": pauldron, "CriGreave": greave}
