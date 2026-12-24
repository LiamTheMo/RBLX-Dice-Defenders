"""R14 Duskveil: two drifting veils, crescent moon with gems, dusk orb, curtain ring, night dome."""
from .kit import MIRROR, MOVE, ROT, V, math

VL = ("violet", "purple")


def veil(m):  # cloth from the origin outwards and down (+X)
    P = [(0, 0, 0), (0.9, -0.2, 0.25), (1.9, 0.1, 0.0), (2.6, -0.1, -0.9), (2.9, 0.1, -2.0), (3.1, 0, -3.1)]
    for y, k, r in ((0, 1.0, VL), (-0.28, 0.55, ("lilac", "violet"))):
        m.ribbon([(x, q + y, z) for x, q, z in P], [0.25 * k, 0.8 * k, 1.35 * k, 1.6 * k, 1.75 * k, 1.5 * k], (0.35, -1, 0), 0.22, r, 0.85, 0.4)
    for x in (2.5, 3.1, 3.7):
        m.gem((x, 0, -3.5 - 0.2 * (x > 3)), 0.14, 0.38, "lilac")


def veilL(m):
    m.at(MIRROR)
    veil(m)


def moon(m):
    m.arc(0.85, 50, 310, 0.75, ("lilac", "violet"), 0.35, 12, lo=0.8, hi=0.9)
    for x, z, h in ((-1.7, 0.4, 0.45), (1.6, 0.6, 0.4), (1.2, -0.9, 0.3), (-1.4, -0.8, 0.3)):
        m.gem((x, 0, z), 0.14, h, "lilac")


def orb(m):  # to -Y
    m.orb((0, -0.6, 0), 0.9, "violet", 1, u=0.55)
    for a in (90, 210, 330):
        t = math.radians(a)
        d = V((math.cos(t), 0, math.sin(t)))
        m.ribbon([d * 0.6 + V((0, -0.8, 0)), d * 0.7 + V((0, 0.8, 0)), d * 0.2 + V((0, 2.8, 0))], [0.5, 0.8, 0], d, 0.2, VL, 0.9, 0.4)


def curtain(m, r=2.4, h=3.6, n=14, gap=2):  # pleated cylinder, open to the viewer
    for i in range(n - gap):
        a, b = [math.radians(-90 + 360 / n * (i + j + gap / 2)) for j in (0, 1)]
        c = (a + b) / 2
        P = lambda q, t, z: V((q * math.cos(t), q * math.sin(t), z))
        o = P(1, c, 0)
        for q0, t0, q1, t1, u in ((r, a, r * 1.16, c, 0.5), (r * 1.16, c, r, b, 0.32)):
            for s in (0.05, -0.05):
                m.lit([P(q0 * 0.93 + s, t0, h), P(q1 * 0.93 + s, t1, h), P(q1 + s, t1, 0.15), P(q0 + s, t0, 0.15)], "purple" if s < 0 else "violet", o * s, u)
    m.hoop(r * 1.1, 0.34, 0.2, "lilac", n, -90 + 360 / n, 270 - 360 / n, z=h - 0.05, u=0.35)
    m.hoop(r * 1.35, 0.2, 0.14, "violet", 26, z=0.02, u=0.38)


def dome(m):
    m.hoop(4.6, 0.3, 0.16, "violet", 30, z=0.02, u=0.38)
    m.hoop(3.9, 0.12, 0.12, "purple", 26, z=0.02, u=0.5)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        d = V((math.cos(a), math.sin(a), 0))
        P = [d * (4.3 * math.cos(math.radians(t))) + V((0, 0, 4.3 * math.sin(math.radians(t)))) for t in (6, 25, 45, 65, 88)]
        m.ribbon(P, [0, 0.75, 1.05, 0.85, 0.35], d + V((0, 0, 0.6)), 0.14, VL, 0.35, 0.95)
        m.gem(tuple(P[0] + V((0, 0, 0.1))), 0.16, 0.45, "lilac")
    m.at(MOVE(0, 0, 5.2))
    moon(m)
    m.at(ROT(0, "Z"))


PROPS = {"DskVeilR": veil, "DskVeilL": veilL, "DskMoon": moon, "DskOrb": orb, "DskCurtain": curtain, "DskDome": dome}
