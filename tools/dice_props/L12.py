"""L12 Marionette: control cross with its strings, jointed copper hands, the machine puppet and its glass double, rocket fist, core with charge rings, chest cannon, mint bolt and beam."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

GLOW = ("white", "mint")


def lens(m, r, base):  # round mint light in a copper ring, facing along +Z of `base`
    m.at(base)
    m.lathe([(0, 0.3 * r, "mint"), (0.62 * r, 0.22 * r, "mint"), (0.7 * r, 0.05 * r, "copper"), (0.8 * r, 0.32 * r, "copper"), (1.0 * r, 0.25 * r, "copper"), (1.08 * r, -0.2 * r, "copper"), (0, -0.2 * r, "copper")], 10, u=0.6)
    m.at(Matrix())


def cross(m, L=5.2):  # wooden control cross at the origin, four strings hang down
    for a in (38, -38):
        m.at(ROT(a, "Z"))
        m.box((0, 0, 0.15 if a > 0 else -0.05), (6.0, 0.62, 0.36), "wood", 0.7, chamfer=0.15)
        for s in (-1, 1):
            m.box((s * 2.75, 0, 0.05), (0.5, 0.78, 0.6), "copper", 0.6, chamfer=0.2)
            m.tube([(s * 2.75, 0, -0.2), (s * 2.3, 0, -L * 0.5), (s * 1.75, 0, -L)], [0.06, 0.06, 0.06], lambda t, k: m.g("paper", 0.7), 3)
    m.at(Matrix())
    m.lathe([(0, 0.6, "copper"), (0.42, 0.45, "copper"), (0.5, -0.1, "copper"), (0, -0.2, "copper")], 8, u=0.6)


def palm(side):  # open machine hand, fingers up, palm with the barrel to -Y, wrist at the origin
    def d(m):
        m.at(MIRROR if side < 0 else Matrix())
        m.hand("copper", 14, 9, "brass", 0.55)
        m.at(Matrix())
        m.tube([(0, -0.3, 1.25), (0, -0.95, 1.25)], [0.62, 0.55], lambda t, k: m.g("copper", 0.35 + 0.07 * k), 8)
        lens(m, 0.55, MOVE(0, -0.95, 1.25) @ ROT(90, "X"))
    return d


def knuckles(m, row):  # square fist to -Y, back of the hand up, wrist at y = 0
    m.box((0, -0.95, 0), (1.9, 1.7, 1.55), row, 0.55, chamfer=0.14)
    for i in range(4):
        m.box((-0.72 + 0.48 * i, -1.85, 0.12), (0.44, 0.75, 1.15), row, 0.62, chamfer=0.2)
    m.box((-1.05, -1.15, -0.25), (0.45, 1.3, 0.6), row, 0.5, chamfer=0.2)


def fist(m):  # rocket fist to -Y: cuff, mint jet, cut string behind
    knuckles(m, "copper")
    m.at(ROT(-90, "X"))
    m.lathe([(0, 0.7, "bark"), (0.62, 0.7, "copper"), (0.86, 0.45, "copper"), (0.86, -0.1, "copper"), (0, -0.2, "copper")], 8, u=0.5)
    m.at(Matrix())
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        L = 3.0 + 0.9 * (i % 3)
        m.ribbon([(0.4 * c, 0.6, 0.4 * s), (0.75 * c, 1.5, 0.75 * s), (0.4 * c, 0.65 * L, 0.4 * s), (0, L, 0)], [0.4, 0.75, 0.45, 0], (c, 0, s), 0.35, GLOW if i % 2 else ("mint", "jade"), 1.0, 0.25)


def bump(side):  # fist and forearm for the merge, knuckles meet at x = 0; side 1 comes from +x
    def d(m):
        m.at(ROT(-90 * side, "Z") @ MOVE(0, 2.25, 0))
        knuckles(m, "copper")
        m.box((0, 0.7, 0), (1.25, 1.6, 1.15), "copper", 0.48, chamfer=0.16)
        m.box((0, 0.65, 0.05), (1.4, 0.35, 1.3), "mint", 0.6)
        m.at(Matrix())
    return d


def puppet(row, dark, lamp):  # headless machine body, foot at the origin, about 7.5 tall
    def d(m):
        m.lathe([(0, 2.3, row), (0.75, 2.3, row), (0.95, 1.6, dark), (0.6, 1.0, dark), (0.95, 0.2, row), (1.1, 0, row), (0, 0, row)], 8, u=0.5)  # waist stand
        m.plate([(-1.35, 2.2), (1.35, 2.2), (2.35, 4.4), (1.9, 5.9), (-1.9, 5.9), (-2.35, 4.4)], 2.3, row, 0.22, row, 0.55)
        m.lathe([(0.55, 6.3, dark), (0.85, 6.3, row), (1.0, 5.7, row), (0, 5.6, row)], 8, u=0.55)
        m.lathe([(0, 5.95, dark), (0.55, 6.3, dark)], 8, u=0.3)
        lens(m, 0.85, MOVE(0, -1.1, 4.4) @ ROT(90, "X"))
        for s in (-1, 1):
            m.at(MOVE(s * 2.75, 0, 5.5) @ ROT(s * 18, "Y"))
            m.plate([(-1.0, -0.65), (1.0, -0.65), (1.15, 0.35), (0, 0.95), (-1.05, 0.5)], 1.7, row, 0.25, row, 0.6)
            m.at(Matrix())
            m.tube([(s * 2.7, 0, 5.0), (s * 3.3, -0.1, 3.7)], [0.55, 0.62], lambda t, k: m.g(row, 0.35 + 0.07 * k), 6)
            m.orb((s * 3.4, -0.1, 3.4), 0.58, lamp, 0, u=0.6)
            m.tube([(s * 3.4, -0.2, 3.2), (s * 3.3, -0.9, 1.9)], [0.7, 0.85], lambda t, k: m.g(row, 0.35 + 0.07 * k), 6)
            m.at(MOVE(s * 3.3, -1.0, 1.85) @ ROT(62, "X"))
            knuckles(m, row)
            m.at(Matrix())
    return d


def core(m):  # copper ball with mint lamps
    m.orb((0, 0, 0), 1.0, "copper", 1, u=0.55)
    for a in range(4):
        lens(m, 0.55, ROT(90 * a, "Z") @ ROT(90, "X") @ MOVE(0, 0, 0.92))


def rings(m):  # three stacked charge rings
    for i, (r, z) in enumerate(((2.5, -1.5), (3.3, 0), (2.3, 1.5))):
        m.hoop(r, 0.34, 0.2, "mint", 32, z=z, u=0.62)
        for j in range(3):
            m.at(ROT(120 * j + 40 * i, "Z") @ MOVE(r - 0.17, 0, z + 0.1))
            m.box((0, 0, 0), (0.42, 0.6, 0.42), "copper", 0.6, chamfer=0.2)
        m.at(Matrix())


def cannon(m):  # chest cannon, muzzle to -Y, foot at the origin
    Q = MOVE(0, 0, 1.9) @ ROT(90, "X")
    m.at(Q)
    m.lathe([(0, 2.0, "mint"), (0.6, 2.0, "mint"), (0.7, 2.7, "copper"), (1.1, 2.7, "copper"), (1.15, 2.1, "bark"), (0.95, 2.0, "copper"), (1.0, 0.7, "copper"), (1.4, 0.4, "copper"), (1.45, -1.2, "bark"), (1.0, -1.7, "copper"), (0, -1.8, "copper")], 10, u=0.55)
    m.at(Matrix())
    for z, r in ((0.1, 1.62), (-0.75, 1.6)):
        m.at(Q)
        m.hoop(r, 0.35, 0.3, "mint" if z > 0 else "brass", 12, z=z, u=0.6)
    for s in (-1, 1):  # folded side plates and feet
        m.at(MOVE(s * 1.7, 0.1, 2.3) @ ROT(s * -16, "Y"))
        m.slab([(0, -1.5, -0.6), (0, 0.9, -1.0), (0, 1.2, 0.9), (0, -0.6, 1.2)], 0.34, "copper", "copper", 0.55)
        m.at(Matrix())
        m.tube([(s * 1.0, 0.3, 1.5), (s * 1.9, 0.9, 0.2)], [0.32, 0.26], lambda t, k: m.g("bark", 0.45 + 0.1 * k), 5)
        m.box((s * 2.0, 0.9, 0.12), (0.9, 1.3, 0.3), "copper", 0.5, chamfer=0.2)


def bolt(m):  # short thick bolt to -Y
    m.at(ROT(90, "X"))
    m.spike((0, 0, 0), (0, 0, 1), 0.55, 1.6, (0, 0, 0), GLOW, 6, 0.7)
    m.spike((0, 0, 0.02), (0, 0, -1), 0.55, 3.2, (0, 0, 0), ("mint", "jade"), 6, 0.4)
    m.at(Matrix())
    for i in range(3):
        a = math.tau * i / 3
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(0.6 * c, -0.3, 0.6 * s), (0.85 * c, 0.9, 0.85 * s), (0.4 * c, 2.6, 0.4 * s)], [0, 0.42, 0], (c, 0, s), 0.2, GLOW, 1.0, 0.4)


def beam(m):  # mint beam along -Y from the origin, 20 long
    for q in (Matrix(), ROT(90, "Y")):
        m.at(q)
        m.ribbon([(0, 0, 0), (0, -2, 0), (0, -13, 0), (0, -20, 0)], [0.9, 1.7, 2.0, 2.4], (0, 0, 1), 1.0, ("white", "mint"), 1.0, 0.85)
    m.at(Matrix())
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(0.7 * c, -0.4, 0.7 * s), (1.5 * c, -5, 1.5 * s), (1.7 * c, -12, 1.7 * s), (1.2 * c, -18 - i % 3, 1.2 * s)], [0, 0.95, 1.1, 0], (c, 0, s), 0.35, ("mint", "jade") if i % 2 else GLOW, 0.95, 0.5)
    for y in (-3, -7.5, -12):
        m.at(MOVE(0, y, 0) @ ROT(90, "X"))
        m.hoop(2.5 - y * 0.03, 0.3, 0.2, "mint", 20, u=0.65)
    m.at(Matrix())


def flash(m):  # flat ring with spikes thrown outwards
    m.hoop(3.8, 0.42, 0.2, "mint", 32, u=0.66)
    for i in range(12):
        a = math.tau * (i + 0.25 * math.sin(i * 2)) / 12
        d = V((math.cos(a), math.sin(a), 0))
        m.ribbon([d * 4.0, d * 4.8, d * (6.0 + 0.6 * (i % 3))], [0, 0.34, 0], (0, 0, 1), 0.22, GLOW, 1.0, 0.5)


PROPS = {"MarCross": cross, "MarPalmL": palm(-1), "MarPalmR": palm(1), "MarBumpL": bump(1), "MarBumpR": bump(-1), "MarPuppet": puppet("copper", "bark", "mint"), "MarGhost": puppet("mint", "jade", "white"), "MarFist": fist, "MarCore": core, "MarRings": rings, "MarCannon": cannon, "MarBolt": bolt, "MarBeam": beam, "MarFlash": flash}
