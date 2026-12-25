"""Shared pieces of the Culling raid figures. Loaded by the model scripts after w4/parts.py; build with
  blender -b --factory-startup -P tools/enemies/w4/make.py -- ../r2/<stem> view|walk|clips|finish ..."""


def inset(pts, n, d):
    """A closed outline moved inward by d in the plane across n."""
    n, q = V(n).normalized(), [V(p) for p in pts]
    c = sum(q, V((0, 0, 0))) / len(q)
    sg = 1 if sum((q[i - 1] - c).cross(q[i] - c).dot(n) for i in range(len(q))) > 0 else -1
    out = []
    for i, p in enumerate(q):
        a, b = p - q[i - 1], q[(i + 1) % len(q)] - p
        a, b = (a - n * a.dot(n)).normalized(), (b - n * b.dot(n)).normalized()
        na, nb = n.cross(a) * sg, n.cross(b) * sg
        s = (na + nb).normalized()
        out.append(p + s * (d / max(0.45, s.dot(na))))
    return out


def slab(m, pts, off, color, w):
    m.loft([[V(p) for p in pts], [V(p) + V(off) for p in pts]], color, w)


def plate(m, pts, off, color, trim, w, b=0.1, t=0.05):
    """A slab with a raised field inside a border."""
    slab(m, pts, off, trim, w)
    slab(m, inset(pts, off, b), V(off) + V(off).normalized() * t, color, w)


def box(m, c, size, color, w, rot=None, k=0.86):
    """A box with a cut upper edge; rot = Matrix 3x3."""
    a, b, h = (x / 2 for x in size)
    R, c = rot or Matrix.Identity(3), V(c)
    f = lambda x, y, z: c + R @ V((x, y, z))
    r = lambda z, q: [f(-a * q, -b * q, z), f(a * q, -b * q, z), f(a * q, b * q, z), f(-a * q, b * q, z)]
    m.loft([r(-h, k), r(-h * 0.6, 1), r(h * 0.6, 1), r(h, k)], color, w)


def tube(m, a, b, r0, r1, color, w, n=8, up=(0, -1, 0)):
    m.limb([a, b], [(r0, r0), (r1, r1)], color, w, up=up, n=n, rot=math.pi / n)


def fist(m, s, nm, o, k, palm, fingers=None):
    """mitten() with fingers in their own colour (a half glove)."""
    HA, FI, FA = f"Hand_{nm}", f"Fingers_{nm}", f"Forearm_{nm}"
    fingers = fingers or palm
    P = lambda *q: [mx(V(o) + V(p) * k, s) for p in q]
    z = lambda *q: [(a * k * 1.414, b * k * 1.414) for a, b in q]
    kw = dict(up=(0, -1, 0), n=4, rot=math.pi / 4)
    m.limb(P((-0.02, 0, 0.1), (0.02, 0, -0.12), (0.1, 0, -0.62)), z((0.32, 0.36), (0.42, 0.46), (0.36, 0.46)), palm, [{FA: 0.5, HA: 0.5}, HA, HA], **kw)
    m.limb(P((0.12, 0.02, -0.56), (0.08, 0.02, -0.98), (-0.3, 0.02, -1.02)), z((0.32, 0.44), (0.26, 0.42), (0.17, 0.38)), fingers, [HA, FI, FI], **kw)
    m.limb(P((-0.3, -0.3, -0.2), (-0.5, -0.36, -0.46), (-0.44, -0.4, -0.78)), z((0.15, 0.18), (0.16, 0.18), (0.12, 0.15)), fingers, HA, **kw)


def grip(m, s, nm, o, k, color):
    """A fist closed round an upright pole that runs through `o`; the forearm comes from behind."""
    HA, FI = f"Hand_{nm}", f"Fingers_{nm}"
    P = lambda x, y, z: mx(V(o) + V((x, y, z)) * k, s)
    r = lambda y, a, h: [P(-a, y, -h), P(a, y, -h), P(a, y, h), P(-a, y, h)]
    m.loft([r(0.56, 0.3, 0.32), r(0.4, 0.42, 0.44), r(-0.3, 0.44, 0.48), r(-0.46, 0.36, 0.4)], color, HA)
    r2 = lambda x, a, h: [P(x, -0.5 - a, -h), P(x, -0.5 + a, -h), P(x, -0.5 + a, h), P(x, -0.5 - a, h)]
    m.loft([r2(-0.5, 0.05, 0.34), r2(-0.44, 0.13, 0.42), r2(0.3, 0.13, 0.42), r2(0.4, 0.05, 0.34)], color, FI)


def face(m, color="skin", bone="Head", chest="Chest", neck=0.42, z=0.0, k=1.0):
    """The heroic block head of the sheets (chin 7.5, crown 9.4). Returns its surface."""
    Z = lambda q: 7.5 + (q - 7.5) * k + z
    m.limb([(0, 0.05, 6.8), (0, -0.05, 7.85 + z)], [(neck, neck * 0.95), (neck * 0.92, neck * 0.92)], color, [chest, bone], up=(0, 1, 0), n=8, rot=math.pi / 8)
    f0 = len(m.f)
    R = lambda q, h: (Z(q), [(x * k, y * k) for x, y in h])
    hull(m, [R(7.5, [(0, -0.98), (0.36, -0.92), (0.55, -0.45), (0.38, 0.15), (0, 0.25)]), R(7.8, [(0, -1.05), (0.6, -0.92), (0.78, -0.3), (0.55, 0.5), (0, 0.6)]), R(8.3, [(0, -1.06), (0.62, -0.95), (0.83, -0.2), (0.62, 0.62), (0, 0.74)]),
             R(8.95, [(0, -1.03), (0.6, -0.92), (0.82, -0.2), (0.62, 0.64), (0, 0.76)]), R(9.4, [(0, -0.6), (0.36, -0.5), (0.5, 0), (0.36, 0.4), (0, 0.5)])], color, bone)
    return m.surface(f0)


def nose(m, color="skin", z=0.0, w="Head"):
    m.loft([[(-0.05, -0.98, 8.42 + z), (0.05, -0.98, 8.42 + z), (0, -1.08, 8.42 + z)], [(-0.1, -0.98, 8.1 + z), (0.1, -0.98, 8.1 + z), (0, -1.2, 8.12 + z)], [(-0.07, -0.98, 8.04 + z), (0.07, -0.98, 8.04 + z), (0, -1.06, 8.04 + z)]], color, w)


def ear(m, s, color="skin", z=0.0, w="Head"):
    P = lambda *q: [mx((x, y, h + z), s) for x, y, h in q]
    m.loft([P((0.76, -0.42, 8.45), (0.76, -0.08, 8.52), (0.76, -0.06, 8.02), (0.76, -0.34, 7.9)), P((0.98, -0.34, 8.44), (1.04, -0.02, 8.54), (0.96, 0.0, 8.08), (0.94, -0.26, 7.96))], color, w)


def haircap(m, color="hair", z=0.0, rx=0.86, ry=0.92, low=8.75):
    """The solid head of hair under the locks; the lower ring rides up at the brow."""
    n = 10
    rings = []
    for i, (h, a, b, front) in enumerate(((low, 0.98, 0.98, 0.3), (9.15 + z, 1.04, 1.04, 0.1), (9.5 + z, 0.85, 0.86, 0.0), (9.75 + z, 0.45, 0.46, 0.0))):
        rings.append([V((p.x, p.y, p.z + front * max(0.0, -p.y / ry))) for p in oval_ring(h, 0, 0.0, rx * a, ry * b, n, 0.5 * (i % 2))])
    loops(m, rings, color, "Head")


def hairback(m, color="hair", z=0.0, low=7.75):
    """Hair on the back and sides of the skull, behind the ears."""
    R = lambda q, h: (q + z, h)
    hull(m, [R(low, [(0, 0.3), (0.42, 0.32), (0.6, 0.3), (0.42, 0.66), (0, 0.74)]), R(8.2, [(0, 0.1), (0.5, 0.05), (0.86, 0.04), (0.7, 0.74), (0, 0.9)]), R(8.5, [(0, 0.0), (0.5, -0.4), (0.89, -0.4), (0.72, 0.78), (0, 0.94)]),
             R(9.1, [(0, -0.4), (0.4, -0.72), (0.87, -0.46), (0.7, 0.72), (0, 0.86)]), R(9.45, [(0, -0.3), (0.3, -0.45), (0.55, 0), (0.4, 0.45), (0, 0.55)])], color, "Head")


def locks(m, rows, color="hair", bone="Head", **kw):
    """rows: (base, mid, tip, width, thickness, out[, bone])"""
    kw = {"seg": (0.0, 0.42, 0.74), "prof": (1.0, 0.95, 0.66), **kw}
    for r in rows:
        b = r[6] if len(r) > 6 else bone
        m.lock(r[0], r[1], r[2], r[3], r[4], color, ["Head", b, b, b], out=r[5], **kw)


def around_body(m, s, rows, a0, a1, cols, thick, color, inner, w):
    """One side of a coat or robe. rows: (z or f(angle), rx, ry, cy); angle 0 = front, pi = back. w(row, angle) -> weights."""
    out = []
    ws = []
    for i, (z, rx, ry, cy) in enumerate(rows):
        lo, hi = (a0[i] if isinstance(a0, (list, tuple)) else a0), (a1[i] if isinstance(a1, (list, tuple)) else a1)
        an = [lo + (hi - lo) * c for c in cols]
        out.append([mx((rx * math.sin(a), cy - ry * math.cos(a), z(a) if callable(z) else z), s) for a in an])
        ws.append([w(i, a) for a in an])
    m.drape(out, lambda p: V((-p.x, -p.y, 0)).normalized() * thick, color, inner, ws, closed=False)


def shoe(m, s, nm, x, sole, upper, k=1.0, h=0.28, foot_len=1.55):
    """A chunky shoe on a thick sole."""
    FO = f"Foot_{nm}"
    P = lambda *q: [mx(p, s) for p in q]
    sec = lambda y, a, z0, z1, c: P((x - a * k, y, z0), (x + a * k, y, z0), (x + a * k * c, y, z1), (x - a * k * c, y, z1))
    m.loft([sec(0.85, 0.6, 0, h, 0.98), sec(0.2, 0.68, 0, h, 0.98), sec(-0.9, 0.76, 0, h, 0.98), sec(-foot_len, 0.7, 0, h, 0.98)], sole, FO)
    m.loft([sec(0.74, 0.5, h, 1.0, 0.85), sec(0.0, 0.58, h, 1.1, 0.78), sec(-0.6, 0.66, h, 0.86, 0.72), sec(-1.1, 0.68, h, 0.68, 0.74), sec(-foot_len + 0.08, 0.6, h, 0.5, 0.85)], upper, FO)


def pants(m, s, rows, color, n=8):
    trouser(m, s, rows, color, n)
