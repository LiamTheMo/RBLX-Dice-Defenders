"""MOH: the props of the drop film of S07 (Play/DropFilms/S07), a haunted cinema; foot at the origin, front to -Y. The sewn hand comes in joints
like the one of YOT (origin = the joint, it reaches up, its inside looks to -Y). Pup... = his shadow, flat, in pieces that turn round their origin."""
import random

from .kit import MOVE, ROT, Matrix, V, math
from .YOT import loft, oval

TILT = ROT(90, "X")
MIRROR = Matrix.Scale(-1, 4, (1, 0, 0))
CLOTH = ("slate", "clay", "mauve", "hexrock", "lilac", "plum")
THREAD = ("pink", "magenta")


def stitch(m, a, b, n, size=0.5, row="pink", out=(0, -1, 0), lift=0.06):
    """n crosses over the seam from a to b, which lies on a face that looks to `out`."""
    a, b, o = V(a), V(b), V(out).normalized()
    d = (b - a).normalized()
    s = d.cross(o).normalized()
    for i in range(n):
        c = a.lerp(b, (i + 0.5) / n) + o * lift
        for k in (1, -1):
            w = (d * k * 0.6 + s).normalized() * size
            t = w.cross(o).normalized() * size * 0.16
            m.slab([c - w + t, c + w + t, c + w - t, c - w - t], size * 0.22, row, u=0.7)


def line(m, path, w, rows=THREAD, normal=(0, -1, 0)):
    m.ribbon(path, [w] * len(path), normal, 0.5, rows, 0.6, 0.95)


def curve(a, b, sag, n=8, side=(0, 0, -1)):
    a, b, s = V(a), V(b), V(side)
    return [a.lerp(b, i / n) + s * sag * 4 * (i / n) * (1 - i / n) for i in range(n + 1)]


# ---- the house -------------------------------------------------------------------------------------------------------------------

def seat(m, at, torn=False, up=False):
    red, u = ("wine", 0.4) if torn else ("wine", 0.6)
    for s in (-1, 1):
        m.at(at @ MOVE(1.62 * s, 0, 0))
        m.box((0, 0.1, 1.5), (0.26, 2.0, 3.0), "coal", 0.5, chamfer=0.2)
        m.box((0, -0.25, 3.06), (0.42, 2.0, 0.24), "brass", 0.55, chamfer=0.3)
        m.box((0, 0.2, 0.1), (0.5, 2.4, 0.2), "iron", 0.5)
    m.at(at @ MOVE(0, 0.2, 1.95) @ ROT(-68 if up else 4, "X"))
    m.box((0, -0.95, 0), (2.8, 2.3, 0.72), red, u, chamfer=0.32)
    m.at(at @ MOVE(0, 0.95, 2.0) @ ROT(-9, "X"))
    top = [(1.42 * x, z) for x, z in ((-1, 0), (1, 0), (1, 2.1), (0.86, 2.5), (0.5, 2.72), (0, 2.8), (-0.5, 2.72), (-0.86, 2.5), (-1, 2.1))]
    m.plate(top, 0.72, red, 0.13, u=u)
    m.at(at @ MOVE(0, 0.95, 2.0) @ ROT(-9, "X") @ MOVE(0, 0.42, 0))
    m.plate([(x * 0.82, 0.25 + z * 0.8) for x, z in top], 0.2, "bark", 0.08, u=0.42)
    m.box((0, 0.13, 1.9), (0.7, 0.1, 0.34), "brass", 0.6)
    if torn:
        m.at(at @ MOVE(0, 0.95, 2.0) @ ROT(-9, "X"))
        m.orb((0.5, -0.36, 1.7), 0.42, "bone", 0, (1.2, 0.5, 0.9), 0.62)
        m.orb((0.15, -0.38, 1.35), 0.28, "bone", 0, (1, 0.5, 1), 0.62)
        stitch(m, (-1.0, 0.56, 0.5), (0.9, 0.56, 1.5), 5, 0.24, "pink", (0, 1, 0))
        stitch(m, (-0.9, -0.36, 0.6), (-0.4, -0.36, 2.3), 4, 0.24)
    m.at(Matrix())


def row(odd):
    def f(m):  # seven seats, 23.8 wide, his in the middle
        for i in range(7):
            seat(m, MOVE((i - 3) * 3.4, 0, 0), i in odd, i in (odd[0] + 2, 6 - odd[0]) and i != 3)
    return f


def wall(m):  # one bay of the side wall, 10 wide, 38 high, looks to -Y
    m.box((0, 0.5, 19), (10, 1, 38), "hexrock", 0.36, 0.2)
    m.box((0, -0.1, 3.2), (10, 0.8, 6.4), "bark", 0.42, chamfer=0.1)
    m.box((0, -0.35, 6.6), (10, 1.1, 0.5), "brass", 0.5)
    m.box((0, -0.35, 0.5), (10, 1.1, 1.0), "coal", 0.5)
    for x in (-2.9, 1.4):
        m.at(MOVE(x + 0.75, -0.55, 3.5))
        m.plate([(-1.6, -2), (1.6, -2), (1.6, 2), (-1.6, 2)], 0.4, "bark", 0.16, u=0.5)
    m.at(MOVE(0.9, -0.1, 0))
    m.plate([(-3, 9.5), (3, 9.5), (3, 27), (1.8, 30), (0, 31.2), (-1.8, 30), (-3, 27)], 0.7, "plum", 0.14, "shadow", 0.42)
    for z in range(11, 28, 4):  # the pattern of the wallpaper
        for x in (-1.3, 1.3):
            m.at(MOVE(0.9 + x, -0.5, z + (2 if x > 0 else 0)))
            m.plate([(0, -1.1), (0.55, 0), (0, 1.1), (-0.55, 0)], 0.2, "plum", 0.3, u=0.62)
    m.at(MOVE(-3.9, -0.7, 0))  # pilaster
    m.box((0, 0, 17), (1.9, 1.5, 34), "mauve", 0.38, 0.3, chamfer=0.16)
    for x in (-0.5, 0, 0.5):
        m.box((x, -0.78, 17), (0.16, 0.12, 25), "shadow", 0.5)
    for z, w in ((1.2, 2.6), (30.4, 2.4), (31.6, 3.0), (32.8, 3.6)):
        m.box((0, -0.1, z), (w, 2.0 + (w - 2.4) * 0.6, 1.0), "brass", 0.5, chamfer=0.2)
    m.at(Matrix())
    for z, d in ((34.2, 2.0), (35.6, 3.0), (37.2, 4.0)):
        m.box((0, -d / 2 + 0.5, z), (10, d, 1.3), "bark" if d == 3 else "brass", 0.42)
    m.at(MOVE(0.9, -0.9, 13.4))  # what holds the lamp
    m.plate([(-0.7, 0), (0, -1.9), (0.7, 0), (1.3, 0.5), (-1.3, 0.5)], 0.9, "brass", 0.2, u=0.55)
    m.at(Matrix())


def lamp(m):  # the lit fan of it, same origin as the wall
    m.at(MOVE(0.9, -1.0, 14.0))
    for i in range(5):
        a = math.radians(-52 + 26 * i)
        m.ribbon([(0.4 * math.sin(a), 0, 0), (1.9 * math.sin(a), -0.5, 1.6 * math.cos(a)), (2.9 * math.sin(a), -0.7, 3.2 * math.cos(a))], [0.5, 1.1, 0.2], (0, -1, 0), 0.4, ("sun", "sun"), 0.8, 0.95)
    m.at(Matrix())


def frame(m):  # round the screen: opening 52 wide, 24 high, its foot at z = 5
    for s in (-1, 1):
        m.box((s * 28.5, 0, 17), (4, 3, 34), "brass", 0.42, 0.36, chamfer=0.14)
        m.box((s * 28.5, -1.4, 17), (2.4, 0.8, 32), "wine", 0.45, chamfer=0.2)
        for z in range(4, 33, 4):
            m.at(MOVE(s * 28.5, -1.9, z))
            m.star(4, 0.95, 0.4, 0.4, "gold", "sun", u=0.55)
        m.at(Matrix())
        m.box((s * 28.5, -0.4, 1.4), (5.6, 4.4, 2.8), "bark", 0.5, chamfer=0.14)
    m.box((0, 0, 32), (61, 3.2, 4), "brass", 0.42, 0.36, chamfer=0.14)
    m.box((0, -1.5, 32), (56, 0.8, 2.2), "wine", 0.45, chamfer=0.2)
    m.box((0, -1, 2.4), (57, 5, 4.8), "bark", 0.42, 0.3, chamfer=0.08)
    m.box((0, -3.3, 4.7), (57, 1.0, 0.6), "brass", 0.55)
    for i in range(9):
        m.at(MOVE(-24 + 6 * i, -3.6, 2.3))
        m.plate([(-2.4, -1.5), (2.4, -1.5), (2.4, 1.5), (-2.4, 1.5)], 0.5, "bark", 0.12, u=0.55)
    m.at(MOVE(0, -1.6, 35))  # a crest that laughs on one side
    m.plate([(-7, -1), (7, -1), (5.4, 2.6), (3, 3.4), (0, 5.6), (-3, 3.4), (-5.4, 2.6)], 1.6, "gold", 0.14, "brass", 0.5)
    m.arc(2.2, 200, 340, 0.8, ("shadow", "shadow"), 0.6, 8, c=(0, -0.9, 2.8))
    for s in (-1, 1):
        m.gem((s * 1.1, -0.9, 3.4), 0.3, 0.5, "pink", 4)
    m.at(Matrix())


def drape(m):  # the curtain at the left of the screen, 13 wide, 31 high, hangs from z = 31
    rnd = random.Random(4)
    n = 11
    for i in range(n):
        x = -6.2 + 12.4 * i / (n - 1)
        low = 1.0 + 3.2 * rnd.random() + (3 if i > 7 else 0)
        pull = 0.42 * max(0, 1 - abs(i - 0) / n)
        m.ribbon([(x, 0, 31), (x * 0.96, -0.5, 24), (x * (0.8 - pull * 0.3) - 1.0, -0.9 - 0.3 * (i % 2), 14), (x * 0.86 - 0.7, -0.6, 8), (x * 0.95 - 0.4, -0.4, low)], [1.5, 1.6, 1.25, 1.5, 0.5], (0, -1, 0), 0.75, ("crimson", "wine"), 0.75, 0.3)
    for i in range(8):
        a = math.pi * i / 7
        m.orb((-6.6 + 11 * i / 7, -1.5 - 0.5 * math.sin(a), 13.8 - 1.3 * math.sin(a)), 0.55, "gold", 0, u=0.55)
    stitch(m, (1.5, -1.5, 19), (3.2, -1.3, 26), 6, 0.6)


def valance(m):  # torn swags along the top, 58 wide, hang from the origin
    rnd = random.Random(8)
    for i in range(7):
        x0 = -29 + 58 * i / 7
        w = 58 / 7
        for k in range(4):
            drop = 3.4 + 1.5 * k
            m.ribbon([(x0 + w * t, -0.3 - 0.25 * k, -drop * 4 * t * (1 - t) * (0.8 + 0.2 * rnd.random()) - 0.4) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)], [0.9, 1.6, 1.9, 1.9, 1.6, 0.9], (0, -1, 0), 0.5, ("crimson", "wine"), 0.7 - 0.12 * k, 0.55 - 0.1 * k)
        m.ribbon([(x0, -1.2, 0), (x0 + 0.3, -1.4, -4), (x0 - 0.2, -1.3, -8 - 4 * rnd.random())], [1.7, 1.5, 0], (0, -1, 0), 0.5, ("crimson", "wine"), 0.7, 0.3)
        m.orb((x0, -1.4, -0.4), 0.8, "gold", 0, u=0.5)


def rag(seed):
    def f(m):  # a torn cloth that hangs from the dark, about 7 wide and 15 long
        rnd = random.Random(seed)
        for i in range(6):
            x = -3 + 1.2 * i
            L = 7 + 9 * rnd.random()
            m.ribbon([(x, 0, 0), (x + 0.3, -0.5, -L * 0.35), (x + 0.5 * rnd.random(), 0.4, -L * 0.7), (x + 0.8 * rnd.random() - 0.4, 0, -L)], [1.3, 1.5, 1.2, 0], (0, -1, 0), 0.25, (("plum", "shadow"), ("crimson", "wine"))[i % 3 == 1], 0.6, 0.35)
        stitch(m, (-2.6, -0.5, -3.4), (2.8, -0.5, -4.2), 6, 0.45)
    return f


def booth(m):  # the box of the projector at the back, looks to -Y; the window at z = 0
    m.box((0, 2, 0), (13, 4, 8), "bark", 0.4, chamfer=0.08)
    m.box((0, -0.1, 4.2), (14, 1.2, 0.7), "brass", 0.55)
    m.box((0, -0.1, -4.2), (14, 1.2, 0.7), "brass", 0.55)
    m.at(MOVE(0, -0.2, 0))
    m.plate([(-3.2, -2), (3.2, -2), (3.2, 2), (-3.2, 2)], 0.8, "coal", 0.2, "void", 0.5)
    m.at(MOVE(0, -0.6, 0) @ TILT)
    m.lathe([(1.5, 1.0, "brass"), (1.5, -0.6, "brass"), (1.1, -0.6, "iron"), (1.1, 0.6, "iron"), (0, 0.6, "iron")], 14, u=0.6)
    m.at(Matrix())
    for s in (-1, 1):
        m.box((s * 5, -0.3, 0), (1.6, 0.9, 5), "hexrock", 0.5, chamfer=0.2)


def ray(m):  # the light of the projector: from a point down to a field of 52 x 24, 105 away along -Y and 22 lower
    tip = [(-0.5, 0, 0.4), (0.5, 0, 0.4), (0.5, 0, -0.4), (-0.5, 0, -0.4)]
    end = [(-26, -105, -8), (26, -105, -8), (26, -105, -32), (-26, -105, -32)]
    for out in (1, -1):
        for i in range(4):
            j = (i + 1) % 4
            q = [V(tip[i]), V(tip[j]), V(end[j]), V(end[i])]
            c = sum(q, V()) / 4 - V((0, -52, -10))
            m.lit(q if out > 0 else [p + c.normalized() * -0.05 for p in q], "white", c * out, 0.7, 0)


# ---- the sewn hand ---------------------------------------------------------------------------------------------------------------

def quilt(m, rings, seed, seams=(), size=0.4, u=0.55):
    """Like loft, but every band is cut from several pieces of cloth, and the bands named in `seams` are sewn on with crosses."""
    rnd = random.Random(seed)
    rings = [[V(p) for p in r] for r in rings]
    mids = [sum(r, V()) / len(r) for r in rings]
    n = len(rings[0])
    for b, (r0, r1, c0, c1) in enumerate(zip(rings, rings[1:], mids, mids[1:])):
        cut, a, pick = rnd.randrange(n), rnd.choice(CLOTH[:3]), rnd.choice(CLOTH[1:])
        for i in range(n):
            j = (i + 1) % n
            q = [r0[i], r0[j], r1[j], r1[i]]
            out = sum(q, V()) / 4 - (c0 + c1) / 2
            row_ = a if (i - cut) % n < n * 0.62 else pick
            m.lit(q[:3], row_, out, u, 0.36)
            m.lit([q[0], q[2], q[3]], row_, out, u, 0.36)
        if b in seams:
            for i in range(0, n, 1):
                j = (i + 1) % n
                c = (r1[i] + r1[j]) / 2
                out = (c - c1).normalized()
                along = (c1 - c0).normalized()
                turn = along.cross(out).normalized()
                for k in (1, -1):
                    w = (along + turn * 0.55 * k).normalized() * size
                    t = w.cross(out).normalized() * size * 0.2
                    p = c + out * 0.07
                    m.slab([p - w + t, p + w + t, p + w - t, p - w - t], size * 0.3, "pink", u=0.72)
    m.lit(rings[0], CLOTH[0], mids[0] - mids[1], u)
    m.lit(rings[-1], CLOTH[1], mids[-1] - mids[-2], u)


def palm(m):  # right hand as in YOT: thumb on the side of +X, the wrist at the origin, the knuckles at z = 10
    def ring(rx, ry, z, hollow):
        pts = []
        for i in range(12):
            a = math.tau * (i + 0.5) / 12
            c, s = math.cos(a), math.sin(a)
            pts.append((rx * math.copysign(abs(c) ** 0.8, c), ry * s * (hollow if s < 0 and abs(c) < 0.75 else 1), z))
        return pts
    quilt(m, [ring(3.0, 1.9, -1.4, 1), ring(3.2, 1.9, 0.6, 1), ring(4.4, 2.1, 3.0, 0.9), ring(5.1, 2.1, 5.8, 0.75), ring(5.3, 1.9, 8.4, 0.8), ring(5.0, 1.4, 10.3, 1)], 5, (0,), 0.62)
    m.at(MOVE(3.1, -1.0, 3.1) @ ROT(-24, "Y"))
    m.orb((0, 0, 0), 2.3, "mauve", 1, (0.85, 0.62, 1.35), 0.55, 0.36)
    m.at(Matrix())
    for i in range(4):
        m.orb((-3.75 + 2.5 * i, 0.55, 9.7), 1.2, "clay" if i % 2 else "slate", 0, (1, 0.8, 0.9), 0.55, 0.36)
    for y, o in ((-1.75, (0, -1, 0)), (2.12, (0, 1, 0))):  # one long scar over the inside, one over the back
        stitch(m, (-3.6, y, 8.2), (1.6, y - (0.1 if y < 0 else 0), 4.4), 7, 0.72, "pink", o, 0.16)
    m.lathe([(3.4, 0.3, "wine"), (3.8, -0.2, "wine"), (4.1, -1.6, "wine"), (3.5, -2.0, "shadow"), (2.4, -2.0, "shadow")], 12, turn=math.pi / 12, u=0.5)


def joint(length, r0, r1, seed, tip=False):
    def f(m):
        R = lambda r, z, y=0.0: oval(r, r * 0.88, z, 8, 0.94, y=y)
        if tip:
            quilt(m, [R(r0 * 0.9, -0.35), R(r0 * 1.06, 0.5), R(r0 * 0.98, length * 0.5), R(r1, length * 0.82), R(r1 * 0.45, length, -0.1)], seed, (1,), 0.34)
        else:
            quilt(m, [R(r0 * 0.9, -0.45), R(r0 * 1.12, 0.45), R(r0 * 0.94, length * 0.45), R(r1 * 0.95, length * 0.72), R(r1 * 1.1, length - 0.1), R(r1 * 0.8, length + 0.4)], seed, (1,), 0.4)
    return f


def arm(m):  # what the giant hand grows on: from the wrist at the origin 40 down, wider and bent outward (+X)
    rings = []
    for i in range(9):
        t = i / 8
        r = 3.1 + 3.6 * t
        rings.append(oval(r, r * 0.85, -1.2 - 40 * t, 10, x=9 * t * t, y=0.8 * math.sin(5 * t)))
    quilt(m, rings, 11, (0, 2, 4, 6), 0.95)


# ---- the soul --------------------------------------------------------------------------------------------------------------------

def soul(square):
    def f(m):  # 1.6 across; square 0 = a drop with a wisp, 1 = a cube with soft corners
        rnd = random.Random(3)
        bump = {}

        def shape(p):
            p = V(p)
            k = max(abs(p.x), abs(p.y), abs(p.z))
            cube = p / k * 0.92
            ball = p * (1 + 0.45 * max(0, p.z) ** 3)
            q = ball.lerp(cube, square)
            key = tuple(round(c, 3) for c in p)
            if 0 < square < 1:
                q *= 1 + 0.13 * bump.setdefault(key, rnd.random() * 2 - 1)
            return q * 0.86
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2)
        bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=4, use_grid_fill=True)
        for v in bm.verts:
            c = v.co.copy()
            v.co = shape(c.normalized() if square < 1 else V([math.copysign(min(abs(x), 0.94), x) if sum(abs(y) > 0.9 for y in c) > 1 else x for x in c]))
        for face in bm.faces:
            pts = [v.co.copy() for v in face.verts]
            m.lit(pts, "pink", sum(pts, V()), 0.7, 0.3)
        bm.free()
        if square == 0:
            m.spike((0, 0, 1.0), (0.25, 0, 1), 0.42, 1.2, (0.5, 0, 0), ("pink", "pink"), 6, 0.6)
    return f


def face(m):  # of the soul, a little afraid; in front of it at y = -0.8
    for s in (-1, 1):
        m.orb((s * 0.3, -0.8, 0.14), 0.13, "white", 0, (0.8, 0.5, 1.3), 0.9)
    m.orb((0, -0.8, -0.22), 0.1, "white", 0, (1, 0.5, 1), 0.9)


# ---- his shadow ------------------------------------------------------------------------------------------------------------------

def flat_(polys, thick=0.24):
    def f(m):
        for i, p in enumerate(polys):
            m.at(MOVE(0, 0.03 * i, 0))
            for t in fan(p):
                for y in (-thick / 2, thick / 2):
                    m.lit([(x, y, z) for x, z in t], "void", (0, y, 0), 0.1, 0)
        m.at(Matrix())
    return f


def fan(p):
    """Any outline as triangles."""
    from mathutils.geometry import tessellate_polygon
    return [[p[i] for i in t] for t in tessellate_polygon([[V((x, z, 0)) for x, z in p]])]


HAIR = [(-1.0, 0.2), (-1.5, -0.6), (-2.3, -3.0), (-2.5, -0.8), (-3.5, -2.2), (-3.1, 0.4), (-4.4, -0.4), (-3.3, 1.9), (-4.2, 2.6), (-2.7, 3.2), (-2.6, 4.4), (-1.3, 3.9), (-0.4, 5.0), (0.5, 4.0), (1.7, 4.7),
        (2.1, 3.5), (3.6, 3.6), (3.0, 2.2), (4.5, 1.2), (3.1, 0.7), (3.7, -1.6), (2.6, -0.4), (2.5, -3.4), (1.6, -0.7), (1.0, 0.2)]
HEADS = [(-1.0, -0.6), (1.0, -0.6), (1.5, 0.8), (1.5, 2.6), (0.6, 3.6), (-0.6, 3.6), (-1.5, 2.6), (-1.5, 0.8)]
TORSO = [(-0.8, 7.4), (-2.6, 7.0), (-3.0, 5.6), (-1.7, 4.4), (-1.2, 1.9), (-2.0, 0.2), (-1.2, -2.6), (-0.5, -0.4), (0.3, -3.4), (0.8, -0.3), (2.0, 0.2), (1.2, 1.9), (1.7, 4.4), (3.0, 5.6), (2.6, 7.0), (0.8, 7.4)]
UPPER = [(-0.7, 0.4), (0.7, 0.4), (0.95, -1.2), (0.5, -2.6), (0.45, -5.0), (-0.45, -5.0), (-0.5, -2.6), (-1.1, -1.4)]
CLAW = [(-0.5, 0.3), (0.5, 0.3), (0.55, -2.4), (0.45, -4.2), (1.6, -4.8), (2.2, -6.2), (1.4, -5.7), (1.1, -5.7), (1.7, -7.6), (0.8, -6.3), (0.5, -6.3), (0.5, -8.4), (-0.1, -6.4), (-0.4, -6.3), (-0.9, -7.8), (-0.8, -5.8), (-1.7, -6.6), (-1.0, -4.8), (-0.5, -4.0), (-0.6, -2.4)]
THIGH = [(-0.8, 0.4), (0.8, 0.4), (0.9, -1.6), (0.5, -4.4), (-0.5, -4.4), (-1.0, -1.6)]
SHIN = [(-0.5, 0.3), (0.5, 0.3), (0.6, -2.0), (0.4, -4.0), (1.9, -4.9), (1.9, -5.4), (-0.8, -5.4), (-0.7, -2.0)]
TAIL = [(-0.9, 0), (0.9, 0), (1.3, 3), (2.6, 6), (4.9, 9), (8.2, 11.4), (12, 12.4), (9.2, 13.0), (8.0, 14.6), (7.2, 12.8), (4.4, 11.6), (2.4, 9.4), (1.2, 11.2), (1.0, 8.0), (-0.4, 4.2)]


def shine(m):  # his eyes and his smile, before the head
    for s in (-1, 1):
        m.slab([(s * 0.35, -0.3, 1.5), (s * 1.15, -0.3, 1.95), (s * 1.1, -0.3, 1.45)], 0.12, "pink", u=0.8)
    m.arc(1.2, 205, 335, 0.26, THREAD, 0.4, 8, c=(0, -0.3, 1.3), ends=(0.4, 0.4), lo=0.7)


def lace(m):  # sews his chest shut
    for i in range(6):
        z = 1.4 + 0.95 * i
        w = 0.7 + 0.16 * i
        line(m, [(-w, -0.3, z), (w, -0.34, z + 0.85)], 0.2)
        line(m, [(w, -0.3, z), (-w, -0.34, z + 0.85)], 0.2)
    line(m, [(0, -0.26, 1.2), (0, -0.26, 7.2)], 0.14)


def threads(m):  # from the middle to all sides, 60 wide
    rnd = random.Random(6)
    for i in range(12):
        a = math.tau * (i + 0.3) / 12
        r = 34 + 6 * rnd.random()
        line(m, curve((2.2 * math.cos(a), 0, 1.6 * math.sin(a)), (r * math.cos(a), 0, r * 0.6 * math.sin(a)), 2.5 * (rnd.random() - 0.3), 7), 0.17)


# ---- the end ---------------------------------------------------------------------------------------------------------------------

def needle(m):  # 13 long, stands in the floor, its eye on top, a thread through it
    m.at(Matrix())
    m.lathe([(0, 0, "steel"), (0.22, 2.2, "steel"), (0.34, 8.5, "white"), (0.4, 10.6, "steel"), (0, 10.7, "steel")], 8, u=0.6)
    pts = [(-0.4, 10.4), (-0.62, 11.4), (-0.5, 12.6), (0, 13.2), (0.5, 12.6), (0.62, 11.4), (0.4, 10.4)]
    m.ribbon([(x, 0, z) for x, z in pts], [0.3] * 7, (0, -1, 0), 0.9, ("white", "steel"), 0.5, 0.8)
    m.ribbon([(0.1, 0.7, 11.2), (0, -0.2, 11.7), (-0.3, -1.4, 10.4), (-1.2, -2.2, 6), (-1.0, -2.6, 2.4), (-2.2, -3.4, 0.25), (-4.4, -4.2, 0.2)], [0.2] * 7, (0.3, 0, 1), 0.8, THREAD, 0.7, 0.9)
    for i in range(5):
        a = math.tau * i / 5
        m.at(ROT(math.degrees(a), "Z") @ MOVE(0.55, 0, 0.1) @ ROT(24, "Y"))
        m.box((0, 0, 0), (0.7, 0.36, 0.16), "bark", 0.6)
    m.at(Matrix())


def smile(m):  # on the screen, 34 wide, sewn at both ends
    m.arc(15, 212, 328, 2.6, THREAD, 0.3, 18, c=(0, 0, 11), ends=(0.25, 0.25), lo=0.75)
    for i in range(9):
        a = math.radians(222 + 12 * i)
        p = V((15 * math.cos(a), -0.3, 11 + 15 * math.sin(a)))
        d = V((math.cos(a), 0, math.sin(a)))
        m.ribbon([p - d * 2.2, p + d * 2.2], [0.5, 0.5], (0, -1, 0), 0.5, THREAD, 0.8, 0.9)


def eyes(m):  # above it
    for s in (-1, 1):
        m.slab([(s * 4.5, 0, 10.5), (s * 11.5, 0, 14.6), (s * 12.4, 0, 12.2), (s * 10, 0, 10.0)], 0.3, "pink", u=0.8)


def box(m):  # of popcorn, 1.7 high
    for i in range(12):
        a0, a1 = math.tau * i / 12, math.tau * (i + 1) / 12
        q = [V((r * math.cos(a), r * math.sin(a), z)) for r, a, z in ((0.55, a0, 0), (0.55, a1, 0), (0.8, a1, 1.5), (0.8, a0, 1.5))]
        m.lit(q, "white" if i % 2 else "crimson", (math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0), 0.6)
    rnd = random.Random(2)
    for i in range(16):
        a, r = rnd.random() * math.tau, 0.68 * math.sqrt(rnd.random())
        m.orb((r * math.cos(a), r * math.sin(a), 1.5 + 0.35 * (1 - r) + 0.1 * rnd.random()), 0.2, "paper" if i % 3 else "sun", 0, u=0.65)
    m.lit([(0.55 * math.cos(math.tau * i / 12), 0.55 * math.sin(math.tau * i / 12), 0) for i in range(12)], "white", (0, 0, -1), 0.5)


def corn(m):  # spilled on the floor, about 7 across
    rnd = random.Random(5)
    for i in range(22):
        a, r = rnd.random() * math.tau, 3.6 * math.sqrt(rnd.random())
        m.orb((r * math.cos(a), r * math.sin(a), 0.16), 0.2 + 0.06 * rnd.random(), "paper" if i % 3 else "bone", 0, u=0.65)


def reel(m):  # a film reel on its side, radius 4, with its strip rolling off
    for z in (0.15, 1.15):
        m.at(MOVE(0, 0, z))
        m.lathe([(3.2, 0.1, "steel"), (4, 0.1, "steel"), (4, -0.1, "steel"), (3.2, -0.1, "iron"), (3.2, 0.1, "steel")], 20, u=0.55)
        m.lathe([(0, 0.12, "steel"), (1.3, 0.12, "steel"), (1.3, -0.1, "iron"), (0, -0.1, "iron")], 12, u=0.55)
        for i in range(5):
            m.at(MOVE(0, 0, z) @ ROT(72 * i, "Z"))
            m.box((2.25, 0, 0), (2.1, 0.9, 0.18), "steel", 0.5)
    m.at(MOVE(0, 0, 0.65))
    m.lathe([(1.2, 0.4, "coal"), (2.9, 0.4, "coal"), (2.9, -0.4, "coal"), (1.2, -0.4, "coal")], 20, u=0.4)
    m.at(Matrix())
    path = [(2.9, 0, 0.65), (4.8, -1.2, 0.7), (7.0, -0.6, 0.6), (9.0, -2.2, 0.62), (11.4, -1.4, 0.6), (13.2, -3.2, 0.62)]
    m.ribbon(path, [0.1] * 6, (0, 0, 1), 5.0, ("coal", "bark"), 0.4, 0.6)
    for i in range(10):
        t = i / 10 * 5
        k = int(t)
        p = V(path[k]).lerp(V(path[k + 1]), t - k)
        m.box((p.x, p.y, 0.95), (0.3, 0.2, 0.14), "bone", 0.6)
        m.box((p.x, p.y, 0.35), (0.3, 0.2, 0.14), "bone", 0.6)


def web(m):  # threads spun between two seats, 16 wide, 7 high
    a = [(-8, 0, 0), (-7.4, 0, 5.4), (0.6, 0, 7), (7.6, 0, 5.8), (8, 0, 0.4)]
    c = (0.4, 0, 3.4)
    for p in a:
        line(m, curve(p, c, 0.5, 5), 0.09)
    for k in (0.36, 0.66, 0.92):
        for p, q in zip(a, a[1:]):
            line(m, curve(V(c).lerp(V(p), k), V(c).lerp(V(q), k), 0.5 * k, 4), 0.075)


PROPS = {
    "MohRowA": row((1, 5)), "MohRowB": row((2, 6)), "MohWall": wall, "MohLamp": lamp, "MohFrame": frame, "MohDrapeL": lambda m: m.place(MIRROR, drape), "MohDrapeR": drape,
    "MohValance": valance, "MohRag1": rag(1), "MohRag2": rag(5), "MohBooth": booth, "MohRay": ray, "MohWeb": web,
    "MohPalmR": palm, "MohPalmL": lambda m: m.place(MIRROR, palm), "MohFinger1": joint(5.4, 1.36, 1.2, 1), "MohFinger2": joint(3.9, 1.2, 1.1, 2), "MohFinger3": joint(3.0, 1.1, 0.86, 3, True),
    "MohThumb1": joint(4.6, 1.6, 1.3, 4), "MohThumb2": joint(3.5, 1.3, 1.0, 6, True), "MohArmR": arm, "MohArmL": lambda m: m.place(MIRROR, arm),
    "MohSoul1": soul(0), "MohSoul2": soul(0.5), "MohSoul3": soul(1), "MohFace": face,
    "MohPupHair": flat_([HAIR]), "MohPupHead": flat_([HEADS]), "MohPupBody": flat_([TORSO]), "MohPupUpper": flat_([UPPER]), "MohPupClaw": flat_([CLAW]), "MohPupThigh": flat_([THIGH]), "MohPupShin": flat_([SHIN]),
    "MohPupTail": flat_([TAIL]), "MohShine": shine, "MohLace": lace, "MohThreads": threads,
    "MohNeedle": needle, "MohSmile": smile, "MohEyes": eyes, "MohPop": box, "MohCorn": corn, "MohReel": reel,
}
