"""Boss W3B2 Crimson Acrobat, in match studs (boss 12 tall, die 4): magenta ribbons, fire hoops, a trapeze, hats, a gold-railed curtain, gold stars."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
SILK = ("magenta", "cerise")
CLOTH = ("cerise", "wine")


def hexa(m, c, r, d=0.5):  # her brooch: hexagon in a hexagon, face to the viewer
    m.at(MOVE(*c))
    ring = [(r * math.sin(math.radians(60 * i)), r * math.cos(math.radians(60 * i))) for i in range(6)]
    m.plate(ring, d, "gold", 0.1 * r, None, 0.42, 0.35)
    m.plate([(x * 0.66, z * 0.66) for x, z in ring], d * 0.7, "brass", 0.03, None, 0.26, 0.2, -d * 0.4)
    m.plate([(x * 0.36, z * 0.36) for x, z in ring], d * 0.7, "gold", 0.03, None, 0.52, 0.25, -d * 0.65)
    m.at(Matrix())


def ribbon(m):  # the long ribbon wound round her (floor at the origin, 10 tall, radius 6)
    n = 30
    path, ws = [], []
    for i in range(n + 1):
        u = i / n
        path.append(P(-60 + 690 * u, 6.2 - 2.0 * math.sin(math.pi * u) * 0.6 - 1.6 * u, 0.7 + 9.6 * u))
        ws.append(1.9 * math.sin(math.pi * (0.04 + 0.92 * u)) ** 0.6 if 0 < i < n else 0)
    m.ribbon(path, ws, (0, 0, 1), 0.35, SILK, 0.3, 0.62)


def slash(m):  # ribbon cut: a wide sickle of silk in the floor plane, hollow to +Y, with torn tips
    m.arc(9.0, -172, -8, 2.9, SILK, 0.7, 15, ((1, 0, 0), (0, 1, 0)), (0, 9.0, 0), peak=0.5, lo=0.3, hi=0.66)
    m.arc(7.2, -150, -20, 1.0, ("pink", "magenta"), 0.5, 12, ((1, 0, 0), (0, 1, 0)), (0, 7.9, 0.5), peak=0.4, lo=0.45, hi=0.75)


def burst(m):  # crystals of silk standing round a cut die (floor at the origin)
    for i in range(10):
        a = -90 + 36 * i
        front = max(0.0, math.cos(math.radians(a + 90)))
        h = (4.8 if i % 2 == 0 else 3.3) * (1 - 0.55 * front)
        d = P(a, 1)
        m.spike(d * 2.75 + V((0, 0, -0.1)), d * 0.75 + V((0, 0, 1)), 0.62, h, (0, 0, 0), ("magenta", "cerise") if i % 2 == 0 else ("pink", "magenta"), 4)


def hoop(m):  # a circus hoop on a gold stand, facing the viewer (floor at the origin, 11 tall)
    n, r, c = 16, 4.6, 6.4
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        p = [V((math.sin(a), 0, math.cos(a))) for a in (a0, a1)]
        q = [(p[k] * (r + s) + V((0, y, c))) for k in (0, 1) for s, y in ((-0.38, -0.4), (0.38, -0.4), (0.38, 0.4), (-0.38, 0.4))]
        for j in range(4):
            k = (j + 1) % 4
            f = [q[j], q[k], q[4 + k], q[4 + j]]
            mid = (p[0] + p[1]) / 2
            out = (V((0, -1, 0)), mid, V((0, 1, 0)), -mid)[j]
            m.lit(f, "cerise" if j != 0 else ("magenta" if i % 2 else "cerise"), out, 0.5, 0.3)
    m.box((0, 0, 1.2), (0.7, 0.7, 1.4), "magenta", 0.4)
    m.lathe([(0, 0.9, "gold"), (0.9, 0.9, "gold"), (1.7, 0.45, "gold"), (1.7, 0.0, "brass"), (0, 0.0, "brass")], 8, u=0.42)


def trapeze(m):  # bar on two ribbons that run up out of sight (origin = middle of the bar, 12 tall)
    m.box((0, 0, 0), (5.6, 0.45, 0.45), "gold", 0.42, chamfer=0.12)
    for s in (-1, 1):
        m.box((2.8 * s, 0, 0), (0.7, 0.8, 0.8), "gold", 0.5, chamfer=0.2)
        m.ribbon([(2.3 * s, 0, 0.1), (2.35 * s, 0, 6), (2.5 * s, 0, 12)], [0.5, 0.6, 0], (0, -1, 0), 0.25, SILK, 0.4, 0.6)


def hat(m):  # her wide hat (origin = inside of the crown on the head, brim ~8 wide)
    n = 14
    brim, crown = [], []
    for i in range(n):
        a = math.tau * i / n
        r = 3.9 + 0.75 * math.cos(a - 0.3) + 0.25 * math.cos(3 * a)
        z = 0.25 + 0.95 * max(0, math.cos(a - 0.2)) ** 2 - 0.75 * max(0, math.cos(a - math.pi - 0.1)) ** 2
        brim.append(V((r * math.cos(a), r * 0.86 * math.sin(a), z)))
        crown.append(V((1.95 * math.cos(a), 1.8 * math.sin(a), 0.5)))
    top = [V((1.25 * math.cos(math.tau * i / n) + 0.15, 1.15 * math.sin(math.tau * i / n), 2.3 + 0.25 * math.cos(math.tau * i / n))) for i in range(n)]
    lift = V((0, 0, -0.32))
    for i in range(n):
        j = (i + 1) % n
        mid = (brim[i] + brim[j]) / 2
        m.lit([crown[i], brim[i], brim[j], crown[j]], "cerise", (0, 0, 1), 0.36, 0.34)
        m.lit([crown[i] + lift, brim[i] + lift, brim[j] + lift, crown[j] + lift], "wine", (0, 0, -1), 0.5, 0.3)
        m.lit([brim[i], brim[j], brim[j] + lift, brim[i] + lift], "magenta", mid, 0.5, 0.2)
        band = [crown[i] + (top[i] - crown[i]) * 0.3, crown[j] + (top[j] - crown[j]) * 0.3]
        m.lit([crown[i], crown[j], band[1], band[0]], "wine", mid, 0.55, 0.3)
        m.lit([band[0], band[1], top[j], top[i]], "cerise", mid, 0.36, 0.36)
    m.lit(top, "cerise", (0, 0, 1), 0.36, 0.34)
    m.lit([c + lift for c in crown], "wine", (0, 0, -1), 0.3, 0.2)
    m.at(ROT(-28, "Z"))
    hexa(m, (0.0, -2.0, 1.15), 0.75, 0.4)


def tophat(m):  # the magic hat, open end up (floor at the origin, 7 tall, brim 10 wide), light inside
    m.lathe([(0, 1.1, "magenta"), (2.1, 1.1, "magenta"), (2.7, 6.1, "wine"), (4.9, 6.9, "cerise"), (5.1, 6.6, "magenta"), (3.2, 5.6, "cerise"), (3.05, 3.8, "wine"), (2.95, 2.9, "cerise"), (2.7, 0.0, "cerise"), (0, 0.0, "wine")], 10, u=0.36)
    m.hoop(3.12, 1.0, 0.12, "magenta", 10, z=3.35, u=0.46, k=0.25)
    hexa(m, (0, -3.25, 3.35), 1.15, 0.5)
    for i, (x, h) in enumerate(((-1.2, 3.2), (0.2, 4.4), (1.3, 2.8))):  # light shooting out of it
        m.ribbon([(x * 0.6, 0.2 * i, 4.4), (x, 0.2 * i, 6.6), (x * 1.35, 0.2 * i, 6.9 + h)], [1.1, 0.95, 0], (0, -1, 0), 0.6, ("pink", "pink"), 0.45, 0.9)


def drape(m):  # one half of the curtain, tied back (hinge: top outer corner at the origin, hangs down 12, covers 8.5 to -X side of the viewer's right)
    n = 7
    for i in range(n):
        u = i / (n - 1)
        x = 0.5 + 7.6 * u
        waist = 0.7 + 1.9 * u
        foot = -0.9 + 4.4 * u
        y = 0.35 * (i % 2)
        row = CLOTH if i % 2 else ("cerise", "cerise")
        m.ribbon([(x, y, 0), (x * 0.9, y - 0.25, -3.4 - 0.5 * (1 - u)), (waist, y - 0.5, -7.0), (waist * 0.96, y - 0.55, -7.9)], [1.35, 1.35, 0.7, 0.55], (0, -1, 0), 0.8, row, 0.42, 0.22)
        m.ribbon([(waist * 0.96, y - 0.55, -7.7), ((waist + foot) / 2, y - 0.4, -9.6), (foot, y - 0.3, -12.2)], [0.55, 0.95, 1.25], (0, -1, 0), 0.8, row, 0.24, 0.42)
        m.box((foot, y - 0.3, -12.3), (1.15, 0.7, 0.5), "gold", 0.42)
    m.at(MOVE(1.75, -0.5, -7.6) @ ROT(12, "Y"))
    m.box((0, 0, 0), (3.3, 1.5, 0.8), "gold", 0.42, chamfer=0.2)
    m.at(Matrix())


def rail(m):  # the gold rail with its swags (origin = middle of the rail, 22 wide)
    m.box((0, 0, 0), (21.0, 0.6, 0.6), "gold", 0.42, chamfer=0.15)
    for s in (-1, 1):
        m.orb((10.8 * s, 0, 0), 0.8, "gold", 1, u=0.45, k=0.35)
    for i in range(4):  # swags
        c = -7.8 + 5.2 * i
        for k, (d, w, row) in enumerate(((2.2, 1.1, ("cerise", "wine")), (1.45, 1.0, ("cerise", "cerise")), (0.7, 0.9, ("magenta", "cerise")))):
            m.ribbon([(c - 2.7, -0.2 - 0.15 * k, -0.25), (c - 1.4, -0.3 - 0.15 * k, -0.25 - d * 0.75), (c, -0.35 - 0.15 * k, -0.25 - d), (c + 1.4, -0.3 - 0.15 * k, -0.25 - d * 0.75), (c + 2.7, -0.2 - 0.15 * k, -0.25)], [0.3, w, w * 1.1, w, 0.3], (0, -1, 0), 0.5, row, 0.36, 0.36)
    for x in (-5.2, 5.2):  # tassels
        m.lathe([(0, -0.4, "gold"), (0.22, -0.6, "gold"), (0.45, -1.4, "gold"), (0.6, -2.4, "sun"), (0, -2.4, "sun")], 6, (x, -0.75, 0), u=0.42)
    hexa(m, (0, -0.5, 0.1), 1.6, 0.6)


def stage(m):  # the round stage she stands on (floor at the origin, 18 wide)
    m.lathe([(0, 0.9, "wine"), (7.6, 0.9, "wine"), (7.8, 1.15, "gold"), (8.8, 1.05, "gold"), (8.9, 0.6, "gold"), (8.4, 0.5, "wine"), (8.4, 0.0, "wine"), (0, 0, "wine")], 12, u=0.4)
    m.at(MOVE(0, 0, 0.92) @ ROT(-90, "X"))
    m.star(5, 5.2, 2.3, 0.1, "magenta", None, 90, (0, 0), 0, 0.42)
    m.at(Matrix())


def flatstar(m):  # five-pointed gold star, face to the viewer
    m.star(5, 1.35, 0.62, 0.5, "sun", None, 90, (0, 0), 0, 0.55)


def bow(m):  # the great silk bow (origin = its knot), 17 wide
    for s in (-1, 1):
        for dy, z, L, w, rows in ((0.0, 0.0, 7.6, 4.4, ("magenta", "cerise")), (0.55, 0.35, 6.2, 3.0, ("cerise", "wine"))):
            m.ribbon([(0.5 * s, -dy, z), (L * 0.45 * s, -dy - 0.3, z + 1.1), (L * 0.85 * s, -dy, z + 1.7), (L * s, -dy + 0.3, z + 1.0)], [1.0, w * 0.75, w, w * 0.82], (0, -1, 0.15), 0.9, rows, 0.24, 0.55)
        for L, x, w in ((9.5, 5.2, 1.7), (7.0, 2.6, 1.5)):
            m.ribbon([(0.3 * s, 0.2, -0.4), (x * 0.5 * s, 0.1, -L * 0.35), (x * 0.75 * s, -0.4, -L * 0.7), (x * 1.15 * s, 0.1, -L)], [0.8, w, w, w * 0.8], (0, -1, 0), 0.4, SILK, 0.34, 0.56)
    hexa(m, (0, -0.9, 0.3), 1.6, 0.8)


def tie(m):  # silk wound round a slowed die with a small bow in front (floor at the origin)
    n = 16
    for r, z0, sl in ((2.95, 1.0, 0.5), (2.85, 2.2, -0.55)):
        m.ribbon([P(-90 + 360 * i / n, r, z0 + sl * math.sin(math.radians(360 * i / n))) for i in range(n + 1)], [0.95] * (n + 1), (0, 0, 1), 0.35, SILK, 0.5, 0.5)
    for s in (-1, 1):
        m.ribbon([(0.2 * s, -3.1, 1.9), (1.2 * s, -3.4, 2.7), (2.2 * s, -3.3, 2.3)], [0.5, 1.4, 1.1], (0, -1, 0.1), 0.6, SILK, 0.35, 0.6)
        m.ribbon([(0.1 * s, -3.1, 1.7), (0.8 * s, -3.5, 0.8), (1.5 * s, -3.7, 0.15)], [0.5, 0.8, 0], (0, -1, 0.2), 0.4, SILK, 0.4, 0.6)
    hexa(m, (0, -3.35, 1.9), 0.55, 0.4)


def spot(m):  # cone of stage light (floor at the origin, 13 tall)
    m.lathe([(0, 13, "pink"), (0.9, 13, "pink"), (3.6, 0.1, "pink"), (0, 0.1, "pink")], 12, u=0.62, k=0.08)


def rosette(m):  # the breakable brooch (centre at the origin, 7 tall)
    for s in (-1, 1):
        m.ribbon([(0.5 * s, 0.35, -0.8), (1.2 * s, 0.3, -2.6), (2.0 * s, 0.35, -4.6)], [1.3, 1.6, 1.8], (0, -1, 0), 0.4, SILK, 0.36, 0.6)
    for i in range(12):
        a = math.radians(30 * i)
        d, t = V((math.sin(a), 0, math.cos(a))), V((math.cos(a), 0, -math.sin(a)))
        m.leaf(d * 1.4, d * 3.3, t, 1.5, (0, -0.2, 0), ("magenta", "cerise") if i % 2 else ("cerise", "wine"), 0.35, 0.36, 0.6)
    hexa(m, (0, -0.3, 0), 2.0, 0.9)


def curl(m):  # loose scrap of ribbon
    m.ribbon([(-2.4, 0, 0.6), (-1.6, -0.7, -0.4), (-0.3, -0.5, -0.7), (0.7, 0.3, 0.1), (1.7, 0.4, 0.9), (2.7, -0.3, 0.7)], [0, 1.0, 1.15, 1.1, 0.9, 0], (0, 0.4, 1), 0.3, SILK, 0.35, 0.6)


def shard(m):
    m.octa((0, 0, 0), 0.42, m.g("pink", 0.55), m.g("magenta", 0.4), 1.15)


PROPS = {"AcrRibbon": ribbon, "AcrSlash": slash, "AcrBurst": burst, "AcrHoop": hoop, "AcrTrapeze": trapeze, "AcrHat": hat, "AcrTopHat": tophat, "AcrDrape": drape, "AcrRail": rail, "AcrStage": stage,
         "AcrStar": flatstar, "AcrBow": bow, "AcrTie": tie, "AcrSpot": spot, "AcrRosette": rosette, "AcrCurl": curl, "AcrShard": shard}
