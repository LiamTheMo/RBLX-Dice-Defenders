"""W3B1 Highway Hag: mesh + armature, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3B1_HighwayHag_v2.png.
10 units tall on all fours, front -Y, feet at Z 0. exec() inside Blender after kit.py (build() returns rig, body, glow)."""

NAME = "HighwayHag"
PAL = {
    "hair": "EADFDE", "hair2": "CDBFC2", "grey": "4B4B57", "grey2": "383844", "skin": "9C6055", "skin2": "7C4841", "skin3": "5E342F", "mouth": "33191A",
    "red": "B12B41", "red2": "8E2136", "dark": "5B1B2B", "teal": "2D4B52", "teal2": "20373D", "gold": "D2A046", "gold2": "7E5522",
    "eye": "FFB52B", "flame": "FF8A1E", "flame2": "FFC45A",
}

BONES = {
    "Root": (None, (0, 1.2, 0), (0, 1.2, 0.8)),
    "Hips": ("Root", (0, 1.7, 4.4), (0, 0.6, 4.9)),
    "Spine": ("Hips", (0, 0.6, 4.9), (0, -0.7, 5.5)),
    "Chest": ("Spine", (0, -0.7, 5.5), (0, -2.4, 6.1)),
    "Head": ("Chest", (0, -2.4, 6.1), (0, -3.9, 6.9)),
    "Jaw": ("Head", (0, -3.3, 5.45), (0, -4.7, 4.9)),
    "Mane": ("Head", (0, -2.2, 8.0), (0, 0.4, 7.9)),
    "SkirtB": ("Hips", (0, 2.3, 5.4), (0, 4.6, 3.6)),
    "SkirtF": ("Hips", (0, -0.2, 4.2), (0, -0.6, 2.2)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"Lock_{_n}": ("Head", (1.15 * _s, -4.2, 6.9), (1.15 * _s, -4.3, 3.6)),
        f"UpperArm_{_n}": ("Chest", (2.2 * _s, -1.7, 5.9), (3.2 * _s, -1.0, 3.75)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (3.2 * _s, -1.0, 3.75), (3.2 * _s, -3.05, 1.15)),
        f"Hand_{_n}": (f"Forearm_{_n}", (3.2 * _s, -3.05, 1.15), (3.2 * _s, -3.8, 0.7)),
        f"Fingers_{_n}": (f"Hand_{_n}", (3.2 * _s, -3.8, 0.7), (3.2 * _s, -5.1, 0.2)),
        f"Thigh_{_n}": ("Hips", (1.35 * _s, 1.6, 4.0), (1.95 * _s, 1.45, 1.75)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.95 * _s, 1.45, 1.75), (1.95 * _s, 4.45, 2.1)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.95 * _s, 4.45, 2.1), (1.95 * _s, 4.75, 0.35)),
        f"Skirt_{_n}": ("Hips", (2.1 * _s, 1.0, 4.9), (3.3 * _s, 1.7, 2.6)),
        f"Flame_{_n}": (f"Forearm_{_n}", (3.75 * _s, -3.0, 1.7), (3.75 * _s, -3.0, 2.3)),
    })


def mx(p, s):
    return (p[0] * s, p[1], p[2])


def head(m, g):
    rows = [  # z, then (x, y[, dz]) from the centre line to the ear
        (7.95, (0, -3.7), (0.35, -3.66), (0.72, -3.4), (1.02, -2.9)),
        (7.2, (0, -4.28), (0.36, -4.24, 0.06), (0.82, -3.98, 0.1), (1.12, -3.1)),
        (6.8, (0, -4.5), (0.24, -4.74), (0.9, -4.46, 0.17), (1.18, -3.2, 0.1)),  # brow ridge, drawn down to the nose
        (6.62, (0, -4.6), (0.22, -4.32, -0.04), (0.84, -4.16, 0.06), (1.12, -3.2)),
        (6.26, (0, -4.96), (0.22, -4.36), (0.84, -4.22), (1.12, -3.2)),
        (6.08, (0, -5.14), (0.3, -4.58), (0.9, -4.5), (1.16, -3.2)),  # cheekbone
        (5.66, (0, -5.5), (0.36, -4.84), (0.74, -4.3), (1.08, -3.2)),  # nose tip and wings
        (5.5, (0, -4.86), (0.33, -4.66), (0.7, -4.26), (1.04, -3.2)),
        (5.27, (0, -4.84), (0.36, -4.68, -0.05), (0.66, -4.24, -0.2), (1.0, -3.2)),
        (5.22, (0, -4.72), (0.38, -4.56, -0.07), (0.66, -4.18, -0.2), (0.96, -3.2)),  # mouth slit
        (5.14, (0, -4.9), (0.4, -4.74, -0.1), (0.64, -4.24, -0.14), (0.92, -3.2)),
        (4.62, (0, -4.74), (0.38, -4.62), (0.58, -4.12), (0.76, -3.2)),
    ]
    ids = []
    for z, *cols in rows:
        cols = [(c + (0,))[:3] for c in cols]
        pts = [(-x, y, z + d) for x, y, d in cols[:0:-1]] + [(x, y, z + d) for x, y, d in cols]
        # the lower lip and chin hang on the jaw: opening it stretches the dark mouth band into an open mouth
        ids.append(m.verts(pts, "Jaw" if z < 5.25 else "Head"))
    for r in range(len(ids) - 1):
        for k in range(6):
            side = min(k, 5 - k)  # 0 cheek/temple, 1 eye column, 2 centre
            col = "skin"
            if r == 3 and side == 1:
                col = "mouth"
            elif r in (2, 3) and side <= 1 or r in (6, 7) and side == 1:
                col = "skin2"
            elif r in (8, 9) and side == 2 or r == 8 and side == 1:
                col = "mouth" if side == 2 else "skin2"
            elif r == 1:
                col = "skin2" if side == 2 else "skin"
            m.face((ids[r][k], ids[r][k + 1], ids[r + 1][k + 1], ids[r + 1][k]), col)
    back = m.verts([(0, -1.9, 7.6), (0, -1.9, 5.2)], "Head")
    for r in range(len(ids) - 1):
        m.face((ids[r][0], ids[r + 1][0], back[0] if r < 5 else back[1]), "skin2")
        m.face((ids[r + 1][6], ids[r][6], back[0] if r < 5 else back[1]), "skin2")
    m.face((ids[5][0], back[1], back[0]), "skin2")
    m.face((ids[5][6], back[0], back[1]), "skin2")
    for k in range(6):
        m.face((ids[0][k + 1], ids[0][k], back[0]), "skin")
        m.face((ids[-1][k], ids[-1][k + 1], back[1]), "skin2")
    for s in (1, -1):  # brow wrinkle, cheek fold, eye
        def crease(pts):  # a dark three-sided strip through (x, y, z) points, tapering at both ends
            c = [V(p) for p in pts]
            m.loft([[mx(c[0], s)]] + [[mx(p + V(o), s) for o in ((0, 0.1, 0.07), (0, -0.05, 0), (0, 0.1, -0.07))] for p in c[1:-1]] + [[mx(c[-1], s)]], "skin3", "Head")
        crease([(0.0, -4.42, 6.98), (0.35, -4.5, 7.02), (0.72, -4.24, 7.14), (0.98, -3.8, 7.14)])
        crease([(0.05, -4.12, 7.42), (0.4, -4.08, 7.45), (0.8, -3.8, 7.5)])
        crease([(0.42, -4.72, 5.86), (0.64, -4.5, 5.6), (0.78, -4.22, 5.22), (0.74, -4.0, 4.9)])
        q = [(0.27, 6.53), (0.75, 6.6), (0.73, 6.27), (0.29, 6.29)]
        g.loft([[mx((x, -4.2, z), s) for x, z in q], [mx((x, -4.37 + 0.12 * (x - 0.3), z), s) for x, z in q]], "eye", "Head")


def hair(m):
    c = (0, -1.75, 7.35)  # skull cap that fills the gaps between the locks
    rings = []
    for z, rx, ry, dy in ((-1.6, 1.3, 1.3, 0.4), (-0.6, 1.55, 1.75, 0.2), (0.5, 1.45, 1.75, 0), (1.15, 0.8, 1.1, -0.2)):
        rings.append([(c[0] + rx * math.sin(math.tau * k / 8), c[1] + dy + ry * math.cos(math.tau * k / 8), c[2] + z) for k in range(8)])
    m.loft(rings, "hair2", ["Head"] * 4)
    H, M = "Head", "Mane"

    def L(base, mid, tip, w, t, bone=H, out=None, col="hair", sh="hair2", sides=(1, -1), **kw):
        kw.setdefault("seg", (0.0, 0.36, 0.68))
        kw.setdefault("prof", (0.5, 1.0, 0.62))
        for s in sides:
            o = out or tuple((V(mid) - V((0, -1.6, 6.4))).normalized())
            ww = bone if isinstance(bone, list) else [bone] * 4
            ww = [f"{b}_{'L' if s > 0 else 'R'}" if b == "Lock" else b for b in ww]
            m.lock(mx(base, s), mx(mid, s), mx(tip, s), w, t, col, ww, out=mx(o, s), shade=sh, **kw)

    HM = [H, M, M, M]
    # lower layer, tucked under the big locks
    L((0.55, -0.9, 7.9), (0.95, 1.5, 7.75), (0.8, 2.75, 5.55), 1.0, 0.55, HM)
    L((0.9, -1.0, 7.8), (2.3, 1.0, 7.6), (2.35, 2.2, 5.35), 1.05, 0.55, HM)
    L((1.0, -1.3, 7.8), (3.0, -0.1, 7.5), (3.3, 0.7, 5.35), 1.05, 0.55)
    L((1.0, -2.0, 7.7), (2.9, -1.5, 7.5), (2.95, -1.3, 5.35), 0.95, 0.5)
    # the big locks that fan out of the crown
    L((0.0, -1.7, 8.8), (0.0, 1.2, 9.6), (0.0, 2.7, 6.95), 1.25, 0.62, HM, sides=(1,))
    L((0.4, -1.9, 8.8), (2.0, 0.9, 9.4), (2.2, 2.6, 7.15), 1.3, 0.62, HM)
    L((0.6, -2.2, 8.7), (3.0, -0.6, 9.1), (3.85, 0.75, 6.75), 1.3, 0.62)
    L((0.25, -2.3, 8.9), (1.35, -0.2, 10.6), (1.35, 1.65, 9.05), 1.1, 0.6, HM)
    L((0.4, -2.7, 8.8), (2.1, -1.9, 10.0), (3.15, -0.7, 8.75), 1.05, 0.55)
    L((0.12, -2.9, 8.8), (0.5, -2.7, 9.75), (1.25, -2.1, 10.35), 0.62, 0.45, prof=(0.7, 1.0, 0.62))
    # over the brow and down the cheeks
    L((0.12, -3.1, 8.85), (2.1, -3.6, 9.1), (3.75, -1.9, 6.75), 1.15, 0.55)
    L((0.02, -3.5, 8.7), (1.6, -4.5, 8.45), (2.45, -2.9, 5.5), 0.95, 0.5, out=(0.4, -0.75, 0.55), prof=(0.5, 1.0, 0.7))
    L((1.3, -3.35, 7.6), (1.85, -3.85, 5.6), (1.2, -3.85, 2.95), 0.5, 0.32, [H, H, "Lock", "Lock"], out=(0.5, -0.85, 0), prof=(0.6, 1.0, 0.72))
    # the grey lock: more sections, so it arcs like the sheet
    m.limb([(-0.05, -3.85, 8.75), (-0.85, -4.3, 8.3), (-1.65, -4.3, 7.2), (-1.98, -4.2, 5.95), (-1.86, -4.1, 4.75), (-1.5, -4.0, 3.6)],
           [(0.16, 0.12), (0.42, 0.24), (0.5, 0.26), (0.44, 0.24), (0.3, 0.18), (0, 0)], "grey",
           [H, H, H, {H: 0.5, "Lock_R": 0.5}, "Lock_R", "Lock_R"], up=(-0.45, -0.9, 0.1), n=4,
           colors=lambda i, k: "grey" if k in (0, 1) else "grey2")


BELT_C, BELT_D = V((0, 1.05, 5.05)), V((0, 0.85, 0.527))


def oval(c, rx, ry, d, n=10, sq=0.0):
    d = V(d).normalized()
    return [V(c) + V((rx * math.sin(math.tau * k / n), 0, 0)) + d * (ry * math.cos(math.tau * k / n)) for k in range(n)]


def torso(m):
    rings = [oval((0, -3.0, 5.2), 1.15, 0.9, (0, 0.1, 0.97)), oval((0, -2.4, 5.45), 2.0, 1.5, (0, 0.12, 0.97)),
             oval((0, -1.05, 5.45), 2.2, 1.7, (0, 0.38, 0.92)), oval((0, 0.35, 5.25), 2.12, 1.55, (0, 0.72, 0.69)),
             oval(BELT_C, 2.02, 1.6, BELT_D), oval((0, 1.75, 4.1), 1.8, 1.3, (0, 0.95, 0.31)), oval((0, 1.9, 3.3), 1.3, 0.9, (0, 1, 0.1))]
    m.loft(rings, "red", ["Chest", "Chest", "Chest", {"Chest": 0.4, "Spine": 0.6}, {"Spine": 0.35, "Hips": 0.65}, "Hips", "Hips"],
           colors=lambda i, k: "dark" if (i >= 5 or k in (3, 4, 5, 6)) else "red")
    # neck
    m.limb([(0, -2.3, 5.9), (0, -3.6, 5.8)], [(0.85, 0.75), (0.7, 0.7)], "skin2", ["Chest", "Head"])
    # belt band and its two spiral buckles
    n = V((0, -BELT_D.z, BELT_D.y))
    w = {"Spine": 0.35, "Hips": 0.65}
    band = [oval(BELT_C + n * h, 2.02 + r, 1.6 + r, BELT_D) for h, r in ((-0.36, 0.0), (-0.36, 0.26), (0.36, 0.26), (0.36, 0.0))]
    ids = [m.verts(r, w) for r in band]
    for i in range(4):
        a, b = ids[i], ids[(i + 1) % 4]
        for k in range(10):
            j = (k + 1) % 10
            m.face((a[k], a[j], b[j], b[k]), "teal" if i == 1 else "teal2")
    for s in (1, -1):
        c = BELT_C + V((2.24 * s, -0.12, 0)) + n * 0.02
        u, v = V((0, 1, 0)), V((0, 0, 1))
        disc = lambda r, x: [c + V((x * s, 0, 0)) + u * (r * math.cos(math.tau * (k + 0.5) / 8)) + v * (r * math.sin(math.tau * (k + 0.5) / 8)) for k in range(8)]
        m.loft([disc(0.56, -0.1), disc(0.58, 0.14), disc(0.46, 0.22)], "gold", w)
        turn = [(0.33, 20), (0.35, 75), (0.34, 130), (0.33, 185), (0.32, 240), (0.29, 300), (0.12, 330)]  # the C-shaped spiral
        for (r0, a0), (r1, a1) in zip(turn, turn[1:]):
            p = [c + V((0.2 * s, 0, 0)) + u * (r * math.cos(math.radians(a))) + v * (r * math.sin(math.radians(a)))
                 for r, a in ((r0 + 0.05, a0), (r1 + 0.05, a1), (r1 - 0.07, a1), (r0 - 0.07, a0))]
            m.loft([p, [q + V((0.05 * s, 0, 0)) for q in p]], "gold2", w)


def cloth(m):
    front = lambda k, n: 0.32 < ((k + 0.5) / n) < 0.68  # the belly side of the skirt sits in shade
    # ragged skirt: a 20-point zigzag hem hanging from the belt
    N, top, hem, wt, wh = 20, [], [], [], []
    n = V((0, -BELT_D.z, BELT_D.y))
    for k in range(N):
        a = math.tau * k / N
        sn, cs = math.sin(a), math.cos(a)  # 0 = back, pi = belly
        t = BELT_C - n * 0.2 + V((2.12 * sn, 0, 0)) + BELT_D * (1.7 * cs)
        back = max(0.0, cs)
        tip = V((3.35 * sn, 2.15 + 2.95 * cs, 2.35 + 0.85 * cs - 0.6 * max(0.0, -cs)))
        if k % 2:
            tip = tip.lerp(t, 0.34)
        elif k == 0:
            tip += V((0, 0.25, -0.1))
        top.append(t)
        hem.append(tip)
        side = "Skirt_L" if sn > 0 else "Skirt_R"
        share = {"SkirtB": max(0.0, cs), "SkirtF": max(0.0, -cs), side: abs(sn)}
        tot = sum(share.values())
        wt.append({"Hips": 0.65, "Spine": 0.35})
        wh.append({b: x / tot for b, x in share.items() if x / tot > 0.02})
    axis = V((0, 1.7, 3.4))
    m.shell(top, hem, lambda p: (axis - p).normalized() * 0.16, lambda k: "red2" if front(k, N) else "red", "dark", wt, wh)
    # short ragged sleeves: a flared cone over each shoulder
    for s, nm in ((1, "L"), (-1, "R")):
        N = 12
        a0, a1 = V((1.25 * s, -1.65, 6.75)), V((2.95 * s, -1.55, 4.75))
        d = (a1 - a0).normalized()
        u = V((0, -1, 0))
        u = (u - d * u.dot(d)).normalized()
        v = d.cross(u) * s  # toward the outside/up
        top, hem = [], []
        for k in range(N):
            a = math.tau * k / N
            top.append(a0 + u * (0.95 * math.cos(a)) + v * (0.55 * math.sin(a)))
            r = 1.8 if k % 2 == 0 else 1.3
            drop = 0.6 if k % 2 == 0 else -0.5
            hem.append(a1 + d * drop + u * (r * math.cos(a)) + v * (r * 0.86 * math.sin(a)))
        m.shell(top, hem, lambda p: ((a0 + d * max(0.0, (p - a0).dot(d))) - p).normalized() * 0.15, "red", "dark",
                ["Chest"] * N, [{"Chest": 0.45, f"UpperArm_{nm}": 0.55}] * N)


def limbs(m, g):
    for s, nm in ((1, "L"), (-1, "R")):
        UA, FA, HA, FI = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers"))
        TH, SH, FO, FL = (f"{b}_{nm}" for b in ("Thigh", "Shin", "Foot", "Flame"))
        P = lambda *q: [mx(p, s) for p in q]
        m.limb(P((1.9, -1.7, 6.2), (2.55, -1.45, 5.1), (3.12, -1.0, 4.0), (3.24, -1.12, 3.45), (3.2, -2.2, 2.1), (3.2, -2.95, 1.2)),
               [(0.72, 0.72), (0.64, 0.66), (0.58, 0.62), (0.56, 0.6), (0.47, 0.5), (0.44, 0.38)], "skin",
               [UA, UA, {UA: 0.6, FA: 0.4}, {UA: 0.35, FA: 0.65}, FA, {FA: 0.5, HA: 0.5}], up=(0, -1, 0.4), rot=math.pi / 6)
        # palm: a wedge from the wrist down to the knuckles, heel on the ground
        palm = lambda y, zt, zb, w: P((3.2 - w, y, zb), (3.2 + w, y, zb), (3.2 + w * 0.95, y, lerp(zb, zt, 0.6)), (3.2 + w * 0.45, y, zt), (3.2 - w * 0.45, y, zt), (3.2 - w * 0.95, y, lerp(zb, zt, 0.6)))
        m.loft([palm(-2.4, 0.9, 0.12, 0.4), palm(-2.9, 1.42, 0.0, 0.5), palm(-3.4, 1.12, 0.12, 0.74), palm(-3.8, 0.82, 0.34, 0.8)], "skin",
               [{HA: 0.7, FA: 0.3}, HA, HA, HA])
        for x0, x1, x2, y0, y1, y2 in ((-0.62, -1.18, -1.5, -3.1, -3.75, -4.4), (-0.36, -0.52, -0.7, -3.4, -4.6, -5.35), (0.3, 0.38, 0.5, -3.4, -4.7, -5.5), (0.62, 1.14, 1.5, -3.15, -3.95, -4.7)):
            m.limb(P((3.2 + x0, y0, 0.72), (3.2 + x1, y1, 0.74), (3.2 + x2, y2, 0.2)), [(0.36, 0.34), (0.39, 0.33), (0.32, 0.2)], "skin",
                   [HA, FI, FI], up=(0, 0, 1), n=4, rot=math.pi / 4)
        # rear leg: thigh down to a low knee, shin back to a high hock, foot down
        m.limb(P((1.3, 1.9, 4.1), (1.6, 1.75, 3.1), (1.95, 1.35, 2.05), (1.95, 1.75, 1.6), (1.95, 3.2, 1.92), (1.95, 4.3, 2.02)),
               [(0.85, 1.0), (0.82, 0.95), (0.68, 0.66), (0.62, 0.56), (0.56, 0.5), (0.52, 0.48)], "skin",
               [TH, TH, {TH: 0.6, SH: 0.4}, {TH: 0.35, SH: 0.65}, SH, {SH: 0.55, FO: 0.45}], up=[(0, 1, 0.1), (0, 1, 0.1), (0, 1, 0.6), (0, 0.6, 1), (0, 0, 1), (0, 0, 1)], rot=math.pi / 6)
        m.limb(P((1.95, 4.25, 2.42), (1.95, 4.55, 1.9), (1.95, 4.75, 1.0), (1.95, 4.72, 0.0)), [(0.44, 0.44), (0.54, 0.48), (0.58, 0.46), (0.66, 0.62)], "skin",
               [{SH: 0.5, FO: 0.5}, FO, FO, FO], up=(0, 1, 0), rot=math.pi / 6)
        sole = lambda y, zt, w: P((1.95 - w, y, 0), (1.95 + w, y, 0), (1.95 + w * 0.85, y, zt), (1.95 - w * 0.85, y, zt))
        m.loft([sole(4.95, 0.8, 0.52), sole(4.2, 0.78, 0.66), sole(3.75, 0.62, 0.7)], "skin", FO)
        for dx in (-0.46, 0.0, 0.46):
            q = lambda y, zt, w: P((1.95 + dx - w, y, 0), (1.95 + dx + w, y, 0), (1.95 + dx + w * 0.8, y, zt), (1.95 + dx - w * 0.8, y, zt))
            m.loft([q(3.85, 0.56, 0.215), q(3.35, 0.5, 0.215), q(3.12, 0.2, 0.19)], "skin", FO)
        # wrist flames
        g.octa(mx((3.72, -3.22, 1.72), s), 0.27, 0.2, 0.46, "flame", FL)
        g.octa(mx((4.0, -3.05, 2.42), s), 0.17, 0.13, 0.28, "flame", FL)


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    hair(m)
    torso(m)
    cloth(m)
    limbs(m, g)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
