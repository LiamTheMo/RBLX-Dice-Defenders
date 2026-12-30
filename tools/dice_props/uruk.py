"""Shapes shared by the Legends of Uruk dice, bosses and films (docs/EVENT_URUK.md): bricks, walls, gates, wings, beasts, cedars. Own designs."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math


def brick(m, c=(0, 0, 0), s=(1.6, 0.9, 0.7), row="terra", u=0.5, mark=None):
    m.box(c, s, row, u, chamfer=0.16)
    if mark:  # raised diamond on the front
        x, y, z = c
        h = s[2] * 0.3
        m.slab([(x - h, y - s[1] / 2, z), (x, y - s[1] / 2, z + h), (x + h, y - s[1] / 2, z), (x, y - s[1] / 2, z - h)], 0.12, mark, None, 0.6)


def wall(m, w=6.0, rows=5, t=1.0, row="terra", band="lapis", teeth=True, bh=0.72):
    """Brick wall standing on z = 0, front to -Y, a glazed band near the top, stepped teeth on it."""
    bw = 1.5
    for r in range(rows):
        n = round(w / bw)
        off = 0.0 if r % 2 else 0.5
        for i in range(n + (0 if r % 2 else 1)):
            x0, x1 = max(-w / 2, -w / 2 + (i - off) * bw), min(w / 2, -w / 2 + (i + 1 - off) * bw)
            if x1 - x0 > 0.2:
                m.box(((x0 + x1) / 2, 0.05 * math.sin(i * 2.3 + r), bh * (r + 0.5)), (x1 - x0 - 0.06, t, bh - 0.06), band if r == rows - 2 else row, 0.46 + 0.07 * math.sin(i * 1.9 + r * 1.3), chamfer=0.12)
    if teeth:
        k = max(2, round(w / 2))
        for i in range(k):
            x = -w / 2 + w * (i + 0.5) / k
            m.box((x, 0, bh * rows + 0.28), (w / k * 0.62, t * 0.9, 0.56), row, 0.55, chamfer=0.1)
            m.box((x, 0, bh * rows + 0.74), (w / k * 0.3, t * 0.8, 0.4), row, 0.62, chamfer=0.1)


def tower(m, x, w=2.0, h=6.0, d=2.0, row="terra", band="lapis"):
    m.box((x, 0, h / 2), (w, d, h), row, 0.5, chamfer=0.06)
    for z in (h * 0.42, h * 0.8):
        m.box((x, 0, z), (w * 1.08, d * 1.08, h * 0.07), band, 0.55, chamfer=0.1)
    for s in (-0.34, 0.34):  # buttress ribs
        m.box((x + s * w, -d * 0.52, h * 0.4), (w * 0.16, 0.2, h * 0.78), row, 0.62, chamfer=0.1)
    for sx in (-0.36, 0, 0.36):
        for sy in (-0.36, 0.36):
            m.box((x + sx * w, sy * d, h + 0.24), (w * 0.26, d * 0.26, 0.5), row, 0.6, chamfer=0.1)


def gate(m, w=7.0, h=6.0, row="terra", band="lapis", star="gold", doors=None):
    """Two towers and a stepped arch, foot at z = 0. doors = colour row of the closed leaves."""
    for s in (-1, 1):
        tower(m, s * w * 0.36, w * 0.28, h, w * 0.28, row, band)
    m.box((0, 0, h * 0.86), (w * 0.5, w * 0.2, h * 0.24), row, 0.52, chamfer=0.06)
    m.box((0, -w * 0.02, h * 0.79), (w * 0.46, w * 0.21, h * 0.06), band, 0.6, chamfer=0.1)
    for s in (-1, 1):  # corbels of the arch
        m.box((s * w * 0.185, 0, h * 0.68), (w * 0.1, w * 0.18, h * 0.12), row, 0.45, chamfer=0.1)
    if star:
        m.star(8, h * 0.13, h * 0.055, 0.3, star, "sun", c=(0, h * 0.88), y=-w * 0.12)
    if doors:
        for s in (-1, 1):
            m.box((s * w * 0.112, 0, h * 0.37), (w * 0.215, w * 0.07, h * 0.74), doors, 0.45, chamfer=0.05)
            for k in (0.16, 0.38, 0.6):
                m.box((s * w * 0.112, -w * 0.045, h * k), (w * 0.2, 0.14, h * 0.05), star or band, 0.5, chamfer=0.1)


def wing(m, L=5.0, rows=("sand", "terra"), n=6, tip="teal", lift=0.55, layers=2):
    """Right wing: root at the origin, spread to +X and up, faces -Y."""
    base = m.m.copy()
    m.tube([(0, 0, 0), (L * 0.3, 0, L * 0.3 * lift + 0.3), (L * 0.62, 0, L * 0.5 * lift + 0.45)], [L * 0.09, L * 0.075, L * 0.03], lambda t, k: m.g(rows[0], 0.4 + 0.12 * k), 5)
    for q in range(layers):
        for i in range(n):
            t = i / (n - 1)
            ln = L * (0.86 - 0.42 * abs(t - 0.75)) * (1 - 0.42 * q)
            a = math.radians(-72 + 96 * t)
            x, z = L * 0.62 * t, (L * 0.5 * lift + 0.45) * min(1, t * 1.25)
            y = -0.14 * q - 0.02 * i
            d = V((math.cos(a), 0, math.sin(a)))
            s = V((-d.z, 0, d.x)) * 0.1 * ln
            p = V((x, y, z))
            m.ribbon([p, p + d * ln * 0.45 + s, p + d * ln * 0.85 + s, p + d * ln], [L * 0.07, L * 0.15, L * 0.13, 0], (0, -1, 0), 0.32, (rows[q % 2], tip if q == layers - 1 else rows[0]), 0.35, 1.0)
    m.at(base)


def beast(m, kind="bull", rows=("terra", "copper"), horn="bone", glow=None, run=0.0, k=1.0, leap=0.0):
    """Faceted quadruped, head to -Y, hooves on z = 0, about 6 long: bull, lion or gazelle. run = leg swing in degrees, leap = front legs forward and hind legs back."""
    base = m.m @ Matrix.Scale(k, 4)
    a, b = rows
    heavy, lion = kind == "bull", kind == "lion"
    m.at(base)
    W = 1.0 if heavy else 0.72 if lion else 0.58
    m.orb((0, -1.0, 2.5), 1.35 * W + 0.1, a, 1, (0.92, 1.05, 1.12), 0.5)
    m.orb((0, 0.35, 2.35), 1.15 * W + 0.1, a, 1, (0.86, 1.3, 0.95), 0.46)
    m.orb((0, 1.55, 2.4), 1.12 * W + 0.08, a, 1, (0.86, 0.95, 1.05), 0.5)
    for x in (-1, 1):
        for y, sw in ((-1.35, 1), (1.7, -1)):
            m.at(base @ MOVE(x * 0.55 * W, y, 2.1) @ ROT(run * sw * (1 if x > 0 else 0.6) - leap * sw * (1 if x > 0 else 0.8), "X"))
            m.tube([(0, 0, 0.2), (0, 0.06, -1.0), (0, -0.04, -1.95)], [0.42 * W + 0.06, 0.26 * W + 0.05, 0.22 * W + 0.05], lambda t, q: m.g(a, 0.55 - 0.3 * t + 0.05 * q), 6)
            m.box((0, -0.08, -2.0), (0.52 * W + 0.12, 0.62 * W + 0.12, 0.28), b, 0.35, chamfer=0.2)
    m.at(base)
    hz = 3.35 if not heavy else 2.95
    m.tube([(0, -1.5, 2.8), (0, -2.2, hz - 0.1)], [0.78 * W, 0.56 * W], lambda t, q: m.g(a, 0.45 + 0.04 * q), 7)
    m.orb((0, -2.55, hz), 0.62 * (W * 0.4 + 0.62), a, 1, (0.9, 1.05, 0.95), 0.55)
    m.box((0, -3.15, hz - 0.22), (0.56, 0.62, 0.48), b, 0.5, chamfer=0.25)
    for x in (-1, 1):
        m.gem((x * 0.36, -2.98, hz + 0.16), 0.1, 0.12, glow or "coal", u=0.7)
        if heavy:
            m.tube([(x * 0.3, -2.5, hz + 0.4), (x * 1.15, -2.6, hz + 0.62), (x * 1.6, -2.95, hz + 1.3), (x * 1.45, -3.2, hz + 1.95)], [0.24, 0.21, 0.13, 0], lambda t, q: m.g(horn, 0.35 + 0.6 * t), 6)
        elif not lion:
            m.tube([(x * 0.18, -2.5, hz + 0.4), (x * 0.32, -2.35, hz + 1.3), (x * 0.45, -1.85, hz + 2.1), (x * 0.4, -1.2, hz + 2.5)], [0.15, 0.14, 0.1, 0], lambda t, q: m.g(horn, 0.35 + 0.6 * t), 5)
        else:
            m.orb((x * 0.42, -2.35, hz + 0.5), 0.2, b, 0)
    if lion:  # mane of two rings of locks
        for r, ln, n in ((0.62, 0.95, 11), (0.5, 0.7, 9)):
            for i in range(n):
                t = math.tau * i / n
                d = V((math.cos(t), 0.55, math.sin(t))).normalized()
                m.spike((math.cos(t) * r, -2.3 - (0.2 if n == 9 else 0), hz + math.sin(t) * r), d, 0.26, ln, (0, 0, -0.1), (b, a), 4, 0.35)
    if heavy:  # shoulder ridge
        for i in range(4):
            m.spike((0, -1.6 + 0.55 * i, 3.75 - 0.12 * i), (0, 0.35, 1), 0.24, 0.6, (0, 0, 0), (b, a), 4, 0.4)
    m.tube([(0, 2.4, 2.8), (0, 3.1, 2.3), (0, 3.3 + (0.7 if lion else 0), 1.5 if not lion else 2.6)], [0.14, 0.1, 0.08], lambda t, q: m.g(a, 0.5), 4)
    m.orb((0, 3.3 + (0.7 if lion else 0), 1.35 if not lion else 2.7), 0.24, b, 0)
    m.at(Matrix())


def ox(m, rows=("loam", "copper"), horn="bone", eye="cyan", u=0.4, run=0.0, horns=1.0, low=0.0):
    """Bull with heavy shoulders and planted front legs, head to -Y, hooves on z = 0, about 8 long. run = gallop (front legs reach out, hind legs push back), low = head down."""
    a, b = rows
    skin = lambda k: (lambda t, q: m.g(a, u - 0.1 + 0.09 * (q % 3) + k))
    m.tube([(0, 2.7, 2.9), (0, 1.9, 3.15), (0, 0.6, 3.25), (0, -0.7, 3.65), (0, -1.7, 3.6), (0, -2.3, 3.2)], [0.55, 1.1, 1.12, 1.55, 1.45, 0.9], skin(0), 8)
    hz = 3.1 - low
    m.tube([(0, -1.8, 3.45), (0, -2.7, hz + 0.15), (0, -3.1, hz)], [1.15, 0.92, 0.7], skin(0.04), 7)
    m.tube([(0, -2.7, hz + 0.1), (0, -3.3, hz - 0.05), (0, -4.1, hz - 0.6), (0, -4.45, hz - 0.85)], [0.72, 0.74, 0.5, 0.42], skin(0.08), 6)
    m.box((0, -4.4, hz - 0.85), (0.78, 0.42, 0.55), b, 0.55, chamfer=0.25)
    m.slab([(-0.42, -3.15, hz + 0.68), (0.42, -3.15, hz + 0.68), (0.22, -4.0, hz + 0.0), (-0.22, -4.0, hz + 0.0)], 0.3, b, None, 0.6)
    for s in (-1, 1):
        m.gem((s * 0.52, -3.55, hz + 0.18), 0.2, 0.18, eye, 5, u=0.75)
        k = horns
        m.tube([(s * 0.4, -3.0, hz + 0.5), (s * (0.6 + 0.9 * k), -3.0, hz + 0.55), (s * (0.7 + 1.5 * k), -3.4, hz + 0.55 + 0.75 * k), (s * (0.5 + 1.35 * k), -3.9, hz + 0.5 + 1.7 * k)], [0.32, 0.36 * k ** 0.5, 0.26 * k ** 0.5, 0], lambda t, q: m.g(horn, 0.35 + 0.12 * (q % 3) + 0.25 * t), 6)
        m.leaf((s * 0.55, -2.8, hz + 0.3), (s * 1.35, -2.55, hz + 0.1), (0, 0, 1), 0.5, rows=(b, a))
        for (x, y, z), hind in (((1.05, -1.35, 3.1), False), ((0.8, 1.9, 2.9), True)):
            q = math.radians(run * (1 if s > 0 else 0.7) * (1 if hind else -1))
            turn = lambda p, y=y, z=z, q=q: (p[0], y + (p[1] - y) * math.cos(q) - (p[2] - z) * math.sin(q), z + (p[1] - y) * math.sin(q) + (p[2] - z) * math.cos(q))
            P = [(s * x, y, z), (s * (x + 0.35), y + (0.35 if hind else -0.3), 1.65), (s * (x + 0.35), y + (0.55 if hind else -0.35), 0.75)]
            P = [turn(p) for p in P]
            m.tube(P, [0.95 if not hind else 0.9, 0.55, 0.4], skin(0.02), 6)
            c = turn((s * (x + 0.35), y + (0.55 if hind else -0.35), 0.0))
            base = m.m.copy()
            m.at(base @ MOVE(c[0], c[1], c[2]) @ ROT(math.degrees(q), "X"))
            m.lathe([(0, 1.0, b), (0.5, 1.0, b), (0.52, 0.75, b), (0.72, 0.0, b), (0, 0, b)], 7, u=0.45)
            m.at(base)
    m.tube([(0, 2.6, 3.2), (0, 3.3, 3.0), (0.3, 3.6, 1.9)], [0.2, 0.15, 0.1], lambda t, q: m.g(a, u), 4)
    m.orb((0.32, 3.62, 1.6), 0.34, b, 0)


def cedar(m, h=6.0, r=2.0, tiers=4, rows=("cedar", "green"), trunk="wood"):
    """Flat-topped cedar, foot at z = 0: trunk and wide tiers of needles."""
    base = m.m.copy()
    m.tube([(0, 0, 0), (0.08, 0, h * 0.4), (-0.05, 0, h * 0.95)], [r * 0.16, r * 0.11, r * 0.05], lambda t, k: m.g(trunk, 0.4 + 0.1 * (k % 3)), 7)
    for q in range(tiers):
        z, rr = h * (0.36 + 0.6 * q / (tiers - 1)), r * (1 - 0.2 * q)
        for i in range(7):
            a = math.tau * (i + 0.5 * (q % 2)) / 7
            c, s = math.cos(a), math.sin(a)
            m.ribbon([(0, 0, z), (rr * 0.5 * c, rr * 0.5 * s, z + 0.22 * rr * 0.4), (rr * 0.85 * c, rr * 0.85 * s, z + 0.05), (rr * c, rr * s, z - 0.12 * rr)], [rr * 0.2, rr * 0.75, rr * 0.55, 0], (0, 0, 1), 0.3, rows, 0.15, 0.95)
        m.at(base)
    m.spike((0, 0, h * 0.94), (0, 0, 1), r * 0.16, h * 0.14, (0, 0, 0), rows, 5)


def axe(m, L=4.4, blade=("brass", "sun"), haft="wood", wrap="lapis"):
    """Bronze axe, haft along Z through the origin, edge to +X."""
    m.tube([(0.06, 0, -L * 0.55), (0, 0, 0), (-0.04, 0, L * 0.45)], [0.15, 0.13, 0.15], lambda t, k: m.g(haft, 0.4 + 0.12 * (k % 3)), 6)
    for z in (-L * 0.42, -L * 0.36, L * 0.18):
        m.lathe([(0, z + 0.1, wrap), (0.2, z + 0.08, wrap), (0.2, z - 0.08, wrap), (0, z - 0.1, wrap)], 8, u=0.55)
    z = L * 0.32
    m.slab([(-0.5, 0, z + 0.2), (-0.5, 0, z - 0.2), (0.3, 0, z - 0.35), (1.35, 0, z - 1.0), (1.35, 0, z + 0.9), (0.3, 0, z + 0.35)], 0.42, blade[0], None, 0.5)
    m.arc(1.62, -44, 40, 0.62, (blade[1], blade[0]), 0.24, 8, c=(0.1, 0, z - 0.03), ends=(0.4, 0.4))


def rosette(m, r=2.0, rows=("gold", "lapis"), n=8, z=0.0):
    """Flat eight-petal rosette on the floor."""
    base = m.m.copy()
    for i in range(n):
        m.at(base @ ROT(360 * i / n, "Z"))
        m.ribbon([(r * 0.16, 0, z + 0.05), (r * 0.55, 0, z + 0.1), (r * 0.86, 0, z + 0.08), (r, 0, z + 0.04)], [r * 0.12, r * 0.34, r * 0.24, 0], (0, 0, 1), 0.3, rows, 0.4, 1.0)
    m.at(base)
    m.lathe([(0, z + 0.24, rows[0]), (r * 0.16, z + 0.16, rows[0]), (r * 0.2, z, rows[0]), (0, z - 0.02, rows[0])], 10, u=0.6)


def wedge(m, c, L=0.6, ang=0.0, row="wood", y=0.0):
    """One pressed writing wedge in the front plane."""
    base = m.m.copy()
    m.at(base @ MOVE(c[0], y, c[1]) @ ROT(ang, "Y"))
    m.slab([(-0.2 * L, 0, 0), (0.2 * L, 0, 0), (0.05 * L, 0, -L), (-0.05 * L, 0, -L)], 0.12, row, None, 0.4)
    m.at(base)


def debris(m, n, r, row="terra", s=0.5, z=0.3):
    for i in range(n):
        a = math.tau * (i + 0.3 * math.sin(i * 2.1)) / n
        q = r * (0.72 + 0.28 * abs(math.sin(i * 1.7)))
        m.at(MOVE(q * math.cos(a), q * math.sin(a), z + 0.35 * abs(math.sin(i * 2.6))) @ ROT(50 * i, "Z") @ ROT(37 * i, "X"))
        m.box((0, 0, 0), (s * 1.5, s * 0.9, s * 0.7), row, 0.5, chamfer=0.2)
    m.at(Matrix())


def half(draw, keep=1):
    """The mirrored twin of a one-sided draw function."""
    return draw if keep > 0 else lambda m: m.place(MIRROR, draw)


def cloth(m, rows, t=0.12, front="hot", back="sea", hem="gold", u=0.36, k=0.32):
    """Closed sheet over a grid of points (rows along it, points across it): its own colour on each side, a hem of another along both long edges.
    `front` is the side that looks along (down the sheet) x (across it)."""
    P = [[V(p) for p in r] for r in rows]
    R, C = len(P), len(P[0])
    F, B = [], []
    for i in range(R):
        f, b = [], []
        for j in range(C):
            d = P[min(i + 1, R - 1)][j] - P[max(i - 1, 0)][j]
            s = P[i][min(j + 1, C - 1)] - P[i][max(j - 1, 0)]
            n = d.cross(s)
            n = n.normalized() * t / 2 if n.length > 1e-9 else V((0, 0, t / 2))
            f.append(P[i][j] + n)
            b.append(P[i][j] - n)
        F.append(f)
        B.append(b)
    for i in range(R - 1):
        for j in range(C - 1):
            edge = hem and C > 3 and j in (0, C - 2)
            n = F[i][j] - B[i][j] + F[i + 1][j + 1] - B[i + 1][j + 1]
            m.lit([F[i][j], F[i][j + 1], F[i + 1][j + 1], F[i + 1][j]], hem if edge else front, n, u, k)
            m.lit([B[i][j], B[i][j + 1], B[i + 1][j + 1], B[i + 1][j]], hem if edge else back, -n, u, k)
        for j, o in ((0, 1), (C - 1, C - 2)):
            m.lit([F[i][j], F[i + 1][j], B[i + 1][j], B[i][j]], hem or front, P[i][j] - P[i][o], u, k)
    for i, o in ((0, 1), (R - 1, R - 2)):
        for j in range(C - 1):
            m.lit([F[i][j], F[i][j + 1], B[i][j + 1], B[i][j]], hem or front, P[i][j] - P[o][j], u, k)


def silk(m, path, widths, normals, t=0.1, front="hot", back="sea", hem="gold", rim=0.1):
    """A ribbon of cloth(): `normals` = where its front looks (one vector, or one for each point of the path)."""
    P = [V(p) for p in path]
    rows = []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        n = V(normals[i]) if isinstance(normals, list) else V(normals)
        s = n.cross(d).normalized() * max(widths[i], 0.06) / 2
        rows.append([p + s * w for w in (-1, -1 + 2 * rim, 1 - 2 * rim, 1)])
    cloth(m, rows, t, front, back, hem)


def flare(m, r=1.5, up=1.6, rows=("sun", "gold"), w=0.34):
    """Four-point light: a tall thin star that faces the viewer, middle at the origin."""
    for a, L in ((90, r * up), (270, r * up * 0.8), (0, r), (180, r)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.ribbon([(0, 0, 0), (L * 0.22 * c, 0, L * 0.22 * s), (L * c, 0, L * s)], [w * 0.7, w, 0], (0, -1, 0), 0.9, rows, 0.7, 1.0)


def block(m, a, b, w, row, u=0.5, d=None, chamfer=0.2, over=1.1):
    """Chamfered bar from a to b: a finger joint, a leg."""
    base, A, D = m.m.copy(), V(a), V(b) - V(a)
    m.at(base @ Matrix.Translation(A) @ D.to_track_quat("Z", "Y").to_matrix().to_4x4())
    m.box((0, 0, D.length / 2), (w, d or w, D.length * over), row, u, chamfer=chamfer)
    m.at(base)


def tuft(m, x, y, h=1.5, n=6, seed=0.0, z=0.0, rows=("meadow", "lime")):
    """Tuft of grass blades that fall outwards."""
    for i in range(n):
        a = seed + 2.4 * i
        c, s = math.cos(a), math.sin(a)
        k = 0.35 + 0.65 * ((i * 3 + 1) % n) / n
        hh = h * (1.05 - 0.45 * k)
        p = [(x + 0.1 * h * c, y + 0.1 * h * s, z), (x + 0.2 * h * k * c, y + 0.2 * h * k * s, z + hh * 0.55), (x + 0.62 * h * k * c, y + 0.62 * h * k * s, z + hh)]
        m.ribbon(p, [0.2 * h, 0.25 * h, 0], (c, s, 0.5), 0.3, rows, 0.12 + 0.1 * (i % 3), 0.95)


def daisy(m, x, y, z=0.9, r=0.5):
    base = m.m.copy()
    m.tube([(x, y, 0), (x, y, z)], [0.05, 0.05], lambda t, k: m.g("meadow", 0.4), 3)
    m.at(base @ MOVE(x, y, z))
    m.flower(7, r, r * 0.52, ("white", "white"), "sun", (0, -0.45, 1), 0.2, True)
    m.at(base)


def peak(m, c, r, h, seed=0.0, rows=("loam", "meadow"), n=9, moss=0.55):
    """Faceted hill: rock below, moss from `moss` of its height up."""
    C = V(c)
    rings = []
    for lvl, (z, k) in enumerate(((0, 1.0), (0.3, 0.8), (moss, 0.52), (0.82, 0.26), (1, 0.0))):
        ring = []
        for i in range(n):
            a = math.tau * (i + 0.5 * (lvl % 2)) / n
            j = 1 + 0.17 * math.sin(i * 2.7 + seed + lvl * 1.9)
            ring.append(C + V((r * k * j * math.cos(a), r * k * j * math.sin(a) * 0.8, h * z * (1 + (0.08 * math.sin(i * 3.3 + seed) if 0 < lvl < 4 else 0)))))
        rings.append(ring)
    mid = C + V((0, 0, h * 0.3))
    for lvl in range(4):
        for i in range(n):
            a, b, d, e = rings[lvl][i], rings[lvl][(i + 1) % n], rings[lvl + 1][i], rings[lvl + 1][(i + 1) % n]
            row = rows[1] if lvl >= 2 or (lvl == 1 and (i * 5 + int(seed)) % 4 == 0) else rows[0]
            for tri in ((a, b, d), (b, e, d)) if lvl < 3 else ((a, b, d),):
                m.lit(list(tri), row, sum(tri, V()) / 3 - mid, 0.5, 0.45)
    m.lit(rings[0][::-1], rows[0], (0, 0, -1))
