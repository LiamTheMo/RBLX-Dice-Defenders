"""Boss W2B2 Fist Demon, in match studs (boss 12 tall, die 4): cyan ghost fists, pink and cyan compass needles on dark stone, faultline shards, torn ground."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))


def fist(m, u=0.42, row="cyan"):  # closed right fist, knuckles to -Z (it falls that way), palm and thumb to -Y; centre at the origin, 5 studs wide
    m.box((0, 0.35, 0.75), (4.4, 2.7, 3.4), row, u - 0.04, chamfer=0.24)
    for i in range(4):
        x = -1.74 + 1.16 * i
        d = (0.0, 0.3, 0.22, -0.1)[i]
        m.box((x, 0.55, -1.25 - d), (1.1, 2.2, 1.7), row, u + 0.02, chamfer=0.3)  # knuckle
        m.box((x, -1.2, -0.95 - d * 0.7), (1.06, 1.5, 1.75), row, u + 0.1, chamfer=0.32)  # curled finger
    m.at(m.m @ MOVE(-0.75, -2.0, 0.25) @ ROT(74, "Y"))
    m.box((0, 0, 0), (1.15, 1.1, 2.9), row, u + 0.16, chamfer=0.3)


def cuff(m, z=2.7):
    m.lathe([(0, z + 1.5, "navy"), (1.75, z + 1.5, "navy"), (2.05, z + 1.1, "indigo"), (2.05, z + 0.1, "indigo"), (1.75, z - 0.3, "navy"), (0, z - 0.3, "navy")], 8, c=(0, 0.2, 0), turn=math.pi / 8, u=0.36)


def hammer(m):  # the sky hammer: giant ghost fist with its wrist guard
    fist(m)
    m.at(Matrix())
    cuff(m)


def ghost(m):  # the same fist, small, knuckles forward (-Y), for the ones that circle him
    m.at(Matrix.Scale(0.55, 4) @ ROT(-62, "X"))
    fist(m, 0.46)
    m.at(Matrix())


def needle(m, a, r0, r1, w, h, row, z=0.0):
    """Four-sided compass needle lying along direction a."""
    d, t, up = P(a, 1), P(a + 90, 1), V((0, 0, 1))
    z = V((0, 0, z))
    tip, tail, l, r, top = d * r1 + z, d * r0 + z, d * (r0 + (r1 - r0) * 0.22) + t * w / 2 + z, d * (r0 + (r1 - r0) * 0.22) - t * w / 2 + z, d * (r0 + (r1 - r0) * 0.22) + up * h + z
    for pts in ((tail, l, top), (l, tip, top), (tip, r, top), (r, tail, top)):
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        m.lit(pts, row, n if n.z > 0 else -n, 0.46, 0.42)
    m.lit([tail, r, tip, l], row, -up, 0.4, 0.3)


def rose(m, R, needles=True):
    """Eight-pointed compass rose of radius R, pink over cyan."""
    for i in range(8):
        main = i % 2 == 0
        needle(m, 45 * i + 90, 0.0, R * (1.0 if main else 0.72), R * (0.3 if main else 0.24), R * 0.13, "red" if main else "cyan")


def compass(m):  # laid round a slowed die: dark ring, cyan channel, needles pointing outwards (floor at the origin)
    m.hoop(3.55, 1.3, 0.5, "navy", 8, a0=22.5, a1=382.5, u=0.6)
    m.hoop(3.55, 0.42, 0.62, "cyan", 8, a0=22.5, a1=382.5, u=0.5, k=0.2)
    for i in range(8):
        needle(m, 45 * i + 90, 3.2, 5.6 if i % 2 == 0 else 4.9, 1.25, 1.0, "red" if i % 2 else "cyan", 0.42)


def dial(m):  # breakable meridian seal: thick octagonal stone with the rose on its face; centre at the origin, face to the viewer
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.75, "navy"), (3.0, 0.75, "navy"), (3.0, 0.95, "navy"), (3.75, 0.85, "navy"), (3.9, 0.4, "navy"), (3.7, -0.7, "navy"), (0, -0.7, "navy")], 8, turn=math.pi / 8, u=0.62)
    m.hoop(2.75, 0.45, 0.2, "cyan", 8, a0=22.5, a1=382.5, z=0.78, u=0.52, k=0.2)
    m.at(ROT(90, "X") @ MOVE(0, 0, 0.8))
    for i in range(8):
        main = i % 2 == 0
        needle(m, 45 * i + 90, 0, 3.35 if main else 2.2, 0.95 if main else 0.8, 0.5, "red")
    m.at(ROT(90, "X") @ MOVE(0, 0, 1.25))
    m.octa((0, 0, 0), 0.8, m.g("cyan", 0.62), m.g("cyan", 0.4), 0.6)
    m.at(Matrix())


def core(m):  # breakable pulse core: a two-tone crystal in a broken stone hoop on a foot (floor at the origin)
    m.lathe([(0, 1.0, "navy"), (1.5, 1.0, "navy"), (1.9, 0.75, "navy"), (2.6, 0.55, "navy"), (2.8, 0, "navy"), (0, 0, "navy")], 8, turn=math.pi / 8, u=0.6)
    c, r = V((0, 0, 4.7)), 1.55
    ring = [c + V((r * math.cos(math.tau * i / 6), r * math.sin(math.tau * i / 6), 0)) for i in range(6)]
    for i in range(6):
        a, b = ring[i], ring[(i + 1) % 6]
        for tip, row in ((c + V((0, 0, 2.3)), "red"), (c - V((0, 0, 2.5)), "cyan")):
            m.lit([a, b, tip], row, (a + b) / 2 - c + (tip - c) * 0.3, 0.46, 0.4)
    for a0 in (-78, 12, 102, 192):
        for j in range(3):
            a = a0 + 8 + 25 * j
            m.at(MOVE(0, 0, 4.7) @ ROT(-a, "Y") @ MOVE(3.2, 0, 0))
            m.box((0, 0, 0), (0.95, 1.15, 1.45), "stone" if j != 1 else "bark", 0.52, chamfer=0.2)
    m.at(Matrix())


def chevron(m):  # speed chevron lying in the floor, pointing at -Y
    for s in (Matrix(), MIRROR):
        m.at(s)
        m.slab([(0, -1.9, 0.2), (2.5, 0.6, 0.2), (2.5, 2.1, 0.2), (0, -0.4, 0.2)], 0.4, "red", None, 0.45, 0.2)
    m.at(Matrix())


def chevron2(m):
    for s in (Matrix(), MIRROR):
        m.at(s)
        m.slab([(0, -1.9, 0.2), (2.5, 0.6, 0.2), (2.5, 2.1, 0.2), (0, -0.4, 0.2)], 0.4, "cyan", None, 0.5, 0.2)
    m.at(Matrix())


def slabs(m, n, r, k0, row, tilt, a0=0.0, u=0.5):
    for i in range(n):
        a = a0 + 360 * i / n + 9 * math.sin(i * 2.3)
        k = k0 * (0.8 + 0.4 * abs(math.sin(i * 1.3 + 0.4)))
        m.at(ROT(a, "Z") @ MOVE(r + 0.1 * r * math.sin(i * 1.9), 0, 0.2) @ ROT(tilt + 9 * math.sin(i * 1.7), "Y"))
        m.slab([(-0.8 * k, -1.1 * k, 0), (0.7 * k, -0.85 * k, 0), (1.0 * k, 0.35 * k, 0), (0.2 * k, 1.15 * k, 0), (-0.85 * k, 0.7 * k, 0)], 0.75 * k, row, None, u, 0.42)
    m.at(Matrix())


def shards(m, n, r, h, row, a0=0.0, lean=0.55, front=0.6):
    for i in range(n):
        a = a0 + 360 * i / n + 7 * math.sin(i * 1.9)
        low = max(0.0, math.cos(math.radians(a + 90)))  # keep the side towards the viewer low
        m.spike(P(a, r, -0.3), (V((0, 0, 1)) + P(a, lean)).normalized(), h * 0.19, h * (0.7 + 0.5 * abs(math.sin(i * 2.1))) * (1 - front * low), rows=(row, row), n=4, lo=0.35)


def impact(m):  # crater left by the hammer round a die: slabs with cyan splinters
    slabs(m, 7, 3.9, 0.85, "navy", 24, 0, 0.62)
    shards(m, 9, 3.3, 3.4, "cyan", 14)


def fault(m):  # one length (6 studs along Y) of the faultline: raised slabs with pink shards out of the seam
    m.slab([(-1.5, -3.1, 0.1), (1.3, -2.9, 0.1), (1.6, -0.3, 0.1), (-1.2, 0.1, 0.1)], 0.9, "navy", None, 0.62, 0.42)
    m.slab([(-1.1, 0.4, 0.2), (1.7, 0.0, 0.2), (1.4, 3.0, 0.2), (-1.4, 3.1, 0.2)], 1.1, "navy", None, 0.56, 0.42)
    for i, (x, y, h) in enumerate(((-1.6, -2.4, 2.4), (1.7, -1.5, 3.2), (-1.7, -0.4, 3.6), (1.9, 0.6, 2.3), (-1.8, 1.5, 2.5), (1.7, 2.3, 3.4), (0.1, 0.15, 2.2))):
        m.spike((x, y, -0.3), V((0.32 * x, 0.18 * math.sin(i * 2), 1)).normalized(), 0.55, h, rows=("red", "red"), n=4, lo=0.3)


def pillar(m):  # basalt block with a glowing edge, thrown up for his arrival (floor at the origin)
    m.box((0, 0, 1.9), (2.4, 1.7, 4.4), "navy", 0.62, chamfer=0.12)
    m.box((0, 0.1, 4.2), (2.5, 1.8, 0.5), "red", 0.42, chamfer=0.1)
    m.box((0, 0, 0.25), (3.0, 2.2, 0.5), "red", 0.36, chamfer=0.15)


def wheel(m):  # the great compass behind him on a phase change; centre at the origin, face to the viewer
    m.at(ROT(90, "X"))
    m.hoop(6.4, 0.6, 0.6, "cyan", 24, u=0.5, k=0.25)
    for i in range(8):
        needle(m, 45 * i + 90, 3.4 if i % 2 else 3.0, 8.2 if i % 2 == 0 else 7.2, 2.3 if i % 2 == 0 else 2.0, 1.1, "cyan" if i % 2 == 0 else "red")
    m.at(Matrix())


def orb(m):
    m.orb((0, 0, 0), 0.7, "red", 1, u=0.42, k=0.35)


def chip(m):
    m.octa((0, 0, 0), 0.4, m.g("cyan", 0.62), m.g("cyan", 0.42), 0.8)


def slab(m):  # broken floor plate
    m.slab([(-1.5, -1.0, 0), (0.6, -1.3, 0), (1.7, -0.1, 0), (0.9, 1.2, 0), (-1.2, 0.9, 0)], 0.8, "navy", None, 0.62, 0.42)


def spear(m):  # a single pink needle, point along -Y
    needle(m, -90, -1.0, 2.6, 1.3, 0.55, "red")


PROPS = {"FisHammer": hammer, "FisGhost": ghost, "FisCompass": compass, "FisDial": dial, "FisCore": core, "FisChevron": chevron, "FisChevronB": chevron2, "FisImpact": impact, "FisFault": fault,
         "FisPillar": pillar, "FisWheel": wheel, "FisOrb": orb, "FisChip": chip, "FisSlab": slab, "FisNeedle": spear}
