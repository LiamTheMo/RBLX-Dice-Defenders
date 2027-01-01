"""Shared body parts for the World 4 enemies. exec() after w3/kit.py.
Palette entries: one hex = that exact colour; a tuple (light, base, shade, deep) = picked per facet from the way it faces."""

LIGHT = V((-0.22, -0.3, 0.93)).normalized()  # upper right of the character, like the sheets


def body_object(sc, name, data, palette, rig, glow=0.0):
    flat = {k: v if isinstance(v, str) else v[1] for k, v in palette.items()}
    ob = to_object(sc, name, data, flat, rig, glow)
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    names = [x.name[2:] for x in me.materials]
    slot = {}
    for p in me.polygons:
        k = names[p.material_index]
        if isinstance(palette[k], str):
            continue
        a = p.normal.dot(LIGHT)
        t = 0 if a > 0.62 else 1 if a > 0.02 else 2 if a > -0.55 else 3
        if t == 1:
            continue
        if (k, t) not in slot:
            me.materials.append(material(f"M_{k}_{t}", hexrgb(palette[k][t]), glow))
            slot[k, t] = len(me.materials) - 1
        p.material_index = slot[k, t]
    return ob


def human(hips, chest, neck, crown, shoulder, elbow, wrist, knuckle, tip, hip, knee, ankle, toe, spine=None, extra=None):
    """Bones of a two-legged figure; the joints are given for the character's left (+X)."""
    b = {"Root": (None, (0, 0, 0), (0, 0, 0.8)), "Hips": ("Root", hips, spine or chest)}
    if spine:
        b["Spine"] = ("Hips", spine, chest)
    b["Chest"] = ("Spine" if spine else "Hips", chest, neck)
    b["Head"] = ("Chest", neck, crown)
    for s, n in ((1, "L"), (-1, "R")):
        q = lambda p: (p[0] * s, p[1], p[2])
        for bone, parent, h, t in (("UpperArm", "Chest", shoulder, elbow), ("Forearm", "UpperArm", elbow, wrist), ("Hand", "Forearm", wrist, knuckle), ("Fingers", "Hand", knuckle, tip),
                                   ("Thigh", "Hips", hip, knee), ("Shin", "Thigh", knee, ankle), ("Foot", "Shin", ankle, toe)):
            b[f"{bone}_{n}"] = (parent if parent in ("Chest", "Hips") else f"{parent}_{n}", q(h), q(t))
    b.update(extra or {})
    return b


def strip(m, pts, normals, half, h, color, w):
    """A raised flat band through 3D points; normals = outward direction at each point."""
    m.limb(pts, [(half * 1.414, h * 1.414)] * len(pts), color, w, up=normals, n=4, rot=math.pi / 4)


def loops(m, rings, color, w, cap0=True, cap1=True, colors=None):
    """Loft of rings that are turned half a side against each other: every side becomes a triangle, the chiselled look of the sheets."""
    ids = [m.verts(r, w[i] if isinstance(w, list) else w) for i, r in enumerate(rings)]
    for i in range(len(ids) - 1):
        a, b, n = ids[i], ids[i + 1], max(len(ids[i]), len(ids[i + 1]))
        for k in range(n):
            j = (k + 1) % n
            col = colors(i, k) if colors else color
            if len(a) == 1:
                m.face((a[0], b[j], b[k]), col)
            elif len(b) == 1:
                m.face((a[k], a[j], b[0]), col)
            elif i % 2:
                m.face((a[k], b[j], b[k]), col)
                m.face((a[k], a[j], b[j]), col)
            else:
                m.face((a[k], a[j], b[k]), col)
                m.face((a[j], b[j], b[k]), col)
    if cap0 and len(ids[0]) > 2:
        m.face(ids[0][::-1], color)
    if cap1 and len(ids[-1]) > 2:
        m.face(ids[-1], color)


def flesh(m, path, sizes, color, w, up=(0, -1, 0), n=6, rot=0.0, **kw):
    """Mesh.limb with turned rings."""
    path, rings = [V(p) for p in path], []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        u = V(up[i]) if isinstance(up, list) else V(up)
        u = (u - t * u.dot(t)).normalized()
        s = t.cross(u)
        a, b = sizes[i]
        r = rot + (math.pi / n if i % 2 else 0)
        rings.append([p] if a <= 0 else [p + s * (a * math.cos(r + math.tau * k / n)) + u * (b * math.sin(r + math.tau * k / n)) for k in range(n)])
    loops(m, rings, color, w, **kw)


def hull(m, rows, color, w, colors=None, cap0=True, cap1=True):
    """Symmetric body from half outlines. rows: [(z, [(x, y[, dz]), ...])] with the first and last point on the centre line (x 0), front to back.
    colors(row, column, side) with column 0 at the front."""
    rings = []
    for z, half in rows:
        h = [(p + (0,))[:3] for p in half]
        rings.append([(x, y, z + d) for x, y, d in h] + [(-x, y, z + d) for x, y, d in h[-2:0:-1]])
    n = len(rings[0])
    c = None
    if colors:
        c = lambda i, k: colors(i, k if k < n // 2 else n - 1 - k, 1 if k < n // 2 else -1)
    return m.loft(rings, color, w, cap0=cap0, cap1=cap1, colors=c)


def hand(m, s, nm, o, k, color, claw=None, fingers=4, turn=0.0, spread=0.0):
    """A big half-closed hand under the wrist `o`; the thumb is at the front. claw = colour of the nails."""
    HA, FI, FA = f"Hand_{nm}", f"Fingers_{nm}", f"Forearm_{nm}"
    R = Matrix.Rotation(turn, 3, "X")
    P = lambda *q: [mx(V(o) + R @ (V(p) * k), s) for p in q]
    z = lambda *q: [(a * k, b * k) for a, b in q]
    m.limb(P((0, 0, 0.18), (0.04, 0, -0.18), (0.1, -0.02, -0.6), (0.08, 0, -1.08)), z((0.36, 0.44), (0.5, 0.7), (0.52, 0.84), (0.34, 0.8)), color, [{FA: 0.5, HA: 0.5}, HA, HA, HA], up=(0, -1, 0), n=8, rot=math.pi / 8)
    for i in range(fingers):
        f = (i + 0.5) / fingers * 2 - 1
        y, a, d = 0.62 * f, (0.8 if claw else 1.08) / fingers, spread * f
        if claw:
            q = [(0.16, y, -0.95), (0.2, y * 1.05 + d * 0.5, -1.5), (-0.02, y * 1.05 + d, -1.92)]
            m.limb(P(*q), z((a, a), (a * 0.95, a * 0.95), (a * 0.8, a * 0.8)), color, [HA, FI, FI], n=5)
            m.limb(P((0.02, q[2][1], -1.86), (-0.06, q[2][1] + d * 0.2, -2.12), (-0.3, q[2][1] + d * 0.4, -2.55)), z((a * 0.9, a * 0.9), (a, a), (0, 0)), claw, FI, n=5)
        else:
            m.limb(P((0.18, y, -0.95), (0.16, y * 0.98, -1.45), (-0.2, y * 0.95, -1.74), (-0.68, y * 0.93, -1.56)), z((a, a), (a, a * 1.1), (a * 0.98, a * 1.1), (a * 0.8, a * 0.9)), color, [HA, FI, FI, FI], n=4, rot=math.pi / 4)
    t = [(-0.22, -0.5, -0.3), (-0.68, -0.68, -0.72), (-0.8, -0.66, -1.26)]
    m.limb(P(*t), z(*((0.24, 0.26), (0.25, 0.26), (0.16, 0.18)) if claw else ((0.34, 0.36), (0.36, 0.36), (0.27, 0.28))), color, HA, up=(0, -1, 0), n=5 if claw else 4, rot=math.pi / 4)
    if claw:
        m.limb(P((-0.78, -0.66, -1.16), (-0.82, -0.66, -1.42), (-0.78, -0.64, -1.95)), z((0.17, 0.17), (0.19, 0.19), (0, 0)), claw, HA, n=5)


def mitten(m, s, nm, o, k, color):
    """The blocky fist of the human figures: palm, folded fingers in one slab, thumb."""
    HA, FI, FA = f"Hand_{nm}", f"Fingers_{nm}", f"Forearm_{nm}"
    P = lambda *q: [mx(V(o) + V(p) * k, s) for p in q]
    z = lambda *q: [(a * k * 1.414, b * k * 1.414) for a, b in q]
    kw = dict(up=(0, -1, 0), n=4, rot=math.pi / 4)
    m.limb(P((-0.02, 0, 0.1), (0.02, 0, -0.12), (0.1, 0, -0.62)), z((0.32, 0.36), (0.42, 0.46), (0.36, 0.46)), color, [{FA: 0.5, HA: 0.5}, HA, HA], **kw)
    m.limb(P((0.12, 0.02, -0.56), (0.08, 0.02, -0.98), (-0.3, 0.02, -1.02)), z((0.32, 0.44), (0.26, 0.42), (0.17, 0.38)), color, [HA, FI, FI], **kw)
    m.limb(P((-0.3, -0.3, -0.2), (-0.5, -0.36, -0.46), (-0.44, -0.4, -0.78)), z((0.15, 0.18), (0.16, 0.18), (0.12, 0.15)), color, HA, **kw)


def lines(m, skin, pts, half, color, bone, h=0.03, **kw):
    """A drawn line over the facets, one piece per stretch so sharp corners stay clean."""
    for a, b in zip(pts, pts[1:]):
        d = (V(b) - V(a)).normalized() * half * 0.9
        m.decal(skin, band([tuple(V(a) - d), tuple(V(b) + d)], half), h, color, bone, **kw)


def hexagon(x, y, r, turn=math.pi / 6):
    return [(x + r * math.cos(turn + math.tau * k / 6), y + r * math.sin(turn + math.tau * k / 6)) for k in range(6)]


def foot(m, s, nm, sec, color, toes=(), w=None):
    """sec: (y, centre x, half width, top height, taper) from heel to front; toes: (path, half, height) limbs."""
    P = lambda *q: [mx(p, s) for p in q]
    FO = w or f"Foot_{nm}"
    m.loft([P((x - a, y, 0), (x + a, y, 0), (x + a * k, y, z * 0.8), (x + a * k * 0.55, y, z), (x - a * k * 0.55, y, z), (x - a * k, y, z * 0.8)) for y, x, a, z, k in sec], color, FO)
    for path, a, h in toes:
        n = len(path)
        rings = []
        for i, p in enumerate(path):
            d = (V(path[min(i + 1, n - 1)]) - V(path[max(i - 1, 0)]))
            d = V((-d.y, d.x, 0)).normalized()
            hh, aa = (h[i], a[i])
            rings.append(P(*[V((p[0], p[1], 0)) + d * aa * x + V((0, 0, z)) for x, z in ((-1, 0), (1, 0), (0.95, hh * 0.75), (0.5, hh), (-0.5, hh), (-0.95, hh * 0.75))]))
        m.loft(rings, color, FO)


def oval_ring(z, cx, cy, rx, ry, n=8, turn=0.0):
    """Level ring, point 0 at the front, turned by `turn` sides."""
    return [V((cx + rx * math.sin(math.tau * (k + turn) / n), cy - ry * math.cos(math.tau * (k + turn) / n), z)) for k in range(n)]


def trouser(m, s, rows, color, n=8):
    """Baggy leg with the big triangular folds of the sheets. rows: (z, cx, cy, rx, ry, weight) waist to cuff."""
    loops(m, [[mx(p, s) for p in oval_ring(z, cx, cy, rx, ry, n, 0.5 * (i % 2))] for i, (z, cx, cy, rx, ry, _) in enumerate(rows)], color, [r[5] for r in rows])


def arm(m, s, nm, path, sizes, color, root="Chest", n=7):
    """Shoulder to wrist in two swollen pieces; path/sizes: five points of the upper arm, then five of the forearm."""
    UA, FA, HA = f"UpperArm_{nm}", f"Forearm_{nm}", f"Hand_{nm}"
    P = [mx(p, s) for p in path]
    flesh(m, P[:5], sizes[:5], color, [root, {root: 0.4, UA: 0.6}, UA, UA, {UA: 0.6, FA: 0.4}], n=n)
    flesh(m, P[5:], sizes[5:], color, [{UA: 0.6, FA: 0.4}, FA, FA, FA, {FA: 0.6, HA: 0.4}], n=n)


def torso(m, color, W, top, peak, under, waist, ww, low, depth=1.0, trap=0.4, bones=("Chest", "Spine", "Hips"), abs_rows=2, colors=None):
    """Broad chest with cut pectorals, shoulder blades, spine groove and stomach blocks. W / ww = half width at the chest / waist;
    top, peak, under, waist, low = heights of the neck base, the fullest part of the chest, its lower edge, the waist and the hidden end."""
    C, S, H = bones
    q = lambda *pts: [(x, y * depth, *r) for x, y, *r in pts]
    rows, w = [], []

    def row(z, weight, *pts):
        rows.append((z, q(*pts)))
        w.append(weight)
    h = top - peak
    row(top, C, (0, -0.34), (trap * 0.6, -0.36), (trap, -0.2), (trap * 1.35, 0.12), (trap * 0.8, 0.6), (0, 0.6))
    row(peak + h * 0.52, C, (0, -0.74, -0.05), (0.42 * W, -0.84, 0.04), (0.74 * W, -0.62, 0.06), (0.98 * W, 0.0, 0.05), (0.6 * W, 0.86, 0.1), (0, 0.72))
    row(peak, C, (0, -0.96, -0.06), (0.3 * W, -1.18, -0.1), (0.68 * W, -1.12, 0.06), (1.03 * W, -0.36, 0.14), (0.8 * W, 0.86, 0.12), (0, 0.72))
    row(under, C, (0, -0.96, 0.02), (0.3 * W, -1.16, -0.08), (0.68 * W, -1.04, 0.1), (0.98 * W, -0.4, 0.24), (0.86 * W, 0.7, 0.16), (0, 0.62))
    row(under - 0.12, C, (0, -0.8, 0.04), (0.3 * W, -0.86, -0.02), (0.62 * W, -0.74, 0.12), (0.93 * W, -0.32, 0.18), (0.8 * W, 0.62, 0.1), (0, 0.56))
    for i in range(abs_rows):
        z0 = lerp(under - 0.12, waist, (i + 0.55) / abs_rows)
        z1 = lerp(under - 0.12, waist, (i + 1) / abs_rows)
        f = lambda z: smooth((under - z) / (under - waist)) if under > waist else 1
        for z, b in ((z0, 0.07), (z1, 0.0)):
            x = lerp(0.93 * W, ww, f(z))
            weight = C if z > lerp(waist, under, 0.6) else S
            row(z, weight, (0, -0.75 - b * 0.3, -0.05), (0.4 * ww, -0.8 - b), (0.74 * ww, -0.64, 0.12), (x, -0.22, 0.1), (0.82 * x, 0.52), (0, 0.5))
    row(low, H, (0, -0.76), (0.42 * ww, -0.76), (0.72 * ww, -0.62), (ww, -0.22), (0.82 * ww, 0.5), (0, 0.48))
    f0 = len(m.f)
    hull(m, rows, color, w, colors=colors)
    return m.surface(f0)


def grin(m, skin, top, low, teeth, bone, gum="ink", enamel="tooth", h=0.05, inset=0.05, rows=1, view=(0, -1, 0), at=(0, 0, 0), x0=None, x1=None):
    """A wide mouth between two curves z = top(x), low(x) for x in x0..x1, with `teeth` columns."""
    xs = [lerp(x0, x1, i / 8) for i in range(9)]
    kw = dict(view=view, at=at)
    m.decal(skin, [(x, low(x)) for x in xs] + [(x, top(x)) for x in xs[::-1] if top(x) - low(x) > 0.01], h, gum, bone, **kw)
    for i in range(teeth):
        a, b = lerp(x0, x1, (i + 0.09) / teeth) + (inset if i == 0 else 0), lerp(x0, x1, (i + 0.91) / teeth) - (inset if i == teeth - 1 else 0)
        for r in range(rows):
            f = lambda x, t: lerp(low(x) + inset, top(x) - inset, t)
            t0, t1 = r / rows + (0.03 if r else 0), (r + 1) / rows - (0.03 if r < rows - 1 else 0)
            q = [(a, f(a, t0)), (b, f(b, t0)), (b, f(b, t1)), (a, f(a, t1))]
            if min(q[3][1] - q[0][1], q[2][1] - q[1][1]) > 0.02:
                m.decal(skin, q, h + 0.05, enamel, bone, sink=0.0, **kw)


def finish_build(m, g=None):
    """The end of every build(): scene, rig, meshes, stage."""
    sc = fresh(NAME)
    rig = armature(sc, "Armature", BONES)
    body = body_object(sc, NAME, m, PAL, rig)
    glow = body_object(sc, NAME + "_Glow", g, PAL, rig, glow=1.0) if g and g.f else None
    stage(sc)
    return sc, rig, body, glow


def chisel(m, f0, amt=0.1):
    """Breaks the level bands of a lofted body since face f0: vertices move a little (the same on both sides), quads become triangles."""
    seen = set()
    for f in m.f[f0:]:
        seen.update(f)
    for i in seen:
        p = m.v[i]
        q = 12.9 * round(abs(p.x), 2) + 78.2 * round(p.y, 2) + 37.7 * round(p.z, 2)
        r = lambda k: (math.sin(q * k) * 43758.5) % 2 - 1
        m.v[i] = p + V((math.copysign(r(1.0) * amt, p.x) * (abs(p.x) > 0.05), r(1.7) * amt * 0.6, r(2.3) * amt * 1.6))
    fs, cs = m.f[f0:], m.c[f0:]
    del m.f[f0:], m.c[f0:]
    for k, (f, c) in enumerate(zip(fs, cs)):
        if len(f) != 4:
            m.face(f, c)
            continue
        a, b, d, e = f
        flat = sum(m.v[i].x for i in f) > 0  # mirrored split on the other side
        for t in ((a, b, d), (a, d, e)) if (k % 2 == 0) == flat else ((a, b, e), (b, d, e)):
            m.face(t, c)
