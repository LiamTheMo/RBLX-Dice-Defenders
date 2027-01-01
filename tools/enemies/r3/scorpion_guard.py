"""RB6 the Scorpion Guard of the mountain gate: a bearded guard in bronze scales with pincers for hands and a sting over his crown."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "ScorpionGuard", "RB6"
PORTRAIT = ((3.2, -12.5, 7.9), (0.0, -0.2, 7.4), 62)
HERO = ((9, -20, 7.8), (0, 0.4, 4.9), 54)
PAL = {"skin": ("D99A68", "C08152", "93603C", "694228"), "shell": ("8E3B4A", "702C3C", "4D1E2C", "33131F"), "bronze": ("F2BE62", "D79C3E", "A16F28", "6F4B1A"), "cloth": ("F1DFC0", "D8C29C", "A89171", "7A6750"), "beard": ("33324E", "242338", "191827", "10101A"),
       "curl": ("4A4870", "36355A", "252440", "18182B"), "ink": "1B1420", "white": "FFF6E6", "iris": "FF9A2E", "venom": "D765FF", "stone": ("5A2434", "461B29", "30121D", "200B13")}
_t = [(0, 0.9, 4.6), (0, 2.6, 4.3), (0, 3.95, 5.7), (0, 4.25, 7.9), (0, 3.4, 10.0), (0, 1.7, 11.0), (0, 0.0, 10.75)]
_x = {f"Tail{k}": ("Hips" if k == 0 else f"Tail{k - 1}", _t[k], _t[k + 1]) for k in range(6)}
BONES = human((0, 0.0, 4.4), (0, 0.0, 5.8), (0, -0.1, 7.0), (0, -0.2, 9.0), (1.45, 0.0, 6.6), (2.15, 0.15, 5.4), (2.55, -0.35, 4.2), (2.65, -0.75, 3.4), (2.6, -1.2, 2.4),
              (0.62, 0.0, 4.2), (1.0, -0.1, 2.4), (1.1, 0.15, 0.8), (1.2, -1.0, 0.3), spine=(0, 0.0, 5.0), extra=_x)
Z = -0.55


def head(m):
    H = "Head"
    skin = face(m, z=Z)
    nose(m, z=Z)
    for s in (1, -1):
        side = (lambda q: [(x, y + Z) for x, y in q]) if s > 0 else (lambda q: flip([(x, y + Z) for x, y in q]))
        ear(m, s, z=Z)
        m.decal(skin, side([(0.12, 8.14), (0.5, 8.06), (0.64, 8.16), (0.66, 8.38), (0.13, 8.28)]), 0.03, "ink", H)
        m.decal(skin, side([(0.18, 8.17), (0.5, 8.1), (0.58, 8.18), (0.6, 8.32), (0.19, 8.24)]), 0.065, "white", H)
        m.decal(skin, side([(0.3, 8.13), (0.48, 8.1), (0.48, 8.3), (0.3, 8.27)]), 0.09, "iris", H)
        m.decal(skin, side([(0.03, 8.28), (0.36, 8.42), (0.76, 8.56), (0.72, 8.72), (0.34, 8.6), (0.03, 8.48)]), 0.1, "beard", H)
        # moustache and side curls
        m.lock(mx((0.02, -1.08, 7.98 + Z), s), mx((0.45, -1.3, 7.95 + Z), s), mx((0.95, -0.95, 7.62 + Z), s), 0.2, 0.16, "beard", H, out=(0, -1, 0))
        for k in range(3):
            m.octa(mx((0.88 - 0.03 * k, -0.5 + 0.02 * k, 7.95 + Z - 0.36 * k), s), 0.24, 0.26, 0.24, "curl", H)
            m.octa(mx((0.86, 0.15, 7.95 + Z - 0.4 * k), s), 0.28, 0.3, 0.28, "beard", H)
    beard(m, 7.85 + Z, -1.12, 0.76, 3, "beard", "curl", H, h=0.44, deep=0.6)
    hairback(m, "beard", z=Z, low=7.6)
    haircap(m, "beard", z=Z, low=8.75 + Z)
    horned_cap(m, 8.92 + Z, 1.0, 1.25, "bronze", "cloth", 2)
    m.loft([oval_ring(q + Z, 0, -0.05, r, r, 10) for q, r in ((8.72, 0.9), (8.72, 1.1), (9.02, 1.12), (9.02, 0.95))], "shell", H)


def trunk(m, g):
    C, S, H = "Chest", "Spine", "Hips"
    f0 = len(m.f)
    torso(m, "skin", 1.36, 7.1, 6.4, 6.0, 5.1, 1.04, 4.4, depth=0.98, trap=0.55)
    # a cuirass of bronze scales, row over row, open at the throat
    for i in range(4):
        z, rx, ry = 6.62 - 0.42 * i, (1.5, 1.46, 1.34, 1.24)[i], (1.12, 1.2, 1.08, 0.98)[i]
        n = 16
        for k in range(n):
            a = math.tau * (k + 0.5 * (i % 2)) / n
            if i == 0 and math.cos(a) > 0.8:
                continue
            p = V((rx * math.sin(a), -ry * math.cos(a), z))
            o = V((math.sin(a), -math.cos(a), 0))
            t = o.cross(V((0, 0, 1)))
            w = {C: 1.0} if z > 5.9 else {C: 0.4, S: 0.6}
            hw = 0.34 * rx / 1.4
            m.loft([[p - t * hw * 0.8 - o * 0.06, p + t * hw * 0.8 - o * 0.06, p + t * hw * 0.8 + o * 0.08, p - t * hw * 0.8 + o * 0.08], [q + o * 0.1 - V((0, 0, 0.34)) for q in (p - t * hw - o * 0.06, p + t * hw - o * 0.06, p + t * hw + o * 0.1, p - t * hw + o * 0.1)], [p + o * 0.1 - V((0, 0, 0.62))]], "bronze" if (i + k) % 3 else "shell", w)
    # shoulder shells
    for s, nm in ((1, "L"), (-1, "R")):
        for i, (k, z) in enumerate(((1.0, 7.0), (0.92, 6.62), (0.82, 6.25))):
            c = V((1.75 + 0.18 * i, 0.03, z))
            rg = lambda q, zz: [mx(c + V((0.85 * k * q * math.cos(math.tau * j / 8) + 0.05, 0.95 * k * q * math.sin(math.tau * j / 8), zz + 0.16 * math.cos(math.tau * j / 8) * -1)), s) for j in range(8)]
            m.loft([rg(1.0, -0.28), rg(1.06, -0.05), rg(0.7, 0.24), rg(0.25, 0.34)], "shell", {C: 0.55, f"UpperArm_{nm}": 0.45})
    b = lambda z, a, d: ring(z, a, d, d, 12, 0.9)
    m.loft([b(4.38, 1.0, 0.9), b(4.38, 1.26, 1.14), b(4.85, 1.22, 1.1), b(4.85, 0.95, 0.85)], "bronze", H)
    flounce(m, [(4.6, 3.75, 1.2, 1.06, 0.36), (4.0, 3.05, 1.45, 1.24, 0.34), (3.35, 2.35, 1.6, 1.4, 0.4)], ["cloth"], "stone", pull=1.0, front=0.7)
    m.loft([[V((x * k, -1.1 - d, 4.62 + z * k)) for x, z in hexagon(0, 0, 0.36)] for k, d in ((1.0, 0.0), (1.0, 0.16), (0.7, 0.26))], "shell", H)


def tail(m, g):
    pts = [V(p) for p in _t]
    for k in range(6):
        a, b, nm = pts[k], pts[k + 1], f"Tail{k}"
        r = (0.86, 0.84, 0.78, 0.7, 0.62, 0.52)[k]
        d = b - a
        up = V((1, 0, 0))
        if k < 5:
            m.limb([a + d * 0.02, a + d * 0.2, a + d * 0.72, a + d * 0.98], [(r * 0.62, r * 0.6), (r, r * 0.95), (r * 0.94, r * 0.9), (r * 0.58, r * 0.55)], "shell", nm, up=up, n=8, rot=math.pi / 8)
            out = d.cross(V((1, 0, 0))).normalized()
            out = out if out.y > 0 or k > 3 and out.z > 0 else -out
            for s in (1, -1):
                m.lock(a + d * 0.35 + V((r * 0.75 * s, 0, 0)), a + d * 0.6 + V((r * 1.3 * s, 0, 0)), a + d * 0.8 + V((r * 1.55 * s, 0, 0)) + out * 0.2, 0.2, 0.16, "bronze", nm, out=out)
        else:
            m.limb([a, a + d * 0.35, a + d * 0.9], [(0.4, 0.4), (0.78, 0.72), (0.4, 0.4)], "shell", nm, up=up, n=8)
            m.lock(a + d * 0.8, b + V((0, -0.65, -0.1)), b + V((0, -0.95, -1.35)), 0.34, 0.36, "bronze", nm, out=(1, 0, 0), prof=(1, 0.85, 0.5))
            g.octa(b + V((0, -0.98, -1.62)), 0.18, 0.18, 0.3, "venom", nm)
            for s in (1, -1):
                g.octa(a + d * 0.42 + V((0.72 * s, 0, 0.05)), 0.14, 0.26, 0.26, "venom", nm)


def limbs(m):
    path = [(0.95, 0.0, 6.65), (1.45, 0.0, 6.68), (1.75, 0.05, 6.25), (1.92, 0.1, 5.85), (2.1, 0.15, 5.5), (2.08, 0.15, 5.6), (2.28, 0.05, 5.15), (2.4, -0.12, 4.8), (2.5, -0.28, 4.4), (2.54, -0.36, 4.15)]
    for s, nm in ((1, "L"), (-1, "R")):
        TH, SH, FO, FA, HA, FI, H = (f"{b}_{nm}" for b in ("Thigh", "Shin", "Foot", "Forearm", "Hand", "Fingers", "Hips"))
        H = "Hips"
        P = lambda *q: [mx(p, s) for p in q]
        arm(m, s, nm, path, [(0.5, 0.58), (0.62, 0.7), (0.58, 0.66), (0.48, 0.54), (0.44, 0.48), (0.44, 0.5), (0.56, 0.6), (0.54, 0.58), (0.44, 0.48), (0.38, 0.42)], "skin")
        for k, (z, y, x, r) in enumerate(((5.1, 0.0, 2.3, 0.74), (4.72, -0.16, 2.42, 0.72), (4.36, -0.3, 2.52, 0.66))):
            m.limb(P((x, y, z + 0.22), (x + 0.04, y - 0.04, z - 0.05), (x + 0.07, y - 0.1, z - 0.28)), [(r * 0.78, r * 0.84), (r, r * 1.06), (r * 0.82, r * 0.88)], "shell" if k != 1 else "bronze", FA, up=(0, -1, 0), n=8, rot=math.pi / 8)
        # the pincer: fixed finger on the hand, the other one works
        m.limb(P((2.58, -0.4, 4.2), (2.68, -0.62, 3.75), (2.72, -0.85, 3.25), (2.68, -1.0, 2.85)), [(0.45, 0.5), (0.78, 0.98), (0.8, 1.0), (0.5, 0.6)], "shell", HA, up=(0, -1, 0), n=8, rot=math.pi / 8)
        m.limb(P((2.78, -0.55, 3.1), (3.0, -0.45, 2.4), (2.95, -0.72, 1.7), (2.75, -1.25, 1.2)), [(0.44, 0.5), (0.42, 0.46), (0.32, 0.36), (0, 0)], "shell", HA, up=(0, -1, 0), n=6)
        m.limb(P((2.7, -1.35, 3.2), (2.78, -1.75, 2.6), (2.76, -1.72, 1.95), (2.7, -1.4, 1.35)), [(0.36, 0.4), (0.36, 0.38), (0.27, 0.3), (0, 0)], "bronze", [HA, FI, FI, FI], up=(1, 0, 0), n=6)
        # legs in segmented greaves, three clawed toes
        leg(m, s, nm, [(4.5, 0.5, 0.0, 0.5, 0.7, H), (3.4, 0.82, 0.02, 0.58, 0.64, {H: 0.3, TH: 0.7}), (2.55, 1.0, -0.1, 0.58, 0.64, {TH: 0.6, SH: 0.4}), (1.5, 1.06, 0.06, 0.6, 0.64, SH), (0.7, 1.1, 0.15, 0.46, 0.5, {SH: 0.6, FO: 0.4})], "skin")
        for z, r, c in ((2.2, 0.76, "bronze"), (1.72, 0.76, "shell"), (1.24, 0.7, "shell")):
            m.limb(P((1.05, 0.0, z + 0.26), (1.06, 0.02, z), (1.08, 0.08, z - 0.28)), [(r * 0.8, r * 0.86), (r, r * 1.06), (r * 0.84, r * 0.9)], c, SH, up=(0, -1, 0), n=8, rot=math.pi / 8)
        foot(m, s, nm, [(0.85, 1.12, 0.46, 0.55, 0.8), (0.2, 1.14, 0.58, 0.85, 0.8), (-0.45, 1.18, 0.64, 0.6, 0.85)], "shell", toes=tuple((((1.18 + x, -0.3), (1.2 + x * 1.2, -0.95), (1.22 + x * 1.5, y)), (0.24, 0.24, 0.06), (0.55, 0.42, 0.14)) for x, y in ((-0.42, -1.5), (0.0, -1.7), (0.42, -1.5))))


def build():
    m, g = Mesh(), Mesh()
    head(m)
    trunk(m, g)
    tail(m, g)
    limbs(m)
    return finish_build(m, g)
