"""Set of the film S06 "The Mountain Wakes" (docs/DROP_CUTSCENES.md, storyboard Assets/Models/Enemies/_v2/_heroes/Jagu_film.png): a snowy valley at night, the hill he
sleeps in, a snowflake, the snow on his shoulders, the cracks that run out from his hands, four black cones, the meteor, the ball of black glass round the die.
He looks to -Y; the camera of most shots stands there."""
import os

import bpy

from .kit import MOVE, ROT, V, Matrix, math

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
JAGU = os.path.join(ROOT, "Assets/Models/Enemies/_v2/RB16_Jagu/RB16_Jagu.blend")
rnd = lambda i, s=0.0: (math.sin(i * 12.99 + s * 78.23) * 43758.55) % 1
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))


# Land ---------------------------------------------------------------------------------------------------------------------------------------------------------

def summits(ps, hard=1.15):
    """Mountains: every (x, y, height, radius) is a cone with spurs; the highest one counts."""
    def h(x, y):
        top = 0.0
        for i, (cx, cy, H, R) in enumerate(ps):
            d, a = math.hypot(x - cx, y - cy) / R, math.atan2(y - cy, x - cx)
            d *= 1 + 0.2 * math.cos(5 * a + 1.7 * i) + 0.1 * math.cos(11 * a + 2.9 * i)
            top = max(top, H * max(0, 1 - d) ** hard)
        return top
    return h


class Land:
    """A field of triangles over (x0..x1, y0..y1): snow where it is flat enough, rock where it is steep. z(x, y) = its height at any spot."""
    def __init__(self, x0, x1, y0, y1, nx, ny, h, jitter=0.3, seed=0):
        self.nx, self.ny, self.p = nx, ny, []
        dx, dy = (x1 - x0) / nx, (y1 - y0) / ny
        self.x0, self.y0, self.dx, self.dy = x0, y0, dx, dy
        for j in range(ny + 1):
            for i in range(nx + 1):
                k = j * 97 + i + seed
                edge = i in (0, nx) or j in (0, ny)
                x, y = x0 + dx * (i + (0 if edge else jitter * (rnd(k, 1) - 0.5) * 2)), y0 + dy * (j + (0 if edge else jitter * (rnd(k, 2) - 0.5) * 2))
                self.p.append(V((x, y, h(x, y))))

    def tris(self):
        w = self.nx + 1
        for j in range(self.ny):
            for i in range(self.nx):
                a, b, c, d = (self.p[q] for q in (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i))
                yield from (((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)))

    def z(self, x, y):
        w = self.nx + 1
        i0, j0 = int((x - self.x0) / self.dx), int((y - self.y0) / self.dy)
        best = 0.0
        for j in (j0 - 1, j0, j0 + 1):
            for i in (i0 - 1, i0, i0 + 1):
                if 0 <= i <= self.nx and 0 <= j <= self.ny and math.hypot(self.p[j * w + i].x - x, self.p[j * w + i].y - y) < 1.1 * max(self.dx, self.dy):
                    best = max(best, self.p[j * w + i].z)
        return best

    def draw(self, m, steep=0.62, rock="basalt", snow="white", line=-1e9, su=0.24, sk=0.5, foot=-4.0):
        """steep = how upright a face may be and still hold snow (z of its normal); the wind blew it onto one side of every ridge; none below `line`."""
        for i, (a, b, c) in enumerate(self.tris()):
            n = (b - a).cross(c - a).normalized()
            z = (a.z + b.z + c.z) / 3
            x, y = (a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3
            patch = math.sin(x * 0.071 + y * 0.05) * math.cos(y * 0.083 - x * 0.03)
            white = n.z + 0.42 * n.x + 0.1 * patch > steep + 0.05 * (rnd(i, 3) - 0.5) and z > line + 9 * patch
            m.lit([a, b, c], snow if white else rock, (0, 0, 1), (su if white else 0.3) + 0.05 * (rnd(i, 5) - 0.5), sk if white else 0.5)
        w = self.nx + 1  # closed below, or its faces may turn over
        rim = [i for i in range(w)] + [j * w + self.nx for j in range(1, self.ny + 1)] + [self.ny * w + i for i in range(self.nx - 1, -1, -1)] + [j * w for j in range(self.ny - 1, 0, -1)]
        low = [V((self.p[q].x, self.p[q].y, foot)) for q in rim]
        for k in range(len(rim)):
            q = (k + 1) % len(rim)
            m.lit([self.p[rim[k]], self.p[rim[q]], low[q], low[k]], rock, (0, 0, -0.1), 0.2, 0.05)
        c = V((sum(p.x for p in low) / len(low), sum(p.y for p in low) / len(low), foot))
        for k in range(len(rim)):
            m.lit([low[k], low[(k + 1) % len(rim)], c], rock, (0, 0, -1), 0.1, 0.02)


def range_a(m):  # 640 wide, highest left
    Land(-320, 320, -90, 70, 46, 14, summits([(-210, 10, 170, 150), (-90, 20, 122, 120), (20, 0, 96, 110), (110, 30, 128, 120), (225, 10, 108, 120), (-150, -40, 74, 80), (60, -45, 52, 80), (190, -45, 58, 80)])).draw(m, 0.62)


def range_b(m):  # lower, longer: what closes a valley
    Land(-340, 340, -70, 60, 46, 11, summits([(-250, 10, 92, 130), (-140, 0, 74, 110), (-40, 15, 84, 110), (70, 0, 66, 110), (170, 15, 96, 120), (280, 5, 80, 110)])).draw(m, 0.7)


PEAK = summits([(0, 10, 190, 170), (-95, -10, 78, 90), (90, -20, 96, 95), (-30, -70, 70, 80), (60, -80, 58, 70)])


def peak(m):  # the mountain that burns
    Land(-170, 170, -120, 90, 26, 16, PEAK).draw(m, 0.62)


def peak_glow(m):  # lava in its folds
    for k, (x, y, w) in enumerate(((6, -6, 7), (-24, -4, 5), (34, -8, 6), (62, -30, 5), (-52, -14, 4), (12, -40, 4))):
        path, a = [], -math.pi / 2 + 0.35 * math.sin(k * 2.1) + (0.5 if x > 30 else 0)
        for i in range(8):
            path.append((x, y, PEAK(x, y) + 4.5))
            a2 = a + 0.75 * (rnd(k * 9 + i) - 0.5) * 2
            x, y = x + 13 * math.cos(a2), y + 13 * math.sin(a2)
        m.ribbon(path, [0.9 * w, 1.8 * w, 1.4 * w, 1.8 * w, 1.2 * w, 1.4 * w, 0.8 * w, 0], (0, -0.6, 0.8), 0.3, ("fire", "fire"), 0.8, 0.4)


def hill(m):  # he sleeps in its top, which is flat, 9 wide and 44 high
    def h(x, y):
        d, a = math.hypot(x / 1.45, y), math.atan2(y, x)
        d *= 1 + 0.09 * math.cos(7 * a + 1) + 0.05 * math.cos(13 * a)
        return 44 * (1 - sm(4, 128, d)) ** 1.25 + 2.2 * (rnd(round(x) * 7 + round(y)) - 0.5) * sm(8, 30, d) * (1 - sm(100, 130, d))
    Land(-196, 196, -134, 134, 44, 32, h).draw(m, 0.9, su=0.3, line=15)


RIVER = [(-40, -330), (-70, -262), (-18, -210), (46, -168), (18, -120), (-56, -84), (-96, -40), (-70, 20), (-10, 60), (30, 120), (0, 220)]


def river(m):  # a glossy band, 11 wide in front
    pts = []
    for (ax, ay), (bx, by) in zip(RIVER, RIVER[1:]):
        pts += [(ax + (bx - ax) * t / 4, ay + (by - ay) * t / 4) for t in range(4)]
    for _ in range(3):
        pts = [pts[0]] + [tuple((p[i] + 2 * q[i] + r[i]) / 4 for i in (0, 1)) for p, q, r in zip(pts, pts[1:], pts[2:])] + [pts[-1]]
    m.ribbon([(x, y, 0.5) for x, y in pts], [13 + 4 * math.sin(i * 0.7) for i in range(len(pts))], (0, 0, 1), 0.02, ("white", "white"), 0.5, 0.5)


def bumps(x, y):
    d = math.hypot(x, y)
    n = 0.5 + 0.25 * math.sin(x * 0.043 + 1.3) * math.cos(y * 0.051) + 0.25 * math.sin(x * 0.11 + y * 0.07)
    river_ = min(math.hypot(x - a, y - b) for a, b in RIVER)
    return 9 * n * sm(34, 130, d) * sm(16, 60, river_)


def field(m):  # the floor of the valley
    Land(-420, 420, -360, 300, 34, 28, bumps).draw(m, 0.3, su=0.3, sk=0.3)


PLAIN = Land(-260, 260, -230, 230, 40, 36, lambda x, y: 11 * max(0, math.sin(x * 0.045 + 0.8) * math.cos(y * 0.052 + 0.4) - 0.2 + 0.4 * math.sin(x * 0.13 + y * 0.1)) * sm(26, 90, math.hypot(x, y)))


def plain(m):  # seen from high above: here the cracks run
    PLAIN.draw(m, 0.8, su=0.34, sk=0.36)


def rocks(m):  # 46 wide, for the corners of a picture
    Land(-24, 24, -13, 13, 17, 10, summits([(-12, 0, 13, 12), (2, -2, 9.5, 10), (12, 1, 11.5, 11), (-3, -7, 5.5, 7), (19, -4, 5, 7)], 0.9), 0.22).draw(m, 0.72)


def stone(m):  # one of them
    Land(-6, 6, -5, 5, 7, 6, summits([(-0.8, 0, 5.4, 5.8), (2.6, -1, 3.4, 4.2)], 0.75), 0.25).draw(m, 0.74)


def firs(m, seed=0):  # 16 of them on 60 x 34, up to 9 high
    for i in range(16):
        x, y, s = (rnd(i, seed + 1) - 0.5) * 60, (rnd(i, seed + 2) - 0.5) * 34, 0.6 + 0.5 * rnd(i, seed + 3)
        m.at(MOVE(x, y, 0) @ ROT(70 * rnd(i, 4), "Z") @ Matrix.Scale(s, 4))
        for z, r, h, u in ((0.6, 2.2, 3.6, 0.1), (2.8, 1.75, 3.2, 0.2), (4.9, 1.2, 3.4, 0.32)):
            m.lathe([(0, z + h, "navy"), (r * 0.5, z + h * 0.42, "navy"), (r, z, "navy"), (0, z + 0.3, "navy")], 6, u=u, k=0.3)
    m.at(Matrix())


# Close up ----------------------------------------------------------------------------------------------------------------------------------------------------------

def flake(m):  # 2 across, stands upright
    for i in range(6):
        m.at(ROT(60 * i, "Y"))
        m.slab([(-0.045, 0, 0), (0.045, 0, 0), (0.05, 0, 0.8), (0, 0, 1.0), (-0.05, 0, 0.8)], 0.07, "white", None, 0.6)
        for z, L in ((0.3, 0.2), (0.52, 0.32), (0.74, 0.2)):
            for s in (-1, 1):
                m.slab([(0, 0, z - 0.04), (s * L, 0, z + L * 0.62 - 0.02), (s * (L + 0.03), 0, z + L * 0.62 + 0.06), (0, 0, z + 0.05)], 0.06, "white", None, 0.62)
    m.at(ROT(90, "X"))
    m.hoop(0.2, 0.07, 0.06, "white", 6, u=0.7)
    m.at(Matrix())


def ledge(m):  # 40 wide: a cold stone with snow and hoarfrost, it falls away to one side
    top = lambda x, y: (6.5 - 0.17 * (x + 20) - 0.004 * (x + 20) ** 2 + 1.3 * math.sin(x * 0.5) * (0.4 + 0.6 * math.sin(y))) * (1 - sm(1.5, 9, abs(y)) * 0.8)
    land = Land(-20, 20, -10, 10, 30, 12, lambda x, y: max(-3.5, top(x, y)), 0.3)
    land.draw(m, 0.72, su=0.34, sk=0.44)
    for i in range(150):  # frost
        x, y = (rnd(i, 7) - 0.5) * 38, (rnd(i, 8) - 0.5) * 6 - 0.5
        a = i * 2.4
        m.spike((x, y, land.z(x, y) - 0.35), (0.5 * math.cos(a), 0.4 * math.sin(a), 1), 0.07 + 0.05 * rnd(i, 9), 0.5 + 0.5 * rnd(i, 10), (0, 0, 0), ("white", "white"), 3, 0.3)


def coat(m, names, least=0.35, thick=0.2):
    """The snow that lies on him: a lump on every face of these bones that looks up. In his own place at rest, scale and all."""
    with bpy.data.libraries.load(JAGU) as (a, b):
        b.objects = [n for n in a.objects if n == "Jagu"] or a.objects[:1]
    o = next(x for x in b.objects if x is not None and x.type == "MESH")
    group = {g.index: g.name for g in o.vertex_groups}
    for f in o.data.polygons:
        vs = [o.data.vertices[i] for i in f.vertices]
        heavy = [group[max(v.groups, key=lambda g: g.weight).group] for v in vs]
        if f.normal.z < least or f.area < 0.05 or not all(h in names for h in heavy):
            continue
        n, c = f.normal, V(f.center)
        k = thick * (0.7 + 0.8 * rnd(f.index, 1))
        low, high = [V(v.co) + n * 0.01 for v in vs], [c + (V(v.co) - c) * 0.8 + n * k for v in vs]
        m.lit(high, "white", n, 0.36, 0.36)
        for i in range(len(low)):
            j = (i + 1) % len(low)
            m.lit([low[i], low[j], high[j], high[i]], "white", (low[i] + low[j]) / 2 - c + n * 0.3, 0.3, 0.4)
        m.lit(low, "white", -n, 0.2, 0.05)
    bpy.data.objects.remove(o)


def bank(m):  # a ring of broken snow round his waist: open for r < 4.2, 3.4 high, runs out at 17
    n = 26
    prof = [(4.0, -3.0), (4.6, 1.9), (6.2, 3.2), (8.4, 2.1), (11.5, 0.9), (17, -0.6)]
    P = [[V(((r + 0.7 * (rnd(i * 5 + j, 1) - 0.5)) * math.cos(math.tau * i / n), (r + 0.7 * (rnd(i * 5 + j, 1) - 0.5)) * math.sin(math.tau * i / n), z + (1.5 * (rnd(i * 5 + j, 2) - 0.5) if 0 < j < 5 else 0))) for i in range(n)] for j, (r, z) in enumerate(prof)]
    for j in range(5):
        for i in range(n):
            q = (i + 1) % n
            out = V((-1, -1, 0)) if j == 0 else V((0, 0, 1))
            out = -P[j][i] if j == 0 else V((0, 0, 1))
            m.lit([P[j][i], P[j][q], P[j + 1][q], P[j + 1][i]], "white", out, 0.34, 0.42)
    for i in range(n):
        q = (i + 1) % n
        m.lit([P[0][i], P[0][q], P[5][q] - V((0, 0, 3)), P[5][i] - V((0, 0, 3))], "white", (0, 0, -1), 0.2, 0.05)
        m.lit([P[5][i], P[5][q], P[5][q] - V((0, 0, 3)), P[5][i] - V((0, 0, 3))], "white", P[5][i], 0.2, 0.05)


def lump(m, seed=0):  # a flying piece of it, 2 across
    m.chunk((0, 0, 0), 1.0, "white", seed, 0.4)


# His fire ------------------------------------------------------------------------------------------------------------------------------------------------------------

EDGES = (3.5, 13, 27, 46, 72, 108, 160, 236)  # how far each of the seven pieces of the cracks reaches


def branches():
    """Every crack as a list of (x, y, width): 11 run out from his hands in zigzags and split on the way."""
    out = []

    def grow(p, a, w, r1, k, depth):
        path, way = [(p[0], p[1], w)], a
        while math.hypot(*p) < r1 and len(path) < 60:
            i = len(path)
            a += 0.6 * (way - a)  # keeps its direction on the whole
            a += (1 if i % 2 else -1) * (0.25 + 0.75 * rnd(k * 31 + i, 5)) + 0.5 * (rnd(k * 13 + i, 11) - 0.5)
            L = (3.4 + 0.06 * math.hypot(*p)) * (0.6 + 0.8 * rnd(k * 5 + i, 12))
            p = (p[0] + L * math.cos(a), p[1] + L * math.sin(a))
            w2 = w * (0.55 + 0.6 * rnd(k * 7 + i, 6)) * (1 + math.hypot(*p) / 120)
            path.append((p[0], p[1], w2))
            if depth < 2 and rnd(k * 17 + i, 7) < (0.24 if depth == 0 else 0.1):
                s = 1 if rnd(k + i, 8) < 0.5 else -1
                grow(p, a + s * (0.9 + 0.5 * rnd(k + i, 9)), w * 0.5, min(r1, math.hypot(*p) + 14 + 60 * rnd(k * 3 + i, 10)), k * 7 + i, depth + 1)
        out.append(path)
    for k in range(11):
        a = math.tau * (k + 0.6 * (rnd(k, 3) - 0.5)) / 11
        grow((3.0 * math.cos(a), 3.0 * math.sin(a) - 2), a, 1.5 if k % 3 else 1.9, 150 + 86 * rnd(k, 4), k + 1, 0)
    return out


def cracks(m, n, haze=False):
    r0, r1 = (0 if n == 0 else EDGES[n]), EDGES[n + 1]
    for path in branches():
        run = []
        for i, (x, y, w) in enumerate(path + [(1e6, 0, 0)]):
            inside = r0 <= math.hypot(x, y) < r1
            if inside or (run and x < 1e5):  # one point beyond the edge, so that the pieces meet
                run.append((x, y, w))
            if not inside and run:
                if len(run) > 1:
                    end = run[-1][0:2] == path[-1][0:2]
                    ws = [w_ * (5.5 if haze else 1) for _, _, w_ in run]
                    ws[-1] *= 0.05 if end else 1
                    m.ribbon([(x_, y_, PLAIN.z(x_, y_) + (0.3 if haze else 0.62)) for x_, y_, _ in run], ws, (0, 0, 1), 0.02 if haze else 0.16, ("fire", "fire"), 0.75, 0.75)
                run = []


def cone(m, h=30.0, r=27.0, n=13):  # black, new, snow at its foot; its mouth 6 wide
    prof = [(0.1, h - 5), (0.17, h - 3.5), (0.21, h), (0.27, h - 0.8), (0.36, h * 0.76), (0.52, h * 0.5), (0.74, h * 0.22), (1.0, 0)]
    P = [[V((q * r * (1 + (0.16 if j > 3 else 0.05) * math.cos(4 * a + j) + 0.14 * (rnd(i * 9 + j) - 0.5)) * math.cos(a), q * r * (1 + (0.16 if j > 3 else 0.05) * math.cos(4 * a + j) + 0.14 * (rnd(i * 9 + j) - 0.5)) * math.sin(a), z + (1.6 * (rnd(i + j * 5, 2) - 0.5) if 1 < j < 7 else 0)))
          for i, a in enumerate(math.tau * i / n + 0.12 * (j % 2) for i in range(n))] for j, (q, z) in enumerate(prof)]
    for j in range(7):
        for i in range(n):
            q = (i + 1) % n
            for tri in ((P[j][i], P[j][q], P[j + 1][q]), (P[j][i], P[j + 1][q], P[j + 1][i])):
                c = (tri[0] + tri[1] + tri[2]) / 3
                m.lit(list(tri), "coal" if (i + j) % 3 else "basalt", (-c.x, -c.y, 1) if j < 2 else (c.x, c.y, 6), 0.5 if j > 2 else 0.35, 0.5)
    for i in range(n):
        m.lit([P[0][i], P[0][(i + 1) % n], (0, 0, h - 5.4)], "basalt", (0, 0, 1), 0.3, 0.1)
        m.lit([P[7][i], P[7][(i + 1) % n], (0, 0, -0.5)], "basalt", (0, 0, -1), 0.1, 0.1)
    for i in range(9):  # torn ground
        a = 40 * i + 12 * math.sin(i * 2.4)
        m.at(ROT(a, "Z") @ MOVE(0.98 * r, 0, 0.6))
        m.chunk((0, 0, 0), 2.4 + 1.8 * rnd(i, 3), "coal" if i % 3 else "basalt", i, 0.5)
    m.at(Matrix())


def cone_glow(m, h=30.0, r=27.0):
    m.lathe([(0, h - 1.6, "fire"), (0.19 * r, h - 1.8, "fire"), (0.12 * r, h - 4, "fire"), (0, h - 4.2, "fire")], 11, u=0.7)
    for k in range(6):
        a, path, ws = -math.pi / 2 + (k - 2.5) * 0.62 + 0.2 * math.sin(k * 2.2), [], []
        L = (1.0, 0.7, 1.05, 0.62, 0.95, 0.75)[k]
        for i, (q, z) in enumerate(((0.14, h - 1.4), (0.24, h + 0.5), (0.33, h * 0.84), (0.45, h * 0.62), (0.6, h * 0.42), (0.8, h * 0.18), (1.04, 0.5))):
            if q > L + 0.1:
                break
            b = a + 0.2 * (rnd(k * 5 + i, 5) - 0.5) * (i > 1)
            path.append(((q * 1.13 * r) * math.cos(b), (q * 1.13 * r) * math.sin(b), z + 1.0))
            ws.append((2.8, 2.6, 2.0, 2.2, 1.5, 1.6, 1.2)[i] * (1 if k % 2 == 0 else 0.7))
        ws[-1] = 0
        m.ribbon(path, ws, (math.cos(a), math.sin(a), 0.8), 0.5, ("fire", "fire"), 0.8, 0.5)


def cells(n, seed=0.0, wob=0.5):
    """n directions over the whole ball and round each one the corners of its cell (unit vectors), in order."""
    c = []
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n + wob * (rnd(i, seed + 1) - 0.5) * 2 / math.sqrt(n)
        a, z = i * 2.39996 + wob * 2.4 * (rnd(i, seed + 2) - 0.5) / math.sqrt(n) * 2, max(-0.995, min(0.995, z))
        c.append(V((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)))
    for d in c:
        X = d.cross(V((0.31, 0.2, 0.93))).normalized()
        Y = d.cross(X)
        poly = [(-3, -3), (3, -3), (3, 3), (-3, 3)]
        for e in c:
            if e is d or e.dot(d) < -0.2:
                continue
            # the plane between both: p . (d - e) >= 0 for p = d + x X + y Y
            w = d - e
            k, kx, ky = d.dot(w), X.dot(w), Y.dot(w)
            f, new = (lambda p: k + kx * p[0] + ky * p[1]), []
            for p, q in zip(poly, poly[1:] + poly[:1]):
                a_, b_ = f(p), f(q)
                if a_ >= 0:
                    new.append(p)
                if (a_ >= 0) != (b_ >= 0):
                    t = a_ / (a_ - b_)
                    new.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
            poly = new
        yield d, [(d + X * x + Y * y).normalized() for x, y in poly]


def plates(m, r, n, gap, thick, rows, seed=0.0, keep=lambda d: True, u=0.4, k=0.4, wob=0.5, holes=0.0):
    for i, (d, ring) in enumerate(cells(n, seed, wob)):
        if not keep(d) or rnd(i, seed + 8) < holes:
            continue
        g = gap * (0.5 + 1.0 * rnd(i, seed + 6))
        inset = [p + (d - p).normalized() * min(g, 0.45 * (d - p).length) for p in ring]
        row = rows[int(rnd(i, seed + 5) * len(rows)) % len(rows)]
        low, high = [p * r * (1 - thick) for p in inset], [(p + (d - p) * 0.12) * r for p in inset]
        top = d * r * (1 + 0.35 * thick * rnd(i, seed + 7))
        for a in range(len(ring)):
            b = (a + 1) % len(ring)
            m.lit([high[a], high[b], top], row, d, u, k)
            m.lit([low[a], low[b], high[b], high[a]], row, (low[a] + low[b]) / 2 - d * r * (1 - thick), u * 0.8, k)
            m.lit([low[a], low[b], d * r * (1 - thick)], row, -d, u * 0.6, 0.1)


def meteor(m):  # radius 100; between its plates one sees the fire inside (a ball in the film)
    plates(m, 100, 230, 0.032, 0.06, ("ember", "rust", "ember", "ember", "basalt"), 3, lambda d: d.z < 0.3, 0.16, 0.3, 0.85, 0.12)


GLASS = dict(n=26, seed=11.0, wob=0.75)
LID = 0.12  # cells whose middle lies above this belong to the lid


def bowl(m):  # black glass, radius 4: what stays standing
    plates(m, 4, GLASS["n"], 0.012, 0.05, ("coal", "basalt", "coal"), GLASS["seed"], lambda d: d.z <= LID, 0.4, 0.5, GLASS["wob"])


SHARDS = [d for d, _ in cells(GLASS["n"], GLASS["seed"], GLASS["wob"]) if d.z > LID]


def shard(m, i):
    plates(m, 4, GLASS["n"], 0.012, 0.05, ("coal", "basalt", "coal"), GLASS["seed"], lambda d: (d - SHARDS[i]).length < 1e-6, 0.42, 0.5, GLASS["wob"])


def seams(m, low):  # the light in its cracks; low = round the pieces that stay
    seen = set()
    for d, ring in cells(GLASS["n"], GLASS["seed"], GLASS["wob"]):
        if (d.z <= LID) != low:
            continue
        for a, b in zip(ring, ring[1:] + ring[:1]):
            key = tuple(sorted((tuple(round(c, 3) for c in a), tuple(round(c, 3) for c in b))))
            if key in seen or (a - b).length < 0.02:
                continue
            seen.add(key)
            mid = (a + b).normalized()
            m.tube([a * 3.98, mid * 4.0, b * 3.98], [0.05, 0.085, 0.05], lambda t, q: m.g("fire", 0.8), 4)


PROPS = {"VlcRangeA": range_a, "VlcRangeB": range_b, "VlcPeak": peak, "VlcPeakGlow": peak_glow, "VlcHill": hill, "VlcRiver": river, "VlcField": field, "VlcPlain": plain, "VlcRocks": rocks, "VlcStone": stone,
         "VlcFirs": firs, "VlcFirsB": lambda m: firs(m, 20), "VlcFlake": flake, "VlcLedge": ledge, "VlcCoatL": lambda m: coat(m, {"Mantle_L"}), "VlcCoatR": lambda m: coat(m, {"Mantle_R"}), "VlcCoatHead": lambda m: coat(m, {"Head"}, 0.8),
         "VlcBank": bank, "VlcLumpA": lump, "VlcLumpB": lambda m: lump(m, 5), "VlcCone": cone, "VlcConeGlow": cone_glow, "VlcMeteor": meteor, "VlcBowl": bowl, "VlcSeamsLow": lambda m: seams(m, True), "VlcSeamsTop": lambda m: seams(m, False),
         **{f"VlcCrack{i + 1}": (lambda m, i=i: cracks(m, i)) for i in range(7)}, **{f"VlcHaze{i + 1}": (lambda m, i=i: cracks(m, i, True)) for i in range(7)}, **{f"VlcShard{i + 1}": (lambda m, i=i: shard(m, i)) for i in range(len(SHARDS))}}
