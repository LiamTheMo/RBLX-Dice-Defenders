"""W3N1 Grinning Clerk, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3N1_GrinningClerk.png.
10 units tall, front -Y, feet at Z 0 (38.1 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "GrinningClerk"
PAL = {
    "skin": "86D3DA", "skin2": "6BBAC4", "skin3": "4F9AA8", "hair": "2A2D44", "hair2": "1F2135", "hair3": "151626", "shirt": "F1ECEE", "shirt2": "DAD3D9", "shirt3": "B9B1BC",
    "tie": "6A2FA0", "tie2": "4B1D78", "pants": "1D5560", "pants2": "164450", "pants3": "0F333E", "shoe": "2A2833", "shoe2": "1B1A23",
    "eye": "2B1B78", "navy": "1C2F8C", "blue": "2458C8", "cyan": "18D3E8", "line": "3F8794", "badge": "6A2FA0", "button": "BDB6C2", "glow": "FF5CE8",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.1, 3.2), (0, 0.1, 4.0)),
    "Chest": ("Hips", (0, 0.1, 4.0), (0, 0.1, 5.9)),
    "Head": ("Chest", (0, 0.1, 6.1), (0, 0.1, 8.6)),
    "Quiff": ("Head", (0.4, -1.0, 9.2), (1.0, 0.4, 10.0)),
    "TieA": ("Chest", (-0.15, -1.4, 5.35), (-0.5, -1.6, 4.0)),
    "TieB": ("TieA", (-0.5, -1.6, 4.0), (-0.9, -1.7, 2.8)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (1.75 * _s, 0.12, 5.6), (2.85 * _s, 0.15, 4.2)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (2.85 * _s, 0.15, 4.2), (3.08 * _s, -0.1, 3.0)),
        f"Hand_{_n}": (f"Forearm_{_n}", (3.08 * _s, -0.1, 3.0), (3.1 * _s, -0.15, 2.2)),
        f"Thigh_{_n}": ("Hips", (1.0 * _s, 0.1, 3.1), (1.18 * _s, -0.06, 2.0)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.18 * _s, -0.06, 2.0), (1.35 * _s, 0.15, 0.8)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.35 * _s, 0.15, 0.8), (1.5 * _s, -1.2, 0.3)),
    })


def head(m, g):
    f0 = len(m.f)
    rows = [(5.75, 0.9, 0.85, 0.8), (6.12, 1.45, 1.42, 1.1), (6.85, 1.84, 1.72, 1.35), (7.7, 1.86, 1.68, 1.5), (8.5, 1.66, 1.38, 1.5), (9.05, 1.05, 0.75, 1.0)]
    m.loft([ring(z, rx, f, b, 12, 0.9) for z, rx, f, b in rows], "skin", "Head", colors=lambda i, k: "skin2" if i == 0 or 2 < k < 9 else "skin")
    face = m.surface(f0)
    for s, z in ((1, 7.98), (-1, 7.88)):
        o = 0.7 * s
        m.decal(face, oval(o, z, 0.56, 0.52, 10), 0.05, "eye", "Head")
        g.decal(face, [(o - 0.36, z - 0.24), (o + 0.36, z - 0.24), (o + 0.3, z + 0.0), (o + 0.12, z + 0.1), (o - 0.12, z + 0.1), (o - 0.3, z + 0.0)], 0.1, "glow", "Head", sink=0.02)
        P = lambda *q: [mx(p, s) for p in q]
        # pointed ear, leaf-shaped, with its hollow
        m.loft([P((1.7, -0.25, 7.95), (1.7, 0.25, 8.0), (1.6, 0.3, 7.1), (1.6, -0.2, 7.05)), P((2.12, -0.2, 8.0), (2.12, 0.3, 8.05), (1.95, 0.25, 7.2), (1.95, -0.12, 7.15)), P((2.38, 0.35, 8.32))], "skin", "Head", colors=lambda i, k: "skin3" if k == 3 and i == 0 else "skin" if k in (0, 3) else "skin2")
    # the grin: a dark outline, cyan teeth, blue below
    m.decal(face, [(-1.56, 7.5), (-1.42, 7.2), (-1.12, 6.72), (-0.6, 6.32), (0, 6.18), (0.6, 6.32), (1.12, 6.72), (1.42, 7.2), (1.56, 7.56), (1.0, 7.16), (0.45, 6.98), (0, 6.94), (-0.45, 6.98), (-1.0, 7.13)], 0.05, "navy", "Head")
    m.decal(face, [(-1.3, 7.2), (-1.0, 6.9), (-0.5, 6.72), (0, 6.67), (0.5, 6.72), (1.0, 6.9), (1.3, 7.2), (0.95, 7.05), (0.45, 6.88), (0, 6.84), (-0.45, 6.88), (-0.95, 7.05)], 0.09, "cyan", "Head", sink=0.02)
    m.decal(face, [(-0.94, 6.76), (-0.52, 6.42), (0, 6.3), (0.52, 6.42), (0.94, 6.76), (0.5, 6.63), (0, 6.58), (-0.5, 6.63)], 0.09, "blue", "Head", sink=0.02)
    # nose with its two wings, wrinkles over it
    m.loft([[(x, y, z) for x, z in ((-w, z0), (w, z0), (w * 0.7, z1), (-w * 0.7, z1))] for y, w, z0, z1 in ((-1.5, 0.3, 7.22, 7.72), (-1.88, 0.22, 7.26, 7.5))], "skin", "Head")
    for s in (1, -1):
        m.octa((0.26 * s, -1.72, 7.32), 0.16, 0.18, 0.12, "skin2", "Head")
        m.decal(face, [(-0.18, 7.92 + 0.09 * s), (0.18, 7.95 + 0.09 * s), (0.18, 8.0 + 0.09 * s), (-0.18, 7.97 + 0.09 * s)], 0.03, "line", "Head")
    # hair: a helmet with a slanted parting, then the quiff
    low = [8.72, 8.9, 8.45, 7.55, 6.95, 6.6, 6.55, 6.6, 6.95, 7.6, 8.05, 8.4]
    r = lambda z, rx, f, b: ring(z, rx, f, b, 12, 0.9)
    hem = [V((p.x, p.y, z)) for p, z in zip(ring(0, 1.92, 1.66, 1.62, 12, 0.9), low)]
    full = [V((p.x, p.y, z)) for p, z in zip(ring(0, 2.0, 1.72, 2.14, 12, 0.9), [9.0, 9.05, 8.75, 8.35, 8.15, 8.05, 8.05, 8.05, 8.15, 8.35, 8.6, 8.8])]
    m.drape([hem, full, r(9.12, 1.5, 1.2, 1.55), r(9.36, 0.7, 0.4, 0.8)], lambda p: (V((0, 0.1, p.z - 0.25)) - p).normalized() * 0.18, lambda i, k: "hair" if k in (0, 1, 10, 11) or i > 0 else "hair2", "hair3", ["Head"] * 4)
    m.loft([r(9.2, 0.8, 0.5, 0.9), r(9.42, 0.5, 0.2, 0.6)], "hair", "Head")
    m.limb([(-1.78, -0.85, 8.1), (-1.3, -1.45, 8.5), (-0.4, -1.55, 9.0), (0.42, -1.1, 9.4), (0.92, -0.35, 9.55), (1.12, 0.3, 10.1)], [(0.18, 0.2), (0.5, 0.34), (0.66, 0.4), (0.66, 0.42), (0.5, 0.36), (0, 0)], "hair",
           ["Head", "Head", "Head", {"Head": 0.5, "Quiff": 0.5}, "Quiff", "Quiff"], up=[(-0.6, -0.7, 0.5), (-0.4, -0.8, 0.6), (0, -0.7, 0.8), (0, -0.4, 1), (0, -0.3, 1), (0, -0.3, 1)], n=5, colors=lambda i, k: "hair" if k in (0, 1) else "hair2")


def shirt(m, g):
    C, H = "Chest", "Hips"
    f0 = len(m.f)
    rows = [(6.2, 0.95, 0.85, 0.95, C), (5.85, 1.72, 1.18, 1.3, C), (5.0, 1.86, 1.36, 1.5, C), (4.1, 1.84, 1.38, 1.5, {C: 0.6, H: 0.4}), (3.32, 2.0, 1.5, 1.6, H), (3.34, 1.7, 1.2, 1.3, H)]
    m.loft([ring(z, rx, f, b, 12, 0.85) for z, rx, f, b, _ in rows], "shirt", [r[4] for r in rows], colors=lambda i, k: "shirt3" if i == 4 else "shirt" if k in (0, 1, 10, 11) or i == 0 else "shirt2" if i == 2 or 4 <= k <= 7 else "shirt")
    front = m.surface(f0)
    m.decal(front, [(-0.04, 3.42), (0.42, 3.42), (0.42, 5.7), (-0.04, 5.7)], 0.05, "shirt", C)
    m.decal(front, [(0.42, 3.42), (0.47, 3.42), (0.47, 5.7), (0.42, 5.7)], 0.06, "shirt3", C)
    for z in (4.55, 3.75):
        m.decal(front, oval(0.18, z, 0.12, 0.12, 6), 0.12, "button", C)
    pocket = [(0.62, 4.85), (1.62, 4.85), (1.62, 4.1), (1.12, 3.86), (0.62, 4.1)]
    m.decal(front, pocket, 0.05, "shirt3", C)
    m.decal(front, [(0.68, 4.66), (1.56, 4.66), (1.56, 4.14), (1.12, 3.94), (0.68, 4.14)], 0.1, "shirt", C)
    m.decal(front, [(0.68, 4.72), (1.56, 4.72), (1.56, 4.81), (0.68, 4.81)], 0.1, "shirt", C)
    for r, h, col in ((0.38, 0.14, "shirt"), (0.29, 0.17, "badge"), (0.19, 0.2, "shirt"), (0.1, 0.23, "badge")):
        m.decal(front, oval(1.14, 5.24, r, r, 8), h, col, C, sink=0.0 if r < 0.38 else 0.15)
    # collar: stands round the neck and folds down to two points
    top = [(0.3, -1.42, 5.98), (0.95, -1.2, 6.3), (1.42, -0.3, 6.42), (1.15, 0.85, 6.5), (0, 1.25, 6.52), (-1.15, 0.85, 6.5), (-1.42, -0.3, 6.42), (-0.95, -1.2, 6.3), (-0.3, -1.42, 5.98)]
    hem = [(0.82, -1.6, 5.35), (1.45, -1.25, 5.72), (1.78, -0.25, 5.88), (1.45, 1.05, 5.95), (0, 1.5, 5.98), (-1.45, 1.05, 5.95), (-1.78, -0.25, 5.88), (-1.45, -1.25, 5.72), (-0.82, -1.6, 5.35)]
    m.drape([top, hem], lambda p: (V((0, 0, p.z - 0.3)) - p).normalized() * 0.12, lambda i, k: "shirt" if k in (0, 1, 6, 7) else "shirt2", "shirt3", [C, C], closed=False)
    # tie, blown to his right
    for s in (1, -1):
        m.limb([(0.05, -1.48, 5.42), (0.42 * s, -1.42, 5.72), (0.72 * s, -1.2, 5.98)], [(0.16, 0.08), (0.17, 0.08), (0.12, 0.06)], "tie2", C, up=(0, -1, 0.3), n=4, rot=math.pi / 4)
    m.loft([[(x, y, z) for x, y in ((-w + cx, -1.72 - d), (w + cx, -1.72 - d), (w + cx, -1.4), (-w + cx, -1.4))] for z, w, cx, d in ((5.62, 0.3, 0.02, 0.0), (5.5, 0.36, 0.0, 0.06), (5.05, 0.2, -0.1, 0.02))], "tie", C, colors=lambda i, k: "tie" if k == 0 else "tie2")
    blade = [((-0.1, 5.12), 0.17, -1.62), ((-0.36, 4.1), 0.4, -1.72), ((-0.72, 3.1), 0.56, -1.86)]
    d, sd = V((-0.33, -1)).normalized(), V((1, -0.33)).normalized()
    row = lambda c, w, y: [(c[0] - sd.x * w, y, c[1] - sd.y * w), (c[0], y - 0.12, c[1]), (c[0] + sd.x * w, y, c[1] + sd.y * w), (c[0], y + 0.1, c[1])]
    m.loft([row(*q) for q in blade] + [[(-0.95, -1.86, 2.55)]], "tie", ["TieA", {"TieA": 0.5, "TieB": 0.5}, "TieB", "TieB"], colors=lambda i, k: "tie" if k in (0, 1) else "tie2")


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        m.limb(P((1.15, 0.12, 5.75), (1.75, 0.12, 5.68), (2.35, 0.13, 5.15), (2.72, 0.14, 4.52), (2.7, 0.14, 4.55)), [(0.42, 0.75), (0.62, 0.95), (0.74, 1.05), (0.82, 1.14), (0.55, 0.85)], "shirt",
               [{"Chest": 0.6, UA: 0.4}, {"Chest": 0.25, UA: 0.75}, UA, UA, UA], up=(0, -1, 0), n=6, colors=lambda i, k: "shirt3" if i == 3 else "shirt" if k in (0, 1, 2) and i < 2 else "shirt2" if i == 2 else "shirt2" if k > 2 else "shirt")
        m.limb(P((2.6, 0.15, 4.85), (2.86, 0.14, 4.2), (3.05, 0.0, 3.55), (3.08, -0.1, 2.95)), [(0.56, 0.78), (0.6, 0.86), (0.58, 0.86), (0.46, 0.78)], "skin", [UA, {UA: 0.5, FA: 0.5}, FA, {FA: 0.4, HA: 0.6}], up=(0, -1, 0), n=6, colors=lambda i, k: "skin" if k in (0, 1, 2) else "skin2")
        for y in (-0.72, -0.31, 0.1, 0.5):
            m.limb(P((3.12, y, 3.1), (3.28, y * 0.97 - 0.05, 2.42), (3.02, y * 0.95 - 0.06, 1.82), (2.45, y * 0.92 - 0.06, 1.72), (2.18, y * 0.9 - 0.06, 1.98)), [(0.34, 0.29), (0.38, 0.29), (0.38, 0.28), (0.32, 0.27), (0.2, 0.22)], "skin", HA, up=(0, -1, 0), n=4, rot=math.pi / 4,
                   colors=lambda i, k: "skin" if k in (0, 1) else "skin2")
        m.limb(P((2.85, -0.62, 3.05), (2.42, -0.98, 2.78), (2.18, -0.95, 2.36)), [(0.3, 0.3), (0.28, 0.28), (0.18, 0.2)], "skin", HA, up=(0, -1, 0), n=5)
        # trouser leg, shoe
        box = lambda z, x0, x1, y0, y1, c=0.28: P((x0, -y0, z), (x1 - c, -y0, z), (x1, -y0 + c * 1.3, z), (x1, y1 - c * 1.3, z), (x1 - c, y1, z), (x0, y1, z))
        m.loft([box(3.4, 0.0, 1.58, 1.0, 1.12), box(2.4, 0.08, 1.95, 1.12, 1.18), box(1.95, 0.24, 2.0, 1.1, 1.12), box(0.72, 0.48, 2.2, 1.02, 1.12)], "pants", ["Hips", {"Hips": 0.35, TH: 0.65}, {TH: 0.5, SH: 0.5}, {SH: 0.8, FO: 0.2}],
               colors=lambda i, k: "pants" if k == 0 else "pants2" if k in (1, 2) else "pants3")
        cx = lambda y: 1.42 - 0.1 * (y - 0.1)
        sec = lambda y, w, z1, k=0.84: P((cx(y) - w, y, 0), (cx(y) + w, y, 0), (cx(y) + w * k, y, z1), (cx(y) - w * k, y, z1))
        m.loft([sec(1.4, 0.92, 0.86), sec(0.1, 1.06, 0.92), sec(-0.95, 1.12, 0.86), sec(-1.6, 1.0, 0.52)], "shoe", FO, colors=lambda i, k: "shoe" if k == 2 else "shoe2")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    shirt(m, g)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
