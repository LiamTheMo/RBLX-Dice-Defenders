"""The shades of RB18 Jino (sheet Assets/Models/Enemies/_v2/_heroes/Jino_shades.png): suits of armour made of shadow, violet flame at the shoulders and the hem. One suit in
three builds; the model script gives K (its measures, his left side) and may add to build(). exec()ed by shade_spear.py, shade_guard.py and shade_giant.py."""
exec(open(os.path.join(HERE, "..", "heroes", "man.py"), encoding="utf8").read())
PAL = {
    "armour": ("6A6494", "474270", "302C4F", "1E1B34"), "under": ("3E3958", "2B2740", "1D1A2D", "121020"), "edge": ("8882B4", "615B8C", "423D64", "2A2643"), "shadow": ("302C48", "221F34", "171525", "0E0D18"), "flame": "9A4CF4",
}
P_ = math.pi


def shade_bones(K, extra=None):
    x, z = K["sh"]
    e, w = K["elbow"], K["wrist"]
    d = (V(w) - V(e)).normalized()
    kn, tip = V(w) + d * 0.45 * K["fist"], V(w) + d * 1.0 * K["fist"] + V((-0.25, 0, 0)) * K["fist"]
    st, kz = K["stance"], K["knee"]
    b = human((0, 0, 5.1), (0, 0, 6.3), (0, -0.05, K["chin"] - 0.1), (0, -0.2, 10.0), (x, 0, z), e, w, tuple(kn), tuple(tip), (st * 0.5, 0, 4.9), (st * 0.84, -0.08, kz), (st, 0.1, 0.8 * K["boot"][1] / 0.9), (st * 1.06, -K["boot"][2] * 0.9, 0.25), spine=(0, 0, 5.6), extra=extra)
    if "right" in K:  # the arm that holds a weapon hangs in its own way
        e2, w2, f2 = K["right"]
        b["UpperArm_R"], b["Forearm_R"] = ("Chest", (-x, 0, z), e2), ("UpperArm_R", e2, w2)
        b["Hand_R"], b["Fingers_R"] = ("Forearm_R", w2, f2), ("Hand_R", f2, (f2[0] + 0.3, f2[1] - 0.1, f2[2]))
    return b


def helm(m, g, K):
    """A pointed helmet with a ridge down the face and two burning slits. Its measures count from the chin."""
    H, (q, top) = "Head", K["helm"]
    c = K["chin"]
    f0 = len(m.f)
    R = lambda z, *p, front=0.0: (c + z, [(x * q, y * q - 0.12, front * f) for (x, y), f in zip(p, (1, 0.35, 0, 0, 0))])
    hull(m, [R(0.0, (0, -0.72), (0.34, -0.55), (0.6, -0.05), (0.5, 0.5), (0, 0.62)), R(0.5, (0, -1.02), (0.6, -0.74), (0.9, -0.05), (0.76, 0.66), (0, 0.84)), R(1.1, (0, -1.06), (0.66, -0.76), (0.98, 0.0), (0.8, 0.76), (0, 0.94))], "armour", H)
    skin = m.surface(f0)
    hull(m, [R(1.0, (0, -1.0), (0.62, -0.74), (0.94, 0.0), (0.78, 0.74), (0, 0.9), front=-0.2), R(1.02, (0, -1.24), (0.72, -0.86), (1.05, 0.0), (0.88, 0.82), (0, 1.0), front=-0.24), R(1.3, (0, -1.2), (0.7, -0.84), (1.03, 0.0), (0.86, 0.8), (0, 0.98), front=-0.08), R(1.38, (0, -1.08), (0.64, -0.78), (0.97, 0), (0.8, 0.76), (0, 0.94)),
             R(lerp(1.38, top, 0.36), (0, -0.88), (0.54, -0.64), (0.8, 0), (0.66, 0.62), (0, 0.78)), R(lerp(1.38, top, 0.7), (0, -0.46), (0.28, -0.34), (0.42, 0), (0.34, 0.33), (0, 0.42)), R(top, (0, -0.03), (0.03, -0.02), (0.04, 0), (0.03, 0.02), (0, 0.03))], "armour", H, colors=lambda i, k, s: "edge" if i in (1, 2) else "armour")
    for s in (1, -1):
        side = (lambda p: p) if s > 0 else flip
        Z = lambda p: side([(x * q, z + c) for x, z in p])
        m.decal(skin, Z([(0.05, 0.5), (0.26, 0.42), (0.86, 0.8), (0.82, 1.02), (0.1, 0.8)]), 0.025, "shadow", H)
        g.decal(skin, Z([(0.11, 0.58), (0.27, 0.51), (0.8, 0.84), (0.7, 0.95), (0.15, 0.72)]), 0.055, "flame", H)
    m.decal(skin, [(-0.035, c + 0.02), (0.035, c + 0.02), (0.035, c + 0.7), (-0.035, c + 0.7)], 0.03, "shadow", H)


def cuirass(m, K):
    C, S_, H = "Chest", "Spine", "Hips"
    ch, wa, (_, sz), c = K["chest"], K["waist"], K["sh"], K["chin"]
    d = K["deep"]
    O = lambda z, w, f, b: (z, [(0, -f * d), (0.52 * w, -f * d * 0.86), (w, -0.12 * d), (0.74 * w, b * d * 0.84), (0, b * d)])
    f0 = len(m.f)
    hull(m, [O(c + 0.12, ch * 0.42, 0.62, 0.6), O(sz + 0.42, ch * 0.72, 0.78, 0.8), O(sz - 0.35, ch, 1.12, 0.92), O(sz - 0.95, ch * 0.92, 1.02, 0.86), O(5.8, wa * 0.96, 0.74, 0.7), O(5.1, wa * 0.9, 0.72, 0.7), O(4.6, wa * 0.84, 0.68, 0.66)], "under", [C, C, C, C, S_, H, H])
    skin = m.surface(f0)
    # the breastplate: a gorget, two breast plates that meet in a ridge, two bands under them
    m.decal(skin, [(-ch * 0.5, sz + 0.4), (ch * 0.5, sz + 0.4), (ch * 0.42, sz + 0.02), (0, sz - 0.24), (-ch * 0.42, sz + 0.02)], 0.13, "edge", C)
    for s in (1, -1):
        side = (lambda p: p) if s > 0 else flip
        m.decal(skin, side([(0.03, sz - 0.32), (ch * 0.46, sz - 0.04), (ch * 0.76, sz + 0.06), (ch * 0.84, sz - 0.45), (ch * 0.5, sz - 0.92), (0.03, sz - 1.02)]), 0.11, "armour", C)
        m.decal(skin, side([(0.03, sz - 1.1), (ch * 0.5, sz - 1.0), (ch * 0.72, sz - 0.8), (wa * 0.7, 6.08), (0.03, 5.86)]), 0.07, "under", {C: 0.5, S_: 0.5})
        m.decal(skin, side([(0.05, sz + 0.2), (ch * 0.6, sz + 0.2), (ch * 0.66, sz - 0.5), (0.05, sz - 1.0)]), 0.1, "armour", C, view=(0, 1, 0))
    belt = lambda z, o: [V((x, y, z)) for x, y in oval(0, 0, wa * 1.0 + o, 0.76 * d + o, 12, P_ / 12)]
    m.loft([belt(5.2, -0.1), belt(5.2, 0.12), belt(5.76, 0.12), belt(5.76, -0.1)], "armour", {S_: 0.4, H: 0.6})
    y = -0.76 * d - 0.1
    dia = lambda r, q: [(0, q, 5.42 - r * 1.2), (r, q, 5.5), (0, q, 5.42 + r), (-r, q, 5.5)]
    m.loft([dia(0.4, y), dia(0.4, y - 0.09), dia(0.2, y - 0.17)], "edge", {S_: 0.4, H: 0.6})


def tassets(m, g, K):
    """Plates over a skirt that is open in front, its edges and hem in flame, a pointed cloth between the legs."""
    wa, hem, hz, d = K["waist"], K["hem"][0], K["hem"][1], K["deep"]
    n = 6

    def at(s, k, z, out=0.0, wide=1.0):
        t = max(0.0, (5.3 - z) / (5.3 - hz))
        a = s * lerp(lerp(0.44, 0.52, t), P_, k / n)
        x, y = lerp(wa, hem, t ** 0.9) * wide, lerp(0.74 * d, 0.62 * hem + 0.12, t) * wide
        return V(((x + out) * math.sin(a), -(y + out) * math.cos(a), z))

    def w(s, k, z):
        t, a = (5.3 - z) / (5.3 - hz), lerp(0.5, P_, k / n)
        q = 0.62 * smooth(t) * (0.45 + 0.55 * math.sin(a) ** 2) * (1 if k < n - 0.5 else 0.6)
        return {"Hips": 1 - q, f"Thigh_{'L' if s > 0 else 'R'}": q + 1e-4}
    inside = lambda q: lambda p: V((-p.x, -p.y, 0)).normalized() * q
    for s in (1, -1):
        zs = (5.3, lerp(5.3, hz, 0.45), hz)
        m.drape([[at(s, k, z) for k in range(n + 1)] for z in zs], inside(0.1), lambda i, k: "under", "shadow", [[w(s, k, z) for k in range(n + 1)] for z in zs], closed=False)
        for z0, z1, o, col in ((lerp(5.3, hz, 0.3), lerp(5.3, hz, 0.62), 0.1, "armour"), (5.4, lerp(5.3, hz, 0.4), 0.2, "armour")):
            zz = (z0, lerp(z0, z1, 0.86), z1)
            ks = [0.5 + 0.25 * i * (n - 0.5) / n * 4 / (n) * 1.5 for i in range(n + 1)]
            ks = [lerp(0.55, n, i / n) for i in range(n + 1)]
            m.drape([[at(s, k, z + (0.14 if j == 2 and i % 2 else 0), o * (1 + 0.5 * j)) for i, k in enumerate(ks)] for j, z in enumerate(zz)], inside(0.12), lambda i, k, col=col: "edge" if i else col, "shadow", [[w(s, k, z) for k in ks] for z in zz], closed=False)
        flames(g, lambda k, z: at(s, k, z, 0.05), lambda k, z: w(s, k, z), n, K["tongues"], hz - 0.04, inside(0.2))
        e = [at(s, 0.09, z, 0.04) for z in (5.0, lerp(5.3, hz, 0.5), hz + 0.3)]
        strip(g, e, [V((p.x, p.y, 0)).normalized() for p in e], 0.09, 0.05, "flame", [w(s, 0, p.z) for p in e])
    y = 0.74 * d + 0.02
    out = [(-wa * 0.36, 5.3), (wa * 0.36, 5.3), (hem * 0.24, lerp(5.3, hz, 0.7)), (0, hz + 0.1), (-hem * 0.24, lerp(5.3, hz, 0.7))]
    for f in (1, -1):
        p = [V((x, -f * (y + 0.09 * (5.3 - z)), z)) for x, z in out]
        ww = [{"Hips": 1}] * 2 + [{"Hips": 0.7, "Thigh_L": 0.15, "Thigh_R": 0.15}] * 3
        m.loft([p, [v + V((0, 0.1 * f, 0)) for v in p]], "under", [ww, ww])


def pauldron(m, g, K, s, nm):
    """Two plates over the shoulder; flames stand on the upper one."""
    C, UA = "Chest", f"UpperArm_{nm}"
    (x, z), po, h = K["sh"], K["pauldron"], K["thick"]
    P = lambda q: mx(q, s)
    sec = lambda cx, cz, a, b, tilt: [P((cx + tilt * w, y, cz + w)) for y, w in ((-a, -b * 0.7), (-a * 0.96, b * 0.1), (-a * 0.5, b), (a * 0.5, b), (a * 0.96, b * 0.1), (a, -b * 0.7))]
    x0 = x - 0.62 * h
    m.loft([sec(x + 0.2 * h, z - 0.35 * h, 0.72 * h, 0.4 * h, 0.2), sec(x + 0.75 * h, z - 0.55 * h, 0.8 * h, 0.4 * h, 0.4), sec(po - 0.08 * h, z - 1.05 * h, 0.7 * h, 0.3 * h, 0.7)], "under", UA)
    w = {C: 0.45, UA: 0.55}
    m.loft([sec(x0, z + 0.42 * h, 0.74 * h, 0.36 * h, -0.1), sec(x + 0.1 * h, z + 0.4 * h, 0.98 * h, 0.5 * h, 0.1), sec(x + 0.75 * h, z + 0.08 * h, 0.98 * h, 0.44 * h, 0.4), sec(po, z - 0.62 * h, 0.8 * h, 0.2 * h, 0.8)], "armour", w)
    top = [V((x0 + 0.1 * h, 0, z + 0.8 * h)), V((x + 0.14 * h, 0, z + 0.92 * h)), V((x + 0.9 * h, 0, z + 0.52 * h)), V((po + 0.08 * h, 0, z - 0.42 * h))]
    g.loft([[P(p + V((0.0, y * h, dz * h))) for y, dz in ((-0.86, -0.42), (-0.5, 0.03), (0.5, 0.03), (0.86, -0.42), (0.5, -0.12), (-0.5, -0.12))] for p in top], "flame", w)
    for t, l, lean in ((0.12, 0.62, 0.1), (0.42, 0.95, 0.16), (0.78, 1.15, 0.28)):
        i = min(2, int(t * 3))
        b = top[i].lerp(top[i + 1], t * 3 - i)
        for y in (-0.34, 0.34):
            u = l * (1 if y < 0 else 0.8)
            q = b + V(((0.1 if y > 0 else 0) * h, y * h, -0.1 * h))
            g.lock(P(q), P(q + V((lean * 1.6 * h, 0, u * 0.55 * h))), P(q + V((lean * 0.2 * h, 0, u * h))), 0.24 * h, 0.12 * h, "flame", w, out=(0, -1, 0), seg=(0.0, 0.35, 0.7), prof=(1.0, 0.85, 0.4))


def shade_arm(m, K, s, nm, e, w, hold):
    """hold = None for a closed fist, "grip" for one round an upright shaft."""
    C, UA, FA = "Chest", f"UpperArm_{nm}", f"Forearm_{nm}"
    (x, z), r = K["sh"], K["arm"]
    e, w = mx(e, s), mx(w, s)
    P = lambda p: mx(p, s)
    m.limb([P((x - 0.3, 0, z)), P((x, 0, z)), P(e.lerp(V((x, 0, z)), 0.35)), P(e)], [(r, r * 1.1), (r * 1.15, r * 1.25), (r * 0.95, r * 1.05), (r * 0.8, r * 0.9)], "under", [C, {C: 0.4, UA: 0.6}, UA, {UA: 0.6, FA: 0.4}], up=(0, -1, 0), n=6, rot=P_ / 6)
    d = (w - e).normalized()
    up = (0, -1, 0) if abs(d.y) < 0.7 else (0, 0, 1)
    q = lambda t: P(e.lerp(w, t))
    m.limb([q(-0.24), q(-0.16), q(0.36), q(0.72)], [(r * 1.15, r * 1.2), (r * 1.5, r * 1.55), (r * 1.32, r * 1.36), (r * 1.0, r * 1.05)], "armour", FA, up=up, n=6, rot=P_ / 6)
    m.limb([q(0.7), q(0.72), q(0.96), q(0.98)], [(r * 0.95, r), (r * 1.22, r * 1.26), (r * 1.12, r * 1.16), (r * 0.9, r * 0.95)], "edge", FA, up=up, n=6, rot=P_ / 6)
    if hold == "grip" and K.get("fingers"):  # palm behind the shaft, four fingers and the thumb round it
        o, k, HA = V(mx(K["shaft"], s)), K["fist"], f"Hand_{nm}"
        box(m, P(o + V((0.18 * k, 0.34 * k, 0))), (0.8 * k, 0.5 * k, 0.86 * k), "armour", HA)
        for i in range(4):
            z = (-0.36 + 0.24 * i) * k
            brick(m, P(o + V((0.46 * k, 0.24 * k, z))), P(o + V((0.34 * k, -0.4 * k, z))), 0.115 * k, 0.13 * k, 0.13 * k, "armour", HA, (0, 0, 1))
            brick(m, P(o + V((0.44 * k, -0.34 * k, z))), P(o + V((-0.3 * k, -0.32 * k, z))), 0.112 * k, 0.12 * k, 0.1 * k, "armour", HA, (0, 0, 1))
        brick(m, P(o + V((-0.26 * k, 0.4 * k, 0.12 * k))), P(o + V((-0.3 * k, -0.24 * k, 0.26 * k))), 0.14 * k, 0.14 * k, 0.12 * k, "armour", HA, (0, 0, 1))
    elif hold == "grip":
        grip(m, s, nm, tuple(mx(K["shaft"], s)), 1.05 * K["fist"], "armour")
    elif K.get("fingers"):
        hero_hand(m, s, nm, w, 0.72 * K["fist"], "armour")
    else:
        fist(m, s, nm, tuple(w), 1.05 * K["fist"], "armour")


def shade_legs(m, K):
    st, kz, r, (bw, bh, bl) = K["stance"], K["knee"], K["leg"], K["boot"]
    for s, nm in ((1, "L"), (-1, "R")):
        H, TH, SH, FO = "Hips", f"Thigh_{nm}", f"Shin_{nm}", f"Foot_{nm}"
        trouser(m, s, [(4.9, st * 0.52, 0, r * 0.95, r * 1.1, H), (4.0, st * 0.66, 0, r * 1.05, r * 1.15, {H: 0.3, TH: 0.7}), (kz, st * 0.84, -0.05, r * 0.95, r, {TH: 0.5, SH: 0.5}), (bh * 0.8, st, 0.08, r * 0.95, r * 1.05, SH)], "under", 7)
        q = lambda z, k, y=0.0: [mx((lerp(st, st * 0.84, (z - bh) / max(0.4, kz - bh)) + k * r * math.sin(math.tau * (i + 0.5) / 7), y - k * r * 1.08 * math.cos(math.tau * (i + 0.5) / 7), z), s) for i in range(7)]
        m.loft([q(bh * 0.86, 1.0, 0.05), q(bh * 0.9, 1.24, 0.05), q(lerp(bh, kz, 0.75), 1.34, 0.0), q(kz + 0.12, 1.12, -0.04)], "armour", SH)
        m.loft([[mx((st * 0.84 + a * r * 0.7, -0.05 - r * (1.36 - abs(a) * 0.5) - dy, kz + b), s) for a, b in ((-1, 0.0), (0, 0.42 * r + 0.12), (1, 0.0), (0, -0.5 * r - 0.1))] for dy in (-0.2, 0.0, 0.1)], "edge", SH)
        foot(m, s, nm, [(0.55 * bl, st, bw * 0.8, bh * 0.9, 0.84), (0.1, st * 1.01, bw * 0.96, bh * 1.12, 0.76), (-0.45 * bl, st * 1.04, bw, bh * 0.86, 0.74), (-0.88 * bl, st * 1.06, bw * 0.94, bh * 0.6, 0.8), (-1.08 * bl, st * 1.07, bw * 0.74, bh * 0.4, 0.86)], "armour")


def shade_body(K, left=None, right=None):
    """The whole suit; left / right = how that hand is closed. Returns body and glow to add to."""
    m, g = Mesh(), Mesh()
    helm(m, g, K)
    cuirass(m, K)
    tassets(m, g, K)
    for s, nm, hold in ((1, "L", left), (-1, "R", right)):
        e, w = (K["right"][0], K["right"][1]) if s < 0 and "right" in K else (mx(K["elbow"], s), mx(K["wrist"], s))
        shade_arm(m, K, s, nm, e, w, hold)
        pauldron(m, g, K, s, nm)
    shade_legs(m, K)
    return m, g


def shaft(m, x, y, z0, z1, r, color, w, n=6):
    m.limb([(x, y, z0), (x, y, z1)], [(r, r)] * 2, color, w, up=(0, -1, 0), n=n, rot=P_ / n)


def shade_walk(p, frames, height=10.0, weight=1.0, **kw):
    """A slow march, the upper body stiff."""
    a = tau * p
    pose = stride(p, frames, height=height, **{"duty": 0.62, "ankle": 0.9, "toe": 1.4, "narrow": 0.12, "lift": 0.6, "strike": -12, "push": 24, **kw})
    pose.update({"hips": (0.16 * weight * sin(a), 0, 0.12 * weight * cos(2 * a - 2.4) - 0.12), "Hips": (2, 3 * weight * sin(a), 6 * cos(a)), "Spine": (2, -2 * weight * sin(a), -5 * cos(a)), "Chest": (3, -2 * weight * sin(a), -7 * cos(a - 0.3)), "Head": (-2 + 2 * cos(2 * a), 0, 6 * cos(a - 0.3))})
    return pose
