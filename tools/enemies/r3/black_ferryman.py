"""RB8 the Black Ferryman: a tall figure under a reed hat, a cape of river reeds, a long pole with a lamp the water put out and lit again."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "BlackFerryman", "RB8"
PORTRAIT = ((3.0, -13, 7.6), (-0.3, -0.1, 7.9), 62)
HERO = ((9, -20, 7.0), (-0.3, 0, 5.0), 56)
PAL = {"robe": ("2F4A4C", "22383A", "172829", "0E1A1B"), "reed": ("A7A05E", "857E45", "5E5A31", "3E3B21"), "straw": ("D2BC7A", "B09A5A", "7F6E40", "554A2C"), "wrap": ("C9D2C4", "A6B1A4", "7A857B", "535C55"), "skin": ("6D8F88", "54746E", "3B534F", "273937"),
       "wood": ("6E5240", "553E30", "3B2B22", "271C17"), "iron": ("5B6B72", "44525A", "2F3A41", "1F272C"), "void": "070C0D", "eye": "63FFC9", "lamp": "7DFFD6", "trim": ("5AA692", "438574", "2F6054", "1F423A")}
_x = {"SashA": ("Hips", (0, -1.0, 4.9), (0, -1.3, 2.4)), "Coat_L": ("Hips", (0.95, 0, 4.9), (1.7, 0, 1.6)), "Coat_R": ("Hips", (-0.95, 0, 4.9), (-1.7, 0, 1.6)), "CoatB": ("Hips", (0, 0.9, 4.9), (0, 1.8, 1.4)),
      "Cape": ("Chest", (0, 0.8, 7.1), (0, 1.3, 5.2)), "CapeB": ("Cape", (0, 1.3, 5.2), (0, 1.7, 3.2)), "Lamp": ("Hand_R", (-1.35, -1.18, 9.75), (-1.35, -1.18, 8.6)),
      "UpperArm_R": ("Chest", (-1.15, 0.0, 6.65), (-1.75, 0.3, 5.7)), "Forearm_R": ("UpperArm_R", (-1.75, 0.3, 5.7), (-2.15, -0.7, 5.6)), "Hand_R": ("Forearm_R", (-2.15, -0.7, 5.6), (-2.2, -1.3, 5.6)), "Fingers_R": ("Hand_R", (-2.2, -1.3, 5.6), (-1.9, -1.4, 5.6))}
_h = human((0, 0.0, 4.5), (0, 0.0, 6.0), (0, -0.15, 7.1), (0, -0.4, 9.0), (1.15, 0.0, 6.65), (1.65, 0.1, 5.5), (1.95, -0.15, 4.2), (2.05, -0.2, 3.4), (1.8, -0.2, 2.9),
           (0.5, 0.0, 4.2), (0.72, -0.05, 2.3), (0.78, 0.1, 0.7), (0.84, -0.95, 0.25), spine=(0, 0.0, 5.2), extra={k: v for k, v in _x.items() if k in ("UpperArm_R", "Forearm_R", "Hand_R", "Fingers_R")})
BONES = {**_h, **{k: v for k, v in _x.items() if k not in _h}}
POLE = (-2.22, -1.2)


def head(m, g):
    H = "Head"
    m.limb([(0, 0.0, 6.7), (0, -0.1, 7.4)], [(0.5, 0.5), (0.46, 0.46)], "void", ["Chest", H], n=8)
    # hood with an empty face
    arc = lambda y, h: [(x, y + dy, z) for x, z, dy in h] + [(-x, y + dy, z) for x, z, dy in h[-1:0:-1]]
    m.loft([arc(-1.05, [(0, 8.7, 0), (0.5, 8.62, 0), (0.86, 8.25, 0), (0.86, 7.6, 0.05), (0.55, 7.0, 0.15)]), arc(-1.02, [(0, 8.9, 0), (0.6, 8.8, 0), (1.05, 8.35, 0), (1.06, 7.55, 0.05), (0.75, 6.85, 0.15)]),
            arc(-0.1, [(0, 9.1, 0), (0.7, 8.95, 0), (1.18, 8.4, 0), (1.2, 7.5, 0), (1.0, 6.75, 0)]), arc(0.75, [(0, 8.8, 0), (0.6, 8.65, 0), (0.95, 8.2, 0), (0.95, 7.5, 0), (0.85, 6.8, 0)])], "robe", H)
    m.loft([arc(-1.09, [(0, 8.5, 0), (0.42, 8.42, 0), (0.72, 8.12, 0), (0.72, 7.62, 0), (0.46, 7.16, 0)]), arc(-0.9, [(0, 8.5, 0), (0.42, 8.42, 0), (0.72, 8.12, 0), (0.72, 7.62, 0), (0.46, 7.16, 0)])], "void", H)
    for s in (1, -1):
        g.loft([[mx(p, s) for p in q] for q in ([(0.12, -1.06, 7.66), (0.6, -1.06, 7.86), (0.54, -1.06, 7.56), (0.22, -1.06, 7.48)], [(0.15, -1.16, 7.65), (0.56, -1.16, 7.8), (0.51, -1.16, 7.58), (0.24, -1.16, 7.52)])], "eye", H)
    # the hat: wide, bent, ribbed, with torn reed ends
    n = 14
    dip = lambda k, q: 0.16 * math.sin(math.tau * k / n * 2 + 0.7) * q
    rg = lambda r, z, q, off=0.0: [V(((r + 0.1 * q * (k % 2)) * math.sin(math.tau * (k + off) / n), -0.2 - (r + 0.1 * q * (k % 2)) * math.cos(math.tau * (k + off) / n), z + dip(k, q) + 0.13 * r * math.cos(math.tau * (k + off) / n))) for k in range(n)]
    m.loft([rg(1.0, 8.55, 0), rg(2.4, 8.12, 1), rg(2.52, 8.2, 1), rg(1.3, 9.05, 0.3), rg(0.55, 9.75, 0), rg(0.12, 10.15, 0)], "straw", H, colors=lambda i, k: "straw" if (k + (i > 3)) % 2 else "reed")
    m.loft([rg(1.34, 8.98, 0.3), rg(1.44, 9.0, 0.3), rg(1.18, 9.28, 0.2), rg(1.05, 9.26, 0.2)], "trim", H)
    for k in range(9):
        a = math.tau * k / 9 + 0.35
        p = V((2.42 * math.sin(a), -0.2 - 2.42 * math.cos(a), 8.14 + 0.31 * math.cos(a)))
        o = V((math.sin(a), -math.cos(a), 0))
        m.lock(p, p + o * 0.3 - V((0, 0, 0.12)), p + o * 0.42 - V((0, 0, 0.6)), 0.13, 0.07, "reed", H, out=o)


def trunk(m):
    C, S, H = "Chest", "Spine", "Hips"
    rg = lambda z, a, d: ring(z, a, d, d, 12, 0.88)
    m.loft([rg(7.0, 0.6, 0.55), rg(6.72, 1.05, 0.75), rg(6.0, 1.06, 0.88), rg(5.2, 0.92, 0.82), rg(4.5, 1.0, 0.9)], "robe", [C, C, C, S, H])
    m.loft([rg(4.75, 0.95, 0.85), rg(4.7, 1.12, 1.02), rg(5.3, 1.05, 0.96), rg(5.3, 0.85, 0.8)], "wrap", {H: 0.6, S: 0.4})
    for s, nm in ((1, "L"), (-1, "R")):
        X, T, SH = f"Coat_{nm}", f"Thigh_{nm}", f"Shin_{nm}"

        def w(i, a):
            back = smooth((a - 1.9) / 0.9)
            k = (0.0, 0.5, 0.9, 1.0, 1.0)[i]
            q = {H: 1 - k + 1e-3, X: k * (1 - back) * 0.5 + 1e-3, "CoatB": k * back * 0.6 + 1e-3, T: k * 0.5 * (1 - 0.6 * (i > 2)), SH: k * 0.3 * (i > 2)}
            return dict(sorted(q.items(), key=lambda e: -e[1])[:4])  # Roblox: four bones a vertex
        hem = lambda a: 0.75 + 0.5 * abs(((a * 1.9) % 1) - 0.5) * 2
        around_body(m, s, [(4.8, 1.0, 0.9, 0.0), (3.6, 1.2, 1.12, 0.0), (2.2, 1.42, 1.36, 0.05), (lambda a: hem(a) + 0.45, 1.6, 1.52, 0.1), (hem, 1.68, 1.6, 0.1)], [0.0, 0.05, 0.12, 0.16, 0.18], math.pi, [k / 9 for k in range(10)], 0.1, lambda i, k: "trim" if i == 3 else "robe", "robe", w)
    off = lambda p: V((0, 0.08, 0))
    m.drape([[(-0.3, -1.08, 4.75), (0.3, -1.08, 4.75)], [(-0.36, -1.36, 3.3), (0.36, -1.36, 3.3)], [(-0.4, -1.55, 1.9), (0.1, -1.55, 1.6)]], off, lambda i, k: "wrap", "wrap", [H, {H: 0.4, "SashA": 0.6}, "SashA"], closed=False)
    # cape of reeds in three layers, round the shoulders and down the back
    for i, (z, r, L, bone) in enumerate(((6.95, 0.75, 1.7, C), (6.5, 1.25, 1.9, C), (5.7, 1.35, 2.3, "Cape"))):
        n = 16
        for k in range(n):
            a = math.tau * (k + 0.5 * (i % 2)) / n
            front = math.cos(a)
            if front > (0.86 if i == 0 else 0.55 if i == 1 else -0.1):
                continue
            o = V((math.sin(a), -math.cos(a), 0))
            p = V((r * math.sin(a), -r * 0.86 * math.cos(a), z + 0.06 * (k % 2)))
            flare = 0.75 if i < 2 else 0.5
            b = bone if front > -0.2 or i == 0 else "Cape"
            m.lock(p, p + o * flare * 0.9 - V((0, 0, L * 0.35)), p + o * flare * (1.05 + 0.1 * (k % 2)) - V((0, 0, L * (1 + 0.12 * (k % 3)))), 0.3, 0.12, "reed" if (k + i) % 3 else "straw", [b, b, b if i < 2 else "CapeB", b if i < 2 else "CapeB"], out=o, prof=(0.8, 1.0, 0.85))


def limbs(m):
    C = "Chest"
    for s, nm, path in ((1, "L", [(0.8, 0.0, 6.7), (1.15, 0.0, 6.65), (1.45, 0.06, 6.05), (1.65, 0.1, 5.5), (1.82, 0.0, 4.95), (1.95, -0.1, 4.3)]), (-1, "R", [(0.8, 0.0, 6.7), (1.15, 0.02, 6.65), (1.5, 0.2, 6.1), (1.74, 0.26, 5.75), (1.94, -0.2, 5.65), (2.12, -0.65, 5.6)])):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        up = (0, -1, 0) if s > 0 else [(0, -1, 0)] * 3 + [(0, -0.7, 0.7), (0, 0, 1), (0, 0, 1)]
        m.limb(P(*path), [(0.42, 0.46), (0.5, 0.56), (0.5, 0.54), (0.5, 0.54), (0.6, 0.64), (0.74, 0.8)], "robe", [C, {C: 0.4, UA: 0.6}, UA, {UA: 0.5, FA: 0.5}, FA, FA], up=up, n=8, rot=math.pi / 8)
        m.limb(P(*path[4:]) if s < 0 else P((1.93, -0.08, 4.42), (1.95, -0.1, 4.24)), [(0.62, 0.66), (0.8, 0.86)] if s < 0 else [(0.78, 0.84), (0.8, 0.86)], "trim", FA, up=(0, -1, 0) if s > 0 else (0, 0, 1), n=8, rot=math.pi / 8)
        if s > 0:
            fist(m, 1, "L", (1.98, -0.14, 4.2), 1.1, "wrap", "skin")
        else:
            grip(m, -1, "R", (2.22, -1.2, 5.6), 1.0, "wrap")
        leg(m, s, nm, [(1.8, 0.74, 0.04, 0.28, 0.3, SH), (1.3, 0.76, 0.05, 0.42, 0.46, SH), (0.6, 0.78, 0.1, 0.36, 0.4, {SH: 0.6, FO: 0.4})], "wrap", 7)
        foot(m, s, nm, [(0.8, 0.8, 0.4, 0.45, 0.8), (0.15, 0.82, 0.48, 0.7, 0.8), (-0.6, 0.86, 0.54, 0.46, 0.85)], "skin", toes=tuple((((0.86 + x, -0.45), (0.87 + x * 1.05, -0.85), (0.88 + x * 1.1, y)), (0.17, 0.17, 0.15), (0.44, 0.36, 0.25)) for x, y in ((-0.33, -1.2), (0.0, -1.28), (0.33, -1.15))))


def pole(m, g):
    G, (x, y) = "Hand_R", POLE
    m.limb([(x, y, 0.05), (x - 0.03, y, 3.0), (x + 0.03, y, 6.0), (x, y, 9.2), (x + 0.12, y, 10.1)], [(0.2, 0.2), (0.18, 0.18), (0.18, 0.18), (0.17, 0.17), (0.17, 0.17)], "wood", G, up=(0, -1, 0), n=6)
    m.limb([(x + 0.08, y, 9.85), (x + 0.45, y, 10.35), (x + 0.85, y, 10.3), (x + 0.9, y, 9.95)], [(0.16, 0.16), (0.15, 0.15), (0.13, 0.13), (0.08, 0.08)], "iron", G, up=(0, -1, 0), n=5)
    for q in (0.5, 6.9, 8.9):
        m.limb([(x, y, q), (x, y, q + 0.28)], [(0.27, 0.27), (0.27, 0.27)], "iron", G, up=(0, -1, 0), n=6)
    m.limb([(x, y, 0.35), (x, y, -0.0)], [(0.24, 0.24), (0.1, 0.1)], "iron", G, up=(0, -1, 0), n=6)
    L, c = "Lamp", (x + 0.9, y)
    q = lambda r, z: [(c[0] + r * math.cos(math.tau * k / 6), c[1] + r * math.sin(math.tau * k / 6), z) for k in range(6)]
    m.loft([q(0.05, 10.0), q(0.12, 9.75), q(0.5, 9.45), q(0.5, 9.35)], "iron", L)
    m.loft([q(0.5, 8.55), q(0.5, 8.42), q(0.2, 8.2)], "iron", L)
    for k in range(6):
        a = math.tau * k / 6
        p = V((c[0] + 0.44 * math.cos(a), c[1] + 0.44 * math.sin(a), 8.5))
        m.limb([p, p + V((0, 0, 0.9))], [(0.05, 0.05), (0.05, 0.05)], "iron", L, n=4)
    g.octa((c[0], c[1], 8.95), 0.3, 0.3, 0.4, "lamp", L)


def build():
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m)
    limbs(m)
    pole(m, g)
    return finish_build(m, g)
