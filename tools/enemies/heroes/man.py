"""Shared pieces of the human figures of the drop films (Yotta, Jino): a face that can blink, look and smile, hands with finger joints, hair of curved spikes.
The head is drawn round the chin at 7.36 and the crown at 9.4 and set in place by HEAD_AT = (chin height, size, forward). Expression bones (degrees):
Lids rx (-8 wide open, +15 shut), Brows rx (- up), Eyes rz (looks aside), Mouth_L ry - / Mouth_R ry + (smile). Hands: see palm() in tools/enemies/anim/Jagu.py."""
exec(open(os.path.join(HERE, "..", "r3", "uruk_folk.py"), encoding="utf8").read())
EIGHTH = math.pi / 8
FACE = {"Head", "Lids", "Brows", "Eyes", "Mouth_L", "Mouth_R"}
KN, MID, TIP = V((0.6, 0.0, -1.24)), V((-0.5, 0.0, -1.64)), V((-0.7, 0.0, -0.66))  # Jagu's fist: knuckle, middle joint and finger tip under the wrist


def set_head(p):
    chin, k, fwd = HEAD_AT
    return V((p[0] * k, p[1] * k - fwd, chin + (p[2] - 7.36) * k))


def face_bones(eye=8.4, mouth=7.86):
    at = lambda *p: tuple(set_head(p))
    b = {n: ("Head", at(0, -0.15, eye), at(0, -1.0, eye)) for n in ("Lids", "Brows", "Eyes")}
    b.update({f"Mouth_{n}": ("Head", at(0, -0.9, mouth), at(0.3 * s, -0.9, mouth)) for s, n in ((1, "L"), (-1, "R"))})
    return b


def hand_bones(wrist, k):
    """(knuckle, tip for human(), the other joints)"""
    w, x = V(wrist), {}
    for s, n in ((1, "L"), (-1, "R")):
        q = lambda p: tuple(mx(w + V(p) * k, s))
        x.update({f"FingersB_{n}": (f"Fingers_{n}", q(MID), q(TIP)), f"Thumb_{n}": (f"Hand_{n}", q((-0.15, -0.9, -0.3)), q((-0.5, -1.15, -1.1)))})
    return tuple(w + KN * k), tuple(w + MID * k), x


def leaf(m, b, q, t, w, th, out, bone="Head", color="hair"):
    """A long lock that stays flat in its own bend, however far the tip turns: b to t by way of q, the ridge on the `out` side."""
    b, q, t = V(b), V(q), V(t)
    s = (q - b).cross(t - q).normalized()
    if s.length < 0.5:
        s = (t - b).cross(V(out)).normalized()
    if s.cross(q - b).dot(V(out)) < 0:
        s = -s
    rings = []
    for u, k in ((0.0, 0.72), (0.26, 1.0), (0.52, 0.92), (0.78, 0.5)):
        p, d = b * (1 - u) ** 2 + q * (2 * u * (1 - u)) + t * u * u, ((q - b) * (1 - u) + (t - q) * u).normalized()
        n = s.cross(d)
        rings.append([p + n * th * k, p + d.cross(n) * w * k, p - n * th * 0.55 * k, p - d.cross(n) * w * k])
    m.loft(rings + [[t]], color, bone)


def brick(m, a, b, half, h0, h1, color, w, side=(0, 1, 0), k=0.88):
    """A block with cut ends from a to b; half = half width along `side`, h0 / h1 = half thickness at each end."""
    a, b, u = V(a), V(b), V(side)
    d = (b - a).normalized()
    v = d.cross(u).normalized()
    sec = lambda p, q, h: [p + u * half * q * x + v * h * q * y for x, y in ((-1, -0.7), (-0.7, -1), (0.7, -1), (1, -0.7), (1, 0.7), (0.7, 1), (-0.7, 1), (-1, 0.7))]
    e = min(0.12, 0.2 * (b - a).length)
    m.loft([sec(a, k, h0), sec(a + d * e, 1, h0), sec(b - d * e, 1, h1), sec(b, k, h1)], color, w)


def hero_hand(m, s, nm, wrist, k, color, cuff=None):
    """A closed fist: palm, four fingers of two blocks each and a thumb, every block on its own bone so that the hand can open."""
    HA, FA, FI, FB, TH = (f"{b}_{nm}" for b in ("Hand", "Forearm", "Fingers", "FingersB", "Thumb"))
    P = lambda p: mx(V(wrist) + V(p) * k, s)
    r = lambda z, a, b, x=0.0, c=0.34: [P((x + i * a, j * b, z)) for i, j in ((-1, -1 + c), (-1 + c, -1), (1 - c, -1), (1, -1 + c), (1, 1 - c), (1 - c, 1), (-1 + c, 1), (-1, 1 - c))]
    m.loft([r(0.3, 0.42, 0.5), r(-0.2, 0.52, 0.78, 0.12), r(-0.95, 0.56, 0.94, 0.2), r(-1.42, 0.46, 0.9, 0.26)], color, [{FA: 0.5, HA: 0.5}, HA, HA, HA])
    if cuff:
        m.loft([r(0.62, 0.5, 0.56), r(0.5, 0.62, 0.7), r(0.12, 0.6, 0.72), r(0.06, 0.46, 0.56)], cuff, [FA, FA, {FA: 0.5, HA: 0.5}, HA])
    side = (0, 1, 0)
    for i in range(4):
        y, q = -0.69 + 0.46 * i, (1.0, 1.06, 1.0, 0.86)[i]
        a, b, t = (V((p.x * (q if p.x < 0 else 1), y, p.z * (0.5 + 0.5 * q))) for p in (KN, MID, TIP))
        brick(m, P(a + V((0.06, 0, 0.06))), P(b + V((-0.1, 0, -0.02))), 0.225 * k, 0.27 * k, 0.24 * k, color, FI, side)
        brick(m, P(b + V((-0.07, 0, -0.1))), P(t), 0.215 * k, 0.21 * k, 0.17 * k, color, FB, side)
    th = [V((-0.05, -0.84, -0.3)), V((-0.46, -1.08, -0.8)), V((-0.28, -1.16, -1.34))]
    brick(m, P(th[0]), P(th[1] + (th[1] - th[0]) * 0.12), 0.24 * k, 0.24 * k, 0.24 * k, color, TH, mx((0.5, 0, -0.4), s).normalized())
    brick(m, P(th[1]), P(th[2]), 0.225 * k, 0.21 * k, 0.17 * k, color, TH, mx((1, 0, 0.3), s).normalized())


def hero_face(m, eye=8.4, tired=0.0, stern=0.0, jaw=1.0, glow=None, low=None):
    """Skin, eyes, lids, brows, nose and mouth. tired 0..1 = how low the lids hang and how dark it is under the eyes; stern = how far the brows slope to the nose. glow = the mesh that gets narrow burning eyes
    instead of painted ones, low = how open they are. Returns the skin."""
    H = "Head"
    f0 = len(m.f)
    hull(m, [(7.36, [(0, -1.02), (0.24 * jaw, -0.97), (0.38 * jaw, -0.5), (0.3, 0.05), (0, 0.15)]), (7.7, [(0, -1.08), (0.5 * jaw, -0.97), (0.7 * jaw, -0.4), (0.52, 0.36), (0, 0.46)]), (8.05, [(0, -1.09), (0.64, -0.95), (0.83, -0.3), (0.6, 0.56), (0, 0.68)]),
             (8.45, [(0, -1.07), (0.65, -0.95), (0.87, -0.2), (0.64, 0.62), (0, 0.76)]), (9.0, [(0, -1.03), (0.6, -0.92), (0.84, -0.2), (0.62, 0.64), (0, 0.76)]), (9.4, [(0, -0.6), (0.36, -0.5), (0.5, 0), (0.36, 0.4), (0, 0.5)])], "skin", H)
    skin = m.surface(f0)
    Z = lambda pts: [(x, z + eye) for x, z in pts]
    m.loft([[(-0.05, -1.03, 8.36), (0.05, -1.03, 8.36), (0, -1.1, 8.36)], [(-0.1, -1.03, 8.13), (0.1, -1.03, 8.13), (0, -1.2, 8.14)], [(-0.06, -1.03, 8.07), (0.06, -1.03, 8.07), (0, -1.08, 8.07)]], "skin", H)
    low = 0.19 - 0.1 * tired if low is None else low  # where the lid ends, over the middle of the eye
    lid = "lid" if tired else "skin"
    for s in (1, -1):
        side = (lambda q: q) if s > 0 else flip
        D = lambda pts, h, c, b=H, **kw: m.decal(skin, side(Z(pts)), h, c, b, **kw)
        if tired:
            D([(0.15, -0.14), (0.24, -0.29), (0.42, -0.35), (0.62, -0.29), (0.75, -0.14), (0.75, 0.0), (0.15, 0.0)], 0.02, "tired")
        if glow:
            D([(0.15, 0.0), (0.28, -0.115), (0.6, -0.08), (0.78, 0.08), (0.72, 0.2), (0.16, 0.16)], 0.03, "ink")
            glow.decal(skin, side(Z([(0.18, 0.02), (0.3, -0.085), (0.59, -0.05), (0.73, 0.075), (0.68, 0.18), (0.19, 0.14)])), 0.055, "iris", "Eyes")
        else:
            D([(0.16, 0.0), (0.22, -0.15), (0.35, -0.22), (0.55, -0.22), (0.68, -0.13), (0.73, 0.02), (0.7, 0.17), (0.42, 0.22), (0.18, 0.15)], 0.04, "white")
            D([(0.32, -0.12), (0.4, -0.18), (0.5, -0.18), (0.58, -0.1), (0.6, 0.02), (0.57, 0.19), (0.33, 0.19), (0.3, 0.02)], 0.055, "iris", "Eyes")
            D([(0.4, -0.08), (0.5, -0.08), (0.53, 0.02), (0.5, 0.12), (0.4, 0.12), (0.37, 0.02)], 0.072, "ink", "Eyes")
        D([(0.13, low - 0.03), (0.43, low + 0.01), (0.76, low - 0.04), (0.76, 0.3), (0.44, 0.36), (0.13, 0.28)], 0.095, lid, "Lids")
        D([(0.11, low - 0.05), (0.43, low - 0.03), (0.77, low - 0.09), (0.82, low + 0.02), (0.44, low + 0.045), (0.11, low + 0.02)], 0.12, "ink", "Lids")
        a, b = 0.37 - 0.12 * stern, 0.41 + 0.08 * stern
        D([(0.13, a), (0.44, b), (0.78, b - 0.08 + 0.1 * stern), (0.8, b + 0.03 + 0.1 * stern), (0.44, b + 0.14), (0.13, a + 0.14)], 0.13, "brow", "Brows")
        ear(m, s)
        z = 7.86 - eye
        D([(0.0, z), (0.12, z), (0.25, z - 0.025), (0.25, z - 0.065), (0.12, z - 0.045), (0.0, z - 0.045)], 0.035, "lip", "Mouth_L" if s > 0 else "Mouth_R")
    return skin


def place_head(*meshes):
    """Everything that belongs to the head alone goes to its height and size."""
    for d in meshes:
        for i, w in enumerate(d.w):
            if set(w) <= FACE:
                d.v[i] = set_head(d.v[i])


# An open coat. The figure gives COAT (height -> half width, front, back), WAIST (where chest and spine meet) and SKIRT (where the skirt starts, how long it is).
def on(a, z, out=0.0):
    """A point of the coat; a = 0 in front, then to his left."""
    for p, q in zip(COAT, COAT[1:]):
        if z >= q[0]:
            break
    t = min(1.0, max(0.0, (p[0] - z) / (p[0] - q[0])))
    rx, f, b = (lerp(x, y, t) + out for x, y in zip(p[1:], q[1:]))
    c = math.cos(a)
    return V((rx * math.sin(a), -(f if c > 0 else b) * c, z))


def upper_w(z):
    c = smooth((z - WAIST) / 0.7)
    return {"Chest": c + 1e-4, "Spine": 1 - c + 1e-4}


def tail_w(a, z):
    """The skirt of the coat hangs on four chains: two in front, one behind, and it feels the thighs."""
    t = (SKIRT[0] - z) / SKIRT[1]
    s = "L" if math.sin(a) >= 0 else "R"
    back = smooth((-math.cos(a) - 0.1) / 0.8)
    top, low = smooth(t / 0.4), smooth((t - 0.35) / 0.5)
    th = 0.28 * smooth(t / 0.6) * (1 - 0.6 * back)
    w = {"Hips": 1 - top, f"Coat_{s}": top * (1 - low) * (1 - back), f"CoatB_{s}": top * low * (1 - back), "Tail": top * (1 - low) * back, "TailB": top * low * back}
    w = {b: x * (1 - th) for b, x in w.items()}
    w[f"Thigh_{s}"] = th
    w = dict(sorted(w.items(), key=lambda q: -q[1])[:4])
    n = sum(w.values())
    return {b: x / n for b, x in w.items() if x > 1e-3}


def flames(g, at, w, end, tongues, hem, off, color="flame"):
    """A burning hem: a glowing border with tongues of flame that lie on the cloth. at(k, z) = a point of it, w(k, z) = its weights, k = 0 .. end along the hem."""
    ks, top, step = [0.0], [0.9 * min(tongues)], (end - 0.6) / len(tongues)
    for i, h in enumerate(tongues):
        for u, z in ((0.0, 0.3), (0.34, 0.42), (0.62, h * 0.55), (0.98, h), (0.9, h * 0.5), (1.12, 0.36)):
            ks.append(0.12 + step * (i + u))
            top.append(z)
    ks, top = ks + [end], [hem + 0.04 + z for z in top] + [hem + 0.34]
    base = [end * i / (len(ks) - 1) for i in range(len(ks))]
    rows = [list(zip(ks, top)), [(k, hem + 0.16) for k in base], [(k, hem) for k in base]]
    g.drape([[at(k, z) for k, z in r] for r in rows], off, lambda i, k: color, color, [[w(k, z) for k, z in r] for r in rows], closed=False)
