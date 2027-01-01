"""W3E1 Fare Collector, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3E1_FareCollector.png.
10 units tall with the warning lamps, front -Y, feet at Z 0 (26.6 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "FareCollector"
PAL = {
    "teal": "215055", "teal2": "193F45", "teal3": "112B30", "dark": "17131F", "grey": "A9A0B2", "grey2": "857C90", "grey3": "5B5566", "grey4": "3F3B49",
    "red": "C8304A", "red2": "9C2239", "red3": "741A2C", "white": "F0E6EC", "white2": "CDBFCB", "yellow": "FFC22E", "amber": "F7941D", "black": "2A2730", "core": "FFD9FF", "lens": "4A2458", "glow": "FF3BE8",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.2, 2.9), (0, 0.2, 3.7)),
    "Chest": ("Hips", (0, 0.2, 3.7), (0, 0.2, 7.0)),
    "Head": ("Chest", (0, 0.2, 7.0), (0, 0.2, 9.0)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (3.1 * _s, 0.5, 6.75), (3.55 * _s, 0.25, 5.4)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (3.55 * _s, 0.25, 5.4), (4.05 * _s, -0.95, 3.5)),
        f"Hand_{_n}": (f"Forearm_{_n}", (4.05 * _s, -0.95, 3.5), (4.3 * _s, -1.5, 2.4)),
        f"Thigh_{_n}": ("Hips", (1.5 * _s, 0.2, 2.95), (1.6 * _s, -0.02, 2.05)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.6 * _s, -0.02, 2.05), (1.65 * _s, 0.15, 1.2)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.65 * _s, 0.15, 1.2), (1.9 * _s, -1.4, 0.4)),
    })


def box(z, hx, yf, yb, c):
    """Chamfered rectangle; side 0 = front, 2 = left, 4 = back, 6 = right."""
    return [(-hx + c, yf, z), (hx - c, yf, z), (hx, yf + c, z), (hx, yb - c, z), (hx - c, yb, z), (-hx + c, yb, z), (-hx, yb - c, z), (-hx, yf + c, z)]


def hull(m, g):
    C, H = "Chest", "Head"
    col = lambda i, k: "teal" if k in (0, 4) else "teal2" if k in (1, 3, 5, 7) else "teal"
    f0 = len(m.f)
    m.loft([box(3.05, 2.05, -1.95, 2.35, 0.35), box(3.55, 2.55, -2.4, 2.75, 0.4), box(5.35, 2.5, -2.4, 2.3, 0.4)], "teal3", C, colors=lambda i, k: "teal2" if i == 0 else col(i, k))
    m.loft([box(5.28, 2.47, -1.5, 2.29, 0.4), box(7.92, 2.33, -1.5, 1.62, 0.4)], "teal3", C, colors=lambda i, k: "dark" if k in (0, 1, 7) else col(i, k))
    for s in (1, -1):  # cheeks beside the face
        q = lambda z, x0, x1, y: [mx(p, s) for p in ((x0, y, z), (x1, y, z), (x1 + 0.38, y + 0.4, z), (x1 + 0.38, -1.0, z), (x0, -1.0, z))]
        m.loft([q(5.3, 1.58, 2.1, -2.38), q(7.95, 1.62, 1.95, -2.34)], "teal2", C, colors=lambda i, k: "teal" if k == 0 else "teal2")
    m.loft([box(7.85, 2.34, -2.62, 1.64, 0.4), box(8.42, 2.22, -2.22, 1.48, 0.4), box(9.08, 1.7, -1.2, 1.0, 0.3)], "teal3", H, colors=lambda i, k: "teal2" if i == 0 and k == 0 else "teal")
    skin = m.surface(f0)
    # hazard strip on the slope between the lamps
    slope = dict(view=(0, -0.66, 1.02), at=(0, -1.7, 8.76), up=(0, 1.02, 0.66))
    m.decal(skin, [(-1.35, -0.56), (1.35, -0.56), (1.2, 0.56), (-1.2, 0.56)], 0.07, "black", H, **slope)
    for x in (-1.02, -0.28, 0.46):
        m.decal(skin, [(x - 0.2, -0.56), (x + 0.2, -0.56), (x + 0.62, 0.56), (x + 0.22, 0.56)], 0.12, "yellow", H, sink=0.0, **slope)
    # front panel and markings
    m.decal(skin, [(-0.56, 3.12), (0.56, 3.12), (0.56, 5.28), (-0.56, 5.28)], 0.03, "teal3", C)
    m.decal(skin, [(-0.48, 3.12), (0.48, 3.12), (0.48, 5.28), (-0.48, 5.28)], 0.09, "teal", C, sink=0.02)
    for s in (1, -1):
        for d in (-0.22, 0.2):  # both arrows point the same way
            m.decal(skin, band([(1.33 * s + d - 0.17, 4.78), (1.33 * s + d + 0.17, 4.42), (1.33 * s + d - 0.17, 4.06)], 0.085), 0.07, "yellow", C)
        side = (lambda q: q) if s > 0 else flip
        for view, dx in (((0, -1, 0), 0.0), ((0, 1, 0), 0.0)):
            m.decal(skin, side([(1.86, 4.72), (2.3, 4.86), (2.2, 6.6), (1.78, 6.42)]), 0.05, "teal3", C, view=view)
            m.decal(skin, side([(1.95, 4.86), (2.21, 4.95), (2.12, 6.46), (1.87, 6.32)]), 0.11, "yellow", C, view=view, sink=0.02)
    # the spiral badge on the back
    n = V((0, 1, 0.26)).normalized()
    v, u = V((0, -n.z, n.y)), V((-1, 0, 0))
    o = V((0, 1.83, 7.15))
    def plate(r0, r1, turn=0.0):
        loops = []
        for r, h in ((r1, -0.12), (r1, 0.12), (r0, 0.12), (r0, -0.12)):
            loops.append(g.verts([o + n * h + u * (r * math.cos(math.tau * (k + 0.5) / 8 + turn)) + v * (r * math.sin(math.tau * (k + 0.5) / 8 + turn)) for k in range(8)], C))
        for i in range(4):
            a, b = loops[i], loops[(i + 1) % 4]
            for k in range(8):
                j = (k + 1) % 8
                g.face((a[k], a[j], b[j], b[k]), "glow")
    plate(0.62, 0.86)
    plate(0.17, 0.37, 0.3)


def prism(m, poly, yf, yb, color, side, bone, s):
    """A plate cut out in the front view; yf / yb give the depth of its two faces at a height."""
    m.loft([[mx((x, yf(z), z), s) for x, z in poly], [mx((x, yb(z), z), s) for x, z in poly]], color, bone, colors=lambda i, k: side)


def trim(m, g):
    C, H = "Chest", "Head"
    top_f = lambda z: -2.78 + max(0, z - 7.95) * 1.22
    top_b = lambda z: 1.86 - max(0, z - 7.95) * 0.52
    for s in (1, -1):
        cap = [(1.42, 9.22), (1.95, 9.22), (2.62, 8.5), (2.66, 7.62), (2.02, 7.5), (1.98, 8.2)]
        prism(m, cap, top_f, lambda z: top_f(z) + 1.3, "grey", "grey2", H, s)
        prism(m, cap, top_b, lambda z: top_b(z) - 1.3, "grey", "grey2", H, s)
        foot = [(1.5, 2.96), (2.25, 2.96), (2.74, 3.5), (2.72, 4.55), (2.36, 4.62), (2.26, 3.85), (1.62, 3.62)]
        prism(m, foot, lambda z: -2.56 + max(0, 3.5 - z) * 0.7, lambda z: -1.2, "grey", "grey2", C, s)
        prism(m, foot, lambda z: 2.92 - max(0, 3.5 - z) * 0.7 - max(0, z - 3.5) * 0.24, lambda z: 1.4, "grey", "grey2", C, s)
        # warning lamp
        r8 = lambda r, z: [(1.52 * s + r * math.cos(math.tau * (k + 0.5) / 8), -0.55 + r * math.sin(math.tau * (k + 0.5) / 8), z) for k in range(8)]
        m.loft([r8(0.62, 8.95), r8(0.58, 9.32), r8(0.46, 9.36)], "black", H)
        m.loft([r8(0.44, 9.3), r8(0.36, 9.9), r8(0.24, 10.0)], "amber", H, colors=lambda i, k: "yellow" if i == 0 and k in (4, 5, 6, 0, 2) else "amber")
    # eye
    disc = lambda x, r, y, z=7.22: [(x + r * math.cos(math.tau * k / 10), y, z + r * math.sin(math.tau * k / 10)) for k in range(10)]
    m.loft([disc(0, 0.86, -1.4), disc(0, 0.82, -1.62)], "lens", C)
    g.loft([disc(0, 0.56, -1.55), disc(0, 0.52, -1.82)], "glow", C)
    m.loft([disc(0, 0.27, -1.75), disc(0, 0.24, -1.9)], "core", C)
    # mouth: a grey shutter frame with teeth
    bar = lambda x0, x1, z0, z1, y0=-2.24: m.loft([[(x0, y0, z0), (x1, y0, z0), (x1, -1.4, z0), (x0, -1.4, z0)], [(x0, y0, z1), (x1, y0, z1), (x1, -1.4, z1), (x0, -1.4, z1)]], "grey2", C, colors=lambda i, k: "grey" if k == 0 else "grey2")
    bar(-1.62, 1.62, 6.42, 6.66)
    bar(-1.62, 1.62, 5.3, 5.54)
    bar(-1.64, -1.42, 5.5, 6.46, -2.2)
    bar(1.42, 1.64, 5.5, 6.46, -2.2)
    for z, h, xs in ((6.44, -0.5, (-1.1, -0.55, 0, 0.55, 1.1)), (5.52, 0.46, (-1.15, -0.4, 0.4, 1.15))):
        for x in xs:
            m.loft([[(x - 0.25, -2.12, z), (x + 0.25, -2.12, z), (x + 0.25, -1.75, z), (x - 0.25, -1.75, z)], [(x, -1.98, z + h)]], "grey", C, colors=lambda i, k: "grey" if k == 0 else "grey2")


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        joint = lambda x0, x1, r, col, w, y=0.5, z=6.78, r1=None: m.limb(P((x0, y, z), (x1, y, z)), [(r, r), (r1 or r, r1 or r)], col, w, up=(0, 0, 1), n=8, rot=math.pi / 8)
        joint(2.3, 2.78, 0.98, "grey2", "Chest", r1=0.9)
        joint(2.7, 3.0, 0.72, "grey4", "Chest")
        m.limb(P((3.0, 0.5, 7.0), (3.05, 0.5, 6.95), (3.62, 0.5, 6.62), (3.72, 0.5, 6.55)), [(0.62, 0.62), (0.86, 0.84), (0.82, 0.8), (0.6, 0.58)], "grey2", UA, up=(0, -1, 0), n=6, colors=lambda i, k: "grey2" if i == 1 else "grey3")
        m.limb(P((3.5, 0.5, 6.72), (3.86, 0.5, 6.5)), [(0.3, 0.3), (0.26, 0.26)], "grey", UA, up=(0, -1, 0), n=8)
        m.limb(P((3.22, 0.5, 6.5), (3.4, 0.4, 5.9), (3.55, 0.25, 5.35), (3.62, 0.08, 5.1)), [(0.6, 0.62), (0.56, 0.6), (0.52, 0.55), (0.5, 0.52)], "grey4", [UA, UA, {UA: 0.5, FA: 0.5}, FA], up=(0, -1, 0), n=6, colors=lambda i, k: "grey3" if k in (0, 1, 2) else "grey4")
        # barrier-pole forearm: the stripes meet in chevrons on the corners
        a, b = V((3.5, 0.32, 5.62)), V((4.12, -1.12, 3.3))
        d = (b - a).normalized()
        f = (V((0, -1, 0)) - d * V((0, -1, 0)).dot(d)).normalized()
        o = d.cross(f)
        L = (b - a).length
        def sq(t, half, skew):
            t = t * L
            return P(*[a + d * (t + skew * e) + o * (half * x) + f * (half * 1.05 * y) for x, y, e in ((-1, 1, 0), (1, 1, 1), (1, -1, 0), (-1, -1, -1))])
        rings = [sq(-0.02, 0.5, 0), sq(0.0, 0.6, 0)]
        rings += [sq(0.2 + 0.15 * i, 0.62 + 0.045 * i, 0.5) for i in range(5)] + [sq(1.0, 0.86, 0)]
        m.loft(rings, "red2", FA, colors=lambda i, k: ("red3" if i == 0 else ("white" if k in (0, 1) else "white2") if i % 2 == 0 else ("red" if k in (0, 1) else "red2")))
        # fist: a wide block, a finger block in front and a grey knuckle plate
        q = lambda c, hx, hy, hz, w0=1.0: [P(*[c + o * (hx * x * w) + f * (hy * y * w) + d * z for x, y in ((-1, 1), (1, 1), (1, -1), (-1, -1))]) for z, w in ((-hz, 0.9), (-hz + 0.14, 1.0), (hz - 0.2, w0), (hz, 0.82 * w0))]
        c = b + d * 0.62
        face = lambda i, k: "red" if k in (0, 1) and i < 2 else "red2" if i < 2 else "red3"
        m.loft(q(c - f * 0.32, 0.92, 0.62, 0.72, 0.96), "red2", HA, colors=face)
        m.loft(q(c + f * 0.46 + d * 0.02, 0.88, 0.42, 0.62, 0.9), "red2", HA, colors=face)
        m.loft(q(c + f * 0.52 - o * 0.55 - d * 0.02, 0.42, 0.46, 0.5, 0.95), "grey2", HA, colors=lambda i, k: "grey" if k in (0, 3) else "grey2")
        # legs: hip block, chrome piston with a lit band, boot
        hip = lambda z, hx, y0, y1: P((1.52 - hx, y0, z), (1.52 + hx, y0, z), (1.52 + hx, y1, z), (1.52 - hx, y1, z))
        m.loft([hip(2.4, 0.6, -0.5, 0.85), hip(2.62, 0.78, -0.75, 1.05), hip(3.15, 0.8, -0.85, 1.1)], "grey4", {"Hips": 0.4, TH: 0.6}, colors=lambda i, k: "grey3" if k == 0 else "grey4")
        tube = lambda z, r, y=0.15: P(*[(1.6 + r * math.cos(math.tau * (k + 0.5) / 10), y + r * math.sin(math.tau * (k + 0.5) / 10), z) for k in range(10)])
        m.loft([tube(2.75, 0.5), tube(2.05, 0.5), tube(1.25, 0.5)], "grey2", [TH, {TH: 0.5, SH: 0.5}, SH], colors=lambda i, k: ("grey", "grey2", "grey3")[k % 3] if k > 4 else "grey3")
        m.loft([tube(1.82, 0.48), tube(1.82, 0.57), tube(2.02, 0.57), tube(2.02, 0.48)], "yellow", {TH: 0.4, SH: 0.6})
        slab = lambda z, x0, x1, y0, y1: P((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))
        m.loft([slab(0.5, 0.78, 2.78, -1.3, 1.25), slab(0.95, 0.86, 2.64, -1.02, 1.18), slab(1.5, 1.0, 2.35, -0.6, 0.95)], "teal3", FO, colors=lambda i, k: "teal2" if k == 0 else "teal3")
        m.loft([slab(0.0, 0.66, 3.0, -1.72, 1.36), slab(0.42, 0.72, 2.92, -1.6, 1.32), slab(0.62, 0.9, 2.74, -1.36, 1.24)], "grey2", FO, colors=lambda i, k: "grey" if k == 0 or i == 1 else "grey2")
    m.loft([box(2.6, 1.6, -0.6, 0.95, 0.2), box(3.2, 1.95, -1.3, 1.7, 0.25)], "grey4", "Hips")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    hull(m, g)
    trim(m, g)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
