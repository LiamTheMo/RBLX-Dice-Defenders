"""L01 Carapax: gold mandibles with maroon gums, horn crown, shell with star, drill stinger, insect wings, mandible arch, claw ring."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))
G, W = ("sun", "gold"), ("crimson", "wine")


def mand(flip):
    def d(m):  # one mandible in the front plane, tip down and inwards; opens to -x (viewer's left piece unflipped)
        m.at(MIRROR if flip else ROT(0, "Z"))
        m.arc(2.5, 62, -88, 1.35, G, 0.8, 11, FRONT, (-1.0, 0, 0), lo=0.35, hi=0.95, peak=0.45)
        m.arc(1.95, 20, -92, 0.75, W, 0.9, 8, FRONT, (-1.0, 0, 0), lo=0.9, hi=0.3, peak=0.5)
        for i in range(3):
            a = math.radians(48 - 34 * i)
            c = V((-1.0 + 3.05 * math.cos(a), 0, 3.05 * math.sin(a)))
            m.spike(c, V((math.cos(a), 0, math.sin(a))), 0.3, 0.75, rows=("crimson", "wine", "red"), n=4, lo=0.4)
        m.at(ROT(0, "Z"))
    return d


def crown(m):  # shell petals that open round the die
    for ring, (n, r, h, w, rows) in enumerate(((8, 2.3, 2.6, 1.5, ("gold", "brass")), (8, 2.0, 1.7, 1.2, W))):
        for i in range(n):
            a = math.tau * (i + 0.5 * ring) / n
            d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            m.leaf(d * r * 0.72, d * (r + 1.5 - 0.3 * ring) + V((0, 0, h)), s, w, d * 0.7 + V((0, 0, -0.2)), rows, 0.3, 0.2, 1.0)


def shell(m):  # closed armoured ball
    m.orb((0, 0, 0), 2.35, "wine", 1, u=0.5)
    for s in (-1, 1):
        for i in range(4):
            a0 = 45 + 90 * i
            m.at(ROT(a0, "Y"))
            m.slab([(0.3, s * -2.0, 0.3), (1.9, s * -1.45, 0.35), (2.0, s * -1.0, 1.2), (1.2, s * -1.0, 2.0), (0.35, s * -1.45, 1.9)], 0.55, "gold", "brass", 0.5)
    m.at(MOVE(0, -2.2, 0))
    m.star(4, 2.2, 0.32, 0.7, "white", "sun")
    m.at(ROT(0, "Z"))


def stinger(m):  # point down, 5 studs
    prof = [(0, 1.7, "wine"), (0.75, 1.55, "crimson"), (1.05, 1.1, "wine")]
    r, z = 1.15, 0.9
    for i in range(6):
        prof += [(r, z, "gold"), (r * 0.8, z - 0.55, "brass")]
        r, z = r * 0.84, z - 0.62
    m.lathe(prof + [(0, -3.9, "gold")], 8, u=0.5)
    for s in (0, 120, 240):
        m.at(ROT(s, "Z"))
        m.spike((0.9, 0, 1.0), V((0.9, 0, 0.6)).normalized(), 0.32, 1.3, rows=W, n=4)
    m.at(ROT(0, "Z"))


def wings(m):  # four clear wings behind the die
    for s in (-1, 1):
        for i, (tip, w) in enumerate((((s * 5.6, 0.4, 3.3), 1.9), ((s * 4.7, 0.3, 0.2), 1.5))):
            t = V(tip)
            m.leaf((s * 0.9, 0.3, 0.9 - 0.4 * i), t, V((-t.z * s, 0, abs(t.x))).normalized(), w, (0, 0, 0.35), ("sun", "gold"), 0.08, 0.55, 1.0)
            m.ribbon([(s * 0.8, 0.1, 0.9 - 0.4 * i), t * 0.55 + V((0, -0.22, 0.42)), t * 0.96 + V((0, -0.15, 0))], [0.3, 0.16, 0], (0, -1, 0), 0.5, W, 0.4, 0.9)
        m.spike((s * 0.5, 0.2, 0.7), V((s, 0, 0.25)).normalized(), 0.35, 1.2, rows=W, n=5)


def arch(m):  # two great mandibles on a horned brow, dark orb between
    for f in (0, 1):
        m.at((MIRROR if f else ROT(0, "Z")) @ MOVE(1.4, 0, -0.6))
        m.arc(2.9, 80, -80, 1.55, G, 0.8, 12, FRONT, (-1.0, 0, 0), lo=0.35, hi=0.95, peak=0.45)
        m.arc(2.3, 40, -86, 0.8, W, 0.9, 8, FRONT, (-1.0, 0, 0), lo=0.9, hi=0.3)
        m.at(MIRROR if f else ROT(0, "Z"))
        for x, z, h, t in ((0.9, 3.0, 1.5, 0.25), (2.0, 2.7, 1.7, 0.6), (3.1, 2.0, 1.4, 1.1)):
            m.spike((x, 0, z), V((math.sin(t), 0, math.cos(t))), 0.42, h, rows=("gold", "brass", "crimson"), n=5, lo=0.3)
        m.slab([(0, 0, 2.35), (2.4, 0, 2.0), (3.5, 0, 1.3), (3.3, 0, 2.2), (2.2, 0, 2.95), (0, 0, 3.35)], 0.9, "wine", "crimson", 0.55)
    m.at(ROT(0, "Z"))
    m.orb((0, -0.2, 0.9), 1.05, "wine", 1, u=0.4, k=0.5)
    m.arc(1.35, 0, 359, 0.2, ("sun", "gold"), 0.8, 18, FRONT, (0, -0.2, 0.9), lo=0.9, hi=0.9, ends=(1, 1))


def ring(m):  # claws grow out of a red circle and bend inwards
    m.hoop(3.7, 0.22, 0.18, "red", 28, u=0.35)
    for i in range(7):
        a = math.tau * i / 7
        m.at(ROT(math.degrees(a), "Z") @ MOVE(3.6, 0, 0))
        m.arc(1.7, -40, 128, 0.95, G, 0.8, 8, FRONT, (-1.45, 0, 0.9), lo=0.3, hi=1.0, peak=0.4, ends=(0.5, 0))
        for j in range(3):
            m.spike((0.1, 0.4 * (j - 1), 0), V((0.5 - 0.3 * j, j - 1, 1)).normalized(), 0.26, 0.8, rows=W, n=4)
    m.at(ROT(0, "Z"))


PROPS = {"CrpMandL": mand(0), "CrpMandR": mand(1), "CrpCrown": crown, "CrpShell": shell, "CrpStinger": stinger, "CrpWings": wings, "CrpArch": arch, "CrpRing": ring}
