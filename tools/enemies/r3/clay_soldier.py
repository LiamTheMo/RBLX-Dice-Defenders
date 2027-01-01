"""R3N1 Clay Soldier: a temple figure that walks: fired clay, pressed cuneiform wedges, a reed shield and a short spear."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "ClaySoldier", "R3N1"
PORTRAIT = ((3.0, -12, 7.8), (0.0, -0.1, 7.7), 66)
HERO = ((8, -20, 7.2), (0, 0, 4.9), 60)
PAL = {"clay": ("E9A877", "CE8A5A", "A0653F", "74462B"), "dark": ("A86A48", "8A5236", "653A26", "47281A"), "reed": ("DDC278", "BD9F58", "8B733D", "5F4E29"), "lapis": ("4F84E0", "3465BE", "244788", "183160"), "wood": ("8A6038", "6E4A2A", "4C321C", "332113"),
       "bronze": ("F0BE62", "D49B40", "9E702A", "6D4B1C"), "crack": "54301F", "ink": "2C1810", "eye": "9BE8FF"}
BONES = human(**SOLDIER, extra=dict(SPEAR_ARM))


def build():
    m, g = Mesh(), Mesh()
    H, C, S, B, Z = "Head", "Chest", "Spine", "Hips", -0.5
    skin = face(m, "clay", z=Z)
    nose(m, "clay", z=Z)
    for s in (1, -1):
        side = (lambda q: [(x, y + Z) for x, y in q]) if s > 0 else (lambda q: flip([(x, y + Z) for x, y in q]))
        ear(m, s, "clay", z=Z)
        m.decal(skin, side([(0.12, 8.08), (0.42, 7.98), (0.66, 8.14), (0.42, 8.4), (0.14, 8.34)]), 0.03, "ink", H)
        g.octa(mx((0.38, -1.02, 8.2 + Z), s), 0.13, 0.08, 0.1, "eye", H)
        m.decal(skin, side([(0.04, 8.4), (0.4, 8.5), (0.74, 8.42), (0.72, 8.56), (0.38, 8.66), (0.04, 8.56)]), 0.09, "dark", H)
    m.decal(skin, [(x, y + Z) for x, y in band([(-0.34, 7.76), (0.34, 7.76)], 0.045)], 0.03, "crack", H)
    beard(m, 7.62 + Z, -1.0, 0.66, 2, "dark", "dark", H, h=0.42)
    # pointed helmet with a cheek band
    m.loft([oval_ring(q + Z, 0, -0.03, r, r * 1.02, 10) for q, r in ((8.68, 0.95), (8.68, 1.08), (9.0, 1.1), (9.3, 0.98), (9.9, 0.55), (10.35, 0.16))] + [[V((0, 0, 10.75 + Z))]], "clay", H, colors=lambda i, k: "dark" if i < 2 else "clay")
    for s in (1, -1):
        m.loft([[mx(p, s) for p in q] for q in ([(0.72, -0.62, 8.8 + Z), (0.98, -0.3, 8.8 + Z), (0.98, 0.3, 8.8 + Z), (0.72, 0.4, 8.8 + Z)], [(0.8, -0.66, 7.85 + Z), (1.04, -0.36, 7.85 + Z), (1.04, -0.05, 7.85 + Z), (0.8, 0.0, 7.85 + Z)])], "dark", H)
    f0 = len(m.f)
    torso(m, "clay", 1.24, 7.05, 6.35, 5.95, 5.05, 1.0, 4.4, depth=0.92, trap=0.5)
    chest = m.surface(f0)
    for pts in ([(-0.75, 6.5), (-0.5, 6.2), (-0.62, 5.95), (-0.3, 5.7)], [(0.62, 5.6), (0.42, 5.35), (0.55, 5.12)]):
        m.decal(chest, band(pts, 0.045), 0.025, "crack", C)
    for i in range(3):  # wedges pressed into the breast
        for k in range(2):
            x, z = 0.3 + 0.27 * i, 6.52 - 0.3 * k
            m.decal(chest, [(x, z), (x + 0.2, z + 0.06), (x + 0.2, z - 0.09)], 0.03, "ink", C)
    b = lambda z, a, d: ring(z, a, d, d, 12, 0.9)
    m.loft([b(4.4, 0.95, 0.85), b(4.4, 1.2, 1.08), b(4.8, 1.16, 1.04), b(4.8, 0.9, 0.8)], "lapis", B)
    flounce(m, [(4.6, 3.65, 1.12, 1.0, 0.3), (3.9, 2.9, 1.36, 1.18, 0.34)], ["reed"], "dark", teeth=4)
    soldier_limbs(m, "clay", "lapis", "dark", None)
    _, n = round_shield(m, (2.55, -1.15, 4.3), 1.45, "reed", "wood", "bronze", "Hand_L")
    x, y = SPEAR
    m.limb([(x, y, 1.4), (x, y, 8.2)], [(0.16, 0.16), (0.16, 0.16)], "wood", "Hand_R", up=(0, -1, 0), n=6)
    m.loft([[(x - a, y, z), (x, y - 0.13 * k, z), (x + a, y, z), (x, y + 0.13 * k, z)] for a, z, k in ((0.14, 8.0, 1), (0.42, 8.5, 1), (0.02, 9.6, 0.1))], "bronze", "Hand_R")
    m.limb([(x, y, 7.75), (x, y, 8.1)], [(0.25, 0.25), (0.22, 0.22)], "lapis", "Hand_R", up=(0, -1, 0), n=6)
    return finish_build(m, g)
