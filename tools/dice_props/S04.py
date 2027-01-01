"""S04 Sanguine: longswords, rose crown, heraldic seal with helm, crystal bed, crossed swords, sword fan, helm shield, ruby spike ring, crystal rose, laurel."""
from .kit import MIRROR, MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))
BLADE = ("white", "rose")


def sword(m):  # point down, guard at the origin
    m.at(ROT(180, "Y"))
    m.sword(3.6, 0.6, BLADE, "gold", "red", "coal", 1.5)
    m.at(ROT(0, "Z"))


def rose(m, r, z, rows=("crimson", "wine"), rings=((8, 1.0, 0.25), (6, 0.72, 0.6), (5, 0.42, 1.0))):
    for j, (n, k, up) in enumerate(rings):
        for i in range(n):
            a = math.tau * (i + 0.5 * (j % 2)) / n
            d = V((math.cos(a), math.sin(a), 0))
            m.leaf(d * r * 0.12 + V((0, 0, z)), d * r * k + V((0, 0, z + r * up * 0.55)), (-math.sin(a), math.cos(a), 0), r * 0.62 * (1 - 0.18 * j), V((0, 0, -r * 0.16)), rows, 0.22, 0.25, 0.95)
    m.gem((0, 0, z + r * 0.42), r * 0.16, r * 0.3, "red", 5)


def crown(m):  # gold hoop with rubies, rose on top
    m.hoop(1.9, 0.22, 0.24, "gold", 20, u=0.35)
    for i in range(8):
        a = math.tau * i / 8
        c = V((1.85 * math.cos(a), 1.85 * math.sin(a), 0.35))
        m.gem(c, 0.24, 0.62 if i % 2 else 0.42, "crimson", u=0.6)
    rose(m, 1.35, 0.5)


def helm(m, z=0.2):  # small plumed helm lying on a flat seal, seen from above/front
    m.slab([(-0.75, 0.55, z), (0.75, 0.55, z), (0.85, -0.3, z), (0.3, -0.95, z), (-0.3, -0.95, z), (-0.85, -0.3, z)], 0.16, "steel", "coal", 0.35)
    m.slab([(-0.6, -0.05, z + 0.1), (0.6, -0.05, z + 0.1), (0.55, -0.28, z + 0.1), (-0.55, -0.28, z + 0.1)], 0.1, "coal", None, 0.4)
    m.slab([(-0.09, 0.3, z + 0.11), (0.09, 0.3, z + 0.11), (0.09, -0.9, z + 0.11), (-0.09, -0.9, z + 0.11)], 0.12, "gold", None, 0.35)
    for i in range(4):
        m.ribbon([(0, 0.5, z), (0.3 + 0.3 * i, 1.35 - 0.1 * i, z), (0.75 + 0.4 * i, 1.1 - 0.42 * i, z)], [0.3, 0.5, 0], (0, 0, 1), 0.3, ("red", "crimson"), 0.3, 1.0)


def seal(m):  # floor, four-pointed heraldic field
    pts = []
    for i in range(4):
        a = math.radians(90 * i - 90)
        for da, r in ((0, 4.3), (24, 2.95), (45, 3.25), (66, 2.95)):
            pts.append(V((r * math.cos(a + math.radians(da)), r * math.sin(a + math.radians(da)), 0)))
    n = len(pts)
    for i in range(n):
        p, q = pts[i], pts[(i + 1) % n]
        m.lit([V((0, 0, 0.05)), p * 0.9 + V((0, 0, 0.05)), q * 0.9 + V((0, 0, 0.05))], "wine", (0, 0, 1), 0.3, 0.2)
        m.lit([p * 0.88 + V((0, 0, 0.05)), q * 0.88 + V((0, 0, 0.05)), q * 0.95 + V((0, 0, 0.2)), p * 0.95 + V((0, 0, 0.2))], "red", (0, 0, 1), 0.35, 0.3)
        m.lit([p * 0.95 + V((0, 0, 0.2)), q * 0.95 + V((0, 0, 0.2)), q, p], "crimson", p + q, 0.5, 0.3)
    for i in range(4):
        a = math.radians(90 * i - 90)
        m.gem((4.35 * math.cos(a), 4.35 * math.sin(a), 0.2), 0.32, 0.3, "gold", u=0.4)
    helm(m)


def bed(m):  # ruby crystals burst out of the floor
    for ring, (n, r, h) in enumerate(((9, 2.6, 1.7), (7, 1.5, 2.3))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring) / n + 0.2
            d = V((math.cos(a), math.sin(a), 0))
            m.spike(d * r * 0.7, (d * (1.1 - 0.4 * ring) + V((0, 0, 1))).normalized(), 0.55, h * (0.8 + 0.35 * abs(math.sin(i * 2.2 + ring))), rows=("crimson", "red", "wine"), n=5, lo=0.25)


def crossed(m):
    for s in (-1, 1):
        m.at(MOVE(s * 1.55, -0.12 * s, 1.75) @ ROT(180 + s * 42, "Y"))
        m.sword(4.4, 0.62, BLADE, "gold", "red", "coal", 1.5)
    m.at(ROT(0, "Z"))
    m.star(4, 1.1, 0.25, 0.7, "white", "red")


def fan(m):  # five swords behind the die, points up and out
    for i in range(5):
        t = -64 + 32 * i
        m.at(ROT(t, "Y") @ MOVE(0, 0, 5.4) @ ROT(180, "Y"))
        m.sword(3.4, 0.56, BLADE, "gold", "red", "coal", 1.3)
    m.at(ROT(0, "Z"))


def laurel(m):  # floor wreath, two branches
    for s in (-1, 1):
        for i in range(8):
            a = math.radians(-90 + s * (14 + 17 * i))
            d, t = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0)) * s
            for o in (-1, 1):
                m.leaf(d * 3.3, d * (3.3 + 0.85 * o) + t * 0.75 + V((0, 0, 0.35)), t.cross(V((0, 0, 1))), 0.5, (0, 0, 0.1), ("red", "crimson"), 0.3, 0.2, 0.95)


def shield(m):  # crest shield, front plane
    P = [(-1.7, 1.55), (0, 2.1), (1.7, 1.55), (1.6, -0.3), (0, -2.4), (-1.6, -0.3)]
    m.plate(P, 0.5, "gold", 0.12, "gold", 0.45)
    m.plate([(x * 0.82, z * 0.82) for x, z in P], 0.85, "crimson", 0.2, "wine", 0.55)
    m.at(MOVE(0, -0.62, -0.1) @ ROT(90, "X") @ ROT(0, "Z"))
    helm(m, 0.0)
    m.at(ROT(0, "Z"))
    m.gem((0, -0.1, 2.35), 0.3, 0.5, "gold")
    m.gem((0, -0.1, -2.6), 0.26, 0.45, "gold")


def ring(m):  # ruby spikes standing round an enemy
    m.hoop(3.1, 0.24, 0.2, "red", 26, u=0.35)
    m.around(9, lambda i: m.gem((3.0, 0, 0.95), 0.36, 1.15, "crimson", 5, u=0.55))


def bloom(m):  # crystal rose on the floor
    rose(m, 4.6, 0.2, ("red", "crimson"), ((9, 1.0, 0.22), (8, 0.78, 0.5), (6, 0.5, 0.8)))


def slash(m):
    m.arc(2.6, -20, 200, 0.95, ("rose", "red"), 0.5, 14, ((1, 0, 0), (0, 0, 1)), lo=0.4, hi=1.0, peak=0.6)
    m.arc(2.85, 20, 170, 0.34, ("white", "rose"), 0.9, 10, ((1, 0, 0), (0, 0, 1)), lo=0.7, hi=1.0, peak=0.6)


def swordfly(m):  # projectile: point = -Y
    m.at(ROT(90, "X"))
    m.sword(3.4, 0.62, BLADE, "gold", "red", "coal", 1.4)
    m.at(ROT(0, "Z"))
    for s in (-1, 1):
        m.ribbon([(s * 0.5, 0.2, 0), (s * 0.95, 1.4, 0.2), (s * 0.6, 2.6, -0.1), (s * 0.9, 3.6, 0)], [0.1, 0.4, 0.3, 0], (0, 0, 1), 0.3, ("red", "crimson"), 0.9, 0.3)


PROPS = {"SangSword": sword, "SangCrown": crown, "SangSeal": seal, "SangBed": bed, "SangCross": crossed, "SangFan": fan, "SangLaurel": laurel, "SangShield": shield, "SangRing": ring, "SangBloom": bloom,
         "SangSlash": slash, "SangFly": swordfly}
