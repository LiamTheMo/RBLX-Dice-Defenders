"""E06 Scargale: circling wind crescents, whirlwind, arch halves, pinwheel, claw cuts, floor swirl, crossing scars."""
from .kit import MOVE, ROT, V, math

FLAT = ((1, 0, 0), (0, 1, 0))
W = ("mint", "teal")


def crescents(m):
    for i in range(3):
        m.at(ROT(120 * i, "Z") @ ROT(16, "X"))
        m.arc(3.3, 0, 95, 0.95, W, 0.4, 9, FLAT, peak=0.65, lo=0.15, hi=0.9)
    m.at(ROT(0, "Z"))


def whirl(m):  # tornado, foot at z = 0, 6 tall
    for q in (0, 180):
        path, ws = [], []
        for i in range(25):
            t = i / 24
            a = math.radians(q + 760 * t)
            r = 0.7 + 2.9 * t ** 1.4
            path.append((r * math.cos(a), r * math.sin(a), 6.0 * t))
            ws.append(0 if i in (0, 24) else 0.45 + 0.75 * t)
        m.ribbon(path, ws, (0, 0, 1), 0.16, W if q else ("teal", "mint"), 0.25, 0.9)
    m.hoop(1.6, 0.14, 0.1, "mint", 20, u=0.35)


def arch(f):
    def d(m):
        m.at(ROT(180, "Z") if f else ROT(0, "Z"))
        m.arc(3.4, 95, -10, 1.5, W, 0.5, 11, peak=0.55, lo=0.15, hi=0.95)
        m.at(ROT(0, "Z"))
    return d


def pin(m):  # three-bladed pinwheel, front plane
    for i in range(3):
        m.at(ROT(120 * i, "Y"))
        m.arc(1.15, 200, 20, 0.85, W, 0.4, 8, c=(0.95, 0, 0.35), peak=0.4, lo=0.2, hi=0.95)
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.3, "mint"), (0.55, 0.2, "mint"), (0.55, -0.2, "teal"), (0, -0.3, "teal")], 8, u=0.5)
    m.at(ROT(0, "Z"))


def claws(m):  # three rising cuts, front plane
    for i, (x, k) in enumerate(((-1.1, 0.85), (0, 1.1), (1.1, 0.85))):
        c = V((x, 0, -0.35 * x))
        m.ribbon([c + V((-1.7, 0, -1.9)) * k, c + V((-0.35, -0.25, -0.1)) * k, c + V((1.7, 0, 1.9)) * k], [0, 0.75, 0], (0, -1, 0), 0.35, W, 0.9, 0.5)
    for i in range(6):
        m.gem((2.4 * math.cos(1.1 * i), 0, 2.2 * math.sin(1.1 * i)), 0.24, 0.24 * 1.4, "teal", 4, i)


def ripple(m):  # swirl on the floor
    for i in range(4):
        m.at(ROT(90 * i, "Z"))
        m.arc(3.5, 0, 120, 0.8, W, 0.18, 10, FLAT, (0, 0, 0.08), grow=-1.6, peak=0.35, lo=0.1, hi=0.7)
        m.arc(4.4, 40, 95, 0.35, ("teal", "mint"), 0.14, 7, FLAT, (0, 0, 0.06), lo=0.2, hi=0.6)
    m.at(ROT(0, "Z"))


def scars(m):  # two huge crossing wind blades over the floor
    for q in (38, -38):
        m.at(ROT(q, "Z") @ MOVE(0, 0, 0.35 if q > 0 else 0.15))
        m.ribbon([(-7, 0, 0), (-3, 0.4, 0.3), (0, 0.2, 0.4), (3, -0.4, 0.3), (7, 0, 0)], [0, 1.0, 1.5, 1.0, 0], (0, 0, 1), 0.3, W, 0.2, 0.7)
        for s in (-1, 1):
            m.ribbon([(-5.5, s * 1.1, 0), (0, s * 1.35, 0.2), (5.5, s * 1.1, 0)], [0, 0.4, 0], (0, 0, 1), 0.4, ("teal", "mint"), 0.3, 0.6)
    m.at(ROT(0, "Z"))
    for i in range(8):
        a = math.tau * i / 8 + 0.3
        m.gem((3.8 * math.cos(a), 3.0 * math.sin(a), 0.7 + 0.3 * (i % 3)), 0.3, 0.3 * 1.4, "teal", 4, i)


PROPS = {"ScgCrescents": crescents, "ScgWhirl": whirl, "ScgArchL": arch(1), "ScgArchR": arch(0), "ScgPin": pin, "ScgClaws": claws, "ScgRipple": ripple, "ScgScars": scars}
