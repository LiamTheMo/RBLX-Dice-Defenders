"""W3F3 Signal Skitter, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3F3_SignalSkitter.png.
10 units tall, front -Y, feet at Z 0 (38.9 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "SignalSkitter"
PAL = {
    "red": "D9473C", "red2": "B8352F", "red3": "8E2527", "cream": "F0DCC6", "cream2": "D9C3AE", "suit": "4A414F", "suit2": "3B3342", "suit3": "2B2532", "pad": "6F6A78", "pad2": "57525F",
    "ink": "211F2D", "socket": "24404F", "bolt": "A9A9B6", "bolt2": "82828F", "teal": "23A08E", "teal2": "167466", "pink": "F4318F", "wine": "8E2036", "wine2": "6A1428", "grey": "72707E", "grey2": "575562", "glow": "22DCFF",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.95, 3.7), (0, 0.85, 4.4)),
    "Chest": ("Hips", (0, 0.85, 4.4), (0, 0.1, 5.3)),
    "Neck": ("Chest", (0, -0.1, 5.25), (0, -1.15, 6.2)),
    "Head": ("Neck", (0, -1.15, 6.2), (0, -1.15, 8.5)),
    "ScarfA": ("Neck", (0.3, -0.85, 5.8), (0.85, -0.75, 5.85)),
    "ScarfB": ("ScarfA", (0.85, -0.75, 5.85), (1.4, -0.7, 5.85)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (0.8 * _s, 0.3, 5.35), (1.7 * _s, 0.1, 3.95)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (1.7 * _s, 0.1, 3.95), (2.15 * _s, -0.95, 2.85)),
        f"Hand_{_n}": (f"Forearm_{_n}", (2.15 * _s, -0.95, 2.85), (2.3 * _s, -1.25, 2.15)),
        f"Fingers_{_n}": (f"Hand_{_n}", (2.3 * _s, -1.25, 2.15), (2.35 * _s, -1.6, 1.3)),
        f"Thigh_{_n}": ("Hips", (0.42 * _s, 0.95, 3.7), (0.92 * _s, -0.25, 2.65)),
        f"Shin_{_n}": (f"Thigh_{_n}", (0.92 * _s, -0.25, 2.65), (1.0 * _s, 0.45, 0.95)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.0 * _s, 0.45, 0.95), (1.15 * _s, -1.0, 0.25)),
    })


def sign(m, g):
    lean = lambda x, y, z: V((x, -1.72 + y + (z - 6.5) * 0.1, z))
    out = [(-0.24, 10.0), (0.24, 10.0), (0.9, 9.04), (0.6, 8.82), (0.96, 8.78), (1.2, 8.56), (2.28, 6.85), (2.06, 6.48), (-2.06, 6.48), (-2.28, 6.85)]
    ins = [(-0.1, 9.38), (0.1, 9.38), (0.4, 8.92), (0.48, 8.72), (0.66, 8.62), (0.78, 8.36), (1.7, 7.0), (1.62, 6.95), (-1.62, 6.95), (-1.7, 7.0)]
    mid = V((0, 7.7))
    loop = lambda q, y, k=1.0: [lean(mid.x + (x - mid.x) * k, y, mid.y + (z - mid.y) * k) for x, z in q]
    f0 = len(m.f)
    ids = m.loft([loop(out, 0.7, 0.93), loop(out, 0.56), loop(out, 0.12), loop(out, 0.0, 0.95), loop(ins, 0.0, 1.05), loop(ins, 0.13)], "cream", "Head", cap0=False,
                 colors=lambda i, k: ("red2", "red2", "red", "red", "red3")[i] if k not in (2, 3, 4) else "red3")
    m.face(ids[0][::-1], "red2")
    face = m.surface(f0)
    # the crack runs on into the plate
    m.decal(face, [(0.5, 8.75), (0.3, 8.5), (0.38, 8.35), (0.22, 8.0), (0.5, 8.3), (0.46, 8.5), (0.72, 8.52)], 0.03, "red3", "Head")
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        m.decal(face, side([(0.24, 7.98), (0.62, 7.78), (0.92, 7.98), (1.0, 8.4), (0.8, 8.5), (0.34, 8.2)]), 0.04, "socket", "Head")
        g.decal(face, side([(0.38, 8.0), (0.62, 7.88), (0.82, 8.04), (0.88, 8.3), (0.76, 8.36), (0.46, 8.15)]), 0.08, "glow", "Head", sink=0.02)
        for y, d in ((0.0, -1), (0.62, 1)):  # bolts, front and back
            hexa = lambda r, h: [lean(0.64 * s + r * math.cos(math.tau * k / 6), y + d * h, 6.74 + r * math.sin(math.tau * k / 6)) for k in range(6)]
            m.loft([hexa(0.17, -0.1), hexa(0.17, 0.08), hexa(0.12, 0.12)], "bolt", "Head", colors=lambda i, k: "bolt2" if i == 0 else "bolt")
    m.decal(face, [(-1.18, 7.82), (-1.0, 7.22), (-0.72, 7.02), (-0.44, 7.26), (-0.14, 6.99), (0.16, 7.25), (0.46, 7.02), (0.74, 7.3), (1.0, 7.18), (1.16, 7.84), (0.8, 7.5), (0.5, 7.66), (0.16, 7.42), (-0.18, 7.62), (-0.5, 7.42), (-0.82, 7.6)], 0.04, "ink", "Head")


def trunk(m):
    lit = lambda i, k: "suit" if k in (0, 1, 7) else "suit2" if k in (2, 6) else "suit3"
    # hunched back in two lumps: belly, then the rib hump that leans forward
    m.limb([(0, 1.05, 3.4), (0, 1.0, 3.72), (0, 0.9, 4.2), (0, 0.72, 4.62)], [(0.3, 0.3), (0.56, 0.5), (0.68, 0.58), (0.5, 0.45)], "suit2", ["Hips", "Hips", {"Hips": 0.5, "Chest": 0.5}, "Chest"], up=(0, -1, 0), n=8, rot=math.pi / 8)
    f0 = len(m.f)
    m.limb([(0, 0.98, 4.3), (0, 0.85, 4.62), (0, 0.4, 5.2), (0, 0.0, 5.42), (0, -0.2, 5.46)], [(0.55, 0.42), (0.86, 0.64), (0.96, 0.72), (0.66, 0.5), (0.4, 0.3)], "suit", "Chest", up=(0, -0.7, -0.7), n=8, rot=math.pi / 8)
    back = m.surface(f0)
    view = (0, 0.75, 0.66)
    m.decal(back, oval(0, 0, 0.56, 0.5, 8, math.pi / 8), 0.05, "pink", "Chest", view=view, at=(0, 0.72, 5.3))
    m.decal(back, band(curl(1.5, 0.07, 0.36, 6, 0.4), 0.05), 0.08, "suit3", "Chest", view=view, at=(0, 0.72, 5.3))
    # neck with the scarf
    m.limb([(0, 0.1, 5.3), (0, -0.55, 5.3), (0, -0.88, 5.7), (0, -1.12, 6.3), (0, -1.2, 6.7)], [(0.36, 0.36), (0.32, 0.32), (0.27, 0.27), (0.25, 0.25), (0.25, 0.25)], "suit2", ["Chest", {"Chest": 0.4, "Neck": 0.6}, "Neck", {"Neck": 0.5, "Head": 0.5}, "Head"], up=(1, 0, 0), n=6)
    m.limb([(0, -0.78, 5.6), (0, -0.84, 5.68), (0, -0.96, 5.94), (0, -1.0, 6.02)], [(0.2, 0.2), (0.38, 0.38), (0.36, 0.36), (0.2, 0.2)], "teal2", "Neck", up=(1, 0, 0), n=6, colors=lambda i, k: "teal" if i == 1 else "teal2")
    m.drape([[(0.28, -0.98, 5.98), (0.28, -0.84, 5.7)], [(0.7, -0.8, 5.98), (0.72, -0.72, 5.7)], [(1.05, -0.72, 6.12), (1.18, -0.66, 5.62)], [(1.42, -0.66, 6.02), (1.2, -0.64, 5.84)]], lambda p: V((0, 0.07, 0)), lambda i, k: "teal", "teal2",
            ["Neck", "ScarfA", {"ScarfA": 0.3, "ScarfB": 0.7}, "ScarfB"], closed=False)


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, FI, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot"))
        lit = lambda i, k: "suit" if k in (0, 1, 5) else "suit2" if k in (2, 4) else "suit3"
        m.limb(P((0.62, 0.32, 5.42), (0.95, 0.3, 5.22), (1.38, 0.18, 4.5), (1.7, 0.1, 3.95), (1.94, -0.42, 3.35), (2.16, -0.98, 2.8)), [(0.3, 0.3), (0.3, 0.32), (0.24, 0.25), (0.26, 0.27), (0.22, 0.23), (0.17, 0.18)], "suit",
               [{"Chest": 0.6, UA: 0.4}, UA, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=(0, -1, 0.2), n=6, colors=lit)
        # long bony hand: palm, three claws and a thumb
        m.limb(P((2.1, -0.85, 3.0), (2.2, -1.05, 2.66), (2.28, -1.24, 2.2)), [(0.18, 0.2), (0.2, 0.3), (0.2, 0.4)], "cream", [{FA: 0.4, HA: 0.6}, HA, HA], up=(0, -1, 0.3), n=6, colors=lambda i, k: "cream" if k in (0, 1, 5) else "cream2")
        for dy, x1, x2, z2 in ((-0.34, 2.62, 2.42, 1.22), (-0.04, 2.7, 2.5, 1.1), (0.26, 2.62, 2.4, 1.24)):
            m.limb(P((2.28, -1.25 + dy * 0.8, 2.34), (x1, -1.4 + dy * 1.3, 1.82), (x2, -1.58 + dy * 1.4, z2)), [(0.13, 0.13), (0.12, 0.12), (0, 0)], "cream", [HA, FI, FI], up=(0, -1, 0), n=4, rot=math.pi / 4, colors=lambda i, k: "cream" if k in (0, 3) else "cream2")
        m.limb(P((2.16, -1.1, 2.55), (1.92, -1.45, 2.2), (1.9, -1.62, 1.68)), [(0.13, 0.13), (0.12, 0.12), (0, 0)], "cream", [HA, FI, FI], up=(0, -1, 0), n=4, rot=math.pi / 4)
        m.limb(P((0.3, 1.0, 3.78), (0.48, 0.8, 3.62), (0.74, 0.15, 3.1), (0.92, -0.25, 2.65), (0.96, 0.02, 2.0), (1.0, 0.42, 1.1), (1.0, 0.46, 0.85)), [(0.3, 0.3), (0.33, 0.34), (0.28, 0.29), (0.27, 0.28), (0.23, 0.25), (0.22, 0.24), (0.22, 0.24)], "suit",
               [{"Hips": 0.6, TH: 0.4}, TH, TH, {TH: 0.5, SH: 0.5}, SH, {SH: 0.7, FO: 0.3}, FO], up=[(0, -0.6, 1), (0, -0.6, 1), (0, -0.7, 1), (0, -1, 0.3), (0, -1, -0.3), (0, -1, -0.3), (0, -1, 0)], n=6, colors=lit)
        m.limb(P((0.8, 0.0, 2.97), (0.84, -0.09, 2.9), (0.94, -0.24, 2.5), (0.95, -0.2, 2.42)), [(0.2, 0.2), (0.38, 0.38), (0.36, 0.36), (0.2, 0.2)], "pad2", {TH: 0.6, SH: 0.4}, up=(0, -1, 0.5), n=6, colors=lambda i, k: "pad" if i == 1 and k in (0, 1, 2, 5) else "pad2")
        # high-top shoe: the right one wine red, the left one grey
        a, b = ("grey", "grey2") if s > 0 else ("wine", "wine2")
        cx = lambda y: 1.02 - 0.1 * (y - 0.4)
        sec = lambda y, w, z0, z1, k=0.72: P((cx(y) - w, y, z0), (cx(y) + w, y, z0), (cx(y) + w * k, y, z1), (cx(y) - w * k, y, z1))
        m.loft([sec(0.92, 0.36, 0.26, 0.92, 0.95), sec(0.1, 0.46, 0.26, 1.0), sec(-0.5, 0.5, 0.26, 0.66), sec(-1.08, 0.42, 0.26, 0.46)], a, FO, colors=lambda i, k: a if k in (1, 2) else b)
        m.loft([P(*[(x, y, 0.8) for x, y in ((0.68, 0.0), (1.36, 0.0), (1.36, 0.9), (0.68, 0.9))]), P(*[(x, y, 1.26) for x, y in ((0.62, -0.08), (1.42, -0.08), (1.42, 0.96), (0.62, 0.96))])], a, FO, colors=lambda i, k: a if k in (0, 1) else b)
        m.loft([sec(1.0, 0.42, 0, 0.28, 0.98), sec(-0.5, 0.58, 0, 0.28, 0.98), sec(-1.2, 0.48, 0, 0.28, 0.98)], "cream", FO, colors=lambda i, k: "cream" if k in (1, 2) else "cream2")
        for y in (-0.12, -0.42):
            z = lambda q: lerp(1.0, 0.66, (0.1 - q) / 0.6)
            w = lambda q: lerp(0.46, 0.5, (0.1 - q) / 0.6) * 0.8
            m.loft([P((cx(y) + d * w(y), y + 0.08, z(y + 0.08) + h), (cx(y) + d * w(y), y - 0.08, z(y - 0.08) + h), (cx(y) + d * w(y), y - 0.08, z(y - 0.08) - 0.05), (cx(y) + d * w(y), y + 0.08, z(y + 0.08) - 0.05)) for d, h in ((-1, 0.0), (-0.75, 0.05), (0.75, 0.05), (1, 0.0))], "cream", FO)


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    sign(m, g)
    trunk(m)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
