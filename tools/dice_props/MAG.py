"""Boss W1B2 Mage Orc, in match studs (boss 12 tall, die 4): hex weights and seals, tusk gate, war horn, meteor, totem, barrier plates, crystals."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

FRONT = ROT(90, "X")  # floor plane -> front plane, +Z -> towards the viewer
P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def hexa(m, r, h, row="hexrock", z=0.0, ring=None, bevel=0.16, u=0.45):
    """Hexagon block from z to z + h with cut edges, plus an inlaid hexagon ring on top."""
    b = r * bevel
    m.lathe([(0, z + h, row), (r - b, z + h, row), (r, z + h - b, row), (r, z + b, row), (r - b, z, row), (0, z, row)], 6, u=u, k=0.45)
    if ring:
        m.hoop(r * 0.56, r * 0.17, r * 0.09, ring, 6, z=z + h, u=0.75, k=0.2)


def weight(m):  # hexagon weight with an arrow of light pressing on the die (tip at the origin)
    hexa(m, 2.3, 1.35, z=2.5, ring="violet")
    m.lathe([(0, 2.5, "violet"), (0.75, 2.5, "violet"), (0.62, 1.55, "violet"), (1.25, 1.45, "violet"), (0, 0, "violet")], 6, u=0.68, k=0.3)
    for a in (30, 150, 270):
        m.gem(P(a, 2.75, 3.1), 0.22, 0.4, "purple", 4)


def seal(m):  # standing gravity rune: tall hexagon block, glowing ring in front, lit tip below (tip at the origin)
    poly = [(0, 4.9), (1.55, 3.95), (1.7, 2.1), (0, 0.9), (-1.7, 2.1), (-1.55, 3.95)]
    m.plate(poly, 1.5, "hexrock", 0.24, None, 0.42)
    m.at(MOVE(0, -0.72, 2.95) @ FRONT)
    m.hoop(1.02, 0.34, 0.2, "violet", 6, u=0.75, k=0.2)
    m.at(MOVE(0, 0.72, 2.95) @ ROT(-90, "X"))
    m.hoop(1.02, 0.34, 0.2, "violet", 6, u=0.75, k=0.2)
    m.at(Matrix())
    m.lathe([(0, 1.05, "violet"), (1.15, 1.25, "violet"), (0, -0.05, "violet")], 6, u=0.7, k=0.28)
    for a, r, z, s in ((20, 2.3, 4.2, 0.32), (165, 2.4, 3.2, 0.28), (200, 2.2, 4.7, 0.22), (330, 2.35, 2.2, 0.25)):
        m.chunk(P(a, r, z), s, "purple", a, 0.55)


def tusk(m, x, h, r, lean, row="bone"):
    path = [V((x, 0, 0)), V((x + lean * 0.5, 0, h * 0.28)), V((x + lean * 0.62, 0, h * 0.55)), V((x + lean * 0.3, 0, h * 0.8)), V((x - lean * 0.35, 0, h))]
    m.tube(path, [r, r * 0.92, r * 0.72, r * 0.42, 0], lambda t, k: m.g(row, 0.3 + 0.12 * (k % 3) + 0.25 * t), n=7)


def band(m, c, r, h, row="wine", n=7):
    m.lathe([(0, h / 2, row), (r, h / 2, row), (r * 1.08, 0, row), (r, -h / 2, row), (0, -h / 2, row)], n, c, 0.2, 0.55, 0.4)


def gate(m):  # raiders' gate: two tusks, a banner with the hexagon, amber light in the doorway
    for side in (Matrix(), MIRROR):
        m.at(side)
        tusk(m, 4.3, 8.4, 1.35, 0.9)
        band(m, (4.75, 0, 2.7), 1.45, 0.75)
        m.chunk((4.4, -0.9, 0.4), 1.25, "hexrock", 1, 0.4)
        m.chunk((5.7, 0.2, 0.3), 1.0, "hexrock", 2, 0.4)
        m.chunk((3.5, 0.9, 0.3), 0.9, "hexrock", 5, 0.4)
        m.box((2.15, 0, 2.6), (0.75, 0.9, 5.2), "wine", 0.45, chamfer=0.12)
        m.slab([(1.5, -0.1, 5.5), (4.5, -0.1, 4.7), (4.5, -0.1, 5.4), (1.5, -0.1, 6.3)], 0.6, "bone", None, 0.5)
        m.slab([(2.85, -0.45, 4.9), (3.95, -0.45, 4.6), (3.95, -0.45, 2.4), (3.4, -0.45, 1.7), (2.85, -0.45, 2.4)], 0.2, "wine", "gold", 0.5)
        m.at(side @ MOVE(3.4, -0.58, 3.5) @ FRONT)
        m.hoop(0.42, 0.16, 0.1, "bone", 6, u=0.7)
    m.at(Matrix())
    m.plate([(-1.55, 7.3), (0, 8.0), (1.55, 7.3), (1.55, 4.7), (0, 3.6), (-1.55, 4.7)], 0.8, "wine", 0.14, None, 0.5)
    m.at(MOVE(0, -0.42, 6.0) @ FRONT)
    m.hoop(1.0, 0.36, 0.2, "bone", 6, u=0.65)
    hexa(m, 0.36, 0.2, "bone")
    m.at(Matrix())
    m.slab([(-1.8, 0.25, 0.05), (1.8, 0.25, 0.05), (1.8, 0.25, 5.1), (-1.8, 0.25, 5.1)], 0.12, "sun", None, 0.75, 0.05)
    m.slab([(-1.8, 0.2, 0.08), (1.8, 0.2, 0.08), (2.9, -3.4, 0.08), (-2.9, -3.4, 0.08)], 0.1, "fire", None, 0.55, 0.1)


def horn(m):  # war horn, mouth towards +X and up; the mouthpiece at the origin
    path = [(0, 0, 0), (1.2, 0, -0.5), (2.6, 0, -0.55), (4.1, 0, 0.1), (5.4, 0, 1.3), (6.3, 0, 2.7)]
    m.tube(path, [0.22, 0.5, 0.82, 1.15, 1.5, 1.95], lambda t, k: m.g("bone", 0.32 + 0.14 * (k % 3) + 0.15 * t), n=8)
    d = (V(path[-1]) - V(path[-2])).normalized()
    q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    m.at(MOVE(*(V(path[-1]) + d * 0.02)) @ q)
    m.lathe([(0, 0.02, "dark"), (1.45, 0.06, "wood"), (1.95, 0.1, "bone"), (2.12, -0.25, "bone"), (0, -0.7, "bone")], 8, u=0.6, k=0.3)
    for i, r in ((2, 0.98), (4, 1.62)):
        e = (V(path[i + 1]) - V(path[i - 1])).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        m.at(MOVE(*path[i]) @ e)
        band(m, (0, 0, 0), r, 0.62, n=8)
    m.at(Matrix())


def meteor(m):  # burning rock, molten hexagon face in front, long flames streaming up and back (centre at the origin)
    m.chunk((0, 0, 0), 3.7, "hexrock", 3, 0.32)
    m.at(MOVE(0, -2.7, -0.5) @ FRONT)
    hexa(m, 1.95, 0.7, "hexrock", ring="orange", u=0.3)
    m.at(Matrix())
    m.bolt([(-3.0, -2.1, 1.2), (-1.7, -3.0, 1.75), (0.1, -3.1, 2.1), (1.8, -2.9, 1.6), (3.0, -2.0, 0.5)], 0.6, ("sun", "fire"), lo=0.7, hi=0.9)
    m.bolt([(-2.8, -2.2, -1.6), (-1.2, -2.9, -2.7), (1.0, -2.8, -2.8), (2.7, -2.2, -1.7)], 0.6, ("sun", "fire"), lo=0.7, hi=0.9)
    for i in range(9):
        a = 40 * i
        b = P(a, 2.6, -0.6 + 0.3 * (i % 3)) + V((0, 0.5, 0))
        m.flame(b, 6.8 + 2.4 * (i % 3), 2.3 - 0.25 * (i % 2), 0.1 * (-1) ** i, ("fire", "ember") if i % 2 else ("sun", "fire"), normal=P(a, 1), up=(0.1 * math.cos(i), 0.12, 1), thick=0.4)
    m.flame((0, 0.4, 1.4), 9.2, 3.2, 0.1, ("sun", "fire"), thick=0.6)


def crater(m):  # rocks forced up round a die, molten seams between them (floor at the origin)
    m.hoop(3.75, 1.0, 0.12, "fire", 12, z=0.03, wob=lambda i: 1.0 + 0.07 * (i % 2), u=0.6, k=0.15)
    for i in range(9):
        a = 40 * i + 8 * math.sin(i * 2.3)
        m.at(ROT(a, "Z") @ MOVE(3.95 + 0.25 * math.sin(i * 1.9), 0, 0.35) @ ROT(24, "Y"))
        s = 0.95 + 0.28 * abs(math.sin(i * 1.3))
        m.slab([(-0.7 * s, -1.15 * s, 0), (0.7 * s, -0.95 * s, 0), (1.0 * s, 0.35 * s, 0), (0.25 * s, 1.2 * s, 0), (-0.8 * s, 0.8 * s, 0)], 1.0 * s, "hexrock", None, 0.36, 0.45)
    m.at(Matrix())
    for a in (20, 110, 200, 290):
        m.bolt([P(a, 2.3, 0.06), P(a + 14, 3.2, 0.1), P(a - 8, 4.2, 0.1), P(a + 6, 5.4, 0.05)], 0.4, ("sun", "fire"), lo=0.6, hi=0.9)


def totem(m):  # bone totem on rocks: hexagon shield, two horns, crystals on top
    for i in range(8):
        m.chunk(P(45 * i + 10, 1.75 + 0.2 * (i % 2), 0.35), 0.85 + 0.15 * (i % 3), "hexrock", i, 0.38)
    m.lathe([(0, 6.3, "bone"), (1.25, 6.3, "bone"), (1.35, 5.7, "bone"), (1.0, 5.4, "bone"), (1.05, 1.7, "bone"), (1.6, 1.3, "bone"), (1.7, 0.4, "bone"), (0, 0.4, "bone")], 7, u=0.5, k=0.45)
    band(m, (0, 0, 5.35), 1.28, 0.5)
    band(m, (0, 0, 1.95), 1.3, 0.6)
    m.plate([(0, 4.95), (1.1, 4.3), (1.1, 3.1), (0, 2.35), (-1.1, 3.1), (-1.1, 4.3)], 0.5, "bone", 0.18, None, 0.6, y=-1.15)
    m.at(MOVE(0, -1.42, 3.68) @ FRONT)
    m.hoop(0.66, 0.24, 0.14, "wine", 6, u=0.7)
    for side in (Matrix(), MIRROR):
        m.at(side)
        m.tube([(1.0, 0, 5.9), (2.1, 0, 6.0), (2.75, 0, 6.9), (2.55, 0, 8.0), (1.95, 0, 8.7)], [0.62, 0.62, 0.5, 0.3, 0], lambda t, k: m.g("bone", 0.35 + 0.13 * (k % 3) + 0.2 * t), n=6)
    m.at(Matrix())
    for x, y, h, r, lx in ((0, 0, 3.0, 0.72, 0), (-0.75, 0.1, 1.8, 0.5, -0.4), (0.78, 0.1, 1.9, 0.5, 0.42), (0.1, -0.7, 1.5, 0.42, 0.1)):
        m.spike((x, y, 6.2), V((lx, -0.1 if y < 0 else 0, 1)).normalized(), r, h, rows=("teal", "mint", "teal"), n=5, lo=0.35)


def chant(m):  # two broken rings of floor light round the totem
    for r, w, parts, gap in ((5.0, 0.62, 5, 16), (7.6, 0.72, 7, 14)):
        for i in range(parts):
            a = 360 / parts * i + r * 9
            m.hoop(r, w, 0.16, "teal", 5, a + gap / 2, a + 360 / parts - gap / 2, z=0.05, u=0.72, k=0.25)


def dome(m):  # hexagon barrier plates standing round the boss, open between them (floor at the origin)
    def tile(a, el, r, s, ring):
        c = V((r * math.cos(math.radians(el)) * math.cos(math.radians(a)), r * math.cos(math.radians(el)) * math.sin(math.radians(a)), r * math.sin(math.radians(el)) * 1.08))
        q = (c * 1).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
        m.at(MOVE(*c) @ q @ ROT(30, "Z"))
        hexa(m, s, 0.7, "hexrock", ring=ring, u=0.5, bevel=0.14)
    for i in range(6):
        tile(60 * i + 30, 18, 8.3, 2.95, "violet" if i % 2 else "purple")
    for i in range(5):
        tile(72 * i - 90, 52, 8.4, 2.45, "purple")
    tile(0, 90, 8.2, 2.5, "violet")
    m.at(Matrix())
    m.hoop(8.9, 0.5, 0.2, "violet", 24, z=0.05, u=0.7, k=0.2)


def shard(m):  # teal crystal
    m.gem((0, 0, 0), 0.62, 1.55, "teal", 5, u=0.62)


def rock(m):
    m.chunk((0, 0, 0), 0.9, "hexrock", 4, 0.42)


def charm(m):  # bone charm on a gold ring (hangs in the front plane, centre at the origin)
    m.plate([(0.62, 1.0), (1.12, 0), (0.62, -1.15), (-0.62, -1.15), (-1.12, 0), (-0.62, 1.0)], 0.5, "bone", 0.22, None, 0.55)
    m.at(MOVE(0, -0.27, -0.08) @ FRONT)
    m.hoop(0.6, 0.2, 0.12, "wine", 6, u=0.7)
    m.at(MOVE(0, 0.12, 1.45) @ FRONT)
    m.hoop(0.58, 0.24, 0.24, "gold", 8, u=0.6)
    m.at(Matrix())


def pillars(m):  # crystals and rock slabs torn up round the boss (he stands at the origin)
    for a, r, h, w, lean in ((205, 5.0, 8.8, 1.5, 0.28), (335, 5.0, 8.4, 1.5, 0.3), (150, 5.6, 6.2, 1.1, 0.35), (30, 5.6, 6.6, 1.1, 0.34), (90, 6.0, 7.4, 1.3, 0.25), (235, 6.0, 3.6, 0.8, 0.5), (305, 6.0, 3.8, 0.8, 0.5)):
        d = P(a, 1)
        m.spike(P(a, r, -0.3), (V((0, 0, 1)) + d * lean).normalized(), w, h, rows=("teal", "mint", "teal"), n=5, lo=0.3)
    for i in range(12):
        a = 30 * i + 12
        m.at(ROT(a, "Z") @ MOVE(6.6 + 0.9 * math.sin(i * 2.1), 0, 0.3) @ ROT(18 + 8 * math.sin(i * 1.7), "Y"))
        s = 1.35 + 0.5 * abs(math.sin(i * 1.3))
        m.slab([(-0.8 * s, -1.0 * s, 0), (0.7 * s, -0.8 * s, 0), (0.95 * s, 0.4 * s, 0), (0.1 * s, 1.05 * s, 0), (-0.85 * s, 0.6 * s, 0)], 0.8 * s, "hexrock", None, 0.36, 0.45)
    m.at(Matrix())
    for a in (190, 262, 345, 60, 120):
        m.bolt([P(a, 3.2, 0.06), P(a + 9, 5.0, 0.08), P(a - 6, 7.0, 0.08), P(a + 4, 9.0, 0.05)], 0.45, ("mint", "teal"), lo=0.6, hi=0.95)


def disc(m):  # floating hexagon stone with an amber ring (centre at the origin)
    hexa(m, 2.2, 1.35, z=-0.67, ring="orange")


def half(s):
    def d(m):  # half a cracked stone disc with its ring
        poly = [P(a, 2.3) for a in (-90, -30, 30, 90)]
        jag = [V((0.25, 1.2, 0)), V((-0.2, 0.3, 0)), V((0.3, -0.7, 0))]
        m.at(s)
        m.slab([p for p in poly] + jag, 1.2, "hexrock", None, 0.46)
        m.hoop(1.3, 0.38, 0.2, "violet", 3, -88, 88, z=0.6, u=0.65)
        m.at(Matrix())
    return d


PROPS = {"MagWeight": weight, "MagSeal": seal, "MagGate": gate, "MagHorn": horn, "MagMeteor": meteor, "MagCrater": crater, "MagTotem": totem, "MagChant": chant, "MagDome": dome,
         "MagShard": shard, "MagRock": rock, "MagCharm": charm, "MagPillars": pillars, "MagDisc": disc, "MagHalfR": half(Matrix()), "MagHalfL": half(MIRROR)}
