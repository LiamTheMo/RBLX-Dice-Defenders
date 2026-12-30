"""Rikka: so far only her film clips (Play/DropFilms/S05, storyboard _heroes/Yotta_film.png). She has no legs; shoulder (1.5, 0, 7.1), arm 2.7 long, a hand of 2.7 more.
At rest her fingers hang down and the inside of the hand looks back."""
BLEND = "RB19_Rikka/RB19_Rikka.blend"
STEM, ANKLE, TOE = "../heroes/rikka", 1.0, 1.0
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())
LIMBS = {k: v for k, v in LIMBS.items() if k in FOLLOW}
_F = Vector((0, 0, -1))
_P = {"L": Vector((math.sin(0.5), math.cos(0.5), 0)), "R": Vector((-math.sin(0.5), math.cos(0.5), 0))}
DIGITS = ("F1", "F2", "F3", "Thumb")


def curl(q, sides="LR", spread=0.0, each=(1, 1, 1, 1)):
    """q = 1: a loose fist, 0 = as modelled, below 0 = bent back; each = share of the outer, middle, inner finger and the thumb."""
    out = {}
    for s in sides:
        ax = _F.cross(_P[s])
        for d, k in zip(DIGITS, each):
            a = 58 * q * k * (0.7 if d == "Thumb" else 1)
            fan = side(s) * spread * {"F1": 1, "F2": 0.2, "F3": -0.5, "Thumb": -1.4}[d]
            for n, m in ((d, 1.0), (d + "B", 0.85)):
                e = (Matrix.Rotation(math.radians(a * m), 3, ax) @ Matrix.Rotation(math.radians(-fan if n == d else 0), 3, "Y")).to_euler("XYZ")
                out[f"{n}_{s}"] = tuple(math.degrees(x) for x in e)
    return out


def reach(pose, s, x, y, z, fingers, inside, pole=(1.0, 0.6, 0.2)):
    """The wrist there, the fingers and the inside of the hand along these directions; every x counts outward."""
    k, n = side(s), f"Hand_{s}"
    pose = {**pose, **hand(s, x, y, z, pole)}
    out = PO.solve({a: v for a, v in pose.items() if a != n})[0]

    def turn(b):
        up = turn(PO.parent[b]) if PO.parent[b] else Matrix.Identity(3)
        return up @ PO.R[b] @ out[b][1].to_matrix() @ PO.R[b].inverted()

    def frame(f, p):
        f = Vector(f).normalized()
        p = Vector(p)
        p = (p - f * p.dot(f)).normalized()
        return Matrix((f, p, f.cross(p))).transposed()
    want = frame((k * fingers[0], fingers[1], fingers[2]), (k * inside[0], inside[1], inside[2])) @ frame(_F, _P[s]).transposed()
    e = (turn(PO.parent[n]).inverted() @ want).to_euler("XYZ")
    return {**pose, n: tuple(math.degrees(a) for a in e)}


def reaches(pose, *at, **kw):
    return reach(reach(pose, "L", *at, **kw), "R", *at, **kw)


def drift(k=1.0, speed=1.6):
    """Everything that is smoke or veil moves by itself."""
    def at(t):
        a = speed * t
        out = {"Veil": (4 * k * math.sin(a), 0, 3 * k * math.sin(0.7 * a))}
        for i in range(4):
            out[f"Tail{i + 1}"] = (4 * k * math.sin(a - 0.8 * i), 6 * k * math.sin(a - 0.9 * i - 0.6), 0)
        for s in "LR":
            m = side(s)
            for i in (1, 2, 3):
                out[f"R{i}_{s}"] = (7 * k * math.sin(a - i), 0, m * 8 * k * math.sin(a - i - 0.5))
                out[f"R{i}B_{s}"] = (12 * k * math.sin(a - i - 1.1), 0, m * 14 * k * math.sin(a - i - 1.6))
            out[f"Curl_{s}"] = (8 * k * math.sin(a - 2.4 + m), 0, m * 12 * k * math.sin(a - 2.8))
        return out
    return at


def CLIPS():
    c = {}
    B = lambda **kw: body(0, 0, **kw)
    # one hand comes down on his shoulder, finger after finger, light as a leaf
    lays = lambda z, q, tip=-0.2, each=(1, 1, 1, 1): add(reach(B(chest=6, head=10), "R", 1.2, -2.3, z, (-0.1, -1, tip), (0, -tip, -1), (1, 0.3, 0.6)), curl(q, "R", 6, each))
    c["FilmTouch"] = Clip(4.6, key(0, lays(8.6, -0.1, 0.35), 0.5, lays(8.4, -0.1, 0.3), "s", 1.5, lays(7.1, 0.1, 0.0), "s", 1.75, lays(7.0, 0.5, -0.12, (0.5, 0.8, 1, 0.6)), "s", 2.2, lays(7.0, 0.62, -0.15), "s", 3.4, lays(7.02, 0.56, -0.15), "s", 4.6, lays(7.0, 0.62, -0.15), "s"), beat=drift(0.6))
    # rises behind him, the arms open wide, then the hands close round him without touching him
    wide_ = lambda q=0.0: add(reaches(B(chest=-8, head=4), 3.7, -0.7, 8.0, (0.55, -0.7, 0.4), (-0.5, -0.8, -0.2)), curl(q, spread=10))
    round_ = lambda x, q, z=6.45: add(reaches(B(chest=6, head=14), x, -1.95, z, (-1, -0.22, -0.08), (0.12, 1, 0.0)), curl(q, spread=9, each=(1, 0.95, 1, 0.8)))
    c["FilmHolds"] = Clip(6.0, key(0, add(reaches(B(chest=20, head=20), 2.0, -1.6, 5.4, (0.1, -0.5, -1), (0, 1, -0.4)), curl(0.5)), 1.3, wide_(-0.1), "s", 1.8, add(wide_(0.05), B(chest=-2)), "s", 3.0, round_(3.7, 0.25), "s", 3.8, round_(3.45, 0.55), "s", 6.0, round_(3.5, 0.6), "s"), beat=drift(1.2, 2.0))
    # over him while the light runs up the stair
    pours = lambda z: add(reaches(B(chest=16, head=2), 2.3, -2.0, z, (0.15, -1, 0.25), (-0.2, -0.3, -1)), curl(0.12, spread=12))
    c["FilmPours"] = Clip(5.2, key(0, round_(3.4, 0.6), 0.6, add(round_(3.6, 0.4), B(chest=-6)), "s", 0.85, pours(7.6), "hit", 3.6, pours(7.7), "s", 5.2, add(pours(7.3), curl(0.3)), "s"), shake=(0.85, 4.0, 0.5), beat=drift(2.0, 4.0))
    # two hands like a nest: closed at first, then they open finger by finger, and the die lies there
    nest = lambda q, z=5.7, spread=4, each=(1, 1, 1, 1): add(reaches(B(lean=4, chest=14, head=16), 1.35, -2.25, z, (-0.62, -0.78, 0.05), (-0.12, 0.05, 1), pole=(1, 0.5, -0.4)), curl(q, spread=spread, each=each))
    c["FilmGives"] = Clip(8.0, key(0, nest(1.2, 5.2), 1.3, nest(1.2, 5.6), "s", 1.7, nest(1.2, 5.6, 4, (0.8, 1, 1, 1)), "s", 2.1, nest(0.9, 5.65, 6, (0.4, 0.75, 1, 0.8)), "s", 2.7, nest(0.42, 5.7, 10), "s", 3.4, nest(0.34, 5.7, 10), "s", 5.2, add(nest(0.36, 5.75, 10), B(head=4), {"Head": (0, 5, 0)}), "s", 8.0, add(nest(0.34, 5.7, 10), B(head=4), {"Head": (0, 6, 0)}), "s"), beat=drift(0.8))
    return c
