"""E13 Cedar Cutter: red-brown logs with pale year rings, bright green cedar, an axe of glowing bronze. After its mockup sheet (_overhaul_v3/uruk/E13_die.png)."""
import random

from .kit import MOVE, ROT, V, Matrix, math

BARK, CUT, LEAF, GLOW = "copper", "sand", ("meadow", "cedar"), ("sun", "fire")
rad = math.radians


def rings(m, r, z, up=1):  # pale end of a log with year rings, at z of the current frame
    m.lathe([(0, z + 0.06 * up, CUT), (r, z + 0.06 * up, CUT), (r, z - 0.06 * up, CUT), (0, z - 0.06 * up, CUT)] if up > 0 else [(0, z + 0.06, CUT), (r, z + 0.06, CUT), (r, z - 0.06, CUT), (0, z - 0.06, CUT)], 14, u=0.5)
    for q in (0.3, 0.55, 0.8):
        m.hoop(r * q, r * 0.09, 0.05, BARK, 14, z=z + (0.06 if up > 0 else -0.1), u=0.4)


def timber(m, r, h, z0=0.0):  # log along the local Z, from z0
    n = 11
    m.tube([(0, 0, z0), (0.03 * r, 0, z0 + h * 0.5), (0, 0, z0 + h)], [r, r * 0.95, r], lambda t, k: m.g(BARK, 0.1 + 0.11 * ((k * 2) % 3)), n)
    rings(m, r * 0.9, z0 + h)
    rings(m, r * 0.9, z0, -1)


def sprig(m, c, d, L=2.6, k=1.0):  # twig with pairs of leaves
    c, d = V(c), V(d).normalized()
    s = d.cross(V((0, 0, 1)))
    s = s.normalized() if s.length > 0.1 else V((1, 0, 0))
    m.tube([c, c + d * L * 0.5 + V((0, 0, 0.12)), c + d * L], [0.1, 0.08, 0.03], lambda t, q: m.g(BARK, 0.2), 4)
    for i in range(5):
        p = c + d * L * (0.18 + 0.19 * i)
        for q in (-1, 1):
            m.leaf(p, p + (d * 0.75 + s * q + V((0, 0, 0.25))) * (0.95 - 0.09 * i) * k, d.cross(s) * (1 if d.cross(s).z > 0 else -1), 0.42 * k, rows=LEAF)
    m.leaf(c + d * L * 0.95, c + d * (L + 0.95 * k), s, 0.45 * k, rows=LEAF)


def yard(m):  # a stump, a log and cut twigs lie round it
    m.at(MOVE(-4.3, 1.4, 0))
    timber(m, 1.15, 1.7)
    m.at(MOVE(3.4, -3.0, 0.85) @ ROT(-28, "Z") @ ROT(90, "X"))
    timber(m, 0.85, 2.7, -1.35)
    m.at(Matrix())
    sprig(m, (3.2, 0.6, 0.2), (1, 0.15, 0.3))
    sprig(m, (3.0, 1.8, 0.4), (0.45, 0.3, 1.0), 2.2)
    sprig(m, (-1.4, -4.2, 0.2), (-1, 0.35, 0.18))


def split(m, R, x, y, r, h, lean):  # a tall splinter of trunk
    base = m.m.copy()
    a = math.degrees(math.atan2(y, x))
    m.at(base @ MOVE(x, y, 0) @ ROT(a, "Z") @ ROT(lean, "Y"))
    n = 5
    bot = [(r * 1.35 * math.cos(math.tau * i / n), r * 1.35 * math.sin(math.tau * i / n), 0) for i in range(n)]
    top = [(r * 0.82 * math.cos(math.tau * i / n), r * 0.82 * math.sin(math.tau * i / n), h * R.uniform(0.75, 1.12)) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        m.lit([bot[i], bot[j], top[j], top[i]], BARK, (math.cos(math.tau * (i + 0.5) / n), math.sin(math.tau * (i + 0.5) / n), 0.1), 0.12 + 0.1 * (i % 3))
    m.lit(top, CUT, (0, 0, 1), 0.55)
    m.lit(bot[::-1], BARK, (0, 0, -1), 0.1)
    m.at(base)


def breakout(m):  # the stump bursts open round it
    R = random.Random(5)
    for i in range(9):
        a = rad(40 * i + 12)
        s = math.sin(a)
        split(m, R, 3.1 * math.cos(a), 3.1 * s, 1.05, (3.6 if s > -0.3 else 2.0) * R.uniform(0.85, 1.15), 10)
        q = a + 0.35
        m.tube([(3.3 * math.cos(q), 3.3 * math.sin(q), 0.8), (4.5 * math.cos(q), 4.5 * math.sin(q), 0.4), (5.7 * math.cos(q), 5.7 * math.sin(q), 0)], [0.6, 0.42, 0], lambda t, k: m.g(BARK, 0.14 + 0.1 * (k % 3)), 5)
    for i in range(10):
        a = rad(36 * i)
        r = 5.0 + R.uniform(-0.4, 1.2)
        m.at(MOVE(r * math.cos(a), r * math.sin(a), R.uniform(0.3, 4.2)) @ ROT(70 * i, "Z") @ ROT(40 * i, "X"))
        m.box((0, 0, 0), (1.15, 0.5, 0.42), CUT, 0.5, chamfer=0.3)
    m.at(Matrix())
    m.cracks(0.4, 6.4, 9, "sun", 0.5, 0.07, 3)


def axe(m, k=1.0):  # haft down, blade to +X, front plane, centre at the head
    base = m.m.copy()
    m.at(base @ Matrix.Diagonal((k, k, k, 1)))
    m.tube([(0, 0, 0.9), (0.05, 0, -1.6), (-0.12, 0, -3.4)], [0.36, 0.34, 0.42], lambda t, q: m.g("loam", 0.2 + 0.1 * (q % 3)), 7)
    m.gem((-0.13, 0, -3.5), 0.55, 0.5, "orange", 6, u=0.45)
    m.box((0, 0, 0.15), (0.95, 0.95, 1.5), "orange", 0.35, chamfer=0.18)
    m.slab([(0.3, 0, 0.8), (1.7, 0, 1.45), (1.7, 0, -1.25), (0.3, 0, -0.5)], 0.62, "orange", None, 0.42)
    m.slab([(1.6, 0, 1.45), (2.2, 0, 1.9), (2.55, 0, 0.9), (2.55, 0, -0.5), (2.2, 0, -1.75), (1.6, 0, -1.25)], 0.36, "sun", "yellow", 0.6)
    m.spike((-0.35, 0, 0.15), (-1, 0, 0), 0.5, 0.9, (0, 0, 0), ("orange", "copper"), 4)
    m.at(base)


def sign(m):  # the axe stands in a log, a twig behind
    m.at(MOVE(0, 0, -1.2) @ ROT(68, "Z") @ ROT(90, "X"))
    timber(m, 1.3, 4.2, -2.1)
    m.at(MOVE(0.9, 0, 1.9) @ ROT(-52, "Y") @ MOVE(-0.4, 0, 0) @ ROT(60, "Y"))
    axe(m, 1.0)
    m.at(Matrix())
    sprig(m, (1.2, 0.5, -0.4), (1, 0.1, 0.55), 2.4, 1.3)
    sprig(m, (0.6, 0.6, 0.0), (0.6, 0.1, 1.0), 2.0, 1.2)
    for i in range(12):
        a = rad(30 * i + 12)
        c, s, L = math.cos(a), math.sin(a), 1.7 if i % 2 else 1.1
        m.ribbon([(4.2 * c, 0.6, 4.2 * s), ((4.2 + 0.4 * L) * c, 0.5, (4.2 + 0.4 * L) * s), ((4.2 + L) * c, 0.6, (4.2 + L) * s)], [0.05, 0.42, 0], (0, -1, 0), 0.25, GLOW, 0.75, 0.45)


def tree(m, h=15.0, r=3.4):  # stands with its cut end on the origin; falls whole
    timber(m, 1.15, h * 0.42)
    m.tube([(0, 0, h * 0.4), (0, 0, h * 0.92)], [0.95, 0.2], lambda t, k: m.g(BARK, 0.14 + 0.1 * (k % 3)), 7)
    tiers = 6
    for q in range(tiers):
        z, rr = h * (0.27 + 0.62 * q / tiers), r * (1 - 0.72 * q / tiers)
        for i in range(8):
            a = math.tau * (i + 0.5 * (q % 2)) / 8
            c, s = math.cos(a), math.sin(a)
            m.ribbon([(0.5 * c, 0.5 * s, z), (rr * 0.62 * c, rr * 0.62 * s, z + 0.14 * h), (rr * c, rr * s, z + 0.27 * h)], [rr * 0.3, rr * 0.85, 0], (c, s, -0.4), 0.42, LEAF if (i + q) % 2 else LEAF[::-1], 0.35, 0.7)
    m.spike((0, 0, h * 0.86), (0, 0, 1), 0.85, h * 0.2, (0, 0, 0), LEAF, 5)


def log(m):  # lies along Y, centre at the origin, two hoops of light round it
    m.at(ROT(90, "X"))
    timber(m, 1.9, 8.4, -4.2)
    for z, a in ((-1.8, 20), (1.4, 200)):
        m.at(ROT(90, "X") @ MOVE(0, 0, z))
        m.hoop(2.05, 0.22, 0.34, "sun", 16, a0=a, a1=a + 250, u=0.55)
    m.at(Matrix())
    for x, z, d in ((1.6, 0.9, (1, 0.2, 0.8)), (-1.2, -1.4, (-0.7, -0.2, -1))):
        m.tube([(x, 0.6, z), (x + d[0], 0.6 + d[1], z + d[2])], [0.42, 0.34], lambda t, k: m.g(BARK, 0.2 + 0.1 * (k % 2)), 5)


def trail(m):  # light on the floor along X, chips over it
    R = random.Random(8)
    for i in range(7):
        x, y = -8 + 2.4 * i, R.uniform(-1.6, 1.6)
        m.ribbon([(x, y, 0.08), (x + 2.4, y * 1.1, 0.12), (x + 5.0, y * 1.2, 0.08)], [0, 0.42, 0], (0, 0, 1), 0.12, GLOW, 0.8, 0.45)
    m.cracks(0.4, 6.6, 10, "sun", 0.5, 0.08, 6)
    chips(m, R, 14, 7.0, 2.4)


def chips(m, R, n, rx, h):
    for i in range(n):
        a = math.tau * i / n
        m.at(MOVE(rx * R.uniform(0.5, 1) * math.cos(a), 0.6 * rx * R.uniform(0.5, 1) * math.sin(a), R.uniform(0.3, h)) @ ROT(70 * i, "Z") @ ROT(50 * i, "X"))
        m.box((0, 0, 0), (0.9, 0.36, 0.3), CUT if i % 3 else BARK, 0.5 if i % 3 else 0.25, chamfer=0.3)
    m.at(Matrix())


def burst(m):
    for i in range(10):
        a = rad(36 * i + 9 * math.sin(i * 2.1))
        c, s, L = math.cos(a), math.sin(a), (3.0, 1.6, 2.3)[i % 3]
        m.ribbon([(0.3 * c, 0, 0.3 * s), (1.0 * c, 0, 1.0 * s), (L * c, 0, L * s)], [0.25, 0.48, 0], (0, -1, 0), 0.8, GLOW, 0.8, 0.4)
    R = random.Random(2)
    for i in range(6):
        a = rad(60 * i + 20)
        m.at(MOVE(2.6 * math.cos(a), -0.3, 2.6 * math.sin(a)) @ ROT(60 * i + 40 * R.random(), "Y"))
        m.box((0, 0, 0), (0.75, 0.32, 0.28), CUT, 0.5, chamfer=0.3)
    m.at(Matrix())


PROPS = {"CedYard": yard, "CedBreak": breakout, "CedSign": sign, "CedAxe": axe, "CedTree": tree, "CedLog": log, "CedTrail": trail, "CedBurst": burst}
