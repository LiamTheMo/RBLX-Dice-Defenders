"""C22 Reed Boatman: brown river with pale foam and cyan light, reeds and cattails, a boat of bundled reed. After its mockup sheet (_overhaul_v3/uruk/C22_die.png)."""
import random

from .kit import MOVE, ROT, V, Matrix, math
from .uruk import tuft

MUD, FOAM, REED, LIGHT = "terra", "bone", "sand", ("cyan", "white")
rad = math.radians


def foam(m, P, w=0.5, up=(0, 0, 1)):  # lumpy crest of foam along a path
    Q = [V(P[i]).lerp(V(P[i + 1]), k / 3) for i in range(len(P) - 1) for k in range(3)] + [V(P[-1])]
    n = len(Q)
    m.ribbon(Q, [0 if i in (0, n - 1) else w * (1.15 + 0.55 * math.sin(i * 2.2)) for i in range(n)], up, w * 0.8, (FOAM, "white"), 0.55, 0.45)


def pond(m):  # muddy pool with stones, reeds and cattails round the die
    R = random.Random(5)
    m.lathe([(0, 0.16, "wood"), (3.7, 0.16, "wood"), (3.8, 0, "wood"), (0, -0.02, "wood")], 20, u=0.4, k=0.1)
    for r, a0, a1 in ((2.6, 20, 150), (3.1, 190, 330), (2.2, 210, 300)):
        m.arc(r, a0, a1, 0.2, (MUD, FOAM), 0.1, 10, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.2), lo=0.5, hi=0.6)
    for i in range(17):
        a = rad(360 * i / 17)
        r = 4.2 + R.uniform(-0.15, 0.2)
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 0.38) @ ROT(math.degrees(a) + R.uniform(-15, 15), "Z"))
        m.box((0, 0, 0), (R.uniform(0.9, 1.3), 1.45, R.uniform(0.75, 1.15)), "bark", 0.4 + 0.14 * R.random(), chamfer=0.26)
    m.at(Matrix())
    for i, (a, h) in enumerate(((38, 3.4), (142, 3.2), (-32, 2.3), (212, 2.5))):
        x, y = 4.0 * math.cos(rad(a)), 4.0 * math.sin(rad(a))
        tuft(m, x, y, h * 0.8, 7, i * 1.7, 0.2, ("meadow", "moss"))
        for q in range(2):
            t = V((x + (0.7 if x > 0 else -0.7) * (0.4 + 0.5 * q), y + 0.2 - 0.6 * q, h + 0.5 - 0.7 * q))
            m.tube([(x, y - 0.3 * q, 0.2), t], [0.1, 0.08], lambda u, k: m.g("moss", 0.45), 4)
            d = (t - V((x, y - 0.3 * q, 0.2))).normalized()
            m.tube([t, t + d * 0.15, t + d * 0.95, t + d * 1.1], [0.1, 0.24, 0.22, 0], lambda u, k: m.g("copper", 0.34 + 0.12 * (k % 2)), 6)


def splash(m):  # crown of brown water with foam on its lips, cyan light in it
    n = 9
    for i in range(n):
        a = rad(360 * i / n + 10)
        c, s = math.cos(a), math.sin(a)
        h = 3.3 + 1.2 * math.sin(i * 2.4) * (1 if s > -0.2 else 0.3) - (0.9 if s < -0.4 else 0)
        P = [(2.2 * c, 2.2 * s, 0), (2.7 * c, 2.7 * s, h * 0.5), (3.6 * c, 3.6 * s, h * 0.95), (4.7 * c, 4.7 * s, h * 0.98), (5.4 * c, 5.4 * s, h * 0.66)]
        m.ribbon(P, [2.6, 2.3, 1.7, 1.1, 0], (-c, -s, 0.6), 0.6, (MUD, "wood") if i % 2 else ("wood", MUD), 0.28, 0.45)
        e = V((-s, c, 0))
        T = V((4.1 * c, 4.1 * s, h * 1.06))
        foam(m, [T - e * 1.0 - V((0.7 * c, 0.7 * s, 0.5)), T - e * 0.4, T + V((0.9 * c, 0.9 * s, -0.1)), T + e * 0.45, T + e * 1.0 - V((0.7 * c, 0.7 * s, 0.5))], 0.42)
        b = a + rad(180 / n)
        c, s = math.cos(b), math.sin(b)
        m.ribbon([(3.0 * c, 3.0 * s, 0.1), (3.5 * c, 3.5 * s, 0.9), (4.0 * c, 4.0 * s, 1.9)], [0.9, 0.6, 0], (-c, -s, 0.6), 0.3, LIGHT, 0.4, 0.7)
    m.hoop(5.3, 2.4, 0.24, "wood", 26, u=0.42, wob=lambda i: 1 + 0.06 * math.sin(i * 1.9))
    m.hoop(5.6, 0.34, 0.36, FOAM, 26, u=0.5, wob=lambda i: 1 + 0.07 * math.sin(i * 2.3))


def boat(m, k=1.0):  # bundled reed, both ends curl up, bow to -Y, floats on z = 0
    base = m.m.copy()
    m.at(base @ Matrix.Diagonal((k, k, k, 1)))
    ends = [(-3.5, 2.5, 0.12), (-3.0, 1.35, 0.42), (-1.9, 0.62, 0.62), (0, 0.4, 0.68), (1.9, 0.62, 0.62), (3.0, 1.35, 0.42), (3.5, 2.5, 0.12)]
    for lane, (x, dz) in enumerate(((0, -0.35), (0.55, -0.1), (-0.55, -0.1), (0.98, 0.32), (-0.98, 0.32))):
        P = [(x * min(1, 0.25 + 1.25 * r / 0.68) * (0.2 if abs(y) > 3.2 else 1), y, z + dz * r / 0.68) for y, z, r in ends]
        m.tube(P, [r * 0.62 + 0.05 for _, _, r in ends], lambda t, q, lane=lane: m.g(REED, 0.3 + 0.12 * ((q + lane) % 3)), 6)
    for y in (-1.5, 1.5):
        m.at(base @ Matrix.Diagonal((k, k, k, 1)) @ MOVE(0, y, 0.62) @ ROT(90, "X"))
        m.hoop(1.42, 0.24, 0.4, "loam", 14, z=-0.2, a0=170, a1=370, u=0.3)
    m.at(base)


def paddle(m):  # along Z, blade down
    m.tube([(0, 0, 2.6), (0, 0, -1.2)], [0.2, 0.2], lambda t, q: m.g("copper", 0.4 + 0.1 * (q % 3)), 6)
    m.box((0, 0, 2.7), (1.1, 0.42, 0.42), REED, 0.5, chamfer=0.25)
    m.slab([(-0.2, 0, -1.0), (0.2, 0, -1.0), (0.6, 0, -1.9), (0.45, 0, -2.8), (-0.45, 0, -2.8), (-0.6, 0, -1.9)], 0.34, "copper", None, 0.42)


def sign(m):  # the boat with the paddle across, a wave below, cyan rays
    m.at(MOVE(0, 0.3, -0.2) @ ROT(90, "Z") @ ROT(12, "Y"))
    boat(m, 0.95)
    m.at(MOVE(0.3, -1.5, 0.7) @ ROT(-34, "Y"))
    paddle(m)
    m.at(Matrix())
    m.ribbon([(-3.0, -0.9, -1.4), (-1.6, -1.0, -1.0), (0.2, -1.0, -1.25), (1.9, -1.0, -0.95), (3.3, -0.9, -0.5)], [0, 0.9, 1.1, 0.8, 0], (0, -1, 0.2), 0.4, ("cyan", "sea"), 0.5, 0.5)
    for i in range(12):
        a = rad(30 * i + 10)
        c, s, L = math.cos(a), math.sin(a), 2.0 if i % 2 else 1.1
        m.ribbon([(3.9 * c, 0.8, 3.9 * s), ((3.9 + 0.6 * L) * c, 0.7, (3.9 + 0.6 * L) * s), ((3.9 + L) * c, 0.8, (3.9 + L) * s)], [0.05, 0.4, 0.1], (0, -1, 0), 0.26, ("cyan", "white"), 0.4, 0.6)


def halo(m):  # ripples of cyan light with four hooks
    m.hoop(3.4, 0.24, 0.12, "cyan", 32, z=0.02, u=0.55)
    for i in range(4):
        m.arc(4.4, 90 * i + 12, 90 * i + 84, 0.5, LIGHT, 0.14, 9, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.1), grow=0.5, lo=0.4, hi=0.5)


def spear(m):  # fishing spear to -Y, three teeth, light beside it
    m.tube([(0, 2.8, 0), (0, -1.3, 0)], [0.13, 0.14], lambda t, q: m.g("copper", 0.4 + 0.12 * (q % 3)), 6)
    m.at(ROT(90, "X"))
    m.lathe([(0, 1.7, REED), (0.26, 1.7, REED), (0.26, 0.9, REED), (0, 0.9, REED)], 7, u=0.45)
    m.at(Matrix())
    m.spike((0, -1.5, 0), (0, -1, 0), 0.3, 2.0, (0, 0, 0), ("steel", "white"), 4, 0.4)
    for s in (-1, 1):
        m.tube([(0, -1.5, 0), (s * 0.55, -2.0, 0), (s * 0.5, -3.0, 0)], [0.16, 0.18, 0], lambda t, q: m.g("steel", 0.55 + 0.12 * (q % 2)), 4)
        m.ribbon([(s * 0.25, 3.6, 0.1), (s * 0.75, 1.6, 0.2), (s * 0.4, -0.6, 0.1)], [0, 0.32, 0], (0, 0, 1), 0.14, LIGHT, 0.4, 0.6)


def wake(m):  # the boat rides its own wave to -Y, foot at z = 0
    m.at(MOVE(0, -0.9, 1.75) @ ROT(-9, "X"))
    boat(m, 1.2)
    m.at(Matrix())
    for s in (-1, 1):
        A = [(s * 0.2, -4.9, 0.5), (s * 1.5, -3.0, 1.75), (s * 2.6, -0.4, 1.35), (s * 3.6, 2.8, 0.8), (s * 4.4, 6.4, 0.15)]  # bow wave
        m.ribbon(A, [0.6, 2.2, 2.6, 2.2, 0], (s * 0.45, 0, 1), 0.7, ("wood", MUD), 0.34, 0.3)
        foam(m, [V(p) + V((s * 0.5, -0.2, 0.42)) for p in A[:4]], 0.46)
        B = [(s * 0.6, 0.5, 0.7), (s * 1.3, 3.0, 0.9), (s * 1.9, 6.0, 0.4), (s * 2.3, 8.2, 0.1)]
        m.ribbon(B, [1.6, 2.0, 1.4, 0], (0, 0, 1), 0.5, (MUD, "wood"), 0.4, 0.34)
        foam(m, [V(p) + V((0, 0, 0.36)) for p in B[1:]], 0.3)
        m.ribbon([(s * 2.0, -1.0, 1.95), (s * 2.6, 1.6, 1.5), (s * 3.1, 4.2, 0.9)], [0, 0.42, 0], (0, 0, 1), 0.2, LIGHT, 0.4, 0.6)
    for i in range(7):
        m.chunk((-1.8 + 0.6 * i, -4.6 - 0.5 * math.sin(i * 1.9), 2.3 + 1.1 * abs(math.sin(i * 2.7))), 0.24, "wood", i, 0.5)


def tide(m):  # a tongue of river along X that rolls to -X; front edge and both sides carry foam
    N = 14
    edge = [(-9.6, 0.0), (-9.2, 2.6), (-7.8, 4.6)] + [(-6 + 1.6 * j, 5.2 + 0.4 * math.sin(j * 1.9)) for j in range(N - 4)] + [(9.8, 3.0), (10.6, 0.0)]
    for s in (-1, 1):  # bed of the river, one half on each side
        P = [(x, s * y) for x, y in edge]
        top, bot = [(x, y, 0.75) for x, y in P], [(x * 1.02, y * 1.04, 0) for x, y in P]
        m.lit(top if s < 0 else top[::-1], "wood", (0, 0, 1), 0.42)
        for j in range(len(P) - 1):
            m.lit([bot[j], bot[j + 1], top[j + 1], top[j]], "wood", (P[j][0] + P[j + 1][0], P[j][1] + P[j + 1][1], 0.2), 0.16)
    for i in range(6):  # swells across the road
        x, h = -7.8 + 3.0 * i, 1.9 - 0.14 * i
        P = [(x + 1.3 * math.cos(q * 0.55) - 0.9, -4.5 + 1.125 * q, 0.55 + (h - 0.5) * math.sin(math.pi * (0.08 + 0.84 * q / 8)) + 0.18 * math.sin(q * 2 + i)) for q in range(9)]
        m.ribbon(P, [0.8] + [2.5] * 7 + [0.8], (-0.45, 0, 1), 0.7, (("wood", MUD), (MUD, "wood"))[i % 2], 0.3, 0.3)
        foam(m, [(px - 0.9, py, pz + 0.3) for px, py, pz in P[:: 2]], 0.5 if i == 0 else 0.26)
    for s in (-1, 1):
        foam(m, [(x, s * y, 0.85) for x, y in edge[:-1]], 0.5)
    R = random.Random(8)
    for i in range(8):
        x, y = R.uniform(-7, 5), R.uniform(-3.4, 3.4)
        m.ribbon([(x, y, 2.1), (x + 1.5, y + 0.2, 2.3), (x + 3.2, y, 2.05)], [0, 0.34, 0], (0, 0, 1), 0.18, LIGHT, 0.4, 0.6)


def burst(m):  # splash with cyan light
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.5, 0], (0, -1, 0), 0.8, LIGHT if i % 3 == 0 else (MUD, FOAM), 0.45, 0.5)


PROPS = {"BotPond": pond, "BotSplash": splash, "BotSign": sign, "BotHalo": halo, "BotSpear": spear, "BotWake": wake, "BotTide": tide, "BotBurst": burst}
