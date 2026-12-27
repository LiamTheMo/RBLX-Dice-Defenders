"""OAT: the throne hall of the drop film of S04 (Play/DropFilms/S04), in studs at the scale of the bosses (the knight is 12 tall), foot at the
origin, front to -Y. The hall runs down -Y: pillars at x = 26, walls at x = 50, a bay every 36. What his one cut goes through comes in two halves
(Low, Top; same origin) with the hot rim of the cut between them (Edge). Glow = lights of the piece before (Neon), same origin."""
import random

import bmesh

from .kit import MOVE, ROT, Matrix, Prop, V, math, ramp_uv

SIZE = lambda s: Matrix.Scale(s, 4)
NAVE, BAY = 26, 36


# ---- cutting ------------------------------------------------------------------------------------------------------------------

def _cut(draw, at, roll, pitch, top):
    """bmesh of one side of the cut, closed; and the faces that close it."""
    p = Prop()
    draw(p)
    bm = bmesh.new()
    ly = bm.loops.layers.uv.new("UVMap")
    for f, uv in zip(p.f, p.uv):
        g = bm.faces.new([bm.verts.new(p.v[i]) for i in f])
        for l, u in zip(g.loops, uv):
            l[ly].uv = u
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    no = ROT(roll, "Y").to_3x3() @ ROT(pitch, "X").to_3x3() @ V((0, 0, 1))
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4, plane_co=V(at), plane_no=no, clear_inner=top, clear_outer=not top)
    old = set(bm.faces)
    bmesh.ops.holes_fill(bm, edges=[e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)], sides=0)
    new = [f for f in bm.faces if f not in old]
    for f in new:
        for l in f.loops:
            l[ly].uv = ramp_uv("slate", 0.16)
    return bm, ly, new, no


def halves(name, draw, at, roll, pitch=0, edge=True):
    def half(top):
        def f(m):
            bm, ly, _, _ = _cut(draw, at, roll, pitch, top)
            for g in bm.faces:
                m.face([v.co for v in g.verts], [tuple(l[ly].uv) for l in g.loops])
            bm.free()
        return f

    def rim(m):
        bm, _, new, no = _cut(draw, at, roll, pitch, False)
        hot = m.g("fire", 0.9)
        for g in new:
            c = g.calc_center_median()
            o, i = [c + (v.co - c) * 1.03 for v in g.verts], [c + (v.co - c) * 0.9 for v in g.verts]
            n = len(o)
            for s in (0.07, -0.07):
                for j in range(n):
                    m.face([p + no * s for p in (o[j], o[(j + 1) % n], i[(j + 1) % n], i[j])], hot)
            for j in range(n):
                m.face([o[j] + no * 0.07, o[(j + 1) % n] + no * 0.07, o[(j + 1) % n] - no * 0.07, o[j] - no * 0.07], hot)
        bm.free()
    out = {name + "Low": half(False), name + "Top": half(True)}
    return {**out, name + "Edge": rim} if edge else out


# ---- small shapes ------------------------------------------------------------------------------------------------------------

def pointed(w, z0, spring, apex, n=5):
    """Outline of a pointed arch, (x, z) from the left foot over the top to the right foot."""
    h = apex - spring
    c = (h * h - w * w) / (2 * w)  # each side is part of a circle round a point beyond the other foot
    end = math.acos(c / (w + c))
    right = [((w + c) * math.cos(end * i / n) - c, spring + (w + c) * math.sin(end * i / n)) for i in range(n + 1)]
    return [(-w, z0)] + [(-x, z) for x, z in right[:-1]] + [(0, apex)] + [(x, z) for x, z in reversed(right[:-1])] + [(w, z0)]


def frame(m, outer, inner, y, depth, row, u=0.5):
    for i in range(len(outer) - 1):
        a, b, c, d = outer[i], outer[i + 1], inner[i + 1], inner[i]
        m.slab([(a[0], y, a[1]), (b[0], y, b[1]), (c[0], y, c[1]), (d[0], y, d[1])], depth, row, None, u)


def petal(m, at, s, rng, rows=("crimson", "red")):
    """A bent petal: four triangles."""
    R = Matrix.Rotation(rng.uniform(0, 6.28), 4, V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized())
    q = [V(at) + R @ (V(p) * s) for p in ((0, -0.55, 0), (0.42, 0.05, 0.2), (0, 0.6, 0.04), (-0.42, 0.05, 0.2))]
    n = R @ V((0, 0, 1)) * 0.05 * s
    row, u = rows[rng.randrange(len(rows))], rng.uniform(0.3, 0.75)
    for k in (1, -1):
        m.face([q[0] + n * k, q[1] + n * k, q[2] + n * k], [m.g(row, u - 0.2), m.g(row, u), m.g(row, u + 0.15)])
        m.face([q[0] + n * k, q[2] + n * k, q[3] + n * k], [m.g(row, u - 0.2), m.g(row, u + 0.15), m.g(row, u - 0.08)])


def rose(m, c, r, d=(0, -1, 0.3), seed=0):
    d = V(d).normalized()
    s = d.orthogonal().normalized()
    t = d.cross(s)
    c = V(c)
    for ring, (n, ro, h, u) in enumerate(((6, 1.0, 0.1, 0.34), (5, 0.72, 0.42, 0.5), (3, 0.4, 0.7, 0.66))):
        for i in range(n):
            a = math.tau * i / n + ring * 0.6 + seed
            e, f = s * math.cos(a) + t * math.sin(a), t * math.cos(a) - s * math.sin(a)
            w = math.tau * ro / n * 0.62
            p = [c, c + (e * ro * 0.7 + d * h - f * w * 0.95) * r, c + (e * ro + d * (h + 0.1)) * r, c + (e * ro * 0.7 + d * h + f * w * 0.95) * r]
            b = c - d * r * 0.25
            m.face(p, [m.g("crimson", u - 0.24), m.g("crimson", u), m.g("red", u + 0.02), m.g("crimson", u + 0.08)])
            for q in ([b, p[3], p[2], p[1]], [c, p[1], b], [c, b, p[3]]):  # closed behind, or its faces turn inside out
                m.face(q, m.g("wine", 0.5))


def candle(m, c, h, r=0.5):
    x, y, z = c
    m.lathe([(0, h, "bone"), (r * 0.8, h + 0.12, "bone"), (r * 1.05, h - 0.3, "bone"), (r * 0.95, h * 0.5, "bone"), (r * 1.2, 0, "bone"), (0, 0, "bone")], 6, (x, y, z), u=0.44)
    m.box((x + r * 0.9, y - 0.1, z + h * 0.62), (0.22, 0.3, h * 0.5), "bone", 0.55)


def fire(m, c, h=1.5, w=0.62):
    m.flame(c, h, w, 0.14, ("sun", "fire"), lo=0.5)
    m.flame(c, h * 0.8, w * 0.8, -0.1, ("sun", "fire"), normal=(1, 0, 0), lo=0.5)


# ---- the hall ----------------------------------------------------------------------------------------------------------------

def pillar(m):  # 57 tall
    m.box((0, 0, 1.2), (11.4, 11.4, 2.4), "slate", 0.34, chamfer=0.1)
    m.box((0, 0, 3.4), (9.8, 9.8, 2.2), "slate", 0.42, chamfer=0.14)
    m.lathe([(0, 9.4, "slate"), (3.6, 9.4, "slate"), (4.7, 8.4, "slate"), (4.8, 7.6, "brass"), (4.2, 7, "brass"), (4.9, 6.2, "slate"), (5.1, 4.4, "slate"), (0, 4.4, "slate")], 8, turn=math.pi / 8, u=0.4)
    m.lathe([(0, 50, "slate"), (3, 50, "slate"), (3, 9, "slate"), (0, 9, "slate")], 8, turn=math.pi / 8, u=0.32)
    for i in range(8):
        a = math.tau * i / 8
        r = 0.9 if i % 2 == 0 else 0.6
        m.lathe([(0, 50, "slate"), (r, 50, "slate"), (r, 9, "slate"), (0, 9, "slate")], 6, (3.35 * math.cos(a), 3.35 * math.sin(a), 0), u=0.5)
    for z in (20.5, 36):
        m.lathe([(0, z + 1.5, "brass"), (4.2, z + 1.5, "brass"), (4.6, z + 0.9, "slate"), (4.6, z + 0.6, "brass"), (4.2, z, "brass"), (0, z, "brass")], 8, turn=math.pi / 8, u=0.42)
    m.lathe([(0, 57, "slate"), (6.6, 57, "slate"), (6.6, 55.4, "brass"), (6, 55, "slate"), (5.2, 53.6, "slate"), (3.9, 50.6, "brass"), (4.3, 50, "brass"), (4.1, 49.2, "slate"), (0, 49.2, "slate")], 8, turn=math.pi / 8, u=0.42)
    for i in range(8):  # leaves under the capital
        a = math.tau * (i + 0.5) / 8
        d = V((math.cos(a), math.sin(a), 0))
        m.leaf(d * 3.8 + V((0, 0, 50)), d * 6.7 + V((0, 0, 53.6)), (-d.y, d.x, 0), 2.6, d * 0.4 + V((0, 0, 0.9)), ("slate", "slate"), 0.3, 0.4, 0.85)
    for s in (-1, 1):  # his arms, towards the nave
        m.at(MOVE(s * 4.5, 0, 28.5) @ ROT(90 * s, "Z"))
        m.plate([(-2, 2.6), (2, 2.6), (2, -0.4), (0, -3), (-2, -0.4)], 0.8, "brass", 0.2, "wine", u=0.42)
        m.star(4, 1.6, 0.5, 1.3, "gold", None, u=0.45)
    m.at(Matrix())


def vault(m):  # from capital to capital over the nave (feet at z = 57), and the four ribs to the middle of the bays before and behind
    side = [(-8 + 34 * math.cos(math.radians(76.4 * i / 9)), 57 + 34 * math.sin(math.radians(76.4 * i / 9))) for i in range(10)]
    for s in (-1, 1):
        path = [(s * x, 0, z) for x, z in side]
        m.tube(path, [2.3] * 10, lambda t, k: m.g("slate", 0.2 + 0.09 * (k % 3) + 0.1 * t), 6)
        m.tube([(x, y, z - 2.2) for x, y, z in path], [0.7] * 10, lambda t, k: m.g("brass", 0.3 + 0.1 * (k % 2)), 4)
        for y in (-1, 1):
            m.tube([(s * x, y * (BAY / 2) * (i / 9) ** 1.1, z) for i, (x, z) in enumerate(side)], [1.3] * 10, lambda t, k: m.g("slate", 0.16 + 0.1 * (k % 3)), 5)
    m.box((0, 0, 89), (7, 7, 5), "slate", 0.4, chamfer=0.3)
    m.at(MOVE(0, 0, 86.4) @ ROT(90, "X"))
    m.star(8, 3.6, 2, 1.4, "brass", "gold")
    m.at(Matrix())


LANCET = lambda w, a: pointed(w, 17, 36, a)


def wall(m):  # one bay, 36 wide and 66 tall, 4 thick
    m.box((0, 2, 8.5), (36, 4, 17), "slate", 0.22)
    for s in (-1, 1):
        m.box((s * 12.75, 2, 41.5), (10.5, 4, 49), "slate", 0.22)
    top = LANCET(7.5, 50)[1:-1]
    k = len(top) // 2
    m.slab([(x, 2, z) for x, z in top[:k + 1]] + [(0, 2, 66), (-7.5, 2, 66)], 4, "slate", None, 0.22)
    m.slab([(x, 2, z) for x, z in top[k:]] + [(7.5, 2, 66), (0, 2, 66)], 4, "slate", None, 0.22)
    rng = random.Random(4)
    for _ in range(26):  # stones that stand out
        x, z = rng.uniform(-16, 16), rng.uniform(18, 58)
        if abs(x) > 10 or z > 53:
            w = rng.uniform(2, 4)
            m.box((min(max(x, -16), 16), -0.05, z), (w, 0.5, 1.7), "slate", rng.uniform(0.2, 0.36), chamfer=0.2)
    for i in (-1, 0, 1):  # blind arcade
        c = i * 11
        o, n = pointed(4.6, 1.6, 9, 14.6, 4), pointed(3.5, 1.6, 8.6, 13, 4)
        frame(m, [(x + c, z) for x, z in o], [(x + c, z) for x, z in n], -0.3, 1.4, "slate", 0.42)
        m.slab([(x + c, 0.02, z) for x, z in n], 0.3, "navy", None, 0.4)
        if i:
            m.plate([(c - 2, 9), (c + 2, 9), (c + 2, 6.6), (c, 3.8), (c - 2, 6.6)], 0.8, "brass", 0.2, "wine", y=-0.3, u=0.36)
        else:
            m.place(MOVE(0, -0.5, 10.6) @ ROT(180, "Y") @ SIZE(2), lambda p: p.sword(3.2, 0.5, ("steel", "iron"), "brass", "red"))
    for s in (-1.5, -0.5, 0.5, 1.5):
        m.lathe([(0, 9.4, "slate"), (1.1, 9.4, "slate"), (0.7, 8.4, "slate"), (0.7, 2.6, "slate"), (1.1, 1.6, "slate"), (0, 1.6, "slate")], 6, (s * 11, -0.8, 0), u=0.46)
    m.box((0, 1.2, 0.8), (36, 5.4, 1.6), "slate", 0.36, chamfer=0.2)
    m.box((0, 1.4, 16.3), (36, 5.2, 1.4), "slate", 0.44, chamfer=0.3)
    m.box((0, 1.4, 60.5), (36, 5.4, 1.8), "slate", 0.4, chamfer=0.3)
    m.box((0, 0.6, 17.3), (17, 1.2, 0.5), "brass", 0.4)
    for i in range(8):
        m.box((-15.75 + 4.5 * i, -0.4, 58.6), (1.6, 2.2, 2.2), "slate", 0.34, chamfer=0.2)
    frame(m, LANCET(9.2, 53), LANCET(7.5, 50), 0, 2.2, "slate", 0.46)
    frame(m, LANCET(7.7, 50.4), LANCET(7.0, 49.2), -0.9, 0.8, "brass", 0.4)
    m.box((0, 1.4, 27), (0.9, 1.4, 20), "slate", 0.4)
    for s in (-1, 1):
        sub = pointed(3.3, 30, 34, 40.5, 4)
        frame(m, [(s * 3.65 + x, z) for x, z in sub], [(s * 3.65 + x * 0.78, z - 0.7) for x, z in sub], 1.4, 1.2, "slate", 0.4)
    m.at(MOVE(0, 1.4, 42.6) @ ROT(90, "X"))
    m.hoop(3.5, 0.9, 0.7, "slate", 12, u=0.4)
    m.hoop(3.5, 0.9, -0.7, "slate", 12, u=0.4)
    m.at(Matrix())
    for z in (22, 27, 32):
        m.box((0, 1.4, z), (14.6, 0.7, 0.45), "iron", 0.5)
    for s in (-1, 1):  # half columns between the bays
        m.lathe([(0, 60, "slate"), (2.6, 60, "slate"), (1.7, 56, "slate"), (1.7, 4, "slate"), (2.6, 2.4, "slate"), (2.6, 0, "slate"), (0, 0, "slate")], 8, (s * 18, -0.4, 0), turn=math.pi / 8, u=0.4)


def glass(m):
    m.slab([(x, 2.4, z) for x, z in LANCET(7.4, 49.8)], 0.3, "ice", None, 0.6)


def glass_rose(m):  # a red rose in the round of every window
    for i in range(5):
        a = math.radians(90 + 72 * i)
        m.slab([(2.5 * r * math.cos(a + d), 2, 42.6 + 2.5 * r * math.sin(a + d)) for r, d in ((0.1, 0), (0.8, -0.55), (1, 0), (0.8, 0.55))], 0.3, "red", None, 0.6)


HUB = 47  # middle of the great window


def end_wall(m):  # behind the throne: 104 wide, 98 tall, the great round window in it
    n = 48
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1) / n

        def out(t):
            c, s = math.cos(t), math.sin(t)
            k = min(52 / abs(c) if abs(c) > 1e-6 else 1e9, (98 - HUB if s > 0 else HUB) / abs(s) if abs(s) > 1e-6 else 1e9)
            return c * k, HUB + s * k
        p, q = out(a), out(b)
        r, s = (21 * math.cos(a), HUB + 21 * math.sin(a)), (21 * math.cos(b), HUB + 21 * math.sin(b))
        for y in (0, 5):
            m.lit([(p[0], y, p[1]), (q[0], y, q[1]), (s[0], y, s[1]), (r[0], y, r[1])], "slate", (0, -1 if y == 0 else 1, 0), 0.2)
        m.lit([(r[0], 0, r[1]), (s[0], 0, s[1]), (s[0], 5, s[1]), (r[0], 5, r[1])], "slate", (-r[0], 0, HUB - r[1]), 0.5)
        m.lit([(p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], 5, q[1]), (p[0], 5, p[1])], "slate", (p[0], 0, p[1] - HUB), 0.3)
    base = MOVE(0, -0.2, HUB) @ ROT(90, "X")
    m.at(base)
    m.hoop(25.4, 4.6, 2.4, "slate", 36, u=0.42)
    m.hoop(21.4, 1, 2.6, "brass", 36, u=0.42)
    m.at(base @ MOVE(0, 0, -1.4))
    for z in (1, -1):
        m.hoop(8.4, 1.1, z, "slate", 20, u=0.42)
    m.hoop(9, 0.5, 1.3, "brass", 20, u=0.42)
    for i in range(12):
        m.at(base @ ROT(30 * i, "Z") @ MOVE(0, 0, -1.4))
        m.box((14.6, 0, 0), (12.6, 0.8, 1.2), "slate", 0.4)
        m.at(base @ ROT(30 * i + 15, "Z") @ MOVE(16.6, 0, -1.4))
        for z in (0.7, -0.7):
            m.hoop(3.9, 0.7, z, "slate", 10, u=0.42)
    m.at(Matrix())
    for x in (-49, -31, 31, 49):  # buttresses, each with a pinnacle
        m.box((x, -1.4, 38), (5, 4, 76), "slate", 0.32, chamfer=0.08)
        m.box((x, -2, 40), (6.4, 5, 2), "slate", 0.44, chamfer=0.2)
        m.box((x, -2, 3), (7, 5.4, 6), "slate", 0.4, chamfer=0.1)
        m.spike((x, -2, 76), (0, 0, 1), 3.2, 15, rows=("slate", "slate"), n=4, lo=0.4)
    m.box((0, -0.8, 18.4), (104, 3, 1.8), "slate", 0.42, chamfer=0.3)
    m.box((0, -0.8, 82), (104, 3, 1.6), "slate", 0.4, chamfer=0.3)
    for x in (-40, 40):
        o, i = pointed(5.4, 22, 44, 58), pointed(4.2, 23, 43, 55)
        frame(m, [(x + a, z) for a, z in o], [(x + a, z) for a, z in i], -0.4, 2, "slate", 0.44)
        m.slab([(x + a, -0.05, z) for a, z in i], 0.3, "navy", None, 0.3)
        m.place(MOVE(x, -1.2, 49) @ ROT(180, "Y") @ SIZE(5), lambda p: p.sword(4, 0.5, ("steel", "iron"), "brass", "red"))


def moon_glass(m):
    m.at(MOVE(0, 2.6, HUB) @ ROT(90, "X"))
    m.lathe([(0, 0.2, "ice"), (21.2, 0.2, "ice"), (21.2, -0.2, "ice"), (0, -0.2, "ice")], 36, u=0.6)
    m.at(Matrix())


def moon_rose(m):
    for ring, (r, n, w) in enumerate(((7, 5, 0.56), (4, 5, 0.5))):
        for i in range(n):
            a = math.radians(90 + 72 * i + 36 * ring)
            m.slab([(r * q * math.cos(a + d), 1.8 - ring, HUB + r * q * math.sin(a + d)) for q, d in ((0.12, 0), (0.66, -w), (0.94, -w * 0.55), (1, 0), (0.94, w * 0.55), (0.66, w))], 0.3, "red", None, 0.6)


def throne(m):  # on seven steps, 47 tall
    for i in range(7):
        w, d = 58 - 4.4 * i, 34 - 3.4 * i
        m.box((0, 0.9 * i, 0.6 + 1.2 * i), (w, d, 1.2), "slate", 0.3 + 0.03 * i, chamfer=0.12)
        m.box((0, 0.9 * i - d / 2 - 0.02, 1.05 + 1.2 * i), (w - 0.6, 0.3, 0.26), "brass", 0.42)
        m.box((0, 0.9 * i - d / 2 - 0.12, 0.6 + 1.2 * i), (11, 0.24, 1.24), "crimson", 0.26)
        m.box((0, 0.9 * i - d / 2 + 1.7, 1.26 + 1.2 * i), (11, 3.8, 0.16), "crimson", 0.4)
        for s in (-1, 1):
            m.box((s * 5.2, 0.9 * i - d / 2 + 1.7, 1.3 + 1.2 * i), (0.5, 3.8, 0.2), "gold", 0.36)
    T = MOVE(0, 6, 8.4)
    m.at(T)
    m.box((0, 0, 2.6), (12, 9, 5.2), "slate", 0.4, chamfer=0.1)
    m.box((0, -4.6, 2.6), (10, 0.4, 3.6), "brass", 0.4, chamfer=0.4)
    m.box((0, -0.6, 5.7), (9, 7.6, 1.4), "crimson", 0.4, chamfer=0.35)
    back = [(-6.2, 5), (6.2, 5), (6.6, 22), (5, 25), (3.4, 24), (2, 29), (0, 33), (-2, 29), (-3.4, 24), (-5, 25), (-6.6, 22)]
    m.plate(back, 2.4, "brass", 0.1, "wine", y=4, u=0.42)
    m.plate([(-4.6, 7), (4.6, 7), (4.8, 20), (0, 25), (-4.8, 20)], 1.2, "crimson", 0.1, "crimson", y=2.8, u=0.34)
    for x in (-3, -1, 1, 3):
        for z in (9.5, 13.5, 17.5):
            m.gem((x + (1 if (z == 13.5) else 0) * (1 if x < 3 else -7), 2.1, z), 0.34, 0.34, "gold", 4, u=0.5)
    for s in (-1, 1):
        m.box((s * 6.6, 3.8, 14), (2, 3, 19), "slate", 0.42, chamfer=0.15)
        m.spike((s * 6.6, 3.8, 23.5), (0, 0, 1), 1.7, 11, rows=("brass", "gold"), n=6, lo=0.3)
        m.gem((s * 6.6, 3.8, 23.6), 1.9, 1.2, "brass", 6)
        m.box((s * 5.9, -0.4, 9.4), (1.7, 8.6, 1.3), "brass", 0.42, chamfer=0.3)
        m.box((s * 5.9, -3.8, 7), (1.4, 1.4, 4), "slate", 0.45, chamfer=0.2)
        m.orb((s * 5.9, -4.4, 10.4), 1.3, "gold", 0)
        m.slab([(s * 7.4, 2.4, 22), (s * 10.4, 1.4, 20.6), (s * 11.6, 0.6, 9), (s * 13.4, 0, -4), (s * 8.6, 0.4, -5), (s * 7.6, 2, 8)], 0.5, "wine", "crimson", 0.5)
    for i in range(9):  # a sun of blades over it
        a = -72 + 18 * i
        m.place(MOVE(0, 4.4, 25) @ ROT(a, "Y") @ MOVE(0, 0, 4.6) @ SIZE(2.2 if i % 2 else 2.8), lambda p: p.sword(3.4, 0.5, ("steel", "iron"), "brass", "red", gw=0.9))
    m.gem((0, 2.4, 27.6), 1.5, 2.2, "red", 6, u=0.55)
    m.at(Matrix())


def banner(m):  # hangs from its bar at the origin: 13 wide, 42 long
    rng = random.Random(8)
    xs = [-6.5 + 13 * i / 12 for i in range(13)]
    end = lambda x: -42 + 6.5 * (1 - abs(x) / 6.5) - (1.4 if round(x * 3) % 2 else 0)
    wave = lambda x, t: (0.75 * math.sin(x * 1.45 + 2.2 * t) + 0.25 * math.sin(x * 3.1)) * (0.35 + 0.65 * t)
    P = [[V((x, wave(x, j / 9), end(x) * j / 9)) for x in xs] for j in range(10)]
    for j in range(9):
        for i in range(12):
            edge = i in (0, 11) or j == 0
            row = "gold" if edge else "crimson"
            q = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]]
            for y, o in ((-0.14, (0, -1, 0)), (0.14, (0, 1, 0))):
                m.lit([p + V((0, y, 0)) for p in q], row if y < 0 else "wine", o, 0.36 if not edge else 0.3, 0.6)
    ring = [p[0] for p in P] + P[-1][1:] + [p[-1] for p in P[-2::-1]] + P[0][-2:0:-1]
    c = V((0, 0, -20))
    for a, b in zip(ring, ring[1:] + ring[:1]):
        m.lit([a - V((0, 0.14, 0)), b - V((0, 0.14, 0)), b + V((0, 0.14, 0)), a + V((0, 0.14, 0))], "wine", (a + b) / 2 - c, 0.4)
    m.tube([(-7.6, 0, 0.3), (7.6, 0, 0.3)], [0.5, 0.5], lambda t, k: m.g("brass", 0.35 + 0.1 * (k % 3)), 6)
    for s in (-1, 1):
        m.gem((s * 8, 0, 0.3), 0.9, 1.2, "gold", 6)
    m.place(MOVE(0, -1.1, -7) @ ROT(180, "Y") @ SIZE(4), lambda p: p.sword(3.3, 0.55, ("gold", "brass"), "gold", "red"))
    for s in (-1, 1):  # laurel round it
        for i in range(7):
            a = math.radians(-70 + 24 * i)
            p = V((s * 4.1 * math.cos(a), -1, -15 + 5.6 * math.sin(a)))
            m.leaf(p, p + V((s * 0.7 * math.cos(a + 1), -0.15, 2.1)), (0.3, 1, 0), 1.1, rows=("gold", "brass"), thick=0.3, lo=0.35)
    m.plate([(-1.8, -31.2), (0, -29), (1.8, -31.2), (0, -33.4)], 1.6, "gold", 0.3, "wine", y=-0.4)


def chandelier(m):  # origin: middle of the big ring; its chain goes up 44
    for r, z, w in ((9, 0, 1.2), (5, 5, 0.9)):
        m.hoop(r, w, 0.7, "iron", 20, z=z, u=0.5)
        m.lathe([(r, z + 0.1, "iron"), (r, z - 0.9, "iron"), (r - w, z - 0.9, "iron"), (r - w, z + 0.1, "iron")], 20, u=0.44)
        m.hoop(r + 0.16, 0.4, 0.3, "brass", 20, z=z - 0.4, u=0.5)
    for i in range(6):
        a = math.tau * i / 6
        d = V((math.cos(a), math.sin(a), 0))
        m.tube([d * 8.4, d * 5 + V((0, 0, 1.8)), d * 4.6 + V((0, 0, 4.6))], [0.32] * 3, lambda t, k: m.g("iron", 0.5), 4)
        if i % 2 == 0:
            m.chain([d * 8.4 + V((0, 0, 0.6)), d * 4.6 + V((0, 0, 8)), d * 0.6 + V((0, 0, 15))], "iron", 2, 0.22, 0.9)
    m.chain([(0, 0, 14.6), (0, 0, 44)], "iron", 2.6, 0.3, 1.2)
    m.gem((0, 0, 15), 1.3, 1.6, "brass", 6)
    m.lathe([(0, 5, "iron"), (0.7, 5, "iron"), (0.7, -1, "brass"), (1.7, -2, "brass"), (0.9, -3.4, "brass"), (0, -5.4, "brass")], 6, u=0.45)
    for r, z, n in ((8.4, 0.6, 12), (4.5, 5.6, 6)):
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            x, y = r * math.cos(a), r * math.sin(a)
            m.lathe([(0, z + 0.5, "brass"), (0.95, z + 0.6, "brass"), (0.5, z, "brass"), (0, z, "brass")], 6, (x, y, 0), u=0.45)
            candle(m, (x, y, z + 0.5), 1.9 + 0.5 * (i * 7 % 3), 0.44)


def chandelier_glow(m):
    for r, z, n in ((8.4, 0.6, 12), (4.5, 5.6, 6)):
        for i in range(n):
            a = math.tau * (i + 0.5) / n
            fire(m, (r * math.cos(a), r * math.sin(a), z + 2.5 + 0.5 * (i * 7 % 3)))


ARMS = [(-4.6, 10.6), (-3, 12), (-1.5, 13), (0, 14), (1.5, 13), (3, 12), (4.6, 10.6)]


def stand(m):  # candelabrum, 17 tall with its candles
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        d = V((math.cos(a), math.sin(a), 0))
        m.tube([d * 3 + V((0, 0, 0.3)), d * 2.2 + V((0, 0, 1.5)), d * 0.7 + V((0, 0, 2)), d * 0.3 + V((0, 0, 3.6))], [0.5, 0.42, 0.42, 0.3], lambda t, k: m.g("brass", 0.3 + 0.12 * (k % 3)), 5)
        m.gem(d * 3 + V((0, 0, 0.5)), 0.7, 0.5, "brass", 5)
    m.lathe([(0, 13.4, "brass"), (0.5, 13.4, "brass"), (0.4, 9.6, "brass"), (1.1, 9, "gold"), (0.45, 8.2, "brass"), (0.4, 6.4, "brass"), (0.9, 5.8, "gold"), (0.45, 5, "brass"), (0.6, 2.6, "brass"), (0, 2.4, "brass")], 6, u=0.42)
    for x, z in ARMS:
        if x:
            m.tube([(0, 0, 8.6), (x * 0.5, 0, z - 4.4), (x, 0, z - 2.6), (x, 0, z)], [0.3, 0.28, 0.26, 0.24], lambda t, k: m.g("brass", 0.34 + 0.12 * (k % 2)), 4)
        m.lathe([(0, z + 0.4, "brass"), (0.9, z + 0.5, "gold"), (0.4, z - 0.2, "brass"), (0, z - 0.2, "brass")], 6, (x, 0, 0), u=0.45)
        candle(m, (x, 0, z + 0.4), 2.2 - 0.12 * abs(x) * (1 if x > 0 else 2), 0.4)
        m.tube([(x + 0.2, -0.4, z + 0.3), (x + 0.22, -0.5, z - 1)], [0.14, 0], lambda t, k: m.g("bone", 0.55), 4)


def stand_glow(m):
    for x, z in ARMS:
        fire(m, (x, 0, z + 2.55 - 0.12 * abs(x) * (1 if x > 0 else 2)), 1.7, 0.66)


HEAP = ((0, 0, 4.2, 0.8), (-1.7, 0.5, 2.8, 0.7), (1.6, -0.2, 3.2, 0.7), (0.5, 1.7, 2, 0.6), (-0.9, -1.5, 1.8, 0.65), (2.9, 1, 1.5, 0.6), (-3, -0.6, 1.3, 0.6), (1.5, -2, 1.1, 0.6), (-2.2, 2.1, 1.6, 0.6))


def candles(m):  # burnt down on the floor in their own wax
    m.lathe([(0, 0.34, "bone"), (3.4, 0.3, "bone"), (4.2, 0.02, "bone"), (0, 0.02, "bone")], 11, u=0.4)
    for x, y, h, r in HEAP:
        candle(m, (x, y, 0.2), h, r)


def candles_glow(m):
    for x, y, h, r in HEAP:
        fire(m, (x, y, h + 0.3), 1.5, 0.7)


def swords(m):  # those who came before us: seven blades in the floor, a shield, a helmet
    rng = random.Random(21)
    for i, (x, y, L, guard) in enumerate(((0, 0, 3.6, "brass"), (-4, 1.5, 3, "iron"), (3.6, 2.2, 3.2, "gold"), (-2, -3.6, 2.6, "steel"), (5.2, -2.6, 2.8, "brass"), (-6.6, -2, 3.3, "gold"), (1.8, 5, 3, "iron"))):
        s = 2.7
        M = MOVE(x, y, L * s * 0.72) @ ROT(rng.uniform(-13, 13), "X") @ ROT(rng.uniform(-13, 13), "Y") @ ROT(rng.uniform(-40, 40), "Z") @ ROT(180, "X") @ SIZE(s)
        m.place(M, lambda p: p.sword(L, 0.5, ("steel", "iron"), guard, ("red", "blue", "violet")[i % 3], "bark", gw=1.2))
        if i % 3 == 0:  # a torn sash round the hilt
            h = M @ V((0, 0, -0.5))
            m.ribbon([h, h + V((1.2, -0.6, -0.8)), h + V((1.6, -0.9, -2.8)), h + V((2.4, -0.7, -4.6))], [0.5, 0.9, 1, 0], (0, -1, 0.2), 0.2, ("crimson", "wine"), 0.2, 0.7)
    m.at(MOVE(-3.4, -5.4, 2.3) @ ROT(24, "Z") @ ROT(-24, "X"))
    m.plate([(-2.2, 2.4), (2.2, 2.4), (2.2, -0.4), (0, -2.9), (-2.2, -0.4)], 0.8, "iron", 0.18, "navy")
    m.star(4, 1.7, 0.5, 1.3, "brass", None)
    m.at(MOVE(5, -5, 0.2) @ ROT(-30, "Z") @ ROT(-34, "X"))
    m.lathe([(0, 2.8, "steel"), (0.8, 2.5, "steel"), (1.35, 1.5, "steel"), (1.4, 0.2, "steel"), (1.1, -0.4, "iron"), (0, -0.4, "iron")], 8, u=0.4)
    m.box((0, -1.3, 1.1), (1.9, 0.4, 0.36), "coal", 0.2)
    m.box((0, 0, 2.5), (0.3, 2.2, 0.9), "crimson", 0.4)
    m.at(Matrix())


def rug(m):  # the runner, 15 wide, one piece per bay
    L = BAY
    m.box((0, 0, 0.1), (15, L, 0.2), "crimson", 0.3)
    for s in (-1, 1):
        m.box((s * 6.9, 0, 0.17), (0.7, L, 0.2), "gold", 0.3)
        m.box((s * 6, 0, 0.15), (0.35, L, 0.2), "wine", 0.3)
        m.box((s * 5.4, 0, 0.17), (0.25, L, 0.2), "brass", 0.4)
        for i in range(9):  # tassels
            m.box((s * 7.9, -16 + 4 * i, 0.09), (0.9, 0.5, 0.14), "brass", 0.4)
    for i in range(3):
        y = -12 + 12 * i
        for r, row, z in ((4.4, "brass", 0.16), (3.9, "wine", 0.2), (2.2, "gold", 0.24), (1.7, "crimson", 0.28)):
            m.slab([(r, y, z), (0, y + r * 1.25, z), (-r, y, z), (0, y - r * 1.25, z)], 0.1, row, None, 0.12)
        for s in (-1, 1):
            m.slab([(s * 4.6, y + 6, 0.2), (s * 3, y + 7.4, 0.2), (s * 1.2, y + 6, 0.2), (s * 3, y + 4.6, 0.2)], 0.1, "brass", None, 0.1)


def tiles(m):  # seams and inlays of the polished floor, one bay
    for i in range(13):
        x = -54 + 9 * i
        m.box((x, 0, 0.03), (0.22, BAY, 0.06), "slate", 0.24)
    for i in range(4):
        m.box((0, -18 + 9 * i, 0.03), (108, 0.22, 0.06), "slate", 0.24)
    for s in (-1, 1):
        m.box((s * 11.4, 0, 0.05), (0.6, BAY, 0.1), "brass", 0.3)
        m.box((s * 13, 0, 0.05), (0.25, BAY, 0.1), "brass", 0.24)
        for i in range(4):
            for x in (18, 36, 45):
                y = -18 + 9 * i
                m.slab([(s * (x + 1.5), y, 0.06), (s * x, y + 1.5, 0.06), (s * (x - 1.5), y, 0.06), (s * x, y - 1.5, 0.06)], 0.1, "brass" if x == 18 else "slate", None, 0.1)


def seal(m):  # where he kneels: 17 round, his sword goes in at (0, -3.2)
    for r, w, row in ((17, 1, "brass"), (15.4, 0.35, "gold"), (11, 0.6, "brass"), (5, 0.5, "gold")):
        m.hoop(r, w, 0.16, row, 32, z=0.24, u=0.36)
    for i in range(16):
        m.at(ROT(22.5 * i, "Z") @ MOVE(0, 0, 0.26))
        k = 1 if i % 2 == 0 else 0.62
        m.slab([(1.5 * k, 5.4, 0), (0, 5.4 + 9.4 * k, 0), (-1.5 * k, 5.4, 0)], 0.14, "gold" if i % 2 == 0 else "brass", None, 0.14)
        m.slab([(0.7, 13.2, 0), (0, 14.4, 0), (-0.7, 13.2, 0), (0, 12, 0)], 0.14, "red", None, 0.14)
    m.at(Matrix())
    m.at(MOVE(0, -3.2, 0.3))
    m.cracks(0.4, 4.6, 7, "coal", 0.5, 0.05, 3)
    for i in range(6):
        a = math.tau * i / 6 + 0.4
        m.chunk((1.1 * math.cos(a), 1.1 * math.sin(a), 0.1), 0.42 + 0.12 * (i % 3), "slate", i)
    m.at(Matrix())


def roses(m):  # a briar at the foot of a pillar, 19 tall
    rng = random.Random(12)
    for i in range(7):
        a0, sweep = math.tau * i / 7, (1.5 + rng.random()) * (1 if i % 2 else -1)
        top = 7 + 12 * rng.random()
        path = [V(((6.4 - 1.2 * t + 0.8 * math.sin(t * 9 + i)) * math.cos(a0 + sweep * t), (6.4 - 1.2 * t + 0.8 * math.sin(t * 9 + i)) * math.sin(a0 + sweep * t), top * t)) for t in [j / 8 for j in range(9)]]
        m.tube(path, [0.42 - 0.035 * j for j in range(9)], lambda t, k: m.g("bark", 0.2 + 0.4 * t + 0.1 * (k % 2)), 4)
        for j in range(1, 9):
            p = path[j]
            d = V((p.x, p.y, 0)).normalized()
            if (i + j) % 2 == 0:
                rose(m, p + d * 0.7, rng.uniform(0.9, 1.5), d + V((0, 0, 0.35)), i + j)
            else:
                m.spike(p, d, 0.16, 0.9, rows=("bark", "bark"), n=3, lo=0.5)
            e = V((-d.y, d.x, 0.4 + 0.4 * rng.random())) * (1 if j % 2 else -1)
            m.leaf(p, p + e * 1.7 + d * 0.5, d, 0.95, d * 0.3, ("green", "moss"), 0.3, 0.1, 0.55)


def one_petal(m):  # for the close-up: 1 stud long, cupped
    ts = (0, 0.2, 0.5, 0.8, 1)
    m.ribbon([(0, -0.5 + t, 0.34 * (t - 0.45) ** 2) for t in ts], [0.12, 0.5, 0.82, 0.7, 0.24], (0, 0, 1), 0.1, ("red", "crimson"), 0.2, 0.62)


def petals(m):  # in the air: 44 x 44, 30 tall round the origin
    rng = random.Random(5)
    for _ in range(170):
        petal(m, (rng.uniform(-22, 22), rng.uniform(-22, 22), rng.uniform(-15, 15)), rng.uniform(0.6, 1.1), rng)


def petal_bed(m):  # on the floor, thick in the middle
    rng = random.Random(6)
    for _ in range(260):
        r, a = 17 * rng.random() ** 0.8, rng.uniform(0, math.tau)
        petal(m, (r * math.cos(a), r * math.sin(a), 0.12 + 0.14 * rng.random()), rng.uniform(0.7, 1.2), rng)


def petal_heap(m):  # what the die stands on, 2 tall
    rng = random.Random(7)
    m.lathe([(0, 1.3, "crimson"), (2.4, 1.1, "crimson"), (4.6, 0.4, "wine"), (5.6, 0, "wine"), (0, 0, "wine")], 12, u=0.3)
    for _ in range(330):
        r, a = 7.4 * rng.random() ** 0.62, rng.uniform(0, math.tau)
        petal(m, (r * math.cos(a), r * math.sin(a), max(1.5 - 0.055 * r * r, 0.12) + 0.2 * rng.random()), rng.uniform(0.7, 1.25), rng)


def rubble(m):  # what is left of a pillar: 30 long
    rng = random.Random(31)
    for i, (x, y, z, a, b) in enumerate(((-9, 0, 3.4, 90, 20), (2, 4, 3, 84, -34), (10, -2, 3.2, 97, 70))):
        m.at(MOVE(x, y, z) @ ROT(b, "Z") @ ROT(a, "X"))
        m.lathe([(0, 4.4, "slate"), (3.3, 4.2, "slate"), (3.4, -4, "slate"), (0, -4.6, "slate")], 8, u=0.36)
        for j in range(8):
            t = math.tau * j / 8
            m.lathe([(0, 4.2, "slate"), (0.8, 4.2, "slate"), (0.8, -4, "slate"), (0, -4, "slate")], 5, (3.4 * math.cos(t), 3.4 * math.sin(t), 0), u=0.46)
    m.at(Matrix())
    for i in range(26):
        m.chunk((rng.uniform(-16, 16), rng.uniform(-8, 8), rng.uniform(0.2, 1.6)), rng.uniform(0.8, 3.1), "slate", i, rng.uniform(0.3, 0.5))
    m.box((-3, -5, 1.6), (8, 5, 3), "slate", 0.42, chamfer=0.2)
    m.slab([(4, -7, 0.4), (12, -8, 0.5), (13, -3, 3.6), (6, -3, 3)], 1, "slate", None, 0.42)
    for i in range(3):
        m.box((8 - 7 * i, -7.4 + 2 * i, 0.7), (4, 0.6, 0.8), "brass", 0.42)


def chunks(m):  # in the air: 40 round
    rng = random.Random(32)
    for i in range(46):
        c = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized() * rng.uniform(4, 20)
        if i % 4 == 0:
            m.at(MOVE(*c) @ ROT(rng.uniform(0, 360), "X") @ ROT(rng.uniform(0, 360), "Z"))
            m.slab([(-1.2, 0, -1), (1, 0, -1.4), (0.3, 0, 1.8)], 0.14, "ice", None, 0.6)
            m.at(Matrix())
        else:
            m.chunk(c, rng.uniform(0.7, 2.6), "slate", i, 0.42)


def realm(m):  # outside: cliffs and his castle, 470 wide, seen from inside; one colour each, set by the film
    rng = random.Random(41)
    for layer, (y, base, amp) in enumerate(((26, 58, 44), (0, 30, 26))):
        xs = [-235 + 470 * i / 26 for i in range(27)]
        hs = [base + amp * (0.5 * math.sin(i * 1.7 + layer * 2) + 0.5 * rng.random()) for i in range(27)]
        for i in range(26):
            a, b = (xs[i], hs[i]), (xs[i + 1], hs[i + 1])
            mid = ((a[0] + b[0]) / 2, y - 9, (a[1] + b[1]) / 2 * 0.5)
            m.lit([(a[0], y, 0), (b[0], y, 0), (b[0], y, b[1]), (a[0], y, a[1])], "slate", (0, 1, 0), 0.3)
            for p, q in (((a[0], y, 0), (b[0], y, 0)), ((b[0], y, 0), (b[0], y, b[1])), ((b[0], y, b[1]), (a[0], y, a[1])), ((a[0], y, a[1]), (a[0], y, 0))):
                m.lit([p, q, mid], "slate", (0, -1, 0.2), 0.3)
    for x, w, h in TOWERS:
        m.lathe([(0, h, "slate"), (w * 1.12, h, "slate"), (w * 1.12, h - 5, "slate"), (w * 0.94, h - 8, "slate"), (w, 0, "slate"), (0, 0, "slate")], 8, (x, -16, 0), u=0.34)
        m.lathe([(0, h + w * 3.6, "slate"), (w * 1.3, h, "slate"), (0, h, "slate")], 8, (x, -16, 0), u=0.24)
        m.box((x, -16, h + w * 3.6 + 2), (0.5, 0.5, 5), "slate", 0.3)
    for (x0, w0, h0), (x1, w1, h1) in zip(TOWERS, TOWERS[1:]):
        h = min(h0, h1) * 0.62
        m.box(((x0 + x1) / 2, -14, h / 2), (x1 - x0, 7, h), "slate", 0.28)
        for i in range(int((x1 - x0) // 5)):
            m.box((x0 + 2.5 + 5 * i, -16.6, h + 1.2), (2.6, 2, 2.6), "slate", 0.3)


TOWERS = [(-120, 9, 82), (-96, 7, 108), (-66, 11, 92), (-30, 8, 74), (58, 8, 80), (88, 12, 116), (116, 7, 88), (142, 9, 70)]


def realm_glow(m):
    rng = random.Random(42)
    for x, w, h in TOWERS:
        for _ in range(9):
            a = rng.uniform(-1.1, 1.1)
            m.box((x + w * 0.99 * math.sin(a), -16 - w * 0.97 * math.cos(a), rng.uniform(h * 0.25, h - 11)), (1.1, 0.8, 2.6), "sun", 0.6)


def crown(m):  # 6.4 wide, 6 tall, foot at the origin
    m.lathe([(3, 1.9, "gold"), (3.24, 1.9, "gold"), (3.34, 1.5, "brass"), (3.24, 1.2, "gold"), (3.2, 0.7, "brass"), (3.36, 0.4, "gold"), (3.2, 0, "gold"), (2.86, 0, "brass"), (3, 1.9, "brass")], 24, u=0.45)
    m.lathe([(0, 3.4, "crimson"), (1.6, 3, "crimson"), (2.7, 1.9, "crimson"), (2.8, 0.3, "wine"), (0, 0.3, "wine")], 12, u=0.36)
    for i in range(8):
        big = i % 2 == 0
        R = ROT(45 * i, "Z")
        m.at(R)
        h = 5.4 if big else 4
        w = 1.15 if big else 0.8
        m.slab([(-w, -3.12, 1.7), (w, -3.12, 1.7), (w * 0.42, -3.3, h * 0.62), (w * 0.8, -3.4, h * 0.74), (0, -3.6, h), (-w * 0.8, -3.4, h * 0.74), (-w * 0.42, -3.3, h * 0.62)], 0.34, "gold", "brass", 0.45)
        m.gem((0, -3.7, h + 0.36), 0.36 if big else 0.28, 0.42, "red" if big else "white", 6, u=0.55)
        m.gem((0, -3.42, 1), 0.52 if big else 0.34, 0.6 if big else 0.36, "red" if big else "blue", 6, u=0.5)
        m.gem((0, -3.44, h * 0.46), 0.28, 0.5, "red", 4, u=0.55)
        m.at(R @ ROT(22.5, "Z"))
        m.orb((0, -3.32, 1.95), 0.24, "white", 0, u=0.6)
    m.at(Matrix())


def sheath(m):  # in the size of the knight's own model (9 tall), along +Z, his fist at the origin
    m.tube([(0, 0, 1.24), (0, 0, 3), (0, 0, 5.6), (0, 0, 6.7), (0, 0, 7.05)], [0.52, 0.5, 0.44, 0.34, 0.04], lambda t, k: m.g("wine" if k % 2 else "crimson", 0.32 + 0.14 * (k % 3)), 6)
    for z, r in ((1.36, 0.6), (2.5, 0.56), (4.3, 0.53)):
        m.tube([(0, 0, z - 0.14), (0, 0, z + 0.14)], [r, r], lambda t, k: m.g("gold", 0.35 + 0.1 * (k % 3)), 6)
    m.tube([(0, 0, 6.2), (0, 0, 6.8), (0, 0, 7.3)], [0.47, 0.36, 0], lambda t, k: m.g("gold", 0.4 + 0.1 * (k % 3)), 6)
    for a in (0, 180):
        m.at(ROT(a, "Z"))
        m.gem((0, -0.5, 1.9), 0.2, 0.34, "red", 4, u=0.55)
        for z in (3, 3.4, 3.8):
            m.slab([(-0.16, -0.5, z), (0, -0.54, z + 0.26), (0.16, -0.5, z), (0, -0.54, z - 0.12)], 0.08, "gold", None, 0.45)
    m.at(Matrix())


def door(m):  # the way in: a pointed arch 40 wide in a wall, open
    o, i = pointed(33, 0, 40, 74), pointed(17, 0, 26, 47)
    frame(m, o, i, 0, 6, "slate", 0.24)
    for w, z, d, row in ((20, 50, 7.4, "slate"), (18.2, 48.4, 8.6, "brass"), (17.4, 47.4, 9.4, "slate")):
        frame(m, pointed(w, 0, 27, z), pointed(w - 1.2, 0, 26.6, z - 1.6), 0, d, row, 0.42)
    for s in (-1, 1):
        m.at(MOVE(s * 17, 1, 0) @ ROT(-s * 66, "Z") @ MOVE(-s * 8.4, 0, 0))  # its two leaves
        leaf = [(-8.2, 0), (8.2, 0), (8.2, 28 if s > 0 else 45), (4, 36), (0, 40), (-4, 36), (-8.2, 45 if s > 0 else 28)]
        m.slab([(x, 0, z) for x, z in (leaf[:3] + [(s * 0, 40)] + leaf[-1:])], 1.6, "bark", None, 0.36)
        for z in (5, 15, 25):
            m.box((0, -0.9, z), (15.6, 0.6, 1.4), "iron", 0.5, chamfer=0.2)
            for x in (-6, -2, 2, 6):
                m.gem((x, -1.3, z), 0.5, 0.5, "iron", 4)
        m.at(Matrix())


PROPS = {
    **halves("OatPillar", pillar, (0, 0, 17), 27), **halves("OatWall", wall, (0, 2, 27), -13), **halves("OatEnd", end_wall, (0, 0, 33), -19), **halves("OatThrone", throne, (0, 6, 21), 24),
    **halves("OatBanner", banner, (0, 0, -21), 24),
    **{n + k: f for n, g in (("OatGlass", halves("", glass, (0, 2, 27), -13, edge=False)), ("OatMoon", halves("", moon_glass, (0, 0, 33), -19, edge=False))) for k, f in g.items()},
    "OatGlassRose": glass_rose, "OatMoonRose": moon_rose, **{"OatVault" + ("A" if k == "Low" else "B"): f for k, f in halves("", vault, (1.5, 0, 70), 78, edge=False).items()},
    "OatLight": chandelier, "OatLightGlow": chandelier_glow, "OatStand": stand, "OatStandGlow": stand_glow, "OatCandles": candles, "OatCandlesGlow": candles_glow,
    "OatSwords": swords, "OatRug": rug, "OatTiles": tiles, "OatSeal": seal, "OatRoses": roses, "OatPetal": one_petal, "OatPetals": petals, "OatPetalBed": petal_bed, "OatPetalHeap": petal_heap,
    "OatRubble": rubble, "OatChunks": chunks, "OatRealm": realm, "OatRealmGlow": realm_glow, "OatCrown": crown, "OatSheath": sheath, "OatDoor": door,
}
