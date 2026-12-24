"""W3N3 Brass Brawler, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3N3_BrassBrawler.png.
10 units tall with the antennae, front -Y, feet at Z 0 (35.6 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "BrassBrawler"
PAL = {
    "gold": "E3A626", "gold2": "C4841C", "gold3": "945F16", "brown": "A0682A", "brown2": "7D4C1B", "brown3": "5B3512", "black": "3A3840", "black2": "2A2930", "black3": "1D1C22",
    "red": "DE3F35", "red2": "BC2F2A", "red3": "8E2121", "white": "F4F0EA", "white2": "CFC8C4", "visor": "FF8A1F", "visor2": "D9620F", "teal": "1FB5AC", "glow": "27E6D6",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.15, 3.5), (0, 0.15, 4.2)),
    "Chest": ("Hips", (0, 0.15, 4.2), (0, 0.2, 6.3)),
    "Head": ("Chest", (0, -0.2, 6.5), (0, -0.2, 7.8)),
    "Hat": ("Head", (0, -0.15, 7.8), (0, -0.05, 8.9)),
    "Ant_L": ("Hat", (0.7, 0.1, 8.75), (0.74, 0.1, 9.75)),
    "Ant_R": ("Hat", (-1.2, 0.1, 8.4), (-1.36, 0.1, 9.35)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (1.85 * _s, 0.25, 6.15), (2.75 * _s, 0.42, 5.2)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (2.75 * _s, 0.42, 5.2), (2.62 * _s, -0.42, 4.5)),
        f"Hand_{_n}": (f"Forearm_{_n}", (2.62 * _s, -0.42, 4.5), (2.5 * _s, -1.25, 3.8)),
        f"Thigh_{_n}": ("Hips", (0.75 * _s, 0.15, 3.45), (1.5 * _s, -0.2, 2.1)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.5 * _s, -0.2, 2.1), (1.75 * _s, 0.2, 0.85)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.75 * _s, 0.2, 0.85), (2.05 * _s, -1.2, 0.3)),
    })


def head(m, g):
    f0 = len(m.f)
    rows = [(6.32, 0.8, 1.0, 0.6), (6.62, 1.2, 1.5, 0.95), (7.12, 1.34, 1.55, 1.05), (7.9, 1.3, 1.35, 1.05)]
    m.loft([ring(z, rx, f, b, 8, 0.6, 0, -0.2) for z, rx, f, b in rows], "gold", "Head", colors=lambda i, k: "gold" if k in (0, 7) and i else "gold2" if i else "gold3")
    face = m.surface(f0)
    m.decal(face, [(-1.12, 7.14), (0, 6.98), (1.12, 7.14), (1.14, 7.72), (-1.14, 7.72)], 0.06, "visor2", "Head")
    m.decal(face, [(-1.0, 7.23), (0, 7.09), (1.0, 7.23), (1.02, 7.72), (-1.02, 7.72)], 0.1, "visor", "Head", sink=0.02)
    m.decal(face, [(-0.92, 6.98), (-0.74, 6.6), (0.74, 6.6), (0.92, 6.98), (0.5, 6.88), (-0.5, 6.88)], 0.05, "black3", "Head")
    for i in range(6):  # a clenched grin in two rows
        x = (i - 2.5) * 0.25
        for z0, z1 in ((6.75, 6.87), (6.64, 6.73)):
            up = 0.05 * max(0, abs(x) - 0.4)
            m.decal(face, [(x - 0.11, z0 + up), (x + 0.11, z0 + up), (x + 0.11, z1 + up), (x - 0.11, z1 + up)], 0.11, "white", "Head", sink=0.0)
    # the hat: a shallow ten-sided saucer that dips to the front and to his right
    tilt = Matrix.Rotation(math.radians(13), 3, "X") @ Matrix.Rotation(math.radians(-5), 3, "Y")
    o = V((0, -0.1, 8.28))
    T = lambda x, y, z: o + tilt @ V((x, y, z))
    lp = lambda r, z, k=0.8: [T(r * math.cos(math.tau * (i + 0.5) / 10), r * k * math.sin(math.tau * (i + 0.5) / 10), z) for i in range(10)]
    m.loft([lp(1.25, -0.52), lp(2.5, -0.38), lp(3.06, 0.06), lp(2.34, 0.5), lp(1.2, 0.68)], "brown", "Hat", colors=lambda i, k: "brown3" if i == 0 else "brown2" if i == 1 else "brown")
    fl = lambda r, z: lp(r, z)
    ids = [m.verts(fl(r, z), "Hat") for r, z in ((2.0, 0.53), (1.96, 0.62), (1.86, 0.63), (1.84, 0.53))]
    for i in range(4):
        for k in range(10):
            j = (k + 1) % 10
            a = ids[(i + 1) % 4]
            m.face((ids[i][k], ids[i][j], a[j], a[k]), "gold2" if i == 1 else "brown2")
    for centre in (-0.3, math.pi - 0.35):  # three lit windows on either side of the slope
        for d in (-0.17, 0.0, 0.17):
            t = centre + d
            q = []
            for r in (2.52, 2.9):
                for e in (-0.055, 0.055):
                    a = t + e
                    side = (a / (math.tau / 10) - 0.5) % 1.0  # place on the flat between two corners
                    flat = math.cos(math.pi / 10) / math.cos((side - 0.5) * math.tau / 10)
                    z = lerp(0.5, 0.06, (r - 2.34) / (3.06 - 2.34))
                    q.append((r * flat * math.cos(a), r * flat * 0.8 * math.sin(a), z))
            quad = [q[0], q[1], q[3], q[2]]
            g.loft([[T(x, y, z - 0.03) for x, y, z in quad], [T(x * 1.004, y * 1.004, z + 0.05) for x, y, z in quad]], "glow", "Hat")
    for bone, x, y, h in (("Ant_L", 0.72, 0.15, 1.0), ("Ant_R", -1.2, 0.1, 0.95)):
        hx = lambda r, z, dx=0.0: [T(x + dx + r * math.cos(math.tau * k / 6), y + r * math.sin(math.tau * k / 6), z) for k in range(6)]
        lean = -0.16 if x < 0 else 0.0
        m.loft([hx(0.44, 0.55), hx(0.42, 0.78), hx(0.24, 0.86)], "gold", "Hat", colors=lambda i, k: "gold" if i else "gold2")
        m.loft([hx(0.15, 0.8), hx(0.09, 0.8 + h * 0.7, lean)], "gold", bone, colors=lambda i, k: "gold" if k > 2 else "gold2")
        c = T(x + lean * 1.3, y, 0.8 + h * 0.9)
        r6 = lambda r, z: [c + V((r * math.cos(math.tau * k / 6), r * math.sin(math.tau * k / 6), z)) for k in range(6)]
        m.loft([[c + V((0, 0, -0.27))], r6(0.22, -0.14), r6(0.25, 0.06), r6(0.14, 0.22), [c + V((0, 0, 0.27))]], "teal", bone)


def trunk(m, g):
    C, H = "Chest", "Hips"
    f0 = len(m.f)
    rows = [(6.6, 0.9, 0.7, 0.9, C), (6.35, 1.7, 1.05, 1.35, C), (5.75, 1.78, 1.42, 1.55, C), (5.22, 1.45, 1.36, 1.3, C), (5.0, 1.08, 1.02, 1.05, C), (4.55, 1.04, 0.96, 0.95, {C: 0.6, H: 0.4}), (4.0, 0.95, 0.9, 0.9, H)]
    m.loft([ring(z, rx, f, b, 12, 0.82, 0, 0.15) for z, rx, f, b, _ in rows], "gold", [r[4] for r in rows], colors=lambda i, k: ("gold" if k in (0, 11, 1, 10) else "gold2") if i != 3 else "gold3")
    skin = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        for z0, z1 in ((4.62, 4.98), (4.22, 4.55)):  # stomach plates
            m.decal(skin, side([(0.24, z0), (0.74, z0 + 0.03), (0.74, z1), (0.24, z1)]), 0.09, "gold", C if z0 > 4.5 else H)
        m.decal(skin, side(band([(0.0, 5.2), (0.7, 5.45), (1.2, 5.35)], 0.07)), 0.04, "black2", C, view=(0, 1, 0))
    m.decal(skin, [(-0.12, 4.12), (0.12, 4.12), (0.16, 6.25), (0.3, 6.5), (-0.3, 6.5), (-0.16, 6.25)], 0.12, "black", C)
    # briefs with the lit buckle
    f1 = len(m.f)
    m.loft([ring(z, rx, f, b, 12, 0.85, 0, 0.15) for z, rx, f, b in ((4.32, 0.9, 0.85, 0.85), (4.3, 1.16, 1.08, 1.05), (3.85, 1.2, 1.1, 1.1), (3.25, 0.8, 0.86, 0.9), (2.78, 0.34, 0.55, 0.6))], "black", H, colors=lambda i, k: "black" if k in (0, 11, 1, 10) else "black2")
    low = m.surface(f1)
    m.decal(low, [(-0.52, 3.98), (-0.44, 4.12), (0.44, 4.12), (0.52, 3.98), (0.22, 3.36), (-0.22, 3.36)], 0.05, "black3", H)
    ring2 = [(-0.4, 3.94), (-0.34, 4.03), (0.34, 4.03), (0.4, 3.94), (0.16, 3.46), (-0.16, 3.46)]
    for i in range(6):
        g.decal(low, band([ring2[i], ring2[(i + 1) % 6]], 0.045), 0.09, "glow", H, sink=0.0)


def limbs(m, g):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        lit = lambda i, k: "gold" if k in (0, 1, 2) else "gold2"
        # shoulder guard: a gold dome with a black rim on its far side
        w = {"Chest": 0.35, UA: 0.65}
        m.limb(P((1.3, 0.2, 6.25), (1.62, 0.2, 6.35), (2.3, 0.2, 6.28), (2.78, 0.2, 5.98)), [(0.6, 0.72), (0.86, 1.02), (0.98, 1.08), (0.92, 0.98)], "gold", [{"Chest": 0.7, UA: 0.3}, w, w, w], up=(0, -1, 0), n=8, rot=math.pi / 8, colors=lambda i, k: "gold" if k in (0, 1, 2, 3) else "gold2")
        m.limb(P((2.66, 0.2, 6.08), (2.76, 0.2, 6.0), (2.98, 0.2, 5.82), (3.05, 0.2, 5.76)), [(0.8, 0.86), (1.06, 1.14), (0.96, 1.02), (0.6, 0.66)], "black", w, up=(0, -1, 0), n=8, rot=math.pi / 8, colors=lambda i, k: "black" if i == 1 and k in (0, 1, 2, 3) else "black2")
        # arm and glove
        m.limb(P((2.2, 0.25, 5.95), (2.6, 0.36, 5.45), (2.76, 0.32, 5.05), (2.7, -0.05, 4.78), (2.64, -0.36, 4.54)), [(0.5, 0.55), (0.56, 0.62), (0.56, 0.6), (0.54, 0.58), (0.44, 0.5)], "gold", [UA, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=(0, -1, 0.4), n=6, colors=lit)
        a, b = V((2.72, 0.02, 4.84)), V((2.6, -0.58, 4.35))
        m.limb(P(a + (a - b) * 0.05, a, b, b + (b - a) * 0.05), [(0.5, 0.54), (0.7, 0.74), (0.66, 0.7), (0.45, 0.5)], "black", {FA: 0.6, HA: 0.4}, up=(0, -0.6, 0.8), n=8, colors=lambda i, k: "black" if i == 1 and k < 4 else "black2")
        d = (b - a).normalized()
        out = (V((1, -0.1, 0.25)) - d * V((1, -0.1, 0.25)).dot(d)).normalized()
        t = d.cross(out)
        for q in (-0.12, 0.12):
            c = a.lerp(b, 0.5) + out * 0.7 + d * q
            box = lambda h: [c + out * h + t * x + d * y for x, y in ((-0.24, -0.05), (0.24, -0.05), (0.24, 0.05), (-0.24, 0.05))]
            g.loft([P(*box(-0.06)), P(*box(0.03))], "glow", {FA: 0.6, HA: 0.4})
        m.limb(P((2.62, -0.45, 4.48), (2.58, -0.72, 4.28), (2.5, -1.18, 3.95), (2.42, -1.62, 3.62), (2.38, -1.85, 3.44)), [(0.5, 0.55), (0.86, 0.9), (1.02, 1.06), (0.86, 0.88), (0.45, 0.48)], "red", HA, up=(0, -0.6, 0.8), n=8, rot=math.pi / 8,
               colors=lambda i, k: "red" if k in (0, 1, 2, 3) else "red2" if k in (4, 7) else "red3")
        m.limb(P((2.1, -0.75, 4.55), (1.62, -1.2, 4.32), (1.62, -1.62, 3.98)), [(0.3, 0.34), (0.36, 0.38), (0.24, 0.26)], "red", HA, up=(0, -0.6, 0.8), n=6, colors=lambda i, k: "red" if k in (0, 1, 2) else "red2")
        # thigh, knee, calf, boot
        m.limb(P((0.5, 0.15, 3.65), (0.88, 0.1, 3.25), (1.28, -0.08, 2.62), (1.5, -0.18, 2.1), (1.6, 0.0, 1.62), (1.74, 0.18, 1.05)), [(0.5, 0.66), (0.74, 0.84), (0.72, 0.78), (0.52, 0.56), (0.62, 0.66), (0.58, 0.62)], "gold",
               [{"Hips": 0.6, TH: 0.4}, TH, TH, {TH: 0.5, SH: 0.5}, SH, {SH: 0.7, FO: 0.3}], up=(0, -1, 0), n=8, rot=math.pi / 8, colors=lambda i, k: ("black2" if k == 7 and i in (1, 2) else "gold" if k in (0, 1, 2, 3) else "gold2") if i != 0 else "gold2")
        m.limb(P((1.36, -0.12, 2.42), (1.46, -0.26, 2.32), (1.56, -0.26, 1.96), (1.58, -0.12, 1.84)), [(0.4, 0.4), (0.62, 0.6), (0.6, 0.58), (0.4, 0.4)], "gold", {TH: 0.5, SH: 0.5}, up=(0, -1, 0.2), n=6, colors=lit)
        rg = lambda z, r, c=1.74, y=0.18: P(*ring(z, r, r, r, 8, 0.85, c, y))
        m.loft([rg(1.34, 0.5), rg(1.3, 0.78), rg(0.96, 0.82), rg(0.92, 0.5)], "gold", FO, colors=lambda i, k: "gold" if i == 1 and k in (0, 7, 1) else "gold2" if i < 2 else "gold3")
        cx = lambda y: 1.85 - 0.16 * (y - 0.1)
        sec = lambda y, wd, z1, k=0.8: P((cx(y) - wd, y, 0), (cx(y) + wd, y, 0), (cx(y) + wd * k, y, z1), (cx(y) - wd * k, y, z1))
        m.loft([sec(1.1, 0.78, 0.8), sec(0.4, 0.94, 1.0), sec(-0.45, 1.0, 0.92), sec(-1.1, 1.0, 0.56), sec(-1.42, 0.84, 0.4)], "gold", FO, colors=lambda i, k: "gold" if k == 2 else "gold2")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m, g)
    limbs(m, g)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
