"""S08 King Gilga, the king who owns everything, in red and gold: his crown of flames, the seal of his treasury, coins, the snare of chains round a planted
sword, the crimson blade with its turning rings, the red storm, standing swords, a cell and a clamp for a die, his vault (mockups: _overhaul_v3/uruk/S08_die, RB10). The ripples, weapons and the chain: GIL.py."""
from .GIL import blade, ripple
from .kit import MOVE, ROT, V, Matrix, math


def crown(m):  # stands on z = 0, 4.2 across: an open band, golden flames blown to one side, red ones behind them
    m.hoop(2.12, 0.3, 0.3, "gold", 22, u=0.42)
    m.hoop(2.04, 0.34, 0.95, "crimson", 22, z=0.1, u=0.42)
    m.hoop(2.12, 0.3, 0.26, "gold", 22, z=0.72, u=0.45)
    for i in range(10):
        a = math.radians(-90 + 36 * (i + 0.5))
        d, t = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
        m.flame(d * 1.95 + V((0, 0, 0.55)), (2.9, 1.9, 2.4, 1.6, 2.6)[i % 5], 1.35, 0.34, ("sun", "gold"), d, V((0, 0, 1)) + t * 0.42 + d * 0.3, 0.32, 0.22, 0.8)
        m.flame(d * 1.72 + V((0, 0, 0.5)), (1.3, 1.6)[i % 2], 1.1, 0.3, ("crimson", "rust"), d, V((0, 0, 1)) + t * 0.42 + d * 0.16, 0.26, 0.3, 0.7)
    m.plate([(-0.62, 0.55), (0, -0.05), (0.62, 0.55), (0, 1.3)], 0.5, "gold", 0.3, y=-2.02, u=0.42)
    m.gem((0, -2.2, 0.62), 0.36, 0.5, "crimson", u=0.6)


def seal(m):  # on the floor, 10 across: a golden sun in two thin rings of light with eight points
    m.hoop(4.3, 0.15, 0.12, "sun", 36, u=0.3, k=0.06)
    m.hoop(3.8, 0.09, 0.1, "sun", 32, u=0.2, k=0.06)
    m.hoop(2.75, 0.62, 0.2, "gold", 24, u=0.34, k=0.25)
    for i in range(8):
        m.at(ROT(45 * i, "Z"))
        m.ribbon([(3.35, 0, 0.1), (4.2, 0, 0.12), (5.0 if i % 2 == 0 else 4.75, 0, 0.1)], [0, 0.46, 0], (0, 0, 1), 0.3, ("sun", "sun"), 0.3, 0.55)
        m.at(ROT(45 * i + 22.5, "Z"))
        m.ribbon([(2.5, 0, 0.08), (2.8, 0, 0.12), (3.55, 0, 0.08)], [1.0, 0.95, 0], (0, 0, 1), 0.2, ("gold", "gold"), 0.3, 0.5)
    m.at(Matrix())


def coin(m, r=0.8, h=0.22):
    m.lathe([(0, h * 0.35, "sun"), (r * 0.7, h * 0.35, "gold"), (r * 0.76, h * 0.6, "gold"), (r, h * 0.5, "gold"), (r, -h * 0.5, "gold"), (r * 0.76, -h * 0.6, "gold"), (r * 0.7, -h * 0.35, "sun"), (0, -h * 0.35, "sun")], 12, u=0.58)


def coins(m, n=15, r=4.5):  # what a blow of his leaves: coins and rubies in a ring
    for i in range(n):
        a = math.tau * (i + 0.3 * math.sin(i * 2.1)) / n
        q = r * (0.68 + 0.32 * abs(math.sin(i * 1.7)))
        m.at(MOVE(q * math.cos(a), q * math.sin(a), 0.3 + 0.5 * abs(math.sin(i * 2.6))) @ ROT(47 * i, "Z") @ ROT(18 + 29 * (i % 4), "X"))
        if i % 5 == 2:
            m.gem((0, 0, 0.1), 0.3, 0.46, "crimson", 5, u=0.65)
        else:
            coin(m, 0.52 + 0.1 * (i % 3), 0.2)
    m.at(Matrix())


def snare(m):  # a royal sword stands in the road; from it four chains, each with a loop round whoever stands there
    m.at(MOVE(0, 0, 4.0) @ ROT(180, "X"))
    blade(m, -0.9, 5.0, 1.05, 0.34, 0.18)
    m.tube([(-1.8, 0, -0.35), (-0.95, 0, -0.95), (0, 0, -1.05), (0.95, 0, -0.95), (1.8, 0, -0.35)], [0.05, 0.32, 0.4, 0.32, 0.05], lambda t, k: m.g("gold", 0.42 + 0.1 * (k % 2)), 6)
    m.tube([(0, 0, -1.2), (0, 0, -2.9)], [0.26, 0.24], lambda t, k: m.g("crimson", 0.4 + 0.12 * (k % 3)), 6)
    m.gem((0, 0, -3.3), 0.5, 0.55, "sun", 6, u=0.4)
    for y in (-0.4, 0.4):
        m.gem((0, y, -1.0), 0.32, 0.4, "crimson", u=0.6)
    m.at(Matrix())
    for i in range(8):  # where it went in
        a = math.tau * (i + 0.5) / 8
        q = 2.3 if i % 2 else 1.7
        m.ribbon([(0.3 * math.cos(a), 0.3 * math.sin(a), 0.1), (q * math.cos(a), q * math.sin(a), 0.06)], [0.5, 0], (0, 0, 1), 0.3, ("sun", "sun"), 0.55, 0.2)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        c, s = math.cos(a), math.sin(a)
        X, Y = 3.75 * c, 3.75 * s
        m.chain([(0.45 * c, 0.45 * s, 2.7), (1.7 * c, 1.7 * s, 1.75), (2.6 * c, 2.6 * s, 1.5)], "gold", 0.95, 0.12, 0.52)
        m.chain([(X + 1.2 * math.cos(b), Y + 1.2 * math.sin(b), 1.45) for b in [a + math.pi + math.tau * j / 10 for j in range(11)]], "gold", 0.95, 0.13, 0.52)


def crimson(m):  # the blade that is not gold: point up, 8.6 long, foot of the blade at z = -1.6
    ts, ws = (0, 0.1, 0.34, 0.62, 0.84, 1), (0.8, 1.35, 1.5, 1.3, 0.9, 0)
    m.ribbon([(0, 0, -1.6 + 6.4 * t) for t in ts], ws, (0, -1, 0), 0.62, ("crimson", "wine"), 0.3, 0.75)
    for s in (-1, 1):  # glowing runnels, on both sides
        for x in (-0.24, 0.24):
            m.ribbon([(x * 0.9, s * 0.3, -1.2), (x * 1.2, s * 0.3, 0.8), (x * 0.5, s * 0.2, 3.0), (0, s * 0.08, 4.2)], [0.08, 0.17, 0.14, 0], (0, s, 0), 0.14, ("fire", "rust"), 0.35, 0.8)
        m.flame((s * 0.35, 0, -1.75), 1.7, 0.75, 0.3 * s, ("sun", "gold"), (0, -1, 0), (s * 1.0, 0, 0.55), 0.4, 0.3, 1.0)  # the guard: two flames
    m.box((0, 0, -1.8), (1.0, 0.7, 0.5), "gold", 0.5, chamfer=0.16)
    m.gem((0, -0.42, -1.8), 0.24, 0.3, "crimson", u=0.7)
    m.tube([(0, 0, -2.0), (0, 0, -3.5)], [0.2, 0.18], lambda t, k: m.g("dark", 0.5 + 0.2 * (k % 2)), 6)
    m.lathe([(0, -3.3, "gold"), (0.34, -3.5, "gold"), (0.34, -3.75, "gold"), (0, -4.0, "gold")], 8, u=0.5)


def ring(m):  # turns round that blade, 4 across: broad gold with teeth inwards and red marks
    m.hoop(2.0, 0.36, 0.3, "gold", 24, u=0.55)
    for i in range(6):
        m.at(ROT(60 * i, "Z"))
        m.ribbon([(1.72, -0.35, 0.1), (1.5, 0.05, 0.1), (1.1, 0.42, 0.1)], [0.34, 0.4, 0], (0, 0, 1), 0.24, ("sun", "gold"), 0.45, 1.0)
        m.gem((1.98, 0, 0.12), 0.18, 0.24, "crimson", u=0.6)
    m.at(Matrix())


def storm(m):  # three broad red bands, one over the other, each winds once round the middle and thins out at both ends; a burning edge
    for i in range(3):
        path, ws, edge, n = [], [], [], 18
        for j in range(n + 1):
            t = j / n
            a = math.tau * (0.37 * i + 0.92 * t)
            q, z = 4.1 + 0.35 * i + 0.9 * t, 0.7 + 2.7 * i + 2.3 * t
            w = 0 if j in (0, n) else 1.35 * math.sin(math.pi * t) ** 0.8
            path.append((q * math.cos(a), q * math.sin(a), z))
            ws.append(w)
            edge.append(((q + 0.06) * math.cos(a), (q + 0.06) * math.sin(a), z - 0.5 * w))
        m.ribbon(path, ws, (0, 0, 1), 0.24, ("rust", "crimson"), 0.3, 0.62, side=(0, 0, 1))
        m.ribbon(edge, [0 if j in (0, n) else 0.32 * math.sin(math.pi * j / n) for j in range(n + 1)], (0, 0, 1), 0.7, ("fire", "fire"), 0.35, 0.6, side=(0, 0, 1))


def planted(m, L=2.3):  # a small sword stuck in the ground at the origin
    m.tube([(0, 0, 0), (0, 0, L * 0.3), (0, 0, L)], [0.0, 0.3, 0.36], lambda t, k: m.g("sun" if k in (1, 2) else "gold", 0.3 + 0.25 * t), 4, flat=((0, 1, 0), 0.4))
    m.tube([(-0.72, 0, L + 0.22), (-0.38, 0, L), (0.38, 0, L), (0.72, 0, L + 0.22)], [0.05, 0.17, 0.17, 0.05], lambda t, k: m.g("gold", 0.42 + 0.1 * (k % 2)), 4)
    m.tube([(0, 0, L), (0, 0, L + 0.95)], [0.14, 0.13], lambda t, k: m.g("crimson", 0.4 + 0.12 * (k % 3)), 5)
    m.gem((0, 0, L + 1.15), 0.26, 0.3, "sun", 6, u=0.4)
    m.gem((0, -0.2, L + 0.02), 0.17, 0.22, "crimson", u=0.6)


def cage(m):  # six swords stand in a ring, light where each went in, one thin ring of light between them
    m.hoop(4.45, 0.09, 0.1, "sun", 32, u=0.25, k=0.06)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        m.place(MOVE(4.45 * math.cos(a), 4.45 * math.sin(a), 0), planted)
        m.at(MOVE(4.45 * math.cos(a), 4.45 * math.sin(a), 0))
        for j in range(6):
            b = math.tau * j / 6
            m.ribbon([(0.12 * math.cos(b), 0.12 * math.sin(b), 0.1), (0.8 * math.cos(b), 0.8 * math.sin(b), 0.28)], [0.26, 0], (0, 0, 1), 0.3, ("sun", "sun"), 0.55, 0.25)
        m.at(Matrix())


def cell(m):  # a cage for one die: six bars, a roof, his sword through the top; the die stands inside on z = 0
    for z in (0.0, 3.1):
        m.hoop(3.05, 0.3, 0.26, "gold", 6, z=z, u=0.4)
    for i in range(6):
        a = math.tau * i / 6
        c, s = 2.9 * math.cos(a), 2.9 * math.sin(a)
        m.tube([(c, s, 0), (c, s, 3.2), (0.3 * c / 2.9, 0.3 * s / 2.9, 4.7)], [0.15, 0.15, 0.13], lambda t, k: m.g("gold", 0.36 + 0.1 * (k % 2)), 4)
    cap_ = [(0, 4.95, "gold"), (0.5, 4.8, "gold"), (0.5, 4.5, "gold"), (0, 4.4, "gold")]
    m.lathe(cap_, 6, u=0.42)
    m.place(MOVE(0, 0, 3.9) @ Matrix.Scale(1.25, 4), planted)


def clamp(m):  # what the end of a chain does to a die: a golden bracket over it with claws under both sides
    for s in (-1, 1):
        m.tube([(0, 0, 4.7), (s * 1.5, 0, 4.5), (s * 2.65, 0, 3.6), (s * 2.75, 0, 0.5), (s * 2.2, 0, 0.12)], [0.36, 0.34, 0.36, 0.32, 0.08], lambda t, k: m.g("gold", 0.36 + 0.1 * (k % 2)), 5)
        for y in (-1.1, 1.1):
            m.tube([(s * 2.75, 0, 2.3), (s * 2.7, y, 1.5), (s * 2.2, y * 1.2, 0.9)], [0.24, 0.22, 0.05], lambda t, k: m.g("gold", 0.4 + 0.1 * (k % 2)), 4)
    m.gem((0, -0.35, 4.6), 0.34, 0.45, "crimson", u=0.6)
    m.at(MOVE(0, 0, 5.25) @ ROT(90, "X"))
    m.hoop(0.72, 0.24, 0.26, "gold", 8, u=0.45)
    m.at(Matrix())


def vault(m):  # the door of his treasury: an arch on steps, the ripple in it, a banner and a bowl of fire on both sides, 10 high
    for i, (w, d) in enumerate(((7.4, 3.6), (6.6, 2.7), (5.9, 1.9))):
        m.box((0, 0.1, 0.22 + 0.44 * i), (w, d, 0.44), "gold", 0.36 + 0.05 * i, chamfer=0.1)
        m.box((0, 0.1 - d / 2 - 0.02, 0.24 + 0.44 * i), (2.3, 0.18, 0.5), "crimson", 0.42)
        m.box((0, 0.1 - d / 2 + 0.42, 0.46 + 0.44 * i), (2.3, 0.86, 0.1), "crimson", 0.36)
    for s in (-1, 1):
        x = s * 2.85
        m.box((x, 0, 3.3), (1.15, 1.2, 3.7), "gold", 0.36, chamfer=0.1)
        m.box((x, -0.58, 3.35), (0.6, 0.2, 2.6), "crimson", 0.45, chamfer=0.1)
        m.box((x, 0, 1.6), (1.5, 1.5, 0.56), "gold", 0.44, chamfer=0.12)
        m.box((x, 0, 5.2), (1.5, 1.5, 0.5), "gold", 0.46, chamfer=0.12)
    for i in range(9):  # the arch, stone by stone
        a = math.radians(10 + 20 * i)
        m.at(MOVE(2.85 * math.cos(a), 0, 5.35 + 2.85 * math.sin(a)) @ ROT(-math.degrees(a), "Y"))
        m.box((0, 0, 0), (1.1, 1.2 + 0.12 * (i % 2), 1.02), "gold", 0.36 + 0.07 * (i % 2), chamfer=0.1)
    m.at(Matrix())
    m.plate([(-0.75, 8.7), (0, 7.5), (0.75, 8.7), (0, 9.95)], 1.7, "gold", 0.3, u=0.42)
    m.gem((0, -0.75, 8.7), 0.48, 0.78, "crimson", u=0.6)
    door = [(2.35 * math.cos(math.radians(18 * i)), 5.35 + 2.35 * math.sin(math.radians(18 * i))) for i in range(11)]
    m.plate([(2.35, 1.3)] + door + [(-2.35, 1.3)], 0.3, "sun", 0.1, y=0.35, u=0.02, k=0.05)
    m.place(MOVE(0, 0.0, 4.7) @ Matrix.Scale(0.74, 4), ripple)
    for s in (-1, 1):
        x = s * 5.0
        m.tube([(x, 0.4, 0), (x, 0.4, 8.6)], [0.13, 0.11], lambda t, k: m.g("gold", 0.36 + 0.1 * (k % 2)), 5)
        m.tube([(x - 0.95, 0.3, 8.2), (x + 0.95, 0.3, 8.2)], [0.13, 0.13], lambda t, k: m.g("gold", 0.42 + 0.1 * (k % 2)), 5)
        m.plate([(x - 0.75, 8.1), (x + 0.75, 8.1), (x + 0.75, 4.5), (x, 3.7), (x - 0.75, 4.5)], 0.22, "crimson", 0.1, y=0.2, u=0.4)
        m.plate([(x - 0.4, 6.0), (x + 0.4, 6.0), (x + 0.45, 6.75), (x + 0.2, 6.4), (x, 6.9), (x - 0.2, 6.4), (x - 0.45, 6.75)], 0.16, "gold", 0.1, y=0.04, u=0.45)
        m.box((s * 4.35, -1.1, 0.3), (1.3, 1.3, 0.6), "crimson", 0.4, chamfer=0.12)
        m.lathe([(0, 1.3, "sun"), (0.8, 1.4, "gold"), (0.55, 0.75, "gold"), (0.3, 0.55, "gold"), (0, 0.55, "gold")], 8, c=(s * 4.35, -1.1, 0), u=0.4)
        for a, h in ((0, 1.9), (2.1, 1.4), (4.2, 1.2)):
            m.flame((s * 4.35 + 0.25 * math.cos(a), -1.1 + 0.25 * math.sin(a), 1.25), h, 0.75, 0.3, ("fire", "ember"), (0, -1, 0), thick=0.7, lo=0.95, hi=0.3)


PROPS = {"GilCrown": crown, "GilSeal": seal, "GilCoin": coin, "GilCoins": coins, "GilSnare": snare, "GilBlade": crimson, "GilRing": ring, "GilStorm": storm, "GilCage": cage, "GilCell": cell, "GilClamp": clamp, "GilVault": vault}
