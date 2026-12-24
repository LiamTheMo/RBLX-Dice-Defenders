"""Boss W3B3 Void Seer, in match studs (boss 12 tall, die 4): amethyst hands with a square spiral in the palm, the eye in its broken frame, the black core with its bands, echoes, dark slabs."""
from .kit import CIRC, MIRROR, MOVE, ROT, V, Matrix, math

P = lambda a, r, z=0.0: V((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z))
VOID = ("amethyst", "plum")


def spiral(m, k, row="amethyst", u=0.72, y=0.0, d=0.12, w=0.17):
    """Square spiral drawn in the XZ plane at depth y; k = half size."""
    path = [(-1, 1), (1, 1), (1, -1), (-1, -1), (-1, 0.42), (0.42, 0.42), (0.42, -0.42), (-0.4, -0.42), (-0.4, -0.05)]
    for (x0, z0), (x1, z1) in zip(path, path[1:]):
        m.box(((x0 + x1) / 2 * k, y, (z0 + z1) / 2 * k), (abs(x1 - x0) * k + w * k, d, abs(z1 - z0) * k + w * k), row, u, 0.12)


def hand(m, curl=5):  # the great hand, palm to the viewer, 11 tall (origin = heel of the hand)
    m.at(Matrix.Scale(2.55, 4))
    m.hand("amethyst", curl, 5, None, 0.42, 36)
    m.at(Matrix.Scale(2.55, 4) @ MOVE(0, 0, 1.2))
    spiral(m, 0.55, "amethyst", 0.95, -0.37, 0.1, 0.2)
    m.at(Matrix.Scale(2.55, 4))
    for i, (x, z) in enumerate(((-0.45, -0.5), (0.0, -1.1), (0.45, -0.6))):  # it is torn off at the wrist
        m.spike(V((x, 0, 0.1)), V((x * 0.6, 0, -1)), 0.42, 1.1 - z * 0.45, (0, 0, 0), VOID, 4)
    m.at(Matrix())


def frame(m, r, w, d=0.7, gaps=True):  # broken square frame, standing
    for i in range(4):
        m.at(ROT(90 * i, "Y"))
        cut = 0.32 if gaps and i in (1, 3) else 0
        a, b = -r - w / 2, r + w / 2 - cut * 2 * r
        m.plate([(a, r - w / 2), (b, r - w / 2), (b - w * 0.7, r + w / 2), (a + 0.01, r + w / 2)], d, "amethyst", 0.14 * w, None, 0.46, 0.4)
    m.at(Matrix())


def eye(m):  # the eye of fate in its frame (centre at the origin, 9 tall, tilted)
    m.at(ROT(9, "Y"))
    base = m.m.copy()
    for i in range(4):
        m.at(base @ ROT(90 * i, "Y"))
        r, w = 3.5, 0.95
        b = r * (0.25 if i in (1, 3) else 1) + w / 2
        m.plate([(-r - w / 2, r - w / 2), (b, r - w / 2), (b - w * 0.6, r + w / 2), (-r - w / 2, r + w / 2)], 0.9, "amethyst", 0.13, None, 0.42, 0.4)
    m.at(base)
    n = 9
    for s in (-1, 1):  # lids
        path = [(-2.75 + 5.5 * i / (n - 1), -0.1, s * 1.55 * math.sin(math.pi * i / (n - 1))) for i in range(n)]
        m.ribbon(path, [0.05] + [0.5] * (n - 2) + [0.05], (0, -1, 0), 0.5, VOID, 0.5, 0.62)
    m.octa((0, -0.1, 0), 0.62, m.g("magenta", 0.95), m.g("amethyst", 0.7), 1.35)
    m.at(Matrix())
    for x, z, k in ((4.9, 3.4, 0.55), (-4.8, 2.6, 0.45), (4.6, -2.9, 0.5)):
        m.box((x, 0, z), (k, k, k * 1.6), "amethyst", 0.5, chamfer=0.2)


def mark(m):  # square spiral burnt into the floor under a die (floor at the origin, 5.8 wide)
    m.at(MOVE(0, 0, 0.12) @ ROT(-90, "X"))
    spiral(m, 2.7, "amethyst", 0.62, 0, 0.24, 0.13)
    m.at(Matrix())


def core(m):  # the black ball itself (centre at the origin, radius 3)
    m.orb((0, 0, 0), 3.0, "void", 1, u=0.24, k=0.2)


def band(m):  # light dragged round it: a three-armed swirl in the floor plane, radius 5
    for i in range(3):
        m.arc(4.6, 120 * i, 120 * i + 150, 1.3, VOID, 0.6, 10, ((1, 0, 0), (0, 1, 0)), (0, 0, 0), grow=-1.1, peak=0.35, lo=0.35, hi=0.75)


def cracked(m):  # the ball bursting with light (centre at the origin): plates standing off a bright heart
    m.orb((0, 0, 0), 2.08, "amethyst", 1, u=0.78, k=0.2)
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
    for i, f in enumerate(bm.faces):
        n = f.normal.normalized()
        c = sum((v.co for v in f.verts), V()) / 3
        out = 2.9 + 0.35 * (i % 3)
        a = [((v.co - c) * 0.86 + c) for v in f.verts]
        top, low = [p.normalized() * out * 0.96 for p in a], [p.normalized() * 2.2 for p in a]
        m.lit(top, "void", n, 0.3, 0.22)
        for j in range(3):
            k = (j + 1) % 3
            m.lit([top[j], top[k], low[k], low[j]], "plum", (top[j] + top[k]) / 2 - c * out, 0.45, 0.3)
    bm.free()


def ghost(m):  # echo of him in full run, 10 tall, running to -Y (floor at the origin)
    r = "amethyst"
    lean = ROT(24, "X")
    m.at(MOVE(0, 0.4, 4.6) @ lean)
    m.box((0, 0, 1.6), (2.4, 1.3, 2.9), r, 0.42, chamfer=0.2)
    m.box((0, 0, 0.1), (1.7, 1.1, 0.9), "plum", 0.5, chamfer=0.2)
    m.box((0, -0.1, 4.0), (1.35, 1.35, 1.5), r, 0.46, chamfer=0.25)
    for x, z, h, b in ((-0.5, 4.6, 1.5, 0.9), (0.1, 4.8, 1.7, 1.1), (0.6, 4.5, 1.3, 1.0)):
        m.spike((x, 0.1, z), (x * 0.4, b, 0.7), 0.5, h, (0, 0, 0), ("amethyst", "amethyst"), 4)
    for s in (-1, 1):  # arms thrown back
        m.tube([(1.35 * s, 0, 2.7), (2.1 * s, 1.1, 1.3), (2.3 * s, 2.7, 0.9)], [0.45, 0.4, 0.3], lambda i, k: m.g(r, 0.4 + 0.08 * (k % 3)), 5)
    m.at(Matrix())
    for s, knee, foot in ((-1, (-0.75, -1.9, 4.0), (-0.75, -1.5, 1.2)), (1, (0.75, 0.9, 2.5), (0.75, 3.6, 2.2))):  # one leg ahead, one behind
        m.tube([(0.6 * s, 0.4, 4.6), knee, foot], [0.75, 0.7, 0.4], lambda i, k: m.g("plum", 0.42 + 0.08 * (k % 3)), 5)
    m.box((-0.75, -2.0, 0.75), (0.95, 2.0, 0.8), r, 0.4, chamfer=0.2)
    m.box((0.75, 4.3, 2.0), (0.95, 0.9, 1.7), r, 0.4, chamfer=0.2)


def burst(m):  # crystals standing round a struck die (floor at the origin)
    for i in range(9):
        a = -90 + 40 * i
        front = max(0.0, math.cos(math.radians(a + 90)))
        d = P(a, 1)
        m.spike(d * 2.7 + V((0, 0, -0.2)), d * 0.62 + V((0, 0, 1)), 0.66, (4.7 if i % 2 == 0 else 3.2) * (1 - 0.6 * front), (0, 0, 0), VOID if i % 2 else ("amethyst", "amethyst"), 4)


def cage(m):  # four dark slabs leaning in over a silenced die (floor at the origin)
    for i in range(4):
        m.at(ROT(90 * i + 45, "Z") @ MOVE(0, -3.7, 0) @ ROT(-20, "X"))
        m.plate([(-1.35, 0), (1.35, 0), (0.95, 4.9), (0.0, 5.7), (-0.95, 4.9)], 0.75, "plum", 0.16, None, 0.3, 0.3)
        m.at(m.m @ MOVE(0, 0, 2.5))
        spiral(m, 0.62, "amethyst", 0.8, -0.42, 0.14, 0.22)
    m.at(Matrix())


def rift(m):  # the tear he walks out of (floor at the origin, 15 tall, facing the viewer)
    n = 13
    e = lambda a, k=1.0: V((5.0 * k * math.sin(a), 0, 6.9 + 7.0 * k * math.cos(a)))
    m.plate([(p.x, p.z) for p in (e(math.tau * i / 12, 0.92) for i in range(12))], 0.5, "void", 0.05, None, 0.1, 0.1, 0.8)
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        p, d = e(a), V((math.sin(a), 0, math.cos(a)))
        t = V((math.cos(a), 0, -math.sin(a)))
        L = 3.0 + 1.3 * ((i * 5) % 3) * 0.6
        m.ribbon([p - t * L * 0.55 - d * 0.3, p + d * 0.35, p + t * L * 0.55 + d * (0.6 + 0.4 * (i % 2))], [0.5, 2.3, 0], (0, -1, 0), 1.4, VOID if i % 2 else ("amethyst", "amethyst"), 0.3, 0.72)
    for x, h, k in ((-6.0, 6.5, -0.35), (6.2, 7.5, 0.35), (-4.2, 3.4, -0.2), (4.4, 3.2, 0.25), (-7.4, 3.6, -0.55), (7.7, 4.0, 0.5)):
        m.spike((x, -0.4, -0.3), (k, -0.05, 1), 1.0, h, (0, 0, 0), VOID, 5)


def slab(m):  # torn floor
    m.box((0, 0, 0), (2.6, 1.9, 0.75), "void", 0.62, 0.25, chamfer=0.12)


def gem(m):
    m.octa((0, 0, 0), 0.6, m.g("amethyst", 0.68), m.g("plum", 0.5), 1.35)


def ball(m):
    m.orb((0, 0, 0), 0.85, "void", 0, u=0.3, k=0.3)


def cut(m):  # wedge of force that runs down a row, -Y first
    m.arc(5.4, -160, -20, 2.4, VOID, 1.0, 11, ((1, 0, 0), (0, 1, 0)), (0, 4.6, 0), peak=0.5, lo=0.35, hi=0.75)
    for s in (-1, 1):
        m.spike((2.6 * s, 1.4, 0), (0.25 * s, 1, 0.1), 0.5, 4.4, (0, 0, 0), VOID, 4)


PROPS = {"VoiHand": hand, "VoiEye": eye, "VoiMark": mark, "VoiCore": core, "VoiBand": band, "VoiCracked": cracked, "VoiGhost": ghost, "VoiBurst": burst, "VoiCage": cage, "VoiRift": rift,
         "VoiSlab": slab, "VoiGem": gem, "VoiBall": ball, "VoiCut": cut}
