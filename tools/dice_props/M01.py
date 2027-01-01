"""M01 Dreadwing: iron bat wings, flame crown with gold crystals, winged-flame mark, fire comet, talon trap, blaze ring, fire whirl."""
from .kit import MIRROR, MOVE, ROT, V, math


def wing(m):  # shoulder at the origin, spread to +x, iron panels between four fingers, burning scalloped rim
    wrist = V((1.7, 0.5, 2.1))
    tips = [V((3.9, 1.5, 3.5)), V((4.3, 1.4, 0.9)), V((3.3, 1.0, -0.9)), V((1.7, 0.5, -1.7))]
    dips = [V((3.2, 1.05, 1.75)), V((3.0, 0.95, 0.1)), V((1.95, 0.6, -0.75))]
    root = V((0, 0, 0))
    m.slab([wrist, tips[0], dips[0]], 0.16, "iron", u=0.5)
    m.slab([wrist, dips[0], tips[1]], 0.16, "iron", u=0.34)
    m.slab([wrist, tips[1], dips[1]], 0.16, "iron", u=0.5)
    m.slab([wrist, dips[1], tips[2], root], 0.16, "iron", u=0.3)
    m.slab([root, tips[2], dips[2]], 0.16, "iron", u=0.46)
    m.slab([root, dips[2], tips[3]], 0.16, "iron", u=0.26)
    for a, b in zip([wrist, wrist, root, root], tips):
        m.tube([a, a.lerp(b, 0.55) + V((0, -0.12, 0.12)), b + (b - a) * 0.06], [0.17, 0.12, 0], lambda t, k: m.g("iron", 0.55 + 0.4 * (k % 2)), n=4)
    m.tube([root, V((0.7, 0.1, 1.3)), wrist, wrist + V((0.05, -0.1, 0.85))], [0.24, 0.22, 0.26, 0], lambda t, k: m.g("iron", 0.5 + 0.45 * (k % 2)), n=5)
    rim = [tips[0], dips[0], tips[1], dips[1], tips[2], dips[2], tips[3]]
    for a, b in zip(rim, rim[1:]):
        m.ribbon([a, a.lerp(b, 0.5), b], [0.05, 0.34, 0.05], (0, -1, 0.2), 0.26, ("fire", "ember"), 0.4, 0.9)
    m.gem(wrist + V((0, -0.28, 0)), 0.2, 0.42, "gold")


def mirrored(draw):
    def d(m):
        m.at(MIRROR)
        draw(m)
    return d


def crown(m):  # foot at the origin (top of the die)
    for i, (h, w) in enumerate([(3.0, 1.05), (1.9, 0.85), (2.4, 0.9), (1.7, 0.8), (2.4, 0.9), (1.9, 0.85)]):
        a = math.radians(-90 + 60 * i)
        r = 0.95 if i else 0.35
        d = V((math.cos(a), math.sin(a), 0))
        m.flame(d * r, h, w, 0.22 if i % 2 else -0.22, up=d * 0.28 + V((0, 0, 1)), normal=(d.y * -0.3, -1, 0), thick=0.6)
    m.hoop(1.35, 0.5, 0.22, "ember", 8, u=0.6)
    for i in range(4):  # gold crystals circle with it
        a = math.radians(45 + 90 * i)
        m.gem((3.2 * math.cos(a), 3.2 * math.sin(a), 0.1 + 0.4 * (-1) ** i), 0.22, 0.55, "gold", u=0.6)


def mark(m):  # winged flame over a marked enemy, foot at the origin
    m.flame((0, 0, 0.55), 2.3, 1.15, 0.16, thick=0.5)
    m.flame((-0.42, 0.06, 0.6), 1.35, 0.6, -0.2, thick=0.5)
    m.flame((0.42, 0.06, 0.6), 1.35, 0.6, 0.2, thick=0.5)
    for s in (1, -1):
        m.ribbon([(0, -0.1, 0.35), (s * 0.7, -0.05, 0.5), (s * 1.35, 0.05, 1.0), (s * 1.75, 0.15, 1.95)], [0.5, 0.75, 0.5, 0], (0, -1, 0), 0.34, ("iron", "iron"), 0.25, 0.95)
        m.ribbon([(s * 0.3, 0, 0.2), (s * 0.85, 0.05, 0.1), (s * 1.3, 0.12, 0.5)], [0.1, 0.4, 0], (0, -1, 0), 0.24, ("iron", "iron"), 0.1, 0.7)
    m.gem((0, -0.3, 0.45), 0.3, 0.55, "gold")


def comet(m):  # flies to -Y
    m.at(ROT(90, "X"))  # +z of the shapes becomes -Y
    m.gem((0, 0, 0.5), 0.62, 1.15, "fire", n=5, u=0.75)
    m.at(ROT(-90, "X"))
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), math.sin(a), 0))
        m.flame(d * 0.42 + V((0, 0, -0.5)), 2.6 if i % 2 else 3.4, 0.7, 0.12 * (-1) ** i, rows=("fire", "ember") if i % 2 else ("ember", "ember"), normal=d, up=V((0, 0, 1)) + d * 0.12, thick=0.5, lo=1.0, hi=0.15)


def talons(m):  # foot on the floor, eight claws curl over the centre
    for i in range(8):
        m.at(ROT(45 * i, "Z"))
        h = 3.3 if i % 2 else 2.6
        m.ribbon([(2.7, 0, -0.3), (3.1, 0, h * 0.35), (2.6, 0, h * 0.75), (1.5, 0, h)], [1.25, 1.1, 0.7, 0], (0, 1, 0), 0.75, ("iron", "iron"), 0.12, 0.95)
        m.ribbon([(2.95, 0, 0.0), (3.4, 0, h * 0.38), (2.85, 0, h * 0.82)], [0.2, 0.32, 0], (0, 1, 0), 0.5, ("fire", "fire"), 0.2, 0.8)


def blaze(m):  # flat wheel of flung fire blades
    for r, n, w, L, g, off in ((1.1, 7, 1.15, 62, 2.6, 0), (3.0, 11, 1.0, 40, 2.4, 14)):
        for i in range(n):
            a = 360 / n * i + off
            m.arc(r, a, a + L, w * (1 if i % 2 else 0.75), ("fire", "ember") if i % 2 else ("ember", "fire"), 0.6, 6, ((1, 0, 0), (0, 1, 0)), (0, 0, 0.3), grow=g * (1 if i % 2 else 0.75), peak=0.4, lo=1.0, hi=0.1)


def whirl(m):  # two climbing fire ribbons round the die
    for s in (0, math.pi):
        pts = [(2.7 * math.cos(s + 4.6 * t), 2.7 * math.sin(s + 4.6 * t), -1.8 + 5.2 * t) for t in [i / 12 for i in range(13)]]
        m.tube(pts, [0.55 * math.sin(math.pi * min(1, 0.06 + t / 12 * 0.94)) if 0 < t < 12 else 0 for t in range(13)], lambda t, k: m.g("fire" if k in (0, 3) else "ember", 0.15 + 0.85 * t), flat=((0, 0, 1), 0.32))


PROPS = {"DreadWingL": wing, "DreadWingR": mirrored(wing), "DreadCrown": crown, "DreadMark": mark, "DreadComet": comet, "DreadTalons": talons, "DreadBlaze": blaze, "DreadWhirl": whirl}
