"""RB21 Shade Guard, the heavy knight with the great shield in Monarch Jino's shadow army."""
exec(open(os.path.join(HERE, "..", "heroes", "shades.py"), encoding="utf8").read())
NAME, ID = "ShadeGuard", "RB21"
PORTRAIT = ((3.2, -13.4, 9.4), (0.0, -0.1, 8.5), 74)
HERO = ((8, -21, 8.2), (0.4, 0, 4.9), 48)
K = {"sh": (1.75, 7.15), "elbow": (2.5, 0.12, 5.7), "wrist": (2.72, -0.34, 4.4), "fist": 1.25, "chin": 7.72, "helm": (0.76, 2.3), "chest": 1.55, "waist": 1.22, "deep": 1.08,
     "hem": (2.15, 2.0), "tongues": (1.1, 0.7, 1.4, 0.8, 1.1), "pauldron": 2.85, "thick": 1.0, "arm": 0.52, "stance": 1.5, "knee": 2.1, "leg": 0.62, "boot": (0.92, 0.95, 1.4)}
BONES = shade_bones(K)


def build():
    m, g = shade_body(K)
    # the shield stands before his left side, strapped to the forearm: rim, field, crown
    o = V((2.75, -1.35, 4.05))
    u, v = V((1, 0.1, 0.07)).normalized(), V((-0.09, 0.0, 1)).normalized()
    n = u.cross(v).normalized()
    n = n if n.y < 0 else -n
    out = [(0.0, 3.75), (1.75, 2.9), (1.75, 0.2), (1.1, -0.6), (0.95, -2.2), (0.0, -3.7), (-0.95, -2.2), (-1.1, -0.6), (-1.75, 0.2), (-1.75, 2.9)]
    at = lambda pts, h: [o + u * x + v * z + n * h for x, z in pts]
    small = lambda q: [(x * q, z * q + 0.02) for x, z in out]
    F = "Forearm_L"
    m.loft([at(out, -0.1), at(out, 0.16), at(small(0.93), 0.24), at(small(0.8), 0.24), at(small(0.78), 0.12)], "edge", F, colors=lambda i, k: "edge" if i < 3 else "shadow")
    f0 = len(m.f)
    m.loft([at(small(0.79), 0.0), at(small(0.79), 0.13), at([(x * 0.1, z * 0.3 + 0.3) for x, z in out], 0.26)], "under", F)
    field = m.surface(f0)
    crown = [(-0.78, 0.55), (0.78, 0.55), (0.98, 1.7), (0.42, 1.2), (0.0, 2.15), (-0.42, 1.2), (-0.98, 1.7)]
    g.loft([at(crown, 0.12), at(crown, 0.3)], "flame", F)
    m.limb([V(K["wrist"]) + V((-0.1, -0.25, 0.7)), o + v * 0.7], [(0.2, 0.2)] * 2, "under", F, up=(0, 0, 1), n=5)
    return finish_build(m, g)
