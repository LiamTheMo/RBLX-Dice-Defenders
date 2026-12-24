"""E01 Umbra: shadow crystal, floor seal, curved shadow blades, jagged half shells, dart, spike ring, coil, vortex, blade ring."""
from .kit import MIRROR, MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))
D = ("purple", "shadow")


def gem(m):
    m.gem((0, 0, 0), 0.62, 1.15, "purple", 4, u=0.42)
    m.gem((0, 0, 0), 0.3, 1.45, "violet", 4, math.pi / 4, u=0.55)


def seal(m):
    m.hoop(3.3, 0.24, 0.14, "violet", 28, u=0.32)
    m.hoop(2.7, 0.12, 0.1, "purple", 24, u=0.45)
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.slab([(0, -4.5, 0.08), (0.42, -3.4, 0.08), (0, -2.5, 0.08), (-0.42, -3.4, 0.08)], 0.18, "violet", "purple", 0.35)
    m.at(ROT(0, "Z"))


def blades(m):  # curved blades out of an ink pool
    m.lathe([(0, 0.08, "void"), (2.9, 0.06, "void"), (3.2, 0, "violet"), (0, 0, "void")], 14, u=0.3)
    for i in range(7):
        a = math.tau * i / 7
        d, s = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        k = 1 if i % 2 else 0.78
        p = [d * 2.2, d * 3.0 * 1.0 + V((0, 0, 1.0)) * k + s * 0.2, d * 3.2 + V((0, 0, 2.2)) * k + s * 0.5, d * 2.7 + V((0, 0, 3.5)) * k + s * 0.9]
        m.ribbon(p, [0.9, 1.15, 0.75, 0], d, 0.45, D, 0.2, 0.9)


def half(f):  # jagged half shell; viewer's left when mirrored
    def d(m):
        b = MIRROR if f else ROT(0, "Z")
        for ring, (z, r) in enumerate(((1.5, 2.0), (0, 2.75), (-1.5, 2.0))):
            for i in range(3):
                a = math.radians(-52 + 52 * i)
                m.at(b @ ROT(math.degrees(a), "Z") @ MOVE(r, 0, z) @ ROT((-28, 0, 28)[ring], "Y"))
                m.slab([(0, -1.15, -0.7), (0, -0.5, -1.05), (0, 1.1, -0.75), (0, 1.2, 0.6), (0, 0.2, 1.1), (0, -1.1, 0.7)], 0.55, "purple" if (i + ring) % 2 else "shadow", "violet", 0.36)
        for i, (y, z) in enumerate(((-1.0, 2.6), (0.6, 2.9), (0, -2.7))):
            m.at(b)
            m.spike((1.6, y, z * 0.75), V((0.6, 0.1 * y, z / 2.4)).normalized(), 0.42, 1.5, rows=D, n=4)
        m.at(ROT(0, "Z"))
    return d


def dart(m):  # front = -Y
    m.at(ROT(90, "X"))
    m.gem((0, 0, 0.6), 0.55, 1.6, "shadow", 4, u=0.6)
    for i in range(4):
        m.at(ROT(90, "X") @ ROT(90 * i, "Z"))
        m.slab([(0.1, 0, 0.6), (1.1, 0, -0.9), (0.35, 0, -0.5), (0.1, 0, -1.6)], 0.16, "violet", "purple", 0.45)
    m.at(ROT(0, "Z"))


def spikes(m):
    m.hoop(3.7, 0.3, 0.14, "violet", 18, u=0.35, wob=lambda i: 1.12 if i % 2 else 0.94)
    for i in range(16):
        a = math.tau * i / 16
        r = 2.95 + 0.45 * (i % 2)
        k = (3.6, 1.7, 2.7, 2.0)[i % 4]
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * r, (d * 0.22 + V((0, 0, 1))).normalized(), 0.42, k, rows=("shadow", "purple", "violet"), n=4, lo=0.15)


def coil(m):
    for q in (0, 180):
        path, ws = [], []
        for i in range(15):
            t = i / 14
            a = math.radians(q + 400 * t)
            r = 2.9 - 0.3 * t
            path.append((r * math.cos(a), r * math.sin(a), 4.4 * t))
            ws.append(0 if i in (0, 14) else 0.95 * math.sin(math.pi * t) ** 0.5)
        m.ribbon(path, ws, (0, 0, 1), 0.14, ("violet", "purple"), 0.2, 0.9)
    for i in range(6):
        a = math.tau * i / 6
        m.gem((3.2 * math.cos(a), 3.2 * math.sin(a), 1.2 + (i * 1.7) % 3), 0.2, 0.5, "purple")


def vortex(m):  # floor spiral with shards
    for i in range(8):
        m.at(ROT(45 * i, "Z"))
        m.arc(4.4, 0, 105, 1.35, ("violet", "purple") if i % 2 else D, 0.2, 9, FLAT, (0, 0, 0.05 + 0.04 * (i % 2)), grow=-3.1, peak=0.3, lo=0.05, hi=0.8)
    for i in range(9):
        a = math.tau * i / 9
        m.at(ROT(math.degrees(a), "Z") @ MOVE(3.9 + 0.7 * (i % 2), 0, 0.9 + 0.5 * (i % 3)) @ ROT(75, "Y"))
        m.gem((0, 0, 0), 0.4, 1.1, "shadow", 4, u=0.6)
    m.at(ROT(0, "Z"))


def ring(m):  # four winged blades on an orbit
    for t in (0, 14):
        m.at(ROT(t, "X") @ ROT(t, "Y"))
        m.loop(3.3 + 0.02 * t, 0.07, "violet", 28, 0.6)
    for i in range(5):
        m.at(ROT(72 * i, "Z") @ MOVE(3.3, 0, 0))
        m.slab([(0, -1.7, 0), (0.75, 0.2, 0), (0.2, -0.05, 0), (0, 1.0, 0), (-0.2, -0.05, 0), (-0.75, 0.2, 0)], 0.42, "shadow", "violet", 0.55)
    m.at(ROT(0, "Z"))


PROPS = {"UmbGem": gem, "UmbSeal": seal, "UmbBlades": blades, "UmbHalfL": half(1), "UmbHalfR": half(0), "UmbDart": dart, "UmbSpikes": spikes, "UmbCoil": coil, "UmbVortex": vortex, "UmbRing": ring}
