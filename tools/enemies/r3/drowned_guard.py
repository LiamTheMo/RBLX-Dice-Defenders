"""R4N1 Drowned Guard: a gate soldier the river kept: green bronze, torn weed, a cracked hook spear."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "DrownedGuard", "R4N1"
PORTRAIT = ((3.0, -12, 7.6), (0.0, -0.1, 7.6), 66)
HERO = ((8, -20, 7.2), (0, 0, 4.9), 60)
PAL = {"skin": ("86A79C", "688A80", "49645D", "31453F"), "verdi": ("5FB59C", "43927D", "2D6959", "1D483D"), "dark": ("34474C", "243338", "172226", "0F1719"), "weed": ("7E9A3E", "5F782C", "42541E", "2C3814"), "wood": ("5F4B3E", "47372D", "31261F", "201814"),
       "cloth": ("56666B", "3F4C51", "2A3438", "1A2124"), "shell": ("E6D9C4", "C9B99F", "978872", "6A5F4F"), "ink": "0A1012", "eye": "63FFC9"}
BONES = human(**SOLDIER, extra={**SPEAR_ARM, "Weed": ("Head", (0, 0.5, 8.4), (0, 1.0, 6.4)), "Rag": ("Hips", (0, 0.9, 4.6), (0, 1.3, 2.4))})


def build():
    m, g = Mesh(), Mesh()
    H, C, S, B, Z = "Head", "Chest", "Spine", "Hips", -0.5
    skin = face(m, "skin", z=Z)
    for s in (1, -1):
        side = (lambda q: [(x, y + Z) for x, y in q]) if s > 0 else (lambda q: flip([(x, y + Z) for x, y in q]))
        m.decal(skin, side([(0.1, 8.0), (0.46, 7.92), (0.7, 8.1), (0.46, 8.42), (0.12, 8.36)]), 0.03, "ink", H)
        g.octa(mx((0.38, -1.02, 8.16 + Z), s), 0.16, 0.08, 0.12, "eye", H)
    m.decal(skin, [(-0.42, 7.72 + Z), (-0.14, 7.82 + Z), (0.14, 7.82 + Z), (0.42, 7.72 + Z), (0.14, 7.66 + Z), (-0.14, 7.66 + Z)], 0.03, "ink", H)
    # a round helmet with a fin like a carp's and a nose guard
    m.loft([oval_ring(q + Z, 0, 0.02, r, r * 1.05, 10) for q, r in ((8.55, 0.94), (8.5, 1.1), (8.85, 1.14), (9.35, 0.98), (9.7, 0.55), (9.82, 0.15))], "verdi", H, colors=lambda i, k: "dark" if i == 1 else "verdi")
    m.loft([[(-0.1, -1.0, 8.7 + Z), (0.1, -1.0, 8.7 + Z), (0.1, -1.2, 8.7 + Z), (-0.1, -1.2, 8.7 + Z)], [(-0.13, -1.02, 7.98 + Z), (0.13, -1.02, 7.98 + Z), (0.1, -1.26, 7.98 + Z), (-0.1, -1.26, 7.98 + Z)]], "verdi", H)
    fin = [(-0.75, 9.35), (-0.95, 10.25), (-0.35, 10.05), (-0.25, 10.65), (0.3, 10.3), (0.55, 10.7), (0.85, 10.1), (1.35, 10.15), (1.2, 9.0), (0.9, 8.6)]
    m.loft([[(x, y, z + Z) for y, z in fin] for x in (-0.07, 0.07)], "weed", H)
    for s in (1, -1):
        for k in range(3):
            y = 0.1 + 0.32 * k
            m.lock(mx((0.95, y, 8.6 + Z), s), mx((1.2, y + 0.1, 7.6 + Z), s), mx((1.05 - 0.1 * k, y + 0.25, 6.3 + 0.35 * k + Z), s), 0.22, 0.09, "weed", [H, "Weed", "Weed", "Weed"], out=(s, 0, 0))
    f0 = len(m.f)
    torso(m, "skin", 1.24, 7.05, 6.35, 5.95, 5.05, 0.94, 4.4, depth=0.92, trap=0.5)
    # half a breastplate, broken off across the ribs
    chest = m.surface(f0)
    m.decal(chest, [(-1.0, 6.75), (0.45, 6.85), (0.3, 6.45), (0.55, 6.1), (0.1, 5.85), (0.2, 5.5), (-0.4, 5.62), (-0.85, 5.35)], 0.14, "verdi", C)
    for k, (x, z) in enumerate(((0.7, 5.75), (0.85, 5.95), (0.62, 5.45))):  # barnacles on the ribs
        m.octa((x, -0.92, z), 0.17, 0.16, 0.17, "shell", C)
    for s, nm in ((-1, "R"),):
        c = V((-1.35, 0.0, 6.95))
        rr = lambda k, z: [c + V((0.85 * k * math.cos(math.tau * j / 8), 0.9 * k * math.sin(math.tau * j / 8), z)) for j in range(8)]
        m.loft([rr(1.0, -0.5), rr(1.06, -0.25), rr(0.75, 0.15), rr(0.25, 0.3)], "verdi", {C: 0.55, "UpperArm_R": 0.45})
    b = lambda z, a, d: ring(z, a, d, d, 12, 0.9)
    m.loft([b(4.4, 0.92, 0.84), b(4.4, 1.18, 1.06), b(4.8, 1.12, 1.0), b(4.8, 0.86, 0.78)], "dark", B)
    flounce(m, [(4.6, 2.75, 1.14, 1.0, 0.45)], ["cloth"], "dark", teeth=5, jag=0.6)
    for k, x in enumerate((-0.6, -0.1, 0.45)):
        m.lock((x, -1.08, 4.6), (x * 1.1, -1.55, 3.6), (x * 1.2, -1.5, 2.3 + 0.3 * (k % 2)), 0.17, 0.08, "weed", B, out=(0, -1, 0))
    soldier_limbs(m, "skin", "verdi", "dark", "verdi")
    # a half shield: the river ate the rest
    c, R = V((2.55, -1.1, 4.35)), Matrix.Rotation(0.25, 3, "Z")
    out = [(-0.95, 1.6), (0.0, 1.85), (0.95, 1.5), (1.05, 0.2), (0.62, -0.25), (0.75, -0.75), (0.2, -0.9), (0.05, -1.5), (-0.4, -1.1), (-1.0, -0.4)]
    f1 = len(m.f)
    m.loft([[c + R @ V((x * k, y, z * k)) for x, z in out] for y, k in ((0.1, 1.0), (-0.1, 1.0), (-0.22, 0.72))], "verdi", "Hand_L")
    m.loft([[c + R @ V((x * 0.42, y, 0.35 + z * 0.42)) for x, z in hexagon(0, 0, 1.0)] for y in (-0.18, -0.36)], "dark", "Hand_L")
    # hook spear
    x, y = SPEAR
    m.limb([(x, y, 0.9), (x + 0.04, y, 4.2), (x - 0.03, y, 8.4)], [(0.17, 0.17), (0.15, 0.15), (0.17, 0.17)], "wood", "Hand_R", up=(0, -1, 0), n=6)
    m.loft([[(x - a, y, z), (x, y - 0.13 * k, z), (x + a, y, z), (x, y + 0.13 * k, z)] for a, z, k in ((0.16, 8.2, 1), (0.34, 8.7, 1), (0.02, 9.9, 0.1))], "verdi", "Hand_R")
    m.limb([(x - 0.05, y, 8.45), (x - 0.75, y, 8.7), (x - 0.95, y, 8.2), (x - 0.75, y, 7.75)], [(0.16, 0.16), (0.16, 0.16), (0.12, 0.12), (0, 0)], "verdi", "Hand_R", up=(0, -1, 0), n=5)
    for k in range(3):
        m.lock((x, y - 0.1, 7.6 + 0.2 * k), (x + 0.25 * (k - 1), y - 0.3, 6.9), (x + 0.2 * (k - 1), y - 0.2, 6.2 - 0.3 * k), 0.14, 0.07, "weed", "Hand_R", out=(0, -1, 0))
    return finish_build(m, g)
