"""King Gilga's treasury (die S08, boss RB10, films S08 and S10): the golden ripple in the air, the weapons it shoots, his chain. Red and gold only.
Weapons and the chain point up (+Z) and turn about their middle; the ripple stands upright, its origin is its middle."""
from .kit import MOVE, ROT, V, Matrix, math


def ripple(m):  # thin rings of light on golden water, 6.4 across, a small bright core
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.07, "sun"), (0.42, 0.05, "sun"), (0.42, -0.05, "sun"), (0, -0.07, "sun")], 14, u=0.72, k=0.04)
    for r, w, u in ((3.2, 0.1, 0.16), (2.62, 0.17, 0.26), (1.95, 0.11, 0.28), (1.36, 0.19, 0.38), (0.82, 0.12, 0.5)):
        m.hoop(r, w, 0.12, "sun", 28, u=u, k=0.05)
    for r, a, w, u in ((2.93, 10, 0.2, 0.3), (2.93, 190, 0.2, 0.3), (2.3, 100, 0.24, 0.4), (2.3, 280, 0.24, 0.4), (1.64, 40, 0.18, 0.5), (1.64, 220, 0.18, 0.5)):
        m.arc(r, a, a + 105, w, ("sun", "sun"), 0.4, 10, ((1, 0, 0), (0, 1, 0)), lo=u, hi=u)  # they show that it turns
    m.at(Matrix())


def haft(m, z0, z1, r=0.13):
    m.tube([(0, 0, z0), (0, 0, z1)], [r, r], lambda t, k: m.g("crimson", 0.36 + 0.12 * (k % 3)), 6)


def cap(m, z, r=0.24, h=0.2, row="gold"):
    m.lathe([(0, z + h, row), (r, z + h * 0.7, row), (r, z - h * 0.7, row), (0, z - h, row)], 8, u=0.46)


def blade(m, z0, L, w, t=0.17, shoulder=0.3):  # a flat leaf with a ridge
    ts = (0, shoulder * 0.45, shoulder, 0.72, 1)
    ws = (0.34, 0.8, 1.0, 0.72, 0)
    m.tube([(0, 0, z0 + L * q) for q in ts], [w * q for q in ws], lambda q, k: m.g("gold" if k in (0, 3) else "sun", 0.42 + 0.5 * q), flat=((1, 0, 0), t / w))


def spear(m):
    haft(m, -3.6, 1.9)
    cap(m, -3.6, 0.26, 0.3)
    for z in (-0.5, 1.5, 1.95):
        cap(m, z)
    for s in (-1, 1):  # two barbs that bend back
        m.tube([(s * 0.1, 0, 2.0), (s * 0.62, 0, 1.95), (s * 0.95, 0, 1.45)], [0.16, 0.13, 0], lambda t, k: m.g("gold", 0.45 + 0.4 * t), 4)
    blade(m, 2.05, 2.3, 0.62)


def sword(m):
    haft(m, -2.7, -1.5, 0.17)
    cap(m, -2.8, 0.34, 0.26)
    m.tube([(-1.0, 0, -1.0), (-0.55, 0, -1.4), (0, 0, -1.5), (0.55, 0, -1.4), (1.0, 0, -1.0)], [0.02, 0.19, 0.24, 0.19, 0.02], lambda t, k: m.g("gold", 0.5 + 0.1 * (k % 2)), 5)
    m.gem((0, -0.26, -1.5), 0.17, 0.2, "crimson", u=0.65)
    blade(m, -1.4, 4.4, 0.56, 0.2, 0.18)
    for y in (-0.14, 0.14):
        m.box((0, y, 0.0), (0.16, 0.1, 2.0), "crimson", 0.55, chamfer=0.05)


def axe(m):
    haft(m, -3.0, 2.5)
    cap(m, -3.0, 0.27, 0.32)
    cap(m, 0.4)
    m.box((0, 0, 1.75), (0.62, 0.62, 1.0), "gold", 0.4, chamfer=0.12)
    cap(m, 2.45, 0.3, 0.2)
    m.slab([(0.2, 0, 2.05), (0.2, 0, 1.45), (0.75, 0, 1.3), (1.15, 0, 0.2), (1.9, 0, 0.9), (2.15, 0, 1.75), (1.9, 0, 2.6), (1.2, 0, 3.15), (0.8, 0, 2.2)], 0.24, "gold", None, 0.55)
    m.arc(1.72, -52, 50, 0.5, ("sun", "gold"), 0.3, 8, c=(0.45, 0, 1.72), ends=(0.3, 0.3))


def glaive(m):  # one long blade that curves back
    haft(m, -3.8, 1.2)
    cap(m, -3.8, 0.26, 0.3)
    for z in (-0.9, 0.7, 1.15):
        cap(m, z)
    m.ribbon([(0, 0, 1.1), (-0.12, 0, 2.0), (0.02, 0, 3.0), (0.42, 0, 3.9), (1.05, 0, 4.6)], [0.4, 0.8, 0.86, 0.62, 0], (0, -1, 0), 0.24, ("sun", "gold"), 0.45, 1.0)
    m.tube([(0.1, 0, 1.35), (0.62, 0, 1.3), (0.9, 0, 0.75)], [0.15, 0.12, 0], lambda t, k: m.g("gold", 0.5 + 0.3 * t), 4)
    m.gem((0, -0.2, 1.5), 0.16, 0.2, "crimson", u=0.65)


def trident(m):
    haft(m, -3.8, 1.6)
    cap(m, -3.8, 0.26, 0.3)
    for z in (-0.7, 1.2):
        cap(m, z)
    m.tube([(-0.95, 0, 2.25), (-0.72, 0, 1.75), (0, 0, 1.55), (0.72, 0, 1.75), (0.95, 0, 2.25)], [0.13, 0.17, 0.22, 0.17, 0.13], lambda t, k: m.g("gold", 0.46 + 0.1 * (k % 2)), 5)
    blade(m, 1.6, 2.9, 0.4)
    for s in (-1, 1):
        m.at(MOVE(s * 0.95, 0, 0))
        blade(m, 2.1, 1.9, 0.3)
    m.at(Matrix())


def mace(m):
    haft(m, -3.2, 1.9)
    cap(m, -3.2, 0.27, 0.32)
    cap(m, 1.2, 0.28, 0.22)
    m.orb((0, 0, 2.5), 0.86, "gold", 1, u=0.42)
    for x, y, z in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1)] + [(a * 0.66, b * 0.66, c * 0.5) for a in (1, -1) for b in (1, -1) for c in (1, -1)]:
        d = V((x, y, z)).normalized()
        m.spike(V((0, 0, 2.5)) + d * 0.7, d, 0.26, 0.85, (0, 0, 0), ("sun", "gold"), 4, 0.35)


def bow(m):  # drawn by nobody, an arrow on its string: point up like the others
    for s in (-1, 1):
        m.ribbon([(0.35 * s, 0, 1.5), (1.5 * s, 0, 1.1), (2.35 * s, 0, 0.1), (2.75 * s, 0, -1.1), (3.2 * s, 0, -1.0)], [0.42, 0.5, 0.4, 0.26, 0], (0, -1, 0), 0.4, ("sun", "gold"), 0.35, 0.7)
        m.tube([(2.75 * s, 0, -1.05), (0, 0, -1.9)], [0.05, 0.05], lambda t, k: m.g("sun", 0.6), 3)
    m.box((0, 0, 1.5), (0.8, 0.4, 0.42), "crimson", 0.45, chamfer=0.1)
    m.tube([(0, 0, -2.1), (0, 0, 2.6)], [0.09, 0.09], lambda t, k: m.g("crimson", 0.45), 4)
    blade(m, 2.4, 1.5, 0.42)


def chain(m):  # 9.4 long, a spear tip on its end
    m.chain([(0, 0, -4.7), (0, 0, 3.0)], "gold", 1.05, 0.13, 0.62)
    cap(m, 3.0, 0.3, 0.26)
    blade(m, 3.05, 1.7, 0.52)
    for s in (-1, 1):
        m.tube([(s * 0.1, 0, 3.15), (s * 0.58, 0, 3.1), (s * 0.85, 0, 2.6)], [0.14, 0.12, 0], lambda t, k: m.g("gold", 0.45 + 0.4 * t), 4)


PROPS = {"GilRipple": ripple, "GilSpear": spear, "GilSword": sword, "GilAxe": axe, "GilGlaive": glaive, "GilTrident": trident, "GilMace": mace, "GilBow": bow, "GilChain": chain}
