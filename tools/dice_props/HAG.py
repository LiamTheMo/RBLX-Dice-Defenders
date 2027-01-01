"""Boss W3B1 Highway Hag, in match studs (boss 12 tall, die 4): burning coin wheels, pale hair knots, a stone toll lantern, the road tunnel, ember gems, red banners."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
HAIR = ("white", "lilac")
FIRE = ("fire", "ember")


def rock(m, c, r, seed, row="bark", u=0.42):
    m.chunk(c, r, row, seed, u)


def coin(m, r=2.6, d=0.9, mark=True):  # octagonal brass coin with a square spiral, centre at the origin, face to the viewer
    pts = [(x, z) for x, z in CIRC(r, 8, 22.5)]
    m.plate(pts, d, "gold", 0.1 * r, None, 0.4, 0.4)
    m.plate([(x * 0.76, z * 0.76) for x, z in pts], d * 0.66, "brass", 0.02, None, 0.4, 0.3, -d * 0.3)
    if mark:
        k, y, w = r * 0.23, -d * 0.62, r * 0.13
        path = [(-1.7, 1.6), (1.7, 1.6), (1.7, -1.6), (-1.6, -1.6), (-1.6, 0.6), (0.65, 0.6), (0.65, -0.55), (-0.5, -0.55)]
        for (x0, z0), (x1, z1) in zip(path, path[1:]):
            a, b = V((x0 * k, y, z0 * k)), V((x1 * k, y, z1 * k))
            c = (a + b) / 2
            m.box(c, (abs(x1 - x0) * k + w, d * 0.28, abs(z1 - z0) * k + w), "sun", 0.52, 0.25)


def wheel(m):  # burning coin on edge, rolling towards -Y (axle along X); flames trail towards +Y
    m.at(ROT(90, "Z"))
    coin(m, 2.5, 0.9)
    m.at(Matrix())
    for i in range(9):
        a = 30 + 34 * i
        b = V((0, 2.4 * math.cos(math.radians(a)), 2.4 * math.sin(math.radians(a))))
        out = b.normalized()
        back = V((0, 1, 0.35))
        L = 1.4 + 1.5 * max(0.0, out.y) + 0.5 * (i % 2)
        m.ribbon([b * 0.92, b + (out * 0.5 + back * 0.4) * L * 0.6, b + (out * 0.45 + back * 0.95) * L * 1.25], [1.0, 0.95, 0], (1, 0, 0), 0.7, FIRE, 0.25, 0.8)


def streak(m):  # low sheet of fire that lies along the road behind her; 8 studs, root at the origin, running to +Y
    for x, L, w, h, lo in ((0.0, 8.2, 2.3, 1.3, 0.3), (-1.7, 6.0, 1.5, 0.9, 0.2), (1.7, 5.4, 1.5, 0.9, 0.2), (-0.7, 5.2, 1.1, 2.3, 0.45), (0.9, 6.4, 1.1, 2.0, 0.45)):
        m.ribbon([(x * 0.5, 0, 0.35), (x, L * 0.3, h * 0.55), (x * 1.25 + 0.3 * math.sin(L), L * 0.65, h * 0.8), (x * 1.5, L, h * 1.25)], [w * 0.55, w, w * 0.75, 0], (0, -0.35, 1), 0.9, FIRE, lo, 0.85)


def lock(m, path, ws, normal, th=0.5, lo=0.35, hi=0.8, rows=HAIR):
    m.ribbon(path, ws, normal, th, rows, lo, hi)


def loop(m):  # hair tied round a die (floor at the origin): two bands lying round it, a knot in front, loose ends
    for z, r, w in ((0.6, 3.0, 1.2), (1.7, 2.75, 1.0)):
        n = 14
        m.ribbon([P(-90 + 360 * i / n, r * (1 + 0.05 * math.sin(i * 1.9)), z + 0.18 * math.sin(i * 1.3)) for i in range(n + 1)], [w] * (n + 1), (0, 0, 1), 1.0, HAIR, 0.5, 0.62)
    knot(m, (0, -3.0, 1.35), 0.85)
    for s in (-1, 1):
        lock(m, [(0.4 * s, -3.2, 1.2), (1.5 * s, -4.2, 1.0), (2.6 * s, -4.5, 0.4), (3.3 * s, -5.1, 0.25)], [0.6, 1.0, 0.8, 0], (0, -0.4, 1), 0.5)


def knot(m, c, k):
    c = V(c)
    m.at(MOVE(*c) @ ROT(24, "Y"))
    m.box((0, 0, 0), (1.7 * k, 1.5 * k, 1.5 * k), "white", 0.36, chamfer=0.3)
    m.at(MOVE(*c) @ ROT(-38, "Y"))
    m.box((0, -0.35 * k, 0), (0.75 * k, 1.35 * k, 2.1 * k), "white", 0.46, chamfer=0.3)
    m.at(Matrix())


def bow(m):  # the breakable knot (foot at the origin): a fat knot with ends that spring out and hang down
    knot(m, (0, 0, 3.0), 1.35)
    for i, a in enumerate((-155, -115, -65, -25, 30, 90, 150)):
        d = P(a, 1)
        L = 3.0 if i % 2 else 3.5
        lock(m, [d * 0.5 + V((0, 0, 3.1)), d * L * 0.45 + V((0, 0, 4.2)), d * L * 0.9 + V((0, 0, 2.7)), d * L * 1.08 + V((0, 0, 0.1))], [0.7, 1.5, 1.4, 0], d.cross(V((0, 0, 1))).cross(V((0, 0, 1))) * -1 + V((0, 0, 0.8)), 0.6, 0.4, 0.75)


def strand(m):  # a thrown lock of hair, 9 studs along -Y, root at the origin
    for x, w in ((-0.45, 1.0), (0.45, 1.1), (0.0, 0.9)):
        lock(m, [(x, 0, 0), (x * 2.0 + 0.4, -2.6, 0.5 + x), (x * 1.4 - 0.4, -5.6, -0.2), (x * 0.6, -9.0 + abs(x), 0.2)], [w * 0.6, w, w * 0.9, 0], (0.15, 0, 1), 0.7)


def tuft(m):  # curved clump of hair, centre at the origin
    m.arc(3.0, 28, 148, 1.7, HAIR, 0.8, 7, ((1, 0, 0), (0, 0, 1)), (0, 0, -2.3), peak=0.35, lo=0.45, hi=0.8)
    m.arc(2.5, 40, 170, 1.0, HAIR, 0.9, 6, ((1, 0, 0), (0, 0, 1)), (0.1, -0.2, -2.3), peak=0.35, lo=0.55, hi=0.85)


def lamp(m, z, k=1.0):
    """Lantern head: fire box, posts and roof standing on height z."""
    m.box((0, 0, z + 0.3 * k), (3.3 * k, 3.3 * k, 0.6 * k), "bark", 0.5, chamfer=0.12)
    m.box((0, 0, z + 1.5 * k), (1.95 * k, 1.95 * k, 1.9 * k), "sun", 0.62, 0.22, chamfer=0.06)
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            if (x or y) and not (x and y) or (x and y):
                if x and y:
                    m.box((x * 1.05 * k, y * 1.05 * k, z + 1.5 * k), (0.42 * k, 0.42 * k, 1.9 * k), "bark", 0.42)
                else:
                    m.box((x * 1.05 * k, y * 1.05 * k, z + 1.5 * k), (0.24 * k, 0.24 * k, 1.9 * k), "bark", 0.42)
    m.at(m.m @ MOVE(0, 0, z + 2.4 * k))
    m.lathe([(0, 1.5 * k, "stone"), (0.75 * k, 1.5 * k, "stone"), (3.0 * k, 0.45 * k, "stone"), (3.15 * k, 0.1 * k, "stone"), (2.7 * k, -0.05 * k, "bark"), (0, -0.05 * k, "bark")], 4, turn=math.pi / 4, u=0.42)
    m.lathe([(0, 2.6 * k, "stone"), (0.6 * k, 2.45 * k, "stone"), (0.75 * k, 2.0 * k, "stone"), (0.5 * k, 1.45 * k, "stone"), (0, 1.45 * k, "stone")], 4, turn=math.pi / 4, u=0.46)


def lantern(m):  # the toll lantern (floor at the origin, ~11 tall)
    m.box((0, 0, 0.45), (4.4, 4.4, 0.9), "stone", 0.36, chamfer=0.1)
    m.lathe([(0, 5.2, "bark"), (1.35, 5.2, "bark"), (1.1, 3.2, "bark"), (1.7, 1.2, "bark"), (2.1, 0.9, "bark"), (0, 0.9, "bark")], 4, turn=math.pi / 4, u=0.46)
    for x, y, z, r in ((-1.8, -1.9, 0.95, 0.55), (1.3, -1.25, 1.7, 0.4), (2.0, -1.6, 0.6, 0.45)):
        m.chunk((x, y, z), r, "moss", int(z * 10), 0.42)
    lamp(m, 5.0)
    m.at(Matrix())


def lamphead(m):  # the lantern's head alone, centre at the origin (it falls at her death)
    m.at(MOVE(0, 0, -1.8))
    lamp(m, 0.0, 0.95)
    m.at(Matrix())


def fire(m):  # toll fire round a marked die (floor at the origin): tall flames behind and beside, low ones in front
    for i in range(11):
        a = -90 + 360 * i / 11
        front = max(0.0, math.cos(math.radians(a + 90)))
        h = (6.4 if i % 2 == 0 else 4.6) * (1 - 0.68 * front)
        d, t = P(a, 1), P(a + 90, 1)
        s = 1 if i % 2 else -1
        b = d * 2.9
        m.ribbon([b + V((0, 0, -0.2)), b + d * 0.7 + V((0, 0, h * 0.35)), b + d * 0.3 + t * 0.35 * s + V((0, 0, h * 0.7)), b - d * 0.3 - t * 0.2 * s + V((0, 0, h))], [1.7, 2.2, 1.2, 0], d, 1.0, FIRE if i % 2 else ("fire", "fire"), 0.15, 0.85)
    m.hoop(3.1, 1.1, 0.15, "fire", 14, z=0.04, wob=lambda i: 1 + 0.12 * (i % 2), u=0.36, k=0.1)


def gem(m):  # ember diamond
    m.octa((0, 0, 0), 0.62, m.g("sun", 0.62), m.g("sun", 0.3), 1.2)


def banner(m, x=0.0):  # red road banner on a pole stuck in the ground (floor at the origin, ~10 tall)
    m.box((x, 0.35, 4.6), (0.4, 0.4, 9.4), "wood", 0.42)
    m.box((x, 0, 8.3), (4.6, 0.6, 0.6), "gold", 0.42, chamfer=0.2)
    m.box((x, 0.35, 9.7), (0.95, 0.95, 0.95), "gold", 0.46, chamfer=0.25)
    m.plate([(x - 1.75, 8.1), (x + 1.75, 8.1), (x + 1.85, 3.9), (x + 0.9, 4.5), (x, 3.7), (x - 0.9, 4.5), (x - 1.85, 3.9)], 0.35, "rust", 0.08, None, 0.36, 0.3, -0.1)
    for s, row, y in ((1.0, "gold", -0.34), (0.68, "rust", -0.4), (0.34, "gold", -0.46)):
        m.plate([(x - s, 6.2 - s), (x + s, 6.2 - s), (x + s, 6.2 + s), (x - s, 6.2 + s)], 0.14, row, 0.03, None, 0.45, 0.25, y)


def tunnel(m):  # the mouth of the road tunnel, facing the viewer (floor at the origin, 15 wide)
    n = 11
    for i in range(n):
        a = 180 * (i + 0.5) / n
        big = 1.12 if i == n // 2 else 1.0
        m.at(ROT(90 - a, "Y") @ MOVE(0, 0, 6.3))
        m.box((0, 0.1 * (i % 2), 0.95 * big), (2.05, 2.5 + 0.3 * (i % 2), 2.1 * big), "stone" if i % 3 else "bark", 0.36 + 0.05 * (i % 2), chamfer=0.14)
    m.at(Matrix())
    for s in (-1, 1):
        m.box((7.2 * s, 0, -0.1), (2.3, 2.8, 1.6), "stone", 0.38, chamfer=0.12)
        rock(m, (8.9 * s, -0.6, 0.3), 1.1, 3 + s)
        m.box((7.3 * s, -1.6, 4.4), (2.0, 0.4, 0.45), "gold", 0.42, chamfer=0.15)
        m.plate([(7.3 * s - 0.8, 4.3), (7.3 * s + 0.8, 4.3), (7.3 * s + 0.8, 1.3), (7.3 * s, 1.9), (7.3 * s - 0.8, 1.3)], 0.25, "rust", 0.06, None, 0.38, 0.3, -1.6)
    m.plate([(6.2 * math.cos(math.radians(a)), 6.2 * math.sin(math.radians(a))) for a in range(0, 181, 18)], 0.6, "dark", 0.05, None, 0.22, 0.1, 0.9)
    for r, w, a0, a1, row in ((5.2, 0.7, 10, 150, "ember"), (3.9, 0.8, 60, 200, "fire"), (2.6, 0.8, -40, 120, "fire")):  # swirl inside
        m.arc(r, a0, min(a1, 178), w, (row, row), 0.5, 9, ((1, 0, 0), (0, 0, 1)), (0, 0.35, 0.1), lo=0.3, hi=0.6)


def swirl(m):  # flat band of the howl, a broken spiral on the floor (radius 8)
    for r, a0, w in ((8.0, 0, 1.5), (8.0, 180, 1.5), (5.8, 95, 1.1), (5.8, 275, 1.1)):
        m.arc(r, a0, a0 + 128, w, ("fire", "ember"), 0.5, 10, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.25), grow=-1.8, peak=0.35, lo=0.25, hi=0.75)


def flare(m):  # star of light where a hand lands, flat on the floor
    m.at(ROT(-90, "X"))
    m.star(11, 5.4, 2.0, 0.5, "fire", None, 90, (0, 0), 0, 0.62)
    m.star(9, 3.2, 1.3, 1.0, "sun", None, 70, (0, 0), 0, 0.66)
    m.at(Matrix())


def road(m):  # torn road for the entrance: slabs in a wide ring
    for i in range(18):
        ring = i >= 7
        a = (360 / 11 * (i - 7) + 12 if ring else 360 / 7 * i) + 7 * math.sin(i * 2.3)
        r, k, tilt = (7.6, 1.7, 17) if ring else (4.4, 1.25, 25)
        k *= 0.8 + 0.4 * abs(math.sin(i * 1.3 + 0.4))
        m.at(ROT(a, "Z") @ MOVE(r + 0.7 * math.sin(i * 1.9), 0, 0.25) @ ROT(tilt + 8 * math.sin(i * 1.7), "Y"))
        m.slab([(-0.8 * k, -1.1 * k, 0), (0.7 * k, -0.85 * k, 0), (1.0 * k, 0.35 * k, 0), (0.2 * k, 1.15 * k, 0), (-0.85 * k, 0.7 * k, 0)], 0.75 * k, "stone" if i % 3 else "bark", None, 0.36, 0.42)
    m.at(Matrix())
    m.cracks(2.0, 9.6, 9, "fire", 0.6, 0.08, 5)


def mane(m):  # her hair standing up like a fan behind her (hinge at the origin, facing the viewer)
    for i in range(11):
        a = math.radians(-100 + 20 * i)
        d, s = V((math.sin(a), 0, math.cos(a))), V((math.cos(a), 0, -math.sin(a)))
        L = (10.6 if i % 2 == 0 else 8.6) * (1 - 0.1 * abs(math.sin(a)))
        y = V((0, 0.6 * (i % 2), 0))
        m.leaf(d * 2.0 + y, d * L + y, s, 3.1 if i % 2 == 0 else 2.6, (0, -0.6, 0), HAIR if i % 2 == 0 else ("lilac", "mauve"), 0.26, 0.42, 0.85)
    for s in (-1, 1):
        for a, L in ((112, 9.0), (128, 7.0)):
            r = math.radians(a * s)
            d = V((math.sin(r), 0, math.cos(r)))
            m.ribbon([d * 3.4, d * L * 0.6 + V((0, 0, 0.5)), d * L * 0.85 + V((0, 0, 1.4)), d * L * 1.1 + V((0, 0, 2.8))], [1.0, 2.0, 1.4, 0], (0, -1, 0), 0.8, FIRE, 0.25, 0.85)


def boulder(m):
    rock(m, (0, 0, 0), 1.1, 4, "stone", 0.38)


PROPS = {"HagWheel": wheel, "HagStreak": streak, "HagCoin": coin, "HagLoop": loop, "HagBow": bow, "HagStrand": strand, "HagTuft": tuft, "HagLantern": lantern, "HagLamp": lamphead, "HagFire": fire,
         "HagGem": gem, "HagBanner": banner, "HagTunnel": tunnel, "HagSwirl": swirl, "HagFlare": flare, "HagRoad": road, "HagMane": mane, "HagRock": boulder}
