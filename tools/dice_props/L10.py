"""L10 Massfall: rose orbit rings with faceted moons, star core, lifted floor slabs, crater, rocks in free fall, spiked meteor, black event horizon, collapsing dark star with its tilted ring."""
from .kit import MOVE, ROT, V, Matrix, math

GLOW = ("white", "pink")
ROSE = ("pink", "hot")
DARK = ("rose", "wine")


def moon(m, c=(0, 0, 0), r=0.6):
    m.orb(c, r, "rose", 1, u=0.62, k=0.4)


def orbit(m):  # one orbit ring round the die with two moons
    m.loop(4.1, 0.13, "hot", 36, 0.75)
    m.loop(4.1, 0.05, "white", 24, 0.7)
    moon(m, (4.1, 0, 0), 0.72)
    moon(m, (-2.6, 3.17, 0), 0.5)


def core(m, r=1.0, tips=("white", "pink")):  # star core: fourteen crystal points round a bright heart
    m.orb((0, 0, 0), 0.62 * r, "white", 0, u=0.75, k=0.25)
    dirs = [V(d) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    dirs += [V((x, y, z)).normalized() for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    for i, d in enumerate(dirs):
        m.spike(d * 0.25 * r, d, 0.52 * r, (1.75 if i < 6 else 1.25) * r, (0, 0, 0), tips if i < 6 else ROSE, 4, 0.45)


def star(m):
    core(m, 1.15)


def comet(m):  # falling star, flies to -Y with a long torn tail
    core(m, 0.8)
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        L = 4.2 + 1.3 * (i % 3)
        m.ribbon([(0.55 * c, 0.1, 0.55 * s), (0.75 * c, 1.6, 0.75 * s), (0.5 * c, 0.6 * L, 0.5 * s + 0.2), (0.15 * c, L, 0.4)], [0.5, 0.95, 0.55, 0], (c, 0, s), 0.4, ROSE if i % 2 else GLOW, 1.0, 0.2)


def slabs(m):  # floor plates torn up round the die, glow under them
    m.cracks(0.4, 4.9, 9, "hot", 0.4, 0.05, 1)
    for i in range(9):
        a = 40 * i + 8 * math.sin(i * 2.7)
        r = 3.3 + 0.35 * math.sin(i * 1.9)
        m.at(ROT(a, "Z") @ MOVE(r, 0, 0.55 + 0.25 * (i % 3)) @ ROT(-24 - 9 * (i % 2), "Y") @ ROT(10 * math.sin(i * 3), "X"))
        w = 0.95 + 0.2 * math.sin(i * 2.2)
        m.slab([(-0.9, -w, 0), (0.75, -w * 1.15, 0), (1.05, 0.1, 0), (0.7, w * 1.1, 0), (-0.8, w * 0.9, 0)], 0.62, "basalt", "basalt", 0.5)
        m.slab([(-0.75, -w * 0.8, -0.36), (0.7, -w, -0.36), (0.7, w, -0.36), (-0.7, w * 0.8, -0.36)], 0.12, "hot", None, 0.7)
    m.at(Matrix())


def shock(m):  # flat shock ring with streaks thrown outwards
    m.hoop(4.6, 0.5, 0.2, "white", 36, u=0.62)
    m.hoop(4.0, 0.25, 0.16, "hot", 36, u=0.7)
    for i in range(18):
        a = math.tau * (i + 0.3 * math.sin(i * 2)) / 18
        d = V((math.cos(a), math.sin(a), 0))
        m.ribbon([d * 4.7, d * 5.4, d * (6.4 + 0.7 * (i % 3))], [0, 0.32, 0], (0, 0, 1), 0.22, ROSE, 1.0, 0.5)


def crater(m):  # sunken ring of broken plates
    m.hoop(3.7, 0.32, 0.18, "hot", 28, z=0.02, u=0.72)
    for i in range(11):
        a = 360 * i / 11
        m.at(ROT(a, "Z") @ MOVE(2.55 + 0.2 * math.sin(i * 2.3), 0, 0.28) @ ROT(20, "Y"))
        m.slab([(-0.75, -0.55, 0), (0.6, -0.78, 0), (0.8, 0.1, 0), (0.55, 0.75, 0), (-0.7, 0.5, 0)], 0.42, "basalt", "basalt", 0.45)
    m.at(Matrix())
    for i in range(9):
        a = math.tau * i / 9 + 0.2
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 1.4, (d * 0.55 + V((0, 0, 1))).normalized(), 0.26, 2.2 + 1.0 * (i % 3), (0, 0, 0), ROSE, 4, 0.5)


def rocks(m):  # ring of rocks being pulled in, each with its light thread
    for i in range(7):
        a = 360 * i / 7
        z = 1.3 * math.sin(i * 2.1)
        m.at(ROT(a, "Z"))
        m.chunk((3.7, 0, z), 0.62 + 0.18 * (i % 3), "basalt", i, 0.55)
        m.ribbon([(3.2, 0.1, z), (2.3, 0.75, z * 0.8 + 0.25), (1.3, 0.75, z * 0.4), (0.45, 0.1, 0)], [0, 0.34, 0.24, 0], (0, 0, 1), 0.25, GLOW if i % 2 else ROSE, 0.4, 1.0)
    m.at(Matrix())


def meteor(m):  # giant spiked meteor, falls along -Z, fire above
    m.orb((0, 0, 0), 1.7, "wine", 1, u=0.75, k=0.4)
    for i in range(18):
        z = 1 - 2 * (i + 0.5) / 18
        a = i * 2.39996
        q = math.sqrt(1 - z * z)
        d = V((q * math.cos(a), q * math.sin(a), z))
        m.spike(d * 1.35, d, 0.55, 1.6 if i % 3 else 2.1, (0, 0, 0), GLOW if i % 3 == 0 else ROSE, 4, 0.35)
    for i in range(8):
        a = math.tau * i / 8
        c, s = math.cos(a), math.sin(a)
        L = 6.5 + 2.0 * (i % 3)
        m.ribbon([(1.5 * c, 1.5 * s, 0.2), (1.9 * c, 1.9 * s, 2.0), (1.3 * c, 1.3 * s, L * 0.6), (0.4 * c, 0.4 * s, L)], [0.6, 1.5, 0.9, 0], (c, s, 0), 0.5, ROSE if i % 2 else ("hot", "red"), 1.0, 0.15)


def flung(m):  # one moon thrown to -Y with its tail
    moon(m, (0, 0, 0), 0.75)
    m.ribbon([(0, 0.3, 0), (0, 1.5, 0.15), (0, 3.2, 0.5), (0, 5.6, 0.2)], [0.9, 0.85, 0.5, 0], (0, 0, 1), 0.7, ROSE, 1.0, 0.25)


def horizon(m):  # black disc on the floor with spiral arms and a pink rim
    m.lathe([(0, 0.05, "void"), (4.9, 0.16, "void"), (5.1, 0, "void"), (0, -0.02, "void")], 28, u=0.12, k=0.12)
    m.hoop(5.4, 0.42, 0.24, "pink", 36, u=0.7)
    for i in range(7):
        a = 360 * i / 7
        P, W = [], []
        for j in range(9):
            t = j / 8
            b = math.radians(a + 150 * t)
            r = 4.9 * (1 - t) ** 1.25 + 0.25
            P.append((r * math.cos(b), r * math.sin(b), 0.24 + 0.1 * t))
            W.append(1.1 * math.sin(math.pi * min(1, 0.12 + 0.88 * t)) if j < 8 else 0)
        m.ribbon(P, W, (0, 0, 1), 0.25, ROSE if i % 2 else ("hot", "crimson"), 0.25, 1.0)
    m.lathe([(0, 0.5, "white"), (0.45, 0.32, "white"), (0.55, 0.15, "pink"), (0, 0.1, "pink")], 9, u=0.7)


def hole(m):  # dark star with its tilted ring, 7 wide
    m.orb((0, 0, 0), 2.6, "void", 1, u=0.4, k=0.45)
    m.at(ROT(-17, "Y") @ ROT(14, "X"))
    m.hoop(5.0, 0.75, 0.22, "white", 36, u=0.6)
    m.hoop(4.15, 0.7, 0.2, "hot", 36, u=0.62)
    m.hoop(5.5, 0.35, 0.16, "crimson", 36, u=0.6)
    m.at(Matrix())
    for i in range(8):
        m.arc(3.1 + 0.25 * (i % 3), 45 * i, 45 * i + 70, 0.4, ROSE, 0.2, 6, ((1, 0, 0), (0, 0.25, 1)), peak=0.6)


PROPS = {"MassOrbit": orbit, "MassStar": star, "MassComet": comet, "MassSlabs": slabs, "MassShock": shock, "MassCrater": crater, "MassRocks": rocks, "MassMeteor": meteor, "MassMoon": flung, "MassHorizon": horizon, "MassHole": hole}
