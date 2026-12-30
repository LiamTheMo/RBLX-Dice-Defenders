"""RB22 Antlered Shade: the giant with antlers and a mace. In iron he stands in Monarch Jino's way, as a shade he kneels to him (drop film of S03)."""
exec(open(os.path.join(HERE, "..", "heroes", "shades.py"), encoding="utf8").read())
NAME, ID = "ShadeGiant", "RB22"
PORTRAIT = ((3.4, -15.4, 10.4), (0.0, -0.1, 9.2), 62)
HERO = ((9, -24, 8.6), (-0.4, 0, 5.4), 42)
K = {"sh": (2.35, 7.3), "elbow": (3.5, 0.2, 5.6), "wrist": (3.86, -0.4, 4.0), "right": ((-3.5, 0.35, 6.0), (-4.1, -0.9, 5.5), (-4.35, -1.75, 5.5)), "shaft": (-4.4, -1.75, 5.5), "fist": 1.75, "chin": 8.1, "helm": (0.76, 2.0), "chest": 2.15, "waist": 1.72, "deep": 1.5, "fingers": True,
     "hem": (2.95, 1.9), "tongues": (1.2, 0.8, 1.5, 0.9, 1.3), "pauldron": 3.75, "thick": 1.36, "arm": 0.74, "stance": 2.05, "knee": 2.1, "leg": 0.86, "boot": (1.32, 1.1, 1.8)}
_, _, _x = hand_bones(K["wrist"], 0.72 * K["fist"])
BONES = shade_bones(K, extra={k: v for k, v in _x.items() if k.endswith("_L")})
BONES["Hand_L"], BONES["Fingers_L"] = ("Forearm_L", K["wrist"], tuple(V(K["wrist"]) + KN * 0.72 * K["fist"])), ("Hand_L", tuple(V(K["wrist"]) + KN * 0.72 * K["fist"]), tuple(V(K["wrist"]) + MID * 0.72 * K["fist"]))


def build():
    m, g = shade_body(K, right="grip")
    for s in (1, -1):
        P = lambda *q: [mx((x, y, z), s) for x, y, z in q]
        kw = dict(up=(0, -1, 0), n=5)
        m.limb(P((0.45, -0.1, 9.35), (0.95, -0.05, 9.62), (1.8, 0.0, 9.72), (2.8, 0.0, 9.98), (3.5, -0.05, 10.55), (3.28, -0.1, 11.35)), [(0.24, 0.24), (0.26, 0.24), (0.25, 0.22), (0.23, 0.2), (0.18, 0.16), (0, 0)], "armour", "Head", **kw)
        for a, b, c in (((1.62, 0, 9.7), (1.6, -0.05, 10.4), (0.98, -0.1, 11.0)), ((2.6, 0, 9.9), (2.72, -0.05, 10.8), (1.95, -0.1, 11.5)), ((3.3, 0, 10.3), (3.8, 0, 10.5), (4.1, 0, 11.05))):
            m.limb(P(a, b, c), [(0.2, 0.18), (0.17, 0.15), (0, 0)], "armour", "Head", **kw)
    x, y = K["shaft"][:2]
    shaft(m, x, y, 3.1, 8.6, 0.27, "under", "Hand_R", 7)
    r = lambda z, a: [(x + a * math.cos(math.tau * k / 6), y + a * math.sin(math.tau * k / 6), z) for k in range(6)]
    m.loft([r(2.3, 0.2), r(2.5, 0.46), r(3.0, 0.46), r(3.25, 0.3)], "armour", "Hand_R")
    m.loft([r(7.6, 0.3), r(7.72, 0.42), r(8.0, 0.42), r(8.1, 0.3)], "edge", "Hand_R")
    c = V((x, y, 9.3))
    for i in range(3):
        z, q = ((-0.72, 0.8), (0.0, 1.16), (0.72, 0.8))[i]
    m.loft([r(8.2, 0.5), r(8.6, 0.96), r(9.3, 1.14), r(10.0, 0.96), r(10.4, 0.5)], "armour", "Hand_R")
    spikes = [V((math.cos(math.tau * k / 6 + e * 0.5), math.sin(math.tau * k / 6 + e * 0.5), h)) for e, h in ((0, 0.0), (1, 0.85), (1, -0.85)) for k in range(6)] + [V((0, 0, 1))]
    for d in spikes:
        d = d.normalized()
        side = d.cross(V((0, 0, 1)) if abs(d.z) < 0.9 else V((1, 0, 0))).normalized()
        up = d.cross(side)
        b = c + d * 0.85
        m.loft([[b + side * 0.34, b + up * 0.34, b - side * 0.34, b - up * 0.34], [c + d * 1.78]], "edge", "Hand_R")
    return finish_build(m, g)
