"""Boss W4B2 Four-Hand Sovereign, in match studs (boss 12 tall, die 4): basalt with lava in its seams, flames, burning footprints, the frozen heart in its claws, the gold sun."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
FIRE = ("fire", "ember")


def tongue(m, at, r, h, bend=(0, 0, 0), rows=FIRE, n=5, lo=0.35):
    m.spike(at, (0, 0, 1), r, h, bend, rows, n, lo)


def blaze(m, at, k, turn=0):  # layered fire: dark tongues outside, bright heart
    c = V(at)
    for i in range(5):
        d = P(turn + 72 * i, 1)
        tongue(m, c + d * 0.75 * k, 0.72 * k, (2.9 + 0.9 * (i % 2)) * k, d * -0.5 * k + V((0.35 * k * (-1) ** i, 0, 0)), ("ember", "orange"))
    tongue(m, c, 0.95 * k, 5.6 * k, (0.7 * k, 0, 0), ("orange", "fire"), 6, 0.5)
    tongue(m, c + V((-0.35 * k, -0.7 * k, 0)), 0.62 * k, 3.4 * k, (-0.3 * k, 0.2 * k, 0), ("yellow", "fire"), 5, 0.55)


def seam(m, a, prof, r=0.2, seed=0):  # lava running down the outside of a cone; prof(t) -> (radius, height)
    pts = []
    for i in range(6):
        t = i / 5
        rr, z = prof(t)
        pts.append(P(a + 9 * math.sin(2.3 * i + seed), rr + 0.02, z))
    m.tube(pts, [r * (0.75 + 0.5 * t / 5) for t in range(6)], lambda t, k: m.g("fire", 0.5 + 0.12 * (k % 3)), 4)


def mount(m, R, r, h, n, seams, seed=0, front=1.0):
    """Faceted volcano: n buttresses between foot radius R and crater radius r."""
    prof = lambda t: (r + (R - r) * t ** 1.35, h * (1 - t))
    rings = []
    for j, t in enumerate((0, 0.34, 0.7, 1)):
        rr, z = prof(t)
        rings.append([P(360 * i / n, rr * (1 + 0.16 * (-1) ** i * t), z + (0.35 * h * 0.12 * math.sin(i * 2.4 + seed) if j == 0 else 0)) for i in range(n)])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            c = (a[i] + a[j] + b[i] + b[j]) / 4
            out = V((c.x, c.y, 0.6 * R))
            m.lit([a[i], a[j], b[j]], "basalt", out, 0.42, 0.45)
            m.lit([a[i], b[j], b[i]], "basalt", out, 0.42, 0.45)
    lip = [p * 0.72 + V((0, 0, p.z * 0.28 - 0.1 * h)) for p in rings[0]]
    for i in range(n):
        j = (i + 1) % n
        m.lit([rings[0][i], rings[0][j], lip[j], lip[i]], "ember", (0, 0, 1), 0.5, 0.3)
    m.face(lip, m.g("fire", 0.72))
    m.face([V((p.x, p.y, 0)) for p in rings[-1]][::-1], m.g("coal", 0.2))
    for i in range(seams):
        seam(m, 360 * i / seams - 90 + 180 / seams, lambda t: (prof(t)[0] * (1 - 0.02 * t), prof(t)[1] + 0.04), 0.035 * R + 0.06, i + seed)


def vent(m):  # small volcano behind a die (floor at the origin; the die stands at the origin)
    m.at(MOVE(0, 2.9, 0))
    mount(m, 3.5, 1.15, 4.1, 9, 5, 1)
    m.at(Matrix())
    for x, y, r, s in ((-3.4, -0.6, 0.85, 1), (3.5, -0.2, 0.75, 2), (2.7, -2.7, 0.5, 3), (-2.6, -2.8, 0.55, 4)):
        m.chunk((x, y, r * 0.4), r, "basalt", s, 0.45)
    m.cracks(2.6, 4.6, 7, "fire", 0.3, 0.12, 3)


def fire(m):  # the fire that stands in it (its foot at the origin, 5.6 tall)
    blaze(m, (0, 0, 0), 1.0)


def wreath(m):  # tongues of flame bent round a die (floor at the origin, 9 wide)
    for a, h in ((-170, 4.4), (-10, 4.6), (150, 5.6), (30, 5.4), (-128, 2.6), (-52, 2.8)):
        d = P(a, 1)
        m.ribbon([d * 3.0, d * 3.9 + V((0, 0, h * 0.3)), d * 3.9 + V((0, 0, h * 0.65)), d * 3.0 + V((0, 0, h))], [0.5, 1.7, 1.3, 0], d, 0.7, ("fire", "orange"), 0.35, 0.85)


def footprint(m):  # burning footprint pressed into the floor (floor at the origin, toes to -Y, 8 long)
    m.at(MOVE(0, 1.0, 0) @ Matrix.Diagonal((1, 1.25, 1, 1)))
    m.lathe([(0, 0.34, "yellow"), (1.2, 0.3, "fire"), (1.75, 0.2, "fire")], 9, u=0.62)
    m.at(Matrix())
    for x, y, r in ((-1.75, -1.95, 0.55), (-0.62, -2.7, 0.66), (0.62, -2.7, 0.66), (1.75, -1.95, 0.55)):
        m.orb((x, y, 0.12), r * 1.45, "basalt", 0, sq=(1, 1.2, 0.22), u=0.45)
        m.orb((x, y, 0.24), r, "fire", 0, sq=(1, 1.2, 0.35), u=0.7)
    for i in range(9):  # kerb of broken floor round the heel
        a = -28 + 236 * i / 8
        d = V((2.2 * math.cos(math.radians(a)), 1.0 + 2.7 * math.sin(math.radians(a)), 0))
        m.at(MOVE(*d) @ ROT(a + 90, "Z") @ ROT(-14, "X"))
        m.box((0, 0, 0.2), (1.5 + 0.3 * (i % 2), 0.95, 0.7), "basalt", 0.45, chamfer=0.16)
    m.at(Matrix())
    m.cracks(3.0, 5.0, 7, "fire", 0.34, 0.1, 8)


def mountain(m):  # the great volcano that rises behind him (floor at the origin, 25 wide, 14 tall)
    mount(m, 11.5, 3.4, 12.5, 13, 7, 2)
    for i, (a, r, s) in enumerate(((-160, 12, 1.9), (-20, 12.2, 2.1), (-128, 11.6, 1.2), (-55, 11.8, 1.3), (175, 12.5, 1.4), (5, 12.8, 1.4))):
        m.chunk(tuple(P(a, r, s * 0.4)), s, "basalt", i, 0.45)


def plume(m):  # fire over the great crater (its foot at the origin, 11 tall)
    blaze(m, (0, 0, 0), 2.0, 20)


def meteor(m):  # burning rock, flying to -Y (centre at the origin)
    m.chunk((0, 0, 0), 1.7, "basalt", 6, 0.42)
    for a, b, c in ((20, 0.1, 0.4), (140, -0.3, 1.2), (250, 0.4, 2.2)):
        m.arc(1.62, a, a + 95, 0.3, ("fire", "fire"), 0.35, 5, ((1, 0, 0), (0, math.cos(c), math.sin(c))), (0, 0, 0), peak=0.5, lo=0.6, hi=0.8)
    m.tube([(-1.1, -1.2, 0.9), (-0.4, -1.62, 0.45), (0.1, -1.66, -0.2), (0.7, -1.5, -0.5), (1.2, -1.0, -1.0)], [0.12, 0.24, 0.28, 0.24, 0.1], lambda t, k: m.g("fire", 0.65), 4)
    m.tube([(0.1, -1.66, -0.2), (-0.5, -1.45, -0.8), (-0.5, -1.1, -1.3)], [0.26, 0.2, 0.08], lambda t, k: m.g("fire", 0.65), 4)
    for i in range(5):
        d = P(72 * i, 1)
        m.spike((d.x * 1.0, 0.7, d.y * 1.0), (d.x * 0.05, 1, d.y * 0.05), 0.62, 5.0 + 1.6 * (i % 2), (0, 0, 0), ("fire", "ember") if i % 2 else ("orange", "fire"), 4, 0.4)
    m.spike((0, 0.9, 0), (0, 1, 0), 0.9, 7.6, (0, 0, 0), ("yellow", "fire"), 5, 0.5)


def fist(m):  # basalt fist with fire in its joints, knuckles to the viewer (centre at the origin, 4 wide)
    m.box((0, 0.1, 0), (2.7, 2.4, 2.4), "fire", 0.6, 0.3, chamfer=0.12)
    m.box((0, 1.0, 0.0), (3.3, 1.4, 2.9), "basalt", 0.44, chamfer=0.2)
    for i in range(4):
        x = -1.23 + 0.82 * i
        h = (0.1, 0.22, 0.16, 0)[i]
        m.box((x, -0.55, 1.05 + h), (0.7, 1.7, 1.0), "basalt", 0.48, chamfer=0.22)
        m.box((x, -1.15, -0.02 + h * 0.6), (0.7, 0.95, 0.95), "basalt", 0.44, chamfer=0.22)
        m.box((x, -0.85, -0.95 + h * 0.4), (0.68, 0.9, 0.7), "basalt", 0.38, chamfer=0.22)
    m.at(MOVE(1.35, -1.35, -0.5) @ ROT(38, "Y"))
    m.box((0, 0, 0), (0.8, 0.8, 1.7), "basalt", 0.5, chamfer=0.22)
    m.at(MOVE(0, 1.1, -1.9))
    m.box((0, 0, 0), (2.0, 1.4, 1.1), "coal", 0.6, chamfer=0.2)
    m.at(Matrix())


def rune(m):  # frozen heart held by basalt claws (floor at the origin, 9 tall)
    m.lathe([(0, 1.9, "fire"), (2.4, 2.2, "fire"), (3.1, 2.4, "basalt"), (3.5, 1.4, "basalt"), (2.6, 0, "coal"), (0, 0, "coal")], 9, u=0.5)
    for i in range(5):
        a = -54 + 72 * i
        f = 0.72 if i in (0, 4) else 1.0
        d = P(a, 1)
        m.tube([d * 2.7 + V((0, 0, 1.0)), d * 3.7 + V((0, 0, 3.0 * f)), d * 3.5 + V((0, 0, 4.9 * f)), d * 2.5 + V((0, 0, 6.3 * f))], [1.15, 1.05, 0.85, 0.3], lambda t, k: m.g("basalt", 0.3 + 0.13 * (k % 4)), 6)
        seam(m, a + 36, lambda t: (3.15 + 0.35 * math.sin(math.pi * t), 2.3 - 2.2 * t), 0.16, i)
    prof = [(0, 1.9), (1.45, 3.1), (1.85, 5.6), (1.3, 7.8), (0, 9.4)]
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
        for i in range(7):
            a, b = 360 * i / 7 + 12, 360 * (i + 1) / 7 + 12
            q = [P(a, r0, z0), P(b, r0, z0), P(b, r1, z1), P(a, r1, z1)]
            q = [p for j, p in enumerate(q) if all((p - o).length > 1e-4 for o in q[:j])]
            c = sum(q, V()) / len(q)
            m.lit(q, "aqua", V((c.x, c.y, (c.z - 5.6) * 0.5)), 0.52, 0.42)
    for x, z in ((0, 0.62), (0, -0.62), (0.62, 0), (-0.62, 0)):
        m.octa((x, -1.95, 5.8 + z), 0.3, m.g("white", 0.95), m.g("white", 0.8), 1.35)


def pillars(m):  # ring of basalt columns bursting from the floor (floor at the origin, 22 wide)
    for i, (a, r, h, w) in enumerate(((-158, 9.4, 4.6, 1.8), (-22, 9.6, 5.0, 1.9), (170, 9.8, 7.4, 1.7), (10, 9.8, 7.8, 1.7), (132, 9.4, 9.6, 1.7), (48, 9.4, 10.0, 1.8), (90, 9.6, 11.0, 1.6))):
        d = P(a, r)
        lean = d.normalized() * 0.08
        for j in range(6):
            q0, q1 = P(60 * j + 13 * i, w), P(60 * (j + 1) + 13 * i, w)
            hs = lambda t: h + 0.5 * math.sin(t + i)
            m.lit([d + q0 + V((0, 0, -0.3)), d + q1 + V((0, 0, -0.3)), d + q1 * 0.88 + lean * h + V((0, 0, hs(j + 1))), d + q0 * 0.88 + lean * h + V((0, 0, hs(j)))], "basalt", q0 + q1, 0.42, 0.45)
        m.face([d + P(60 * j + 13 * i, w * 0.88) + lean * h + V((0, 0, h + 0.5 * math.sin(j + i))) for j in range(6)], m.g("basalt", 0.72))
        f = (V((0, -1, 0)) - d.normalized() * 0.6).normalized()
        s = f.cross(V((0, 0, 1)))
        m.tube([d + f * w * 0.97 + s * x + V((0, 0, h * z)) for x, z in ((0.5, 0.02), (0.1, 0.25), (0.5, 0.42), (-0.2, 0.62), (0.0, 0.8))], [0.26, 0.24, 0.2, 0.18, 0.05], lambda t, k: m.g("fire", 0.6), 4)
    m.cracks(5.5, 11.5, 12, "fire", 0.45, 0.12, 5)


def burst(m):  # crown of fire spikes on the floor (floor at the origin, 13 wide)
    for i in range(12):
        d = P(30 * i, 1)
        big = i % 2 == 0
        m.spike(d * 1.6, d * 0.94 + V((0, 0, 0.36 if big else 0.6)), 0.8, 6.0 if big else 3.6, (0, 0, 0), ("yellow", "fire") if big else FIRE, 4, 0.5)


def sun(m):  # gold ring with flames round it, standing (centre at the origin, 20 wide)
    m.at(ROT(90, "X"))
    m.hoop(6.2, 0.95, 0.8, "gold", 24, u=0.5)
    m.at(Matrix())
    for i in range(16):
        a = 22.5 * i
        d, t = V((math.sin(math.radians(a)), 0, math.cos(math.radians(a)))), V((math.cos(math.radians(a)), 0, -math.sin(math.radians(a))))
        if i % 4 == 0:
            m.ribbon([d * 5.0, d * 6.4, d * 10.0], [0, 1.9, 0], (0, -1, 0), 1.2, ("gold", "sun"), 0.4, 0.85)
        elif i % 2 == 0:
            m.ribbon([d * 5.6, d * 6.5, d * 8.3], [0, 1.4, 0], (0, -1, 0), 1.0, ("sun", "gold"), 0.4, 0.8)
        else:
            w = 1 if i < 8 else -1
            m.ribbon([d * 6.6, d * 7.9 + t * 0.6 * w, d * 9.1 + t * 0.2 * w, d * 10.4 + t * 1.2 * w], [0.7, 1.5, 0.9, 0], (0, -1, 0), 0.8, ("fire", "ember"), 0.4, 0.75)


def streak(m):  # two streaks of flame in the floor plane, radius 7
    for i in range(3):
        m.arc(7, 120 * i, 120 * i + 62, 1.35, FIRE, 0.45, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), peak=0.5, lo=0.4, hi=0.8)


def rock(m):
    m.chunk((0, 0, 0), 1.0, "basalt", 9, 0.45)


def cinder(m):
    m.octa((0, 0, 0), 0.42, m.g("fire", 0.75), m.g("ember", 0.55), 1.5)


PROPS = {"VolVent": vent, "VolFire": fire, "VolWreath": wreath, "VolFoot": footprint, "VolMount": mountain, "VolPlume": plume, "VolMeteor": meteor, "VolFist": fist, "VolRune": rune, "VolPillars": pillars,
         "VolBurst": burst, "VolSun": sun, "VolStreak": streak, "VolRock": rock, "VolCinder": cinder}
