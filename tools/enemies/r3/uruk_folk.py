"""Shared pieces of the Legends of Uruk figures (our own designs, no sheets). Loaded by the model scripts; build with
  blender -b --factory-startup -P tools/enemies/w4/make.py -- ../r3/<stem> view|walk|clips|finish ..."""
exec(open(os.path.join(HERE, "..", "r2", "folk.py"), encoding="utf8").read())
COLS = [k / 8 for k in range(9)]


def flounce(m, tiers, colors, inner, thick=0.12, jag=0.22, cy=0.05, pull=0.55, teeth=5, front=0.35):
    """The tiered skirt of the old reliefs. tiers: (top, hem, rx, ry, flare), waist first; every tier ends in points."""
    for s, nm in ((1, "L"), (-1, "R")):
        for i, (z0, z1, rx, ry, fl) in enumerate(tiers):
            hem = lambda a, z1=z1: z1 + jag * abs(((a / math.pi * teeth) % 1) - 0.5) * 2
            deep = (i + 1) / len(tiers)

            def w(row, a):
                k = pull * (0, 0.5, 1)[row] * deep * (front + (1 - front) * math.sin(a) ** 2)
                return {"Hips": 1 - k, f"Thigh_{nm}": k + 1e-4}
            around_body(m, s, [(z0, rx, ry, cy), ((z0 + z1) / 2, rx + fl * 0.6, ry + fl * 0.6, cy), (hem, rx + fl, ry + fl, cy)], 0, math.pi, COLS if teeth < 5 else [k / 10 for k in range(11)], thick, lambda r, k, c=colors[i % len(colors)]: c, inner, w)


def beard(m, z, y, half, tiers, color, dark, bone="Head", h=0.42, deep=0.5):
    """A square court beard: rows of cut blocks, narrower toward the bottom."""
    for i in range(tiers):
        a, top = half * (1 - 0.1 * i), z - i * h
        n = 5 - (i > tiers - 3)
        for k in range(n):
            x0, x1 = lerp(-a, a, (k + 0.06) / n), lerp(-a, a, (k + 0.94) / n)
            yy = y + 0.12 * abs(k - (n - 1) / 2) - 0.1 * i
            r = lambda q, e, d: [(lerp((x0 + x1) / 2, x0, e), yy - d, q), (lerp((x0 + x1) / 2, x1, e), yy - d, q), (lerp((x0 + x1) / 2, x1, e), yy + deep, q), (lerp((x0 + x1) / 2, x0, e), yy + deep, q)]
            m.loft([r(top + 0.06, 1, 0.0), r(top - h * 0.45, 1, 0.16), r(top - h * 0.95, 0.8, 0.02)], dark if (i + k) % 2 else color, bone)


def horned_cap(m, z, r, h, color, horn, pairs=2, bone="Head", cy=-0.05, tip=0.35):
    """The cone hat with bull horns laid round it."""
    m.loft([oval_ring(z, 0, cy, r, r, 10), oval_ring(z + h * 0.45, 0, cy, r * 0.86, r * 0.86, 10), oval_ring(z + h * 0.85, 0, cy + 0.03, r * 0.5, r * 0.5, 10), oval_ring(z + h, 0, cy + 0.05, r * tip * 0.6, r * tip * 0.6, 10)], color, bone)
    for i in range(pairs):
        q, zz = r * (1.08 - 0.14 * i), z + 0.12 + i * h * 0.3
        for s in (1, -1):
            pts = [mx((q * math.sin(a), cy - q * math.cos(a), zz + up), s) for a, up in ((2.2, 0), (1.5, -0.02), (0.8, 0.02), (0.3, 0.2), (0.16, 0.52))]
            m.limb(pts, [(0.15, 0.13), (0.15, 0.13), (0.14, 0.12), (0.11, 0.1), (0, 0)], horn, bone, up=(0, 0, 1), n=5)


def leg(m, s, nm, rows, color, n=8):
    """Bare or armoured leg. rows: (z, cx, cy, rx, ry, weight) hip to ankle."""
    trouser(m, s, rows, color, n)


def bough(m, root, out, length, width, color, bone, tier=4, droop=0.25, dark=None):
    """A cedar branch: a spine with flat needles hanging off both sides."""
    root, out = V(root), V(out).normalized()
    side = out.cross(V((0, 0, 1))).normalized() if abs(out.z) < 0.95 else V((1, 0, 0))
    tip = root + out * length - V((0, 0, droop * length))
    m.lock(root, root + out * length * 0.55 + V((0, 0, 0.1 * length)), tip, width * 0.34, width * 0.2, color, bone, out=side.cross(out))
    for i in range(tier):
        t = (i + 0.6) / (tier + 0.4)
        p = root + out * length * t + V((0, 0, 0.16 * length * t * (1 - t) - droop * length * t * t))
        for k in (1, -1):
            d = (out * 0.6 + side * k).normalized()
            L = width * (1.25 - 0.7 * t)
            m.lock(p, p + d * L * 0.6, p + d * L - V((0, 0, L * 0.35)), L * 0.26, L * 0.13, (dark or color) if (i + k) % 2 else color, bone, out=(0, 0, 1), seg=(0.0, 0.5), prof=(0.6, 1.0))


def star(x, y, r, n=8, q=0.42, turn=math.pi / 2):
    return [(x + r * (1 if k % 2 == 0 else q) * math.cos(turn + math.pi * k / n), y + r * (1 if k % 2 == 0 else q) * math.sin(turn + math.pi * k / n)) for k in range(2 * n)]


def barrel(m, rows, color, w, n=10, square=0.9):
    """A body along Y. rows: (y, cz, rx, up, down); point 0 on top."""
    out = []
    for i, (y, cz, rx, up, down) in enumerate(rows):
        r = []
        for k in range(n):
            a = math.tau * (k + 0.5 * (i % 2)) / n
            s, c = math.sin(a), math.cos(a)
            s, c = math.copysign(abs(s) ** square, s) if abs(s) > 1e-6 else 0, math.copysign(abs(c) ** square, c) if abs(c) > 1e-6 else 0
            r.append(V((rx * s, y, cz + (up if c > 0 else down) * c)))
        out.append(r)
    f0 = len(m.f)
    loops(m, out, color, w)
    return m.surface(f0)


def quad_bones(k=1.0, head=((0, -2.6, 7.0), (0, -4.3, 7.0)), jaw=((0, -3.2, 6.2), (0, -4.6, 5.7)), extra=None):
    """Four hoofed legs under a long body; the front legs use the arm names so moves.paws() drives them."""
    b = {"Root": (None, (0, 0, 0), (0, 0, 0.8)), "Hips": ("Root", (0, 2.2, 5.6), (0, 0.2, 6.0)), "Chest": ("Hips", (0, 0.2, 6.0), (0, -1.9, 6.4)), "Head": ("Chest", *head), "Jaw": ("Head", *jaw), "Tail": ("Hips", (0, 3.6, 6.2), (0, 4.6, 4.6)), "TailB": ("Tail", (0, 4.6, 4.6), (0, 4.9, 2.6))}
    for s, n in ((1, "L"), (-1, "R")):
        b.update({f"UpperArm_{n}": ("Chest", (1.35 * k * s, -1.7, 5.6), (1.5 * k * s, -1.35, 3.5)), f"Forearm_{n}": (f"UpperArm_{n}", (1.5 * k * s, -1.35, 3.5), (1.5 * k * s, -1.75, 1.2)), f"Hand_{n}": (f"Forearm_{n}", (1.5 * k * s, -1.75, 1.2), (1.5 * k * s, -2.2, 0.2)),
                  f"Thigh_{n}": ("Hips", (1.2 * k * s, 2.5, 5.4), (1.45 * k * s, 1.75, 3.4)), f"Shin_{n}": (f"Thigh_{n}", (1.45 * k * s, 1.75, 3.4), (1.4 * k * s, 3.0, 1.7)), f"Foot_{n}": (f"Shin_{n}", (1.4 * k * s, 3.0, 1.7), (1.4 * k * s, 2.4, 0.2))})
    b.update(extra or {})
    return b


def hooves(m, k, skin, hoof, cuff=None, t=1.0):
    """The four legs of quad_bones()."""
    for s, n in ((1, "L"), (-1, "R")):
        P = lambda *r: [mx((x * k, y, z), s) for x, y, z in r]
        UA, FA, HA, TH, SH, FO = (f"{b}_{n}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        z = lambda *q: [(a * t, b * t) for a, b in q]
        flesh(m, P((1.15, -1.6, 6.3), (1.45, -1.6, 5.4), (1.52, -1.45, 4.4), (1.5, -1.35, 3.5), (1.5, -1.55, 2.4), (1.5, -1.75, 1.2)), z((0.8, 1.0), (0.92, 1.15), (0.74, 0.86), (0.56, 0.62), (0.5, 0.55), (0.46, 0.5)), skin, ["Chest", {"Chest": 0.5, UA: 0.5}, UA, {UA: 0.5, FA: 0.5}, FA, {FA: 0.6, HA: 0.4}], n=7)
        flesh(m, P((1.0, 2.5, 6.2), (1.35, 2.35, 5.3), (1.5, 1.95, 4.2), (1.45, 1.85, 3.4), (1.42, 2.5, 2.5), (1.4, 2.95, 1.7), (1.4, 2.8, 1.1)), z((0.9, 1.2), (1.0, 1.3), (0.84, 1.0), (0.62, 0.7), (0.48, 0.52), (0.5, 0.52), (0.46, 0.5)), skin, ["Hips", {"Hips": 0.5, TH: 0.5}, TH, {TH: 0.5, SH: 0.5}, SH, {SH: 0.5, FO: 0.5}, FO], n=7)
        for b, y in ((HA, -1.95), (FO, 2.6)):
            r = lambda zz, a, d, f: P(*[((1.5 if b == HA else 1.4) + dx * a, y + dy * d + f, zz) for dx, dy in ((-1, 0.8), (1, 0.8), (1.05, -0.4), (0.45, -1), (-0.45, -1), (-1.05, -0.4))])
            m.loft([r(0, 0.74 * t, 0.8 * t, -0.1), r(0.5, 0.7 * t, 0.74 * t, 0.0), r(1.15, 0.52 * t, 0.54 * t, 0.12)], hoof, b)
            if cuff:
                m.loft([r(1.05, 0.6 * t, 0.64 * t, 0.14), r(1.15, 0.72 * t, 0.76 * t, 0.14), r(1.6, 0.68 * t, 0.72 * t, 0.18), r(1.72, 0.56 * t, 0.6 * t, 0.18)], cuff, b)


def quad_walk(p, frames, sweep=2.6, lift=0.6, sway=0.2, heavy=1.0):
    """Heavy four-beat walk of quad_bones()."""
    a = tau * p
    pose = add(feet(p, sweep, 0.62, lift, 1.0, 0.6, strike=-6, push=24), paws(p, sweep, 0.62, lift, 0.75, push=26))
    pose.update({"hips": (sway * sin(a), 0, 0.12 * cos(2 * a - 2.0) * heavy - 0.1), "Hips": (1.5 * cos(2 * a), 3 * sin(a), 3 * cos(a)), "Chest": (2.5 * cos(2 * a - 1), -4 * sin(a), -4 * cos(a)), "Head": (3 + 5 * cos(2 * a - 1.4), 3 * sin(a - 0.6), 3 * cos(a)), "Jaw": (3 + 3 * sin(2 * a), 0, 0), "Tail": (6 * sin(2 * a), 0, 12 * sin(a)), "TailB": (8 * sin(2 * a - 1), 0, 14 * sin(a - 0.8))})
    return pose


SOLDIER = dict(hips=(0, 0.0, 4.4), chest=(0, 0.0, 5.9), neck=(0, -0.05, 7.0), crown=(0, -0.2, 9.0), shoulder=(1.25, 0.0, 6.6), elbow=(1.85, 0.12, 5.45), wrist=(2.2, -0.35, 4.35), knuckle=(2.3, -0.75, 3.7), tip=(2.1, -0.9, 3.2),
               hip=(0.58, 0.0, 4.2), knee=(0.92, -0.05, 2.35), ankle=(1.0, 0.1, 0.7), toe=(1.1, -1.0, 0.25), spine=(0, 0.0, 5.1))
SPEAR_ARM = {"UpperArm_R": ("Chest", (-1.25, 0.0, 6.6), (-1.85, 0.3, 5.6)), "Forearm_R": ("UpperArm_R", (-1.85, 0.3, 5.6), (-2.25, -0.7, 5.35)), "Hand_R": ("Forearm_R", (-2.25, -0.7, 5.35), (-2.3, -1.3, 5.35)), "Fingers_R": ("Hand_R", (-2.3, -1.3, 5.35), (-2.0, -1.4, 5.35))}
SPEAR = (-2.32, -1.2)


def soldier_limbs(m, skin, cuff, shoe_c, greave):
    """Bare arms and legs of the two spearmen: shield arm bent, spear hand closed round the shaft."""
    C, H = "Chest", "Hips"
    for s, nm, path in ((1, "L", [(0.85, 0.0, 6.65), (1.25, 0.0, 6.6), (1.6, 0.08, 6.0), (1.85, 0.1, 5.45), (2.02, -0.12, 4.95), (2.2, -0.35, 4.4)]), (-1, "R", [(0.85, 0.0, 6.65), (1.25, 0.02, 6.6), (1.6, 0.2, 6.05), (1.85, 0.26, 5.62), (2.05, -0.2, 5.48), (2.22, -0.62, 5.36)])):
        P = lambda *q: [mx(p, s) for p in q]
        UA, FA, HA, TH, SH, FO = (f"{b}_{nm}" for b in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin", "Foot"))
        up = (0, -1, 0) if s > 0 else [(0, -1, 0)] * 3 + [(0, -0.7, 0.7), (0, 0, 1), (0, 0, 1)]
        flesh(m, P(*path), [(0.42, 0.46), (0.54, 0.6), (0.52, 0.56), (0.42, 0.46), (0.46, 0.5), (0.36, 0.4)], skin, [C, {C: 0.4, UA: 0.6}, UA, {UA: 0.5, FA: 0.5}, FA, {FA: 0.7, HA: 0.3}], up=up, n=7)
        a, b = V(P(path[4])[0]), V(P(path[5])[0])
        m.limb([a.lerp(b, 0.1), a.lerp(b, 0.9)], [(0.6, 0.64), (0.54, 0.58)], cuff, FA, up=(0, -1, 0) if s > 0 else (0, 0, 1), n=8, rot=math.pi / 8)
        if s > 0:
            fist(m, 1, "L", (2.24, -0.42, 4.3), 1.1, skin)
        else:
            grip(m, -1, "R", (2.32, -1.2, 5.35), 1.05, skin)
        leg(m, s, nm, [(4.4, 0.5, 0.0, 0.5, 0.7, H), (3.3, 0.8, -0.02, 0.66, 0.78, {H: 0.3, TH: 0.7}), (2.35, 0.92, -0.05, 0.54, 0.6, {TH: 0.5, SH: 0.5}), (1.4, 0.97, 0.06, 0.56, 0.62, SH), (0.65, 1.0, 0.1, 0.44, 0.48, {SH: 0.6, FO: 0.4})], skin)
        if greave:
            m.limb(P((0.95, -0.02, 2.15), (0.97, 0.03, 1.5), (1.0, 0.08, 0.8)), [(0.62, 0.68), (0.7, 0.76), (0.58, 0.64)], greave, SH, up=(0, -1, 0), n=8, rot=math.pi / 8)
        foot(m, s, nm, [(0.85, 1.02, 0.44, 0.5, 0.8), (0.2, 1.04, 0.54, 0.8, 0.8), (-0.55, 1.1, 0.6, 0.55, 0.85), (-1.15, 1.12, 0.52, 0.34, 0.9)], shoe_c)


def round_shield(m, c, r, face_c, rim_c, boss_c, bone, n=12, turn=0.25):
    """A shield on the left hand, facing forward and a little out. Returns its frame for markings."""
    R = Matrix.Rotation(turn, 3, "Z")
    c = V(c)
    q = lambda k, y, off=0.0: [c + R @ V((r * k * math.sin(math.tau * (i + off) / n), y, r * k * math.cos(math.tau * (i + off) / n))) for i in range(n)]
    f0 = len(m.f)
    m.loft([q(0.9, 0.12), q(0.92, -0.04), q(0.45, -0.2), q(0.2, -0.24)], face_c, bone)
    skin = m.surface(f0)
    ids = [m.verts(q(k, y), bone) for k, y in ((1.0, 0.16), (1.02, -0.1), (0.86, -0.14), (0.86, 0.16))]
    for a in range(4):
        for k in range(n):
            j, b = (k + 1) % n, (a + 1) % 4
            m.face((ids[a][k], ids[a][j], ids[b][j], ids[b][k]), rim_c)
    m.loft([q(0.26, -0.18), q(0.24, -0.34), q(0.1, -0.44)], boss_c, bone)
    return skin, tuple(R @ V((0, -1, 0)))


def fist4(m, s, nm, o, k, color):
    """A loose fist under the wrist `o` with four cut fingers and a thumb."""
    HA, FI, FA = f"Hand_{nm}", f"Fingers_{nm}", f"Forearm_{nm}"
    P = lambda *q: [mx(V(o) + V(p) * k, s) for p in q]
    z = lambda *q: [(a * k * 1.414, b * k * 1.414) for a, b in q]
    kw = dict(up=(0, -1, 0), n=4, rot=math.pi / 4)
    m.limb(P((-0.02, 0, 0.12), (0.02, 0, -0.12), (0.1, 0, -0.6)), z((0.32, 0.36), (0.42, 0.46), (0.37, 0.47)), color, [{FA: 0.5, HA: 0.5}, HA, HA], **kw)
    for i in range(4):
        y, l = -0.35 + 0.235 * i, (0.0, 0.04, 0.02, -0.05)[i]
        m.limb(P((0.12, y, -0.54), (0.1, y, -0.96 - l), (-0.24, y, -1.04 - l), (-0.34, y, -0.76)), z((0.3, 0.108), (0.24, 0.108), (0.16, 0.105), (0.13, 0.095)), color, [HA, FI, FI, FI], **kw)
    m.limb(P((-0.02, 0, -0.5), (-0.06, 0, -0.9)), z((0.28, 0.42), (0.24, 0.4)), color, [HA, FI], **kw)
    m.limb(P((-0.28, -0.32, -0.2), (-0.5, -0.4, -0.46), (-0.44, -0.44, -0.82)), z((0.15, 0.18), (0.16, 0.18), (0.12, 0.15)), color, HA, **kw)


def grip4(m, s, nm, o, k, color):
    """grip() with four fingers laid round the shaft."""
    HA, FI = f"Hand_{nm}", f"Fingers_{nm}"
    P = lambda x, y, z: mx(V(o) + V((x, y, z)) * k, s)
    r = lambda y, a, h: [P(-a, y, -h), P(a, y, -h), P(a, y, h), P(-a, y, h)]
    m.loft([r(0.56, 0.3, 0.32), r(0.4, 0.42, 0.44), r(-0.3, 0.44, 0.48), r(-0.46, 0.36, 0.4)], color, HA)
    for i in range(4):
        z, l = 0.33 - 0.22 * i, (0.0, 0.05, 0.03, -0.04)[i]
        q = lambda x, y, a, h=0.104: [P(x, y - a, z - h), P(x, y + a, z - h), P(x, y + a, z + h), P(x, y - a, z + h)]
        m.loft([q(-0.52 - l, -0.42, 0.06, 0.08), q(-0.44 - l, -0.5, 0.14), q(0.3, -0.52 - l, 0.14), q(0.44, -0.46, 0.07, 0.08)], color, FI)
    t = lambda x, y, a, h: [P(x, y - a, 0.42 - h), P(x, y + a, 0.42 - h), P(x, y + a, 0.42 + h), P(x, y - a, 0.42 + h)]
    m.loft([t(-0.5, -0.1, 0.12, 0.08), t(-0.46, -0.3, 0.14, 0.1), t(0.06, -0.62, 0.1, 0.1), t(0.2, -0.64, 0.06, 0.07)], color, HA)


def stud(m, c, o, r, h, color, w, n=6):
    """A cut round stud standing on the direction o."""
    o = V(o).normalized()
    t = (V((0, 0, 1)) - o * o.z).normalized()
    u = t.cross(o)
    q = lambda k, d: [V(c) + (u * math.cos(math.tau * i / n) + t * math.sin(math.tau * i / n)) * r * k + o * d for i in range(n)]
    m.loft([q(1.0, -0.06), q(1.0, h * 0.4), q(0.45, h)], color, w)


def grow_head(m, g, k, at=(0, 0, 7.3)):
    """Everything that belongs to the head alone, k times as big."""
    for d in (m, g):
        for i, w in enumerate(d.w):
            if set(w) == {"Head"}:
                d.v[i] = V(at) + (d.v[i] - V(at)) * k
