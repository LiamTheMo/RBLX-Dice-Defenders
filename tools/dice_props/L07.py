"""L07 Sealcube: corner brackets with tags, unfolding panels, cage halves, cage, floor lattice, paper tag, shards, tag ring."""
from .kit import MIRROR, MOVE, ROT, V, math


def knot(m, c, k=1.0):  # red knot with white paper tag
    C = V(c)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        m.orb(C + V((0.17 * math.cos(a), 0, 0.17 * math.sin(a))) * k, 0.17 * k, "red", 0, (1, 0.7, 1), 0.4)
    m.slab([C + V(p) * k for p in ((-0.2, 0, -0.25), (0.2, 0, -0.25), (0.34, -0.06, -1.35), (0, -0.06, -1.15), (-0.34, -0.06, -1.35))], 0.08 * k, "white", None, 0.45)


def bracket(m, c, s, L=1.25, w=0.42):  # cube-corner of three beams, pointing inwards
    x, y, z = c
    m.box((x - s[0] * L / 2, y, z), (L + w, w, w), "blue", 0.22, chamfer=0.1)
    m.box((x, y - s[1] * L / 2, z), (w, L + w, w), "blue", 0.22, chamfer=0.1)
    m.box((x, y, z - s[2] * L / 2), (w, w, L + w), "blue", 0.22, chamfer=0.1)
    m.box((x, y, z), (w * 1.35,) * 3, "white", 0.45, chamfer=0.12)


def corners(m):  # all eight, cube side 5.6
    h = 2.75
    for a in (-1, 1):
        for b in (-1, 1):
            for c in (-1, 1):
                bracket(m, (a * h, b * h, c * h), (a, b, c), 0.95, 0.34)
    for a in (-1, 1):
        knot(m, (a * (h + 0.05), -h - 0.3, h - 0.5), 0.95)
        knot(m, (a * (h + 0.05), -h - 0.3, -h + 0.9), 0.7)


def panel(m, s=1.0):  # shoji panel in the XY plane, side 4.4
    h = 2.2 * s
    for a in (-1, 1):
        m.box((a * h, 0, 0), (0.36 * s, 2 * h + 0.36 * s, 0.34 * s), "blue", 0.22, chamfer=0.1)
        m.box((0, a * h, 0), (2 * h - 0.36 * s, 0.36 * s, 0.34 * s), "blue", 0.22, chamfer=0.1)
    P = [(-0.85, -0.85), (0.85, -0.85), (0.85, 0.85), (-0.85, 0.85)]
    for i in range(4):
        a, b = V((*P[i], 0)) * s, V((*P[(i + 1) % 4], 0)) * s
        for p, q in ((a, b), (a, V((P[i][0] * 2.4, P[i][1] * 1.2, 0)) * s), (a, V((P[i][0] * 1.2, P[i][1] * 2.4, 0)) * s)):
            m.tube([p, q], [0.1 * s, 0.1 * s], lambda t, k: m.g("ice", 0.6 + 0.08 * k), n=4)


def net(m):  # four panels folding up round the die, foot on the floor
    for i in range(4):
        m.at(ROT(90 * i, "Z") @ MOVE(0, -2.4, 0.1) @ ROT(-38, "X") @ MOVE(0, -1.85, 0))
        panel(m, 0.8)
        m.box((0, 0, -0.1), (3.3, 3.3, 0.08), "indigo", 0.25)
    m.at(ROT(0, "Z"))


def half(f):  # open half of the cage (viewer's right unmirrored), centred
    def d(m):
        b = MIRROR if f else ROT(0, "Z")
        for t, off in ((0, 0),):
            m.at(b @ MOVE(2.5, 0, 0) @ ROT(90, "Y"))
            panel(m, 1.12)
        for y in (-1, 1):
            m.at(b)
            m.box((1.35, y * 2.5, 2.5), (2.4, 0.36, 0.36), "blue", 0.22, chamfer=0.1)
            m.box((1.35, y * 2.5, -2.5), (2.4, 0.36, 0.36), "blue", 0.22, chamfer=0.1)
            for z in (-1, 1):
                m.box((2.5, y * 2.5, z * 2.5), (0.66,) * 3, "white", 0.45, chamfer=0.12)
        knot(m, (0.9, -2.75, 2.4), 0.9)
        m.at(ROT(0, "Z"))
    return d


def cage(m):  # barred cube side 5
    h = 2.5
    for a in (-1, 1):
        for b in (-1, 1):
            m.box((a * h, b * h, 0), (0.42, 0.42, 5), "blue", 0.22, chamfer=0.1)
            m.box((a * h, 0, b * h), (0.42, 5, 0.42), "blue", 0.22, chamfer=0.1)
            m.box((0, a * h, b * h), (5, 0.42, 0.42), "blue", 0.22, chamfer=0.1)
            for c in (-1, 1):
                m.box((a * h, b * h, c * h), (0.74,) * 3, "white", 0.45, chamfer=0.12)
        for t in (-0.85, 0.85):
            m.box((t, a * h, 0), (0.17, 0.17, 4.7), "ice", 0.6)
            m.box((a * h, t, 0), (0.17, 0.17, 4.7), "ice", 0.6)
            m.box((0, t, a * h), (4.7, 0.17, 0.17), "ice", 0.4)
        m.box((0, a * h, 0), (4.7, 0.17, 0.17), "ice", 0.6)
        m.box((a * h, 0, 0), (0.17, 4.7, 0.17), "ice", 0.6)
    knot(m, (0, -2.85, 2.3), 1.1)
    knot(m, (-2.5, -2.85, 1.2), 0.9)
    knot(m, (2.5, -2.85, 1.2), 0.9)


def lattice(m):  # floor grid 11 x 11, turned 45 degrees
    m.at(ROT(45, "Z"))
    for i in range(-2, 3):
        L = 11 - 1.6 * abs(i)
        m.box((i * 2.2, 0, 0.12), (0.34, L, 0.24), "blue", 0.22)
        m.box((0, i * 2.2, 0.13), (L, 0.34, 0.24), "blue", 0.22)
        for j in range(-2, 3):
            m.box((i * 2.2, j * 2.2, 0.2), (0.62, 0.62, 0.4), "white", 0.35, chamfer=0.15)
    m.at(ROT(0, "Z"))


def tag(m):  # single ofuda, front plane
    knot(m, (0, 0, 0.6), 1.6)


def shards(m):  # shattered cage
    m.star(4, 3.4, 0.4, 0.5, "white", "ice")
    for i in range(16):
        a = math.tau * i / 16 + 0.2 * math.sin(i * 3)
        r = 2.6 + 1.5 * abs(math.sin(i * 1.9))
        y = 1.3 * math.sin(i * 2.3)
        c = V((r * math.cos(a), y, r * math.sin(a)))
        d = c.normalized()
        s = V((-d.z, 0.4 * math.sin(i), d.x)).normalized()
        k = 0.6 + 0.35 * abs(math.sin(i * 2.9))
        m.slab([c + d * 1.3 * k, c + s * 0.6 * k, c - d * 0.8 * k + s * 0.2 * k, c - s * 0.55 * k], 0.24, "aqua" if i % 3 else "ice", "blue", 0.5)


PROPS = {"SealCorners": corners, "SealNet": net, "SealHalfL": half(1), "SealHalfR": half(0), "SealCage": cage, "SealLattice": lattice, "SealTag": tag, "SealShards": shards}
