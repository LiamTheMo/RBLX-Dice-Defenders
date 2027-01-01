"""R18 Scorpion Man: dark shell with rust-red tips, warm sand, yellow venom. After its mockup sheet (_overhaul_v3/uruk/R18_die.png)."""
import random

from .kit import MOVE, ROT, V, Matrix, math

SHELL, TIP, SAND, VENOM = "root", "loam", "copper", ("yellow", "sun")
rad = math.radians


def claw(m, k=1.0):  # stands at the origin, bends over to -Y: three plates, dark below, rust above
    base = m.m.copy()
    P = [(0, 0.0, 0.0), (0, 0.75, 1.3), (0, 0.8, 2.7), (0, 0.0, 3.9), (0, -1.25, 4.4), (0, -2.3, 4.1)]
    R = [1.05, 1.15, 0.95, 0.72, 0.42, 0]
    for i in range(5):
        a, b, row, u = V(P[i]) * k, V(P[i + 1]) * k, SHELL if i < 3 else TIP, 0.24 + 0.08 * (i % 2)
        m.at(base)
        m.tube([a, a.lerp(b, 0.5), b], [R[i] * k * 1.04, (R[i] + R[i + 1]) / 2 * k * 1.08, R[i + 1] * k * (0.94 if i < 4 else 0)], lambda t, q, row=row, u=u: m.g(row, u + 0.1 * (q % 3)), 6)
    for i in (1, 2, 3):  # rust edge on the back
        m.spike(V(P[i]) * k + V((0, R[i] * 0.55 * k, 0)), (0, 0.8, 0.8), 0.42 * k, 0.75 * k, (0, 0, 0), (TIP, "rust"), 4)
    m.at(base)


def slabs(m, R, n, r, rise, seed_u=0.3):  # sand breaks up in flat plates
    for i in range(n):
        a = rad(360 * i / n + R.uniform(-9, 9))
        q = r * R.uniform(0.8, 1.15)
        c, s = math.cos(a), math.sin(a)
        m.spike((q * c, q * s, 0), (c * 0.75, s * 0.75, rise), 1.15, 2.1 * R.uniform(0.8, 1.2), (0, 0, 0), (SAND, "terra") if i % 2 else (SAND, SAND), 5, seed_u)


def nest(m):  # four claws bend over the die out of a heap of sand
    R = random.Random(2)
    slabs(m, R, 13, 2.9, 0.3)
    for a, k in ((58, 0.95), (122, 0.95), (12, 0.74), (168, 0.74)):
        m.at(ROT(a - 90, "Z") @ MOVE(0, 4.0, 0))
        claw(m, k)
    m.at(Matrix())
    for x, y, r in ((3.2, -3.9, 0.6), (-3.4, -3.6, 0.7), (4.6, -2.6, 0.34), (-1.2, -4.7, 0.36)):
        m.orb((x, y, 0.12), r, "yellow", 1, (1.2, 1, 0.45), 0.5)


def breakout(m):  # two great claws rise out of the sand
    R = random.Random(6)
    slabs(m, R, 16, 3.6, 0.42)
    slabs(m, R, 9, 2.1, 0.8, 0.45)
    for a in (4, 176):
        m.at(ROT(a - 90, "Z") @ MOVE(0, 4.3, -0.2))
        claw(m, 1.2)
    m.at(Matrix())
    m.cracks(0.4, 5.6, 9, "yellow", 0.6, 0.1, 4)
    for i in range(8):
        a = rad(45 * i + 20)
        m.chunk((4.4 * math.cos(a), 4.4 * math.sin(a), 1.5 + 2.4 * R.random()), 0.32, SAND, i, 0.5)


def tail(m, start, end, r0=1.0, n=6, R=3.0, sting=True, k=1.0):
    """Tail in the front plane: arc round the origin from angle start to end, plates as fat rings, ends in a sting."""
    pts = [(R * math.cos(rad(start + (end - start) * i / n)), R * math.sin(rad(start + (end - start) * i / n))) for i in range(n + 1)]
    for i in range(n):
        a, b = V((pts[i][0], 0, pts[i][1])), V((pts[i + 1][0], 0, pts[i + 1][1]))
        ra, rb = r0 * (1 - 0.42 * i / n), r0 * (1 - 0.42 * (i + 1) / n)
        m.tube([a, a.lerp(b, 0.25), a.lerp(b, 0.75), b.lerp(a, 0.04)], [ra * 0.66, ra * 1.08, rb * 1.05, rb * 0.62], lambda t, q, i=i: m.g(TIP, 0.18 + 0.12 * (q % 3) + 0.06 * (i % 2)), 7)
    if sting:
        t = rad(end + 90 * (1 if end > start else -1))
        e, d = V((pts[-1][0], 0, pts[-1][1])), V((math.cos(t), 0, math.sin(t)))
        inn = V((-pts[-1][0], 0, -pts[-1][1])).normalized()
        m.orb(e + d * 0.35 * r0, r0 * 0.78, TIP, 1, (0.95, 0.95, 1), 0.4)
        q = e + d * 0.8 * r0
        m.tube([q, q + d * 0.9 * r0 + inn * 0.12 * r0, q + d * 1.9 * r0 + inn * 0.75 * r0], [0.56 * r0, 0.36 * r0, 0], lambda t, j: m.g(SHELL, 0.2 + 0.12 * (j % 3)), 6)
        return q + d * 1.9 * r0 + inn * 0.75 * r0


def drop(m, c, k=1.0):
    c = V(c)
    m.lathe([(0, 1.5 * k, "yellow"), (0.3 * k, 0.7 * k, "yellow"), (0.62 * k, 0.0, "yellow"), (0.45 * k, -0.5 * k, "yellow"), (0, -0.68 * k, "yellow")], 8, (c.x, c.y, c.z), u=0.55)


def sign(m):  # tail curls over, a drop hangs from it, yellow rays
    m.at(MOVE(0, 0, 0.6))
    tip = tail(m, 215, -20, 0.95, 7, 1.9)
    m.at(Matrix())
    drop(m, (tip.x, tip.y - 0.1, tip.z + 0.6 - 1.7), 0.8)
    for i in range(14):
        a = rad(360 * i / 14 + 6)
        c, s, L = math.cos(a), math.sin(a), 2.1 if i % 2 else 1.2
        m.ribbon([(3.7 * c, 0.7, 3.7 * s), ((3.7 + 0.35 * L) * c, 0.6, (3.7 + 0.35 * L) * s), ((3.7 + L) * c, 0.7, (3.7 + L) * s)], [0.05, 0.36, 0], (0, -1, 0), 0.25, VENOM, 0.6, 0.6)


def halo(m):  # two sweeps of yellow light round it
    for a0, r, z in ((20, 4.0, 0.9), (200, 4.0, 0.9), (110, 3.6, 0.15), (290, 3.6, 0.15)):
        m.arc(r, a0, a0 + 130, 0.4, VENOM, 0.2, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, z), lo=0.5, hi=0.6)


def shot(m):  # end of the tail flies to -Y, a glowing drop at its point
    P = [(0, 2.4, 0.0), (0, 1.3, 0.55), (0, 0.1, 0.6), (0, -1.0, 0.2)]
    for i in range(3):
        a, b, r = V(P[i]), V(P[i + 1]), 0.42 + 0.14 * i
        m.tube([a, a.lerp(b, 0.3), a.lerp(b, 0.8), b], [r * 0.7, r * 1.1, r * 1.05, r * 0.7], lambda t, q, i=i: m.g(TIP, 0.2 + 0.12 * (q % 3)), 7)
    m.tube([(0, -0.9, 0.2), (0, -1.7, -0.2), (0, -2.5, -0.9)], [0.5, 0.34, 0], lambda t, q: m.g(TIP, 0.34 + 0.1 * (q % 2)), 6)
    m.tube([(0, -1.7, -0.3), (0, -2.5, -0.95), (0, -3.0, -1.4), (0, -3.3, -1.7)], [0.1, 0.42, 0.36, 0], lambda t, q: m.g("yellow", 0.5 + 0.1 * (q % 2)), 7)


def giant(m):  # arches over the enemy at the origin from the viewer's left, sting comes down on it; foot at z = 0
    m.at(MOVE(-3.1, 0, 4.6))
    tail(m, 215, 5, 1.75, 6, 3.6)
    m.at(Matrix())


def splash(m):  # sand plates and light round the spot
    R = random.Random(3)
    slabs(m, R, 12, 2.0, 0.28)
    m.cracks(0.4, 4.6, 9, "yellow", 0.7, 0.12, 7)
    for i in range(8):
        a = rad(45 * i + 15)
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(1.0 * c, 1.0 * s, 0.6), (1.9 * c, 1.9 * s, 1.7), (2.9 * c, 2.9 * s, 3.0 + 0.8 * math.sin(i * 2.1))], [0.1, 0.5, 0], (-c, -s, 0.7), 0.3, VENOM, 0.6, 0.6)
    for a in (35, 150, 260):
        m.chunk((3.4 * math.cos(rad(a)), 3.4 * math.sin(rad(a)), 0.9), 0.62, TIP, a, 0.34)


def storm(m):  # whirl of sand sheets on the floor, plates of shell in it
    R = random.Random(9)
    for i in range(11):
        a0, r0 = 33 * i, (3.0, 4.6, 6.2)[i % 3]
        P = []
        for j in range(9):
            t = j / 8
            a = rad(a0 + 125 * t)
            r = r0 + 1.5 * t + 0.25 * math.sin(j * 1.9 + i)
            P.append((r * math.cos(a), r * math.sin(a), 0.2 + (0.5, 0.9, 1.5)[i % 3] * (0.4 + t)))
        m.ribbon(P, [2.0 * math.sin(math.pi * (0.05 + 0.92 * j / 8)) for j in range(9)], (0, 0, 1), 0.4, (SAND, "terra") if i % 2 else (SAND, SAND), 0.3, 0.5)
    m.loop(2.0, 0.22, "terra", 20, u=0.4)
    for i in range(7):
        a = rad(51 * i + 10)
        r = 6.6 + 0.8 * R.random()
        m.at(MOVE(r * math.cos(a), r * math.sin(a), 1.2 + 1.3 * R.random()) @ ROT(51 * i + 100, "Z") @ ROT(60, "X"))
        m.tube([(0, 1.3, 0), (0, 0.2, 0.5), (0, -1.5, 0)], [0.25, 0.75, 0], lambda t, q, i=i: m.g(TIP if i % 3 == 0 else SHELL, 0.2 + 0.1 * (q % 3)), 5)
    m.at(Matrix())
    for i in range(14):
        a = rad(26 * i)
        m.chunk(((4 + 4 * R.random()) * math.cos(a), (4 + 4 * R.random()) * math.sin(a), 0.8 + 2 * R.random()), 0.24, SAND, i, 0.4)


def burst(m):
    for i in range(12):
        a = rad(30 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.48, 0], (0, -1, 0), 0.8, VENOM, 0.6, 0.5)


PROPS = {"ScoNest": nest, "ScoBreak": breakout, "ScoSign": sign, "ScoHalo": halo, "ScoShot": shot, "ScoGiant": giant, "ScoDrop": lambda m: drop(m, (0, 0, 0), 1.5), "ScoSplash": splash, "ScoStorm": storm, "ScoBurst": burst}
