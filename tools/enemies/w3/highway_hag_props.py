"""Highway Hag's one-colour effect meshes (studs, in game size): HagKnot (hair knot), HagLantern (toll lantern), HagCoin (spiral coin), HagWrap
(hair bound round a die). exec() after kit.py; build_props() -> (scene, {name: object})."""


def _ring(n, r, z, phase=0.0, sq=1.0):
    return [(r * math.cos(math.tau * i / n + phase), r * sq * math.sin(math.tau * i / n + phase), z) for i in range(n)]


def _knot(m):
    for layer, (n, r0, r1, z0, z1, wd) in enumerate(((9, 0.75, 2.0, 0.1, 0.35, 0.95), (7, 0.6, 1.45, 0.45, 1.0, 0.85))):
        for i in range(n):
            a = math.tau * (i + 0.5 * layer) / n
            p = lambda r, da, z: V((r * math.cos(a + da), r * math.sin(a + da), z))
            m.lock(p(r0, 0, z0), p((r0 + r1) / 2, 0.32, z1 + 0.25), p(r1, 0.95, z1 - 0.12), wd, 0.36, "a", "x", out=p(0.3, 0.2, 1.0))
    m.loft([_ring(8, 0.9, -0.35), _ring(8, 1.25, 0.05), _ring(8, 0.85, 0.5)], "a", "x")


def _box(m, x, y, z0, z1, x1=None, y1=None):
    x1, y1 = x1 or x, y1 or y
    m.loft([[(-x, -y, z0), (x, -y, z0), (x, y, z0), (-x, y, z0)], [(-x1, -y1, z1), (x1, -y1, z1), (x1, y1, z1), (-x1, y1, z1)]], "a", "x")


def _lantern(m):
    _box(m, 1.15, 1.15, 0, 0.35)
    _box(m, 0.95, 0.95, 0.35, 0.7, 0.5, 0.5)
    _box(m, 0.42, 0.42, 0.7, 2.0, 0.36, 0.36)
    _box(m, 0.5, 0.5, 2.0, 2.35, 1.05, 1.05)
    _box(m, 1.05, 1.05, 2.35, 2.55)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = [(sx * 0.78 + dx, sy * 0.78 + dy) for dx, dy in ((-0.13, -0.13), (0.13, -0.13), (0.13, 0.13), (-0.13, 0.13))]
            m.loft([[(x, y, 2.55) for x, y in c], [(x, y, 3.85) for x, y in c]], "a", "x")
    _box(m, 1.0, 1.0, 3.85, 4.0)
    # hipped roof with lifted corners
    lo = [(1.55 * x * k, 1.55 * y * k, z) for x, y, k, z in ((-1, -1, 1, 4.22), (0, -1, .92, 4.0), (1, -1, 1, 4.22), (1, 0, .92, 4.0), (1, 1, 1, 4.22), (0, 1, .92, 4.0), (-1, 1, 1, 4.22), (-1, 0, .92, 4.0))]
    m.loft([lo, [(x * 0.97, y * 0.97, z + 0.16) for x, y, z in lo], [(x * 0.34, y * 0.34, 4.85) for x, y, z in lo]], "a", "x")
    m.octa((0, 0, 5.15), 0.28, 0.28, 0.42, "a", "x")


def _coin(m):
    m.loft([_ring(8, 1.35, -0.2, math.pi / 8), _ring(8, 1.55, -0.08, math.pi / 8), _ring(8, 1.55, 0.08, math.pi / 8), _ring(8, 1.35, 0.2, math.pi / 8)], "a", "x")
    for s in (-1, 1):  # the belt buckle's square spiral, raised on both faces
        pts = [(0.98, -0.3), (0.98, 0.72), (0.6, 0.98), (-0.62, 0.98), (-0.98, 0.62), (-0.98, -0.62), (-0.62, -0.98), (0.3, -0.98), (0.52, -0.72), (0.52, 0.16), (0.2, 0.42), (-0.24, 0.42), (-0.42, 0.1), (-0.3, -0.3)]
        m.limb([(x * s, y, s * 0.27) for x, y in pts], [(0.13, 0.1)] * len(pts), "a", "x", up=(0, 0, 1), n=4, rot=math.pi / 4)


def _wrap(m):
    for k, (tilt, turn, z) in enumerate(((14, 0, -0.95), (-16, 70, -0.1), (12, 150, 0.8), (-34, 210, 0.0))):
        rot = Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.radians(tilt), 3, "X")
        n, rings = 14, []
        for i in range(n):
            a = math.tau * i / n
            u = V((math.cos(a), math.sin(a), 0))
            r = 2.95 + 0.12 * (i % 2) + 0.05 * k
            half = 0.42 + 0.14 * math.sin(a * 2 + k)
            rings.append([rot @ (u * (r + dr)) + V((0, 0, z + dz)) for dr, dz in ((0, -half), (0.32, 0), (0, half), (-0.1, 0))])
        ids = [m.verts(r, "x") for r in rings]
        for i in range(n):
            a, b = ids[i], ids[(i + 1) % n]
            for j in range(4):
                m.face((a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]), "a")


def build_props():
    sc = fresh("HagProps")
    out = {}
    for i, (name, fn, color) in enumerate((("HagKnot", _knot, "ECE4EC"), ("HagLantern", _lantern, "6E6480"), ("HagCoin", _coin, "F0AE32"), ("HagWrap", _wrap, "ECE4EC"))):
        m = Mesh()
        fn(m)
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in m.v], [], m.f)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(material("M_" + name, hexrgb(color)))
        ob = bpy.data.objects.new(name, me)
        sc.collection.objects.link(ob)
        ob.location.x = 0
        out[name] = ob
    stage(sc)
    return sc, out
