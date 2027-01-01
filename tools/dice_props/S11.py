"""S11 Ereshka, queen below: dark stone, silver, pale blue fire; doors, locks, keys, owls, ash and a bell. After her mockup sheet (_overhaul_v3/uruk/S11_die.png)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math

DARK, FRAME, SILVER, FIRE = "pitch", "gloom", "steel", ("cyan", "white")
rad = math.radians


def fire(m, x, y, z, h=1.8, w=0.85, turn=0):
    base = m.m.copy()
    m.at(base @ MOVE(x, y, z) @ ROT(turn, "Z"))
    m.flame((0, 0, 0), h, w, 0.24, ("cyan", "cyan"), thick=0.55, lo=0.3, hi=0.85)
    m.flame((0.05, -0.18 * w, 0.05 * h), h * 0.5, w * 0.5, 0.2, ("white", "cyan"), thick=0.4, lo=0.7, hi=1.0)
    m.at(base)


def flames(m):  # three lights that hang round the die
    for x, y, z, h in ((-3.7, -0.8, 1.6, 1.9), (3.9, -1.4, 1.0, 1.7), (2.6, 2.6, 4.4, 2.0)):
        fire(m, x, y, z, h, h * 0.46)


def quill(m, L=2.4, w=0.95, row=("steel", "ash")):  # a feather along -Y (point first), flat in XY
    m.ribbon([(0, L, 0), (0, L * 0.5, 0.12), (0, -L * 0.35, 0.14), (0, -L, 0)], [w * 0.35, w, w * 0.92, 0], (0, 0, 1), 0.3, row, 0.35, 0.95)
    for s, y in ((-1, 0.35), (1, 0.1), (-1, -0.3), (1, 0.62)):  # splits in the vane
        m.ribbon([(s * w * 0.12, y * L, 0.13), (s * w * 0.4, (y + 0.12) * L, 0.1), (s * w * 0.72, (y + 0.3) * L, 0.02)], [0.12, 0.3 * w, 0], (0, 0, 1), 0.22, (row[1], row[0]), 0.4, 0.8)
    m.tube([(0, L * 1.3, 0.02), (0, L * 0.4, 0.17), (0, -L * 0.85, 0.12)], [0.09, 0.07, 0.03], lambda t, k: m.g("white", 0.4), 4)


def plumes(m):  # feathers that lie round its foot
    for x, y, a, L in ((-3.9, -1.0, 62, 1.5), (-2.0, -3.7, -52, 1.9), (2.6, -3.3, 38, 2.0), (3.7, 2.2, -70, 1.5)):
        m.at(MOVE(x, y, 0.18) @ ROT(a, "Z") @ ROT(8, "X"))
        quill(m, L, L * 0.44)
    m.at(Matrix())


def owl_relief(m, k=1.0):  # sits on a door, looks to -Y
    base = m.m.copy()
    m.at(base @ Matrix.Diagonal((k, k, k, 1)))
    m.plate([(-0.7, 0.4), (-0.95, 1.6), (0, 2.1), (0.95, 1.6), (0.7, 0.4), (0.15, -1.5), (-0.5, -1.2)], 0.7, SILVER, 0.3, u=0.38, y=-0.1)
    m.plate([(-0.85, 1.7), (-0.95, 2.6), (-1.15, 3.35), (-0.4, 2.85), (0, 2.75), (0.4, 2.85), (1.15, 3.35), (0.95, 2.6), (0.85, 1.7), (0, 1.35)], 0.9, SILVER, 0.25, u=0.45, y=-0.15)
    for s in (-1, 1):
        m.gem((s * 0.42, -0.62, 2.3), 0.24, 0.22, "cyan", 6, u=0.75)
        m.ribbon([(s * 0.08, -0.6, 2.42), (s * 0.5, -0.66, 2.72), (s * 1.1, -0.45, 3.15)], [0.12, 0.3, 0], (0, -1, 0), 0.3, (SILVER, "ash"), 0.6, 0.9)
        for i in range(3):
            m.ribbon([(s * (0.5 + 0.22 * i), -0.3, 1.5 - 0.1 * i), (s * (0.85 + 0.1 * i), -0.42, 0.3 - 0.3 * i), (s * (0.4 + 0.1 * i), -0.3, -1.1 - 0.35 * i)], [0.3, 0.45, 0], (0, -1, 0), 0.3, (SILVER, FRAME), 0.4, 0.85)
    m.spike((0, -0.6, 2.05), (0, -0.4, -1), 0.17, 0.5, (0, 0, 0), ("ash", "steel"), 4, 0.5)
    m.at(base)


def door(m, w=3.5, h=8.0):  # right leaf, hinge on +X at the origin line x = w; its top falls away from the middle
    P = [(0, 0), (w, 0), (w, h * 0.72), (w * 0.62, h * 0.86), (w * 0.2, h * 0.93), (0, h)]
    m.slab([(x, 0, z) for x, z in P], 0.45, DARK, FRAME, 0.5)
    n = len(P)
    for i in range(n):  # frame
        a, b = P[i], P[(i + 1) % n]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        m.at(MOVE((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2) @ ROT(-ang, "Y"))
        m.box((0, 0, 0), (d + 0.35, 0.95, 0.55), FRAME, 0.55, chamfer=0.2)
    m.at(MOVE(w * 0.5, -0.32, h * 0.32))
    owl_relief(m, 0.92)
    m.at(Matrix())
    m.box((w * 0.1, -0.35, h * 0.72), (0.18, 0.2, h * 0.3), "cyan", 0.75)
    m.box((w * 0.5, 0, -0.05), (w + 0.7, 1.4, 0.6), FRAME, 0.45, chamfer=0.2)


def glow(m):  # pale light breaks out of the floor, with stones
    for i in range(18):
        a = rad(20 * i + 6 * math.sin(i * 2.7))
        c, s, L = math.cos(a), math.sin(a), (6.4, 3.2, 4.6)[i % 3]
        m.ribbon([(1.4 * c, 1.4 * s, 0.05), (2.4 * c, 2.4 * s, 0.22), (L * c, L * s, 0.05)], [0.4, 0.8, 0], (0, 0, 1), 0.4, FIRE, 0.7, 0.45)
    for i in range(8):
        a = rad(45 * i + 20)
        r = 4.0 + 1.2 * math.sin(i * 2.1)
        m.chunk((r * math.cos(a), r * math.sin(a), 0.35), 0.45 + 0.2 * abs(math.sin(i * 1.7)), FRAME, i, 0.5)


def key(m):  # upright in the front plane, bow up, bit to +X
    base = m.m.copy()
    m.at(base @ MOVE(0, 0, 2.3) @ ROT(90, "X"))
    m.hoop(1.25, 0.46, 0.3, SILVER, 8, z=-0.15, u=0.6)
    m.hoop(1.25, 0.46, -0.3, SILVER, 8, z=-0.15, u=0.5)
    m.at(base)
    for x, z in ((-0.95, 3.1), (0.95, 3.1), (0, 3.55)):
        m.gem((x, 0, z), 0.32, 0.36, SILVER, 6, u=0.6)
    m.tube([(0, 0, 1.2), (0, 0, -2.6)], [0.27, 0.23], lambda t, q: m.g(SILVER, 0.45 + 0.14 * (q % 3)), 6)
    for z in (0.95, 0.35):
        m.lathe([(0, z + 0.2, SILVER), (0.48, z + 0.14, SILVER), (0.48, z - 0.14, SILVER), (0, z - 0.2, SILVER)], 8, u=0.6)
    for z, w in ((-1.55, 1.15), (-2.05, 0.7), (-2.5, 1.15)):
        m.box((w / 2, 0, z), (w, 0.38, 0.36), SILVER, 0.58, chamfer=0.15)
    m.at(base)


def ring(m):  # keys hang in a circle
    for i in range(7):
        m.at(ROT(360 * i / 7, "Z") @ MOVE(3.9, 0, 0.25 * (i % 2)) @ ROT(90, "Z") @ Matrix.Diagonal((0.5, 0.5, 0.5, 1)))
        key(m)
    m.at(MOVE(0, 0, 1.2))
    m.loop(3.9, 0.06, SILVER, 28, 0.5)
    m.at(Matrix())


def sign(m):  # her mark: a winged key under a moon that holds a flame
    m.arc(1.35, -215, 35, 0.75, (SILVER, "ash"), 0.6, 12, c=(0, 0, 2.6), ends=(0.1, 0.1), lo=0.5, hi=0.8)
    fire(m, 0, -0.2, 1.9, 2.3, 1.05)
    m.tube([(0, 0, 1.3), (0, 0, -2.4)], [0.28, 0.24], lambda t, q: m.g(SILVER, 0.45 + 0.14 * (q % 3)), 6)
    for z, w in ((-1.2, 1.0), (-1.65, 0.65), (-2.1, 1.0)):
        m.box((w / 2, 0, z), (w, 0.4, 0.32), SILVER, 0.6, chamfer=0.15)
    for s in (-1, 1):
        for i in range(6):
            q = rad(58 - 26 * i)
            L = 2.9 - 0.16 * i
            a = V((s * 0.45, 0.15, 0.9 - 0.12 * i))
            d = V((s * math.cos(q) * 0.85, 0, math.sin(q) - 0.55))
            m.ribbon([a, a + d * L * 0.5 + V((0, -0.15, 0)), a + d * L * 0.85 + V((0, 0, -0.35))], [0.4, 0.75, 0], (0, -1, 0), 0.32, (SILVER, FRAME) if i % 2 else ("ash", SILVER), 0.4, 0.85)


def lock(m):  # a padlock as big as a man, its hole shines
    m.plate([(-1.35, -1.1), (-1.35, 0.95), (1.35, 0.95), (1.35, -1.1), (0, -2.1)], 1.0, SILVER, 0.2, u=0.5)
    m.plate([(-0.85, -0.8), (-0.85, 0.6), (0.85, 0.6), (0.85, -0.8), (0, -1.45)], 1.16, FRAME, 0.12, u=0.4)
    m.tube([(-0.85, 0, 0.8), (-0.85, 0, 1.9), (-0.55, 0, 2.55), (0, 0, 2.8), (0.55, 0, 2.55), (0.85, 0, 1.9), (0.85, 0, 0.8)], [0.27] * 7, lambda t, q: m.g(SILVER, 0.42 + 0.14 * (q % 3)), 6)
    for s in (-1, 1):
        m.at(MOVE(0, s * 0.62, 0.05) @ ROT(90, "X"))
        m.lathe([(0, 0.08, "cyan"), (0.42, 0.06, "cyan"), (0.42, -0.06, "cyan"), (0, -0.08, "cyan")], 10, u=0.8)
        m.at(Matrix())
        m.slab([(-0.18, s * 0.62, 0), (0.18, s * 0.62, 0), (0.34, s * 0.62, -0.85), (-0.34, s * 0.62, -0.85)], 0.14, "cyan", None, 0.8, 0.2)


def pillar(m, x, y=0.0, h=5.6, w=1.3):
    base = m.m.copy()
    m.at(base @ MOVE(x, y, 0))
    m.box((0, 0, 0.4), (w * 1.35, w * 1.35, 0.8), FRAME, 0.45, chamfer=0.15)
    m.box((0, 0, h / 2), (w, w, h), FRAME, 0.42, chamfer=0.12)
    m.box((0, 0, h), (w * 1.35, w * 1.35, 0.7), FRAME, 0.55, chamfer=0.2)
    m.box((0, 0, h + 0.5), (w * 0.75, w * 0.75, 0.5), FRAME, 0.5, chamfer=0.2)
    for s in (-1, 1):
        m.box((0, s * (w / 2 + 0.03), h * 0.5), (0.22, 0.12, h * 0.42), "cyan", 0.75)
    fire(m, 0, 0, h + 0.6, 1.9, 0.95)
    m.at(base)


def shut(m, w=7.0, h=5.6):  # two leaves of planks with an arch, iron bars across
    n = 8
    for i in range(n):
        x0, x1 = -w / 2 + w * i / n, -w / 2 + w * (i + 1) / n
        z = lambda x: h * 0.78 + h * 0.2 * math.cos(math.pi * x / w)
        m.slab([(x0 + 0.03, 0, 0.1), (x1 - 0.03, 0, 0.1), (x1 - 0.03, 0, z(x1)), (x0 + 0.03, 0, z(x0))], 0.42, DARK, FRAME, 0.42 + 0.1 * (i % 2))
        m.slab([(x0, 0, z(x0) - 0.1), (x1, 0, z(x1) - 0.1), (x1, 0, z(x1) + 0.45), (x0, 0, z(x0) + 0.45)], 0.85, FRAME, None, 0.55)
    m.box((0, 0, 0.3), (w, 0.75, 0.45), FRAME, 0.45, chamfer=0.15)
    m.box((0, 0, h * 0.46), (0.3, 0.7, h * 0.95), FRAME, 0.5, chamfer=0.15)
    for s in (-1, 1):
        m.box((0, s * 0.32, h * 0.52), (w * 0.86, 0.22, 0.6), SILVER, 0.45, chamfer=0.15)
        for x in (-1, 1):
            m.box((x * w * 0.4, s * 0.38, h * 0.52), (0.55, 0.3, 1.1), SILVER, 0.55, chamfer=0.2)


def gate(m):  # one gate between two pillars with fire
    shut(m)
    pillar(m, -4.2)
    pillar(m, 4.2)


def seven(m):  # seven gates close a circle; the locks look at the viewer
    r = 9.2
    side = 2 * r * math.sin(math.pi / 7)
    for i in range(7):
        a = 360 * (i + 0.5) / 7 + 90
        c, s = math.cos(rad(a)), math.sin(rad(a))
        k = r * math.cos(math.pi / 7)
        m.at(MOVE(k * c, k * s, 0) @ ROT(a + 90, "Z") @ Matrix.Diagonal(((side - 1.1) / 7, 0.8, 0.8, 1)))
        shut(m)
        out = s < 0.1
        m.place(MOVE(0, -0.62 if out else 0.62, 2.9) @ Matrix.Diagonal((0.95, 0.8, 0.85, 1)), lock)
        b = rad(360 * i / 7 + 90)
        m.at(MOVE(r * math.cos(b), r * math.sin(b), 0) @ ROT(math.degrees(b) + 90, "Z") @ Matrix.Diagonal((0.9, 0.9, 0.85, 1)))
        pillar(m, 0)
    m.at(Matrix())


def owl(m):  # stoops to -Y, claws out
    m.at(ROT(-14, "X"))
    m.orb((0, 0.5, 0), 1.05, FRAME, 1, (0.95, 1.35, 1.0), 0.45)
    for i in range(9):  # breast
        x, z = 0.42 * (i % 3 - 1), 0.35 - 0.42 * (i // 3)
        m.spike((x, -0.55 + 0.1 * (i // 3), z), (0.25 * x, -0.5, -1), 0.26, 0.75, (0, 0, 0), (SILVER, "ash"), 4, 0.4)
    m.orb((0, -0.95, 0.95), 0.85, SILVER, 1, (1.15, 0.9, 0.95), 0.42)
    for s in (-1, 1):
        m.at(ROT(-14, "X"))
        m.gem((s * 0.42, -1.72, 1.0), 0.27, 0.24, "cyan", 8, u=0.85)
        m.ribbon([(s * 0.05, -1.8, 0.95), (s * 0.5, -1.75, 1.38), (s * 1.3, -1.1, 1.95)], [0.16, 0.42, 0], (0, -1, 0.3), 0.35, ("ash", SILVER), 0.6, 0.95)
        for j in range(3):  # claws
            m.tube([(s * 0.45, -0.2, -0.8), (s * 0.5 + 0.2 * (j - 1), -0.9, -1.35), (s * 0.5 + 0.28 * (j - 1), -1.25, -1.75)], [0.17, 0.13, 0], lambda t, q: m.g("ash", 0.4 + 0.3 * t), 4)
        for layer, (n, L0, L1, w, rows) in enumerate(((9, 3.4, 5.4, 1.0, (SILVER, FRAME)), (7, 2.2, 3.4, 0.85, ("ash", SILVER)))):
            for i in range(n):  # feathers fan from the tip of the wing back to the body
                t = i / (n - 1)
                root = V((s * (0.7 + 2.9 * (1 - t)), 0.3 - 0.12 * layer, 0.45 + 1.7 * (1 - t) + 0.08 * layer))
                q = rad(62 - 92 * t)
                d = V((s * math.cos(q), 0.55, math.sin(q))).normalized()
                L = L1 + (L0 - L1) * t
                m.ribbon([root, root + d * L * 0.5 + V((0, 0.05, 0.12)), root + d * L], [0.5, w, 0], (0, -1, 0.35), 0.24, rows, 0.3, 0.9)
        m.ribbon([(s * 0.8, 0.0, 0.7), (s * 2.4, -0.15, 1.75), (s * 3.9, -0.1, 3.4), (s * 4.7, 0.6, 5.6)], [0.45, 0.6, 0.5, 0], (0, -1, 0.3), 0.4, FIRE, 0.5, 0.8)
    m.at(ROT(-14, "X"))
    m.spike((0, -1.78, 0.85), (0, -0.7, -1), 0.17, 0.55, (0, 0, 0), ("ash", "white"), 4, 0.5)
    for i in range(5):
        a = 0.3 * (i - 2)
        m.ribbon([(0, 1.6, 0), (1.2 * math.sin(a), 1.6 + 1.1 * math.cos(a), 0), (2.2 * math.sin(a), 1.6 + 2.1 * math.cos(a), 0.1)], [0.35, 0.6, 0], (0, 0, 1), 0.3, (SILVER, FRAME), 0.3, 0.9)
    m.at(Matrix())


def sweep(m):  # the trails of the owls' wings
    for s in (-1, 1):
        for r, w, y in ((5.4, 1.0, 0), (6.3, 0.5, 0.3)):
            m.arc(r, 200 if s < 0 else -20, 262 if s < 0 else -82, w, FIRE, 0.3, 10, c=(0, y, 5.2), lo=0.4, hi=0.95, peak=0.65)


def bell(m):  # hangs from the origin
    m.at(MOVE(0, 0, -0.5) @ ROT(90, "X"))
    m.hoop(0.7, 0.24, 0.2, "brass", 10, z=-0.1)
    m.at(MOVE(0, 0, -6.2))
    m.lathe([(0, 5.3, FRAME), (0.9, 5.2, "brass"), (1.55, 4.85, "brass"), (1.75, 4.45, FRAME), (2.05, 3.0, FRAME), (2.45, 1.6, FRAME), (2.9, 0.95, "brass"), (3.4, 0.35, "brass"), (3.45, 0.0, DARK), (3.05, 0.05, DARK), (2.2, 1.6, DARK), (0, 2.4, DARK)], 14, u=0.5)
    m.lathe([(0, 0.4, "cyan"), (2.7, 0.3, "cyan"), (2.7, 0.22, "cyan"), (0, 0.2, "cyan")], 14, u=0.7)
    m.tube([(0, 0, 2.2), (0, 0, -0.2)], [0.16, 0.16], lambda t, q: m.g(SILVER, 0.5), 5)
    m.orb((0, 0, -0.45), 0.62, SILVER, 1, u=0.4)
    for s in (-1, 1):  # small wings and a gem on its face
        for i in range(3):
            m.ribbon([(s * 0.35, -2.3, 2.6 - 0.1 * i), (s * 1.0, -2.25, 2.95 - 0.35 * i), (s * (1.75 - 0.25 * i), -1.75, 3.2 - 0.55 * i)], [0.2, 0.4, 0], (0, -1, 0), 0.25, ("ash", "white"), 0.5, 0.95)
    m.gem((0, -2.45, 2.4), 0.34, 0.5, "cyan", 4, u=0.8)
    m.at(Matrix())


def stand(m):  # a post on the viewer's left with a beam over the road
    m.at(MOVE(5.6, 0, 0))
    m.box((0, 0, 0.5), (3.0, 3.0, 1.0), FRAME, 0.42, chamfer=0.15)
    m.box((0, 0, 1.25), (2.3, 2.3, 0.7), FRAME, 0.52, chamfer=0.15)
    m.tube([(0, 0, 1.4), (0, 0, 8.4)], [1.15, 0.85], lambda t, q: m.g(FRAME, 0.34 + 0.16 * (q % 2)), 4)
    m.box((0, 0, 8.7), (2.1, 2.1, 0.8), FRAME, 0.52, chamfer=0.15)
    m.box((0, 0, 9.5), (1.7, 1.7, 1.0), FRAME, 0.46, chamfer=0.2)
    m.at(Matrix())
    m.box((1.2, 0, 9.3), (9.4, 0.9, 0.95), DARK, 0.6, chamfer=0.15)
    m.box((-3.6, 0, 9.3), (0.8, 1.3, 1.35), FRAME, 0.55, chamfer=0.2)
    m.tube([(4.9, 0, 6.4), (2.6, 0, 9.0)], [0.35, 0.35], lambda t, q: m.g(DARK, 0.55), 4)


def wave(m):  # sound runs out over the floor
    for r, w in ((5.2, 0.6), (6.8, 0.75)):
        for a in (150, 330):
            m.at(Matrix())
            m.arc(r, a, a + 80, w, FIRE, 0.3, 12, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.1), lo=0.75, hi=0.5)
            m.arc(r, a + 95, a + 135, w * 0.6, FIRE, 0.25, 8, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.1), lo=0.75, hi=0.5)


def dust(m):  # thick ash that rolls round in a ring
    for i in range(7):
        n = 12
        a0 = 360 * i / 7
        P, R = [], []
        for j in range(n):
            t = j / (n - 1)
            q = rad(a0 + 82 * t)
            r = 6.6 + 1.0 * math.sin(math.pi * t + i) + 1.2 * t
            P.append((r * math.cos(q), r * math.sin(q), 0.7 + 1.5 * math.sin(math.pi * t) * (0.6 + 0.4 * math.sin(i * 2.1)) + 0.5 * math.sin(3 * t + i)))
            R.append((1.25 + 0.35 * math.sin(i * 1.7)) * math.sin(math.pi * (0.04 + 0.92 * t)) * (1 + 0.22 * math.sin(j * 1.9 + i)))
        R[-1] = 0
        m.tube(P, R, lambda t, k, i=i: m.g("stone" if i % 3 else "iron", 0.26 + 0.13 * (k % 4) + 0.1 * math.sin(6 * t + k)), 7)
    for i in range(12):
        a = rad(30 * i + 11)
        r = 8.6 + 0.9 * math.sin(i * 2.3)
        m.chunk((r * math.cos(a), r * math.sin(a), 1.2 + 1.2 * abs(math.sin(i * 1.7))), 0.3 + 0.14 * math.sin(i), "ash", i)


def burst(m):  # the blow: splinters of pale light
    for i in range(10):
        a = rad(36 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.1, 1.7, 2.5)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.46, 0], (0, -1, 0), 0.8, FIRE, 0.9, 0.5)


PROPS = {"EreFlames": flames, "ErePlumes": plumes, "EreDoorR": door, "EreDoorL": lambda m: m.place(MIRROR, door), "EreGlow": glow, "EreKey": key, "EreKeys": ring, "EreSign": sign,
         "EreFeather": quill, "EreLock": lock, "EreGate": gate, "EreSeven": seven, "EreOwl": owl, "EreSweep": sweep, "EreBell": bell, "EreStand": stand, "EreWave": wave, "EreDust": dust, "EreBurst": burst}
