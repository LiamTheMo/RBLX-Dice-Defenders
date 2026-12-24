"""E03 Rimelord: ice crown, crystal, crystal burst, half shells, lance, spike field, snowflake, ice prison, frost wave."""
from .kit import MIRROR, MOVE, ROT, V, math

R = ("ice", "aqua")


def xtal(m, c, d, r, h, row="ice", u=0.5, n=5):  # crystal column with a pointed end
    d = V(d).normalized()
    q = V((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
    b = m.m.copy()
    m.at(b @ MOVE(*c) @ q)
    m.lathe([(0, h, row), (r, h * 0.72, row), (r * 0.72, 0, row), (0, 0, row)], n, turn=0.4, u=u, k=0.5)
    m.at(b)


def crown(m):
    m.lathe([(1.35, 0.55, "ice"), (1.5, 0.4, "aqua"), (1.45, 0, "aqua"), (1.2, 0, "ice"), (1.2, 0.55, "ice")], 10, u=0.5)
    for i in range(8):
        a = math.tau * i / 8
        k = 1.7 if i % 2 == 0 else 1.0
        xtal(m, (1.32 * math.cos(a), 1.32 * math.sin(a), 0.4), (0.2 * math.cos(a), 0.2 * math.sin(a), 1), 0.3, k, "ice", 0.55)
        m.gem((1.5 * math.cos(a), 1.5 * math.sin(a), 0.28), 0.16, 0.24, "white")


def crystal(m):
    m.gem((0, 0, 0), 0.42, 1.0, "ice", 5, u=0.5)


def burst(m):
    for i in range(11):
        a = math.tau * i / 11
        t = 0.75 if i % 2 else 0.45
        k = (3.4, 2.2, 2.9)[i % 3]
        xtal(m, (2.3 * math.cos(a), 2.3 * math.sin(a), -0.2), (t * math.cos(a), t * math.sin(a), 1), 0.55 - 0.1 * (i % 2), k, "ice" if i % 2 else "aqua", 0.5)
    m.cracks(2.6, 4.3, 9, "ice", 0.3, 0.05)


def half(f):
    def d(m):
        b = MIRROR if f else ROT(0, "Z")
        m.at(b)
        for j in range(4):
            a0, a1 = math.radians(-75 + 37.5 * j), math.radians(-37.5 + 37.5 * j)
            for i in range(4):
                p0, p1 = math.radians(-70 + 35 * i), math.radians(-35 + 35 * i)
                f3 = lambda a, p, r=2.9: V((r * math.cos(a) * math.cos(p), r * math.sin(p), r * math.sin(a)))
                m.slab([f3(a0, p0), f3(a0, p1), f3(a1, p1), f3(a1, p0)], 0.34, "ice" if (i + j) % 2 else "aqua", "white", 0.42 + 0.08 * ((i * 3 + j) % 3))
        m.at(ROT(0, "Z"))
    return d


def lance(m):  # front = -Y
    m.at(ROT(90, "X"))
    m.gem((0, 0, 0.4), 0.42, 2.0, "ice", 5, u=0.55)
    for i in range(5):
        m.at(ROT(90, "X") @ ROT(72 * i, "Z"))
        m.slab([(0.1, 0, 0.5), (0.75, 0, -1.0), (0.15, 0, -2.2)], 0.2, "ice" if i % 2 else "aqua", None, 0.5)
    m.at(ROT(0, "Z"))


def field(m):  # patch of standing spikes, 9 x 7
    for i in range(17):
        a = 2.4 * i
        r = 0.95 * math.sqrt(i + 0.4)
        k = 3.2 - 0.12 * i + 0.7 * math.sin(i * 2.1)
        xtal(m, (1.15 * r * math.cos(a), 0.9 * r * math.sin(a), -0.1), (0.14 * math.cos(a), 0.14 * math.sin(a), 1), 0.46 - 0.01 * i, k, "ice" if i % 3 else "aqua", 0.5, 4)
    m.cracks(1.2, 4.6, 8, "ice", 0.3, 0.05, 2)


def flake(m, z=0.08):  # floor snowflake
    def arm(i):
        m.box((1.9, 0, z), (3.8, 0.26, 0.16), "ice", 0.4)
        for x, L in ((1.5, 0.9), (2.5, 1.0), (3.3, 0.6)):
            for s in (-1, 1):
                m.ribbon([(x, 0, z), (x + L * 0.65, s * L * 0.75, z)], [0.24, 0.2], (0, 0, 1), 0.7, ("ice", "white"), 0.6, 0.8)
    m.around(6, arm)
    m.gem((0, 0, z), 0.5, 0.2, "white", 6)


def prison(m):  # ice block round an enemy
    for i in range(6):
        a = math.tau * i / 6
        xtal(m, (1.0 * math.cos(a), 1.0 * math.sin(a), -0.1), (0.16 * math.cos(a), 0.16 * math.sin(a), 1), 0.72, 3.7 if i % 2 else 2.8, "ice" if i % 2 else "aqua", 0.5)
    for i in range(9):
        a = math.tau * (i + 0.5) / 9
        xtal(m, (1.7 * math.cos(a), 1.7 * math.sin(a), -0.1), (0.7 * math.cos(a), 0.7 * math.sin(a), 1), 0.3, 1.3 + 0.4 * (i % 2), "ice", 0.55, 4)


def wave(m):  # broken frost ring
    for j, (r, h, n) in enumerate(((4.3, 1.5, 18), (3.2, 0.8, 14))):
        for i in range(n):
            a = math.tau * i / n
            xtal(m, (r * math.cos(a), r * math.sin(a), -0.1), (0.9 * math.cos(a), 0.9 * math.sin(a), 1), 0.44, h * (1 if i % 2 else 0.65), "ice" if i % 2 else "aqua", 0.5, 4)
    m.hoop(2.4, 0.16, 0.12, "ice", 24, u=0.4)


PROPS = {"RimCrown": crown, "RimCrystal": crystal, "RimBurst": burst, "RimHalfL": half(1), "RimHalfR": half(0), "RimLance": lance, "RimField": field, "RimFlake": flake, "RimPrison": prison, "RimWave": wave}
