"""W4F1 Swarm Wisp (floats), built from Assets/Models/Enemies/_v2/References/W4_CursedSchool/W4F1_SwarmWisp.png (10 units tall, front -Y)."""

NAME, ID = "SwarmWisp", "W4F1"
PORTRAIT = ((5, -20, 6.0), (0.0, 0, 5.6), 74)
HERO = ((15, -26, 9), (0, 0, 4.9), 60)
PAL = {
    "mauve": ("B98394", "99687A", "704B59", "4C333E"), "crystal": ("BFB3C1", "9C8FA0", "766A7B", "554C5A"), "mint": ("DDF6E4", "BDE4C9", "93BDA2", "6E927C"), "gem": ("9C3557", "7A2343", "54172E", "380F1F"), "cream": "EEE6D8", "tooth": ("F0E8DA", "DCD2C3", "AFA598", "857C72"), "maw": "33222B",
}
BONES = {
    "Root": (None, (0, 0, 0), (0, 0, 0.8)), "Hips": ("Root", (0, 0, 2.0), (0, 0, 4.0)), "Chest": ("Hips", (0, 0, 4.0), (0, 0, 6.8)), "Tail": ("Hips", (0, 0, 2.0), (0, 0, 0.0)),
}
for _s, _n in ((1, "L"), (-1, "R")):
    BONES.update({f"Wing_{_n}": ("Chest", (1.3 * _s, 0.9, 6.2), (4.6 * _s, 3.4, 9.9)), f"UpperArm_{_n}": ("Chest", (1.9 * _s, 0, 3.9), (2.72 * _s, 0, 3.0)), f"Forearm_{_n}": (f"UpperArm_{_n}", (2.72 * _s, 0, 3.0), (2.65 * _s, -0.1, 1.85)), f"Hand_{_n}": (f"Forearm_{_n}", (2.65 * _s, -0.1, 1.85), (2.65 * _s, -0.1, 0.6))})


def build():
    m = Mesh()
    H, C, T = "Hips", "Chest", "Tail"
    f0 = len(m.f)
    n = 10
    rg = lambda z, rx, f, b: [V((rx * math.sin(math.tau * k / n), -(f if math.cos(math.tau * k / n) > 0 else b) * math.cos(math.tau * k / n), z)) for k in range(n)]
    m.loft([[V((0, 0.1, 0))], rg(1.0, 0.42, 0.42, 0.42), rg(2.1, 0.86, 1.0, 0.86), rg(3.05, 1.55, 1.75, 1.45), rg(4.1, 2.12, 2.02, 2.1), rg(4.85, 2.38, 2.2, 2.0), rg(6.0, 2.0, 2.05, 1.7), rg(6.75, 1.35, 1.35, 1.2), rg(7.2, 0.55, 0.6, 0.55)], "mauve", [T, T, {T: 0.4, H: 0.6}, H, {H: 0.4, C: 0.6}, C, C, C, C])
    chisel(m, f0, 0.08)
    skin = m.surface(f0)
    m.limb([(0, -1.0, 6.7), (0, -0.55, 7.35), (0, 0.0, 7.75)], [(0.9, 0.5), (0.5, 0.4), (0.12, 0.12)], "mauve", C, up=(0, -1, 0.6), n=6)
    m.lock((0, -2.12, 5.95), (0, -1.75, 7.35), (0, -0.35, 8.0), 0.52, 0.34, "gem", C, out=(0, -0.7, 0.7), seg=(0.0, 0.42, 0.62), prof=(0.12, 1.0, 0.85))
    # broken grin
    m.decal(skin, [(-1.0, 3.05), (0, 2.85), (1.0, 3.05), (1.5, 3.6), (1.92, 4.5), (1.0, 4.36), (0, 4.3), (-1.0, 4.36), (-1.92, 4.5), (-1.5, 3.6)], 0.05, "maw", C)
    for q in ([(-1.38, 3.98), (-1.05, 3.94), (-1.05, 4.34), (-1.38, 4.38)], [(-0.95, 3.7), (-0.14, 3.66), (-0.12, 4.28), (-0.98, 4.33)], [(0.46, 3.82), (1.12, 3.86), (1.22, 4.36), (0.46, 4.3)], [(-0.98, 3.12), (-0.58, 3.02), (-0.58, 3.36), (-0.98, 3.44)], [(-0.1, 2.93), (0.6, 2.98), (0.62, 3.52), (-0.1, 3.46)], [(0.66, 3.02), (0.94, 3.1), (0.94, 3.4), (0.66, 3.34)]):
        m.decal(skin, q, 0.16, "tooth", C)
    m.decal(skin, band([(-2.0, 4.6), (-1.0, 4.46), (0, 4.4), (1.0, 4.46), (2.0, 4.6)], 0.1), 0.12, "mauve", C)
    o = lambda r, t=0.0: [(r * 0.96 * math.cos(math.tau * k / 9 + t), r * math.sin(math.tau * k / 9 + t)) for k in range(9)]
    for s, nm in ((1, "L"), (-1, "R")):
        v = dict(view=(0.42 * s, -1, 0.14), at=(1.3 * s, -1.5, 5.62))
        m.decal(skin, o(0.84), 0.1, "mauve", C, **v)
        m.decal(skin, o(0.7), 0.2, "cream", C, sink=0.0, **v)
        m.decal(skin, o(0.42), 0.24, "mauve", C, sink=0.0, **v)
        m.decal(skin, o(0.22), 0.28, "cream", C, sink=0.0, **v)
        # crystal wing: a long four-sided shard with a mint tip
        a, b = V((1.15 * s, 0.75, 6.0)), V((4.75 * s, 3.5, 9.98))
        d = (b - a).normalized()
        up = V((0, -0.55, 0.85))
        up = (up - d * up.dot(d)).normalized()
        up = V((0, -1, 0.1))  # broad side to the front
        up = (up - d * up.dot(d)).normalized()
        sd = d.cross(up)
        sec = lambda t, w, h: [a.lerp(b, t) + sd * w, a.lerp(b, t) + up * h, a.lerp(b, t) - sd * w, a.lerp(b, t) - up * h]
        W = f"Wing_{nm}"
        m.loft([sec(0.0, 0.5, 0.3), sec(0.36, 0.98, 0.4), sec(0.68, 0.86, 0.34), sec(0.71, 0.82, 0.32), [b]], "crystal", [{C: 0.4, W: 0.6}, W, W, W, W], colors=lambda i, k: "mint" if i >= 2 else "crystal")
        P = lambda *r: [mx(p, s) for p in r]
        UA, FA, HA = f"UpperArm_{nm}", f"Forearm_{nm}", f"Hand_{nm}"
        m.limb(P((1.75, 0, 4.05), (2.3, 0, 3.5), (2.72, 0, 3.0), (2.7, -0.05, 2.4), (2.64, -0.1, 1.75)), [(0.3, 0.32), (0.24, 0.26), (0.24, 0.25), (0.2, 0.22), (0.2, 0.22)], "mauve", [C, UA, {UA: 0.5, FA: 0.5}, FA, {FA: 0.5, HA: 0.5}], n=5)
        for q in (((2.75, -0.05, 1.8), (3.1, 0.1, 1.35), (3.02, 0.1, 0.9), (2.82, 0.05, 0.42)), ((2.55, -0.1, 1.8), (2.22, -0.25, 1.45), (2.18, -0.3, 1.15), (2.3, -0.3, 0.75)), ((2.66, -0.2, 1.8), (2.7, -0.55, 1.4), (2.7, -0.6, 1.0), (2.68, -0.45, 0.6))):
            m.limb(P(*q), [(0.17, 0.18), (0.18, 0.18), (0.15, 0.16), (0, 0)], "mauve", HA, n=5)
    return finish_build(m)
