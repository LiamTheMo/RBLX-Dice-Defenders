"""E08 Dissonance: gold notes, curved keyboard, organ pipes, keyboard ring, clef, violet staff, ghost keys, organ gate, sound rings."""
from .kit import MOVE, ROT, V, math


def note(m, row="gold", dark="rust", c=(0, 0, 0)):  # beamed pair, front plane
    b = m.m.copy()
    m.at(b @ MOVE(*c))
    for x, z in ((-0.95, -1.25), (0.75, -0.95)):
        m.orb((x, 0, z), 0.5, row, 1, sq=(1.15, 0.7, 0.85), u=0.42)
        m.box((x + 0.42, 0, z + 1.2), (0.2, 0.26, 2.4), row, 0.5)
    m.slab([(-0.63, 0, 1.25), (1.27, 0, 1.55), (1.27, 0, 0.95), (-0.63, 0, 0.65)], 0.34, row, None, 0.5)
    m.at(b)


def keyboard(m, r0, r1, a0, a1, n):  # flat ring segment with ivory and black keys
    st = (a1 - a0) / n
    for i in range(n):
        a, b = math.radians(a0 + st * (i + 0.05)), math.radians(a0 + st * (i + 0.95))
        P = lambda r, t: (r * math.cos(t), r * math.sin(t), 0)
        m.slab([P(r0, a), P(r1, a), P(r1, b), P(r0, b)], 0.42, "bone", None, 0.5)
        if i % 7 not in (2, 6) and i < n - 1:
            c, w = b, math.radians(st * 0.28)
            q = lambda r, t: (r * math.cos(t), r * math.sin(t), 0.32)
            m.slab([q(r0, c - w), q(r0 + (r1 - r0) * 0.62, c - w), q(r0 + (r1 - r0) * 0.62, c + w), q(r0, c + w)], 0.3, "iron", None, 0.35)


def keys(m):
    keyboard(m, 2.7, 4.2, 200, 340, 12)


def ring(m):
    keyboard(m, 2.9, 4.2, 0, 360, 28)
    m.hoop(4.35, 0.2, 0.5, "gold", 32, z=-0.25, u=0.42)


def pipes(m, row="gold", n=9, r=3.2, x=None):  # organ pipes on a half circle behind
    for i in range(n):
        t = i / (n - 1)
        a = math.radians(170 - 160 * t) if x is None else 0
        c = (r * math.cos(a), 0.4 + r * 0.7 * math.sin(a), 0) if x is None else (x * (2 * t - 1), 0, 0.6)
        h = 2.6 + 3.0 * math.sin(math.pi * t)
        b = m.m.copy()
        m.at(b @ MOVE(*c))
        m.lathe([(0, h + 0.45, row), (0.36, h, row), (0.36, 1.0, row), (0.2, 0.1, row), (0, 0, row)], 7, u=0.45)
        m.slab([(-0.18, -0.36, 1.15), (0.18, -0.36, 1.15), (0.14, -0.36, 1.6), (-0.14, -0.36, 1.6)], 0.1, "iron", None, 0.35)
        m.at(b)


def clef(m):  # treble clef, front plane
    p = [(0.15, 0, -0.35), (0.55, 0, 0.0), (0.4, 0, 0.55), (-0.15, 0, 0.7), (-0.8, 0, 0.35), (-0.9, 0, -0.4), (-0.35, 0, -1.0), (0.5, 0, -0.95), (1.0, 0, -0.3), (0.75, 0, 0.7), (0.05, 0, 1.6), (-0.3, 0, 2.5), (-0.05, 0, 3.2), (0.4, 0, 3.3), (0.45, 0, 2.6), (0.15, 0, 1.2), (0.15, 0, -1.2), (0.05, 0, -2.0), (-0.45, 0, -2.2)]
    m.tube(p, [0.12] + [0.2] * 16 + [0.17, 0.12], lambda t, k: m.g("gold", 0.42 + 0.1 * (k % 2)), n=5)
    m.orb((-0.5, 0, -2.05), 0.3, "gold", 0, u=0.5)


def staff(m):  # violet staff band round the die with gold notes
    for j in range(4):
        m.hoop(3.6, 0.1, 0.09, "violet", 34, 20, 340, z=0.45 * j - 0.7, u=0.5)
    for i in range(5):
        a = math.radians(60 + 60 * i)
        m.at(MOVE(3.6 * math.cos(a), 3.6 * math.sin(a), 0.4 * (i % 2)) @ ROT(math.degrees(a) + 90, "Z") @ ROT(0, "X"))
        b = m.m.copy()
        s = 0.55
        m.orb((-0.3 * s, 0, -0.9 * s), 0.55 * s, "gold", 0, sq=(1.15, 0.7, 0.85), u=0.5)
        m.box((0.2 * s, 0, 0.2 * s), (0.22 * s, 0.3 * s, 2.3 * s), "gold", 0.5)
        m.slab([(0.2 * s, 0, 1.35 * s), (1.0 * s, 0, 0.8 * s), (0.9 * s, 0, 0.2 * s), (0.2 * s, 0, 0.75 * s)], 0.16, "gold", None, 0.5)
        m.at(b)
    m.at(ROT(0, "Z"))


def ghost(m):  # ghost piano keys striking down, tips at z = 0
    for i in range(3):
        m.box((1.15 * (i - 1), 0, 2.6), (1.05, 0.8, 5.2), "violet", 0.62, chamfer=0.1)
    for x in (-0.58, 0.58):
        m.box((x, -0.55, 3.7), (0.6, 0.5, 3.2), "purple", 0.3, chamfer=0.1)


def gate(m):  # ghost organ: violet pipes in a gold frame, 9 wide
    pipes(m, "violet", 11, x=3.4)
    for s in (-1, 1):
        m.at(MOVE(s * 4.1, 0, 0))
        m.lathe([(0, 6.7, "gold"), (0.6, 6.2, "gold"), (0.4, 5.7, "gold"), (0.42, 0.7, "gold"), (0.8, 0.4, "gold"), (0.8, 0, "gold"), (0, 0, "gold")], 8, u=0.42)
        m.at(ROT(0, "Z"))
        m.arc(1.1, 100 if s > 0 else 80, -170 if s > 0 else 350, 0.35, ("gold", "sun"), 0.4, 9, c=(s * 2.6, -0.2, 6.6), grow=-0.6, lo=0.3, hi=0.8)
    m.box((0, 0, 6.35), (8.6, 0.7, 0.5), "gold", 0.45, chamfer=0.1)
    m.gem((0, -0.3, 6.9), 0.6, 0.95, "sun", 4)
    m.at(MOVE(0, -5.0, 0.4))
    keyboard(m, 4.0, 5.2, 48, 132, 12)
    m.at(ROT(0, "Z"))


def waves(m):
    for i, r in enumerate((2.0, 3.2, 4.6)):
        m.hoop(r, 0.2, 0.12, "violet" if i % 2 else "gold", 30, u=0.32)


PROPS = {"DisNote": note, "DisKeys": keys, "DisRing": ring, "DisPipes": pipes, "DisClef": clef, "DisStaff": staff, "DisGhost": ghost, "DisGate": gate, "DisWaves": waves}
