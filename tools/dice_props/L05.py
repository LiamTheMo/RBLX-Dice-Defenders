"""L05 Gigabot: gauntlets left/right, hangar plates, rocket fist, robot foot, megaphone, sound rings, rockets, giant fist, rubble disc."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))


def fist(m, base=None):  # knuckles to -Y, palm down, wrist to +Y; about 2.4 wide
    b = base or ROT(0, "Z")
    m.at(b)
    m.box((0, 0.1, 0), (2.1, 1.5, 1.6), "steel", 0.42, chamfer=0.14)
    for i in range(4):
        x = -0.81 + 0.54 * i
        m.box((x, -0.95, 0.22), (0.48, 0.8, 0.95), "steel", 0.55, chamfer=0.16)
        m.box((x, -0.85, -0.5), (0.46, 0.75, 0.5), "steel", 0.35, chamfer=0.16)
        m.box((x, -1.0, 0.72), (0.36, 0.42, 0.14), "gold", 0.45)
    m.box((1.12, -0.35, -0.25), (0.45, 1.25, 0.6), "steel", 0.5, chamfer=0.16)
    m.box((0, 0.35, 0.86), (1.3, 0.8, 0.2), "gold", 0.45, chamfer=0.2)
    m.box((0, 0.3, 0.98), (0.6, 0.35, 0.1), "violet", 0.75)
    m.at(b @ MOVE(0, 0.8, 0) @ ROT(-90, "X"))
    m.lathe([(0, 1.5, "iron"), (0.85, 1.5, "gold"), (1.0, 1.3, "gold"), (1.0, 1.05, "violet"), (0.8, 1.0, "violet"), (0.8, 0.6, "gold"), (0.98, 0.5, "gold"), (0.98, 0.1, "iron"), (0, 0, "iron")], 8, u=0.45)
    m.at(ROT(0, "Z"))


def gaunt(f):  # hovering gauntlet, thumb inwards
    return lambda m: fist(m, MIRROR if f else ROT(0, "Z"))


def rocket_fist(m):  # front = -Y, violet jet behind
    fist(m)
    for i in range(6):
        a = math.tau * i / 6
        m.flame((0.45 * math.cos(a), 2.1, 0.45 * math.sin(a)), 2.6 if i % 2 else 1.8, 0.6, 0.06, ("violet", "purple") if i % 2 else ("white", "violet"), (math.cos(a), 0, math.sin(a)), (0, 1, 0))


def hangar(m):  # two armour plates + lift platform on the floor
    for s in (-1, 1):
        m.at((ROT(0, "Z") if s > 0 else MIRROR) @ MOVE(2.7, 0, 0) @ ROT(24, "Y"))
        m.slab([(0, -2.2, 0), (0, 2.2, 0), (0, 1.6, 3.6), (0, -1.6, 3.6)], 0.36, "steel", "iron", 0.5)
        for t in (-1, 1):
            m.box((-0.24, t * 1.15, 1.7), (0.16, 0.26, 2.4), "gold", 0.45)
        m.box((-0.24, 0, 1.6), (0.14, 0.3, 2.0), "violet", 0.75)
    m.at(ROT(0, "Z"))
    m.lathe([(0, 0.5, "steel"), (1.9, 0.5, "gold"), (2.1, 0.35, "gold"), (2.2, 0.15, "iron"), (2.3, 0, "iron"), (0, 0, "iron")], 8, turn=math.pi / 8, u=0.4)
    m.hoop(1.5, 0.2, 0.1, "violet", 16, z=0.5, u=0.6)


def foot(m):  # sole on the floor at the origin, toes to -Y
    m.box((0, 0.2, 0.75), (2.9, 2.6, 1.4), "steel", 0.42, chamfer=0.16)
    for i in range(4):
        m.box((-1.08 + 0.72 * i, -1.5, 0.55), (0.66, 1.3, 1.05), "steel", 0.55, chamfer=0.18)
        m.box((-1.08 + 0.72 * i, -2.1, 0.42), (0.5, 0.3, 0.6), "gold", 0.45, chamfer=0.1)
    m.slab([(-1.5, -0.85, 1.5), (1.5, -0.85, 1.5), (1.3, -0.4, 1.95), (-1.3, -0.4, 1.95)], 0.24, "gold", "brass", 0.45)
    m.box((0, 1.6, 0.6), (1.9, 0.9, 1.0), "iron", 0.55, chamfer=0.15)
    m.at(MOVE(0, 0.45, 1.4))
    m.lathe([(0, 3.4, "gold"), (1.35, 3.4, "gold"), (1.45, 3.1, "gold"), (1.35, 2.6, "violet"), (0.75, 2.5, "violet"), (0.75, 1.1, "gold"), (1.15, 0.95, "gold"), (1.2, 0.3, "iron"), (0, 0, "iron")], 8, u=0.45)
    m.at(ROT(0, "Z"))
    for s in (-1, 1):
        m.at(MOVE(s * 1.35, 0.45, 1.75) @ ROT(90, "Y"))
        m.lathe([(0, 0.3, "gold"), (0.45, 0.3, "gold"), (0.55, 0, "steel"), (0.45, -0.3, "steel"), (0, -0.3, "steel")], 8, u=0.5)
    m.at(ROT(0, "Z"))


def horn(m):  # megaphone, mouth to -Y
    m.at(ROT(90, "X"))
    m.lathe([(0, 1.0, "violet"), (0.9, 1.2, "violet"), (1.9, 2.0, "gold"), (2.05, 1.9, "steel"), (1.1, 0.6, "steel"), (0.7, -0.6, "gold"), (0.8, -0.8, "gold"), (0.8, -1.2, "iron"), (0.5, -1.4, "iron"), (0, -1.4, "iron")], 12, u=0.5)
    m.at(ROT(0, "Z"))
    m.box((0, 0.5, -1.2), (0.4, 0.5, 1.2), "gold", 0.45, chamfer=0.1)


def rings(m):  # sound rings growing towards -Y
    for i in range(4):
        m.at(MOVE(0, -1.1 * i, 0) @ ROT(90, "X"))
        m.hoop(1.5 + 0.55 * i, 0.3 - 0.03 * i, 0.16, "violet", 24, u=0.65 - 0.08 * i)
    m.at(ROT(0, "Z"))


def rocket(m):  # front = -Y
    m.at(ROT(90, "X"))
    m.lathe([(0, 1.6, "red"), (0.34, 0.9, "crimson"), (0.42, 0.7, "steel"), (0.42, -0.6, "crimson"), (0.42, -0.85, "crimson"), (0.3, -1.0, "iron"), (0, -1.0, "iron")], 8, u=0.55)
    m.around(4, lambda i: m.slab([(0.35, 0, -0.1), (0.95, 0, -0.9), (0.95, 0, -1.25), (0.35, 0, -0.85)], 0.12, "crimson", None, 0.5), ROT(90, "X"))
    for i in range(4):
        a = math.tau * i / 4
        m.flame((0.12 * math.cos(a), 0.95, 0.12 * math.sin(a)), 1.7, 0.42, 0.08, ("white", "violet"), (math.cos(a), 0, math.sin(a)), (0, 1, 0))


def tower(m):  # raised fist: wrist down, knuckles up
    fist(m, ROT(-90, "X"))
    m.at(MOVE(0, 0, -4.6))
    m.lathe([(0, 2.4, "violet"), (0.75, 2.4, "violet"), (0.75, 1.3, "gold"), (1.1, 1.1, "gold"), (1.1, 0.4, "iron"), (0, 0.2, "iron")], 8, u=0.45)
    m.at(ROT(0, "Z"))


def rubble(m):  # broken floor + violet ring
    m.hoop(4.2, 0.24, 0.16, "violet", 28, u=0.5)
    m.cracks(0.6, 3.8, 9, "violet", 0.42, 0.06)
    for i in range(12):
        a = math.tau * i / 12
        r = 2.5 + 0.8 * math.sin(i * 2.4)
        m.chunk((r * math.cos(a), r * math.sin(a), 0.2 + 0.15 * (i % 3)), 0.5 + 0.16 * (i % 3), "stone", i, 0.42)
    for i in range(8):
        a = math.tau * (i + 0.4) / 8
        m.spike((1.4 * math.cos(a), 1.4 * math.sin(a), 0), V((0.75 * math.cos(a), 0.75 * math.sin(a), 1)).normalized(), 0.34, 1.9 + 0.5 * (i % 2), rows=("violet", "purple"), n=4, lo=0.3)


PROPS = {"GigGauntL": gaunt(1), "GigGauntR": gaunt(0), "GigHangar": hangar, "GigRocketFist": rocket_fist, "GigFoot": foot, "GigHorn": horn, "GigRings": rings, "GigRocket": rocket, "GigTower": tower, "GigRubble": rubble}
