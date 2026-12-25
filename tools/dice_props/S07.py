"""S07 Patchwork: bone needles, magenta thread, torn slate cloth. Needle, thread halo, patch, cross stitch, tie web, puppet fist and hand, open seam, needle fence,
needle crown, patch cloak, spool, soul tangle, button moon (the last two and the spool also dress its drop cutscene)."""
from .kit import CIRC, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
THREAD = "magenta"


def thread(m, path, r=0.12, row=THREAD, u=0.62, n=5):
    m.tube(path, [r] * len(path), lambda t, k: m.g(row, u + 0.12 * math.cos(math.tau * k / n)), n)


def needle(m, L=4.0, w=0.34, row="bone"):  # stands on its tip at the origin, eye on top, flat side to -Y
    m.lathe([(0, 0, row), (w * 0.42, L * 0.22, row), (w * 0.72, L * 0.55, row), (w * 0.8, L * 0.74, row)], 6, u=0.56)
    z, h, o = L * 0.86, L * 0.14, w * 1.15
    ring = [(o * math.cos(a), h * math.sin(a)) for a in (math.tau * i / 10 for i in range(10))]
    hole = [(x * 0.45, y * 0.62) for x, y in ring]
    for i in range(10):
        j = (i + 1) % 10
        for s in (-1, 1):
            y = s * w * 0.5
            m.lit([(ring[i][0], y, z + ring[i][1]), (ring[j][0], y, z + ring[j][1]), (hole[j][0], y, z + hole[j][1]), (hole[i][0], y, z + hole[i][1])], row, (0, s, 0), 0.6)
        y = w * 0.5
        c = V((ring[i][0] + ring[j][0], 0, ring[i][1] + ring[j][1]))
        m.lit([(ring[i][0], -y, z + ring[i][1]), (ring[j][0], -y, z + ring[j][1]), (ring[j][0], y, z + ring[j][1]), (ring[i][0], y, z + ring[i][1])], row, c, 0.5)
        m.lit([(hole[i][0], -y, z + hole[i][1]), (hole[j][0], -y, z + hole[j][1]), (hole[j][0], y, z + hole[j][1]), (hole[i][0], y, z + hole[i][1])], "dark", -c, 0.5)


def stitch(m, a, b, out, w=0.5, r=0.11):  # a cross stitch in the middle of a -> b, raised along `out`
    a, b, o = V(a), V(b), V(out).normalized()
    d = (b - a).normalized()
    s = d.cross(o).normalized()
    c = (a + b) / 2
    for k in (-1, 1):
        q = (d + s * k).normalized() * w / 2
        thread(m, [c - q - o * 0.05, c - q * 0.7 + o * 0.12, c + q * 0.7 + o * 0.12, c + q - o * 0.05], r)


def cloth(m, w=1.0, seed=0, row="slate"):  # torn square of cloth in the XZ plane, folded along its middle
    f = lambda i: 0.86 + 0.24 * abs(math.sin(i * 2.3 + seed))
    pts = [(-1, -1), (-0.35, -0.82), (0.1, -1.08), (1, -0.9), (0.86, -0.2), (1.06, 0.25), (0.9, 1), (0.2, 0.86), (-0.4, 1.06), (-1, 0.9), (-0.84, 0.15), (-1.08, -0.3)]
    q = [V((x * w * f(i), 0.22 * w * abs(x) - 0.12 * w, z * w * f(i + 3))) for i, (x, z) in enumerate(pts)]
    m.slab(q, 0.12 * w + 0.05, row, "navy", 0.52)


def patch(m, w=1.0, seed=0, row="slate"):
    cloth(m, w, seed, row)
    stitch(m, (-0.4 * w, -0.2 * w, 0), (0.4 * w, -0.2 * w, 0), (0, -1, 0), 0.8 * w, 0.1 * w)


def flying(m):  # flies to -Y, thread curling behind it
    m.at(MOVE(0, -2.2, 0) @ ROT(-90, "X"))
    needle(m, 3.6, 0.36)
    m.at(Matrix())
    thread(m, [(0, 0.95, 0), (0.25, 1.7, 0.3), (-0.2, 2.6, -0.2), (0.3, 3.6, 0.35), (-0.15, 4.7, 0), (0.1, 5.6, 0.2)], 0.13)
    for i, y in enumerate((-1.4, -0.4)):
        m.at(MOVE(0, y, 0) @ ROT(90, "X"))
        m.loop(0.34 + 0.05 * i, 0.09, THREAD, 9)
    m.at(Matrix())


def halo(m):  # thread ring round the die with cross stitches
    m.loop(3.5, 0.11, THREAD, 30, 0.66)
    for i in range(6):
        a = 60 * i + 15
        stitch(m, P(a - 6, 3.5), P(a + 6, 3.5), P(a, 1), 0.7, 0.09)


def cross(m):  # big stitch lying on the floor
    for a in (45, -45):
        m.at(ROT(a, "Z"))
        thread(m, [(-2.3, 0, -0.2), (-1.9, 0, 0.4), (-0.6, 0, 0.62 if a > 0 else 0.42), (0.6, 0, 0.62 if a > 0 else 0.42), (1.9, 0, 0.4), (2.3, 0, -0.2)], 0.34)
    m.at(Matrix())
    m.hoop(2.9, 0.25, 0.1, "cerise", 18, z=0.04, u=0.55)


def tie(m):  # thread knotted round a foe: three turns and the loose ends
    for i, (z, r, t) in enumerate(((0.8, 1.7, 9), (1.8, 1.8, -12), (2.9, 1.65, 8))):
        m.at(MOVE(0, 0, z) @ ROT(t, "X") @ ROT(t * 0.7, "Y"))
        m.loop(r, 0.17, THREAD, 14, 0.62)
    m.at(MOVE(0, -1.95, 1.85))
    stitch(m, (-0.5, 0, 0), (0.5, 0, 0), (0, -1, 0), 1.7, 0.2)
    m.at(Matrix())
    for a in (35, 145, 265):
        thread(m, [P(a, 1.7, 1.8), P(a + 6, 2.8, 1.5), P(a - 4, 4.2, 0.6), P(a + 3, 5.4, 0.15)], 0.12)


def patched(m, z0, z1, r, rows=("slate", "navy", "lilac")):  # forearm sewn from panels
    n = 7
    for i in range(n):
        a0, a1 = 360 * i / n, 360 * (i + 1) / n
        for j in range(3):
            za, zb = z0 + (z1 - z0) * j / 3, z0 + (z1 - z0) * (j + 1) / 3
            q = lambda z: r * (1.12 - 0.2 * (z - z0) / (z1 - z0))
            m.lit([P(a0, q(za), za), P(a1, q(za), za), P(a1, q(zb), zb), P(a0, q(zb), zb)], rows[(i + j * 2) % 3] if (i + j) % 3 == 0 else "slate", P((a0 + a1) / 2, 1), 0.52)
    m.lit([P(360 * i / n, r * 1.12, z0) for i in range(n)], "navy", (0, 0, -1), 0.3)
    m.lit([P(360 * i / n, r * 0.92, z1) for i in range(n)], "slate", (0, 0, 1), 0.5)
    for i, a in enumerate((-90, -30, -150, 60)):
        z = z0 + (z1 - z0) * (0.3 + 0.18 * i)
        stitch(m, P(a - 15, r * 1.03, z), P(a + 15, r * 1.03, z), P(a, 1), 0.95, 0.12)


def fist(m):  # bursts out of the ground (floor at the origin, 7 tall)
    patched(m, -0.4, 3.4, 1.15)
    m.at(MOVE(0, 0, 3.0) @ Matrix.Scale(1.55, 4))
    m.box((0, 0.05, 1.05), (2.05, 1.3, 1.75), "slate", 0.5, chamfer=0.22)
    for i in range(4):
        x = -0.78 + 0.52 * i
        m.box((x, -0.62, 1.62), (0.5, 0.9, 0.72), "slate" if i != 2 else "lilac", 0.6, chamfer=0.2)
        m.box((x, -0.88, 0.95), (0.48, 0.5, 0.85), "slate" if i != 1 else "navy", 0.5, chamfer=0.2)
    m.box((-0.35, -1.12, 0.45), (1.35, 0.48, 0.5), "lilac", 0.52, chamfer=0.2)
    for x in (-0.52, 0.0, 0.52):
        thread(m, [(x, -1.0, 1.85), (x, -0.4, 2.08), (x, 0.2, 2.02)], 0.06)
    stitch(m, (0.3, 0.72, 1.1), (0.9, 0.72, 1.1), (0, 1, 0), 0.8, 0.09)
    m.at(Matrix())
    for i in range(9):
        a = 40 * i + 10
        m.spike(P(a, 1.9, -0.3), P(a, 0.8, 1), 0.72, 1.7 + 0.7 * math.sin(i * 2.1), (0, 0, 0), ("basalt", "stone"), 5, 0.2)


def hand(m):  # reaches up, fingers bent like a claw (floor at the origin, 8 tall)
    patched(m, -0.4, 3.0, 1.0)
    m.at(MOVE(0, 0, 2.8) @ Matrix.Scale(1.25, 4) @ ROT(-8, "X"))
    m.hand("slate", 24, 11, None, 0.52, 48)
    m.at(MOVE(0, 0, 2.8) @ Matrix.Scale(1.25, 4) @ ROT(-8, "X"))
    for a, b in (((-0.6, -0.4, 1.5), (0.1, -0.4, 0.9)), ((0.1, -0.4, 0.9), (0.8, -0.4, 1.4))):
        stitch(m, a, b, (0, -1, 0), 0.7, 0.08)
    m.at(Matrix())


def seam(m):  # the floor torn open: light inside, cloth lips, giant stitches across (12 wide)
    xs = [-6, -4.2, -2, 0, 2, 4.2, 6]
    w = [0, 1.0, 1.7, 1.9, 1.6, 1.1, 0]
    m.slab([(x, -q, 0.12) for x, q in zip(xs, w)] + [(x, q, 0.12) for x, q in list(zip(xs, w))[-2:0:-1]], 0.12, "pink", None, 0.6, 0.1)
    for s in (-1, 1):
        for i in range(6):
            a, b = V((xs[i], s * w[i], 0.1)), V((xs[i + 1], s * w[i + 1], 0.1))
            oa, ob = V((xs[i] * 1.08, s * (w[i] + 1.3 + 0.4 * math.sin(i * 2)), 0.02)), V((xs[i + 1] * 1.08, s * (w[i + 1] + 1.3 + 0.4 * math.sin(i * 2 + 2)), 0.02))
            ta, tb = a.lerp(oa, 0.35) + V((0, 0, 0.75)), b.lerp(ob, 0.35) + V((0, 0, 0.75))
            m.lit([a, b, tb, ta], "plum", (0, -s, 0.4), 0.5)
            m.lit([ta, tb, ob, oa], "slate", (0, s, 1), 0.5)
    for x, q in ((-3.4, 1.4), (0, 1.9), (3.4, 1.4)):
        m.at(MOVE(x, 0, 0.75))
        for k in (-1, 1):
            thread(m, [(-0.9 * k, -q - 1.0, -0.4), (-0.75 * k, -q - 0.5, 0.35), (0.75 * k, q + 0.5, 0.35), (0.9 * k, q + 1.0, -0.4)], 0.27)
    m.at(Matrix())


def fence(m):  # eight standing needles laced with thread (radius 6)
    n = 8
    for i in range(n):
        a = 360 * i / n
        m.at(MOVE(*P(a, 6, -0.5)) @ ROT(a + 90, "Z") @ ROT(5, "X"))
        needle(m, 6.6, 0.5)
    m.at(Matrix())
    for z0, z1, off in ((4.7, 2.0, 0), (2.0, 4.7, 0), (5.0, 5.0, 1)):
        path = [P(360 * i / n, 5.95, z0 if i % 2 else z1) for i in range(n + 1)]
        thread(m, path, 0.11, THREAD, 0.66, 4)
    m.hoop(6.0, 0.3, 0.1, "cerise", 32, z=0.05, u=0.55)


def crown(m):  # needles fanned over the die, thread through their eyes
    tops = []
    for i in range(7):
        a = -66 + 22 * i
        r = math.radians(a)
        m.at(MOVE(2.6 * math.sin(r), 0, 2.4 * math.cos(r)) @ ROT(a, "Y"))
        needle(m, 2.7 if i % 2 else 3.4, 0.34)
        k = 2.5 + (2.7 if i % 2 else 3.4) * 0.86
        tops.append((k * math.sin(r), 0, k * math.cos(r)))
    m.at(Matrix())
    thread(m, tops, 0.1)


def cloak(m):  # torn patches hanging round the die
    for i in range(6):
        a = 60 * i + 30
        m.at(ROT(a, "Z") @ MOVE(0, -3.0, -0.6 + 0.25 * math.sin(i * 2)) @ ROT(-24, "X"))
        patch(m, 1.2 + 0.15 * math.sin(i * 1.7), i, "slate" if i % 2 else "indigo")
    m.at(Matrix())


def spool(m):  # thread spool standing on the floor (6 tall)
    m.lathe([(0, 0, "wood"), (2.6, 0, "wood"), (2.75, 0.25, "wood"), (2.6, 0.75, "wood"), (1.9, 0.95, "wood"), (2.05, 1.2, THREAD), (2.2, 1.8, "cerise"), (2.05, 2.2, THREAD), (2.2, 2.8, "cerise"), (2.05, 3.2, THREAD), (2.2, 3.8, "cerise"), (2.05, 4.2, THREAD), (2.15, 4.75, "cerise"), (1.9, 5.0, "wood"), (2.6, 5.2, "wood"), (2.75, 5.7, "wood"), (2.6, 5.95, "wood"), (0.7, 5.95, "wood"), (0.6, 5.7, "dark"), (0, 5.7, "dark")], 14, u=0.46)
    thread(m, [P(-60, 2.2, 3.2), P(-75, 2.9, 2.6), P(-90, 3.4, 1.0), P(-80, 4.0, 0.15), P(-60, 4.9, 0.15), P(-52, 5.6, 0.15)], 0.13)


def soul(m):  # glowing tangle of thread
    m.orb((0, 0, 0), 0.75, "pink", 1, u=0.75, k=0.2)
    for i in range(7):
        m.at(ROT(51 * i, "Z") @ ROT(26 * i + 20, "X") @ MOVE(0, 0, 0.18 * math.sin(i * 2)))
        m.loop(1.5 + 0.2 * math.sin(i * 1.9), 0.13, THREAD if i % 2 else "pink", 16, 0.66, 1.25 + 0.2 * math.cos(i))
    m.at(Matrix())


def button(m):  # the moon: a sewn-on button, four holes (radius 9)
    m.at(ROT(90, "X"))
    m.lathe([(0, 0.4, "white"), (6.6, 0.4, "white"), (7.2, 1.0, "white"), (8.6, 1.0, "white"), (9, 0.4, "lilac"), (9, -0.6, "lilac"), (0, -0.6, "lilac")], 24, u=0.5, k=0.3)
    for x, y in ((-2, -2), (2, -2), (2, 2), (-2, 2)):
        m.lathe([(0, 0.62, "indigo"), (1.15, 0.62, "indigo"), (1.35, 0.3, "lilac"), (0, 0.3, "lilac")], 10, (x, y, 0), u=0.4)
    m.at(Matrix())
    for a, b in (((-2, -0.7, 2), (2, -0.7, -2)), ((2, -0.7, 2), (-2, -0.7, -2))):
        thread(m, [a, V(a) * 0.6 + V((0, -0.7, 0)), V(b) * 0.6 + V((0, -0.7, 0)), b], 0.42)


def shards(m):  # torn cloth and needles thrown outwards
    for i in range(10):
        a = 36 * i + 8 * math.sin(i * 2)
        m.at(ROT(a, "Z") @ MOVE(3.6 + 0.6 * math.sin(i * 2.7), 0, 0.5 * math.sin(i * 1.9)) @ ROT(50 * math.sin(i * 1.3), "X") @ ROT(35 * math.cos(i * 2.1), "Y"))
        if i % 3 == 2:
            m.at(m.m @ ROT(90, "Y") @ MOVE(0, 0, -1.2))
            needle(m, 2.6, 0.26)
        else:
            cloth(m, 0.62 + 0.18 * math.sin(i * 1.7), i, "slate" if i % 2 else "indigo")
    m.at(Matrix())
    m.hoop(3.6, 0.3, 0.14, THREAD, 28, u=0.6)


def solo(m):
    m.at(MOVE(0, 0, -2))
    needle(m, 4.2, 0.36)
    m.at(Matrix())
    thread(m, [(0, -0.2, 1.65), (0.5, -0.4, 1.4), (0.9, -0.1, 0.6), (0.6, 0.2, -0.3), (1.0, 0, -1.2)], 0.09)


PROPS = {"PwkNeedle": solo, "PwkBolt": flying, "PwkHalo": halo, "PwkPatch": patch, "PwkCross": cross, "PwkTie": tie, "PwkFist": fist, "PwkHand": hand, "PwkSeam": seam,
         "PwkFence": fence, "PwkCrown": crown, "PwkCloak": cloak, "PwkSpool": spool, "PwkSoul": soul, "PwkButton": button, "PwkShards": shards}
