"""M11 Sun Judge: hot gold, dark red cedar and stone, white light: a sun coin, a toothed round saw, a balance, doors of dawn, a gong. After its mockup sheet (_overhaul_v3/uruk/M11_die.png)."""
import random

from .kit import MIRROR, MOVE, ROT, V, Matrix, math

RED, GOLD, BRONZE, GLOW, WHITE = "loam", "sun", "copper", ("sun", "fire"), ("yellow", "white")
rad = math.radians


def shard(m, c, d, h=1.7, r=0.42):  # a long crystal of light along d
    c, d = V(c), V(d).normalized()
    m.spike(c, d, r, h * 0.62, (0, 0, 0), (GOLD, "yellow"), 4, 0.35)
    m.spike(c, -d, r, h * 0.38, (0, 0, 0), (GOLD, "fire"), 4, 0.35)


def dial(m):  # stones round a ring of light
    n = 14
    for i in range(n):
        g = i % 3 == 0
        m.at(ROT(360 * i / n, "Z") @ MOVE(4.5, 0, 0.35))
        m.box((0, 0, 0), (1.15, 1.72 if not g else 1.5, 0.7), BRONZE if g else RED, 0.34 if g else 0.16, chamfer=0.18)
        if g:
            m.box((0, 0, 0.38), (0.6, 0.95, 0.14), GOLD, 0.4, chamfer=0.1)
    m.at(Matrix())
    m.hoop(3.55, 0.4, 0.2, "yellow", 32, z=0.02, u=0.5)
    m.hoop(3.05, 0.16, 0.16, "fire", 32, z=0.02, u=0.5)


def fan(m):  # five crystals stand behind it like rays
    for a, r in ((18, 4.4), (52, 4.4), (90, 4.7), (128, 4.4), (162, 4.4)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        shard(m, (r * c, 0, r * s), (c, 0, s), 2.1 if a != 90 else 2.6, 0.46)


def breakout(m):  # the floor splits, light between the slabs
    R = random.Random(3)
    m.cracks(0.6, 7.4, 12, GOLD, 0.7, 0.08, 2)
    for i in range(12):
        a = rad(30 * i + 10)
        r = 4.0 + 0.7 * R.uniform(-1, 1)
        h = (2.7 if abs(math.cos(a)) > 0.5 else 1.4) * R.uniform(0.75, 1.15)
        c, s = math.cos(a), math.sin(a)
        m.spike((r * c, r * s, 0), (c * 0.55, s * 0.55, 1), 1.25, h * 1.35, (0, 0, 0), (RED, RED), 5, 0.1)
    for i in range(6):
        a = rad(60 * i + 25)
        shard(m, (5.4 * math.cos(a), 5.4 * math.sin(a), 2.6 + 1.4 * abs(math.sin(i * 1.7))), (0.4 * math.cos(a), 0, 1), 1.7, 0.36)


def coin(m, r=2.0, rim=GOLD):  # front plane: dark bronze face, star with four points, four wavy sheaves
    base = m.m.copy()
    m.at(base @ ROT(90, "X"))
    m.lathe([(0, 0.3, BRONZE), (r * 0.84, 0.3, BRONZE), (r * 0.86, 0.44, rim), (r, 0.44, rim), (r, -0.3, rim), (0, -0.3, BRONZE)], 24, u=0.32)
    m.at(base)
    m.star(4, r * 0.82, r * 0.2, 0.4, "yellow", None, y=-0.5, u=0.55)
    for i in range(4):
        a = rad(45 + 90 * i)
        c, s = math.cos(a), math.sin(a)
        for k in (-1, 1):
            pts = [((0.3 + 0.13 * j) * r * c - s * r * (0.09 * k + (0.055 if j % 2 else -0.055)), -0.42, (0.3 + 0.13 * j) * r * s + c * r * (0.09 * k + (0.055 if j % 2 else -0.055))) for j in range(5)]
            m.ribbon(pts, [0.05 * r, 0.09 * r, 0.09 * r, 0.08 * r, 0], (0, -1, 0), 0.16, (GOLD, GOLD), 0.4, 0.6)


def emblem(m):  # the coin with four crystals round it
    coin(m, 2.0, RED)
    for x, z in ((-1.9, 2.2), (-2.6, 1.2), (1.9, 2.2), (2.6, 1.2)):
        shard(m, (x * 1.12, 0, z * 1.12), (x, 0, z), 1.7, 0.36)


def discs(m):  # two gold plates lie over each other, rays between them
    for z in (0.0, 1.1):
        m.at(MOVE(0, 0, z))
        m.lathe([(0, 0.2, "yellow"), (2.3, 0.22, "yellow"), (2.45, 0.35, GOLD), (2.95, 0.35, GOLD), (3.05, 0.0, GOLD), (2.8, -0.28, "fire"), (0, -0.28, "fire")], 24, u=0.42)
    m.at(Matrix())
    for i in range(16):
        a = rad(22.5 * i + 8)
        c, s, L = math.cos(a), math.sin(a), 7.0 if i % 2 else 5.4
        m.ribbon([(3.1 * c, 3.1 * s, 0.55), (4.0 * c, 4.0 * s, 0.6), (L * c, L * s, 0.75)], [0.16, 0.34, 0], (0, 0, 1), 0.2, GLOW, 0.8, 0.4)


def beam(m):  # to -Y: a ray with a star at its point, two sashes of light
    m.ribbon([(0, 5.0, 0), (0, 2.0, 0.05), (0, -1.6, 0.05), (0, -2.2, 0)], [0.1, 0.42, 0.62, 0.2], (0, 0, 1), 0.5, WHITE, 0.4, 0.8)
    m.at(MOVE(0, -1.9, 0) @ ROT(90, "X"))
    m.star(8, 1.25, 0.4, 0.5, "yellow", "white", u=0.6)
    m.at(Matrix())
    for s in (-1, 1):
        m.ribbon([(s * 0.2, 4.2, 0), (s * 0.95, 2.9, 0.3), (s * 0.5, 1.4, -0.1), (s * 0.75, 0.0, 0.2), (s * 0.2, -1.4, 0)], [0, 0.34, 0.3, 0.24, 0], (0, 0, 1), 0.14, GLOW, 0.4, 0.7)


def saw(m, r=2.6, n=14):  # round and toothed, front plane, turns on its axis
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.34, "yellow"), (0.42, 0.34, "yellow"), (0.46, 0.5, GOLD), (0.8, 0.5, GOLD), (0.84, 0.26, BRONZE), (r * 0.62, 0.22, BRONZE), (r * 0.64, 0.3, RED), (r * 0.8, 0.26, BRONZE), (r * 0.8, -0.26, BRONZE), (0, -0.4, BRONZE)], 22, u=0.3)
    m.at(Matrix())
    for i in range(n):
        a0, a1 = rad(360 * i / n), rad(360 * (i + 1) / n)
        p = lambda a, q: (q * math.cos(a), 0, q * math.sin(a))
        m.slab([p(a0, r * 0.76), p(a1, r * 0.76), p(a1, r * 0.92), p(a1 - 0.05, r * 1.18), p(a0 + 0.12, r * 0.95)], 0.42, GOLD, None, 0.42 + 0.12 * (i % 2))


def cut(m):  # long line of light along X, foot at z = 0
    m.ribbon([(-9.5, 0, 0), (-3, 0, 0.05), (3, 0, 0.05), (9.5, 0, 0)], [0, 0.6, 0.6, 0], (0, -0.6, 0.8), 0.3, WHITE, 0.5, 0.5)
    for i in range(12):
        x = -7.5 + 1.36 * i
        m.ribbon([(x, 0, 0.1), (x + 0.5, -0.4, 0.8 + 0.5 * abs(math.sin(i * 1.7))), (x + 1.3, -0.7, 1.5 + 1.1 * abs(math.sin(i * 2.3)))], [0.14, 0.26, 0], (0, -1, 0.3), 0.18, GLOW, 0.75, 0.4)


def balance(m):  # beam at the origin, bowls hang left and right
    shard(m, (0, -0.1, 0.45), (0, 0, 1), 3.0, 0.62)
    for s in (-1, 1):
        m.ribbon([(s * 0.35, 0, 0.35), (s * 1.6, 0, 0.62), (s * 2.9, 0, 0.35), (s * 3.9, 0, 0.55)], [0.62, 0.46, 0.42, 0.34], (0, -1, 0), 0.55, (GOLD, GOLD), 0.35, 0.5)
        m.gem((s * 3.85, 0, 0.55), 0.36, 0.5, GOLD, 4, u=0.55)
        for a in (30, 150, 270):
            t = rad(a)
            m.tube([(s * 3.85, 0, 0.3), (s * 3.85 + 1.25 * math.cos(t), 1.25 * math.sin(t), -2.4)], [0.07, 0.07], lambda t, k: m.g(GOLD, 0.4), 3)
        m.lathe([(0, -2.55, "yellow"), (1.2, -2.42, "yellow"), (1.4, -2.3, GOLD), (1.35, -2.62, GOLD), (0.8, -3.0, BRONZE), (0, -3.1, BRONZE)], 14, (s * 3.85, 0, 0), u=0.42)


def mark(m):  # ring on the floor with four points
    m.hoop(3.0, 0.32, 0.14, "yellow", 32, z=0.02, u=0.5)
    for i in range(4):
        a = rad(90 * i)
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(2.9 * c, 2.9 * s, 0.08), (3.2 * c, 3.2 * s, 0.14), (4.7 * c, 4.7 * s, 0.08)], [0.5, 0.7, 0], (0, 0, 1), 0.14, GLOW, 0.75, 0.4)


def door(m, w=3.9, h=8.2):  # right leaf of cedar, hinge on +X, half a sun on it; foot at z = 0
    P = [(0, 0), (w, 0), (w, h * 0.68), (w * 0.72, h * 0.86), (w * 0.3, h * 0.97), (0, h)]
    m.slab([(x, 0, z) for x, z in P], 0.5, RED, None, 0.14)
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]
        d, q = math.hypot(b[0] - a[0], b[1] - a[1]), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        m.at(MOVE((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2) @ ROT(-q, "Y"))
        m.box((0, 0, 0), (d + 0.4, 1.0, 0.62), RED, 0.24, chamfer=0.2)
        m.at(Matrix())
    ins = [(0.42, 0.42), (w - 0.42, 0.42), (w - 0.42, h * 0.66), (w * 0.66, h * 0.8), (0.42, h * 0.9)]
    for i in range(len(ins)):
        a, b = ins[i], ins[(i + 1) % len(ins)]
        d, q = math.hypot(b[0] - a[0], b[1] - a[1]), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        m.at(MOVE((a[0] + b[0]) / 2, -0.34, (a[1] + b[1]) / 2) @ ROT(-q, "Y"))
        m.box((0, 0, 0), (d + 0.2, 0.4, 0.3), GOLD, 0.4, chamfer=0.1)
        m.at(Matrix())
    n = 7
    m.slab([(0.6, -0.42, 1.5)] + [(0.6 + 1.15 * math.cos(rad(90 * i / n)), -0.42, 1.5 + 1.15 * math.sin(rad(90 * i / n))) for i in range(n + 1)], 0.35, "yellow", None, 0.4)
    for a, L in ((8, 1.3), (32, 1.9), (56, 2.3), (80, 2.6)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        m.ribbon([(0.6 + 1.4 * c, -0.45, 1.5 + 1.4 * s), (0.6 + (1.4 + L * 0.45) * c, -0.55, 1.5 + (1.4 + L * 0.45) * s), (0.6 + (1.4 + L) * c, -0.45, 1.5 + (1.4 + L) * s)], [0.14, 0.44, 0], (0, -1, 0), 0.24, (GOLD, "yellow"), 0.4, 0.6)
    m.box((w, 0, 0.45), (1.5, 1.5, 0.9), BRONZE, 0.3, chamfer=0.18)
    m.gem((w, -0.55, h * 0.4), 0.42, 0.62, GOLD, 4, u=0.55)


def flood(m):  # light out of the open door over the floor to the viewer, and the light itself, foot at the origin
    m.ribbon([(0, 0.2, 0), (0, 0.2, 4.0), (0, 0.2, 8.4)], [2.4, 3.0, 1.0], (0, -1, 0), 0.3, ("white", "yellow"), 0.9, 0.7)
    for i in range(7):
        a = rad(-90 + 15 * (i - 3))
        c, s, L = math.cos(a), math.sin(a), 11.5 - 0.7 * abs(i - 3)
        m.ribbon([(0.36 * (i - 3), -0.2, 0.08), (0.36 * (i - 3) + 0.5 * L * c, 0.5 * L * s, 0.12), (0.36 * (i - 3) + L * c, L * s, 0.08)], [0.34, 0.85, 1.0], (0, 0, 1), 0.1, (GOLD, "fire") if i % 2 else WHITE, 0.8, 0.25)


def sun(m):  # stands overhead: coin with a rim of light and eight long rays
    coin(m, 2.2, "yellow")
    for i in range(8):
        a = rad(45 * i)
        c, s = math.cos(a), math.sin(a)
        L = 3.4 if i % 2 == 0 else 2.2
        m.ribbon([(2.3 * c, 0, 2.3 * s), ((2.3 + 0.3 * L) * c, -0.1, (2.3 + 0.3 * L) * s), ((2.3 + L) * c, 0, (2.3 + L) * s)], [0.4, 0.78, 0], (0, -1, 0), 0.4, (GOLD, "yellow"), 0.4, 0.8)


def gong(m):  # frame of cedar, a gold disc with a sun; foot at z = 0
    for s in (-1, 1):
        m.lathe([(0, 1.2, RED), (1.05, 1.2, RED), (1.35, 0, RED), (0, 0, RED)], 4, (s * 5.2, 0, 0), 45, 0.16)
        m.tube([(s * 5.2, 0, 1.0), (s * 4.6, 0, 8.4)], [0.85, 0.72], lambda t, k: m.g(RED, 0.14 + 0.1 * (k % 2)), 4)
        m.box((s * 5.05, 0, 1.6), (1.55, 1.55, 0.5), GOLD, 0.36, chamfer=0.12)
        m.box((s * 4.55, 0, 9.0), (1.7, 1.7, 1.5), RED, 0.24, chamfer=0.14)
        m.gem((s * 4.55, -0.95, 9.0), 0.55, 0.3, GOLD, 4, u=0.5)
        m.tube([(s * 4.4, 0, 9.2), (s * 2.0, 0, 9.9), (0, 0, 9.8)], [0.6, 0.55, 0.55], lambda t, k: m.g(RED, 0.18 + 0.1 * (k % 2)), 4)
    m.box((0, 0, 9.6), (1.0, 1.3, 1.5), GOLD, 0.4, chamfer=0.15)
    m.at(MOVE(0, 0, 4.9) @ ROT(90, "X"))
    r = 3.9
    m.lathe([(0, 0.5, "yellow"), (1.2, 0.42, "yellow"), (1.25, 0.3, GOLD), (r * 0.86, 0.3, GOLD), (r * 0.88, 0.48, GOLD), (r, 0.42, GOLD), (r, -0.42, BRONZE), (0, -0.42, BRONZE)], 26, u=0.34)
    m.at(MOVE(0, -0.42, 4.9))
    for i in range(12):
        a = rad(30 * i)
        c, s, L = math.cos(a), math.sin(a), 3.2 if i % 2 == 0 else 2.4
        m.ribbon([(1.2 * c, 0, 1.2 * s), (1.6 * c, -0.05, 1.6 * s), (L * c, 0, L * s)], [0.5, 0.62, 0], (0, -1, 0), 0.24, ("yellow", GOLD), 0.55, 0.5)
    m.at(Matrix())


def mallet(m):  # strikes to +Y; head at the origin
    m.orb((0, 0, 0), 1.35, "brass", 1, (1, 1.05, 1), 0.6, 0.3)
    m.tube([(0, -1.0, 0), (0, -6.0, 0.5)], [0.42, 0.42], lambda t, k: m.g(RED, 0.18 + 0.09 * (k % 3)), 7)
    for y, z in ((-1.6, 0.06), (-4.4, 0.34), (-6.0, 0.5)):
        m.at(MOVE(0, y, z) @ ROT(90, "X"))
        m.lathe([(0, 0.3, GOLD), (0.6, 0.3, GOLD), (0.6, -0.3, GOLD), (0, -0.3, GOLD)], 8, u=0.4)
    m.at(Matrix())


def heat(m):  # rings of heat on the floor
    for r, w, row in ((3.6, 0.7, "yellow"), (5.6, 0.9, GOLD), (7.9, 1.0, "fire")):
        for i in range(3):
            m.arc(r, 120 * i + 9 * r, 120 * i + 9 * r + 104, w, (row, "fire"), 0.3, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.2), lo=0.4, hi=0.6)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.46, 0], (0, -1, 0), 0.8, GLOW if i % 3 else WHITE, 0.8, 0.4)


PROPS = {"UtuDial": dial, "UtuFan": fan, "UtuBreak": breakout, "UtuEmblem": emblem, "UtuDiscs": discs, "UtuBeam": beam, "UtuSaw": saw, "UtuCut": cut, "UtuScales": balance, "UtuMark": mark,
         "UtuDoorR": door, "UtuDoorL": lambda m: m.place(MIRROR, door), "UtuFlood": flood, "UtuSun": sun, "UtuGong": gong, "UtuMallet": mallet, "UtuHeat": heat, "UtuBurst": burst}
