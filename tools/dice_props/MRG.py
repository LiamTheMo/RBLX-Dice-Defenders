"""MRG: what the merge abilities of 2026-12-26 show, plus the shared Duo Merge and bond pieces. One mesh per panel of the
ChatGPT sheets Assets/Models/Dice/_overhaul_v3/merge_v1/sheet_{a,b,c,d}.png. Heads look to the front (-Y); ground props stand on z = 0."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, math


# ---- shared shapes ---------------------------------------------------------------------------------------------------------------
def loft(m, secs, row, u=0.5):
    """Faceted body along Y: secs = (y, z, half width, up, down) from the back to the front. row = name or f(band, facet)."""
    R = []
    for y, z, w, a, b in secs:
        half = [(0, a), (0.6 * w, 0.8 * a), (w, 0.1 * a), (0.78 * w, -0.62 * b), (0, -b)]
        R.append([V((x, y, z + h)) for x, h in half] + [V((-x, y, z + h)) for x, h in half[3:0:-1]])
    pick = row if callable(row) else (lambda i, j: row)
    for i in range(len(R) - 1):
        c = sum(R[i] + R[i + 1], V()) / 16
        for j in range(8):
            q = [R[i][j], R[i][(j + 1) % 8], R[i + 1][(j + 1) % 8], R[i + 1][j]]
            m.lit(q, pick(i, min(j, 7 - j)), sum(q, V()) / 4 - c, u)
    for ring, d in ((R[0], 1), (R[-1], -1)):
        m.lit(ring, pick(0 if d > 0 else len(R) - 2, 0), (0, d, 0), u)


def both(m, draw):
    """draw(m) and its mirror image."""
    b = m.m.copy()
    draw(m)
    m.at(b @ MIRROR)
    draw(m)
    m.at(b)


def heart(s):
    return [(s * x, s * z) for x, z in ((0, -1.25), (0.62, -0.62), (1.12, 0.05), (1.15, 0.6), (0.8, 0.98), (0.36, 0.95), (0, 0.6), (-0.36, 0.95), (-0.8, 0.98), (-1.15, 0.6), (-1.12, 0.05), (-0.62, -0.62))]


def torus(m, r, rad, row, n=14, k=6, rz=None, u=0.5):
    """Chunky faceted ring standing in the front plane."""
    rz = rz or r
    P = []
    for i in range(n):
        a = math.tau * i / n
        c, d = V((r * math.cos(a), 0, rz * math.sin(a))), V((math.cos(a), 0, math.sin(a)))
        P.append((c, [c + d * rad * math.cos(math.tau * j / k) + V((0, rad * math.sin(math.tau * j / k), 0)) for j in range(k)]))
    for i in range(n):
        (c0, a), (c1, b) = P[i], P[(i + 1) % n]
        for j in range(k):
            q = [a[j], a[(j + 1) % k], b[(j + 1) % k], b[j]]
            m.lit(q, row, sum(q, V()) / 4 - (c0 + c1) / 2, u)


def disc(m, r, depth, row, n=14, y=0.0, rz=None, u=0.4):
    m.plate([(x, z * (rz or r) / r) for x, z in CIRC(r, n, 180 / n)], depth, row, 0.06, y=y, u=u)


def die(m, side, face, edge="gold", pip="sun", s=3.0, r=0.085):
    """Chunky die: thick metal edges, coloured faces, round pips (front 3, top 5, sides 2 and 4)."""
    m.box((0, 0, 0), (s, s, s), edge, 0.5, chamfer=0.12)
    q, h = s * 0.4, s / 2 + 0.04
    spots = {3: [(-1, 1), (0, 0), (1, -1)], 5: [(-1, 1), (1, 1), (0, 0), (-1, -1), (1, -1)], 2: [(-1, 1), (1, -1)], 4: [(-1, 1), (1, 1), (-1, -1), (1, -1)], 1: [(0, 0)]}
    b = m.m.copy()
    for rot, n in ((ROT(0, "Z"), 3), (ROT(90, "Z"), 2), (ROT(-90, "Z"), 4), (ROT(180, "Z"), 1), (ROT(-90, "X"), 5)):
        m.at(b @ rot)
        m.plate([(-q, -q), (q, -q), (q, q), (-q, q)], 0.12, face, 0.06, y=-h, u=side)
        for x, z in spots[n]:
            m.plate([(x * q * 0.55 + a, z * q * 0.55 + c) for a, c in CIRC(s * r, 6 if r < 0.1 else 8)], 0.1, pip, 0.2, y=-h - 0.08, u=0.6)
    m.at(b)


def burst(m):  # floor star of an impact
    m.hoop(3.4, 2.6, 0.5, "fire", 24, wob=lambda i: (1.25 if i % 4 == 0 else 0.92) if i % 2 == 0 else 0.55, u=0.55)
    m.hoop(2.3, 1.9, 0.75, "sun", 16, wob=lambda i: 1.15 if i % 2 == 0 else 0.62, u=0.62)
    m.cracks(2.2, 5.0, 9, "fire", 0.42, 0.06, seed=2)


# ---- sheet a ---------------------------------------------------------------------------------------------------------------------
def venom(m):  # C04: skull in a poison cloud, foot on the floor
    for x, y, z, r, row in ((-1.5, 0.6, 4.5, 1.1, "lime"), (0.2, 0.8, 5.0, 1.2, "lime"), (1.7, 0.6, 4.3, 1.1, "lime"), (-2.6, 0.5, 3.2, 1.0, "lime"), (2.7, 0.5, 3.1, 1.0, "lime"), (-2.0, 0.7, 2.2, 0.9, "purple"), (2.1, 0.7, 2.1, 0.95, "purple"), (-1.4, 0.9, 1.1, 0.8, "purple"), (1.5, 0.9, 1.0, 0.8, "purple")):
        m.orb((x, y, z), r, row, 0, u=0.42)
    m.orb((0, -0.5, 3.7), 1.55, "lime", 1, sq=(1.05, 0.95, 0.92), u=0.62)
    m.box((0, -1.35, 2.45), (1.5, 0.9, 0.85), "lime", 0.6, chamfer=0.15)

    def eye(q):
        q.plate([(0.25, 3.35), (0.95, 3.25), (1.2, 3.75), (0.35, 3.95)][::1], 0.5, "shadow", 0.12, y=-1.85, u=0.35)
    both(m, eye)
    m.plate([(-0.24, 2.8), (0.24, 2.8), (0, 3.2)], 0.4, "shadow", 0.1, y=-1.9, u=0.35)
    for i in range(4):
        m.box((-0.54 + 0.36 * i, -1.75, 2.0 - 0.12 * (i % 2)), (0.27, 0.3, 0.62), "lime", 0.75)
    for x, y, z in ((-2.4, -0.9, 1.5), (2.3, -0.8, 1.3), (-1.0, -1.6, 1.0), (1.2, -1.7, 1.2)):
        m.gem((x, y, z), 0.2, 0.5, "lime", 4, u=0.7)
    m.hoop(3.5, 1.6, 0.35, "lime", 18, wob=lambda i: 1 + 0.16 * math.sin(i * 2.3), u=0.55)


def wave(m):  # C06: breaking wave, crest curls to the front, foot on the floor
    prof = [(2.7, 0.0), (1.9, 1.4), (1.3, 3.0), (0.4, 4.3), (-0.9, 4.9), (-2.1, 4.6), (-2.7, 3.7), (-2.0, 4.0), (-1.1, 3.8), (-0.5, 2.9), (-0.5, 1.6), (-1.2, 0.6), (-2.6, 0.0)]
    rows = ["blue", "blue", "blue", "aqua", "white", "white", "white", "aqua", "cyan", "aqua", "blue", "aqua"]
    n, L = 7, 7.4
    P = []
    for i in range(n + 1):
        t = i / n
        k = 0.62 + 0.38 * math.sin(math.pi * min(1, t * 0.8 + 0.12)) + (0.05 if i % 2 else -0.03)
        P.append([V((-L / 2 + L * t, y * (0.8 + 0.2 * k), z * k)) for y, z in prof])
    for i in range(n):
        for j in range(len(prof) - 1):
            q = [P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]]
            a, b = prof[j], prof[j + 1]
            out = V((0, b[1] - a[1], a[0] - b[0]))  # left of the path: outside of the sheet
            m.lit(q, "cyan" if rows[j] == "aqua" and (i + j) % 2 else rows[j], out if out.length else (0, 0, 1), 0.52)
    for i, d in ((0, -1), (n, 1)):  # end caps: strips between the back and the hollow front of the profile
        for j in range(6):
            m.lit([P[i][j], P[i][j + 1], P[i][11 - j], P[i][12 - j]] if j < 5 else [P[i][5], P[i][6], P[i][7]], "white" if j > 3 else ("aqua" if j % 2 else "blue"), (d, 0, 0), 0.6)
    m.lit([P[0][0], P[0][-1], P[n][-1], P[n][0]], "blue", (0, 0, -1), 0.2)
    for i in range(7):
        t = (i + 0.5) / 7
        m.orb((-L / 2 + L * t, -2.35 + 0.15 * (i % 2), 3.9 + 0.55 * math.sin(math.pi * t)), 0.5 + 0.12 * (i % 3), "white", 0, u=0.62)
        m.orb((-L / 2 + L * t, -2.7, 0.25), 0.42 + 0.14 * ((i + 1) % 3), "white", 0, u=0.55)


def boar(m):  # C08: charging boar head
    loft(m, [(2.6, 0.5, 1.0, 1.1, 1.0), (1.5, 0.6, 1.95, 1.9, 1.6), (0.2, 0.4, 1.95, 1.75, 1.6), (-0.9, 0.0, 1.35, 1.25, 1.2), (-1.8, -0.35, 0.95, 0.85, 0.8), (-2.3, -0.4, 0.8, 0.7, 0.7)], lambda i, j: "slate" if j < 3 else "navy", 0.42)
    m.at(MOVE(0, -2.45, -0.4))
    m.plate(CIRC(0.85, 8, 22), 0.4, "rose", 0.18, u=0.55)
    for s in (-1, 1):
        m.plate([(s * 0.34 + x, z) for x, z in CIRC(0.19, 5, 90)], 0.2, "wine", 0.1, y=-0.2, u=0.3)
    m.at(MOVE(0, 0, 0))

    def side(q):
        q.tube([(0.75, -1.7, -0.95), (1.35, -2.1, -0.95), (1.65, -2.35, -0.35), (1.6, -2.4, 0.35)], [0.3, 0.3, 0.22, 0], lambda t, k: q.g("bone", 0.45 + 0.4 * t + 0.08 * (k % 2)), n=5)
        q.slab([(0.5, -1.55, 0.72), (1.2, -0.95, 0.95), (1.25, -1.0, 0.55), (0.62, -1.55, 0.42)], 0.25, "red", u=0.62)
        q.slab([(0.35, -1.6, 0.95), (1.4, -0.8, 1.45), (1.35, -0.9, 1.0), (0.45, -1.65, 0.7)], 0.3, "navy", u=0.45)
        q.leaf((1.3, 0.4, 1.5), (2.1, 0.7, 3.0), (0.3, -1, 0), 1.3, rows=("slate", "crimson"), thick=0.3, lo=0.3)
        for i, (x, y, z, h) in enumerate(((1.5, 1.2, 1.4, 2.0), (1.9, 1.3, 0.3, 1.9), (1.6, 1.4, -0.8, 1.6), (0.75, 1.0, 2.0, 2.4))):
            q.spike((x * 0.8, y, z * 0.85), V((x * 0.45, 1.5, z * 0.4)).normalized(), 0.75, h, rows=("slate", "navy"), n=4, lo=0.25)
    both(m, side)
    for y, z, h in ((-0.2, 1.9, 1.6), (0.8, 2.3, 2.2), (1.8, 2.0, 2.3)):
        m.spike((0, y, z), V((0, 0.75, 1)).normalized(), 0.6, h, rows=("slate", "navy"), n=4, lo=0.3)


def crow(m):  # C09: diving crow, wings wide
    loft(m, [(2.6, 0.5, 0.35, 0.3, 0.3), (1.2, 0.3, 0.95, 0.8, 0.8), (0, 0.1, 1.05, 0.9, 0.95), (-1.0, 0.15, 0.85, 0.85, 0.75), (-1.7, 0.1, 0.5, 0.5, 0.5)], "void", 0.62)
    m.gem((0, -1.75, 0), 0.34, 0.01, "lilac")
    m.tube([(0, -1.5, 0.1), (0, -2.1, 0.0), (0, -2.75, -0.45)], [0.42, 0.3, 0], lambda t, k: m.g("lilac", 0.35 + 0.35 * (k % 2) + 0.2 * t), n=4)

    def side(q):
        q.slab([(0.42, -1.45, 0.42), (0.78, -1.05, 0.6), (0.72, -1.15, 0.28)], 0.2, "magenta", u=0.85)
        q.tube([(0.6, 0, 0.4), (1.9, 0.2, 1.3), (3.0, 0.4, 1.9)], [0.4, 0.34, 0.12], lambda t, k: q.g("shadow", 0.4 + 0.3 * (k % 2)), n=5)
        for i, (x, tx, ty, tz, w) in enumerate(((2.9, 4.3, 0.5, 4.4, 1.0), (2.7, 5.0, 0.9, 3.0, 1.1), (2.2, 4.7, 1.3, 1.6, 1.15), (1.5, 3.7, 1.7, 0.5, 1.15), (0.8, 2.3, 2.0, -0.2, 1.0))):
            b = V((x, 0.2, 0.5 + 0.45 * x))
            q.leaf(b, (tx, ty, tz), (0.3, 0.55, -1), w * 1.5, rows=("violet", "purple"), thick=0.08, lo=0.35)
            q.leaf(b + V((0, -0.08, 0.06)), V((tx, ty, tz)) * 0.94 + b * 0.06 + V((0, -0.08, 0.06)), (0.3, 0.55, -1), w * 1.05, rows=("void", "shadow"), thick=0.2, lo=0.35, hi=0.8)
        q.leaf((0.15, 2.0, 0.4), (0.9, 4.0, 0.3), (1, 0, 0), 0.9, rows=("violet", "void"), thick=0.2, lo=0.3)
        for k in (-0.22, 0, 0.22):
            q.tube([(0.45, -0.3, -0.7), (0.45 + k, -0.8, -1.2), (0.45 + k * 1.5, -0.95, -1.7)], [0.14, 0.1, 0], lambda t, j: q.g("lilac", 0.55), n=3)
    both(m, side)


def love(m):  # C10: heart gem with a ribbon round it
    m.plate(heart(2.1), 2.0, "magenta", 0.45, "magenta", u=0.5)
    p = []
    for i in range(15):
        a = math.radians(-150 + 400 * i / 14)
        p.append((2.75 * math.cos(a), 1.7 * math.sin(a), -1.5 + 3.4 * i / 14))
    m.ribbon(p, [0] + [0.62] * 13 + [0], (0, 0, 1), 0.16, ("lime", "green"), 0.5, 0.95, side=(0.1, 0, 1))
    for x, z, s in ((-2.6, 1.3, 0.42), (2.4, 2.4, 0.5), (2.6, -1.6, 0.4)):
        m.plate([(x + a, z + b) for a, b in heart(s)], 0.45, "rose", 0.4, u=0.55)


def turbo(m):  # C11: burning speedometer, stands on the floor
    m.at(MOVE(0, 0, 2.7))
    torus(m, 2.2, 0.36, "iron", 16, 5, u=0.55)
    disc(m, 2.1, 0.4, "coal", 16, u=0.4)
    for i in range(9):
        a = math.radians(-10 + 200 * i / 8)
        m.at(MOVE(1.62 * math.cos(a), -0.28, 2.7 + 1.62 * math.sin(a)) @ ROT(90 - math.degrees(a), "Y"))
        m.box((0, 0, 0), (0.2, 0.16, 0.5), "yellow", 0.6)
    m.at(MOVE(0, 0, 2.7))
    m.ribbon([(0.1, -0.42, 0.05), (0.8, -0.45, 0.38), (1.7, -0.42, 0.85)], [0.42, 0.34, 0], (0, -1, 0), 0.5, ("red", "crimson"), 0.45, 0.9)
    m.orb((0, -0.4, 0), 0.42, "iron", 0, u=0.6)
    for i, (a, h) in enumerate(((150, 1.6), (125, 2.1), (100, 2.6), (75, 2.2), (50, 2.6), (28, 1.7))):
        d = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        m.flame(d * 2.2, h, 1.2, 0.2 * (-1) ** i, up=d + V((0, 0, 0.6)), thick=0.4)

    def side(q):
        q.bolt([(2.4, -0.3, 1.5), (3.5, -0.3, 1.2), (2.7, -0.3, 0.3), (3.6, -0.3, 0.1), (2.2, -0.3, -2.0)], 0.95, ("yellow", "fire"))
    both(m, side)


# ---- sheet b ---------------------------------------------------------------------------------------------------------------------
def psychic(m):  # C12: green hand reaches up from the floor, palm to the front
    m.hand("teal", 12, 11, u=0.42, thumb=48)
    m.at(MOVE(0, -0.36, 1.25))
    m.plate(CIRC(0.68, 6, 30), 0.3, "lime", 0.5, "neon", u=0.6)
    m.at(MOVE(0, 0, 0))
    for i in range(4):  # lit knuckles follow the fingers
        q = MOVE(-0.72 + 0.48 * i, 0, 1.9) @ ROT(11 * (i - 1.5), "Y")
        k = (0.86, 1.0, 0.94, 0.76)[i]
        for j in range(3):
            q = q @ ROT(12, "X")
            ln = (0.8, 0.62, 0.5)[j] * k
            m.at(q)
            m.box((0, -0.24, ln * 0.6), (0.3, 0.14, ln * 0.7), "lime", 0.7)
            q = q @ MOVE(0, 0, ln)
    m.at(MOVE(0, 0, 0))
    for i in range(9):
        a = math.tau * i / 9
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 0.9, (d * 0.75 + V((0, 0, 1))).normalized(), 0.42, 1.5 if i % 2 else 1.0, rows=("neon", "lime"), n=4, lo=0.35)
    m.hoop(1.6, 1.2, 0.2, "lime", 14, wob=lambda i: 1.2 if i % 2 else 0.85, u=0.6)
    m.at(MOVE(0, 0, 5.2) @ ROT(12, "X"))
    m.hoop(1.5, 0.4, 0.16, "neon", 18, u=0.7)


def paw(m):  # C14: lucky paw comes down, pads to the front
    m.at(ROT(-18, "X"))
    m.lathe([(0, 6.6, "white"), (1.15, 6.6, "white"), (1.05, 3.1, "white"), (0, 3.1, "white")], 8, u=0.5)
    m.lathe([(0, 3.7, "gold"), (1.3, 3.7, "gold"), (1.5, 3.3, "gold"), (1.35, 2.8, "gold"), (0, 2.8, "gold")], 8, u=0.5)
    m.orb((0, 0, 1.75), 1.95, "white", 1, sq=(1.05, 0.8, 0.95), u=0.5)
    for x, z in ((-1.32, 1.75), (-0.48, 2.45), (0.48, 2.45), (1.32, 1.75)):
        m.orb((x, -0.95, z), 0.66, "white", 1, sq=(0.9, 0.9, 1.1), u=0.6)
        m.orb((x, -1.5, z + 0.02), 0.42, "pink", 0, sq=(0.85, 0.42, 1.15), u=0.42)
    m.plate([(0, 1.55), (0.62, 1.3), (1.02, 0.7), (0.8, 0.2), (0.3, 0.12), (0, 0.25), (-0.3, 0.12), (-0.8, 0.2), (-1.02, 0.7), (-0.62, 1.3)], 1.0, "pink", 0.35, y=-1.35, u=0.42)
    m.at(MOVE(0, 0, 0))


def seal(m):  # C17: the snake-and-fangs command seal, stands round an enemy (middle at 2.6)
    m.at(MOVE(0, 0, 2.6))

    def jaw(q):
        q.plate([(-1.0, 2.6), (1.0, 2.6), (1.15, 2.15), (0.55, 1.9), (-0.55, 1.9), (-1.15, 2.15)], 0.5, "violet", 0.2, u=0.5)
        for s in (-1, 1):
            q.spike((s * 0.68, 0, 2.05), (0, 0, -1), 0.34, 1.25, rows=("pink", "white"), n=4, lo=0.6)
    jaw(m)
    m.at(MOVE(0, 0, 2.6) @ ROT(180, "Y"))
    jaw(m)
    m.at(MOVE(0, 0, 2.6))
    for r, w in ((2.4, 0.5), (3.1, 0.36)):
        m.arc(r, 25, 155, w, ("violet", "purple"), axes=((0, 0, 1), (1, 0, 0)), lo=0.5, hi=0.7)
        m.arc(r, 25, 155, w, ("violet", "purple"), axes=((0, 0, 1), (-1, 0, 0)), lo=0.5, hi=0.7)
    m.plate([(-0.9, 1.5), (0.9, 1.5), (1.25, 0.95), (0.6, 0.55), (0, 0.7), (-0.6, 0.55), (-1.25, 0.95)], 0.4, "violet", 0.2, y=0.9, u=0.45)
    for s in (-1, 1):
        m.plate([(s * 0.3, 1.0), (s * 0.85, 1.25), (s * 0.7, 0.95)], 0.24, "shadow", 0.1, y=0.62, u=0.3)
    m.at(MOVE(0, 0, 0))
    m.hoop(3.0, 0.4, 0.14, "violet", 24, u=0.62)
    m.hoop(2.2, 0.3, 0.14, "purple", 24, u=0.7)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        d = V((math.cos(a), math.sin(a), 0))
        m.spike(d * 1.5, (d * 0.5 + V((0, 0, 1))).normalized(), 0.32, 1.5 if i % 2 else 1.0, rows=("ice", "white"), n=4, lo=0.45)


def knight(m):  # E01: kneeling shadow knight, both hands on the sword
    m.at(MOVE(0, 0.4, 0))
    m.box((0, 0.2, 2.6), (1.9, 1.2, 1.9), "void", 0.5, chamfer=0.16)  # chest
    m.box((0, 0.3, 1.4), (1.5, 1.1, 0.9), "shadow", 0.45, chamfer=0.12)
    m.slab([(-1.3, 0.85, 3.4), (1.3, 0.85, 3.4), (2.0, 2.0, 0.2), (0.3, 2.5, 0.1), (-1.9, 2.0, 0.2)], 0.22, "plum", u=0.5)  # cape
    m.box((-0.95, -0.7, 1.4), (0.85, 1.9, 0.8), "void", 0.55, chamfer=0.14)  # raised knee
    m.box((-0.95, -1.35, 0.65), (0.75, 0.75, 1.3), "shadow", 0.5, chamfer=0.14)
    m.box((-0.95, -1.6, 0.18), (0.85, 1.2, 0.36), "void", 0.6, chamfer=0.14)
    m.box((0.95, -0.1, 0.45), (0.85, 1.7, 0.8), "void", 0.5, chamfer=0.14)  # knee on the floor
    m.box((0.95, 1.2, 0.35), (0.75, 1.3, 0.6), "shadow", 0.45, chamfer=0.14)

    def side(q):
        q.plate([(0.75, 3.1), (1.8, 2.9), (2.05, 3.45), (1.45, 3.95), (0.75, 3.8)], 1.3, "void", 0.25, u=0.6)
        q.ribbon([(0.8, -0.72, 3.15), (1.45, -0.78, 3.1), (2.05, -0.6, 3.4)], [0.16, 0.2, 0], (0, -1, 0), 0.4, ("violet", "violet"), 0.6, 0.9)
        q.tube([(1.5, 0, 3.1), (1.65, -0.7, 2.3), (0.2, -1.5, 2.7)], [0.38, 0.4, 0.34], lambda t, k: q.g("shadow", 0.35 + 0.16 * (k % 3)), n=6)
    both(m, side)
    m.box((0, -1.5, 2.75), (0.75, 0.6, 0.5), "void", 0.65, chamfer=0.2)
    m.at(MOVE(0, -1.1, 0))
    m.ribbon([(0, 0, 2.35), (0, 0, 1.5), (0, 0, 0.4), (0, 0, -0.1)], [0.62, 0.6, 0.55, 0.2], (0, -1, 0), 0.4, ("violet", "purple"), 0.95, 0.55)
    m.plate([(-0.85, 2.55), (0.85, 2.55), (0.65, 2.2), (0, 2.1), (-0.65, 2.2)], 0.4, "violet", 0.2, u=0.6)
    m.at(MOVE(0, 0.1, 0))
    loft(m, [(0.75, 4.6, 0.62, 0.7, 0.75), (0.1, 4.6, 0.8, 0.85, 0.85), (-0.55, 4.5, 0.62, 0.7, 0.9)], "void", 0.55)
    for s in (-1, 1):
        m.slab([(s * 0.1, -0.66, 4.48), (s * 0.55, -0.5, 4.68), (s * 0.5, -0.55, 4.45)], 0.12, "magenta", u=0.95)
    m.ribbon([(0, 0.1, 5.3), (0.1, 0.5, 6.2), (0.9, 0.9, 6.5), (1.9, 1.2, 5.7)], [0.4, 1.0, 0.85, 0], (0, 0, 1), 0.35, ("violet", "purple"), 0.45, 0.95, side=(0, 1, 0.3))
    m.at(MOVE(0, 0, 0))
    for i in range(10):
        a = math.tau * i / 10
        d = V((math.cos(a), math.sin(a), 0))
        m.flame(d * 2.2, 1.6 if i % 2 else 1.0, 0.6, 0.25 * (-1) ** i, rows=("violet", "purple"), normal=(0, -1, 0), up=d * 0.5 + V((0, 0, 1)))


def fangs(m, pts, row="white", r=0.24, u=0.6):
    """pts = (x, y, z, length: below 0 points down); mirrored."""
    for x, y, z, h in pts:
        for s in ((-1, 1) if x else (1,)):
            m.spike((s * x, y, z), (0, 0, 1 if h > 0 else -1), r * (1 if abs(h) > 0.6 else 0.7), abs(h), rows=(row, row), n=4, lo=u)


def tiger(m):  # E04: roaring flame tiger, leaps to the front
    row = lambda i, j: ("fire", "ember")[(i + j) % 2] if j < 2 else "sun"
    m.at(ROT(-14, "X"))
    loft(m, [(2.2, 0.8, 1.3, 1.3, 0.9), (1.0, 0.9, 2.0, 1.7, 0.9), (-0.3, 0.8, 1.8, 1.45, 0.7), (-1.4, 0.55, 1.15, 0.95, 0.5), (-2.4, 0.4, 0.95, 0.7, 0.45), (-2.75, 0.4, 0.7, 0.45, 0.3)], row, 0.55)
    m.plate([(-0.5, 0.95), (0.5, 0.95), (0.3, 0.55), (0, 0.4), (-0.3, 0.55)], 0.35, "rust", 0.2, y=-2.75, u=0.45)
    fangs(m, [(0.62, -2.3, 0.1, -1.15), (0.25, -2.6, 0.12, -0.45), (0.8, -1.5, 0.15, -0.5)])
    m.at(MOVE(0, 0, 0) @ ROT(24, "X"))
    loft(m, [(1.4, -0.6, 1.4, 0.6, 0.8), (0.1, -0.7, 1.3, 0.35, 0.7), (-1.4, -0.75, 0.95, 0.25, 0.55), (-2.2, -0.75, 0.6, 0.2, 0.35)], lambda i, j: "ember" if j < 1 else "fire", 0.5)
    m.plate([(-0.7, -0.5), (0.7, -0.5), (0.5, -0.25), (-0.5, -0.25)], 2.6, "crimson", 0.2, y=-0.6, u=0.6)
    fangs(m, [(0.55, -1.9, -0.6, 0.95), (0.2, -2.0, -0.6, 0.4), (0.8, -1.1, -0.5, 0.4)])
    m.at(ROT(-14, "X"))

    def side(q):
        q.slab([(0.42, -1.5, 1.2), (1.15, -0.85, 1.62), (1.2, -0.9, 1.25), (0.55, -1.55, 0.95)], 0.24, "yellow", u=0.92)
        q.slab([(0.3, -1.45, 1.5), (1.3, -0.6, 2.05), (1.25, -0.75, 1.66), (0.42, -1.55, 1.25)], 0.3, "ember", u=0.35)
        q.leaf((1.1, 0.4, 2.0), (1.9, 0.7, 3.6), (0.4, -1, 0), 1.4, rows=("fire", "ember"), thick=0.3, lo=0.4)
        for i, (x, y, z) in enumerate(((1.7, -0.1, 1.3), (1.8, 0.7, 0.7))):  # stripes
            q.ribbon([(x * 0.6, y - 0.4, z + 0.9), (x * 1.05, y, z), (x * 0.95, y + 0.1, z - 0.8)], [0, 0.36, 0], (1, -0.3, 0.2), 0.6, ("rust", "rust"), 0.35, 0.5)
        for i, (x, z, h) in enumerate(((0.9, 2.2, 2.6), (1.7, 1.6, 3.0), (2.0, 0.6, 3.2), (1.8, -0.5, 2.8), (1.1, -1.3, 2.2))):
            d = V((x * 0.42, 1.25, z * 0.3))
            q.flame((x * 0.85, 0.9, z * 0.9), h, 1.4, 0.14 * (-1) ** i, rows=("sun", "ember") if i % 2 else ("fire", "ember"), normal=V((x, -0.2, z)).normalized(), up=d)
    both(m, side)
    m.flame((0, 0.9, 2.1), 3.0, 1.5, 0.1, normal=(0, -0.4, 1), up=(0, 1.2, 0.7))
    m.at(MOVE(0, 0, 0))


ICO = [(0, s, t * 1.618) for s in (-1, 1) for t in (-1, 1)] + [(s, t * 1.618, 0) for s in (-1, 1) for t in (-1, 1)] + [(t * 1.618, 0, s) for s in (-1, 1) for t in (-1, 1)]


def ball(m):  # E05: spiked iron ball on its chain, ball centre at the origin
    m.orb((0, 0, 0), 1.75, "iron", 1, u=0.42)
    for d in ICO:
        d = V(d).normalized()
        if d.z < 0.9:
            m.spike(d * 1.55, d, 0.6, 1.25, rows=("gold", "brass"), n=5, lo=0.35)
    m.chain([(0, 0, 1.7), (1.4, 0.5, 4.0), (2.6, 1.0, 6.6)], "brass", L=1.25, r=0.2, w=0.8)


# ---- sheet c ---------------------------------------------------------------------------------------------------------------------
def wolf(m):  # E10: shadow wolf bursts out of a black pool
    row = lambda i, j: "navy" if (i + j) % 3 == 0 else "void"
    m.hoop(3.2, 3.19, 0.2, "void", 16, wob=lambda i: 1 + 0.12 * math.sin(i * 2.1), u=0.4)
    m.hoop(3.5, 0.4, 0.16, "blue", 18, a0=20, a1=150, u=0.6)
    m.hoop(3.5, 0.4, 0.16, "blue", 18, a0=200, a1=330, u=0.6)
    m.at(MOVE(0, 0.2, 2.5) @ ROT(-10, "X"))
    loft(m, [(1.8, -0.9, 1.5, 1.6, 1.9), (0.9, 0.5, 1.5, 1.35, 1.6), (-0.3, 0.8, 1.35, 1.05, 0.7), (-1.3, 0.55, 0.75, 0.6, 0.4), (-2.5, 0.35, 0.5, 0.42, 0.3), (-2.8, 0.35, 0.32, 0.25, 0.2)], row, 0.5)
    fangs(m, [(0.34, -2.35, 0.15, -0.85), (0.42, -1.6, 0.2, -0.55), (0.12, -2.55, 0.15, -0.4)], r=0.19)
    m.at(MOVE(0, 0.2, 2.5) @ ROT(20, "X"))
    loft(m, [(0.9, -0.5, 1.0, 0.4, 0.8), (-0.6, -0.55, 0.7, 0.2, 0.5), (-1.9, -0.5, 0.42, 0.15, 0.3)], lambda i, j: "blue" if j == 3 else "void", 0.5)
    fangs(m, [(0.32, -1.65, -0.4, 0.75), (0.4, -0.9, -0.4, 0.5), (0.12, -1.8, -0.4, 0.35)], r=0.18)
    m.at(MOVE(0, 0.2, 2.5) @ ROT(-10, "X"))

    def side(q):
        q.slab([(0.35, -1.35, 1.0), (1.05, -0.65, 1.35), (1.0, -0.75, 1.0), (0.5, -1.35, 0.8)], 0.22, "cyan", u=0.92)
        q.leaf((0.85, 0.3, 1.5), (1.4, 0.7, 3.3), (0.5, -1, 0), 1.2, rows=("blue", "void"), thick=0.3, lo=0.25)
        for i, (x, z, h) in enumerate(((1.2, 1.0, 2.0), (1.5, 0.0, 2.2), (1.6, -1.1, 2.1), (1.0, 1.6, 1.9))):
            q.spike((x * 0.8, 0.6, z), V((x * 0.5, 1.2, z * 0.25 - 0.25)).normalized(), 0.62, h, rows=("blue", "void", "void", "navy"), n=4, lo=0.3)
        q.spike((0.9, -0.6, -1.4), (0.2, -0.35, -1), 0.5, 1.4, rows=("blue", "void"), n=4, lo=0.4)
    both(m, side)
    m.at(MOVE(0, 0, 0))
    for i in range(7):
        a = math.radians(200 + 140 * i / 6)
        m.spike((2.5 * math.cos(a), 2.3 * math.sin(a), 0), V((math.cos(a) * 0.4, math.sin(a) * 0.4, 1)).normalized(), 0.45, 1.1 + 0.5 * (i % 2), rows=("void", "navy"), n=4, lo=0.2)


def foot(m):  # L05: robot foot stamps, sole on the floor, toes to the front
    for i in (-1, 0, 1):
        m.box((i * 1.25, -1.9, 0.75), (1.15, 1.7, 1.5), "slate", 0.55, chamfer=0.12)
        m.box((i * 1.25, -2.72, 0.5), (0.8, 0.2, 0.5), "navy", 0.4)
    m.box((0, 0.2, 1.05), (3.7, 2.7, 2.1), "slate", 0.45, chamfer=0.1)
    m.box((0, -0.5, 2.15), (1.7, 1.5, 0.5), "orange", 0.6, chamfer=0.15)
    m.box((0, 1.5, 1.2), (2.7, 1.0, 1.8), "orange", 0.5, chamfer=0.12)
    m.box((0, 0.5, 2.9), (1.7, 1.6, 1.5), "coal", 0.5, chamfer=0.1)
    for s in (-1, 1):
        m.box((s * 1.0, 0.5, 2.8), (0.5, 1.3, 1.5), "orange", 0.45, chamfer=0.15)
    m.box((0, 0.7, 5.2), (3.2, 2.9, 3.4), "slate", 0.42, chamfer=0.12)
    m.box((-0.75, -0.72, 5.2), (1.5, 0.3, 3.3), "orange", 0.55, chamfer=0.1)
    m.box((-0.5, -0.9, 5.2), (0.45, 0.2, 3.3), "yellow", 0.65)


def ghost(m):  # L06: haunting ghost, face to the front, middle at the origin
    secs = [(2.3, 0.0), (2.1, 0.75), (1.3, 1.35), (0.2, 1.4), (-0.8, 1.05), (-1.6, 0.62)]
    m.lathe([(r, z, "lilac") for z, r in secs], 8, turn=0.2, u=0.6)
    m.tube([(0, 0, -1.5), (0.35, 0.2, -2.3), (0.1, 0.2, -3.0), (-0.8, 0.1, -3.2), (-1.3, 0, -2.6)], [0.64, 0.5, 0.4, 0.28, 0], lambda t, k: m.g("lilac", 0.5 + 0.12 * (k % 3)), n=6)
    m.plate([(-0.42, 0.25), (0.42, 0.25), (0.3, -0.35), (0, -0.55), (-0.3, -0.35)], 0.3, "shadow", 0.1, y=-1.28, u=0.3)

    def side(q):
        q.slab([(0.25, -1.36, 0.75), (0.5, -1.25, 1.3), (0.9, -1.1, 1.0), (0.72, -1.22, 0.55)], 0.24, "shadow", u=0.3)
        q.tube([(1.1, -0.2, 0.0), (1.9, -0.7, 0.35), (2.3, -1.0, -0.1), (2.3, -1.1, -0.7)], [0.5, 0.42, 0.34, 0], lambda t, k: q.g("lilac", 0.5 + 0.12 * (k % 3)), n=6)
    both(m, side)
    for x, z in ((-2.6, 2.2), (2.8, 1.9)):
        m.orb((x, 0.3, z), 0.46, "lilac", 0, u=0.68)
        m.ribbon([(x, 0.3, z + 0.2), (x + 0.35, 0.3, z + 0.9), (x, 0.3, z + 1.5)], [0.5, 0.3, 0], (0, -1, 0), 0.4, ("lilac", "lilac"), 0.6, 0.9)
        for s in (-1, 1):
            m.orb((x + s * 0.17, -0.1, z), 0.11, "shadow", 0)


def dragon(m):  # M01: dragon head breathes to the front
    row = lambda i, j: "crimson" if (i + j) % 3 == 0 else "dark"
    m.at(ROT(-10, "X"))
    loft(m, [(3.6, 1.2, 1.0, 1.0, 1.1), (2.0, 1.1, 1.5, 1.3, 1.1), (0.6, 0.9, 1.7, 1.35, 0.7), (-0.8, 0.6, 1.15, 0.85, 0.5), (-2.4, 0.4, 0.85, 0.65, 0.4), (-3.1, 0.35, 0.6, 0.45, 0.3)], row, 0.55)
    fangs(m, [(0.6, -2.6, 0.1, -0.85), (0.75, -1.8, 0.15, -0.55), (0.8, -1.0, 0.2, -0.45), (0.2, -3.0, 0.15, -0.5)], "sun", 0.2)
    for s in (-1, 1):
        m.spike((s * 0.35, -2.9, 0.85), (0, 0.3, 1), 0.22, 0.4, rows=("red", "crimson"), n=4, lo=0.4)
    m.at(ROT(22, "X"))
    loft(m, [(1.4, -0.35, 1.25, 0.6, 0.8), (-0.4, -0.55, 0.95, 0.25, 0.55), (-2.4, -0.55, 0.6, 0.2, 0.4)], lambda i, j: "crimson" if j == 3 else "dark", 0.55)
    fangs(m, [(0.5, -2.1, -0.4, 0.75), (0.65, -1.2, -0.4, 0.5), (0.2, -2.3, -0.4, 0.4)], "sun", 0.19)
    m.at(ROT(-10, "X"))

    def side(q):
        q.slab([(0.5, -0.95, 1.2), (1.25, -0.15, 1.7), (1.25, -0.25, 1.3), (0.7, -1.0, 0.95)], 0.24, "yellow", u=0.9)
        q.slab([(0.35, -0.95, 1.5), (1.4, 0.2, 2.2), (1.35, 0.0, 1.75), (0.5, -1.05, 1.2)], 0.32, "crimson", u=0.55)
        q.tube([(0.8, 0.8, 2.0), (1.3, 2.0, 3.1), (1.5, 3.4, 3.6), (1.3, 4.8, 3.2)], [0.5, 0.42, 0.26, 0], lambda t, k: q.g("red" if k % 2 else "crimson", 0.35 + 0.4 * t), n=5)
        for x, y, z, h in ((1.5, 1.0, 1.0, 1.9), (1.4, 1.9, 0.2, 1.8), (1.1, 1.2, -0.5, 1.5)):
            q.spike((x, y, z), V((x * 0.6, 1.1, z * 0.3)).normalized(), 0.5, h, rows=("red", "crimson"), n=4, lo=0.3)
    both(m, side)
    m.spike((0, 1.2, 2.3), (0, 1, 0.9), 0.45, 1.6, rows=("red", "crimson"), n=4, lo=0.3)
    m.at(MOVE(0, 0, 0))


def breath(m):  # M01: cone of fire, starts at the origin and opens to the front (-Y)
    for i in range(12):
        a = math.tau * i / 12
        d = V((math.cos(a), 0, math.sin(a) * 0.75))
        k = i % 3
        m.flame(d * 0.3, (7.0, 5.6, 6.3)[k], (1.9, 1.5, 1.7)[k], 0.1 * (-1) ** i, rows=(("sun", "fire"), ("fire", "ember"), ("fire", "sun"))[k], normal=d, up=V((0, -1, 0)) + d * 0.32, thick=0.35, lo=1.0, hi=0.35)
    m.gem((0, -1.6, 0), 0.8, 0.8, "sun", 6, u=0.9)


def card(m):  # M05: jester card, stands up
    m.plate([(-1.5, -2.2), (1.5, -2.2), (1.7, -2.0), (1.7, 2.0), (1.5, 2.2), (-1.5, 2.2), (-1.7, 2.0), (-1.7, -2.0)], 0.4, "pink", 0.05, u=0.5)
    m.plate([(-1.35, -1.85), (1.35, -1.85), (1.35, 1.85), (-1.35, 1.85)], 0.5, "paper", 0.03, u=0.72)
    m.plate([(-0.55, 0.35), (0.55, 0.35), (0.5, -0.35), (0, -1.0), (-0.5, -0.35)], 0.3, "white", 0.2, y=-0.32, u=0.62)
    for s in (-1, 1):
        m.plate([(s * 0.1, -0.12), (s * 0.42, 0.12), (s * 0.38, -0.15)], 0.16, "shadow", 0.1, y=-0.5, u=0.3)
        row = "purple" if s < 0 else "magenta"
        m.ribbon([(0, -0.4, 0.4), (s * 0.5, -0.42, 1.05), (s * 0.95, -0.4, 0.75), (s * 1.05, -0.38, 0.2)], [0.75, 0.75, 0.45, 0.12], (0, -1, 0), 0.4, (row, row), 0.4, 0.75)
        m.orb((s * 1.05, -0.42, 0.05), 0.17, "gold", 0, u=0.6)
    m.ribbon([(-0.05, -0.44, 0.5), (0, -0.46, 1.1), (0.3, -0.44, 1.5)], [0.7, 0.5, 0.1], (0, -1, 0), 0.4, ("violet", "purple"), 0.45, 0.8)
    m.orb((0.38, -0.44, 1.55), 0.17, "gold", 0, u=0.6)
    m.ribbon([(-0.25, -0.5, -0.45), (0, -0.52, -0.56), (0.27, -0.5, -0.42)], [0, 0.12, 0], (0, -1, 0), 0.4, ("shadow", "shadow"), 0.3, 0.4)
    m.star(5, 0.8, 0.35, 0.2, "purple", "magenta", turn=-90, c=(0, -1.05), y=-0.28)


def mist(m):  # R05: three rolling rings of mist, foot on the floor
    for z, r, w, sh in ((0.75, 2.7, 0.62, 0.0), (2.3, 2.2, 0.55, 1.3), (3.8, 1.6, 0.48, 2.5)):
        n, k = 15, 5
        P = []
        for i in range(n):
            a = math.tau * i / n
            d = V((math.cos(a), math.sin(a), 0))
            rr, c = w * (0.8 + 0.35 * abs(math.sin(i * 1.9 + sh))), d * r + V((0, 0, z + 0.28 * math.sin(a + sh)))
            P.append((c, [c + d * rr * math.cos(math.tau * j / k) + V((0, 0, rr * 0.8 * math.sin(math.tau * j / k))) for j in range(k)]))
        for i in range(n):
            (c0, a), (c1, b) = P[i], P[(i + 1) % n]
            for j in range(k):
                q = [a[j], a[(j + 1) % k], b[(j + 1) % k], b[j]]
                m.lit(q, "ice" if (i + j) % 3 else "aqua", sum(q, V()) / 4 - (c0 + c1) / 2, 0.62)
    m.arc(1.2, 0, 200, 0.7, ("ice", "white"), axes=((1, 0, 0), (0, 1, 0.15)), c=(0, 0, 5.0), lo=0.6)
    m.hoop(3.7, 0.4, 0.14, "aqua", 22, u=0.7)
    for x, y, z in ((3.4, -0.6, 2.2), (-3.3, -0.8, 3.1), (2.4, -1.4, 4.6), (-2.6, -1.8, 1.4), (1.2, -3.2, 1.7)):
        m.gem((x, y, z), 0.2, 0.62, "ice", 4, u=0.7)


# ---- sheet d ---------------------------------------------------------------------------------------------------------------------
def duo_star(m):  # Duo Merge: gold star burst behind the dice, middle at the origin
    m.star(8, 3.0, 1.35, 0.9, "fire", "sun", y=0.3)
    m.star(4, 4.6, 0.95, 1.2, "sun", "gold", y=0.0, u=0.62)


def duo_ring(m):
    m.hoop(4.2, 0.85, 0.4, "gold", 28, u=0.58)
    m.hoop(3.1, 0.2, 0.16, "sun", 28, u=0.75)


def bond(m):  # two locked rings with a heart gem, middle at the origin
    m.at(MOVE(-1.05, 0, 0.25) @ ROT(18, "Z"))
    torus(m, 1.75, 0.42, "pink", 12, 6, u=0.5)
    m.at(MOVE(1.05, 0, -0.25) @ ROT(-38, "Z"))
    torus(m, 1.6, 0.4, "gold", 12, 6, u=0.5)
    m.at(MOVE(0, 0, 0))
    m.plate(heart(0.82), 1.0, "rose", 0.4, "pink", y=-0.75, u=0.6)


def mirror(m):  # C15: standing mirror, foot on the floor
    m.lathe([(0, 0.75, "gold"), (0.5, 0.75, "gold"), (1.4, 0.35, "gold"), (1.4, 0, "gold"), (0, 0, "gold")], 8, u=0.5)
    m.box((0, 0, 1.0), (0.5, 0.4, 0.8), "gold", 0.5)
    m.at(MOVE(0, 0, 3.8))
    torus(m, 1.9, 0.36, "gold", 16, 6, rz=2.45, u=0.5)
    disc(m, 1.75, 0.3, "cyan", 16, rz=2.3, u=0.5)
    m.ribbon([(-1.1, -0.24, 0.6), (0.4, -0.24, 1.7)], [0.7, 0.7], (0, -1, 0), 0.12, ("ice", "white"), 0.75, 0.9)
    m.ribbon([(-1.2, -0.24, -0.5), (1.1, -0.24, 1.2)], [0.25, 0.25], (0, -1, 0), 0.12, ("ice", "white"), 0.75, 0.9)
    for s in (-1, 1):
        m.gem((s * 2.35, 0, 0), 0.35, 0.5, "gold", 6)
    m.at(MOVE(0, 0, 0))


def clock(m):  # M09: wall clock at almost midnight, dotted necktie round it; middle at the origin
    torus(m, 2.35, 0.38, "gold", 16, 6, u=0.5)
    disc(m, 2.25, 0.4, "coal", 16, u=0.4)
    for i in range(12):
        a = math.tau * i / 12
        m.at(MOVE(1.75 * math.cos(a), -0.26, 1.75 * math.sin(a)) @ ROT(90 - math.degrees(a), "Y"))
        m.box((0, 0, 0), (0.18, 0.14, 0.42), "gold", 0.62)
    m.at(MOVE(0, 0, 0))
    m.ribbon([(0, -0.34, 0), (-0.3, -0.36, 0.9), (-0.55, -0.34, 1.6)], [0.24, 0.26, 0], (0, -1, 0), 0.5, ("sun", "gold"), 0.6, 0.9)
    m.ribbon([(0, -0.34, 0), (0, -0.36, 0.7), (0, -0.34, 1.15)], [0.24, 0.3, 0], (0, -1, 0), 0.5, ("sun", "gold"), 0.6, 0.9)
    m.orb((0, -0.36, 0), 0.24, "gold", 0, u=0.6)
    tie = [(-2.5, -0.5, -0.7), (-1.2, -0.75, -1.25), (0.2, -0.85, -1.15), (1.5, -0.75, -0.5), (2.6, -0.5, 0.3)]
    m.ribbon(tie, [0.55, 0.6, 0.55, 0.62, 0.55], (0, -1, 0), 0.25, ("yellow", "gold"), 0.6, 0.75)
    m.plate([(-0.4, -0.95), (0.4, -0.95), (0.28, -1.55), (-0.28, -1.55)], 0.6, "yellow", 0.2, y=-0.95, u=0.5)
    m.plate([(-0.26, -1.5), (0.26, -1.5), (0.72, -3.2), (0, -3.9), (-0.72, -3.2)], 0.34, "yellow", 0.12, y=-0.95, u=0.55)
    for x, y, z in ((-0.1, -1.18, -1.95), (0.18, -1.18, -2.5), (-0.28, -1.18, -2.8), (0.3, -1.18, -3.15), (-0.05, -1.18, -3.45), (-1.7, -0.86, -1.05), (0.9, -0.98, -0.8), (1.9, -0.8, -0.2)):
        m.plate([(x + a, z + b) for a, b in CIRC(0.12, 5)], 0.1, "coal", 0.1, y=y, u=0.3)


PROPS = {
    "MrgVenom": venom, "MrgWave": wave, "MrgBoar": boar, "MrgCrow": crow, "MrgHeart": love, "MrgTurbo": turbo,
    "MrgHand": psychic, "MrgPaw": paw, "MrgSeal": seal, "MrgKnight": knight, "MrgTiger": tiger, "MrgBall": ball,
    "MrgWolf": wolf, "MrgFoot": foot, "MrgGhost": ghost, "MrgDragon": dragon, "MrgBreath": breath, "MrgCard": card, "MrgMist": mist,
    "MrgDuoBlue": lambda m: die(m, 0.28, "blue"), "MrgDuoRed": lambda m: die(m, 0.3, "orange"), "MrgDuoStar": duo_star, "MrgDuoRing": duo_ring,
    "MrgBond": bond, "MrgMirror": mirror, "MrgEcho": lambda m: die(m, 0.55, "cyan", "aqua", "white"),
    "MrgClock": clock, "MrgBurst": burst,
}
