"""R11 Bassline: beamed note, speaker, sound rings, equaliser well."""
from .kit import MOVE, ROT, V, math


def note(m):
    for x, z in ((-0.95, -1.25), (0.75, -0.95)):
        m.orb((x, 0, z), 0.5, "indigo", 1, sq=(1.15, 0.7, 0.85), u=0.52)
        m.box((x + 0.42, 0, z + 1.2), (0.2, 0.26, 2.4), "indigo", 0.52)
    m.slab([(-0.63, 0, 1.25), (1.27, 0, 1.55), (1.27, 0, 0.95), (-0.63, 0, 0.65)], 0.34, "indigo", None, 0.52)


def speaker(m):  # cone towards -Y
    m.plate([(-1.1, -1.7), (1.1, -1.7), (1.4, -1.2), (1.4, 1.2), (1.1, 1.7), (-1.1, 1.7), (-1.4, 1.2), (-1.4, -1.2)], 1.5, "purple", 0.12, "violet", 0.45)
    m.at(MOVE(0, -0.78, 0) @ ROT(90, "X"))
    m.lathe([(0.0, 0.3, "ice"), (0.35, 0.22, "aqua"), (0.4, 0.05, "navy"), (0.95, 0.2, "void"), (1.12, 0.24, "indigo"), (1.18, -0.05, "indigo"), (0, -0.05, "indigo")], 12, u=0.5)
    m.at(ROT(0, "Z"))


def rings(m):
    for r, w in ((3.9, 0.3), (3.1, 0.18), (2.3, 0.12)):
        m.hoop(r, w, 0.14, "indigo", 28, z=0.02, u=0.42)


def well(m):
    m.hoop(4.4, 0.3, 0.2, "indigo", 30, z=0.02, u=0.45)
    m.hoop(3.2, 0.14, 0.12, "indigo", 26, z=0.02, u=0.4)
    m.hoop(2.0, 0.12, 0.12, "violet", 20, z=0.02, u=0.4)
    for k in range(4):
        for i in range(7):
            a = math.radians(90 * k + 10 * (i - 3) + 45)
            h = (0.5, 1.2, 1.9, 2.8, 1.7, 2.1, 0.7)[(i + 2 * k) % 7]
            m.at(ROT(math.degrees(a), "Z") @ MOVE(3.9, 0, h / 2))
            m.box((0, 0, 0), (0.3, 0.42, h), "indigo", 0.5 + 0.05 * i)
    m.at(ROT(0, "Z"))


PROPS = {"BasNote": note, "BasSpeaker": speaker, "BasRings": rings, "BasWell": well}
