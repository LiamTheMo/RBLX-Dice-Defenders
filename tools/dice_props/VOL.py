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


def fire(m):  # the fire that stands in it (its foot at the origin, 5.6 tall)
    blaze(m, (0, 0, 0), 1.0)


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


PROPS = {"VolFire": fire}
