"""RB7 the Bull of Heaven: a lapis bull with a night sky on its hide, gold horns and hooves, dragging broken chains."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "HeavenBull", "RB7"
PORTRAIT = ((5.2, -16, 8.6), (0.0, -3.0, 7.2), 74)
HERO = ((15, -22, 9.5), (0, -0.4, 4.9), 56)
PAL = {"hide": ("4A78D8", "315BB8", "22418A", "172C62"), "night": ("2C3E86", "20306C", "17234F", "101839"), "gold": ("FFD66B", "F0B23A", "BD8226", "865A18"), "curl": ("20295E", "181F4A", "111637", "0B0E26"),
       "muzzle": ("B9C8EE", "95A8DB", "6E81B6", "50608D"), "ink": "0B0F26", "tooth": "FFF7E4", "eye": "FF6A3A", "star": "9BE8FF"}
BONES = quad_bones(1.12, head=((0, -2.7, 7.2), (0, -4.6, 7.0)), jaw=((0, -3.6, 6.1), (0, -5.0, 5.4)))


def body(m, g):
    B, C = "Hips", "Chest"
    skin = barrel(m, [(3.95, 5.8, 0.5, 0.7, 0.7), (3.4, 5.7, 1.35, 1.35, 1.35), (2.2, 5.6, 1.75, 1.55, 1.6), (0.7, 5.6, 1.85, 1.6, 1.65), (-0.7, 5.8, 2.05, 2.2, 1.75), (-1.9, 6.1, 2.1, 2.45, 1.9), (-2.9, 6.6, 1.6, 1.8, 1.6), (-3.5, 6.8, 1.1, 1.2, 1.2)], "hide", [B, B, B, {B: 0.6, C: 0.4}, C, C, {C: 0.6, "Head": 0.4}, "Head"], n=12)
    # constellations on both flanks and across the hump
    for s in (1, -1):
        kw = dict(view=(s, 0, 0.35), at=(0, 0, 6))
        d = s  # x of the outline runs to -Y on his left side
        pts = [(-2.4, -0.1, 0.34, B), (-1.2, 0.75, 0.24, B), (-0.2, -0.45, 0.3, B), (0.9, 0.6, 0.42, C), (1.75, -0.2, 0.26, C), (0.25, 1.05, 0.18, C)]
        for a, b in zip(pts, pts[1:5]):
            m.decal(skin, [(x * d, y) for x, y in band([a[:2], b[:2]], 0.035)][::d], 0.03, "star2", b[3], **kw)
        for x, y, r, bone in pts:
            g_star = [(x * d + r * (1 if k % 2 == 0 else 0.4) * math.cos(math.pi / 2 + math.pi * k / 4), y + r * (1 if k % 2 == 0 else 0.4) * math.sin(math.pi / 2 + math.pi * k / 4)) for k in range(8)]
            m.decal(skin, g_star, 0.06, "star2", bone, **kw)
    # mane: rows of tight curls over the hump and down the chest
    for i, (y, z, r) in enumerate(((-0.6, 7.95, 0.62), (-1.35, 8.3, 0.7), (-2.1, 8.25, 0.72), (-2.75, 8.0, 0.66))):
        for x in (-1.15, -0.4, 0.4, 1.15):
            zz = z - 0.35 * x * x
            flesh(m, [(x, y + 0.1, zz - 0.3), (x * 1.05, y - 0.05, zz + 0.12), (x * 1.12, y - 0.45, zz + 0.02), (x * 1.1, y - 0.6, zz - 0.35)], [(r * 0.5, r * 0.5), (r * 0.58, r * 0.55), (r * 0.42, r * 0.42), (0, 0)], "curl", C, n=5)
    for i, (y, z) in enumerate(((-3.35, 5.8), (-2.95, 5.1), (-2.35, 4.6))):
        for x in (-0.8, 0, 0.8):
            flesh(m, [(x, y + 0.5, z + 0.4), (x, y - 0.05, z), (x * 0.9, y + 0.1, z - 0.75)], [(0.42, 0.42), (0.44, 0.42), (0, 0)], "curl", C, n=5)
    # collar and broken chain
    r = lambda y, a, z: [V((a * 1.0 * math.sin(math.tau * k / 12), y - 0.35 * math.cos(math.tau * k / 12), z + a * 1.1 * math.cos(math.tau * k / 12))) for k in range(12)]
    m.loft([r(-2.95, 1.7, 6.55), r(-3.0, 1.98, 6.55), r(-3.4, 1.86, 6.6), r(-3.4, 1.55, 6.6)], "gold", C)
    for s in (1, -1):
        links(m, [mx((1.9 + 0.12 * k, -3.05 + 0.08 * k, 5.95 - 0.52 * k), s) for k in range(5)], "gold", C, 0.4)
    m.limb([(0, 3.7, 6.3), (0, 4.4, 5.6), (0, 4.75, 4.5), (0, 4.85, 3.5)], [(0.3, 0.3), (0.24, 0.24), (0.2, 0.2), (0.18, 0.18)], "hide", ["Hips", "Tail", "Tail", "TailB"], n=5)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        m.lock((0.1 * math.cos(a), 4.85 + 0.1 * math.sin(a), 3.6), (0.6 * math.cos(a), 4.9 + 0.6 * math.sin(a), 2.9), (0.15 * math.cos(a), 4.95 + 0.2 * math.sin(a), 1.9), 0.32, 0.2, "curl", "TailB", out=(math.cos(a), math.sin(a), 0))


def links(m, pts, color, bone, r=0.34):
    """Heavy chain links hung through the points, turned a quarter against each other."""
    for i, p in enumerate(pts):
        u, v = (V((1, 0, 0)), V((0, 0, 1))) if i % 2 else (V((0, 1, 0)), V((0, 0, 1)))
        p, n = V(p), u.cross(v)
        ringp = lambda q, d: [p + u * (q * 0.72 * math.cos(math.tau * k / 6)) + v * (q * 1.2 * math.sin(math.tau * k / 6)) + n * d for k in range(6)]
        sec = [ringp(r, 0.11), ringp(r, -0.11), ringp(r * 0.55, -0.11), ringp(r * 0.55, 0.11)]
        ids = [m.verts(q, bone) for q in sec]
        for a in range(4):
            b = (a + 1) % 4
            for k in range(6):
                j = (k + 1) % 6
                m.face((ids[a][k], ids[a][j], ids[b][j], ids[b][k]), color)


def head(m, g):
    H, J = "Head", "Jaw"
    skin = barrel(m, [(-2.9, 7.2, 1.0, 1.0, 1.1), (-3.6, 7.25, 1.16, 1.02, 1.1), (-4.3, 7.0, 1.02, 0.86, 0.9), (-5.0, 6.6, 0.74, 0.62, 0.6), (-5.55, 6.35, 0.78, 0.56, 0.5), (-5.8, 6.3, 0.56, 0.38, 0.36)], "hide", H, n=10)
    barrel(m, [(-4.95, 6.55, 0.8, 0.68, 0.6), (-5.6, 6.32, 0.86, 0.62, 0.52), (-5.92, 6.28, 0.6, 0.4, 0.34)], "muzzle", H, n=8)
    barrel(m, [(-3.6, 6.1, 0.7, 0.3, 0.4), (-4.6, 5.85, 0.62, 0.28, 0.4), (-5.4, 5.7, 0.55, 0.22, 0.34), (-5.65, 5.72, 0.36, 0.14, 0.2)], "hide", J, n=8)
    for s in (1, -1):
        P = lambda *q: [mx(p, s) for p in q]
        # brow, eye, nostril, ear
        m.loft([P((0.45, -4.55, 7.72), (0.95, -4.2, 7.85), (1.12, -3.85, 7.75), (0.75, -4.3, 7.5)), P((0.42, -4.85, 7.55), (1.0, -4.5, 7.68), (1.24, -4.0, 7.62), (0.8, -4.55, 7.32))], "night", H)
        g.octa(mx((0.92, -4.42, 7.2), s), 0.2, 0.26, 0.15, "eye", H)
        m.octa(mx((0.36, -5.92, 6.42), s), 0.16, 0.12, 0.13, "ink", H)
        m.lock(mx((1.05, -3.4, 7.3), s), mx((1.8, -3.3, 7.35), s), mx((2.45, -3.45, 6.85), s), 0.36, 0.2, "hide", H, out=(0, -1, 0.2))
        # gold horns, ringed at the root
        horn = P((0.75, -3.45, 8.0), (1.55, -3.4, 8.35), (2.3, -3.5, 8.7), (2.65, -3.8, 9.35), (2.4, -4.2, 10.1))
        m.limb(horn, [(0.52, 0.52), (0.48, 0.48), (0.4, 0.4), (0.27, 0.27), (0, 0)], "gold", H, up=(0, -1, 0), n=7)
        m.limb([horn[0].lerp(horn[1], 0.25), horn[0].lerp(horn[1], 0.55)], [(0.62, 0.62), (0.6, 0.6)], "night", H, up=(0, -1, 0), n=7)
        for x in (0.2, 0.48):
            m.octa(mx((x, -5.62, 5.98), s), 0.13, 0.1, 0.16, "tooth", J)
    # forelock and the star between the horns
    for x, d in ((-0.5, 0.35), (0.0, 0.0), (0.5, 0.35)):
        m.lock((x * 0.7, -3.4, 8.2), (x, -4.2, 8.35), (x * 1.1, -4.75 + d, 7.45), 0.34, 0.24, "curl", H, out=(0, -0.7, 0.7))
    g.loft([[V((q[0], -3.3 - y, q[1])) for q in star(0, 9.35, 0.62 * k, 8, 0.45)] for y, k in ((-0.12, 0.7), (0.0, 1.0), (0.12, 0.7))], "star", H)
    # nose ring
    ringp = lambda q, d: [V((q * math.sin(a), -5.95 + d, 5.86 + q * math.cos(a))) for a in [math.tau * k / 8 for k in range(8)]]
    sec = [m.verts(ringp(q, d), H) for q, d in ((0.36, 0.06), (0.36, -0.06), (0.24, -0.06), (0.24, 0.06))]
    for a in range(4):
        for k in range(8):
            j, b = (k + 1) % 8, (a + 1) % 4
            m.face((sec[a][k], sec[a][j], sec[b][j], sec[b][k]), "gold")


PAL["star2"] = "BFEFFF"


def build():
    m, g = Mesh(), Mesh()
    body(m, g)
    head(m, g)
    hooves(m, 1.12, "hide", "gold", "night", 1.05)
    return finish_build(m, g)
