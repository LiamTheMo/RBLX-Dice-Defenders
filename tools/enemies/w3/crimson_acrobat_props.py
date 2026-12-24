"""Crimson Acrobat's one-colour effect meshes (studs): AcroHat (phantom hat), AcroBrooch (hexagon weak point), AcroBow (ribbon tied round a 4-stud die),
AcroCurtain (one silk panel, hung from its top edge). exec() after kit.py and crimson_acrobat.py."""


def _hat(m):
    full = Mesh()
    globals()["hat"](full)
    n = 5 * 16  # the crown and brim without the emblem
    m.verts([(p - V((0, 0, 9.4))) * 1.5 for p in full.v[:n]], "x")
    for f in full.f:
        if max(f) < n:
            m.face(f, "a")


def _brooch(m):
    X, Y, N = (1, 0, 0), (0, 0, 1), (0, -1, 0)
    m.loft(hexa((0, 0, 0), X, Y, N, 1.9, -0.34, 0.2), "a", "x", cap0=True)
    for r in (1.62, 0.85):  # two raised hexagon lines on the face, two on the back
        for s in (-1, 1):
            pts = [(r * math.sin(math.tau * k / 6), r * math.cos(math.tau * k / 6)) for k in range(7)]
            for a, b in zip(pts, pts[1:]):
                m.stroke([a, b], (V((0, -0.2 * s if s > 0 else 0.34, 0)), X, Y, V(N) * s), 0.12, 0.13, "a", "x")


def _band(m, axis):
    k, w, t = 2.16, 0.3, 0.16
    path = [(-k, -k), (0, -k - 0.05), (k, -k), (k + 0.05, 0), (k, k), (0, k + 0.05), (-k, k), (-k - 0.05, 0)]
    put = (lambda a, h, d: V((a, d, h))) if axis == "x" else (lambda a, h, d: V((d, a, h)))
    ids = []
    for a, h in path:
        o = V((a, h)).normalized() * t
        ids.append(m.verts([put(a, h, -w), put(a, h, w), put(a + o.x, h + o.y, w), put(a + o.x, h + o.y, -w)], "x"))
    for i in range(8):
        a, b = ids[i], ids[(i + 1) % 8]
        for j in range(4):
            m.face((a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]), "a")


def _bow(m):
    _band(m, "x")
    _band(m, "y")
    top = 2.35
    m.octa((0, 0, top + 0.3), 0.5, 0.5, 0.42, "a", "x")
    for s in (-1, 1):
        loop = [(0.1 * s, 0, top + 0.25), (1.0 * s, -0.25, top + 1.15), (2.0 * s, -0.3, top + 1.25), (2.35 * s, -0.1, top + 0.6), (1.5 * s, 0.1, top + 0.2), (0.15 * s, 0, top + 0.15)]
        m.limb(loop, [(0.2, 0.09), (0.55, 0.09), (0.68, 0.09), (0.6, 0.09), (0.45, 0.09), (0.2, 0.09)], "a", "x", up=(0, 0, 1), n=4)
        m.limb([(0.1 * s, -0.1, top + 0.2), (1.1 * s, -1.0, top + 0.1), (1.7 * s, -2.2, top - 0.35), (2.0 * s, -2.75, top - 1.3)], [(0.18, 0.08), (0.42, 0.08), (0.46, 0.08), (0.6, 0.06)], "a", "x", up=(0, 0, 1), n=4)


def _curtain(m):
    """6 wide, 10 tall, folds of a gathered silk panel with a zigzag hem; hangs down from z = 0."""
    n = 13
    top, mid, low = [], [], []
    for k in range(n):
        u = k / (n - 1) * 2 - 1
        fold = 0.42 if k % 2 else -0.42
        top.append((u * 2.4, fold * 0.45, 0))
        mid.append((u * 2.75, fold * 0.9 - 0.3 * (1 - u * u), -5.2))
        low.append((u * 3.3, fold * 1.3 - 0.9 * (1 - u * u), -10 + (0.7 if k % 2 else -0.2)))
    m.drape([top, mid, low], lambda p: V((0, 0.16, 0)), lambda i, k: "a", "a", ["x", "x", "x"], closed=False)


def build_props():
    return props("AcroProps", (("AcroHat", _hat, "C4215F"), ("AcroBrooch", _brooch, "E0A840"), ("AcroBow", _bow, "C4215F"), ("AcroCurtain", _curtain, "C4215F")))
