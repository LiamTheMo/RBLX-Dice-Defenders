"""W3E2 Satellite Maw, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3E2_SatelliteMaw.png.
10 units tall with the dish, front -Y, feet at Z 0 (23.7 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "SatelliteMaw"
PAL = {
    "blue": "3D3BB4", "blue2": "2F2C93", "blue3": "242070", "navy": "28224F", "navy2": "1D183C", "lilac": "AC8AE0", "lilac2": "8D6CC8", "lilac3": "6C50A4",
    "brown": "C07E43", "brown2": "985C2C", "brown3": "74431E", "tooth": "EFE7D6", "tooth2": "C9BEA9", "claw": "CDEB7E", "claw2": "9FC04F", "glow": "B4F22A",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.1, 2.8), (0, 0.1, 3.8)),
    "Chest": ("Hips", (0, 0.1, 3.8), (0, 0.1, 6.6)),
    "Head": ("Chest", (0, -0.9, 6.6), (0, -1.0, 8.5)),
    "Dish": ("Head", (0, -1.0, 8.5), (-0.6, -0.5, 9.6)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (2.4 * _s, 0.1, 6.9), (4.15 * _s, 0.15, 5.25)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (4.15 * _s, 0.15, 5.25), (4.8 * _s, -0.5, 3.5)),
        f"Hand_{_n}": (f"Forearm_{_n}", (4.8 * _s, -0.5, 3.5), (4.9 * _s, -0.95, 2.3)),
        f"LowArm_{_n}": ("Chest", (2.35 * _s, -1.0, 4.65), (2.85 * _s, -1.5, 3.4)),
        f"Thigh_{_n}": ("Hips", (1.4 * _s, 0, 2.75), (1.75 * _s, -0.2, 1.7)),
        f"Shin_{_n}": (f"Thigh_{_n}", (1.75 * _s, -0.2, 1.7), (1.95 * _s, 0.05, 0.75)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.95 * _s, 0.05, 0.75), (2.15 * _s, -1.4, 0.3)),
    })


def trunk(m, g):
    C, H = "Chest", "Hips"
    f0 = len(m.f)
    rows = [(1.45, 0.75, 0.75, 0.8), (2.1, 1.75, 1.7, 1.7), (3.1, 2.45, 2.55, 2.5), (4.2, 2.65, 2.95, 2.8), (5.4, 2.45, 2.75, 2.7), (6.5, 2.0, 2.2, 2.2), (7.3, 1.3, 1.4, 1.5)]
    w = [H, H, {H: 0.6, C: 0.4}, {H: 0.2, C: 0.8}, C, C, C]
    m.loft([ring(z, rx, f, b, 12, 0.92, 0, 0.05) for z, rx, f, b in rows], "blue3", w, colors=lambda i, k: "blue3" if i == 0 else "blue2" if i == 1 or 3 <= k <= 8 else "blue")
    skin = m.surface(f0)
    for x0, x1, z0, z1, d in ((1.36, 0.72, 4.72, 5.82, 0.2), (1.02, 0.5, 3.6, 4.42, 0.14), (0.7, 0.32, 2.62, 3.28, 0.1)):  # lit belly plates
        g.decal(skin, [(-x1, z0 + 0.06), (0, z0 - d * 0.6), (x1, z0 + 0.06), (x0, z1 - d), (x0 * 0.98, z1), (0, z1 - d * 0.5), (-x0 * 0.98, z1), (-x0, z1 - d)], 0.12, "glow", C if z0 > 3 else H, sink=0.05)


def head(m, g):
    f0 = len(m.f)
    rows = [(6.3, 1.0, 1.1, 0.9), (6.62, 1.5, 1.62, 1.1), (7.0, 1.55, 1.62, 1.2), (7.8, 1.45, 1.42, 1.2), (8.5, 1.12, 1.05, 1.0), (8.72, 0.8, 0.75, 0.8)]
    m.loft([ring(z, rx, f, b, 10, 0.85, 0, -1.1) for z, rx, f, b in rows], "navy2", "Head", colors=lambda i, k: "blue" if i < 1 else "blue2" if i == 1 else "navy" if k in (0, 9, 1, 8) else "navy2")
    skin = m.surface(f0)
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        g.decal(skin, side([(0.26, 7.72), (0.5, 7.52), (0.92, 7.54), (1.24, 7.82), (0.84, 7.92), (0.5, 7.94)]), 0.09, "glow", "Head")
    g.decal(skin, [(0, 8.0), (0.34, 8.16), (0.38, 8.28), (0, 8.46), (-0.38, 8.28), (-0.34, 8.16)], 0.09, "glow", "Head")
    m.decal(skin, [(-1.2, 6.86), (0, 6.76), (1.2, 6.86), (1.22, 6.98), (0, 6.9), (-1.22, 6.98)], 0.07, "navy2", "Head")
    for x, h, z in ((-0.98, 0.5, 6.84), (-0.36, 0.56, 6.78), (0.36, 0.56, 6.78), (0.98, 0.5, 6.84)):
        y = -2.62 + 0.24 * x * x
        q = lambda zz, hx, yy: [(x - hx, yy, zz), (x + hx, yy, zz), (x + hx, yy + 0.4, zz), (x - hx, yy + 0.4, zz)]
        m.loft([q(z, 0.24, y - 0.12), q(z + h, 0.19, y - 0.06)], "tooth", "Head", colors=lambda i, k: "tooth" if k == 0 else "tooth2")
    # the dish: a leaf-shaped bowl worn like a hat, its point up and back over his right shoulder
    low, tip = V((1.62, -2.6, 8.55)), V((-1.85, 0.75, 10.12))
    e1 = (tip - low).normalized()
    n = (V((0.0, -0.32, 1)) - e1 * V((0.0, -0.32, 1)).dot(e1)).normalized()
    e2, o = n.cross(e1), (low + tip) / 2
    L = (tip - low).length / 2
    out = [(-1.0, 0.5), (-0.72, 1.22), (-0.15, 1.62), (0.42, 1.18), (1.0, 0.0), (0.42, -1.18), (-0.15, -1.62), (-0.72, -1.22), (-1.0, -0.5)]
    lay = lambda k, h, dx=0.0: [o + e1 * ((a * k + dx) * L) + e2 * (b * k) + n * h for a, b in out]
    m.loft([lay(0.45, -0.62, -0.05), lay(0.94, -0.12), lay(1.0, 0.06), lay(0.93, 0.18), lay(0.56, 0.02, -0.08), lay(0.46, -0.1, -0.08)], "brown2", "Dish",
           colors=lambda i, k: ("brown3", "brown2", "brown", "brown", "brown3")[i])


def mantle(m):
    C = "Chest"
    off = lambda p: V((-p.x * 0.05, -p.y * 0.05, -0.26))
    whole = lambda half: [V(p) for p in half] + [V((-x, y, z)) for x, y, z in reversed(half[:-1])]
    def wt(pts, share):
        return [{C: 1 - share, ("UpperArm_L" if p.x > 0 else "UpperArm_R"): share} if abs(p.x) > 2.6 else C for p in pts]
    # under layer: long jagged tips over the arms and one point down the back
    neck = whole([(1.1, -2.1, 7.05), (1.9, -1.6, 7.6), (2.3, -0.9, 7.95), (2.5, 0.0, 8.05), (2.3, 0.9, 8.05), (1.4, 1.6, 8.05), (0, 1.9, 8.0)])
    hem = whole([(1.0, -2.75, 6.2), (2.6, -2.5, 5.95), (3.5, -1.45, 6.45), (4.95, 0.0, 5.75), (3.9, 1.6, 6.25), (2.6, 3.05, 5.6), (0, 3.5, 4.7)])
    mid = [a.lerp(b, 0.55) + V((a.x * 0.12, 0.1, 0.42)) for a, b in zip(neck, hem)]
    m.drape([neck, mid, hem], off, lambda i, k: "lilac2", "lilac3", [C, wt(mid, 0.2), wt(hem, 0.4)], closed=False)
    # upper layer: two lapels meeting low on the chest, a notched collar behind
    neck = whole([(0.95, -2.0, 7.35), (1.45, -1.5, 8.2), (1.6, -0.7, 8.75), (1.75, 0.0, 8.95), (1.65, 0.7, 9.0), (1.0, 1.1, 9.05), (0, 1.0, 8.5)])
    hem = whole([(0.72, -3.12, 6.05), (2.35, -2.7, 6.7), (3.1, -1.5, 7.35), (4.45, 0.0, 6.7), (3.2, 1.65, 7.2), (2.1, 2.95, 6.65), (0, 3.45, 5.8)])
    mid = [a.lerp(b, 0.45) + V((a.x * 0.16, 0.12, 0.5)) for a, b in zip(neck, hem)]
    mid[0], mid[-1] = V((1.0, -2.75, 6.95)), V((-1.0, -2.75, 6.95))
    m.drape([neck, mid, hem], off, lambda i, k: "lilac", "lilac3", [C, wt(mid, 0.15), wt(hem, 0.35)], closed=False)
    m.loft([ring(8.1, 1.55, 0.3, 1.0, 8, 0.9, 0, 0.1), ring(8.7, 1.25, 0.2, 0.85, 8, 0.9, 0, 0.1)], "lilac3", C)  # fills the collar


def limbs(m):
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, LA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "LowArm", "Thigh", "Shin", "Foot"))
        two = lambda a, b, front=(0, 1, 2): (lambda i, k: a if k in front else b)
        up = (0, -1, 0)
        m.limb(P((1.9, 0.1, 6.9), (2.9, 0.12, 6.45), (3.7, 0.14, 5.75), (4.2, 0.1, 5.1), (4.45, -0.1, 4.6)), [(0.8, 0.95), (0.95, 1.05), (0.88, 0.95), (0.8, 0.85), (0.7, 0.75)], "navy", [{"Chest": 0.5, UA: 0.5}, UA, UA, {UA: 0.5, FA: 0.5}, FA], up=up, n=7, colors=two("navy", "navy2", (0, 1, 2)))
        m.limb(P((4.1, 0.1, 5.52), (4.25, 0.05, 5.35), (4.62, -0.22, 4.4), (4.72, -0.35, 3.95)), [(0.72, 0.76), (0.94, 1.0), (1.12, 1.16), (0.94, 0.98)], "lilac", FA, up=up, n=7, colors=lambda i, k: "lilac3" if i == 2 else "lilac" if k in (0, 1, 2) else "lilac2")
        m.limb(P((4.68, -0.3, 4.25), (4.78, -0.42, 3.75), (4.86, -0.62, 3.05), (4.86, -0.7, 2.9)), [(0.9, 0.92), (1.12, 1.12), (0.98, 1.02), (0.7, 0.75)], "blue", {FA: 0.4, HA: 0.6}, up=up, n=7, colors=lambda i, k: "blue3" if i == 2 else "blue" if k in (0, 1, 2) else "blue2")
        m.limb(P((4.86, -0.6, 3.15), (4.9, -0.82, 2.72), (4.9, -0.95, 2.4)), [(0.72, 0.76), (0.74, 0.76), (0.45, 0.5)], "navy", HA, up=up, n=6, colors=two("navy", "navy2"))
        for x, y, t in ((4.4, -1.15, 0.05), (4.92, -1.45, 0.0), (5.45, -1.0, -0.08)):
            m.limb(P((x, y + 0.35, 2.85), (x + 0.02, y - 0.02, 2.35), (x + t, y + 0.02, 1.85), (x + 3 * t, y + 0.32, 1.35)), [(0.2, 0.22), (0.25, 0.27), (0.17, 0.19), (0, 0)], "claw", HA, up=up, n=5, colors=two("claw", "claw2"))
        # the small second pair of arms
        m.limb(P((2.1, -0.9, 4.85), (2.5, -1.15, 4.6), (2.85, -1.42, 3.95), (2.88, -1.48, 3.8)), [(0.45, 0.5), (0.62, 0.64), (0.6, 0.62), (0.45, 0.45)], "lilac", LA, up=up, n=6, colors=lambda i, k: "lilac3" if i == 2 else "lilac" if k in (0, 1, 2) else "lilac2")
        m.limb(P((2.82, -1.4, 4.05), (2.9, -1.52, 3.75), (2.95, -1.72, 3.1), (2.95, -1.78, 2.98)), [(0.48, 0.5), (0.64, 0.64), (0.58, 0.58), (0.4, 0.42)], "blue", LA, up=up, n=6, colors=lambda i, k: "blue3" if i == 2 else "blue" if k in (0, 1, 2) else "blue2")
        m.limb(P((2.95, -1.7, 3.15), (2.96, -1.85, 2.75), (2.96, -1.9, 2.6)), [(0.42, 0.44), (0.4, 0.42), (0.25, 0.26)], "navy", LA, up=up, n=5)
        for x in (2.76, 3.18):
            m.limb(P((x, -1.95, 2.9), (x, -2.12, 2.5), (x - 0.03, -1.95, 1.95)), [(0.14, 0.15), (0.16, 0.17), (0, 0)], "claw", LA, up=up, n=4, colors=two("claw", "claw2", (0, 1)))
        # leg, knee plate, foot with two toes
        m.limb(P((1.1, 0.05, 3.1), (1.45, 0.0, 2.55), (1.75, -0.12, 1.7), (1.9, 0.0, 1.1), (1.95, 0.05, 0.6)), [(0.85, 0.95), (1.0, 1.1), (0.88, 0.95), (0.84, 0.88), (0.86, 0.9)], "navy", [{"Hips": 0.5, TH: 0.5}, TH, {TH: 0.5, SH: 0.5}, SH, {SH: 0.4, FO: 0.6}], up=up, n=7, colors=two("navy", "navy2"))
        m.limb(P((1.5, -0.12, 2.6), (1.62, -0.2, 2.42), (1.86, -0.24, 1.55), (1.9, -0.16, 1.4)), [(0.8, 0.85), (1.08, 1.12), (0.98, 1.0), (0.8, 0.82)], "blue", {TH: 0.6, SH: 0.4}, up=up, n=7, colors=lambda i, k: "blue3" if i == 2 else "blue" if k in (0, 1, 2) else "blue2")
        cx = lambda y: 2.08 - 0.08 * y
        sec = lambda y, hx, z1, k=0.78: P((cx(y) - hx, y, 0), (cx(y) + hx, y, 0), (cx(y) + hx * 1.02, y, z1 * 0.55), (cx(y) + hx * k, y, z1), (cx(y) - hx * k, y, z1), (cx(y) - hx * 1.02, y, z1 * 0.55))
        m.loft([sec(1.15, 0.72, 0.6), sec(0.6, 0.95, 0.92), sec(-0.45, 1.05, 0.95), sec(-1.25, 1.0, 0.62), sec(-1.42, 0.9, 0.5)], "blue2", FO, colors=lambda i, k: "blue" if k in (2, 3, 4) else "blue2")
        for d in (-0.5, 0.5):
            t = lambda y, hx, z1: P(*[(cx(y) + d + x, y, z) for x, z in ((-hx, 0.01), (hx, 0.01), (hx * 0.86, z1), (-hx * 0.86, z1))])
            m.loft([t(-0.95, 0.42, 0.72), t(-1.5, 0.42, 0.58), t(-1.82, 0.34, 0.3)], "lilac", FO, colors=lambda i, k: "lilac" if k == 2 or i == 1 else "lilac2")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    trunk(m, g)
    head(m, g)
    mantle(m)
    limbs(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
