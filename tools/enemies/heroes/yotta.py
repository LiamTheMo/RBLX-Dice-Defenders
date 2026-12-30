"""RB17 Yotta, the one who keeps his promise: the figure behind die S05 (sheets Assets/Models/Enemies/_v2/_heroes/Yotta_*.png). A tired young man in a long
white coat with a violet lining, a white forelock, a silver ring on a cord. His sword is not on him: the films put it in his hand (tools/dice_props/VOW.py, VowSword / VowWrapped)."""
exec(open(os.path.join(HERE, "..", "heroes", "man.py"), encoding="utf8").read())

NAME, ID = "Yotta", "RB17"
PORTRAIT = ((3.0, -13.4, 9.7), (0.0, -0.1, 9.05), 88)
HERO = ((8, -21, 8.2), (0, 0, 4.9), 52)
PAL = {
    "skin": ("FFE0CC", "F6CBB2", "D8A48E", "9C6E62"), "hair": ("4E4352", "382F3D", "28212D", "18131C"), "white_hair": ("FFFBFF", "EEE8F3", "CDC3D8", "9C92AC"),
    "coat": ("FFFAFE", "EEE6F0", "CBC0D2", "9A8EA6"), "lining": ("7A45A2", "5F2F85", "472165", "2F1445"), "shade": ("A79CB2", "8A7F96", "6B6178", "4B4356"),
    "shirt": ("443C48", "322B36", "241F28", "17131A"), "pants": ("4A424E", "38313C", "2A242E", "1B171E"), "boot": ("544B58", "413945", "302A34", "1F1B22"), "sole": ("2E2832", "241F28", "1B171E", "121014"),
    "sash": ("8A50B2", "6D3592", "51246F", "371850"), "silver": ("E6E9F0", "BEC2CC", "8C919E", "5C616E"), "cord": ("8E8A98", "716D7B", "55515E", "3A3742"),
    "white": "F7F3F9", "iris": "7E4FB6", "ink": "1D1722", "lip": "9B5F5A", "brow": "2B2430", "tired": "BE8C90", "lid": "E0AE9C",
}
HEAD_AT = (8.3, 0.77, 0.04)
WR, HK = (1.86, -0.12, 4.98), 0.64
_kn, _tip, _x = hand_bones(WR, HK)
_x.update(face_bones())
_x.update({"Ring": ("Chest", (0, -0.6, 7.78), (0, -0.8, 7.0)), "Forelock": ("Head", tuple(set_head((-0.1, -0.8, 9.9))), tuple(set_head((-0.8, -1.3, 8.5)))),
           "Sash": ("Hips", (0.3, -0.72, 5.5), (0.42, -0.86, 4.4)), "SashB": ("Sash", (0.42, -0.86, 4.4), (0.5, -0.95, 3.1)),
           "Tail": ("Hips", (0, 0.6, 5.5), (0, 0.85, 4.1)), "TailB": ("Tail", (0, 0.85, 4.1), (0, 1.2, 2.2))})
for _s, _n in ((1, "L"), (-1, "R")):
    _x.update({f"Coat_{_n}": ("Hips", (0.75 * _s, -0.3, 5.5), (1.15 * _s, -0.45, 4.0)), f"CoatB_{_n}": (f"Coat_{_n}", (1.15 * _s, -0.45, 4.0), (1.6 * _s, -0.6, 2.2))})
BONES = human((0, 0.0, 5.3), (0, 0.0, 6.45), (0, 0.0, 7.95), (0, -0.15, 9.9), (0.98, 0.0, 7.4), (1.44, 0.12, 6.2), WR, _kn, _tip, (0.42, 0.0, 5.1), (0.66, -0.06, 3.1), (0.78, 0.08, 0.75), (0.84, -0.9, 0.25), spine=(0, 0.0, 5.8), extra=_x)


def hair(m):
    """Wide locks that fall to both sides from a parting over the brow; the tips are read off the sheet."""
    H = "Head"
    haircap(m, "hair", low=8.95, rx=0.95, ry=0.98)
    hairback(m, "hair", low=7.6)
    L = lambda b, q, t, w, th, out, c="hair", bone=H: leaf(m, b, q, t, w, th, out, bone, c)
    for b, q, t, w, th, out in (
        # his left: top, brow height, ear height, neck
        ((0.05, -0.35, 9.7), (0.7, -0.45, 10.42), (1.2, -0.3, 9.95), 0.42, 0.26, (0.2, -0.5, 1)), ((0.15, -0.5, 9.6), (1.15, -0.75, 10.0), (1.72, -0.45, 9.05), 0.46, 0.26, (0.6, -0.8, 0.8)),
        ((0.5, -0.35, 9.2), (1.35, -0.45, 9.3), (1.6, -0.15, 8.4), 0.44, 0.25, (0.9, -0.5, 0.5)), ((0.6, 0.05, 8.7), (1.2, 0.05, 8.7), (1.34, 0.25, 7.9), 0.4, 0.23, (1, 0, 0.3)),
        # his right, a little fuller
        ((-0.1, -0.35, 9.7), (-0.75, -0.4, 10.44), (-1.38, -0.2, 9.86), 0.44, 0.26, (-0.2, -0.5, 1)), ((-0.2, -0.45, 9.6), (-1.25, -0.6, 10.0), (-1.8, -0.25, 9.0), 0.48, 0.26, (-0.6, -0.8, 0.8)),
        ((-0.5, -0.35, 9.2), (-1.4, -0.45, 9.25), (-1.74, -0.1, 8.25), 0.44, 0.25, (-0.9, -0.5, 0.5)), ((-0.6, 0.05, 8.7), (-1.2, 0.05, 8.65), (-1.3, 0.25, 7.8), 0.4, 0.23, (-1, 0, 0.3)),
        # crown and back: a star of wide leaves
        ((0.0, 0.0, 9.6), (0.1, 0.4, 10.4), (0.3, 1.0, 10.1), 0.46, 0.28, (0, -0.2, 1)), ((0.25, 0.25, 9.4), (0.9, 0.8, 9.95), (1.36, 0.95, 9.3), 0.48, 0.28, (0.5, 0.5, 0.9)), ((-0.25, 0.25, 9.4), (-0.85, 0.85, 9.95), (-1.3, 1.05, 9.4), 0.48, 0.28, (-0.5, 0.5, 0.9)),
        ((0.05, 0.4, 9.2), (0.15, 1.3, 9.5), (0.25, 1.55, 8.7), 0.52, 0.28, (0, 1, 0.7)), ((0.5, 0.4, 8.8), (1.05, 0.95, 8.9), (1.2, 0.98, 8.05), 0.46, 0.25, (0.8, 0.8, 0.3)), ((-0.5, 0.4, 8.8), (-1.05, 0.95, 8.9), (-1.16, 1.02, 7.95), 0.46, 0.25, (-0.8, 0.8, 0.3)),
        ((0.25, 0.5, 8.5), (0.5, 1.15, 8.5), (0.55, 1.05, 7.55), 0.44, 0.22, (0.3, 1, 0)), ((-0.25, 0.5, 8.5), (-0.5, 1.15, 8.45), (-0.6, 1.05, 7.5), 0.44, 0.22, (-0.3, 1, 0)), ((0, 0.5, 8.3), (0, 1.15, 8.2), (0, 0.98, 7.4), 0.42, 0.22, (0, 1, 0)),
        # the curtains beside the face and the locks before the ears
        ((0.04, -0.66, 9.76), (0.68, -1.36, 9.86), (0.96, -1.08, 8.66), 0.34, 0.2, (0.4, -1, 0.3)), ((0.45, -0.55, 9.5), (1.15, -1.0, 9.4), (1.12, -0.82, 8.2), 0.32, 0.2, (0.7, -0.8, 0.2)), ((0.7, -0.4, 9.0), (1.02, -0.74, 8.6), (0.78, -0.76, 7.62), 0.22, 0.15, (0.8, -0.8, 0)),
        ((-0.4, -0.55, 9.6), (-1.12, -1.08, 9.5), (-1.24, -0.86, 8.3), 0.34, 0.2, (-0.7, -0.8, 0.2)), ((-0.7, -0.4, 9.0), (-1.02, -0.74, 8.6), (-0.8, -0.76, 7.56), 0.22, 0.15, (-0.8, -0.8, 0)),
    ):
        near, b, q, t = V((0, 0.05, 8.86)), V(b), V(q), V(t)
        a = near + (q - near) * 0.93
        L(b, a, a + (t - q) * 0.76, w * 1.2, th * 1.15, out)  # short, thick spikes
    # one broad white lock from the parting over his right eye, a short one beside it
    L((0.0, -0.7, 9.86), (-0.5, -1.62, 9.9), (-0.9, -1.24, 8.36), 0.36, 0.2, (-0.3, -1, 0.3), "white_hair", "Forelock")
    L((0.0, -0.74, 9.8), (0.1, -1.36, 9.86), (0.24, -1.2, 9.24), 0.2, 0.14, (0.1, -1, 0.3), "white_hair", "Forelock")


# the coat lies on this surface: height -> (half width, front, back)
COAT = ((7.88, 0.6, 0.44, 0.52), (7.6, 1.02, 0.58, 0.64), (6.8, 1.04, 0.72, 0.66), (6.1, 0.84, 0.64, 0.56), (5.6, 0.86, 0.68, 0.62), (4.4, 1.2, 0.84, 0.86), (3.3, 1.5, 0.98, 1.08), (2.12, 1.9, 1.1, 1.3))
WAIST, SKIRT = 5.7, (5.45, 3.3)


def coat(m):
    P, C = math.pi, "Chest"
    inside = lambda p, d=0.09: V((-p.x, -p.y, 0)).normalized() * d
    for s in (1, -1):
        # the upper part, open in front
        zs = (7.8, 7.56, 7.1, 6.6, 6.1, 5.6)
        ed = (0.78, 0.5, 0.42, 0.44, 0.52, 0.5)
        cols = (0, 0.14, 0.3, 0.46, 0.64, 0.82, 1)
        m.drape([[on(s * lerp(ed[i], P, u), z, 0.03 * (k % 2)) for k, u in enumerate(cols)] for i, z in enumerate(zs)], inside, lambda i, k: "coat", "lining", [upper_w(z) for z in zs], closed=False)
        # the skirt: wide open in front, folds that grow toward the hem
        zs = (5.85, 4.7, 3.5, 2.12)
        n = 9
        a = lambda i, k: s * lerp((0.5, 0.56, 0.62, 0.66)[i], P, k / n)
        hem = lambda k: 2.12 + 0.14 * (k in (0,)) + 0.05 * (k % 2)
        rows = [[on(a(i, k), z if i < 3 else hem(k), 0.02 + (0.0, 0.03, 0.09, 0.14)[i] * (k % 2)) for k in range(n + 1)] for i, z in enumerate(zs)]
        m.drape(rows, lambda p: inside(p, 0.1), lambda i, k: "coat", "lining", [[tail_w(a(i, k), z) for k in range(n + 1)] for i, z in enumerate(zs)], closed=False)
    # the collar stands up and opens like a cup; white outside, violet inside
    N = 11
    rows = []
    for z, rx, f, b, op, dz in ((7.62, 0.66, 0.5, 0.56, 0.5, -0.12), (8.0, 0.84, 0.68, 0.7, 0.62, 0.0), (8.5, 1.14, 0.98, 0.94, 0.72, 0.12)):
        r = []
        for k in range(N + 1):
            t = lerp(op, 2 * P - op, k / N)
            c = math.cos(t)
            r.append(V((rx * math.sin(t), -(f if c > 0 else b) * c, z + dz * (c > 0.5) - 0.08 * (c < -0.5) * (dz > 0))))
        rows.append(r)
    m.drape(rows, lambda p: V((-p.x, -p.y, 0.12)).normalized() * 0.08, lambda i, k: "coat", "lining", [C] * 3, closed=False)


def trunk(m):
    C, S_, H = "Chest", "Spine", "Hips"
    q = lambda z, k=1.0: [(0, -on(0, z).length * 0 + on(0, z).y * k), (0.5 * on(1.57, z).x * k, on(0, z).y * 0.94 * k), (0.93 * on(1.57, z).x * k, on(0, z).y * 0.4 * k), (0.8 * on(1.57, z).x * k, on(P_, z).y * 0.7 * k), (0, on(P_, z).y * k)]
    P_ = math.pi
    hull(m, [(z, q(z, k)) for z, k in ((7.74, 0.86), (7.54, 0.82), (6.8, 0.84), (6.1, 0.88), (5.5, 0.88), (5.0, 0.84))], "shirt", [C, C, C, {C: 0.4, S_: 0.6}, S_, H])
    # high neck of the shirt
    r = lambda z, k: ring(z, 0.44 * k, 0.42 * k, 0.42 * k, 10)
    m.loft([r(7.55, 1.3), r(7.85, 1.08), r(8.3, 1.04), r(8.34, 0.88)], "shirt", [C, C, {C: 0.5, "Head": 0.5}, {C: 0.4, "Head": 0.6}])
    m.limb([(0, 0.02, 7.9), (0, 0.0, 8.6)], [(0.36, 0.36), (0.36, 0.36)], "skin", [{C: 0.5, "Head": 0.501}, {C: 0.001, "Head": 0.999}], up=(0, 1, 0), n=8, rot=EIGHTH)
    # the sash over the coat, knot on his left, two ends
    b = lambda z, o: [on(math.tau * k / 14, 5.8, o) + V((0, 0, z - 5.8)) for k in range(14)]
    m.loft([b(5.56, -0.1), b(5.56, 0.16), b(5.86, 0.17), b(6.14, 0.14), b(6.14, -0.1)], "sash", {S_: 0.5, H: 0.5})
    n = V((0.05, -1, 0)).normalized()
    for out, y0, L in (([(-0.24, 5.7), (0.3, 5.7), (0.22, 4.9), (0.1, 3.95), (-0.42, 4.35), (-0.34, 5.0)], -0.98, 1.2), ([(0.14, 5.7), (0.72, 5.7), (0.78, 4.7), (0.92, 3.7), (0.3, 3.2), (0.22, 4.5)], -0.84, 2.2)):
        p = [V((x, y0 - 0.1 * (5.6 - z), z)) for x, z in out]
        w = [{H: 1 - smooth((5.5 - z) / 0.7) + 1e-4, "Sash": smooth((5.5 - z) / 0.7) * (1 - smooth((4.8 - z) / 1.0)) + 1e-4, "SashB": smooth((4.8 - z) / 1.0) + 1e-4} for _, z in out]
        m.loft([p, [v + n * 0.1 for v in p]], "sash", [w, w])
    # four silver toggles on the left edge of the coat
    for z in (7.34, 6.8, 6.26, 5.72):
        y = on(0.62, z).y - (0.14 if z > 6 else 0.26)
        w = upper_w(z)
        cyl = lambda x, r: [(x, y - 0.02 * (x > 0.6) + 0.1 * (x - 0.3) + r * math.cos(math.tau * k / 6), z + r * math.sin(math.tau * k / 6)) for k in range(6)]
        m.loft([cyl(0.26, 0.08), cyl(0.31, 0.125), cyl(0.93, 0.125), cyl(0.98, 0.08)], "silver", w)
    # the ring on its cord
    for s in (1, -1):
        m.limb([mx(p, s) for p in ((0.38, -0.42, 7.78), (0.25, -0.64, 7.5), (0.05, -0.76, 7.12))], [(0.028, 0.028)] * 3, "cord", ["Chest", "Ring", "Ring"], up=(0, -1, 0), n=4)
    c = V((0, -0.82, 6.86))
    k = 10
    circ = lambda R, y: [c + V((R * math.cos(math.tau * i / k), y, R * math.sin(math.tau * i / k))) for i in range(k)]
    ids = [m.verts(circ(R, y), "Ring") for R, y in ((0.23, 0.06), (0.23, -0.06), (0.135, -0.06), (0.135, 0.06))]
    for a in range(4):
        for i in range(k):
            j, e = (i + 1) % k, (a + 1) % 4
            m.face((ids[a][i], ids[a][j], ids[e][j], ids[e][i]), "silver")
    box(m, c + V((0, 0, 0.22)), (0.1, 0.13, 0.14), "silver", "Ring", k=0.9)


def limbs(m):
    C, H = "Chest", "Hips"
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        # a wide sleeve with a turned-back cuff
        kw = dict(up=(0, -1, 0), n=6, rot=math.pi / 6)
        m.limb(P((0.5, 0.02, 7.34), (0.98, 0.02, 7.26), (1.2, 0.06, 6.75), (1.42, 0.1, 6.2), (1.56, 0.04, 5.86)), [(0.36, 0.46), (0.42, 0.54), (0.46, 0.52), (0.48, 0.54), (0.5, 0.56)], "coat", [C, {C: 0.45, UA: 0.55}, UA, {UA: 0.5, FA: 0.5}, FA], **kw)
        m.limb(P((1.47, 0.09, 6.08), (1.5, 0.08, 6.0), (1.84, -0.1, 5.12), (1.82, -0.09, 5.16), (1.62, 0.02, 5.6)), [(0.4, 0.46), (0.56, 0.62), (0.8, 0.86), (0.7, 0.76), (0.4, 0.46)], "coat", FA, colors=lambda i, k: "shade" if i >= 2 else "coat", **kw)
        m.limb(P((1.5, 0.06, 5.9), WR), [(0.26, 0.28), (0.3, 0.32)], "skin", FA, up=(0, -1, 0), n=6)
        hero_hand(m, s, nm, WR, HK, "skin")
        # wide trousers, gathered over the boot
        trouser(m, s, [(5.5, 0.34, 0.0, 0.46, 0.54, H), (4.5, 0.5, -0.01, 0.5, 0.58, {H: 0.35, TH: 0.65}), (3.15, 0.66, -0.05, 0.47, 0.52, {TH: 0.5, SH: 0.5}), (2.2, 0.72, 0.0, 0.55, 0.6, SH), (1.68, 0.76, 0.04, 0.6, 0.66, SH), (1.32, 0.78, 0.06, 0.42, 0.46, SH)], "pants")
        r = lambda z, a, b: [mx((0.78 + a * math.cos(math.tau * (k + 0.5) / 8), 0.08 - b * math.sin(math.tau * (k + 0.5) / 8), z), s) for k in range(8)]
        m.loft([r(1.0, 0.4, 0.44), r(1.02, 0.52, 0.56), r(1.32, 0.54, 0.58), r(1.38, 0.42, 0.46)], "boot", SH)
        m.loft([r(0.5, 0.4, 0.44), r(1.1, 0.4, 0.44)], "boot", [{SH: 0.3, FO: 0.7}, SH])
        foot(m, s, nm, [(0.58, 0.79, 0.38, 0.74, 0.86), (0.15, 0.8, 0.44, 1.0, 0.8), (-0.4, 0.82, 0.47, 0.82, 0.78), (-0.86, 0.84, 0.46, 0.58, 0.82), (-1.1, 0.85, 0.36, 0.44, 0.86)], "boot")
        sole = lambda z, k: P(*[(0.82 + x * k, y * (0.5 + 0.5 * k) - 0.0, z) for x, y in ((-0.4, 0.66), (0.4, 0.66), (0.5, 0.0), (0.53, -0.7), (0.36, -1.2), (-0.34, -1.2), (-0.5, -0.7), (-0.46, 0.0))])
        m.loft([sole(0.0, 0.97), sole(0.05, 1.02), sole(0.2, 1.02), sole(0.22, 0.94)], "sole", FO)


def build():
    m = Mesh()
    hero_face(m, tired=1.0)
    hair(m)
    place_head(m)
    for i, w in enumerate(m.w):  # the forelock moves on its own but belongs to the head
        if set(w) == {"Forelock"}:
            m.v[i] = set_head(m.v[i])
    trunk(m)
    coat(m)
    limbs(m)
    return finish_build(m)
