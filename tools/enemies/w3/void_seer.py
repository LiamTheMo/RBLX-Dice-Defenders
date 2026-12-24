"""W3B3 Void Seer: mesh + armature, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3B3_VoidSeer_v2.png.
10 units tall, front -Y, feet at Z 0 (40 sheet pixels a unit). exec() inside Blender after kit.py (build() returns sc, rig, body, glow)."""

NAME = "VoidSeer"
PAL = {
    "hair": "E9DFF2", "hair2": "CBBBDD", "hair3": "AE9CC6", "skin": "DDBDE5", "skin2": "C39DD0", "skin3": "9F7BB2", "ink": "24142F",
    "black": "372A44", "black2": "291D34", "black3": "1D1426", "lilac": "AC68DC", "purple": "6A35A0", "purple2": "4F2580", "purple3": "3B1A60",
    "cape": "BB72EE", "cape2": "9B57D6", "cape3": "6D37A6", "strap": "CD93F5", "mag": "D61CDC", "mag2": "9A12B2",
    "gold": "CFA258", "gold2": "6A4425", "teal": "2AC9B4", "pink": "F2339C", "glow": "F58CFF",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.05, 5.4), (0, 0.05, 6.0)),
    "Spine": ("Hips", (0, 0.05, 6.0), (0, 0.08, 6.8)),
    "Chest": ("Spine", (0, 0.08, 6.8), (0, 0.1, 8.0)),
    "Head": ("Chest", (0, 0.08, 8.15), (0, 0.0, 9.5)),
    "HairB": ("Head", (0, 0.3, 9.5), (0, 1.1, 9.1)),
    "CapeA": ("Chest", (-1.3, 0.1, 7.7), (-2.4, 0.15, 6.0)),
    "CapeB": ("CapeA", (-2.4, 0.15, 6.0), (-2.3, 0.2, 4.0)),
    "Sash": ("Hips", (0.6, -0.9, 5.6), (0.85, -1.2, 4.4)),
    "SashB": ("Sash", (0.85, -1.2, 4.4), (1.05, -1.3, 3.3)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (1.12 * _s, 0.1, 7.6), (1.47 * _s, 0.14, 6.3)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (1.47 * _s, 0.14, 6.3), (1.9 * _s, -0.08, 5.1)),
        f"Hand_{_n}": (f"Forearm_{_n}", (1.9 * _s, -0.08, 5.1), (1.98 * _s, -0.12, 4.6)),
        f"Fingers_{_n}": (f"Hand_{_n}", (1.98 * _s, -0.12, 4.6), (1.95 * _s, -0.16, 4.0)),
        f"Thigh_{_n}": ("Hips", (0.52 * _s, 0.05, 5.2), (0.92 * _s, -0.08, 3.0)),
        f"Shin_{_n}": (f"Thigh_{_n}", (0.92 * _s, -0.08, 3.0), (1.08 * _s, 0.1, 0.95)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.08 * _s, 0.1, 0.95), (1.3 * _s, -1.2, 0.3)),
    })


def mx(p, s):
    return (p[0] * s, p[1], p[2])


def strip(m, pts, normals, half, h, color, w):
    """A raised flat band through 3D points; normals = outward direction at each point."""
    m.limb(pts, [(half * 1.414, h * 1.414)] * len(pts), color, w, up=normals, n=4, rot=math.pi / 4)


def ring(z, rx, ry, cy, dz=None, dy=None, cx=0.0, n=12):
    """n points round a level oval, 0 = front, then towards the character's left."""
    dz, dy = dz or {}, dy or {}
    return [(cx + rx * math.sin(math.tau * k / n), cy - ry * math.cos(math.tau * k / n) - dy.get(min(k, n - k), 0), z + dz.get(min(k, n - k), 0)) for k in range(n)]


def curl(turns, r0, r1, per=6):
    """2D spiral points from the middle out."""
    n = int(turns * per)
    return [((r0 + (r1 - r0) * i / n) * math.cos(math.tau * i / per), (r0 + (r1 - r0) * i / n) * math.sin(math.tau * i / per)) for i in range(n + 1)]


def head(m, g):
    rows = [  # z, then (x, y[, dz]) from the centre line to the ear
        (9.4, (0, -0.72), (0.14, -0.71), (0.34, -0.58), (0.42, -0.05)),
        (9.08, (0, -0.79), (0.1, -0.8, -0.09), (0.36, -0.62, 0.06), (0.43, -0.05)),
        (8.99, (0, -0.74), (0.1, -0.71, -0.05), (0.36, -0.59, 0.05), (0.43, -0.05)),
        (8.83, (0, -0.83), (0.09, -0.71), (0.34, -0.61), (0.42, -0.05)),
        (8.7, (0, -0.9), (0.09, -0.73), (0.32, -0.6), (0.4, -0.05)),
        (8.65, (0, -0.76), (0.09, -0.72), (0.3, -0.58), (0.39, -0.05)),
        (8.565, (0, -0.76), (0.15, -0.7, -0.012), (0.28, -0.56), (0.37, -0.05)),
        (8.535, (0, -0.74), (0.15, -0.69, -0.012), (0.27, -0.55), (0.36, -0.05)),
        (8.4, (0, -0.77), (0.11, -0.72), (0.21, -0.5), (0.3, -0.05)),
        (8.36, (0, -0.66), (0.09, -0.62), (0.18, -0.45), (0.27, -0.05)),
    ]
    ids = []
    for z, *cols in rows:
        cols = [(c + (0,))[:3] for c in cols]
        ids.append(m.verts([(-x, y, z + d) for x, y, d in cols[:0:-1]] + [(x, y, z + d) for x, y, d in cols], "Head"))
    for r in range(len(ids) - 1):
        for k in range(6):
            side = min(k, 5 - k)  # 0 cheek, 1 eye column, 2 centre
            col = "skin2" if side == 0 or r == 1 else "skin"
            if r in (1, 2) and side == 1:
                col = "ink"
            elif r == 6 and side == 2:
                col = "ink"
            elif r in (5, 7) and side == 1:
                col = "skin2"
            m.face((ids[r][k], ids[r][k + 1], ids[r + 1][k + 1], ids[r + 1][k]), col)
    back = m.verts([(0, 0.45, 9.3), (0, 0.35, 8.6)], "Head")
    last, half = len(ids) - 1, 4
    for s in (0, 6):
        for r in range(last):
            m.face((ids[r][s], ids[r + 1][s], back[0] if r < half else back[1]), "skin2")
        m.face((ids[half][s], back[1], back[0]), "skin2")
    for k in range(6):
        m.face((ids[0][k + 1], ids[0][k], back[0]), "skin2")
        m.face((ids[-1][k], ids[-1][k + 1], back[1]), "skin3")
    for s in (1, -1):
        P = lambda *q: [mx(p, s) for p in q]
        q = [(0.095, 8.85), (0.17, 8.935), (0.35, 9.02), (0.3, 8.86)]  # slanted eyes
        y = lambda x, d: -0.73 + 0.52 * max(0, x - 0.1) - d
        g.loft([P(*[(x, y(x, -0.03), z) for x, z in q]), P(*[(x, y(x, 0.03), z) for x, z in q])], "glow", "Head")
        # brow, and the stepped mark that runs from the temple down the cheek
        strip(m, P((0.07, -0.81, 8.98), (0.2, -0.75, 9.07), (0.4, -0.6, 9.2)), P((0.1, -1, 0), (0.3, -1, 0), (0.7, -1, 0)), 0.022, 0.03, "ink", "Head")
        strip(m, P((0.425, -0.22, 8.93), (0.375, -0.48, 8.8), (0.28, -0.645, 8.79), (0.265, -0.64, 8.68), (0.235, -0.62, 8.5)), P((1, -0.2, 0), (1, -0.5, 0), (0.45, -1, 0), (0.45, -1, 0), (0.45, -1, -0.1)), 0.021, 0.022, "ink", "Head")
        # ear
        m.loft([P((0.4, -0.12, 9.0), (0.4, 0.1, 9.05), (0.4, 0.04, 8.72), (0.4, -0.1, 8.7)), P((0.5, -0.02, 9.06), (0.52, 0.16, 9.08), (0.46, 0.06, 8.72), (0.45, -0.04, 8.7))], "skin2", "Head")
    # earring on his left: brass bead, a teal and pink drop
    c = V((0.5, -0.16, 8.68))
    m.octa(c, 0.05, 0.05, 0.08, "gold2", "Head")
    tri = lambda z, r: [c + V((r * x, 0.35 * r * y2, z)) for x, y2 in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    m.loft([tri(-0.09, 0.16), tri(-0.2, 0.115)], "teal", "Head")
    m.loft([tri(-0.2, 0.115), [c + V((0, 0, -0.46))]], "pink", "Head")
    # the third eye: a pointed magenta shield with a rim
    n = V((0, -1, 0.2)).normalized()
    u, v = V((1, 0, 0)), V((0, 0.2, 1)).normalized()
    o = V((0, -0.78, 9.42))
    shape = [(-0.17, 0.3), (0.0, 0.36), (0.17, 0.3), (0.3, 0.08), (0.2, -0.16), (0, -0.35), (-0.2, -0.16), (-0.3, 0.08)]
    loop = lambda k, h: [o + u * x * k + v * y2 * k + n * h for x, y2 in shape]
    m.loft([loop(0.94, -0.1), loop(1, 0.06), loop(0.86, 0.12)], "mag2", "Head")
    m.loft([loop(0.76, 0.1), loop(0.74, 0.135)], "mag", "Head")
    pts = [o + n * 0.145 + u * x + v * (y2 + 0.01) for x, y2 in curl(2, 0.015, 0.2)]
    strip(g, pts, [n] * len(pts), 0.024, 0.018, "glow", "Head")


def hair(m):
    cap = [[(rx * math.sin(math.tau * k / 8), max(-0.55 if z > 9.4 else -0.1, 0.12 - ry * math.cos(math.tau * k / 8)), z) for k in range(8)]
           for z, rx, ry in ((9.86, 0.24, 0.3), (9.62, 0.46, 0.62), (9.25, 0.5, 0.62), (8.75, 0.42, 0.42), (8.5, 0.3, 0.3))]
    m.loft(cap, "hair2", "Head")

    def L(base, mid, tip, w, t, out=None, bone="Head", **kw):
        o = out or (V(mid) - V((0, 0.05, 9.2))).normalized()
        kw.setdefault("seg", (0.0, 0.34, 0.68))
        kw.setdefault("prof", (0.75, 1.0, 0.66))
        m.lock(base, mid, tip, w, t, "hair", ["Head", bone, bone, bone], out=o, shade="hair3", **kw)
    B = "HairB"
    # crown, swept back and to his right
    L((0.0, -0.62, 9.7), (-0.05, -0.1, 10.32), (0.05, 0.75, 9.98), 0.4, 0.2, (0, -0.2, 1))
    L((0.12, -0.45, 9.74), (0.5, 0.05, 10.2), (0.6, 0.8, 9.62), 0.36, 0.2, bone=B)
    L((-0.12, -0.4, 9.76), (-0.62, -0.05, 10.3), (-1.22, 0.3, 9.6), 0.38, 0.2)
    # his right: the long blades
    L((-0.16, -0.6, 9.72), (-0.72, -0.55, 9.98), (-1.36, -0.25, 9.0), 0.36, 0.2, (-0.5, -0.5, 0.7))
    L((-0.22, -0.66, 9.6), (-0.62, -0.78, 9.6), (-0.98, -0.5, 8.62), 0.28, 0.16, (-0.55, -0.75, 0.35))
    L((-0.38, 0.0, 9.5), (-0.85, 0.15, 9.4), (-0.88, 0.4, 8.72), 0.3, 0.18, (-1, 0.1, 0.2))
    # his left: shorter
    L((0.16, -0.6, 9.72), (0.62, -0.55, 9.95), (0.92, -0.2, 9.2), 0.33, 0.19, (0.5, -0.5, 0.7))
    L((0.22, -0.66, 9.62), (0.46, -0.78, 9.55), (0.5, -0.52, 9.1), 0.17, 0.12, (0.55, -0.75, 0.35))
    L((0.38, 0.0, 9.5), (0.74, 0.15, 9.35), (0.74, 0.42, 8.8), 0.3, 0.18, (1, 0.1, 0.2))
    # the back
    L((0.0, 0.2, 9.75), (0.0, 1.0, 9.95), (-0.05, 1.28, 9.3), 0.38, 0.2, bone=B)
    for s in (1, -1):
        L((0.25 * s, 0.25, 9.6), (0.6 * s, 0.9, 9.6), (0.62 * s, 1.08, 8.98), 0.33, 0.18, bone=B)
        L((0.3 * s, 0.3, 9.1), (0.55 * s, 0.68, 8.95), (0.42 * s, 0.7, 8.42), 0.27, 0.15)
    L((0.0, 0.4, 9.2), (0.0, 0.95, 9.05), (0.0, 0.85, 8.4), 0.32, 0.16)


def torso(m):
    front = lambda k: k in (0, 1, 10, 11)
    m.limb([(0, 0.1, 7.95), (0, 0.02, 8.62)], [(0.28, 0.28), (0.25, 0.25)], "skin3", ["Chest", "Head"], up=(0, 1, 0))
    # the crop vest: armhole edges stay on the chest, the hem arches up over the stomach
    arch = {0: 0.34, 1: 0.2, 2: 0.02}
    rings = [ring(8.14, 0.42, 0.42, 0.1), ring(7.98, 1.0, 0.5, 0.12, {3: -0.02, 0: -0.12}, {0: 0.08}), ring(7.52, 1.12, 0.72, 0.1), ring(7.05, 1.02, 0.74, 0.1), ring(6.5, 0.84, 0.64, 0.08, arch), ring(6.56, 0.7, 0.5, 0.08, arch)]
    m.loft(rings, "black", ["Chest"] * 4 + [{"Chest": 0.65, "Spine": 0.35}] * 2, colors=lambda i, k: "black3" if i == 4 else "black" if (front(k) or i == 0) else "black2")
    w = {"Chest": 0.65, "Spine": 0.35}
    belly = [ring(7.0, 0.7, 0.5, 0.06), ring(6.6, 0.64, 0.5, 0.04), ring(6.1, 0.6, 0.48, 0.05)]
    m.loft(belly, "skin", ["Chest", "Spine", {"Spine": 0.5, "Hips": 0.5}], colors=lambda i, k: "skin" if front(k) else "skin2")
    for s in (1, -1):  # stomach muscles: two raised rows
        for z0, z1, x1 in ((6.6, 6.76, 0.25), (6.39, 6.56, 0.25), (6.18, 6.35, 0.22)):
            at = lambda x, z, h: mx((x, -0.455 + 0.22 * x - h, z), s)
            m.loft([[at(0.02, z0, -0.03), at(x1, z0, -0.03), at(x1, z1, -0.03), at(0.02, z1, -0.03)], [at(0.04, z0 + 0.03, 0.035), at(x1 - 0.03, z0 + 0.03, 0.03), at(x1 - 0.03, z1 - 0.03, 0.03), at(0.04, z1 - 0.03, 0.035)]], "skin", "Spine")
    # seam and the two toggles
    strip(m, [(0, -0.55, 7.8), (0, -0.66, 7.5), (0, -0.68, 7.05), (0, -0.62, 6.86)], [(0, -1, 0)] * 4, 0.03, 0.025, "lilac", "Chest")
    for z in (7.46, 7.12):
        m.loft([[(x, y, z + dz) for x, dz in ((-0.17, -0.07), (0.17, -0.06), (0.17, 0.07), (-0.17, 0.06))] for y in (-0.62, -0.75)], "strap", "Chest")
    # standing collar: two wings that part in front, trimmed along the edge
    low = [(0.27, -0.52, 7.93), (0.55, -0.3, 8.0), (0.62, 0.2, 8.05), (0.36, 0.56, 8.06)]
    top = [(0.38, -0.62, 8.34), (0.76, -0.44, 8.5), (0.8, 0.2, 8.42), (0.5, 0.76, 8.38)]
    whole = lambda q, mid: [mx(p, 1) for p in q] + [mid] + [mx(p, -1) for p in reversed(q)]
    axis = V((0, 0.05, 0))
    m.drape([whole(low, (0, 0.66, 8.06)), whole(top, (0, 0.94, 8.35))], lambda p: (V((axis.x, axis.y, p.z)) - p).normalized() * 0.07, lambda i, k: "black" if k in (0, 7) else "black2", "black3", ["Chest"] * 2, closed=False)
    for s in (1, -1):
        P = lambda *q: [mx(p, s) for p in q]
        strip(m, P((0.0, -0.58, 7.78), (0.26, -0.56, 7.98), (0.37, -0.64, 8.32), (0.74, -0.47, 8.48), (0.8, 0.2, 8.4), (0.5, 0.78, 8.36), (0, 0.95, 8.33)),
              P((0, -1, 0.3), (0.2, -1, 0.2), (0.4, -1, 0), (0.8, -0.8, 0), (1, 0.1, 0), (0.7, 0.8, 0), (0, 1, 0)), 0.035, 0.03, "purple", "Chest")


def waist(m):
    w = {"Hips": 0.7, "Spine": 0.3}

    def belt(z0, z1, r0, r1, col, ww, tilt=0.0):
        t = {k: -tilt * math.cos(math.tau * k / 12) for k in range(7)}
        rows = [ring(z1, r1 - 0.1, r1 * 0.82 - 0.1, 0.05, t), ring(z1, r1, r1 * 0.82, 0.05, t), ring(z0, r0, r0 * 0.82, 0.05, t), ring(z0, r0 - 0.1, r0 * 0.82 - 0.1, 0.05, t)]
        ids = [m.verts(r, ww) for r in rows]
        for i in range(4):
            for k in range(12):
                j = (k + 1) % 12
                a = ids[(i + 1) % 4]
                m.face((ids[i][k], ids[i][j], a[j], a[k]), col[0] if i != 1 or min(k, 11 - k) < 2 else col[1])
    belt(5.86, 6.28, 0.74, 0.7, ("black", "black2"), w)
    belt(5.42, 5.98, 0.95, 0.84, ("purple", "purple2"), "Hips", 0.05)
    # the wrap below the belt, low over both hips
    N = 12
    hem = {0: 5.2, 1: 5.05, 2: 4.75, 3: 4.45, 4: 4.5, 5: 4.75, 6: 4.95, 7: 4.85, 8: 4.7, 9: 4.6, 10: 4.8, 11: 5.1}
    top, bot, wb = [], [], []
    for k in range(N):
        a = math.tau * k / N
        sn, cs = math.sin(a), math.cos(a)
        top.append((0.86 * sn, 0.05 - 0.72 * cs, 5.6))
        r = 1.0 + (5.5 - hem[k]) * 0.34
        bot.append((r * sn, 0.05 - r * 0.86 * cs, hem[k]))
        t = 0.45 * abs(sn)
        wb.append({"Hips": 1 - t, **({f"Thigh_{'L' if sn > 0 else 'R'}": t} if t > 0.02 else {})})
    m.drape([top, bot], lambda p: (V((0, 0.05, p.z)) - p).normalized() * 0.07, lambda i, k: "purple2" if k % 2 else "purple", "purple3", ["Hips", wb])
    # a second band that crosses to his right hip
    strip(m, [(0.35, -0.95, 5.5), (-0.4, -1.0, 5.28), (-1.0, -0.72, 4.98), (-1.32, -0.05, 4.78), (-1.1, 0.7, 4.95)], [(0.2, -1, 0.1), (-0.2, -1, 0.1), (-0.8, -0.8, 0.1), (-1, 0, 0.1), (-0.8, 0.8, 0.1)], 0.17, 0.05, "purple", "Hips")
    # tails
    off = lambda p: V((0, 0.07, 0))
    S, T = "Sash", "SashB"
    m.drape([[(0.86, -0.82, 5.5), (1.12, -0.5, 5.45)], [(1.12, -1.12, 4.5), (1.5, -0.82, 4.55)], [(1.62, -1.22, 3.25), (1.7, -0.98, 3.9)]], off, lambda i, k: "purple2", "purple3", ["Hips", {S: 0.6, T: 0.4}, T], closed=False)
    m.drape([[(0.24, -0.98, 5.6), (0.84, -0.94, 5.6)], [(0.36, -1.18, 4.5), (1.08, -1.16, 4.5)], [(0.44, -1.32, 3.62), (1.3, -1.3, 3.36)]], off, lambda i, k: "purple", "purple3", ["Hips", {S: 0.6, T: 0.4}, T], closed=False)
    # the gold buckle with its square spiral
    n = V((0.35, -1, 0.05)).normalized()
    u = V((0, 0, 1)).cross(n).normalized() * -1
    u = u if u.x > 0 else -u
    v = V((0, 0, 1))
    o = V((0.5, -0.82, 5.76))
    hexa = lambda r, h: [o + n * h + u * (r * math.cos(math.tau * k / 6 + 0.35)) + v * (r * math.sin(math.tau * k / 6 + 0.35)) for k in range(6)]
    m.loft([hexa(0.33, -0.12), hexa(0.34, 0.09), hexa(0.29, 0.13)], "gold", "Hips")
    pts = [(0.2, -0.06), (0.03, -0.21), (-0.18, -0.12), (-0.17, 0.12), (0.0, 0.2), (0.12, 0.08), (0.03, -0.07), (-0.06, 0.0)]
    m.stroke(pts, (o + n * 0.14, u, v, n), 0.034, 0.02, "gold2", "Hips")


def limbs(m, g):
    for s, nm in ((1, "L"), (-1, "R")):
        UA, FA, HA, FI, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Fingers", "Thigh", "Shin", "Foot"))
        P = lambda *q: [mx(p, s) for p in q]
        lit = lambda i, k: "skin" if k in (0, 1, 2) else "skin2"
        # shoulder, biceps, elbow, forearm
        m.limb(P((0.8, 0.1, 7.78), (1.14, 0.1, 7.72), (1.4, 0.1, 7.28), (1.42, 0.1, 6.9), (1.48, 0.13, 6.32), (1.61, 0.08, 5.95), (1.8, -0.02, 5.4)),
               [(0.22, 0.32), (0.36, 0.46), (0.4, 0.5), (0.35, 0.43), (0.26, 0.29), (0.32, 0.35), (0.22, 0.24)], "skin",
               [{"Chest": 0.75, UA: 0.25}, {"Chest": 0.35, UA: 0.65}, UA, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=(0, -1, 0), n=6, rot=0.0, colors=lit)
        # wrist band with its glowing spiral wrapped round the outside
        a, b = V((1.63, 0.07, 5.92)), V((1.9, -0.08, 5.12))
        d = (b - a).normalized()
        fr = V((0, -1, 0))
        fr = (fr - d * fr.dot(d)).normalized()
        out = d.cross(fr)
        out = out if out.x > 0 else -out
        rad = lambda t: lerp(0.39, 0.3, t)
        band = lambda t, r: P(*[a + (b - a) * t + fr * (r * math.cos(math.tau * k / 8)) + out * (r * math.sin(math.tau * k / 8)) for k in range(8)])
        m.loft([band(0.02, 0.28), band(0.0, 0.39), band(1.0, 0.3), band(0.98, 0.2)], "mag", FA, colors=lambda i, k: "mag" if i == 1 else "mag2")
        pts, nor = [], []
        for x, y in curl(2.34, 0.03, 0.3):
            t = 0.5 + y / (b - a).length
            r = rad(t)
            th = math.radians(62) + x / r
            step = math.tau / 8
            rp = r * math.cos(step / 2) / math.cos((th % step) - step / 2)
            nn = fr * math.cos(th) + out * math.sin(th)
            pts.append(a + (b - a) * t + nn * (rp + 0.012))
            nor.append(nn)
        strip(g, P(*pts), P(*nor), 0.03, 0.02, "glow", FA)
        # hand: a square palm, curled fingers in one block with grooves, and a thumb
        m.limb(P((1.86, -0.06, 5.2), (1.96, -0.1, 4.9), (2.02, -0.12, 4.55)), [(0.18, 0.22), (0.22, 0.4), (0.2, 0.42)], "skin", [{FA: 0.35, HA: 0.65}, HA, HA], up=(0, -1, 0), n=6, colors=lit)
        for y in (-0.44, -0.24, -0.04, 0.15):
            m.limb(P((2.04, y, 4.62), (2.12, y * 0.95 - 0.02, 4.18), (1.9, y * 0.9 - 0.03, 3.88), (1.68, y * 0.9 - 0.03, 3.96)), [(0.13, 0.13), (0.13, 0.13), (0.12, 0.12), (0.09, 0.1)], "skin", [HA, FI, FI, FI], up=(0, -1, 0), n=4, rot=math.pi / 4,
                   colors=lambda i, k: "skin2" if k == 2 else "skin")
        m.limb(P((1.88, -0.3, 4.95), (1.78, -0.6, 4.58), (1.66, -0.6, 4.2)), [(0.15, 0.15), (0.14, 0.14), (0.1, 0.1)], "skin", HA, up=(0, -1, 0), n=4, rot=math.pi / 4)
        # baggy trouser leg: eight sides, widest just above the cuff
        rows = [(5.6, 0.42, 0.05, 0.5, 0.66, "Hips"), (4.55, 0.62, 0.05, 0.62, 0.76, {"Hips": 0.2, TH: 0.8}), (3.25, 0.88, 0.04, 0.84, 0.92, {TH: 0.6, SH: 0.4}),
                (2.2, 1.06, 0.05, 0.98, 1.04, {SH: 0.9, TH: 0.1}), (1.5, 1.07, 0.1, 0.48, 0.54, SH)]
        dz = {3: {0: -0.22, 1: 0.0, 2: 0.12, 3: 0.0, 4: -0.15}}
        loops = [ring(z, rx, ry, cy, dz.get(i), None, cx, 8) for i, (z, cx, cy, rx, ry, _) in enumerate(rows)]
        m.loft([P(*r) for r in loops], "black", [r[5] for r in rows], colors=lambda i, k: ("black" if k in (0, 1, 7) else "black2") if i < 3 else "black3" if k not in (0, 7) else "black2")

        def on(i, k):
            """The point at fractional ring i and fractional side k of the trouser leg, its outward direction and its weights."""
            i0, k0 = min(int(i), 3), int(k)
            side = lambda r: V(loops[r][k0 % 8]).lerp(V(loops[r][(k0 + 1) % 8]), k - k0)
            p = side(i0).lerp(side(i0 + 1), i - i0)
            th = math.tau * k / 8
            wa, wb = ({q: 1.0} if isinstance(q, str) else q for q in (rows[i0][5], rows[i0 + 1][5]))
            ww = {q: wa.get(q, 0) * (1 - (i - i0)) + wb.get(q, 0) * (i - i0) for q in set(wa) | set(wb)}
            return p, V((math.sin(th), -math.cos(th), 0)), {q: x for q, x in ww.items() if x > 0.02}
        path = [on(*q) for q in ((0.35, 0.72), (1, 0.66), (2, 0.52), (2.42, 0.6), (2.75, 1.0), (3.0, 1.5), (3.99, 1.3))]
        strip(m, P(*[p for p, _, _ in path]), P(*[q for _, q, _ in path]), 0.062, 0.035, "lilac", [q for _, _, q in path])
        # cuff
        cuff = lambda z, r: P(*ring(z, r, r * 1.1, 0.1, None, None, 1.07, 8))
        m.loft([cuff(1.66, 0.6), cuff(1.52, 0.64), cuff(1.14, 0.58), cuff(1.02, 0.56)], "black2", SH, colors=lambda i, k: "lilac" if i == 1 else "black2")
        # boot: upper, two-part sole, piping
        cx = lambda y: 1.08 - 0.17 * (y - 0.1)
        sec = lambda y, ww, z0, zt, k=0.8: P((cx(y) - ww, y, z0), (cx(y) + ww, y, z0), (cx(y) + ww * k, y, zt), (cx(y) - ww * k, y, zt))
        m.loft([sec(0.72, 0.4, 0.18, 1.1, 0.95), sec(0.05, 0.47, 0.18, 1.12, 0.9), sec(-0.42, 0.5, 0.18, 0.98), sec(-0.92, 0.53, 0.18, 0.6), sec(-1.34, 0.46, 0.18, 0.44)], "black", FO, colors=lambda i, k: "black" if k == 2 else "black2")
        m.loft([sec(0.8, 0.46, 0, 0.24, 0.95), sec(0.1, 0.54, 0, 0.24, 0.95)], "black3", FO)
        m.loft([sec(0.12, 0.5, 0.13, 0.24, 1), sec(-0.12, 0.52, 0.13, 0.24, 1)], "black3", FO)
        m.loft([sec(-0.1, 0.55, 0, 0.24, 0.95), sec(-0.95, 0.6, 0, 0.24, 0.95), sec(-1.43, 0.52, 0, 0.24, 0.95)], "black3", FO)
        q = lambda dx, y, z: (cx(y) + dx, y, z)
        strip(m, P(q(-0.26, -0.36, 1.02), q(-0.33, -0.88, 0.65), q(-0.34, -1.37, 0.36), q(0.36, -1.37, 0.36), q(0.52, -0.92, 0.42), q(0.5, -0.45, 0.62)),
              P((-0.2, -0.5, 1), (-0.3, -0.5, 1), (-0.4, -1, 0.3), (0.4, -1, 0.3), (1, -0.2, 0.3), (1, -0.1, 0.3)), 0.05, 0.035, "lilac", FO)


def cape(m):
    """Half cape over his right shoulder: seven pleat lines from the strap to a pointed hem."""
    C, U, A, B = "Chest", "UpperArm_R", "CapeA", "CapeB"
    s = [(-0.5, -0.76, 7.3), (-0.66, -0.62, 7.66), (-0.82, -0.3, 8.14), (-0.86, 0.1, 8.27), (-0.82, 0.52, 8.14), (-0.64, 0.86, 7.65), (-0.42, 0.92, 7.05)]
    r1 = [(-0.8, -0.98, 7.0), (-1.3, -1.02, 7.42), (-1.82, -0.66, 7.5), (-2.22, 0.05, 7.72), (-1.85, 0.78, 7.5), (-1.35, 1.1, 7.36), (-0.75, 1.08, 6.8)]
    r2 = [(-1.2, -1.1, 6.52), (-1.95, -1.12, 6.38), (-2.25, -0.55, 6.0), (-2.66, 0.1, 5.88), (-2.25, 0.75, 6.0), (-1.9, 1.2, 6.3), (-1.05, 1.16, 6.4)]
    r3 = [(-1.72, -1.05, 5.9), (-2.4, -0.92, 5.3), (-2.42, -0.4, 4.75), (-2.3, 0.12, 3.92), (-2.42, 0.62, 4.7), (-2.3, 1.02, 5.25), (-1.4, 1.12, 5.95)]
    m.drape([s, r1, r2, r3], lambda p: (V((-1.2, 0.1, p.z - 0.4)) - p).normalized() * 0.08, lambda i, k: ("cape", "cape2", "cape", "cape2", "cape", "cape2")[(k + i) % 6], "cape3",
            [C, {C: 0.5, U: 0.35, A: 0.15}, {U: 0.35, A: 0.5, B: 0.15}, {A: 0.3, B: 0.7}], closed=False)
    pts = [(-0.36, -0.84, 7.02), (-0.62, -0.74, 7.6), (-0.8, -0.38, 8.15), (-0.84, 0.1, 8.31), (-0.8, 0.58, 8.15), (-0.58, 0.92, 7.56), (-0.3, 0.92, 6.85)]
    nor = [(-0.2, -1, 0.1), (-0.3, -1, 0.4), (-0.4, -0.6, 1), (-0.4, 0, 1), (-0.4, 0.6, 1), (-0.3, 1, 0.4), (-0.2, 1, 0.1)]
    strip(m, pts, nor, 0.19, 0.06, "strap", C)


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    hair(m)
    for q in (m, g):  # so far only the head: a touch larger than life, like the sheet
        q.v = [V((p.x * 1.13, p.y * 1.1, 8.36 + (p.z - 8.36) * 1.08)) for p in q.v]
    torso(m)
    waist(m)
    limbs(m, g)
    cape(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
