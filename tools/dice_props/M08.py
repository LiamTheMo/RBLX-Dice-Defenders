"""M08 Maelstrom: violet whirlpool, black spirit orbs, pale wisps with hollow eyes, curling void wave, gripping shade hand, spiral seal, funnel with the diamond eye, giant spiral drill."""
from .kit import MOVE, ROT, V, Matrix, math

HOT = ("lilac", "violet")
MID = ("violet", "purple")
DEEP = ("purple", "shadow")


def pool(m):  # whirlpool on the floor: three layers of crescents turning inwards
    for r, n, w, rows, z in ((4.6, 3, 0.75, MID, 0.0), (3.6, 3, 0.85, HOT, 0.08), (2.5, 2, 0.7, DEEP, 0.0), (1.5, 2, 0.5, HOT, 0.05)):
        for i in range(n):
            m.arc(r, 360 * i / n + r * 40, 360 * i / n + r * 40 + 300 / n, w, rows, 0.22, 11, ((1, 0, 0), (0, 1, 0)), (0, 0, z), -0.7, peak=0.65, lo=0.2, hi=1.0)


def ball(m, r=0.85):
    m.orb((0, 0, 0), r, "void", 1, u=0.4, k=0.5)
    m.lathe([(r * 1.12, 0.05, "violet"), (r * 1.18, 0, "violet"), (r * 1.12, -0.05, "violet"), (r * 1.0, 0, "violet"), (r * 1.12, 0.05, "violet")], 12, u=0.75)


def orb(m):  # spirit orb with its crescent wake (orbits 3.4 studs from the die, moves to +X)
    ball(m)
    m.arc(3.4, -98, -188, 0.55, HOT, 0.3, 9, ((1, 0, 0), (0, 1, 0)), (0, 3.4, 0), peak=0.18, lo=1.0, hi=0.25, ends=(0.3, 0))


def wisp(m):  # spirit flying to -Y, hollow eyes in front, three tails
    m.orb((0, -0.2, 0), 0.95, "lilac", 1, (1, 1.05, 0.98), 0.72, 0.28)
    for x in (-0.36, 0.36):
        m.orb((x, -0.98, 0.3), 0.25, "void", 0, (0.8, 0.8, 1.25), 0.15, 0.2)
    for x, z, w, L in ((0, 0.1, 1.55, 5.2), (-0.55, 0.0, 0.95, 3.4), (0.55, 0.05, 0.95, 3.8)):
        s = x * 1.1 or 0.5
        m.ribbon([(x * 0.6, 0.0, z), (x, 1.0, z + 0.05), (x + s * 0.7, L * 0.55, z + 0.35), (x + s * 0.2, L, z + 0.05)], [w, w * 0.95, w * 0.5, 0], (0, 0, 1), 0.95, HOT, 1.0, 0.25)


def clash(m):  # big orb with a ring of rays, faces the viewer
    ball(m, 1.35)
    for i in range(16):
        a = math.tau * i / 16
        d = V((math.cos(a), 0, math.sin(a)))
        L = (4.6, 2.3, 3.2, 2.1)[i % 4]
        m.ribbon([d * 1.3, d * 1.9, d * L], [0.3, 0.55, 0], (0, -1, 0), 0.4, ("white", "lilac") if i % 2 else HOT, 1.0, 0.6)


def wave(m):  # curling wave seen from its side: runs to -X, 9 deep, foot at the origin
    P = [(6.5, 0.1), (4.2, 0.9), (2.4, 2.6), (1.3, 4.7), (-0.4, 6.4), (-2.8, 6.9), (-4.7, 5.8), (-5.2, 4.2), (-4.4, 3.0)]
    for i in range(5):
        y, k = (i - 2) * 1.75, 1.0 + 0.09 * math.sin(i * 2.3)
        for lift, w, rows, n in ((0.0, 1.0, (HOT, MID, HOT, DEEP, MID)[i], 9), (0.55, 0.45, ("white", "lilac") if i % 2 else HOT, 8 - i % 3)):
            pts = [V((x * k, y + 0.2 * math.sin(j + i), z * k)) for j, (x, z) in enumerate(P[:n])]
            pts = [p + V((-0.5, 0, 0.8)) * lift * math.sin(math.pi * j / (n - 1)) for j, p in enumerate(pts)]
            ws = [0.5, 1.5, 1.9, 2.0, 2.0, 1.8, 1.4, 0.9, 0][9 - n:] if lift else [0.7, 1.7, 1.95, 2.0, 2.0, 1.8, 1.4, 0.8, 0]
            m.ribbon(pts, [v * w for v in ws], (0, 0, 1), 0.4, rows, 0.1, 1.0, side=(0, 1, 0))
    for i in range(3):
        m.arc(3.0 + 0.9 * i, 150 + 40 * i, 290 + 40 * i, 0.7, HOT if i % 2 else MID, 0.25, 9, ((1, 0, 0), (0, 1, 0)), (-2.2, 0, 0.1), peak=0.6)
    for i in range(9):
        m.at(MOVE(-6.6 + 1.3 * i, 2.2 * math.sin(i * 2.2), 7.0 + 1.2 * math.sin(i * 1.7) - 0.45 * max(0, i - 4)) @ ROT(35 * math.sin(i * 3), "Y"))
        m.gem((0, 0, 0), 0.22, 0.65, "violet", u=0.65)
    m.at(Matrix())


def hand(m):  # shade hand reaching down, finger tips about the origin's height, sleeve of smoke above
    m.at(MOVE(0, 1.3, 4.6) @ ROT(162, "X") @ Matrix.Scale(1.15, 4))
    m.hand("purple", 27, 11, None, 0.42, 42)
    m.at(Matrix())
    for i, x in enumerate((-0.8, 0, 0.8)):
        m.ribbon([(x * 0.7, 1.1, 4.4), (x, 1.9, 5.8), (x * 1.6, 3.4, 6.6), (x * 2.2 + 0.4, 5.2, 6.0 + 0.5 * i)], [1.1, 1.3, 0.9, 0], (0, -0.5, 1), 0.7, DEEP if i % 2 else ("purple", "violet"), 0.35, 0.9)


def spiral(m):  # three-armed spiral mark, front plane
    for i in range(3):
        m.arc(0.25, 120 * i, 120 * i + 330, 0.62, ("white", "lilac") if i == 0 else HOT, 0.3, 14, grow=2.6, peak=0.75, lo=0.5, hi=1.0)
    m.orb((0, 0, 0), 0.4, "white", 0, u=0.7)


def funnel(m):  # tornado, foot at the origin, 9 tall, mouth 5 studs wide
    for i in range(6):
        P, W = [], []
        for j in range(12):
            t = j / 11
            a = math.radians(60 * i + 330 * t)
            r = 0.55 + 4.4 * t ** 1.9
            P.append((r * math.cos(a), r * math.sin(a), 0.1 + 7.2 * t))
            W.append((0.5 + 1.25 * t) * min(1, 6 * t + 0.2) * (1 if j < 11 else 0))
        m.ribbon(P, W, (0, 0.35, 1), 0.35, (HOT, DEEP, MID)[i % 3], 0.2, 1.0)
    for i in range(3):
        m.arc(4.9 + 0.35 * i, 120 * i, 120 * i + 105, 0.9, HOT if i else MID, 0.35, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 7.4 + 0.3 * i), peak=0.6)
    for i in range(3):
        m.arc(2.2 + i * 0.9, 120 * i, 120 * i + 150, 0.45, HOT, 0.2, 9, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.08), peak=0.6)


def eye(m):  # diamond eye, front plane
    lid = [(-3.0, 0), (-1.5, 1.05), (0, 1.45), (1.5, 1.05), (3.0, 0), (1.5, -1.05), (0, -1.45), (-1.5, -1.05)]
    m.plate(lid, 0.7, "violet", 0.35, "lilac", 0.62)
    m.plate([(0, 1.4), (0.8, 0), (0, -1.4), (-0.8, 0)], 1.1, "purple", 0.55, "shadow", 0.35)
    for s in (-1, 1):
        m.ribbon([(s * 2.9, 0, 0), (s * 1.6, 0, 1.45), (0, 0, 1.95), (-s * 0.6, 0, 1.95)], [0, 0.4, 0.45, 0], (0, -1, 0), 0.3, HOT, 0.7, 1.0)
        m.ribbon([(s * 2.9, 0, 0), (s * 1.6, 0, -1.4), (0, 0, -1.85)], [0, 0.35, 0], (0, -1, 0), 0.3, MID, 0.7, 1.0)


def drill(m):  # giant spiral along -Y from the origin, 21 long, tip ahead, orbs and wisps carried inside
    for i in range(4):
        P, W = [], []
        for j in range(26):
            t = j / 25
            a = math.radians(90 * i + 900 * t)
            r = 2.9 * math.sin(math.pi * min(1, 0.12 + 0.95 * t) ** 0.8) + 0.12
            P.append((r * math.cos(a), -1 - 16.5 * t, r * math.sin(a)))
            W.append(1.35 * min(1, 5 * t, 4.5 * (1 - t)))
        m.ribbon(P, [0 if w < 1e-6 else w for w in W], (0.05, -1, 0.05), 0.35, (HOT, MID, DEEP, MID)[i], 0.35, 1.0)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        m.ribbon([(1.1 * c, -15.5, 1.1 * s), (0.9 * c, -17.5, 0.9 * s), (0, -21.5, 0)], [0.3, 1.25, 0], (c, 0, s), 0.5, ("white", "lilac") if i % 2 else HOT, 0.7, 1.0)
        m.ribbon([(0, 0, 0), (0.7 * c, -2.5, 0.7 * s), (0.5 * c, -9, 0.5 * s), (0.3 * c, -16, 0.3 * s)], [0, 0.75, 0.6, 0], (c, 0, s), 0.4, DEEP if i % 2 else MID, 0.3, 0.9)
    for i, y in enumerate((-4.5, -9.0, -13.0)):
        a = 2.2 * i + 0.7
        m.place(MOVE(2.9 * math.cos(a), y, 2.9 * math.sin(a)), lambda q: ball(q, 0.6))
        m.place(MOVE(3.1 * math.cos(a + 2.6), y + 1, 3.1 * math.sin(a + 2.6)) @ Matrix.Scale(0.62, 4), wisp)


PROPS = {"MaelPool": pool, "MaelOrb": orb, "MaelWisp": wisp, "MaelClash": clash, "MaelWave": wave, "MaelHand": hand, "MaelSpiral": spiral, "MaelFunnel": funnel, "MaelEye": eye, "MaelDrill": drill}
