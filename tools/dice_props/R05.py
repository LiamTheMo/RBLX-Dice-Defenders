"""R05 Haze: hexagon crystals on a frost ring, ice crescents, frost orb, cracked ice cube, cold crystal field."""
from .kit import MIRROR, MOVE, ROT, V, math


def ring(m):
    m.hoop(3.8, 0.22, 0.16, "ice", 30, z=0.02, wob=lambda i: 1.06 if i % 5 == 0 else 1, u=0.36)
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        m.spike((3.7 * math.cos(a), 3.7 * math.sin(a), 0), (0.3 * math.cos(a), 0.3 * math.sin(a), 1), 0.2, 0.6, rows=("ice", "aqua"), n=4)


def hexa(m):  # floating hexagon crystal
    m.plate([(0.62 * math.cos(math.radians(60 * i + 30)), 0.62 * math.sin(math.radians(60 * i + 30))) for i in range(6)], 0.75, "ice", 0.4, "white", 0.5)


def cres(m):
    m.arc(2.9, -70, 78, 1.25, ("ice", "aqua"), 0.35, 9)
    for a in (-40, 0, 40):
        t = math.radians(a)
        m.gem((3.7 * math.cos(t), 0, 3.7 * math.sin(t)), 0.16, 0.42, "ice")


def cresL(m):
    m.at(MIRROR)
    cres(m)


def orb(m):
    m.orb((0, -0.4, 0), 0.95, "ice", 1, u=0.55)
    for a in (0, 120, 240):
        t = math.radians(a + 90)
        m.spike((0.45 * math.cos(t), 0.1, 0.45 * math.sin(t)), V((0.1 * math.cos(t), 1, 0.1 * math.sin(t))).normalized(), 0.4, 2.8, rows=("ice", "aqua"), n=4, lo=0.9)


def cube(m):  # open ice block: edges and cracks, the enemy stays visible
    h = 2.0
    C = [V((x * h, y * h, z * h + h)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    for i in range(8):
        for j in range(i):
            if abs((C[i] - C[j]).length - 2 * h) < 0.01:
                m.tube([C[i], C[j]], [0.17, 0.17], lambda t, k: m.g("ice", 0.5 + 0.12 * k), n=4)
    for y in (-h, h):
        m.bolt([(-1.9, y, 3.2), (-0.7, y, 2.4), (-0.9, y, 1.7), (0.4, y, 0.9), (0.2, y, 0.1)], 0.24, ("white", "ice"))
        m.bolt([(-0.7, y, 2.4), (0.6, y, 2.8), (1.9, y, 3.6)], 0.2, ("white", "ice"))
    for i in range(6):
        a = math.tau * i / 6
        m.spike((2.5 * math.cos(a), 2.5 * math.sin(a), 0), V((math.cos(a), math.sin(a), 0.7)).normalized(), 0.35, 1.3, rows=("ice", "aqua"), n=4)


def field(m):
    for i in range(6):
        a, r = math.tau * i / 6 + 0.4, 2.2 + 1.1 * (i % 2)
        for k in range(4):
            b = math.tau * k / 4 + i
            m.spike((r * math.cos(a), r * math.sin(a), 0), V((0.7 * math.cos(b), 0.7 * math.sin(b), 1)).normalized(), 0.32, 1.1 + 0.45 * (k % 3), rows=("ice", "aqua"), n=4, lo=0.2)
    m.cracks(0.4, 4.3, 7, "aqua", 0.5, 0.05, 1)


PROPS = {"HzeRing": ring, "HzeHex": hexa, "HzeCresR": cres, "HzeCresL": cresL, "HzeOrb": orb, "HzeCube": cube, "HzeField": field}
