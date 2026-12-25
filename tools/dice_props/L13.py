"""L13 Reefmaw: toothy round fish, water ring with coral, scallop shell, splash crown, snapping jaws, curling wave, shoal ring, sand-rimmed lagoon, the giant maw in two halves."""
from .kit import MOVE, ROT, V, Matrix, math

SEA = ("teal", "sea")
FOAM = ("white", "teal")


def fish(m, base=None, tooth=5, fine=True):  # round fish, open mouth to -Y, about 3.6 long
    B = base or Matrix()
    m.at(B)
    n = 8 if fine else 6
    up = lambda t, k: m.g("sea", 0.25 + 0.55 * abs(math.sin((k + 1.2) * math.pi / n)) + 0.1 * t)
    m.tube([(0, 1.75, 0.05), (0, 1.0, 0.12), (0, 0.1, 0.25), (0, -0.75, 0.55), (0, -1.3, 0.72)], [0.22, 0.78, 1.08, 0.86, 0.4], up, n)
    m.tube([(0, 0.7, -0.45), (0, -0.3, -0.78), (0, -1.1, -0.82), (0, -1.35, -0.72)], [0.55, 0.74, 0.55, 0.25], lambda t, k: m.g("paper", 0.35 + 0.08 * k), n)
    m.orb((0, -0.35, -0.12), 0.72, "coral", 0, (0.95, 1, 0.75), 0.25, 0.15)
    for i in range(tooth):
        x = -0.6 + 1.2 * i / (tooth - 1)
        y = -1.25 + 0.75 * x * x
        m.spike((x, y, 0.32), (0, -0.12, -1), 0.17, 0.62, (0, 0, 0), ("white", "bone"), 4, 0.6)
        if i < tooth - 1:
            m.spike((x + 0.14, y + 0.1, -0.62), (0, -0.12, 1), 0.15, 0.52, (0, 0, 0), ("white", "bone"), 4, 0.6)
    for s in (-1, 1):
        m.orb((s * 0.62, -0.72, 0.92), 0.27, "white", 0, u=0.65, k=0.25)
        m.gem((s * 0.72, -0.88, 0.95), 0.12, 0.15, "navy", u=0.3)
        m.ribbon([(s * 0.85, 0.1, -0.05), (s * 1.4, 0.5, -0.15), (s * 1.75, 1.05, -0.05)], [0.6, 0.75, 0.2], (s * 0.3, 0, 1), 0.16, ("coral", "coral"), 0.9, 0.45)
    m.ribbon([(0, 0.7, 0.75), (0, 0.45, 1.45), (0, 1.0, 1.95)], [1.5, 0.95, 0.1], (1, 0, 0), 0.2, ("coral", "coral"), 0.45, 0.95)
    for s in (-1, 1):
        m.ribbon([(0, 1.6, 0.05), (0, 2.1, s * 0.6), (0, 2.75, s * 1.15)], [0.3, 0.72, 0.1], (1, 0, 0), 0.18, ("coral", "coral"), 0.5, 0.95)
    m.at(Matrix())


def coral(m, h=1.8):  # small branch, foot at the current matrix
    for p, r in ((((0, 0, 0), (0.05, 0, 0.5 * h), (-0.1, 0, h)), 0.2), (((0.03, 0, 0.35 * h), (0.5, 0.05, 0.6 * h), (0.55, 0.05, 0.95 * h)), 0.16), (((0, 0, 0.5 * h), (-0.45, -0.1, 0.72 * h), (-0.5, -0.1, 1.05 * h)), 0.14)):
        m.tube(p, [r, r * 0.9, r * 0.7], lambda t, k: m.g("coral", 0.4 + 0.12 * k + 0.2 * t), 5)


def swirl(m, r, z, n=4, w=0.8):  # foam arcs on water
    for i in range(n):
        a = 360 * i / n
        m.arc(r, a, a + 62, w, FOAM, 0.16, 6, ((1, 0, 0), (0, 1, 0)), c=(0, 0, z))


def water(m):  # flat ring of water with foam, two coral branches at its foot
    m.hoop(4.2, 1.5, 0.2, "teal", 30, u=0.5, wob=lambda i: 1 + 0.035 * math.sin(i * 1.7))
    swirl(m, 3.55, 0.24, 5, 0.5)
    for a, h in ((205, 1.9), (330, 1.5)):
        m.at(ROT(a, "Z") @ MOVE(3.9, 0, 0.05) @ ROT(-a, "Z"))
        coral(m, h)
    m.at(Matrix())


def shell(m):  # open scallop, foot at the origin; upper half stands behind
    for lid in (0, 1):
        m.at(MOVE(0, 0.6, 0.35) @ (ROT(74, "X") if lid else ROT(-6, "X")) @ MOVE(0, 0 if lid else -0.4, 0))
        s = 1 if lid else -1
        for i in range(7):
            a = math.radians(-66 + 22 * i)
            d = V((math.sin(a), s * math.cos(a), 0))
            L = 4.0 - 0.09 * (i - 3) ** 2
            m.ribbon([d * 0.3, d * 1.5 + V((0, 0, -0.45)), d * 3.0 + V((0, 0, -0.35)), d * L + V((0, 0, 0.25))], [0.3, 0.85, 1.35, 0.9], (0, 0, 1), 0.34, ("coral", "pink") if i % 2 else ("coral", "coral"), 0.35, 0.95)
    m.at(Matrix())
    for i in range(7):
        a = math.tau * i / 7
        m.chunk((3.3 * math.cos(a), 2.6 * math.sin(a) - 0.6, 0.2), 0.5, "sea", i, 0.45)


def splash(m):  # crown of water, foot at the origin
    m.hoop(2.8, 1.1, 0.4, "teal", 24, u=0.5)
    for i in range(10):
        a = math.tau * i / 10
        c, s = math.cos(a), math.sin(a)
        h = 2.4 + 1.1 * (i % 2)
        m.ribbon([(1.9 * c, 1.9 * s, 0), (2.4 * c, 2.4 * s, 0.55 * h), (3.1 * c, 3.1 * s, 0.95 * h), (3.7 * c, 3.7 * s, 0.9 * h)], [1.25, 1.2, 0.85, 0], (c, s, 0.6), 0.35, FOAM if i % 2 else SEA, 0.4, 1.0)
        if i % 2:
            m.gem((3.5 * c, 3.5 * s, h + 0.7), 0.24, 0.42, "teal", u=0.65)


def torpedo(m):  # fish on its way to -Y, water ribbons behind
    fish(m)
    for i in range(4):
        a = math.tau * i / 4 + 0.6
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(0.9 * c, 0.6, 0.9 * s), (1.1 * c, 2.2, 1.0 * s), (0.6 * c, 4.0, 0.7 * s), (0.2 * c, 6.0 + (i % 2), 0.1)], [0, 0.75, 0.6, 0], (c, 0, s), 0.3, FOAM if i % 2 else SEA, 0.95, 0.35)


def half(side):  # one half of a round biting maw, hinge line along Y at the origin, opens upwards; side 1 = +x
    def d(m):
        prof = [(0.5, 0.0), (2.5, 0.7), (3.5, 2.2), (3.6, 3.9), (3.0, 5.0)]  # outside (radius, height)
        inn = [(0.3, 0.6), (1.9, 1.3), (2.7, 2.5), (2.8, 3.9), (2.75, 4.85)]
        N = 8
        A = [math.radians(-90 + 180 * i / N) * side + (0 if side > 0 else math.pi) for i in range(N + 1)]
        if side < 0:
            A = [math.radians(90 + 180 * i / N) for i in range(N + 1)]
        D = [V((math.cos(a), math.sin(a), 0)) for a in A]
        P = lambda q, r, z: q * r + V((0, 0, z))
        for i in range(N):
            a, b = D[i], D[i + 1]
            mid = (a + b) / 2
            for (r0, z0), (r1, z1), row in zip(prof, prof[1:], ("sea", "sea", "teal", "coral")):
                m.lit([P(a, r0, z0), P(b, r0, z0), P(b, r1, z1), P(a, r1, z1)], row, mid + V((0, 0, -0.3)), 0.55)
            for (r0, z0), (r1, z1) in zip(inn, inn[1:]):
                m.lit([P(a, r0, z0), P(b, r0, z0), P(b, r1, z1), P(a, r1, z1)], "coral", -mid + V((0, 0, 0.6)), 0.32, 0.2)
            m.lit([P(a, 3.0, 5.0), P(b, 3.0, 5.0), P(b, 2.75, 4.85), P(a, 2.75, 4.85)], "coral", (0, 0, 1), 0.75)
            m.lit([P(a, 0.5, 0), P(b, 0.5, 0), P(b, 0.3, 0.6), P(a, 0.3, 0.6)], "coral", -mid, 0.3)
        for e in (0, N):
            q, o = D[e], V((-side, 0, 0))
            for (a0, a1), (b0, b1) in zip(zip(prof, prof[1:]), zip(inn, inn[1:])):
                m.lit([P(q, *a0), P(q, *a1), P(q, *b1), P(q, *b0)], "coral", o, 0.5)
        for i in range(N):  # teeth lean inwards
            q = (D[i] + D[i + 1]).normalized()
            t = 1.7 if i % 2 else 1.3
            m.spike(P(q, 2.85, 4.75), (V((0, 0, 1)) - q * 0.35).normalized(), 0.42, t, (0, 0, 0), ("white", "bone"), 4, 0.55)
        for a in (-58, 58):  # eyes
            q = V((side * math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
            m.orb(P(q, 3.75, 3.3), 0.55, "white", 0, u=0.65, k=0.25)
            m.gem(P(q, 4.15, 3.4), 0.24, 0.3, "navy", u=0.3)
        for z, L in ((1.4, 1.5), (3.0, 1.9)):  # side fins
            m.ribbon([V((side * 3.1, 0, z)), V((side * (3.4 + L * 0.6), 0.1, z + 0.5)), V((side * (3.5 + L), 0.1, z + 1.3))], [1.3, 1.1, 0], (0, 0, 1), 0.25, ("coral", "coral"), 0.45, 0.95)
    return d


def wave(m):  # curling wave rolling to -Y, foot at the origin, 9 wide
    for i in range(9):
        x = -4.2 + 1.05 * i
        k = 1 - 0.32 * abs(i - 4) / 4
        h = 4.2 * k
        path = [(x, 2.4, 0), (x, 1.2, 0.42 * h), (x, 0.5, 0.8 * h), (x, -0.5, h), (x, -1.6, 0.9 * h), (x, -1.9, 0.62 * h)]
        m.ribbon(path, [1.2, 1.2, 1.2, 1.15, 1.0, 0], (0, -1, 0), 0.75, SEA if i % 2 else ("teal", "teal"), 0.15, 0.85, side=(1, 0, 0))
        m.chunk((x, -1.25 - 0.2 * (i % 2), 0.98 * h), 0.55 + 0.12 * (i % 3), "paper", i, 0.62)
    for i in range(5):
        x = -3.4 + 1.7 * i
        m.ribbon([(x, 1.4, 0.15), (x * 1.05, -0.8, 0.2), (x * 1.15, -3.2, 0.12)], [0.4, 1.0, 0], (0, 0, 1), 0.3, FOAM, 0.4, 1.0)


def shoal(m):  # six fish in a ring with coral ribbons between them
    for i in range(6):
        a = 60 * i
        fish(m, ROT(a, "Z") @ MOVE(4.0, 0, 0.3 * math.sin(i * 2.1)) @ Matrix.Scale(0.5, 4), 4, False)
        m.arc(4.0, a + 24, a + 46, 0.45, ("coral", "pink"), 0.2, 4, ((1, 0, 0), (0, 1, 0)), lo=0.9, hi=0.4)


def lagoon(m):  # shallow round lagoon, 15 across, sand rim
    m.lathe([(0, 0.12, "teal"), (3.6, 0.12, "teal"), (6.6, 0.1, "sea"), (6.7, 0, "sea"), (0, -0.02, "sea")], 22, u=0.52, k=0.2)
    m.hoop(7.5, 1.1, 0.42, "bone", 26, u=0.62, wob=lambda i: 1 + 0.045 * math.sin(i * 2.1))
    swirl(m, 2.2, 0.18, 3, 0.55)
    swirl(m, 4.9, 0.18, 5, 0.6)
    for i, (a, r) in enumerate(((20, 3.4), (145, 4.2), (255, 2.8), (310, 5.2))):  # fins cut through the water
        m.at(ROT(a, "Z") @ MOVE(r, 0, 0.1))
        m.ribbon([(0, 0.4, 0), (0, 0.2, 0.75), (0, 0.75, 1.5)], [1.3, 0.8, 0], (1, 0, 0), 0.25, ("sea", "sea"), 0.35, 0.8)
    for a, h in ((60, 2.4), (100, 1.8), (200, 2.2), (345, 2.0)):
        m.at(ROT(a, "Z") @ MOVE(7.0, 0, 0.3) @ ROT(-a, "Z"))
        coral(m, h)
    for i, a in enumerate((40, 170, 235, 290)):
        m.at(ROT(a, "Z") @ MOVE(6.9, 0, 0.35))
        m.chunk((0, 0, 0), 0.75, "sea", i, 0.45)
    m.at(Matrix())


PROPS = {"ReefFish": fish, "ReefWater": water, "ReefShell": shell, "ReefSplash": splash, "ReefShot": torpedo, "ReefMawL": half(1), "ReefMawR": half(-1), "ReefWave": wave, "ReefShoal": shoal, "ReefLagoon": lagoon}
