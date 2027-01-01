"""W4F3 Pocket Hex (floats), built from Assets/Models/Enemies/_v2/References/W4_CursedSchool/W4F3_PocketHex.png (10 units tall, front -Y)."""

NAME, ID = "PocketHex", "W4F3"
PORTRAIT = ((4.5, -20, 7.0), (0.0, 0, 6.6), 78)
HERO = ((14, -25, 9), (0, 0, 4.9), 60)
PAL = {
    "gold": ("EBB676", "D29A55", "A67642", "7C5732"), "brown": ("8A5849", "724438", "55332B", "3B231E"), "brown2": ("6B4137", "52302A", "3A221E", "271714"), "red": ("B0493F", "8E342F", "632321", "431817"), "wing": ("BDB0B4", "A09398", "7E7277", "5E555A"), "stripe": "F0C083", "cream": "F1E0D2", "ink": "2B201F", "maw": "6C1F28",
}
BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)), "Hips": ("Root", (0, 0, 1.4), (0, 0, 3.4)), "Chest": ("Hips", (0, 0, 3.4), (0, 0, 4.2)), "Head": ("Chest", (0, 0, 4.2), (0, 0, 8.6)), "AntA": ("Head", (1.4, 0, 8.1), (1.85, 0, 9.2)), "AntB": ("AntA", (1.85, 0, 9.2), (2.8, 0.4, 9.6)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({f"Wing_{_n}": ("Chest", (0.7 * _s, 0.9, 3.7), (4.7 * _s, 3.6, 5.95)), f"Arm_{_n}": ("Chest", (1.45 * _s, -0.4, 3.6), (1.25 * _s, -1.9, 3.4)), f"Foot_{_n}": ("Hips", (0.55 * _s, 0, 1.1), (0.56 * _s, 0, 0.0))})


def build():
    m = Mesh()
    H, C, D = "Hips", "Chest", "Head"
    n = 12
    rg = lambda z, rx, ry, cy=0.0: oval_ring(z, 0, cy, rx, ry, n)
    m.loft([rg(0.72, 0.6, 0.55), rg(1.4, 1.32, 1.1), rg(2.0, 1.66, 1.4), rg(2.7, 1.72, 1.42), rg(3.3, 1.5, 1.25), rg(3.8, 1.2, 1.05), rg(4.35, 0.98, 0.95)], "gold", [H, H, H, {H: 0.5, C: 0.5}, C, C, {C: 0.5, D: 0.5}],
           colors=lambda i, k: ("brown" if i % 2 else "brown2") if k in (10, 11, 0, 1) else "gold")
    f0 = len(m.f)
    m.loft([rg(4.18, 1.0, 1.0), rg(4.55, 1.85, 1.95), rg(5.7, 2.62, 2.42), rg(7.05, 2.66, 2.44), rg(8.2, 1.72, 1.6), rg(8.72, 0.75, 0.7), [V((0, 0, 8.9))]], "gold", D)
    chisel(m, f0, 0.09)
    skin = m.surface(f0)
    for s, nm in ((1, "L"), (-1, "R")):
        q = (lambda p: p) if s > 0 else flip
        P = lambda *r: [mx(p, s) for p in r]
        v = dict(view=(0.32 * s, -1, 0.05), at=(1.2 * s, -2.0, 6.38))
        m.decal(skin, q([(-0.86, 0.12), (-0.72, 0.8), (0.0, 1.08), (0.98, 0.58), (1.0, -0.45), (0.55, -0.98), (0.0, -1.08), (-0.62, -0.72)]), 0.07, "brown", D, **v)
        m.decal(skin, q([(-0.72, 0.1), (-0.5, 0.68), (0.0, 0.86), (0.48, 0.68), (0.7, 0.1), (0.6, -0.5), (0.18, -0.84), (-0.3, -0.76), (-0.62, -0.38)]), 0.16, "cream", D, sink=0.0, **v)
        m.decal(skin, q([(-0.32 + 0.2 * math.cos(math.tau * k / 8), -0.02 + 0.37 * math.sin(math.tau * k / 8)) for k in range(8)]), 0.2, "ink", D, sink=0.0, **v)
        for a, b in ((6.15, 0.17), (5.42, 0.2)):  # cheek stripes
            m.decal(skin, q([(-0.95, a - b - 6), (0.55, a - b * 0.4 - 6), (0.6, a + b - 6), (-0.95, a + b * 0.6 - 6)]), 0.06, "stripe", D, view=(s, 0.05, 0), at=(2.0 * s, -0.3, 6.0))
        # fists held at the chest
        A = f"Arm_{nm}"
        m.limb(P((1.35, -0.2, 3.65), (1.62, -0.85, 3.6), (1.45, -1.4, 3.5)), [(0.42, 0.42), (0.46, 0.46), (0.42, 0.42)], "gold", [C, A, A], n=6)
        loops(m, [[mx(p, s) for p in oval_ring(z, 1.28, -1.62, r, r * 0.95, 7, 0.5 * (i % 2))] for i, (z, r) in enumerate(((2.85, 0.36), (3.25, 0.68), (3.7, 0.64), (4.02, 0.34)))], "gold", A)
        # wing: a thin leaf with a folded middle
        W = f"Wing_{nm}"
        rim = [(0.55, 0.85, 3.75), (1.6, 1.75, 4.6), (4.72, 3.7, 6.0), (3.5, 3.1, 4.15), (2.6, 2.4, 3.42), (1.5, 1.4, 3.25)]
        nn = V((0.35, -0.75, 0.3)).normalized() * 0.07
        m.loft([P(*[V(p) - nn for p in rim]), P(*[V(p) + nn for p in rim])], "wing", [W, W])
        m.limb(P((0.56, 0.05, 1.25), (0.56, 0.0, 0.75), (0.56, -0.05, 0.0)), [(0.3, 0.34), (0.42, 0.44), (0, 0)], "brown", f"Foot_{nm}", n=6)
    o = lambda r: [(r * math.cos(math.tau * k / 8), 7.95 + r * 0.95 * math.sin(math.tau * k / 8)) for k in range(8)]
    m.decal(skin, o(0.55), 0.05, "brown", D)
    m.decal(skin, o(0.3), 0.09, "gold", D, sink=0.0)
    m.decal(skin, [(-0.42, 4.9), (0.42, 4.9), (0.4, 5.22), (0.2, 5.42), (-0.2, 5.42), (-0.4, 5.22)], 0.05, "maw", D)
    m.limb([(1.38, 0, 7.85), (1.6, 0.0, 8.6), (1.85, 0.05, 9.3), (2.3, 0.2, 9.72), (2.85, 0.45, 9.4)], [(0.3, 0.32), (0.27, 0.3), (0.32, 0.36), (0.38, 0.42), (0.26, 0.32)], "red", [D, "AntA", {"AntA": 0.5, "AntB": 0.5}, "AntB", "AntB"], up=(0, -1, 0), n=6)
    return finish_build(m)
