"""M04 Twin Void: red and blue orb each held by a crescent, void shell, yin-yang swirl, void orb in violet crescents, rift pool, shards."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))
FLAT = ((1, 0, 0), (0, 1, 0))


def twin(row, turn):
    rows = {"red": ("hot", "crimson"), "blue": ("blue", "blue"), "violet": ("magenta", "violet")}[row]

    def d(m):  # orb in the middle of its crescent
        m.at(ROT(turn, "Y"))
        m.orb((0, 0, 0), 0.85, "red" if row == "red" else row, 1, u=0.5)
        m.arc(1.45, 60, 285, 0.8, rows, 0.6, 10, FRONT, lo=0.25, hi=0.85, peak=0.45)
        m.arc(1.75, 95, 200, 0.22, rows, 0.6, 6, FRONT, (-0.25, 0, 0), lo=0.6, hi=1.0)
    return d


def cres(row):
    rows = ("hot", "crimson") if row == "red" else ("blue", "blue")

    def d(m):  # great crescent in the front plane, open to +x
        m.arc(3.0, 75, 285, 1.35, rows, 0.7, 14, FRONT, lo=0.2, hi=0.95, peak=0.5)
        m.arc(3.75, 120, 215, 0.3, rows, 0.6, 7, FRONT, lo=0.5, hi=1.0)
    return d


def swirl(m):  # floor: red and blue comma chase each other
    for s, rows in ((0, ("hot", "crimson")), (180, ("blue", "blue"))):
        m.arc(2.9, s, s + 165, 1.3, rows, 0.4, 12, FLAT, (0, 0, 0.2), grow=-0.7, peak=0.3, lo=0.9, hi=0.15)
        m.arc(3.7, s + 40, s + 120, 0.3, rows, 0.6, 6, FLAT, (0, 0, 0.25), lo=0.5, hi=1.0)


def shell(m):  # broken void egg on the floor, jagged, violet edges inside
    n = 9
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        h = (2.6, 1.7, 2.2, 1.3, 2.9, 1.6, 2.3, 1.4, 2.0)[i]
        p = lambda a, r, z: V((r * math.cos(a), r * math.sin(a), z))
        am = (a0 + a1) / 2
        m.slab([p(a0, 2.0, -0.2), p(a1, 2.0, -0.2), p(a1, 2.75, h * 0.55), p(am, 2.85, h), p(a0, 2.75, h * 0.5)], 0.34, "void", "violet", 0.58, 0.5)
        m.ribbon([p(am, 2.6, 0.02), p(am + 0.1, 3.7, 0.02), p(am - 0.06, 4.9 - (i % 3) * 0.5, 0.02)], [0.34, 0.24, 0], (0, 0, 1), 0.3, ("violet", "magenta"), 1.0, 0.3)


def core(m):  # black faceted sphere held by two violet crescents
    m.orb((0, 0, 0), 1.55, "void", 1, u=0.5, k=0.5)
    m.arc(2.15, 25, 185, 0.85, ("magenta", "violet"), 0.7, 11, FRONT, lo=0.3, hi=1.0, peak=0.5)
    m.arc(2.15, 205, 365, 0.85, ("magenta", "violet"), 0.7, 11, FRONT, lo=0.3, hi=1.0, peak=0.5)


def rays(m):  # violet crystals flung out from a ring, front plane
    m.at(ROT(90, "X"))
    m.hoop(2.0, 0.16, 0.2, "white", 24, u=0.6)
    m.at(ROT(0, "X"))
    for i in range(14):
        a = math.radians(360 / 14 * i + (8 if i % 2 else 0))
        r, L = (2.7, 1.5) if i % 2 else (3.7, 0.95)
        d = V((math.cos(a), 0, math.sin(a)))
        m.ribbon([d * r, d * (r + L * 0.35), d * (r + L)], [0, 0.55 if i % 2 else 0.4, 0], (0, -1, 0), 0.6, ("magenta", "violet"), 0.35, 1.0)


def pool(m):  # floor: jagged void pool with violet crystal rim
    n = 18
    R = [3.5 + 0.35 * math.sin(i * 2.4) for i in range(n)]
    P = [V((R[i] * math.cos(math.tau * i / n), R[i] * math.sin(math.tau * i / n), 0)) for i in range(n)]
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        m.lit([V((0, 0, 0.12)), a + V((0, 0, 0.1)), b + V((0, 0, 0.1))], "void", (0, 0, 1), 0.25 + 0.12 * (i % 2), 0.1)
        m.lit([a + V((0, 0, 0.1)), b + V((0, 0, 0.1)), b * 1.07 + V((0, 0, 0.3)), a * 1.07 + V((0, 0, 0.3))], "violet", (0, 0, 1), 0.65, 0.2)
        m.lit([a * 1.07 + V((0, 0, 0.3)), b * 1.07 + V((0, 0, 0.3)), b * 1.13, a * 1.13], "violet", a + b, 0.45, 0.3)
    for i in range(9):
        a = math.radians(40 * i + 9)
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 3.6, (d * 0.75 + V((0, 0, 1))).normalized(), 0.42, 1.7 if i % 2 else 1.1, rows=("violet", "magenta", "violet"), n=5, lo=0.2)


PROPS = {"VoidTwinRed": twin("red", 0), "VoidTwinBlue": twin("blue", 180), "VoidCresRed": cres("red"), "VoidCresBlue": cres("blue"), "VoidSwirl": swirl, "VoidShell": shell, "VoidCore": core, "VoidRays": rays, "VoidPool": pool}
