"""S05 Soulbound: white katanas with violet ribbons, silver vow ring with gold studs, the veiled ghost queen and her claws, glass die copy, field of swords, white-violet beam."""
from .kit import CIRC, MOVE, ROT, V, Matrix, math

GHOST = ("white", "lilac")
VEIL = ("lilac", "violet")


def blade(m, L=4.4, ribbons=True):  # guard at the origin, blade along +Z, curved to +X
    m.ribbon([(0, 0, 0.1), (0.03, 0, L * 0.35), (0.16, 0, L * 0.72), (0.42, 0, L)], [0.42, 0.42, 0.38, 0], (0, -1, 0), 0.5, ("white", "lilac"), 0.75, 1.0)
    m.lathe([(0, 0.13, "gold"), (0.52, 0.09, "gold"), (0.52, -0.09, "brass"), (0, -0.13, "gold")], 8, u=0.6)
    for i in range(4):  # wrapped grip
        m.lathe([(0.12, -0.12 - 0.34 * i, "violet"), (0.2, -0.29 - 0.34 * i, "white"), (0.12, -0.46 - 0.34 * i, "violet")], 4, u=0.55)
    m.gem((0, 0, -1.62), 0.24, 0.24, "gold", u=0.6)
    if ribbons:
        for s, y in ((-1, 0.1), (1, -0.1)):
            m.ribbon([(0, y, -1.6), (s * 0.25, y, -2.3), (s * 0.05 - 0.2, y, -3.0), (s * 0.7, y, -3.8)], [0.12, 0.5, 0.42, 0.55], (0, -1, 0), 0.12, VEIL, 0.95, 0.5)


def ring(m, r, a0=0.0, a1=360.0, studs=4, z=0.0, big=1.0):  # silver ring on the floor plane, gold studs along it
    m.hoop(r, 0.55, 0.3, "steel", 32 if a1 - a0 > 359 else 14, a0, a1, z, u=0.66)
    base = m.m.copy()
    n = studs if a1 - a0 > 359 else studs - 1
    for i in range(studs):
        a = a0 + (a1 - a0) * i / n
        m.at(base @ ROT(a, "Z") @ MOVE(r - 0.27, 0, z + 0.1) @ ROT(90, "Y"))
        k = big if i % 2 == 0 else 0.7 * big
        m.gem((0, 0, 0), 0.34 * k, 0.8 * k, "gold", u=0.62)
    m.at(base)


def halo(m):
    ring(m, 3.7, 0, 360, 8, big=1.15)


def half(s):  # half of the ring, standing in the front plane, cut ends sharpened to white
    def d(m):
        m.at(ROT(90, "X"))
        ring(m, 3.7, 100 if s < 0 else -80, 260 if s < 0 else 80, 3, big=1.1)
        for a in (100, 260) if s < 0 else (-80, 80):
            m.at(ROT(90, "X") @ ROT(a, "Z") @ MOVE(3.42, 0, 0.1) @ ROT(90 * (1 if a in (260, 80) else -1), "X"))
            m.gem((0, 0, -0.1), 0.3, 0.9, "white", u=0.7)
        m.at(Matrix())
    return d


def floor(m):  # four-pointed star line under the die
    m.hoop(3.3, 0.2, 0.12, "violet", 32, u=0.75)
    for i in range(4):
        m.at(ROT(90 * i - 90, "Z") @ MOVE(3.2, 0, 0))
        m.slab([(1.9, 0, 0.08), (0.2, 0.36, 0.08), (-0.9, 0, 0.08), (0.2, -0.36, 0.08)], 0.14, "violet", None, 0.8)
        m.slab([(1.0, 0, 0.17), (0.1, 0.15, 0.17), (-0.5, 0, 0.17), (0.1, -0.15, 0.17)], 0.1, "white", None, 0.7)
    m.at(Matrix())


def talon(m, base, k=1.0, curl=16, rows=GHOST):  # long clawed hand: wrist at the origin, fingers along +Z, palm to -Y
    L = lambda t, i: m.g(rows[0] if i % 2 else rows[1], 0.55 + 0.45 * t)
    S = Matrix.Scale(k, 4)
    m.at(base @ S)
    m.tube([(0, 0, -0.5), (0, 0, 0.1), (0, -0.05, 0.9), (0, -0.1, 1.35)], [0.3, 0.42, 0.72, 0.55], L, 6)
    for i, (x, tilt, ln) in enumerate(((-0.55, -20, 0.95), (-0.2, -6, 1.12), (0.2, 7, 1.08), (0.55, 22, 0.9))):
        q, pts = MOVE(x, -0.08, 1.05) @ ROT(tilt, "Y"), []
        for j in range(4):
            pts.append(q @ V((0, 0, 0)))
            q = q @ ROT(curl * (0.6 + 0.5 * j), "X") @ MOVE(0, 0, (0.95, 0.85, 1.0, 0)[j] * ln)
        m.tube(pts, [0.27, 0.23, 0.2, 0], L, 5)
    m.tube([(-0.5, -0.05, 0.35), (-1.05, -0.25, 0.8), (-1.2, -0.6, 1.4), (-0.95, -1.0, 2.0)], [0.27, 0.23, 0.18, 0], L, 5)
    m.at(Matrix())


def queen(m):  # veiled ghost, foot at the origin, about 9.5 tall
    for i in range(9):  # dress of long folds
        a = math.tau * i / 9
        c, s = math.cos(a), math.sin(a) * 0.75
        m.ribbon([(1.9 * c, 1.7 * s, 0), (1.2 * c, 1.0 * s, 2.2), (0.55 * c, 0.5 * s, 4.4), (0.4 * c, 0.3 * s, 5.6)], [0, 1.1, 0.75, 0.3], (c, s, 0), 0.35, VEIL if i % 2 else GHOST, 0.25, 0.95)
    m.plate([(-0.75, 5.95), (0.75, 5.95), (0.5, 4.9), (0, 3.6), (-0.5, 4.9)], 0.9, "lilac", 0.35, "white", 0.6)
    m.tube([(0, 0, 5.8), (0, 0, 6.5)], [0.3, 0.24], lambda t, k: m.g("lilac", 0.6), 6)
    m.orb((0, -0.12, 7.15), 0.74, "white", 1, (0.82, 0.8, 1.2), 0.78, 0.25)  # blank mask
    for i in range(7):  # hair falling from the crown, open at the front
        a = math.radians(-20 + 220 * i / 6)
        c, s = math.cos(a), math.sin(a)
        out = 1.7 if i in (0, 6) else 1.25
        m.ribbon([(0.35 * c, 0.3 * s, 7.95), (0.85 * c, 0.75 * s, 7.2), (1.05 * c, 0.85 * s, 5.9), (out * c, 1.1 * s - 0.1, 4.2)], [0.5, 0.75, 0.7, 0], (c, s, 0), 0.25, VEIL if i % 2 else GHOST, 0.95, 0.45)
    m.at(MOVE(0, -0.05, 7.95))
    m.lathe([(0.8, 0.14, "steel"), (0.98, 0.1, "steel"), (0.94, -0.14, "steel"), (0.78, -0.12, "steel"), (0.8, 0.14, "steel")], 12, u=0.62)
    for i in range(10):
        a = math.tau * i / 10 - math.pi / 2
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 0.86 + V((0, 0, 0.05)), (d * 0.45 + V((0, 0, 1))).normalized(), 0.17, 1.15 if i == 0 else 0.8, (0, 0, 0), ("gold", "brass") if i % 2 == 0 else ("steel", "white"), 4, 0.5)
    m.at(Matrix())
    for s in (-1, 1):
        m.tube([(s * 0.5, 0, 5.7), (s * 1.7, 0.1, 5.75), (s * 2.9, -0.5, 5.0), (s * 3.3, -1.3, 4.1)], [0.3, 0.32, 0.27, 0.25], lambda t, k: m.g("white" if k % 2 else "lilac", 0.6 + 0.3 * t), 6)
        talon(m, MOVE(s * 3.35, -1.4, 3.95) @ ROT(s * -14, "Y") @ ROT(158, "X") @ (Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else Matrix()), 0.82, 14)
        m.ribbon([(s * 0.7, 0.2, 6.0), (s * 2.6, 0.5, 6.7), (s * 4.4, 0.3, 5.6), (s * 5.0, 0.0, 3.6), (s * 4.3, -0.2, 1.6)], [0.3, 0.85, 1.0, 0.8, 0], (0, -1, 0), 0.25, VEIL, 0.9, 0.35)
        m.ribbon([(s * 1.4, 0.6, 5.6), (s * 3.3, 0.9, 7.6), (s * 3.0, 0.9, 8.6), (s * 4.1, 0.9, 9.8)], [0, 0.65, 0.6, 0], (0, -1, 0), 0.2, ("violet", "purple"), 0.4, 0.9)


def claw(m):  # her giant hand reaching to -Y, forearm of veils behind
    talon(m, ROT(98, "X") @ MOVE(0, 0, 0.2), 1.75, 15)
    for i, (x, z, L) in enumerate(((0.0, 0.1, 6.0), (0.7, 0.5, 4.8), (-0.75, 0.35, 5.2))):
        m.ribbon([(x * 0.4, 0.6, z), (x, 2.2, z + 0.5), (x * 1.8, 4.0, z + 0.1), (x * 2.6, L, z + 1.0)], [1.0, 1.35 - 0.3 * i, 0.9, 0], (0, 0, 1), 0.5, GHOST if i == 0 else VEIL, 0.9, 0.4)


def slash(m):  # three claw cuts in the front plane
    for i, (o, L) in enumerate(((-1.0, 2.6), (0, 3.3), (1.0, 2.7))):
        d, n = V((0.77, 0, -0.64)), V((0.64, 0, 0.77))
        c = n * o + V((0, -0.1 * i, 0))
        m.ribbon([c - d * L, c - d * L * 0.3 + n * 0.22, c + d * L * 0.4 + n * 0.2, c + d * L], [0, 0.55, 0.5, 0], (0, -1, 0), 0.4, ("white", "violet"), 0.75, 1.0)


def glass(m):  # copy of a die in violet glass
    m.box((0, 0, 0), (3.5, 3.5, 3.5), "violet", 0.55, 0.3)
    e = 1.72
    for a in range(3):
        for s in (-1, 1):
            for t in (-1, 1):
                p, z = [0, 0, 0], [0.26, 0.26, 0.26]
                p[(a + 1) % 3], p[(a + 2) % 3], z[a] = s * e, t * e, 3.7
                m.box(tuple(p), tuple(z), "white", 0.7)
    for q, dots in ((ROT(90, "X"), ((-0.8, 0.8), (0, 0), (0.8, -0.8))), (ROT(90, "X") @ ROT(180, "Y"), ((-0.8, 0.8), (0.8, -0.8))), (ROT(90, "Y"), ((-0.8, 0.8), (0.8, 0.8), (-0.8, -0.8), (0.8, -0.8), (0, 0))), (Matrix(), ((0, 0),))):
        for x, y in dots:
            m.at(q @ MOVE(x, y, 1.78))
            m.lathe([(0, 0.1, "white"), (0.36, 0.06, "white"), (0.36, -0.05, "white"), (0, -0.05, "white")], 8, u=0.7)
    m.at(Matrix())


def field(m):  # double vow ring with sixteen planted swords
    m.hoop(7.6, 0.28, 0.16, "violet", 40, u=0.8)
    m.hoop(6.9, 0.18, 0.14, "white", 40, u=0.65)
    for i in range(4):
        m.at(ROT(90 * i, "Z") @ MOVE(7.4, 0, 0.1))
        m.slab([(1.5, 0, 0.05), (0, 0.5, 0.05), (-0.8, 0, 0.05), (0, -0.5, 0.05)], 0.2, "white", None, 0.72)
    for i in range(16):
        a, r = 360 * i / 16 + 11, (6.1, 3.7, 6.2, 5.0)[i % 4]
        m.at(ROT(a, "Z") @ MOVE(r, 0, 3.6 + 0.4 * math.sin(i * 2.4)) @ ROT(-a + 12 * math.sin(i * 1.7), "Z") @ ROT(180 + 7 * math.sin(i * 3.1), "Y"))
        blade(m, 3.6, False)
    m.at(Matrix())


def beam(m):  # white beam along -Y from the origin, 20 long, torn violet edges
    m.ribbon([(0, 0, 0), (0, -5, 0), (0, -14, 0), (0, -20, 0)], [0, 1.2, 1.9, 2.6], (0, 0, 1), 1.0, ("white", "white"), 0.9, 1.0)
    m.at(ROT(90, "Y"))
    m.ribbon([(0, 0, 0), (0, -5, 0), (0, -14, 0), (0, -20, 0)], [0, 1.2, 1.9, 2.6], (0, 0, 1), 1.0, ("white", "lilac"), 0.9, 1.0)
    m.at(Matrix())
    for i in range(8):
        a = math.tau * i / 8 + 0.3
        c, s = math.cos(a), math.sin(a)
        k = 1 + 0.25 * (i % 3)
        m.ribbon([(0, -0.5 - 1.2 * (i % 2), 0), (1.1 * k * c, -6, 1.1 * k * s), (1.9 * k * c, -12, 1.9 * k * s), (1.3 * c, -17 - i % 3, 1.3 * s)], [0, 1.1, 1.3, 0], (c, 0, s), 0.4, ("violet", "purple") if i % 2 else ("amethyst", "violet"), 0.95, 0.6)
    for i in range(10):
        a = math.tau * i / 10
        d = V((math.cos(a), -0.35 + 0.6 * (i % 2), math.sin(a))).normalized()
        m.spike(V((0, -19.5, 0)) + d * 0.6, d, 0.6, 3.4 + 1.3 * (i % 3), (0, 0, 0), ("white", "violet"), 4, 0.6)


PROPS = {"SoulKatana": blade, "SoulHalo": halo, "SoulHaloL": half(-1), "SoulHaloR": half(1), "SoulFloor": floor, "SoulQueen": queen, "SoulClaw": claw, "SoulSlash": slash, "SoulGlass": glass, "SoulField": field, "SoulBeam": beam}
