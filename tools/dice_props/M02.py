"""M02 Solstice: sun disc with twelve burning rays, sun lotus, flame crescents, floor sun wheel, flame loop."""
from .kit import CIRC, ROT, V, math


def ray(m, r, h, w, sway, d, n=(0, -1, 0), thick=0.45, back=0.16):  # gold tongue on a wider crimson one
    N = V(n)
    m.flame(d * r, h, w, sway, ("gold", "sun"), n, d, thick, 0.0, 0.95)
    m.flame(d * (r - 0.05) - N * back, h * 1.1, w * 1.38, sway, ("rust", "rust"), n, d, 0.22, 0.0, 0.7)


def disc(m):  # front plane, centre at the origin
    m.plate(CIRC(2.35, 20), 0.34, "sun", 0.16, "sun", u=0.5)
    m.at(ROT(-90, "X"))
    m.hoop(2.75, 0.5, 0.28, "gold", 20, u=0.55)
    m.at(ROT(90, "X"))
    m.hoop(2.75, 0.5, 0.2, "sun", 20, u=0.4)
    m.at(ROT(0, "X"))
    for i in range(12):
        a = math.radians(30 * i)
        ray(m, 2.6, 1.75 if i % 2 else 1.45, 0.95, 0.34, V((math.cos(a), 0, math.sin(a))))


def lotus(m):  # foot on the floor: two rings of sun petals around the die
    for n, r, h, w, lean in ((7, 1.9, 2.7, 1.5, 0.45), (9, 2.9, 2.1, 1.35, 0.95)):
        for i in range(n):
            a = math.tau * (i + (0.5 if n == 9 else 0)) / n
            d = V((math.cos(a), math.sin(a), 0))
            path = [d * r + V((0, 0, -0.2)), d * (r + lean * 0.75) + V((0, 0, h * 0.35)), d * (r + lean) + V((0, 0, h * 0.72)), d * (r + lean * 0.55) + V((0, 0, h))]
            m.ribbon(path, [w * 0.6, w, w * 0.62, 0], d, 0.5, ("sun", "gold"), 0.12, 0.95)
            m.ribbon([p + d * 0.14 for p in path[:3]] + [path[3] + V((0, 0, 0.12))], [w * 0.8, w * 1.22, w * 0.8, 0], d, 0.22, ("rust", "rust"), 0.05, 0.7)


def crescent(m, r, a0, a1, w, axes, c=(0, 0, 0), back=(0, 0.16, 0), n=9):
    m.arc(r, a0, a1, w, ("sun", "gold"), 0.45, n, axes, c, lo=0.35, hi=1.0, peak=0.55)
    m.arc(r + w * 0.14, a0 - 4, a1 + 4, w * 1.2, ("rust", "rust"), 0.22, n, axes, V(c) + V(back), lo=0.1, hi=0.75, peak=0.55)


FRONT = ((1, 0, 0), (0, 0, 1))


def slash(m):  # one great crescent in the front plane
    crescent(m, 2.4, 205, 25, 1.25, FRONT)


def dance(m):  # four crescents circle the centre, points inward
    for i in range(4):
        a = math.radians(90 * i + 45)
        c = V((math.cos(a), 0, math.sin(a))) * 2.0
        crescent(m, 1.35, 90 * i - 40, 90 * i + 130, 0.95, FRONT, c, n=7)


def comet(m):  # crescent flying to -Y, horns trailing
    ax = ((1, 0, 0), (0, 1, 0))
    m.arc(1.5, 200, 340, 1.1, ("sun", "gold"), 0.7, 8, ax, (0, 0.6, 0), lo=0.4, hi=1.0)
    m.arc(1.75, 192, 348, 1.15, ("rust", "rust"), 0.45, 8, ax, (0, 0.75, 0), lo=0.1, hi=0.8)
    m.flame((0, -0.2, 0), 3.0, 0.8, 0.12, ("sun", "fire"), (0, 0, 1), (0, 1, 0), 0.6, 1.0, 0.2)


def wheel(m):  # flat on the floor: hoop and twelve S rays
    m.hoop(2.9, 0.42, 0.26, "gold", 24, u=0.55)
    for i in range(12):
        a = math.radians(30 * i)
        ray(m, 3.05, 2.7 if i % 2 else 2.2, 0.95, 0.4, V((math.cos(a), math.sin(a), 0)), (0, 0, 1), 0.4, 0.1)


def loop(m):  # flame ribbon winding round the die
    for s in (0, math.pi):
        pts = [V(((2.4 + 0.5 * t) * math.cos(s + 3.9 * t), (2.4 + 0.5 * t) * math.sin(s + 3.9 * t), -1.4 + 3.2 * t)) for t in [i / 11 for i in range(12)]]
        ws = [0.85 * math.sin(math.pi * min(1, 0.08 + i / 11 * 0.92)) if 0 < i < 11 else 0 for i in range(12)]
        m.tube(pts, ws, lambda t, k: m.g(("gold", "crimson", "rust", "sun")[k], 0.3 + 0.65 * t), flat=((0, 0, 1), 0.3))


PROPS = {"SunDisc": disc, "SunLotus": lotus, "SunSlash": slash, "SunDance": dance, "SunComet": comet, "SunWheel": wheel, "SunLoop": loop}
