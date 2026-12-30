"""S09 Ashtara, morning star: silk that is pink outside and teal inside with a golden hem, and golden light. After her mockup sheet (_overhaul_v3/uruk/S09_die.png)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .uruk import beast, cloth, flare, silk

GOLD, PINK = ("sun", "gold"), ("hot", "cerise")
rad = math.radians


def star(m, keep=0):  # keep -1 / 1: only the left / right half
    for i in range(8):
        a = rad(45 * i + (22.5 if keep else 0))
        c, s = math.cos(a), math.sin(a)
        if keep and c * keep < 0:
            continue
        L = 3.4 if i % 2 == 0 else 2.5
        m.ribbon([(0.55 * c, 0, 0.55 * s), (1.2 * c, -0.05, 1.2 * s), (L * c, 0, L * s)], [0.5, 0.98, 0], (0, -1, 0), 0.6, GOLD if i % 2 == 0 else PINK, 0.5, 0.95)
    if keep:
        m.arc(0.95, -90 if keep > 0 else 90, 90 if keep > 0 else 270, 0.5, ("teal", "gold"), 0.6, 6, ends=(0.8, 0.8))
    else:
        m.at(ROT(90, "X"))
        m.lathe([(0, 0.6, "white"), (0.3, 0.55, "teal"), (0.62, 0.42, "teal"), (0.72, 0.34, "gold"), (0.98, 0, "gold"), (0.78, -0.3, "gold"), (0, -0.4, "teal")], 12, u=0.5)
        m.at(Matrix())


def crescent(m):  # a golden moon that lies open, a tassel on each horn: the star sits in it
    m.arc(2.9, 196, 344, 1.25, GOLD, 0.6, 14, ends=(0.12, 0.12), lo=0.5, hi=0.75)
    for s in (-1, 1):
        x, z = s * 2.9 * math.cos(rad(16)), -2.9 * math.sin(rad(16))
        m.orb((x, 0, z), 0.3, "gold", 0)
        m.gem((x, 0, z - 1.25), 0.42, 0.95, "hot", 6)
        m.box((x, 0, z - 0.4), (0.3, 0.3, 0.24), "gold")


def silks(m):  # two sashes go round the die, each turns over once
    for a0, z0, z1, k in ((38, 5.0, 1.2, 1.0), (208, 1.0, 4.2, 0.85)):
        n = 17
        P, W, N = [], [], []
        for i in range(n):
            t = i / (n - 1)
            q = rad(a0 + 165 * t)
            r = 3.5 + 0.55 * math.sin(math.tau * t)
            out = V((math.cos(q), math.sin(q), 0))
            turn = rad(78) * math.sin(math.tau * (t - 0.12))
            P.append(out * r + V((0, 0, z0 + (z1 - z0) * t + 0.7 * math.sin(math.tau * t * 1.15))))
            N.append(out * math.cos(turn) + V((0, 0, 1)) * math.sin(turn))
            W.append(1.55 * k * math.sin(math.pi * (0.05 + 0.92 * t)))
        silk(m, P, W, N)


def twinkles(m):
    for x, y, z, r in ((3.1, -1.6, 4.9, 0.95), (-3.3, -0.6, 2.3, 0.7), (1.2, 3.2, 3.4, 0.6), (-1.0, -3.4, 0.9, 0.5)):
        m.at(MOVE(x, y, z))
        flare(m, r, 1.5, GOLD, r * 0.36)
    m.at(Matrix())


def curtain(m, torn=False):  # to the right of the middle; gathered above, swept away below, its lining shows on the inside
    for front, back, x0, y0, wide in (("hot", "sea", 0.0, 0.0, 1.0), ("sea", "hot", -1.15, 0.45, 0.5)):
        rows, n, c = [], 13, 9
        for i in range(n):
            t = i / (n - 1)
            z = 10.5 - 10.4 * t
            mid = 1.6 + 1.3 * t + 5.0 * t ** 3
            w = (1.3 + 2.0 * math.sin(math.pi * min(1, t * 0.72)) + 1.4 * t) * wide
            row = []
            for j in range(c):
                u = j / (c - 1) - 0.5
                cut = 1.7 * abs(math.sin(j * 2.2 + 0.6)) * t ** 4 if torn else 0
                row.append((x0 + mid + w * u + 0.12 * math.sin(i * 0.9), y0 + (0.16 + 0.34 * t) * math.cos(j * math.pi * 0.98) + 0.25 * math.sin(3 * t), z + (cut if torn else 0) - 0.5 * u * t))
            rows.append(row)
        cloth(m, rows, 0.12, front, back, "gold", 0.36, 0.38)


def shard(m):  # a golden star that flies point first, to -Y
    for a, L, w in ((270, 2.7, 1.0), (90, 1.9, 0.8), (0, 1.5, 0.75), (180, 1.5, 0.75), (315, 0.95, 0.5), (225, 0.95, 0.5), (45, 0.95, 0.5), (135, 0.95, 0.5)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        m.ribbon([(0, 0, 0), (L * 0.3 * c, L * 0.3 * s, 0), (L * c, L * s, 0)], [w * 0.7, w, 0], (0, 0, 1), 1.0, GOLD, 0.55, 1.0)


def spark(m):  # the blow: a burst of thin rays
    for i in range(12):
        a = rad(30 * i + 8 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.2, 1.7, 2.4)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (0.9 * c, 0, 0.9 * s), (L * c, 0, L * s)], [0.3, 0.42, 0], (0, -1, 0), 0.8, GOLD, 1.0, 0.5)
    m.orb((0, 0, 0), 0.55, "yellow", 0, u=0.8)


def weave(m):  # one long sash winds along X round whoever stands there (origin on its axis: `pitch` lets it run through)
    n = 46
    P, W, N = [], [], []
    for i in range(n):
        t = i / (n - 1)
        q = math.tau * 1.75 * t + 0.6
        out = V((0, math.sin(q), math.cos(q)))
        P.append(V((-11 + 22 * t, 0, 0)) + V((0, out.y * 2.9, out.z * 1.9)))
        N.append(out)
        W.append(2.1 * math.sin(math.pi * (0.04 + 0.92 * t)) ** 0.7)
    silk(m, P, W, N, 0.12)


def whirl(m):  # seven sashes turn like a pinwheel round the enemies
    for i in range(7):
        n = 12
        P, W, N = [], [], []
        for j in range(n):
            t = j / (n - 1)
            q = rad(360 * i / 7 + 88 * t)
            r = 3.9 + 4.6 * t ** 1.3
            out = V((math.cos(q), math.sin(q), 0))
            P.append(out * r + V((0, 0, 0.7 + 3.0 * math.sin(math.pi * 0.62 * t))))
            N.append(out * -0.2 + V((0, -0.35, 1)))
            W.append(2.3 * math.sin(math.pi * (0.05 + 0.92 * t)) ** 0.8)
        silk(m, P, W, N, 0.12, *(("hot", "sea") if i % 3 != 1 else ("sea", "hot")))
    m.loop(4.4, 0.12, "sun", 36, u=0.7)


def lion(m):  # a leap to -Y, sashes stream from its mane and its back
    m.at(MOVE(0, 0, 1.0) @ ROT(-7, "X") @ Matrix.Diagonal((0.95, 1.3, 0.95, 1)))
    beast(m, "lion", GOLD, glow="fire", run=0, leap=62)
    m.at(MOVE(0, 0, 1.0) @ ROT(-7, "X") @ Matrix.Diagonal((0.95, 1.3, 0.95, 1)))
    for ring, (r, y, L, w) in enumerate(((0.45, -2.35, 1.5, 0.62), (0.6, -2.0, 2.0, 0.75), (0.62, -1.5, 2.1, 0.75))):  # a mane that blows back
        for i in range(9):
            a = math.tau * (i + 0.5 * (ring % 2)) / 9
            d = V((math.cos(a), 0, math.sin(a)))
            b = V((0, y, 3.3)) + d * r
            m.ribbon([b, b + d * 0.62 + V((0, L * 0.35, 0.05)), b + d * 0.7 + V((0, L * 0.7, 0.2)), b + d * 0.5 + V((0, L, 0.42))], [0.4, w, w * 0.7, 0], d, 0.3, ("sun", "orange") if ring == 1 else GOLD, 0.4, 1.0)
    for x, y0, z0, L, up, back in ((0.75, -1.4, 4.0, 7.6, 1.0, "sea"), (-0.7, -1.2, 3.6, 6.4, 0.2, "sea"), (0.1, 1.9, 3.3, 6.8, 0.0, "hot")):
        n = 13
        P = [(x + 0.7 * math.sin(i * 0.55 + x), y0 + L * i / (n - 1), z0 + 0.7 + up * i / (n - 1) + 0.75 * math.sin(i * 0.7 + x * 3)) for i in range(n)]
        N = [(1, 0.2 * math.cos(i * 0.7), 0.75 * math.sin(i * 0.6 + 1)) for i in range(n)]
        silk(m, P, [1.35 * math.sin(math.pi * (0.1 + 0.86 * i / (n - 1))) for i in range(n)], N, 0.1, *(("hot", "sea") if back == "sea" else ("sea", "hot")))
    m.at(Matrix())


def road(m):  # light along the road, X
    m.ribbon([(-14, 0, 0.08), (-8, 0, 0.12), (8, 0, 0.12), (14, 0, 0.08)], [0, 1.5, 1.5, 0], (0, 0, 1), 0.14, GOLD, 0.8, 0.8)
    for y, x0, x1 in ((1.6, -9, 4), (-1.7, -4, 11), (2.3, 2, 9)):
        m.ribbon([(x0, y, 0.06), ((x0 + x1) / 2, y, 0.1), (x1, y, 0.06)], [0, 0.34, 0], (0, 0, 1), 0.1, GOLD, 0.5, 0.9)


def ground(m):  # a burst of light on the floor, one ray towards the viewer is longer
    m.loop(5.2, 0.13, "sun", 36, u=0.6)
    for i in range(24):
        a = rad(15 * i - 90)
        c, s = math.cos(a), math.sin(a)
        L = 6.6 if i == 0 else (5.6, 2.3, 3.4, 2.0, 4.6, 2.3)[i % 6]
        w = (1.15, 0.3, 0.55, 0.3, 0.85, 0.3)[i % 6]
        m.ribbon([(0.4 * c, 0.4 * s, 0.1), (L * 0.3 * c, L * 0.3 * s, 0.2), (L * c, L * s, 0.06)], [0.3, w, 0], (0, 0, 1), 0.3, GOLD, 1.0, 0.35)
    m.lathe([(0, 0.5, "white"), (0.7, 0.34, "yellow"), (1.0, 0, "gold"), (0, -0.02, "gold")], 12, u=0.7)


def fall(m):  # the morning star faces the viewer and comes down on its longest ray
    m.at(MOVE(0, 0, 5.4))
    for i in range(8):
        a = rad(45 * i)
        c, s = math.cos(a), math.sin(a)
        L = 5.2 if i == 6 else 4.0 if i % 2 == 0 else 2.7
        m.ribbon([(0.4 * c, 0, 0.4 * s), (1.3 * c, 0, 1.3 * s), (L * c, 0, L * s)], [0.7, 1.35 if i % 2 == 0 else 1.0, 0], (0, -1, 0), 1.1, GOLD, 0.45, 1.0)
    m.orb((0, 0, 0), 1.0, "yellow", 0, u=0.7)
    m.at(Matrix())


def eight(m):  # eight lights stand on a ring
    m.loop(8.2, 0.12, "sun", 48, u=0.7)
    for i in range(8):
        a = rad(45 * i - 90)
        m.at(MOVE(8.2 * math.cos(a), 8.2 * math.sin(a), 1.3))
        flare(m, 1.7, 1.75, GOLD, 0.62)
    m.at(Matrix())


PROPS = {"IshHalfL": lambda m: star(m, -1), "IshHalfR": lambda m: star(m, 1), "IshCrescent": crescent, "IshVeils": silks, "IshTwinkles": twinkles,
         "IshCurtainL": lambda m: (m.at(MIRROR), curtain(m)), "IshCurtainR": curtain, "IshShard": shard, "IshSpark": spark, "IshWeave": weave, "IshWhirl": whirl, "IshLion": lion,
         "IshRoad": road, "IshFloor": ground, "IshFall": fall, "IshEight": eight}
