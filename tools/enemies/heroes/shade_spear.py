"""RB20 Shade Spearman, a foot soldier of Monarch Jino's shadow army."""
exec(open(os.path.join(HERE, "..", "heroes", "shades.py"), encoding="utf8").read())
NAME, ID = "ShadeSpear", "RB20"
PORTRAIT = ((3.2, -13.4, 9.0), (0.0, -0.1, 8.4), 78)
HERO = ((8, -21, 8.2), (-0.3, 0, 5.2), 48)
K = {"sh": (1.3, 7.0), "elbow": (1.85, 0.1, 5.7), "wrist": (2.12, -0.22, 4.55), "right": ((-1.95, 0.25, 5.85), (-2.2, -0.62, 5.55), (-2.3, -1.15, 5.55)), "shaft": (-2.34, -1.15, 5.55), "fist": 1.0, "chin": 7.35, "helm": (0.7, 2.65), "chest": 1.12, "waist": 0.86, "deep": 0.84,
     "hem": (1.62, 2.5), "tongues": (0.95, 0.6, 1.2, 0.7, 0.95), "pauldron": 2.0, "thick": 0.74, "arm": 0.36, "stance": 1.1, "knee": 2.3, "leg": 0.46, "boot": (0.62, 0.86, 1.15)}
BONES = shade_bones(K)


def build():
    m, g = shade_body(K, right="grip")
    x, y = K["shaft"][:2]
    shaft(m, x, y, 0.1, 9.6, 0.13, "under", "Hand_R")
    r = lambda z, a, b: [(x + a * i, y + b * j, z) for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    m.loft([r(0.0, 0.18, 0.18), r(0.1, 0.24, 0.24), r(0.7, 0.24, 0.24), r(0.78, 0.15, 0.15)], "armour", "Hand_R")
    m.loft([r(8.7, 0.16, 0.16), r(8.86, 0.27, 0.27), r(9.16, 0.17, 0.17), r(9.3, 0.17, 0.17), r(9.8, 0.46, 0.2), [(x, y, 11.7)]], "edge", "Hand_R")
    return finish_build(m, g)
