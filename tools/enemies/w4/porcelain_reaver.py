"""W4E3 Porcelain Reaver, built from Assets/Models/Enemies/_v2/References/W4_CursedSchool/W4E3_PorcelainReaver.png (10 units tall, front -Y)."""

NAME, ID = "PorcelainReaver", "W4E3"
PORTRAIT = ((3.0, -11.5, 9.4), (0.0, -0.3, 8.6), 90)
HERO = ((10, -19, 7.6), (0, 0, 4.9), 62)
PAL = {
    "white": ("E9DCE4", "CFC0CA", "A392A0", "776877"), "dark": ("4E4152", "3D3142", "2C2331", "1D1621"), "cloth": ("6A4270", "523357", "3A243F", "261729"), "gold": ("C48F5A", "A87545", "7D5532", "553923"),
    "claw": ("A23A3E", "85292F", "5E1D22", "3E1217"), "gem": ("8A3F86", "6A2C68", "4C1E4B", "331333"), "tooth": "F4E9D8", "ink": "2A1F2B", "glow": "FF2A1E",
}
BONES = human((0, 0.1, 4.8), (0, 0.05, 6.6), (0, 0.0, 8.1), (0, -0.15, 9.9), (1.65, 0.1, 7.5), (2.2, 0.3, 6.3), (2.6, -0.05, 4.6), (2.65, -0.12, 3.75), (2.55, -0.12, 2.8),
              (0.6, 0.1, 4.7), (1.05, 0.0, 2.5), (1.2, 0.2, 0.85), (1.45, -1.1, 0.3), spine=(0, 0.05, 5.5), extra={"Plate": ("Hips", (1.0, -0.9, 4.9), (1.5, -1.0, 2.6))})


def head(m, g):
    H = "Head"
    m.limb([(0, 0.15, 7.7), (0, 0.02, 8.7)], [(0.6, 0.55), (0.42, 0.44)], "white", ["Chest", H], up=(0, 1, 0), n=8, rot=math.pi / 8)
    f0 = len(m.f)
    hull(m, [(8.38, [(0, -0.86), (0.3, -0.72), (0.4, -0.35), (0.28, 0.1), (0, 0.2)]), (8.86, [(0, -1.0), (0.42, -0.82), (0.64, -0.2), (0.5, 0.4), (0, 0.5)]), (9.32, [(0, -0.98), (0.47, -0.8), (0.74, -0.1), (0.56, 0.5), (0, 0.62)]),
             (9.72, [(0, -0.72), (0.37, -0.58), (0.57, 0), (0.42, 0.42), (0, 0.5)]), (9.98, [(0, -0.2), (0.16, -0.18), (0.24, 0), (0.16, 0.16), (0, 0.2)])], "white", H)
    skin = m.surface(f0)
    m.decal(skin, [(-0.42, 8.85), (-0.1, 9.32), (0.27, 9.62), (0.26, 9.84), (0.04, 9.86), (-0.32, 9.52), (-0.62, 9.38), (-0.6, 9.2)], 0.04, "dark", H)
    m.decal(skin, [(-0.18, 8.86), (0.32, 8.88), (0.63, 9.14), (0.64, 9.46), (0.42, 9.42), (0.12, 9.18)], 0.04, "dark", H)
    for x, z in ((-0.3, 9.16), (0.36, 9.07)):
        k = 1 if x > 0 else -1
        g.decal(skin, [(x - 0.075, z - 0.02 * k), (x, z - 0.055), (x + 0.075, z + 0.02 * k), (x, z + 0.05)], 0.075, "glow", H)
    grin(m, skin, lambda x: 8.72 + 0.35 * (x - 0.03) ** 2, lambda x: 8.47 + 0.75 * (x - 0.03) ** 2, 7, H, x0=-0.36, x1=0.42, rows=2, inset=0.022, h=0.04)


def trunk(m, g):
    C, S, H = "Chest", "Spine", "Hips"
    skin = torso(m, "white", 1.54, 8.34, 7.35, 6.98, 5.75, 0.95, 5.1, depth=0.98, trap=0.48)
    m.decal(skin, [(-1.35, 7.95), (-0.95, 8.12), (-0.62, 8.0), (-0.42, 7.78), (-1.3, 7.82)], 0.05, "dark", C)
    m.decal(skin, [(-1.42, 7.18), (-1.05, 7.36), (-1.02, 7.52), (-1.42, 7.45)], 0.05, "dark", C)
    m.decal(skin, [(0.55, 7.02), (1.3, 7.55), (1.05, 8.02), (0.72, 7.6)], 0.05, "dark", C, view=(0, 1, 0))  # his right, seen from behind
    c = V((0.7, -1.05, 7.3))  # the set stone on his left breast
    d = V((0.1, -1, 0.05)).normalized()
    u = d.cross(V((0, 0, 1))).normalized()
    v = u.cross(d)
    r = lambda a, h, n=8: [c + d * h + u * (a * math.cos(math.tau * k / n)) + v * (a * math.sin(math.tau * k / n)) for k in range(n)]
    m.loft([r(0.34, -0.1), r(0.37, 0.12), r(0.27, 0.2)], "gold", C)
    m.loft([r(0.27, 0.16), r(0.2, 0.32), r(0.08, 0.36)], "gem", C)


def cloth(m):
    H = "Hips"
    b = lambda z, a, d, t: [p + V((0, 0, t * p.x)) for p in ring(z, a, d, d * 0.88, 12, 0.85, 0, 0.0)]
    m.loft([b(5.05, 0.92, 0.82, -0.1), b(5.05, 1.14, 1.04, -0.1), b(5.5, 1.04, 0.95, -0.06), b(5.5, 0.88, 0.8, -0.06)], "cloth", H)
    # gold: a waist piece and three plates that lie round his left leg, front to back
    leg = ((5.6, 0.36, 0.72, 0.95), (5.2, 0.42, 0.72, 0.98), (4.3, 0.72, 0.8, 0.98), (3.0, 1.0, 0.94, 1.06), (1.8, 1.18, 1.05, 1.28))  # height, middle, half width and depth

    def on(a, z, off):
        i = next(i for i in range(len(leg) - 1) if z >= leg[i + 1][0])
        t = (leg[i][0] - z) / (leg[i][0] - leg[i + 1][0])
        c, rx, ry = (lerp(leg[i][k], leg[i + 1][k], t) for k in (1, 2, 3))
        return V((c + (rx + off) * math.sin(a), 0.04 - (ry + off) * math.cos(a), z))
    inward = lambda p: V((0.75 - p.x, -p.y, 0)).normalized() * 0.13
    m.drape([[on(a, z, 0.16) for a, z in ((-0.75, 5.4), (0.0, 5.52), (0.7, 5.54), (1.5, 5.5), (2.3, 5.45))], [on(a, z, 0.24) for a, z in ((-0.4, 5.12), (0.0, 4.95), (0.7, 4.9), (1.5, 4.95), (2.3, 5.0))]], inward, lambda i, k: "gold", "gold", [H, H], closed=False)
    TH = {H: 0.5, "Plate": 0.5}
    for z0, tips, a0, a1, o0, o1 in ((4.95, (4.66, 3.98, 3.78, 3.95, 4.5), -0.75, 3.3, 0.2, 0.52), (4.1, (3.8, 3.12, 2.95, 3.15, 3.7), -0.1, 2.9, 0.16, 0.48), (3.35, (3.1, 2.32, 2.45, 2.6, 3.0), 0.35, 2.4, 0.14, 0.42)):
        A = [lerp(a0, a1, i / 4) for i in range(5)]
        m.drape([[on(a, z0 - 0.06 * i, o0) for i, a in enumerate(A)], [on(a, z, o1) for a, z in zip(A, tips)]], inward, lambda i, k: "gold", "gold", [TH, TH], closed=False)
    c = V((0.92, -1.36, 4.55))
    d = V((0.28, -1, 0.0)).normalized()
    u = d.cross(V((0, 0, 1))).normalized()
    v = u.cross(d)
    rg = lambda a, h, n=10: [c + d * h + u * (a * math.cos(math.tau * k / n)) + v * (a * 1.05 * math.sin(math.tau * k / n)) for k in range(n)]
    ids = [m.verts(x, H) for x in (rg(0.4, -0.06), rg(0.42, 0.1), rg(0.25, 0.1), rg(0.23, -0.06))]
    for i in range(4):
        for k in range(10):
            a = ids[(i + 1) % 4]
            m.face((ids[i][k], ids[i][(k + 1) % 10], a[(k + 1) % 10], a[k]), "gold")
    m.loft([rg(0.25, -0.1), rg(0.25, 0.0)], "cloth", H)
    o = V((1.02, -1.5, 4.12))
    m.limb([o, o + V((0.06, -0.08, -0.55)), o + V((0.08, -0.08, -0.72))], [(0.13, 0.08), (0.15, 0.09), (0.08, 0.06)], "gold", TH, up=(0.4, -1, 0), n=6)


def limbs(m):
    path = [(1.1, 0.1, 7.6), (1.68, 0.1, 7.66), (1.95, 0.15, 7.2), (2.05, 0.22, 6.75), (2.2, 0.28, 6.4), (2.16, 0.3, 6.62), (2.36, 0.3, 6.05), (2.44, 0.18, 5.5), (2.54, 0.02, 5.0), (2.6, -0.05, 4.6)]
    fat = [(0.58, 0.64), (0.74, 0.84), (0.7, 0.8), (0.54, 0.64), (0.46, 0.52), (0.44, 0.52), (0.64, 0.72), (0.62, 0.7), (0.46, 0.54), (0.34, 0.42)]
    for s, nm in ((1, "L"), (-1, "R")):
        TH, SH, FO, H = f"Thigh_{nm}", f"Shin_{nm}", f"Foot_{nm}", "Hips"
        f0 = len(m.f)
        arm(m, s, nm, path, fat, "white")
        if s < 0:
            skin = m.surface(f0)
            U = "UpperArm_R"
            m.decal(skin, [(-2.42, 7.3), (-2.25, 6.72), (-2.05, 7.3), (-1.9, 7.72), (-1.42, 7.9), (-1.45, 8.12), (-1.95, 8.08), (-2.25, 7.8)], 0.05, "dark", U)
            m.decal(skin, [(-2.15, 6.88), (-1.92, 7.24), (-1.5, 7.44), (-1.42, 7.2)], 0.05, "dark", U)
            m.decal(skin, [(1.42, 8.05), (1.42, 7.72), (1.85, 7.5), (2.16, 7.0), (2.32, 7.4), (2.0, 8.0)], 0.05, "dark", U, view=(0, 1, 0))
        hand(m, s, nm, (2.6, -0.1, 4.62), 0.86, "white", claw="claw", fingers=3, spread=0.12)
        trouser(m, s, [(5.2, 0.42, 0.05, 0.6, 0.82, H), (4.3, 0.72, 0.03, 0.8, 0.96, {H: 0.35, TH: 0.65}), (3.0, 1.0, 0.02, 0.94, 1.06, {TH: 0.7, SH: 0.3}), (1.8, 1.18, 0.08, 1.05, 1.28, {SH: 0.9, TH: 0.1}), (0.84, 1.2, 0.15, 0.62, 0.8, SH)], "cloth")
        sec = lambda y, x, a, z, k: [mx(p, s) for p in ((x - a, y, 0), (x + a, y, 0), (x + a * k, y, z), (x - a * k, y, z))]
        m.loft([sec(0.95, 1.2, 0.56, 0.95, 0.85), sec(-0.05, 1.28, 0.68, 0.98, 0.78), sec(-0.8, 1.4, 0.78, 0.55, 0.85), sec(-1.35, 1.48, 0.74, 0.36, 0.92)], "white", FO)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m, g)
    cloth(m)
    limbs(m)
    return finish_build(m, g)
