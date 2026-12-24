"""W3F2 Cone Sprite, built from Assets/Models/Enemies/_v2/References/W3_SpiralTown/W3F2_ConeSprite.png.
10 units tall with the hat, front -Y, feet at Z 0 (38.2 sheet pixels a unit). exec() inside Blender after kit.py."""

NAME = "ConeSprite"
PAL = {
    "blue": "A9B0F2", "blue2": "8F96E2", "blue3": "7178C8", "plum": "6B1B62", "plum2": "521349", "plum3": "3A0C36", "mint": "8FF0D2", "mint2": "6FDCBC", "mint3": "4FBB9F",
    "navy": "2F2391", "lilac": "A97BE8", "lilac2": "8A5DD0", "orange": "FF7F5C", "orange2": "DE6045", "brown": "7A3E08", "mouth": "4A0F3A", "glow": "FFAA1E",
}

BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)),
    "Hips": ("Root", (0, 0.45, 1.6), (0, 0.4, 2.1)),
    "Chest": ("Hips", (0, 0.4, 2.1), (0, 0.15, 2.8)),
    "Head": ("Chest", (0, 0.1, 2.85), (0, 0.1, 6.5)),
    "HatA": ("Head", (0, 0.3, 6.8), (0, 0.8, 8.4)),
    "HatB": ("HatA", (0, 0.8, 8.4), (0, 1.35, 10)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({
        f"UpperArm_{_n}": ("Chest", (0.6 * _s, 0.2, 2.62), (1.22 * _s, 0.25, 2.2)),
        f"Forearm_{_n}": (f"UpperArm_{_n}", (1.22 * _s, 0.25, 2.2), (1.62 * _s, -0.1, 1.98)),
        f"Hand_{_n}": (f"Forearm_{_n}", (1.62 * _s, -0.1, 1.98), (2.0 * _s, -0.35, 1.85)),
        f"Thigh_{_n}": ("Hips", (0.32 * _s, 0.45, 1.55), (0.95 * _s, -0.1, 1.45)),
        f"Shin_{_n}": (f"Thigh_{_n}", (0.95 * _s, -0.1, 1.45), (1.12 * _s, 0.3, 0.5)),
        f"Foot_{_n}": (f"Shin_{_n}", (1.12 * _s, 0.3, 0.5), (1.55 * _s, -1.0, 0.15)),
    })

EGG = [(2.72, 0.6, 0.55, 0.6), (3.2, 1.42, 1.35, 1.25), (4.1, 2.02, 1.95, 1.75), (5.1, 2.14, 2.0, 1.88), (6.2, 1.86, 1.5, 1.88), (7.1, 1.4, 0.98, 1.8)]


def egg(z, k, off=0.0, n=12):
    """Point k of n round the head at height z, `off` outside it."""
    for a, b in zip(EGG, EGG[1:]):
        if z <= b[0]:
            break
    q = [lerp(x, y, (z - a[0]) / (b[0] - a[0])) for x, y in zip(a, b)]
    return ring(z, q[1] + off, q[2] + off, q[3] + off, n, 0.92)[k % n]


def head(m, g):
    f0 = len(m.f)
    m.loft([[egg(r[0], k) for k in range(12)] for r in EGG], "blue", "Head", colors=lambda i, k: "blue3" if i == 0 else "blue2" if 3 <= k <= 8 or i == 1 else "blue")
    skin = m.surface(f0)
    # hood: its lower edge climbs to a peak over the brow; the hat bites into it with a zigzag
    low = {0: 7.0, 1: 6.55, 2: 5.95, 3: 5.3, 4: 5.0, 5: 5.05, 6: 5.05}
    top = [7.32, 7.0, 6.75, 7.05, 6.4, 6.95, 6.4]
    side = lambda k: min(k, 12 - k)
    zz = lambda t, k: lerp(low[side(k)], 7.1, t)
    rows = [[egg(zz(0, k), k, 0.12) for k in range(12)], [egg(zz(0.5, k), k, 0.14) for k in range(12)], [egg(7.1, k, 0.05) for k in range(12)]]
    m.drape(rows, lambda p: (V((0, 0.2, p.z)) - p).normalized() * 0.14, lambda i, k: "plum" if side(k) < 3 or k == 9 else "plum2", "plum3", ["Head"] * 3)
    lift = lambda p, t: V((p.x * (1 - t), lerp(p.y, 1.05, t), 0))
    base = [egg(min(top[side(k)], 7.1), k, 0.24) + V((0, 0, max(0, top[side(k)] - 7.1))) for k in range(12)]
    under = [p * 0.9 + V((0, 0.02, 0.1 * p.z)) for p in base]
    mid = [V((p.x * 0.45, lerp(p.y, 0.95, 0.55), 8.75)) for p in base]
    tip = [V((p.x * 0.17, lerp(p.y, 1.25, 0.8), 9.5)) for p in base]
    m.loft([under, base, mid, tip, [V((0, 1.35, 10.0))]], "mint", ["Head", "Head", {"HatA": 0.6, "HatB": 0.4}, "HatB", "HatB"], colors=lambda i, k: ("mint", "mint", "mint2", "mint2", "mint3", "mint3", "mint2", "mint2", "mint", "mint2", "mint", "mint")[k])
    # goggles
    for s in (1, -1):
        n = V((0.2 * s, -1, 0.02)).normalized()
        u, v = V((n.y * -1, n.x, 0)).normalized(), V((0, 0, 1))
        o = V((1.03 * s, -1.86, 4.8))
        disc = lambda r, h, cnt=12: [o + u * x + v * y + n * h for x, y in oval(0, 0, r, r, cnt)]
        m.loft([disc(0.8, -0.45), disc(0.86, 0.05), disc(0.78, 0.26), disc(0.6, 0.26), disc(0.58, 0.1)], "plum", "Head", colors=lambda i, k: "plum" if i == 1 else "plum2")
        g.loft([disc(0.62, 0.05), disc(0.61, 0.15)], "glow", "Head")
        m.stroke(curl(2.6, 0.06, 0.52, 8, 0.5 if s > 0 else 2.4), (o + n * 0.16, u, v, n), 0.045, 0.03, "brown", "Head")
    m.loft([[(x, y, z) for y, z in ((-2.02, 4.72), (-2.02, 5.02), (-1.8, 5.02), (-1.8, 4.72))] for x in (-0.36, 0.36)], "plum", "Head")
    c = V((0, -2.28, 4.2))
    nose = [(0.36, 0.24), (0.12, 0.44), (-0.14, 0.44), (-0.36, 0.24)]
    m.loft([[c + V((r * math.sin(math.tau * k / 8), -r * math.cos(math.tau * k / 8), z)) for k in range(8)] for z, r in nose], "blue", "Head", colors=lambda i, k: "blue" if i == 0 else "blue2" if i == 1 else "blue3")
    m.decal(skin, oval(0, 3.36, 0.2, 0.32, 8), 0.04, "mouth", "Head")
    # painted bars: two on the brow, nested angles on both cheeks and behind
    m.decal(skin, [(-0.12, 6.42), (-0.02, 6.74), (1.02, 6.28), (1.0, 5.86), (0.72, 5.86), (0.72, 6.06)], 0.05, "navy", "Head")
    m.decal(skin, [(-0.6, 5.78), (-0.5, 6.08), (0.5, 5.94), (0.44, 5.66), (0.22, 5.72)], 0.05, "navy", "Head")
    bent = lambda pts, w: [(x, y + w) for x, y in pts] + [(x, y - w) for x, y in reversed(pts)]
    for s in (1, -1):
        for dx, scale, z in ((0, 1.0, 4.42), (0.12, 0.62, 3.92)):
            q = bent([(-0.95 * scale + dx, z - 0.5 * scale), (0.05 + dx, z), (0.7 * scale + dx, z - 0.62 * scale)], 0.13)
            m.decal(skin, q if s > 0 else flip(q), 0.05, "navy", "Head", view=(0.95 * s, -0.42, 0))


def trunk(m):
    rows = [(2.95, 0.34, 0.34, 0.34, 0.12, "Head"), (2.72, 0.72, 0.42, 0.42, 0.15, "Chest"), (2.35, 0.68, 0.46, 0.4, 0.22, "Chest"), (1.8, 0.44, 0.36, 0.32, 0.4, {"Chest": 0.4, "Hips": 0.6}), (1.42, 0.5, 0.4, 0.36, 0.48, "Hips"), (1.2, 0.26, 0.22, 0.2, 0.48, "Hips")]
    f0 = len(m.f)
    m.loft([ring(z, rx, f, b, 8, 0.9, 0, cy) for z, rx, f, b, cy, _ in rows], "plum", [r[5] for r in rows], colors=lambda i, k: "plum" if k in (0, 1, 7) else "plum2")
    skin = m.surface(f0)
    m.decal(skin, [(-0.42, 2.62), (0, 2.52), (0.42, 2.62), (0.26, 1.9), (0, 1.36), (-0.26, 1.9)], 0.05, "blue", "Chest")
    m.decal(skin, [(-0.3, 2.6), (0.3, 2.6), (0.18, 1.8), (-0.18, 1.8)], 0.09, "blue2", "Chest", view=(0, 1, 0))
    for s, nm in ((1, "L"), (-1, "R")):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        lit = lambda i, k: "plum" if k in (0, 1, 5) else "plum2"
        m.limb(P((0.45, 0.18, 2.66), (0.85, 0.2, 2.55), (1.24, 0.24, 2.18), (1.66, -0.12, 1.98)), [(0.24, 0.24), (0.26, 0.26), (0.24, 0.24), (0.2, 0.2)], "plum", [{"Chest": 0.5, UA: 0.5}, UA, {UA: 0.5, FA: 0.5}, FA], up=(0, 0, 1), n=6, colors=lit)
        # mitten: a faceted ball with the fingers folded over and a thumb
        m.limb(P((1.5, 0.0, 2.02), (1.68, -0.12, 2.0), (1.98, -0.3, 1.88), (2.24, -0.44, 1.7)), [(0.26, 0.28), (0.5, 0.52), (0.56, 0.58), (0.3, 0.34)], "lilac", HA, up=(0, 0, 1), n=7, colors=lambda i, k: "lilac" if k in (0, 1, 2, 6) else "lilac2")
        m.limb(P((1.62, -0.5, 1.95), (1.74, -0.78, 1.78), (1.62, -0.82, 1.52)), [(0.17, 0.18), (0.2, 0.2), (0.12, 0.13)], "lilac", HA, up=(0, 0, 1), n=5)
        m.limb(P((0.22, 0.45, 1.5), (0.62, 0.18, 1.58), (0.98, -0.12, 1.42), (1.08, 0.15, 0.85), (1.12, 0.3, 0.42)), [(0.3, 0.34), (0.33, 0.35), (0.3, 0.32), (0.24, 0.26), (0.26, 0.28)], "plum",
               [{"Hips": 0.5, TH: 0.5}, TH, {TH: 0.5, SH: 0.5}, SH, {SH: 0.6, FO: 0.4}], up=[(0, 0, 1), (0, 0, 1), (0, -1, 0.6), (0, -1, 0), (0, -1, 0)], n=6, colors=lit)
        # shoe, toes turned out
        d, o = V((0.32, -1, 0)).normalized(), V((1.12, 0.35, 0))
        r = V((-d.y, d.x, 0))
        sec = lambda t, w, z: P(*[o + d * t + r * (w * a) + V((0, 0, z * b)) for a, b in ((-1, 0), (1, 0), (0.62, 0.92), (0, 1), (-0.62, 0.92))])
        m.loft([sec(-0.55, 0.34, 0.5), sec(-0.05, 0.42, 0.66), sec(0.55, 0.54, 0.6), sec(1.2, 0.54, 0.42), sec(1.55, 0.34, 0.24)], "orange", FO, colors=lambda i, k: "orange" if k in (2, 3) else "orange2")


def build():
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    m, g = Mesh(), Mesh()
    head(m, g)
    trunk(m)
    body = to_object(sc, NAME, m, PAL, rig)
    glow = to_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0)
    stage(sc)
    return sc, rig, body, glow
