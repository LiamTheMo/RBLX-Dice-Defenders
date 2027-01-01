"""M07 Nullblade: steel chain with a forked jade spearhead and a hook, notched cleaver, red-tipped three-section staff, spiked binding chains, segmented jade ring, cracked floor."""
from .kit import MOVE, ROT, V, Matrix, math

JADE = ("mint", "jade")


def fork(m, k=1.0):  # forked jade spearhead, socket at the origin, points to +Z
    b = m.m.copy() @ Matrix.Scale(k, 4)
    m.at(b)
    m.lathe([(0, 0.95, "steel"), (0.34, 0.15, "steel"), (0.42, 0.0, "iron"), (0.42, -0.28, "steel"), (0.26, -0.4, "iron"), (0.36, -0.55, "steel"), (0.36, -0.85, "iron"), (0, -0.85, "iron")], 6, u=0.5)
    for s in (-1, 1):
        m.ribbon([(s * 0.42, 0, 0.15), (s * 0.95, 0, 0.75), (s * 0.85, 0, 1.7), (s * 0.42, 0, 2.9)], [0.35, 0.72, 0.6, 0], (0, -1, 0), 0.55, JADE if s > 0 else JADE[::-1], 0.6, 1.0)
    m.at(b @ Matrix.Scale(1 / k, 4))


def hook(m, k=1.0):  # crescent hook, eye at the origin, opens to +X
    b = m.m.copy() @ Matrix.Scale(k, 4)
    m.at(b)
    m.box((0, 0, 0), (0.5, 0.42, 0.55), "iron", 0.5, chamfer=0.2)
    m.arc(0.95, 100, -130, 0.62, ("steel", "iron"), 0.42, 9, ((1, 0, 0), (0, 0, 1)), (0.15, 0, -1.15), peak=0.45, lo=0.85, hi=0.6, ends=(0.55, 0))
    m.at(b @ Matrix.Scale(1 / k, 4))


def chain(m):  # floating circle round the die, spearhead and hook on its ends
    P = [V((3.7 * math.cos(math.radians(a)), 3.7 * math.sin(math.radians(a)), 0.5 * math.sin(math.radians(2 * a)))) for a in range(-55, 236, 15)]
    m.chain(P, "steel", 1.15, 0.13, 0.62)
    out = lambda p, up: MOVE(*p) @ (V((p.x, p.y, 0)).normalized() + V((0, 0, up))).to_track_quat("Z", "Y").to_matrix().to_4x4()
    m.at(out(P[-1], 1.1) @ MOVE(0, 0, 0.75))
    fork(m, 1.05)
    m.at(out(P[0], -0.4) @ ROT(180, "X") @ MOVE(0, 0, -0.3))
    hook(m, 1.15)
    m.at(Matrix())


def spear(m):  # forked spear, middle of the shaft at the origin, a length of chain and the hook at its side
    m.at(MOVE(0, 0, 1.9))
    fork(m, 1.15)
    m.at(Matrix())
    m.lathe([(0, 1.1, "iron"), (0.2, 1.1, "coal"), (0.2, -2.5, "iron"), (0.3, -2.5, "steel"), (0.3, -2.95, "steel"), (0, -3.1, "steel")], 6, u=0.5)
    m.lathe([(0.2, 0.75, "steel"), (0.34, 0.7, "steel"), (0.34, 0.35, "steel"), (0.2, 0.3, "steel")], 6, u=0.55)
    m.chain([(0.3, -0.2, 0.5), (0.95, -0.35, 0.0), (1.1, -0.35, -1.0), (0.9, -0.3, -1.7)], "steel", 0.62, 0.08, 0.34)
    m.at(MOVE(0.85, -0.3, -1.95))
    hook(m, 0.62)
    m.at(Matrix())


def cleaver(m):  # notched war cleaver, guard at the origin, blade to +Z, jade edge to +X
    back = [(-0.5, 0.2), (-0.55, 1.1), (-0.32, 1.25), (-0.6, 1.8), (-0.55, 2.4), (-0.28, 2.55), (-0.5, 3.1), (-0.35, 4.6)]
    ridge = [(0.35, 0.2), (0.45, 1.2), (0.5, 2.2), (0.5, 3.2), (0.1, 4.4)]
    m.slab([(x, 0, z) for x, z in back] + [(x, 0, z) for x, z in reversed(ridge)], 0.32, "iron", "steel", 0.42)
    edge = [(0.65, 0.2), (0.95, 1.2), (1.12, 2.3), (1.05, 3.3), (0.6, 4.2), (-0.35, 4.95)]
    m.slab([(x, 0, z) for x, z in ridge[:1] + ridge[1:]] + [(-0.35, 0, 4.6)] + [(x, 0, z) for x, z in reversed(edge)], 0.18, "mint", "jade", 0.6)
    m.box((0.05, 0, 0), (1.7, 0.6, 0.4), "steel", 0.5, chamfer=0.2)
    for i in range(4):
        m.lathe([(0.2, -0.22 - 0.36 * i, "coal"), (0.26, -0.4 - 0.36 * i, "iron"), (0.2, -0.58 - 0.36 * i, "coal")], 6, u=0.5)
    m.lathe([(0, -1.6, "steel"), (0.34, -1.7, "steel"), (0.34, -1.95, "steel"), (0, -2.05, "steel")], 6, u=0.55)


def rod(m, z0, z1, tips):  # one staff section between two heights
    m.lathe([(0, z1, "steel"), (0.34, z1, "steel"), (0.34, z1 - 0.32, "steel"), (0.24, z1 - 0.32, "coal"), (0.24, z0 + 0.32, "steel"), (0.34, z0 + 0.32, "steel"), (0.34, z0, "steel"), (0, z0, "steel")], 6, u=0.52)
    for z, s in tips:
        m.lathe([(0, z + max(0, s) * 0.75, "red"), (0.32, z + (0.15 if s > 0 else 0), "red"), (0.32, z - (0.15 if s < 0 else 0), "crimson"), (0, z + min(0, s) * 0.75, "crimson")], 5, u=0.55)


def staff(m):  # three sections on chains, middle at the origin, strikes with its +Z end; a green crack runs along it
    for y, tips in ((-2.35, ((-0.9, -1),)), (0, ()), (2.35, ((0.9, 1),))):
        m.at(MOVE(0, 0, y) @ ROT(9 * (1 if y > 0 else -1 if y < 0 else 0), "Y"))
        rod(m, -0.9, 0.9, tips)
    m.at(Matrix())
    for s in (-1, 1):
        m.chain([(0, 0, s * 0.85), (s * 0.06, 0, s * 1.6)], "steel", 0.5, 0.07, 0.28)


def wrap(m):  # die bound in two loops of chain
    for z, t in ((-0.6, 9), (0.7, -11)):
        m.at(MOVE(0, 0, z) @ ROT(t, "X") @ ROT(t * 0.8, "Y"))
        m.chain([(3.0 * math.cos(math.tau * j / 14), 3.0 * math.sin(math.tau * j / 14), 0) for j in range(15)], "steel", 1.6, 0.17, 0.8)
    m.at(Matrix())


def links(m):  # burst chain: eight loose links and jade slivers in a ring
    for i in range(8):
        a = 360 * i / 8 + 10 * math.sin(i * 2)
        m.at(ROT(a, "Z") @ MOVE(3.6 + 0.5 * math.sin(i * 2.3), 0, 0.9 * math.sin(i * 1.9)) @ ROT(35 * math.sin(i * 3.1), "Y") @ ROT(50 * i, "X"))
        m.link(1.35, "steel", 0.16, 0.8)
        m.at(ROT(a + 22, "Z") @ MOVE(3.2, 0, 0.4 * math.sin(i * 4)) @ ROT(20 * math.sin(i * 5), "Y"))
        m.ribbon([(-0.9, 0, 0), (0, 0.05, 0), (1.3, 0, 0)], [0, 0.32, 0], (0, 0, 1), 0.25, JADE, 0.7, 1.0)
    m.at(Matrix())


def anchors(m):  # four spiked stakes, chains run to the middle at 2 studs height
    for i in range(4):
        m.at(ROT(45 + 90 * i, "Z") @ MOVE(5.0, 0, 0))
        m.lathe([(0, 2.4, "steel"), (0.5, 0.55, "iron"), (0.95, 0.45, "steel"), (1.0, 0, "iron"), (0, 0, "iron")], 6, u=0.5)
        m.cracks(0.9, 2.0, 5, "mint", 0.22, 0.04, i)
        m.at(ROT(45 + 90 * i, "Z"))
        m.chain([(4.6, 0, 0.7), (3.0, 0, 1.0), (1.1, 0, 2.1)], "steel", 0.95, 0.12, 0.5)
        m.box((0.95, 0, 2.2), (0.35, 0.95, 0.95), "iron", 0.55, chamfer=0.12)
    m.at(Matrix())


def ring(m):  # segmented jade ring on the floor
    for i in range(10):
        m.hoop(3.7, 0.62, 0.22, "mint" if i % 3 else "jade", 3, 36 * i + 4, 36 * i + 32, 0, u=0.62)


def crack(m):  # broken floor: jade cracks and thrown stones
    m.cracks(0.3, 4.6, 10, "mint", 0.45, 0.06, 2)
    for i in range(9):
        a = math.tau * i / 9 + 0.3
        r = 2.3 + 0.9 * math.sin(i * 2.6)
        m.chunk((r * math.cos(a), r * math.sin(a), 0.35 + 0.35 * (i % 3)), 0.42 + 0.2 * (i % 3), "stone", i, 0.4)
    for i in range(8):
        a = math.tau * i / 8
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 1.0, (d * 0.6 + V((0, 0, 1))).normalized(), 0.28, 2.0 + 0.7 * (i % 3), (0, 0, 0), JADE, 4, 0.45)


def slash(m):  # one long flat cut in the front plane, along X
    m.ribbon([(-4.6, 0, -0.45), (-1.5, 0, -0.05), (1.6, 0, 0.12), (4.8, 0, 0.35)], [0, 0.42, 0.5, 0], (0, -1, 0), 0.45, ("white", "mint"), 0.7, 1.0)
    m.ribbon([(-3.2, 0.1, -0.75), (-0.8, 0.1, -0.5), (2.2, 0.1, -0.3)], [0, 0.22, 0], (0, -1, 0), 0.2, JADE, 0.6, 1.0)
    for i, (x, z, a) in enumerate(((-2.4, 0.9, 40), (2.6, 1.1, -35), (3.0, -0.9, 35), (-2.0, -1.4, -40))):
        m.at(MOVE(x, 0, z) @ ROT(a, "Y"))
        m.gem((0, 0, 0), 0.2, 0.55, "stone" if i % 2 else "mint")
    m.at(Matrix())


def ghost(s):  # half of the soul block that is cut off (upper / lower), glass jade with bright edges
    def d(m):
        lo, hi = (0.15, 2.5) if s > 0 else (-2.3, -0.15)
        k = 0.45
        q = [V((x, y, z)) for z in (lo, hi) for x, y in ((-1.2, -1.2), (1.2, -1.2), (1.2, 1.2), (-1.2, 1.2))]
        for p in q[:4] if s > 0 else q[4:]:
            p.z += k * p.x
        for f in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
            c = sum((q[i] for i in f), V()) / 4
            m.lit([q[i] for i in f], "jade", c - V((0, 0, (lo + hi) / 2)), 0.55, 0.3)
        for a, b in ((0, 1), (1, 2), (2, 3), (3, 0), (4, 5), (5, 6), (6, 7), (7, 4), (0, 4), (1, 5), (2, 6), (3, 7)):
            m.tube([q[a], q[b]], [0.09, 0.09], lambda t, k: m.g("mint", 0.95), 4)
    return d


def arsenal(m):  # five weapons lying in a circle round the die, points turned the same way
    for i, (draw, k) in enumerate(((spear, 0.62), (staff, 0.62), (cleaver, 0.68), (spear, 0.62), (cleaver, 0.68))):
        m.place(ROT(-90 + 72 * i, "Z") @ MOVE(4.4, 0, 0) @ ROT(-78, "X") @ Matrix.Scale(k, 4), draw)


PROPS = {"NullChain": chain, "NullSpear": spear, "NullCleaver": cleaver, "NullStaff": staff, "NullWrap": wrap, "NullLinks": links, "NullAnchors": anchors, "NullRing": ring, "NullCrack": crack, "NullSlash": slash,
         "NullGhostA": ghost(1), "NullGhostB": ghost(-1), "NullArsenal": arsenal}
