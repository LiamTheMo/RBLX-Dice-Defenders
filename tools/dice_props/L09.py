"""L09 Gavel: court hammer and sounding block, brass scale with the red wax seal, judge's bench, gold stamp, sealed writs, brass cage, courtroom floor, guillotine arch, gold floor burst."""
from .kit import MOVE, ROT, V, Matrix, math


def hammer(m):  # head along Z, striking face at the origin (points down), handle to +X
    m.lathe([(0, 4.3, "wood"), (1.0, 4.3, "wood"), (1.35, 4.0, "wood"), (1.35, 3.6, "gold"), (1.5, 3.55, "gold"), (1.5, 3.05, "gold"), (1.2, 2.95, "wood"), (1.2, 1.35, "gold"), (1.5, 1.25, "gold"), (1.5, 0.75, "gold"),
             (1.35, 0.7, "wood"), (1.35, 0.3, "wood"), (1.1, 0, "sun"), (0, 0, "sun")], 10, u=0.55)
    m.at(MOVE(1.15, 0, 2.15) @ ROT(90, "Y"))
    m.lathe([(0, 5.2, "gold"), (0.42, 5.05, "gold"), (0.55, 4.7, "gold"), (0.42, 4.3, "wood"), (0.34, 4.25, "wood"), (0.3, 0.65, "gold"), (0.6, 0.6, "gold"), (0.62, 0, "gold"), (0, 0, "gold")], 7, u=0.55)
    m.at(Matrix())


def block(m, k=1.0):  # sounding block the die rests on, foot at the origin
    m.lathe([(0, 1.0, "wood"), (2.5 * k, 1.0, "wood"), (2.75 * k, 0.82, "wood"), (2.75 * k, 0.72, "gold"), (3.05 * k, 0.68, "gold"), (3.05 * k, 0.45, "wood"), (3.35 * k, 0.38, "wood"), (3.35 * k, 0, "wood"), (0, 0, "wood")], 14, u=0.5)


def seal(m, r=0.6):  # red wax seal with a gold hammer, front plane; two paper tails
    base = m.m.copy()
    for s in (-1, 1):
        m.slab([(s * 0.1 * r, 0.05, -0.5 * r), (s * 0.75 * r, 0.05, -0.4 * r), (s * 1.0 * r, 0.05, -2.1 * r), (s * 0.65 * r, 0.05, -1.75 * r), (s * 0.3 * r, 0.05, -2.2 * r)], 0.08, "paper", None, 0.62)
    m.at(base @ ROT(90, "X"))
    m.lathe([(0, 0.12, "crimson"), (0.68 * r, 0.12, "crimson"), (0.74 * r, 0.24, "red"), (0.98 * r, 0.2, "crimson"), (1.06 * r, 0, "crimson"), (0, -0.05, "crimson")], 9, u=0.45)
    m.at(base @ MOVE(0, -0.2, 0) @ ROT(40, "Y"))
    m.box((0, 0, 0.28 * r), (0.72 * r, 0.14, 0.34 * r), "gold", 0.6)
    m.box((0, 0, -0.2 * r), (0.16 * r, 0.12, 0.72 * r), "gold", 0.6)
    m.at(base)


def scale(m):  # balance behind the die, foot at the origin, 7.5 tall
    m.box((0, 0, 0.3), (3.0, 1.8, 0.6), "wood", 0.45, chamfer=0.2)
    m.box((0, 0, 0.85), (2.2, 1.4, 0.55), "wood", 0.5, chamfer=0.2)
    m.slab([(-0.65, 0, 1.0), (0.65, 0, 1.0), (0.4, 0, 5.6), (-0.4, 0, 5.6)], 0.8, "wood", "wood", 0.5)
    for s in (-1, 1):
        m.slab([(0, 0, 5.2), (s * 3.0, 0, 5.0), (s * 3.1, 0, 5.4), (s * 0.9, 0, 6.2), (0, 0, 6.5)], 0.5, "gold", "brass", 0.55)
        m.gem((s * 3.25, 0, 5.3), 0.42, 0.62, "gold", u=0.6)
        for q in (-0.65, 0.65):
            m.tube([(s * 3.2, 0, 4.9), (s * 3.2 + q, -0.1, 3.0)], [0.06, 0.06], lambda t, k: m.g("brass", 0.6), 4)
        m.lathe([(0.75, 2.75, "gold"), (0.98, 3.0, "gold"), (1.08, 2.95, "gold"), (0.8, 2.45, "brass"), (0, 2.4, "brass")], 9, c=(s * 3.2, 0, 0), u=0.6)
        m.lathe([(0, 2.75, "brass"), (0.75, 2.75, "brass")], 9, c=(s * 3.2, 0, 0), u=0.55)
    m.gem((0, 0, 6.95), 0.5, 0.8, "gold", u=0.62)
    m.at(MOVE(0, -0.5, 5.75))
    seal(m, 0.75)
    m.at(Matrix())


def bench(m):  # judge's bench with the high chair, foot at the origin, 9 wide
    m.box((0, 0, 1.6), (8.0, 1.6, 3.2), "wood", 0.42, chamfer=0.06)
    m.box((0, -0.1, 3.35), (8.6, 2.1, 0.35), "wood", 0.58, chamfer=0.2)
    m.box((0, 0.2, 4.0), (4.6, 1.5, 0.9), "wood", 0.5, chamfer=0.1)
    for s in (-1, 1):
        m.box((s * 4.3, -0.1, 1.9), (0.95, 1.9, 3.8), "wood", 0.5, chamfer=0.12)
        m.box((s * 4.3, -0.1, 3.95), (1.25, 2.2, 0.55), "gold", 0.58, chamfer=0.25)
        m.box((s * 4.3, -0.1, 0.55), (1.15, 2.1, 0.35), "gold", 0.5, chamfer=0.2)
        m.outline([(s * 2.5 - 1.0, -0.85, 0.7), (s * 2.5 + 1.0, -0.85, 0.7), (s * 2.5 + 1.0, -0.85, 2.7), (s * 2.5 - 1.0, -0.85, 2.7)], 0.2, 0.16, "gold", u=0.6)
    back = [(-1.7, 4.4), (1.7, 4.4), (1.85, 6.6), (1.0, 7.0), (0, 7.8), (-1.0, 7.0), (-1.85, 6.6)]
    m.slab([(x, 0.6, z) for x, z in back], 0.55, "gold", "brass", 0.55)
    m.plate([(x * 0.72, 4.6 + (z - 4.4) * 0.78) for x, z in back], 0.95, "crimson", 0.25, u=0.5, y=0.5)
    m.slab([(-1.0, -1.15, 4.3), (1.0, -1.15, 4.3), (1.0, -1.15, 1.3), (0, -1.15, 1.9), (-1.0, -1.15, 1.3)], 0.12, "paper", None, 0.6)
    m.at(MOVE(0, -1.3, 3.2))
    seal(m, 0.8)
    m.at(Matrix())


def stamp(m):  # great stamp, printing face at the origin (down), knob on top
    m.lathe([(0, 5.4, "wood"), (0.9, 5.3, "wood"), (1.35, 4.5, "wood"), (0.75, 2.6, "gold"), (1.0, 2.5, "gold"), (1.0, 2.1, "wood"), (0.7, 2.0, "wood"), (0.8, 1.2, "gold"), (2.2, 1.05, "gold"), (2.4, 0.8, "gold"), (2.4, 0.2, "gold"),
             (2.15, 0, "sun"), (1.75, 0, "brass"), (1.7, 0.12, "brass"), (0, 0.12, "brass")], 12, u=0.55)


def mark(m):  # printed verdict: gold ring, hammer sign and laurel, faces the viewer
    m.at(ROT(90, "X"))
    m.hoop(2.5, 0.35, 0.2, "gold", 24, u=0.65)
    m.hoop(2.0, 0.14, 0.14, "sun", 24, u=0.7)
    m.at(ROT(40, "Y"))
    m.box((0, 0, 0.62), (1.7, 0.3, 0.75), "gold", 0.65, chamfer=0.15)
    m.box((0, 0, -0.45), (0.34, 0.26, 1.6), "gold", 0.62, chamfer=0.1)
    m.at(Matrix())
    for s in (-1, 1):
        for i in range(4):
            a = math.radians(-60 + 34 * i)
            p = V((s * 1.62 * math.cos(a), 0, 1.62 * math.sin(a)))
            m.leaf(p, p + V((-s * 0.12 * i, 0, 0.55)), (s, 0, 0.4), 0.34, rows=("gold", "brass"), lo=0.5)


def writ(m):  # curled sheet with wax seal, front plane, 3 tall
    m.ribbon([(-0.15, -0.25, 1.75), (0.0, 0.05, 1.2), (0.05, 0.0, 0), (-0.05, 0.05, -1.1), (0.1, -0.35, -1.6)], [1.9, 2.0, 2.05, 2.0, 1.9], (0, -1, 0), 0.08, ("paper", "paper"), 0.95, 0.55)
    for i in range(4):
        m.box((-0.15, -0.12, 0.95 - 0.4 * i), (1.3 - 0.3 * (i % 2), 0.08, 0.1), "wood", 0.55)
    m.at(MOVE(0.45, -0.2, -0.85))
    seal(m, 0.5)
    m.at(Matrix())


def cage(m):  # brass cage with a padlock, foot at the origin, 6 tall, 5 wide
    m.box((0, 0, 0.2), (5.2, 5.2, 0.4), "wood", 0.45, chamfer=0.15)
    for x in (-2.2, 2.2):
        for y in (-2.2, 2.2):
            m.box((x, y, 3.1), (0.5, 0.5, 5.6), "gold", 0.5, chamfer=0.1)
            m.box((x, y, 6.0), (0.95, 0.95, 0.8), "gold", 0.6, chamfer=0.18)
            m.box((x, y, 0.65), (0.9, 0.9, 0.7), "gold", 0.55, chamfer=0.18)
    for a in range(4):
        m.at(ROT(90 * a, "Z"))
        m.box((0, -2.2, 5.9), (4.0, 0.36, 0.42), "gold", 0.55)
        m.box((0, -2.2, 0.6), (4.0, 0.36, 0.42), "gold", 0.5)
        for x in (-1.1, 0, 1.1):
            m.box((x, -2.2, 3.2), (0.22, 0.22, 5.0), "brass", 0.55)
    m.at(Matrix())
    m.box((0, -2.35, 3.1), (4.9, 0.3, 0.5), "gold", 0.6, chamfer=0.1)
    m.box((0, -2.75, 2.5), (1.7, 0.6, 1.5), "gold", 0.62, chamfer=0.15)
    m.tube([(-0.5, -2.75, 3.2), (-0.5, -2.75, 3.8), (-0.25, -2.75, 4.2), (0.25, -2.75, 4.2), (0.5, -2.75, 3.8), (0.5, -2.75, 3.2)], [0.15] * 6, lambda t, k: m.g("gold", 0.5 + 0.1 * k), 5)
    m.box((0, -3.05, 2.65), (0.36, 0.14, 0.36), "dark", 0.2)
    m.box((0, -3.05, 2.3), (0.18, 0.14, 0.5), "dark", 0.2)


def court(m):  # round courtroom floor with four pillars, 16 wide
    m.lathe([(0, 0.7, "wood"), (5.2, 0.7, "gold"), (5.25, 0.76, "gold"), (5.75, 0.76, "gold"), (5.8, 0.7, "wood"), (6.9, 0.7, "wood"), (7.0, 0.38, "wood"), (7.9, 0.38, "wood"), (8.0, 0, "wood"), (0, 0, "wood")], 24, u=0.42)
    for i in range(12):
        m.at(ROT(30 * i, "Z"))
        m.box((2.9, 0, 0.7), (4.4, 0.1, 0.06), "dark", 0.5)
    for i in range(4):
        m.at(ROT(45 + 90 * i, "Z") @ MOVE(6.7, 0, 0.7) @ ROT(-45 - 90 * i, "Z"))
        m.box((0, 0, 0.45), (1.6, 1.6, 0.9), "gold", 0.52, chamfer=0.2)
        m.lathe([(0.55, 3.8, "wood"), (0.6, 0.8, "wood"), (0, 0.8, "wood")], 8, u=0.5)
        m.box((0, 0, 4.0), (1.5, 1.5, 0.35), "gold", 0.55, chamfer=0.2)
        m.box((0, 0, 4.5), (1.35, 1.35, 0.6), "gold", 0.62, chamfer=0.25)
    m.at(Matrix())


def arch(m):  # guillotine frame, foot at the origin, 10 tall
    for s in (-1, 1):
        m.slab([(s * 2.6, 0, 0.8), (s * 4.3, 0, 0.8), (s * 3.7, 0, 8.4), (s * 2.6, 0, 8.4)], 1.3, "coal", "iron", 0.5)
        m.box((s * 3.5, 0, 0.45), (2.5, 2.2, 0.9), "gold", 0.52, chamfer=0.18)
        m.box((s * 3.4, 0, 1.75), (1.95, 1.7, 0.45), "gold", 0.58, chamfer=0.2)
        m.box((s * 3.15, 0, 7.6), (1.5, 1.6, 0.4), "gold", 0.58, chamfer=0.2)
        m.box((s * 3.4, 0, 9.1), (1.5, 1.7, 1.6), "gold", 0.58, chamfer=0.2)
    m.box((0, 0, 9.1), (5.6, 1.2, 1.2), "coal", 0.55, chamfer=0.12)
    m.box((0, 0, 9.0), (5.4, 1.4, 0.4), "gold", 0.55)
    hexa = [(1.5 * math.cos(math.radians(30 + 60 * i)), 9.2 + 1.5 * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    m.plate(hexa, 1.9, "gold", 0.3, "wood", 0.55)
    m.box((0, -1.0, 9.2), (0.14, 0.12, 1.2), "gold", 0.7)
    m.box((0, -1.0, 9.6), (1.3, 0.12, 0.14), "gold", 0.7)
    for s in (-1, 1):
        m.lathe([(0.3, 9.25, "gold"), (0.18, 9.05, "gold"), (0, 9.05, "gold")], 6, c=(s * 0.6, -1.0, 0), u=0.7)


def axe(m):  # its falling blade, cutting edge at the origin
    m.slab([(-2.45, 0, 0), (2.45, 0, 1.3), (2.45, 0, 2.9), (-2.45, 0, 2.3)], 0.3, "white", "steel", 0.55)
    m.slab([(-2.6, 0, 2.2), (2.6, 0, 2.85), (2.6, 0, 3.4), (-2.6, 0, 2.75)], 0.6, "gold", "brass", 0.6)
    m.box((0, 0, 4.3), (0.7, 0.35, 2.4), "gold", 0.55)


def flare(m):  # gold burst on the floor: ring, long and short tongues
    m.hoop(3.9, 0.3, 0.16, "sun", 28, u=0.75)
    for i in range(14):
        a = math.tau * i / 14
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 1.5, (d * (0.75 if i % 2 else 1.6) + V((0, 0, 1))).normalized(), 0.36, (3.4, 2.0, 2.7, 1.8)[i % 4], (0, 0, 0), ("sun", "gold"), 4, 0.6)
        m.ribbon([d * 3.5, d * 4.3, d * (5.6 if i % 2 else 5.0)], [0, 0.35, 0], (0, 0, 1), 0.2, ("sun", "gold"), 0.8, 1.0)


PROPS = {"GavelHammer": hammer, "GavelBlock": block, "GavelScale": scale, "GavelBench": bench, "GavelStamp": stamp, "GavelMark": mark, "GavelWrit": writ, "GavelCage": cage, "GavelCourt": court, "GavelArch": arch, "GavelAxe": axe,
         "GavelFlare": flare}
