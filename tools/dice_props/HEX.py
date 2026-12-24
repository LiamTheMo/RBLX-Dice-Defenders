"""Boss RB1 Hex Emperor, in match studs (boss 12 tall, die 4): crimson crescents with a black back, the hexagon seal, hanging blades, the bow of fire, the bone shrine and his skull throne."""
from .kit import CIRC, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
EDGE = ("crimson", "dark")
FIRE = ("fire", "orange")


def crescent(m):  # one cut, standing upright and running to -Y (centre at the origin, 12 tall)
    m.arc(6.6, 118, 242, 3.0, EDGE, 0.5, 12, ((0, 1, 0), (0, 0, 1)), (0, 3.6, 0), peak=0.5, lo=0.55, hi=0.55)


def sickle(m):  # small crescent that circles him (centre at the origin, 5 tall, back to -Y)
    m.arc(2.9, 20, 200, 1.35, EDGE, 0.5, 9, ((1, 0, 0), (0, 0, 1)), (0, 0, 0), peak=0.45, lo=0.5, hi=0.6)


def gash(m):  # cut left on a die: black rent with crimson thorns (floor at the origin; low at the viewer's side)
    for i in range(10):
        a = -90 + 36 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.spike(d * 2.9 + V((0, 0, -0.3)), d * 0.75 + V((0, 0, 1)), 0.62, (4.6 if i % 2 == 0 else 2.9) * (1 - 0.6 * front), (0, 0, 0), ("crimson", "wine"), 4, 0.3)
    m.at(MOVE(0, 0, 0.12) @ ROT(35, "Z"))
    m.ribbon([(-4.4, 0, 0), (-1.5, 0.25, 0), (1.4, -0.2, 0), (4.6, 0, 0)], [0, 1.1, 1.0, 0], (0, 0, 1), 0.4, ("red", "crimson"), 0.5, 0.5)
    m.at(Matrix())


def hexa(m, r, w, h, z, row, u=0.5):
    """Hexagon frame lying on the floor."""
    m.at(MOVE(0, 0, z) @ ROT(30, "Z"))
    m.hoop(r, w, h, row, 6, u=u)
    m.at(Matrix())


def seal(m):  # hexagon mark under a die (floor at the origin, 7 wide)
    hexa(m, 3.7, 0.55, 0.22, 0.02, "crimson", 0.62)
    hexa(m, 2.7, 0.3, 0.2, 0.02, "red", 0.4)
    for i in range(6):
        m.at(ROT(60 * i, "Z"))
        m.box((3.0, 0, 0.12), (0.9, 0.28, 0.2), "crimson", 0.6, chamfer=0)
    m.at(Matrix())


def floor(m):  # his own seal, three steps (floor at the origin, 17 wide)
    for r, z, row, u in ((8.6, 0.0, "wine", 0.28), (6.2, 0.18, "wine", 0.4), (3.9, 0.36, "wine", 0.28)):
        hexa(m, r, 1.5, 0.3, z, row, u)
    hexa(m, 8.8, 0.3, 0.42, 0.02, "crimson", 0.6)
    hexa(m, 5.0, 0.26, 0.42, 0.02, "crimson", 0.6)


def sword(m):  # blade that hangs over the condemned (point at the origin, 13 tall)
    pts = [(0, 0), (1.35, 3.6), (0.95, 5.4), (1.9, 7.2), (1.5, 13), (-1.5, 13), (-1.9, 7.2), (-0.95, 5.4), (-1.35, 3.6)]
    for s in (-1, 1):  # crimson half, black half, a ridge between
        half = [p for p in pts if p[0] * s >= 0]
        ridge = [V((0, -0.62, z)) for z in (0.0, 3.6, 5.4, 7.2, 13)]
        rim = [V((0, 0, 0))] + [V((x * s, 0, z)) for x, z in ((1.35, 3.6), (0.95, 5.4), (1.9, 7.2), (1.5, 13))]
        for f in (1, -1):
            R = [V((p.x, p.y * f, p.z)) for p in ridge]
            R[0] = V((0, 0, 0))
            for i in range(4):
                q = [rim[i], rim[i + 1], R[i + 1], R[i]] if i else [rim[0], rim[1], R[1]]
                m.lit(q, "crimson" if s * f > 0 else "dark", (s, -f, 0), 0.52)
            m.lit([rim[4], R[4], V((0, 0, 13))], "dark", (0, 0, 1), 0.4)


def horn(m, base, path, r, row="crimson", rows=None):
    pts = [V(base) + V(p) for p in path]
    m.tube(pts, [r, r * 0.9, r * 0.6, 0][:len(pts)], lambda t, k: m.g((rows or (row, row))[k % 2], 0.35 + 0.1 * (k % 3) + 0.15 * t), 5)


def stone(m):  # breakable seal stone with four horns (floor at the origin, 7 wide, 5.5 tall)
    m.at(ROT(30, "Z"))
    m.lathe([(0, 1.0, "wine"), (2.3, 1.0, "dark"), (2.5, 1.25, "wine"), (3.3, 1.2, "wine"), (3.7, 0.7, "wine"), (3.7, -0.1, "wine"), (0, -0.1, "wine")], 6, u=0.46)
    m.at(Matrix())
    hexa(m, 1.8, 0.35, 0.3, 1.0, "crimson", 0.6)
    for i in range(4):
        a = 45 + 90 * i
        d = P(a, 1)
        k = 0.72 if i in (2, 3) else 1.0
        m.ribbon([d * 2.8 + V((0, 0, 0.9)), d * 3.5 + V((0, 0, 1 + 1.6 * k)), d * 3.2 + V((0, 0, 1 + 3.2 * k)), d * 2.2 + V((0, 0, 1 + 4.6 * k))], [1.1, 1.3, 0.9, 0], d, 0.55, EDGE if i % 2 else ("dark", "crimson"), 0.45, 0.62)


def bow(m):  # bow of fire in the YZ plane, shooting to -Y (grip at the origin, 13 tall)
    n = 14
    path, w = [], []
    for i in range(n + 1):
        a = math.radians(180 - 74 + 148 * i / n)
        r = 6.9 + 0.28 * math.sin(i * 2.6)
        path.append(V((0, 6.6 + r * math.cos(a), r * math.sin(a))))
        w.append(0 if i in (0, n) else 0.7 + 0.8 * math.sin(math.pi * i / n))
    m.ribbon(path, w, (1, 0, 0), 0.75, ("fire", "orange"), 0.62, 0.62)
    for i in (3, 6, 8, 11):
        p = path[i]
        d = (p - V((0, 6.6, 0))).normalized()
        m.spike(p, d + V((0, 0, 0.5)), 0.42, 1.9, (0, 0, 0), ("fire", "sun"), 4, 0.5)


def arrow(m):  # arrow of fire, 10 long, flying to -Y (nock at the origin)
    m.tube([(0, 0, 0), (0, -7.6, 0)], [0.24, 0.24], lambda t, k: m.g("fire", 0.75), 5)
    m.spike((0, -7.2, 0), (0, -1, 0), 1.15, 3.2, (0, 0, 0), ("fire", "sun"), 4, 0.5)
    for t in (45, 135, 225, 315):
        d = V((math.cos(math.radians(t)), 0, math.sin(math.radians(t))))
        m.spike(V((0, -7.0, 0)) + d * 0.4, d * 0.7 + V((0, 1, 0)), 0.42, 1.8, (0, 0, 0), ("orange", "fire"), 4, 0.5)
        m.spike(V((0, -1.6, 0)), d * 0.6 + V((0, 1, 0)), 0.34, 2.2, (0, 0, 0), ("orange", "fire"), 4, 0.5)


def brazier(m):  # breakable fire bowl (floor at the origin, 8.4 tall)
    m.lathe([(0, 2.7, "ember"), (2.0, 2.7, "basalt"), (2.4, 3.3, "basalt"), (2.75, 3.3, "basalt"), (2.75, 2.7, "basalt"), (2.0, 1.2, "basalt"), (0, 1.0, "basalt")], 8, u=0.5)
    for i in range(8):
        m.at(ROT(45 * i + 22.5, "Z"))
        m.box((2.05, 0, 2.0), (0.7, 0.75, 0.75), "fire", 0.6, chamfer=0.1)
        if i % 2:
            m.spike((1.7, 0, 1.7), (0.45, 0, -1), 0.45, 1.95, (0, 0, 0), ("basalt", "iron"), 4, 0.4)
    m.at(Matrix())
    for x, y, h, w, s, row in ((0, 0.1, 5.6, 2.6, 0.2, FIRE), (-1.0, -0.4, 3.9, 1.7, -0.25, ("orange", "fire")), (1.0, -0.5, 3.6, 1.6, 0.25, ("orange", "fire")), (0.1, -0.9, 2.6, 1.3, -0.2, ("sun", "sun"))):
        m.flame((x, y, 2.6), h, w, s, row, lo=0.5, hi=0.8)


def skull(m, k=1.0, spread=1.0):
    """Horned skull looking to -Y (chin at the origin, 4 tall without horns)."""
    B = m.m.copy()
    m.at(B @ Matrix.Scale(k, 4))
    m.plate([(-0.5, 0), (0.5, 0), (0.95, 1.5), (1.7, 2.3), (1.6, 3.5), (0.8, 4.0), (-0.8, 4.0), (-1.6, 3.5), (-1.7, 2.3), (-0.95, 1.5)], 1.9, "bone", 0.24, None, 0.46)
    for s in (-1, 1):
        m.plate([(s * a, b) for a, b in ((0.25, 2.3), (1.3, 2.75), (1.15, 1.95), (0.4, 1.85))], 0.4, "void", 0.1, None, 0.15, 0.1, -0.92)
        m.plate([(s * a, b) for a, b in ((0.08, 1.45), (0.34, 1.0), (0.1, 0.95))], 0.36, "void", 0.1, None, 0.15, 0.1, -0.86)
        pts = [V((s * 1.3, 0, 3.0)), V((s * 2.8 * spread, 0, 2.9)), V((s * 3.9 * spread, 0, 4.1)), V((s * 3.7 * spread, 0, 5.7)), V((s * 3.0 * spread, 0, 6.6))]
        m.tube(pts, [0.72, 0.68, 0.52, 0.3, 0], lambda t, j: m.g("bone", 0.32 + 0.1 * (j % 4) + 0.1 * t), 6)
    m.at(B)


def shrine(m):  # the shrine of his domain (floor at the origin, 15 wide, 14 tall)
    W, D = "wine", "bark"
    m.box((0, 0.6, 0.35), (12, 7, 0.9), "basalt", 0.44, chamfer=0.12)
    m.box((0, -3.2, 0.1), (4.6, 1.5, 0.6), "basalt", 0.5, chamfer=0.12)
    for x in (-4.8, -2.4, 2.4, 4.8):
        for y in (-2.0, 3.0):
            m.box((x, y, 4.0), (0.8, 0.8, 7.0), D, 0.4, chamfer=0.12)
    m.box((0, 3.2, 3.9), (10, 0.4, 6.6), "dark", 0.3, chamfer=0)
    m.box((0, -2.0, 6.3), (11.2, 0.7, 0.7), D, 0.46, chamfer=0.12)
    m.box((0, -2.0, 7.3), (12.6, 0.8, 0.8), D, 0.5, chamfer=0.12)
    xs = [-8.6, -6.4, -3.2, 0, 3.2, 6.4, 8.6]
    lift = [2.5, 0.8, 0.15, 0, 0.15, 0.8, 2.5]
    ridge = [1.6, 0.7, 0.1, 0, 0.1, 0.7, 1.6]
    for s, y0 in ((-1, -4.4), (1, 5.4)):  # curved roof: two slopes with a thick rim
        for i in range(6):
            a, b = V((xs[i], y0, 7.6 + lift[i])), V((xs[i + 1], y0, 7.6 + lift[i + 1]))
            c, d = V((xs[i + 1] * 0.8, 0.5, 10.6 + ridge[i + 1])), V((xs[i] * 0.8, 0.5, 10.6 + ridge[i]))
            t = V((0, 0, 0.7))
            m.lit([a + t, b + t, c, d], W, (0, s, 1.2), 0.2 + 0.05 * (i % 2))
            m.lit([a, b, b + t, a + t], "wine", (0, s, 0), 0.45)
            m.lit([a, b, c - t, d - t], "dark", (0, -s * 0.4, -1), 0.35)
    for i in (0, 6):  # gable ends
        s = -1 if i == 0 else 1
        t = V((0, 0, 0.7))
        a, b, c = V((xs[i], -4.4, 7.6 + lift[i])), V((xs[i], 5.4, 7.6 + lift[i])), V((xs[i] * 0.8, 0.5, 10.6 + ridge[i]))
        m.lit([a, a + t, c, c - t], W, (s, 0, 0.2), 0.25)
        m.lit([b, b + t, c, c - t], W, (s, 0, 0.2), 0.25)
    m.tube([V((x * 0.8, 0.5, 10.8 + r)) for x, r in zip(xs, ridge)], [0.55] * 7, lambda t, k: m.g(D, 0.35 + 0.1 * k), 5)
    m.at(MOVE(0, -4.0, 9.0))
    skull(m, 1.05)
    m.at(Matrix())
    m.plate([(-1.7, 7.0), (1.7, 7.0), (1.7, 3.6), (0, 2.2), (-1.7, 3.6)], 0.4, "crimson", 0.12, None, 0.36, 0.3, -2.7)
    m.at(MOVE(0, -3.0, 5.2) @ ROT(90, "X") @ ROT(30, "Z"))
    m.hoop(1.15, 0.3, 0.2, "red", 6, u=0.7)
    m.at(Matrix())
    for s in (-1, 1):
        m.box((4.3 * s, -3.2, 6.7), (0.3, 1.9, 0.3), D, 0.45, chamfer=0)
        m.at(MOVE(4.3 * s, -3.9, 5.1))
        m.lathe([(0, 1.35, "dark"), (0.75, 1.1, "dark"), (0.8, 0.85, "red"), (0.95, 0, "red"), (0.8, -0.85, "dark"), (0.7, -1.1, "dark"), (0, -1.25, "dark")], 6, u=0.55)
    m.at(Matrix())


def throne(m):  # seat of horned skulls (floor at the origin, 19 wide, 17 tall; the seat top is 4.4 high)
    for x, y, w, h in ((0, 1.0, 5.6, 4.2), (0, -2.2, 4.2, 1.5), (-5.4, -0.6, 3.4, 2.4), (5.4, -0.6, 3.4, 2.4), (-8.0, 0.4, 2.4, 3.2), (8.0, 0.4, 2.4, 3.2)):
        m.box((x, y, h / 2 - 0.2), (w, 3.4, h + 0.4), "basalt", 0.46, chamfer=0.1)
    for s in (-1, 1):  # ribs that make the back
        m.tube([(2.9 * s, 2.6, 0), (3.7 * s, 2.9, 4.4), (3.4 * s, 3.1, 8.6), (1.9 * s, 3.1, 11.6)], [1.15, 1.05, 0.95, 0.8], lambda t, k: m.g("bone", 0.3 + 0.1 * (k % 4)), 6)
        m.tube([(3.7 * s, 2.7, 6.0), (5.2 * s, 2.5, 6.8), (5.6 * s, 2.4, 8.4), (5.0 * s, 2.4, 9.8)], [0.62, 0.55, 0.36, 0], lambda t, k: m.g("bone", 0.36 + 0.1 * (k % 4)), 5)
        m.at(MOVE(5.7 * s, -1.6, 2.0) @ ROT(-10 * s, "Y"))
        skull(m, 1.0, 0.72)
        m.at(Matrix())
    m.box((0, 3.3, 7.4), (5.6, 0.8, 8.0), "dark", 0.36, chamfer=0.1)
    m.at(MOVE(0, 2.0, 10.0))
    skull(m, 1.55)
    m.at(Matrix())


def ring(m):  # wheel of fire, standing (centre at the origin, 16 across)
    n = 26
    path = [V((r * math.cos(a), 0, r * math.sin(a))) for a, r in ((math.tau * i / n, 6.8 + (0.35 if i % 2 else -0.25)) for i in range(n))]
    path.append(path[0])
    m.ribbon(path, [1.5 + 0.4 * (i % 3 == 0) for i in range(n)] + [1.9], (0, -1, 0), 0.6, ("fire", "orange"), 0.62, 0.62)
    for i in range(13):
        a = 360 * i / 13
        d = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        t = V((-d.z, 0, d.x))
        m.spike(d * 7.0, d * 0.7 + t, 0.6, 2.7, (0, 0, 0), ("fire", "sun") if i % 2 else ("orange", "fire"), 4, 0.5)


def arms(m):  # four arms of shadow (origin between his shoulder blades, 22 wide)
    for s in (-1, 1):
        for path in ([(0.6, 0.4, 0.2), (3.6, 0.8, 1.4), (5.6, 0.4, 3.8), (8.4, 0, 5.6)], [(0.6, 0.4, -1.6), (3.8, 0.8, -2.0), (6.2, 0.4, -3.2), (9.2, 0, -3.6)]):
            pts = [V((s * p[0], p[1], p[2])) for p in path]
            m.tube(pts, [0.95, 1.05, 0.85, 0.95], lambda t, k: m.g(("dark", "wine")[k % 2], 0.35 + 0.08 * (k % 3) + 0.1 * t), 6)
            a, out = pts[-1], (pts[-1] - pts[-2]).normalized()
            m.box(a + out * 0.7, (1.9, 1.3, 1.9), "dark", 0.5, chamfer=0.25)
            side = V((-out.z, 0, out.x))
            for i in range(5):
                q = a + out * 1.2 + side * (i - 2) * 0.62
                d = (out + side * (i - 2) * 0.32).normalized()
                m.tube([q, q + d * 1.3, q + d * 1.9 + V((0, -1.0, 0))], [0.36, 0.33, 0.04], lambda t, k: m.g(("dark", "crimson")[k % 2], 0.4 + 0.2 * t), 4)
    m.at(Matrix())


def blast(m):  # fire standing round a die after the arrow (floor at the origin; low at the viewer's side)
    for i in range(9):
        a = -90 + 40 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.flame(d * 3.1 + V((0, 0, -0.2)), (5.6 if i % 2 == 0 else 3.9) * (1 - 0.6 * front), 2.0, 0.22 * (1 if i % 2 else -1), FIRE if i % 2 else ("orange", "fire"), d, lo=0.45, hi=0.8)


def flame(m):
    m.flame((0, 0, 0), 4.0, 1.7, 0.28, FIRE, lo=0.5, hi=0.85)


def spark(m):
    m.gem((0, 0, 0), 0.42, 1.0, "fire", 4, u=0.6)


def diamond(m):
    m.gem((0, 0, 0), 0.62, 0.95, "dark", 4, 0.4, 0.5)


def shard(m):  # torn piece of him
    m.plate([(-0.9, -0.9), (0.5, -1.1), (1.1, 0.3), (0.2, 1.3), (-0.6, 0.6)], 0.4, "crimson", 0.3, None, 0.45)


def scrap(m):
    m.plate([(-0.8, -1.0), (0.8, -0.6), (0.6, 0.9), (-0.7, 1.0)], 0.4, "wine", 0.3, None, 0.45)


def bone(m):  # loose horn
    m.tube([(-1.2, 0, -0.7), (-0.2, 0, -0.5), (0.7, 0, 0.1), (1.1, 0, 1.2)], [0.5, 0.48, 0.32, 0], lambda t, k: m.g("bone", 0.36 + 0.1 * (k % 4)), 5)


PROPS = {"HexCrescent": crescent, "HexSickle": sickle, "HexGash": gash, "HexSeal": seal, "HexFloor": floor, "HexSword": sword, "HexStone": stone, "HexBow": bow, "HexArrow": arrow, "HexBrazier": brazier,
         "HexShrine": shrine, "HexThrone": throne, "HexRing": ring, "HexArms": arms, "HexBlast": blast, "HexFlame": flame, "HexSpark": spark, "HexDiamond": diamond, "HexShard": shard, "HexScrap": scrap, "HexBone": bone}
