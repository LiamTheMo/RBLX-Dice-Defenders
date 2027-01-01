"""R3E1 Bronze Ram: a cast bronze ram with a battering plate for a brow, green in the seams."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())

NAME, ID = "BronzeRam", "R3E1"
PORTRAIT = ((5.2, -16, 8.4), (0.0, -3.0, 7.0), 70)
HERO = ((15, -22, 9.5), (0, -0.4, 4.9), 56)
PAL = {"bronze": ("F0BC64", "D2963E", "9A6A2A", "694619"), "plate": ("C98A45", "A86D30", "784B20", "513214"), "verdi": ("6CC2A6", "4A9D85", "32705F", "214B40"), "horn": ("FFF0CE", "E6D0A2", "B29A6E", "7F6C4A"), "lapis": ("4F84E0", "3465BE", "244788", "183160"), "ink": "2A1A10", "eye": "FF9A3A"}
BONES = quad_bones(1.05, head=((0, -2.7, 7.2), (0, -4.5, 7.0)), jaw=((0, -3.6, 6.1), (0, -4.8, 5.6)))


def build():
    m, g = Mesh(), Mesh()
    B, C, H, J = "Hips", "Chest", "Head", "Jaw"
    barrel(m, [(3.9, 6.0, 0.6, 0.8, 0.8), (3.3, 5.9, 1.45, 1.45, 1.4), (2.0, 5.8, 1.75, 1.6, 1.6), (0.6, 5.8, 1.8, 1.65, 1.6), (-0.8, 5.9, 1.9, 1.85, 1.65), (-2.0, 6.1, 1.75, 1.95, 1.7), (-2.9, 6.6, 1.25, 1.4, 1.3), (-3.5, 6.9, 0.95, 1.0, 1.0)], "plate", [B, B, B, {B: 0.6, C: 0.4}, C, C, {C: 0.6, H: 0.4}, H], n=12)
    # overlapping back plates with green seams
    for i, (y, r, z) in enumerate(((2.9, 1.72, 5.85), (1.75, 1.95, 5.8), (0.55, 2.05, 5.8), (-0.65, 2.12, 5.95), (-1.8, 2.05, 6.15))):
        w = B if y > 0.6 else C
        q = lambda yy, k, dz=0.0: [V((r * k * math.sin(a), yy, z + dz + (r * k * 1.02) * math.cos(a))) for a in [lerp(-1.85, 1.85, j / 10) for j in range(11)]]
        inn = lambda yy, k: q(yy, k)[::-1]
        for yy0, yy1, k0, k1, col in ((y + 0.72, y - 0.62, 0.98, 1.1, "bronze"), (y - 0.56, y - 0.74, 1.13, 1.13, "verdi")):
            a, b = q(yy0, k0), q(yy1, k1)
            m.drape([a, b], lambda p, z=z: V((-p.x, 0, z - p.z)).normalized() * 0.16, lambda i_, k_: col, col, [w, w], closed=False)
        for s in (1, -1):
            m.octa(mx((r * 1.06 * math.sin(1.35), y - 0.1, z + r * 1.06 * math.cos(1.35)), s), 0.16, 0.16, 0.16, "verdi", w)
    # head: a wedge with a battering plate
    barrel(m, [(-2.9, 7.1, 0.95, 0.9, 1.0), (-3.6, 7.15, 1.05, 0.95, 1.05), (-4.3, 6.8, 0.92, 0.85, 0.85), (-5.0, 6.35, 0.68, 0.62, 0.55), (-5.4, 6.2, 0.5, 0.42, 0.4)], "bronze", H, n=10)
    barrel(m, [(-3.6, 6.0, 0.62, 0.28, 0.36), (-4.5, 5.75, 0.55, 0.26, 0.34), (-5.1, 5.66, 0.4, 0.18, 0.24)], "plate", J, n=8)
    pl = [(0.0, 8.35), (0.78, 8.05), (0.85, 7.3), (0.5, 6.85), (0.0, 6.7), (-0.5, 6.85), (-0.85, 7.3), (-0.78, 8.05)]
    at = lambda k, d: [V((x * k, -3.72 - d - (8.3 - (7.5 + (z - 7.5) * k)) * 0.62, 7.5 + (z - 7.5) * k)) for x, z in pl]
    m.loft([at(1.0, -0.1), at(1.05, 0.22), at(0.82, 0.38)], "verdi", H)
    m.loft([at(0.76, 0.3), at(0.74, 0.5), at(0.5, 0.6)], "bronze", H)
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        # spiral horns
        pts, sz = [], []
        for k in range(12):
            a = -0.35 + k * 0.52
            r = 1.5 * (1 - k / 15)
            pts.append((0.7 + 0.42 * min(k, 3) + 0.06 * max(0, k - 3), -3.75 + r * math.sin(a), 7.3 + r * math.cos(a)))
            sz.append((0.56 * (1 - k / 13), 0.52 * (1 - k / 13)))
        sz[-1] = (0, 0)
        m.limb(P(*pts), sz, "horn", H, up=(1, 0, 0), n=6)
        for k in (1, 4, 7):
            a, b = V(P(pts[k])[0]), V(P(pts[k + 1])[0])
            m.limb([a.lerp(b, 0.2), a.lerp(b, 0.6)], [(sz[k][0] * 1.16, sz[k][1] * 1.16)] * 2, "verdi", H, up=(1, 0, 0), n=6)
        g.octa(mx((0.93, -4.2, 6.98), s), 0.16, 0.26, 0.14, "eye", H)
        m.octa(mx((0.26, -5.45, 6.28), s), 0.13, 0.1, 0.1, "ink", H)
        m.lock(mx((0.95, -3.5, 7.0), s), mx((1.5, -3.6, 6.8), s), mx((1.9, -3.9, 6.3), s), 0.28, 0.14, "plate", H, out=(0, -1, 0.2))
    # a lapis blanket strap round the chest and a stub tail
    m.lock((0, 3.85, 6.5), (0, 4.6, 6.3), (0, 4.9, 5.2), 0.4, 0.34, "plate", ["Hips", "Tail", "Tail", "Tail"], out=(0, 0.5, 1))
    r = lambda y, a: [V((a * math.sin(math.tau * k / 12), y, 6.15 + a * 1.06 * math.cos(math.tau * k / 12))) for k in range(12)]
    m.loft([r(-2.35, 1.55), r(-2.35, 2.0), r(-2.85, 1.86), r(-2.85, 1.45)], "lapis", C)
    hooves(m, 1.05, "plate", "bronze", "verdi", 1.0)
    return finish_build(m, g)
