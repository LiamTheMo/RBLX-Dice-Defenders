"""M03 Hellrush: three-finger claws, broken iron ring, X rake, ghost cube, chain with hooks, cracked rocks."""
from .kit import MIRROR, MOVE, ROT, V, math

FRONT = ((1, 0, 0), (0, 0, 1))


def blade(m, pts, w, thick=0.55, rows=("hot", "crimson"), n=(0, -1, 0), lo=0.1, hi=0.75):  # four-point tapered claw with a ridge
    m.ribbon(pts, [0, w * 0.8, w, w * 0.6, 0], n, thick, rows, lo, hi)


def claws(m):  # right-hand set: three blades arch out from the shoulder and down, tips below
    for i, (x, z, k) in enumerate(((0.9, 1.5, 1.0), (0.45, 0.75, 1.0), (0.0, 0.0, 0.92))):
        p = lambda a, b: V((x + a * k, -0.35 * i, z + b * k))
        blade(m, [p(0, 0), p(1.0, 0.15), p(1.85, -0.45), p(2.4, -1.4), p(2.6, -2.8)], 0.85)


def mirrored(m):
    m.at(MIRROR)
    claws(m)


def ring(m):  # broken black ring in the front plane, red rim inside
    for a0, a1 in ((62, 118), (128, 172), (8, 52), (182, 232), (308, 358)):
        m.at(ROT(90, "X"))
        m.hoop(3.35, 0.8, 0.45, "void", 5, a0, a1, u=0.42, k=0.5)
        m.at(ROT(-90, "X"))
        m.hoop(3.35, 0.8, 0.45, "void", 5, -a1, -a0, u=0.42, k=0.5)
        m.at(ROT(90, "X"))
        m.hoop(2.62, 0.16, 0.3, "red", 5, a0 + 3, a1 - 3, u=0.5)
    m.at(ROT(0, "X"))


def rake(m):  # three parallel slashes in the front plane, running down to the right
    for i in range(3):
        o = V((0.75, 0, 0.75)) * (i - 1)
        L = 3.0 if i == 1 else 2.4
        d, s = V((0.78, 0, -0.62)), V((0.62, 0, 0.78))
        pts = [o - d * L, o - d * L * 0.5 + s * 0.3, o + s * 0.42, o + d * L * 0.5 + s * 0.3, o + d * L]
        blade(m, pts, 0.85, 0.5, ("hot", "red"), lo=0.3, hi=1.0)


def xburst(m):  # six claws crossing in one point
    for s in (1, -1):
        for v in (1, -1):
            for i in range(3 if v > 0 else 2):
                a = math.radians(22 + 17 * i) * v
                d = V((s * math.cos(a), 0, math.sin(a)))
                q = V((-d.z, 0, d.x)) * s * v * -1
                L = 4.6 - 0.35 * i
                pts = [d * 0.2, d * L * 0.3 - q * 0.12, d * L * 0.58 - q * 0.32, d * L * 0.82 - q * 0.12, d * L + q * 0.55]
                blade(m, pts, 0.95, 0.6, ("hot", "crimson"), lo=1.0, hi=0.12)
    m.star(4, 1.3, 0.3, 0.9, "white", "hot", 45, y=-0.35, u=0.65)


def lunge(m):  # claw head flying to -Y
    for i in range(3):
        a = math.radians(90 + 120 * i)
        o = V((math.cos(a), 0, math.sin(a)))
        pts = [o * 0.75 + V((0, 2.6, 0)), o * 1.15 + V((0, 1.4, 0)), o * 1.2 + V((0, 0.2, 0)), o * 0.8 + V((0, -0.9, 0)), o * 0.12 + V((0, -1.8, 0))]
        blade(m, pts, 0.8, 0.5, ("hot", "crimson"), o, 0.1, 0.9)


def ghost(m):  # speed double: open red die frame with speed blades behind (+Y)
    h, t = 1.6, 0.3
    for s1 in (-1, 1):
        for s2 in (-1, 1):
            m.box((0, s1 * h, s2 * h), (2 * h + t, t, t), "red", 0.55)
            m.box((s1 * h, 0, s2 * h), (t, 2 * h - t, t), "red", 0.5)
            m.box((s1 * h, s2 * h, 0), (t, t, 2 * h - t), "crimson", 0.55)
            m.ribbon([(s1 * 1.3, 1.8, s2 * 0.9), (s1 * 1.35, 3.4, s2 * 0.9), (s1 * 1.3, 5.4, s2 * 0.9)], [0.5, 0.35, 0], (0, 0, 1), 0.3, ("red", "crimson"), 0.8, 0.15)


def chain(m):  # floor: ring of links, four hooks bend in
    n, r = 16, 2.6
    for i in range(n):
        a = 360 / n * i
        m.at(ROT(a, "Z") @ MOVE(r, 0, 0.35) @ ROT(90 if i % 2 else 0, "Y"))
        c = [(0.3, 0.62), (0.3, -0.62), (0, -0.82), (-0.3, -0.62), (-0.3, 0.62), (0, 0.82)]
        pts = [V((x, y, 0)) for x, y in c]
        for j in range(6):
            m.tube([pts[j], pts[(j + 1) % 6]], [0.15, 0.15], lambda t, k: m.g("crimson", 0.35 + 0.28 * (k % 3)), n=4)
    for i in range(4):
        m.at(ROT(45 + 90 * i, "Z"))
        m.ribbon([(2.7, 0, 0), (2.95, 0, 1.1), (2.5, 0, 2.1), (1.5, 0, 2.5), (0.8, 0, 1.9)], [0.6, 0.7, 0.6, 0.42, 0], (0, 1, 0), 0.7, ("hot", "crimson"), 0.15, 0.8)


def rocks(m):  # floor: burning X crack and thrown slabs
    for i in range(4):
        d = ROT(45 + 90 * i, "Z") @ V((1, 0, 0))
        s = V((-d.y, d.x, 0))
        m.ribbon([d * 0.1, d * 1.2 + s * 0.18, d * 2.2 - s * 0.15, d * 3.2 + s * 0.2, d * 4.3], [0.7, 0.5, 0.4, 0.26, 0], (0, 0, 1), 0.3, ("gold", "fire"), 1.0, 0.25)
    for i, (r, a, z, s) in enumerate(((3.1, 10, 0.5, 0.75), (3.4, 80, 1.7, 0.55), (2.9, 165, 0.4, 0.85), (3.6, 205, 1.3, 0.5), (3.0, 262, 0.7, 0.8), (3.5, 310, 2.0, 0.45), (3.2, 345, 1.4, 0.4), (3.3, 125, 2.6, 0.35))):
        a = math.radians(a)
        m.at(MOVE(r * math.cos(a), r * math.sin(a), z) @ ROT(47 * i, "Z") @ ROT(35 + 20 * i, "X"))
        m.box((0, 0, 0), (1.5 * s, 0.9 * s, 1.1 * s), "void", 0.36, 0.4, 0.22)


PROPS = {"HellClawR": claws, "HellClawL": mirrored, "HellRing": ring, "HellRake": rake, "HellX": xburst, "HellLunge": lunge, "HellGhost": ghost, "HellChain": chain, "HellRocks": rocks}
