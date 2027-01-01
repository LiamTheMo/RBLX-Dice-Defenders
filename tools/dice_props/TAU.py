"""Boss RB7 Bull of Heaven, in match studs (boss 12 tall, die 4): the hoof of stars, falling stars, his constellation, the golden stake and its chains.
Mockup: _overhaul_v3/uruk/RB7_HeavenBull.png."""
from .S10 import rock as stone
from .kit import MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def hoof(m):  # giant golden hoof with a blue cuff (sole at the origin, 7 wide, 12 tall)
    m.tube([(0, 0.5, 12.0), (0, 0.3, 9.0), (0, 0.1, 6.6)], [1.7, 1.9, 2.1], lambda t, k: m.g("indigo", 0.28 + 0.12 * (k % 3) + 0.1 * t), 8)
    m.lathe([(0, 7.0, "indigo"), (2.7, 6.9, "indigo"), (3.0, 6.2, "indigo"), (2.7, 5.2, "indigo"), (0, 5.0, "indigo")], 9, u=0.34)
    for s in (-1, 1):  # cloven
        q = [(0.18, -3.4), (1.8, -3.0), (3.2, -1.1), (3.2, 1.3), (2.0, 2.7), (0.18, 2.8)]
        low = [V((x * s, y, 0)) for x, y in q]
        top = [V((x * s * 0.74 + 0.03 * s, y * 0.7, 5.3)) for x, y in q]
        c = sum(low, V()) / 6
        for i in range(6):
            j = (i + 1) % 6
            m.lit([low[i], low[j], top[j], top[i]], "gold", (low[i] + low[j]) / 2 - c + V((0, 0, 0.8)), 0.5)
        m.lit(low, "gold", (0, 0, -1), 0.4)
        m.lit(top, "gold", (0, 0, 1), 0.5)


def slabs(m, n, r, s, seed=0.0, row="gloom"):  # floor broken up in a ring, its plates lean outwards
    for i in range(n):
        a = 360 * i / n + 9 * math.sin(i * 2.3 + seed)
        k = s * (1 + 0.35 * math.sin(i * 1.9 + seed))
        m.at(MOVE(*P(a, r + 0.12 * r * math.sin(i * 2.7), 0.25 * k)) @ ROT(a, "Z") @ ROT(-26 - 10 * math.sin(i), "Y") @ ROT(14 * math.sin(i * 3), "X"))
        m.box((0, 0, 0), (1.5 * k, 2.0 * k, 0.75 * k), row, 0.46, chamfer=0.22)
    m.at(Matrix())


def printed(m):  # hoof print of light, the floor broken round it (floor at the origin, 11 wide)
    slabs(m, 9, 4.3, 1.25)
    m.cracks(3.2, 5.6, 9, "cyan", 0.5, 0.12, 1)
    for s in (-1, 1):
        q = [(0.35, -3.2), (1.9, -2.8), (3.2, -1.0), (3.1, 1.4), (1.9, 2.6), (0.35, 2.4)]
        m.slab([V((x * s, y, 0.3)) for x, y in q], 0.5, "cyan", "aqua", 0.8, 0.2)


def star(m):  # star of heaven, eight points cut like a jewel (centre at the origin, 5 wide)
    m.star(4, 2.6, 0.95, 1.9, "cyan", "white", u=0.62)
    m.star(4, 1.9, 0.8, 1.5, "cyan", "white", turn=45, u=0.55)


def spark(m, c, r):  # the same star small and in the round: it reads from every side
    base = m.m.copy()
    for ax, deg in (("Z", 0), ("X", 90), ("Y", 90)):
        m.at(base @ MOVE(*c) @ ROT(deg, ax))
        m.gem((0, 0, 0), 0.26 * r, r, "cyan", 4, 0.78, 0.8)
    m.at(base)


def gate(m):  # the door of heaven he falls out of (front to -Y, floor at the origin, 21 wide): a disc of night with a star cut into it
    n, z0 = 20, 9.6
    m.at(MOVE(0, 0.9, 0))
    m.slab([(10.4 * math.cos(math.tau * i / n), 0, z0 + 10.4 * math.sin(math.tau * i / n)) for i in range(n)], 1.0, "indigo", "indigo", 0.16, 0.12)
    m.at(Matrix())
    pts = [(math.cos(math.radians(90 + 36 * i)) * (9.3 if i % 2 == 0 else 3.9), z0 - 0.4 + math.sin(math.radians(90 + 36 * i)) * (9.3 if i % 2 == 0 else 3.9)) for i in range(10)]
    m.slab([(x, 0.2, z) for x, z in pts], 0.5, "cyan", None, 0.42, 0.1)
    m.slab([(x * 0.62, -0.1, (z - z0) * 0.62 + z0) for x, z in pts], 0.3, "cyan", None, 0.68, 0.1)
    for i in range(10):
        a, b = pts[i], pts[(i + 1) % 10]
        m.tube([(a[0], -0.1, a[1]), (b[0], -0.1, b[1])], [0.5, 0.5], lambda t, k: m.g("cyan", 0.8 + 0.08 * (k % 2)), 5)
    for chain in (((4.2, 15.6), (6.4, 14.4), (8.0, 11.2)), ((8.6, 7.4), (6.6, 6.0), (7.2, 3.6)), ((-4.4, 16.0), (-6.6, 13.6), (-8.4, 12.2)), ((-8.6, 7.0), (-6.4, 5.2))):
        for a, b in zip(chain, chain[1:]):
            m.tube([(a[0], 0.3, a[1]), (b[0], 0.3, b[1])], [0.09, 0.09], lambda t, k: m.g("aqua", 0.75), 4)
        for i, p in enumerate(chain):
            m.star(4, 0.75 if i == 1 else 0.5, 0.2, 0.5, "white", c=p, y=0.3, u=0.7)
    for i, (x, y, k, lean) in enumerate(((-9.4, -1.6, 1.3, -34), (-7.2, -2.8, 0.9, -58), (9.2, -1.4, 1.4, 32), (7.0, -3.0, 1.0, 62), (-10.8, -0.4, 0.8, -16), (10.9, -0.2, 0.9, 20))):
        m.at(MOVE(x, y, 1.0 * k) @ ROT(lean, "Y"))
        m.gem((0, 0, 0), 0.95 * k, 2.3 * k, "lapis", 5, i, 0.66)
    m.at(Matrix())


def sweeps(m, r, z, n, w, gap=26):  # thin strokes of light on a circle
    for i in range(n):
        a = 360 / n * i
        m.arc(r, a + gap / 2, a + 360 / n - gap / 2, w, ("cyan", "white"), 0.16, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, z), lo=0.7, hi=0.7, ends=(0.05, 0.05))


def ring(m):  # three stars on a line of light (floor at the origin, 18 wide)
    sweeps(m, 8.6, 0.25, 3, 0.5, 18)
    m.arc(9.3, 200, 262, 0.24, ("cyan", "cyan"), 0.12, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.2), lo=0.6, hi=0.6)
    m.arc(9.3, 20, 74, 0.24, ("cyan", "cyan"), 0.12, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.2), lo=0.6, hi=0.6)
    for i in range(3):
        spark(m, P(120 * i, 8.6, 1.5), 1.5)


def orbit(m):  # stars on a path that winds up round him (floor at the origin, 21 wide, 14 tall)
    at = lambda t: P(250 + 640 * t, 10.2 - 1.6 * t, 1.4 + 12.0 * t)
    n = 34
    m.ribbon([at(i / (n - 1)) for i in range(n)], [0.75 * math.sin(math.pi * i / (n - 1)) ** 0.5 for i in range(n)], (0, 0, 1), 0.16, ("cyan", "white"), 0.75, 0.6)
    for t in (0.07, 0.27, 0.47, 0.66, 0.88):
        spark(m, at(t), 1.7)


def crown(m):  # light that jumps from horn to horn (middle of its foot at the origin, front to -Y, 9 wide)
    pts = [(-4.3, 0.0), (-4.7, 1.7), (-3.2, 1.3), (-2.7, 3.0), (-1.4, 2.0), (0, 3.7), (1.4, 2.0), (2.7, 3.0), (3.2, 1.3), (4.7, 1.7), (4.3, 0.0)]
    for a, b in zip(pts, pts[1:]):
        m.tube([(a[0], 0, a[1]), (b[0], 0, b[1])], [0.3, 0.3], lambda t, k: m.g("cyan", 0.78 + 0.1 * (k % 2)), 5)


def quake(m):  # the floor under his hoof: light in the cracks, dark plates stand up (floor at the origin, 21 wide)
    m.cracks(0.8, 9.6, 11, "cyan", 1.0, 0.12, 2, 4)
    slabs(m, 8, 7.4, 2.5, 1.0)
    slabs(m, 7, 9.6, 1.2, 4.0)


def stake(m):  # breakable: golden spear with a horned fork, the star of heaven on it (floor at the origin, 7 wide, 15 tall)
    for a, r, s in ((20, 1.7, 1.25), (100, 1.8, 1.35), (185, 1.8, 1.2), (260, 1.8, 1.3), (320, 1.7, 1.1)):
        m.chunk(P(a, r, 0.4), s, "gloom", a, 0.46)
    m.lathe([(0, 10.2, "gold"), (0.5, 10.2, "gold"), (0.62, 0, "gold"), (0, 0, "gold")], 7, u=0.52)
    for z, r in ((3.0, 0.95), (8.6, 1.0), (9.9, 1.25)):
        m.lathe([(0, z + 0.4, "gold"), (r, z + 0.25, "gold"), (r, z - 0.25, "gold"), (0, z - 0.4, "gold")], 8, u=0.6)
    for s in (-1, 1):
        m.tube([(0.2 * s, 0, 9.8), (1.7 * s, 0, 10.3), (2.6 * s, 0, 11.6), (2.3 * s, 0, 13.2)], [0.7, 0.66, 0.42, 0], lambda t, k: m.g("gold", 0.45 + 0.12 * (k % 3) + 0.2 * t), 6)
    m.spike((0, 0, 10.0), (0, 0, 1), 0.6, 2.0, (0, 0, 0), ("gold", "gold"), 5, 0.5)
    m.star(4, 2.0, 0.7, 1.3, "cyan", "white", c=(0, 14.0), u=0.62)
    m.star(4, 1.4, 0.6, 1.0, "cyan", "white", c=(0, 14.0), turn=45, u=0.55)


def chain(m):  # one chain from the spear to a die (from the origin 24 up)
    m.chain([(0, 0, 0), (0, 0, 24)], "gold", 2.3, 0.3, 0.6)


def shackle(m):  # chain collar round a die (floor at the origin, 7 wide)
    m.chain([P(30 * i, 3.4, 1.1 + 0.25 * math.sin(math.radians(90 * i))) for i in range(13)], "sun", 1.35, 0.2, 0.75)
    for i in range(4):
        a = 90 * i + 45
        m.lathe([(0, 1.6, "gold"), (0.4, 1.5, "gold"), (0.55, 0.9, "gold"), (0.3, 0, "gold"), (0, 0, "gold")], 6, P(a, 3.5), u=0.55)


def shard(row):
    def draw(m):
        m.gem((0, 0, 0), 0.62, 1.25, row, 4, 0.4, 0.55)
    return draw


def rock(m):  # chunk of floor
    stone(m, 0, 0, 0, (1.2, 0.9, 0.7), 2, 20, 30, "gloom")


def crystal(m):  # what the bull is made of: a splinter of night sky (centre at the origin, 4 tall)
    m.gem((0, 0, 0), 1.1, 2.2, "indigo", 5, 0.4, 0.5)
    for z, x in ((0.8, 0.25), (-0.5, -0.3)):
        m.star(4, 0.4, 0.12, 0.3, "white", c=(x, z), y=-0.95, u=0.7)


def burst(m):  # splinters of starlight round a struck die (floor at the origin; low at the viewer's side)
    for i in range(12):
        a = -90 + 30 * i
        front = max(0.0, -math.sin(math.radians(a)))
        d = P(a, 1)
        m.spike(d * 2.9 + V((0, 0, -0.3)), d * (0.6 if i % 2 else 1.1) + V((0, 0, 1)), 0.7, (5.0 if i % 2 else 3.4) * (1 - 0.6 * front), (0, 0, 0), ("cyan", "aqua") if i % 2 else ("sun", "gold"), 4, 0.42)


PROPS = {"TauHoof": hoof, "TauPrint": printed, "TauStar": star, "TauGate": gate, "TauRing": ring, "TauOrbit": orbit, "TauCrown": crown, "TauQuake": quake, "TauStake": stake, "TauChain": chain, "TauShackle": shackle,
         "TauShard": shard("cyan"), "TauGold": shard("sun"), "TauCrystal": crystal, "TauRock": rock, "TauBurst": burst}
