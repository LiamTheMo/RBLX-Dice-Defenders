"""Boss RB13 Ereshka, queen below, in match studs (boss 12 tall, die 4): a ring of pale flames, a spiral of keys, the crescent moon and its feathers, the doors she comes through, seven gates, the locked arch.
Mockup: _overhaul_v3/uruk/RB13_Ereshkigal.png. Keys, owls and the breakable gate come from the die (S11.py)."""
from .kit import MIRROR, MOVE, ROT, V, Matrix, math
from .S11 import fire, key, quill

FRAME, DARK, SILVER, FIRE = "gloom", "pitch", "steel", ("cyan", "white")
FLAT = ((1, 0, 0), (0, 1, 0))
rad = math.radians


def ring(m):  # six pale flames on a line of light
    m.hoop(8.8, 0.34, 0.24, "cyan", 40, u=0.7)
    for i in range(6):
        a = rad(60 * i + 30)
        fire(m, 8.6 * math.cos(a), 8.6 * math.sin(a), 0.1, 3.6, 1.9)


def spiral(m):  # keys fly round her, each draws a band of light behind it
    for i in range(6):
        a0, z0 = 60 * i + 12, (2.0, 8.2, 5.0, 11.8, 3.4, 10.0)[i]
        r, n, P, W = 8.6 - 0.5 * (i % 3), 12, [], []
        for j in range(n):
            t = j / (n - 1)
            q = rad(a0 - 84 * t)
            P.append((r * math.cos(q), r * math.sin(q), z0 - 1.5 * t))
            W.append(1.15 * (1 - t) ** 0.7)
        m.ribbon(P, W, (0, -0.8, 1), 0.2, ("cyan", "cyan"), 0.8, 0.35)
        q = rad(a0 + 9)
        m.at(MOVE(r * math.cos(q), r * math.sin(q), z0) @ ROT(a0, "Z") @ ROT(62, "X") @ ROT(180, "X") @ Matrix.Scale(0.78, 4))
        key(m)
        m.at(Matrix())
    m.hoop(7.4, 0.3, 0.2, "cyan", 36, u=0.6)


def moon(m):  # crescent of ice, open to the upper right, middle at the origin, 17 wide
    m.arc(5.9, 88, 368, 5.2, ("cyan", "ice"), 2.4, 16, lo=0.55, hi=0.8, c=(0, 0, 0))
    for a, r, L in ((150, 9.6, 2.2), (182, 10.0, 3.0), (214, 9.7, 2.0), (262, 9.4, 1.8), (20, 8.6, 1.8), (48, 8.0, 2.4)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        p, t = V((r * c, 0, r * s)), V((-s, 0, c))
        m.ribbon([p - t * L / 2, p + V((c, 0, s)) * 0.3, p + t * L / 2], [0, 0.6, 0], (0, -1, 0), 0.4, FIRE, 0.6, 0.6)


def feathers(m):  # a storm of grey feathers round her
    for i in range(12):
        a, z = 30 * i + 8 * math.sin(i * 2.1), (2.2, 7.4, 12.0, 4.6, 10.0, 14.2)[i % 6]
        r, k = 9.6 + 1.3 * math.sin(i * 1.7), (1.9, 1.3, 1.6)[i % 3]
        x = math.cos(rad(a))
        m.at(MOVE(r * x, r * math.sin(rad(a)), z) @ ROT((38 if x > 0 else -38) * (1 - z / 9) + 12 * math.sin(i * 3), "Y") @ ROT(82, "X"))
        quill(m, k, k * 0.5, ("slate", "ash"))
    m.at(Matrix())


def door(m):  # right leaf of the great door, hinge at the origin, 6 wide to -X, its outer top corner cut away
    P = [(0.2, 0), (0.2, 9.6), (-3.0, 13.2), (-6.0, 13.2), (-6.0, 0)]
    m.slab([(x, 0, z) for x, z in P], 1.0, DARK, FRAME, 0.55)
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]
        d, ang = math.hypot(b[0] - a[0], b[1] - a[1]), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        m.at(MOVE((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2) @ ROT(-ang, "Y"))
        m.box((0, 0, 0), (d + 0.6, 1.5, 0.9), "cyan" if i == 1 else FRAME, 0.7 if i == 1 else 0.5, chamfer=0.2)
    m.at(Matrix())
    for x in (-4.4, -2.9, -1.4):
        m.box((x, -0.45, 5.2), (0.14, 0.3, 9.0), FRAME, 0.35)
    m.gem((-3.0, -0.7, 7.6), 0.95, 0.9, "cyan", 4, 0, 0.75)
    m.slab([(-3.4, -0.65, 7.2), (-2.6, -0.65, 7.2), (-2.75, -0.65, 4.4), (-3.25, -0.65, 4.4)], 0.35, "cyan", None, 0.75, 0.2)
    m.box((0.5, 0, 3.0), (1.9, 2.4, 6.0), FRAME, 0.42, chamfer=0.12)
    m.box((0.7, 0, 1.0), (2.6, 3.0, 2.0), FRAME, 0.36, chamfer=0.12)


def light(m):  # what falls out between the doors: bands over the floor to the viewer
    for a, L, w in ((-90, 17, 1.9), (-74, 15, 1.4), (-106, 15, 1.4), (-57, 13, 1.7), (-123, 13, 1.7), (-40, 10, 1.1), (-140, 10, 1.1)):
        c, s = math.cos(rad(a)), math.sin(rad(a))
        m.ribbon([(1.5 * c, 1.5 * s, 0.1), (L * 0.5 * c, L * 0.5 * s, 0.14), (L * c, L * s, 0.1)], [0.5, w, w * 1.5], (0, 0, 1), 0.12, ("cyan", "cyan"), 0.85, 0.12)


def arch(m, w=4.6, h=6.0, inner="cyan", tip=True):  # one stone gate with a pointed top, foot at the origin
    t = w * 0.2
    P = [(-w / 2 + t / 2, 0), (-w / 2 + t / 2, h * 0.58), (-w * 0.24, h * 0.84), (0, h * 0.97), (w * 0.24, h * 0.84), (w / 2 - t / 2, h * 0.58), (w / 2 - t / 2, 0)]
    m.slab([(x, 0.1, z) for x, z in P], 0.3, inner, None, 0.42 if inner == "cyan" else 0.5, 0.25)
    base = m.m.copy()
    for i in range(6):
        a, b = P[i], P[i + 1]
        d, ang = math.hypot(b[0] - a[0], b[1] - a[1]), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        m.at(base @ MOVE((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2) @ ROT(-ang, "Y"))
        m.box((0, 0, 0), (d + t * 0.7, t * 1.5, t), FRAME, 0.52, chamfer=0.18)
    m.at(base)
    for s in (-1, 1):
        m.box((s * (w / 2 - t / 2), 0, h * 0.06), (t * 1.6, t * 2.0, h * 0.12), FRAME, 0.42, chamfer=0.15)
    if tip:
        m.gem((0, -t * 0.2, h * 1.04), t * 0.95, t * 1.35, "cyan", 4, 0, 0.75)


def seven(m):  # seven gates in a wide bow behind her
    for i in range(7):
        a = 90 + 34 * (i - 3)
        big = 1.35 if i == 3 else 1.0
        m.at(MOVE(13.5 * math.cos(rad(a)), 13.5 * math.sin(rad(a)), 0) @ ROT(0.45 * (a - 90), "Z") @ Matrix.Scale(big, 4))
        arch(m, 5.4, 8.0)
    m.at(Matrix())


def padlock(m, k=1.0):  # flat, of light
    base = m.m.copy()
    m.at(base @ Matrix.Scale(k, 4))
    m.box((0, 0, -0.5), (1.9, 0.5, 1.5), "cyan", 0.75, chamfer=0.15)
    m.tube([(-0.6, 0, 0.2), (-0.6, 0, 0.8), (-0.3, 0, 1.25), (0.3, 0, 1.25), (0.6, 0, 0.8), (0.6, 0, 0.2)], [0.2] * 6, lambda t, q: m.g("cyan", 0.7), 5)
    m.orb((0, -0.26, -0.35), 0.24, DARK, 0, u=0.3)
    m.box((0, -0.26, -0.72), (0.18, 0.2, 0.55), DARK, 0.3)
    m.at(base)


def locked(m):  # the small gate that shuts behind a die, a padlock of light in it
    arch(m, 4.6, 7.4, DARK, False)
    m.at(MOVE(0, -0.55, 5.0))
    padlock(m, 1.15)
    m.at(Matrix())


def lamp(m):  # her lantern, on the floor
    m.lathe([(0, 3.4, FRAME), (0.5, 3.2, FRAME), (1.35, 2.5, FRAME), (1.4, 2.2, FRAME), (0, 2.2, FRAME)], 6, u=0.5)
    m.lathe([(0, 0.55, FRAME), (1.4, 0.55, FRAME), (1.5, 0.15, FRAME), (0, 0, FRAME)], 6, u=0.45)
    m.lathe([(0, 2.2, "cyan"), (0.95, 2.1, "cyan"), (0.95, 0.6, "cyan"), (0, 0.55, "cyan")], 6, u=0.7)
    for i in range(6):
        a = rad(60 * i)
        m.box((1.2 * math.cos(a), 1.2 * math.sin(a), 1.4), (0.24, 0.24, 1.8), FRAME, 0.45)
    m.at(MOVE(0, 0, 3.8) @ ROT(90, "X"))
    m.loop(0.42, 0.1, FRAME, 10)
    m.at(Matrix())


PROPS = {"QobRing": ring, "QobSpiral": spiral, "QobMoon": moon, "QobFeathers": feathers, "QobDoorR": door, "QobDoorL": lambda m: m.place(MIRROR, door), "QobLight": light, "QobSeven": seven,
         "QobLocked": locked, "QobLamp": lamp}
