"""Yotta: so far only his film clips (Play/DropFilms/S05, storyboard _heroes/Yotta_film.png); fight clips come when he becomes a boss (_heroes/Yotta_poses.png).
His sword is a prop on his right fist (tools/dice_props/VOW.py): AIMS points it, at rest it points ahead. Shoulder (0.98, 0, 7.4), arm 2.6 long; hips 5.3 high."""
BLEND = "RB17_Yotta/RB17_Yotta.blend"
STEM, ANKLE, TOE = "../heroes/yotta", 0.75, 1.5
AIMS = {"Hand_R": Vector((0, -1, 0))}
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def palm(q=1.0, sides="LR", spread=1.0):
    """The fist opens: q = 1 straight fingers, 0 closed, below 0 clenched harder."""
    out = {}
    for s in sides:
        k = side(s)
        out.update({f"Fingers_{s}": (0, -69.5 * q * k, 0), f"FingersB_{s}": (0, -100 * q * k, 0), f"Thumb_{s}": (-24 * q * spread, -34 * q * k, 0)})
    return out


def look(lids=6, eyes=0, smile=0, brows=0):
    """lids: -8 wide open, 6 tired, 15 shut; smile in degrees at the corners of the mouth."""
    return {"Lids": (lids, 0, 0), "Eyes": (0, 0, eyes), "Brows": (brows, 0, 0), "Mouth_L": (0, -smile, 0), "Mouth_R": (0, smile, 0)}


def free(x, y, z, fingers, inside, pole=(1.0, 0.5, -0.3)):
    """The right hand without the sword: fingers and the inside of the hand point along these directions."""
    f = Vector(fingers).normalized()
    p = Vector(inside)
    p = (p - f * p.dot(f)).normalized()
    r, d = AIMS["Hand_R"], f.cross(p)
    w = r.rotation_difference(d).to_matrix().inverted() @ f
    roll = math.atan2(Vector((0, 0, -1)).cross(w).dot(r), Vector((0, 0, -1)).dot(w))
    return {**hand("R", x, y, z, pole), "aim_Hand_R": tuple(d - r), "roll_Hand_R": (math.degrees(roll), 0, 0)}


def wind(k=1.0, speed=4.2, back=8.0):
    """The coat, the sash and the white lock in the wind; back = how far it blows behind him."""
    def at(t):
        a = speed * t
        out = {"Tail": (back + 5 * k * math.sin(a), 5 * k * math.sin(0.7 * a), 0), "TailB": (back + 9 * k * math.sin(a - 0.9), 7 * k * math.sin(0.7 * a - 0.8), 0),
               "Sash": (0.5 * back + 5 * k * math.sin(a - 0.4), 7 * k * math.sin(0.8 * a), 0), "SashB": (0.5 * back + 9 * k * math.sin(a - 1.3), 9 * k * math.sin(0.8 * a - 0.8), 0),
               "Ring": (2 * k * math.sin(a), 3 * k * math.sin(0.9 * a), 0), "Forelock": (3 * k * math.sin(1.1 * a), 4 * k * math.sin(0.8 * a), 0)}
        for n in "LR":
            s = side(n)
            out[f"Coat_{n}"] = (0.6 * back + 5 * k * math.sin(a - 0.3 * s), -s * (3 + 3 * k * math.sin(0.8 * a)), 0)
            out[f"CoatB_{n}"] = (0.8 * back + 8 * k * math.sin(a - 1.1 - 0.3 * s), -s * 4 * k * math.sin(0.8 * a - 0.8), 0)
        return out
    return at


def CLIPS():
    c = {}
    low = lambda **kw: armed("R", 1.75, -0.2, 5.0, (0.45, -0.55, -0.8), (1, 0.6, -0.2))
    stand = add(body(0.08, 0, lean=1, chest=3, head=5), ft("L", 0.12, -0.15, 0, 8), ft("R", 0.2, 0.25, 0, 10), hand("L", 1.75, -0.2, 5.05), low(), look())
    # sits on the step, elbows on his knees, and turns the ring in his fingers; a breath, and his hands stop
    ring = lambda a: {**free(0.36, -2.95 + 0.02 * a, 3.95, (-0.3, -0.75, 0.75), (0.8, 0.1, 0.3 + 0.08 * a), (1, 0.2, -0.8))}
    sit = add(body(2.15, 0.2, lean=14, chest=22, head=6), step("L", 0.35, -2.1, 0, 0, 10), step("R", 0.3, -1.75, 0, 0, 12), {"pole_Foot_L": (0.25, -1, 0.4), "pole_Foot_R": (-0.25, -1, 0.4)}, look(7), {"Tail": (26, 0, 0), "TailB": (40, 0, 0), "Coat_L": (-40, -22, 0), "Coat_R": (-40, 22, 0), "CoatB_L": (20, 0, 0), "CoatB_R": (20, 0, 0), "Sash": (-46, 0, 0), "SashB": (30, 0, 0)})
    rest = facing(add(sit, hand("L", 0.62, -2.75, 3.45, (1, 0.2, -0.8)), palm(0.45)), "L", (-0.45, -0.85, 0.35), (-0.5, 0.0, 0.85))
    turn = lambda k: add(rest, ring(k), {"Thumb_R": (6 * k, 0, 0), "Fingers_R": (0, 8 * k, 0)})
    c["FilmSit"] = Clip(5.4, key(0, turn(1), 0.8, turn(-2), "s", 1.6, add(turn(2), body(-0.03, 0, chest=-1)), "s", 2.4, turn(-2), "s", 3.2, turn(1), "s", 3.7, add(turn(0), body(0, 0, head=-3), look(4)), "s", 5.4, add(turn(0), body(-0.04, 0, chest=-2, head=-5), look(3)), "s"))
    # from behind: her hand settles on his right shoulder; the shoulder drops a little, he leans his head to it
    alone = add(stand, body(0.04, 0, chest=8, head=14))
    held = add(alone, body(0.05, 0, chest=1, head=-4, tilt=-4), {"Head": (0, -13, -8)}, look(13))
    c["FilmTouch"] = Clip(4.6, key(0, alone, 1.5, alone, "s", 1.75, add(alone, body(0.07, 0, chest=3, tilt=-3)), "out", 2.9, held, "s", 4.6, add(held, body(-0.02, 0, chest=-1)), "s"))
    # from behind: looks up the stair, breathes in, takes the sword firmer
    c["FilmFaces"] = Clip(5.0, key(0, add(stand, body(0, 0, chest=5, head=6)), 1.0, add(stand, body(0, 0, chest=2, head=0)), "s", 2.4, add(stand, body(-0.05, 0, chest=-3, head=-13), look(2)), "s", 3.4, add(stand, body(-0.08, 0, chest=-6, head=-14), look(2)), "s",
                                   4.0, add(stand, body(0.1, 0, chest=0, head=-10, twist=-8), armed("R", 1.9, -0.7, 5.5, (0.5, -0.8, -0.5), (1, 0.6, -0.2))), "s", 5.0, add(stand, body(0.1, 0, chest=0, head=-10, twist=-8), armed("R", 1.9, -0.72, 5.5, (0.5, -0.8, -0.5), (1, 0.6, -0.2))), "s"), beat=wind(0.7, 3.4))
    # the cloth comes off: the sword goes up, comes round in one swing and stays on us
    feet_ = add(ft("L", 0.5, -0.7, 0, 14), ft("R", 0.45, 0.6, 12, 16))
    up_ = add(body(0.1, 0, lean=-3, chest=-8, head=4, twist=-14), feet_, armed("R", 1.5, -0.3, 9.4, (-0.5, -0.1, 0.85), (1, 0.3, 0.2)), hand("L", 2.3, -0.7, 6.2, (1, 0.7, -0.2)), palm(0.7, "L"), look(3))
    aims = add(body(0.42, 0.25, lean=4, chest=8, head=-4, twist=26), feet_, armed("R", 0.85, -2.2, 6.75, (0.78, -0.62, -0.5), (1, 0.2, -0.5)), hand("L", 1.9, 0.5, 5.4, (1, 0.7, -0.2)), look(1, brows=5))
    c["FilmDraw"] = Clip(5.0, key(0, add(stand, feet_, armed("R", 1.3, -1.5, 5.4, (-0.6, -0.5, 0.65), (1, 0.6, -0.2))), 0.5, add(stand, feet_, body(0.12, 0, chest=3), armed("R", 1.1, -1.6, 5.3, (-0.7, -0.4, 0.6), (1, 0.6, -0.2))), "s", 1.15, up_, "s", 1.4, add(up_, body(-0.05, 0, chest=-3)), "out",
                                  1.62, aims, "hit", 1.8, add(aims, body(0.1, 0.05, chest=3)), "out", 2.4, aims, "s", 3.6, add(aims, body(-0.04, 0, chest=-2)), "s", 5.0, aims, "s"), beat=lambda t: wind(1.0 + 1.2 * max(0.0, 1 - abs(t - 1.9) / 1.1), 5.0, 14 if t > 1.5 else 8)(t))
    # small before the mist: the sword hangs, he breathes; then he winds up for the cut
    quiet = add(stand, body(0.06, 0, chest=0, head=-6), armed("R", 1.95, -0.5, 5.05, (0.6, -0.35, -0.75), (1, 0.6, -0.2)), look(4))
    coil = add(body(0.8, 0.1, lean=14, chest=14, head=-18, twist=44), ft("L", 0.6, 0.5, 14, 24), ft("R", 0.5, -1.3, 0, 6), armed("R", -0.7, -1.35, 5.5, (-0.75, 0.62, 0.1), (0.4, -1, 0.1)), hand("L", 1.4, 0.1, 5.1, (1, 0.9, -0.1)), look(0, brows=6))
    c["FilmStands"] = Clip(6.0, key(0, quiet, 1.4, add(quiet, body(-0.05, 0, chest=-2)), "s", 2.8, quiet, "s", 4.0, add(quiet, body(-0.06, 0, chest=-3, head=-3), look(12)), "s", 4.6, add(quiet, look(12)), "s", 5.3, coil, "s", 6.0, add(coil, body(0.06, 0, chest=2)), "s"), beat=wind(1.0, 4.4, 10))
    # one level cut, seen from his right side: the arm stops straight ahead of him
    cut = add(body(0.9, 0.7, lean=9, chest=-1, head=-4, twist=-26), ft("L", 0.5, 1.5, 26, 20), ft("R", 0.4, -1.6, 0, 0), armed("R", 0.85, -2.5, 6.35, (0.02, -1, 0.0), (1, 0, -0.6)), hand("L", 1.9, 1.3, 5.9, (1, 0.7, 0.1)), look(1, brows=5))
    c["FilmCut"] = Clip(5.0, key(0, coil, 0.42, add(coil, body(0.08, -0.1, chest=3, twist=6)), "s", 0.56, cut, "hit", 0.75, add(cut, body(0.05, 0.08, chest=2)), "out", 3.0, add(cut, body(-0.02, 0, chest=0)), "s", 3.7, add(cut, body(0.0, 0, chest=3, head=4), look(9)), "s", 5.0, add(cut, body(0.0, 0, chest=3, head=4), look(9)), "s"),
                         beat=lambda t: wind(0.9, 1.4, 26)(t))
    # his left palm goes out, and the light leaves it
    pulls = facing(add(body(0.5, -0.2, lean=2, chest=2, head=-6, twist=-30), feet_, hand("L", 1.6, 0.4, 6.5, (1, 0.8, -0.2)), palm(0.6, "L"), armed("R", 1.9, -0.5, 5.2, (0.6, 0.1, -0.8)), look(0)), "L", (0, -0.7, 0.7), (-0.2, -1, 0))
    casts = facing(add(body(0.7, 0.5, lean=10, chest=8, head=-14, twist=-24), ft("L", 0.5, -1.2, 0, 8), ft("R", 0.5, 1.2, 20, 20), hand("L", 0.55, -2.75, 7.2, (1, 0.2, -0.5)), palm(1, "L"), armed("R", 2.1, 0.5, 5.3, (0.6, 0.6, -0.6)), look(0, brows=4)), "L", (0.1, -0.35, 1), (0, -1, -0.2))
    c["FilmCast"] = Clip(5.2, key(0, pulls, 0.6, add(pulls, body(0.08, -0.1, chest=-2)), "s", 0.8, casts, "hit", 1.0, add(casts, body(0.03, -0.12, chest=-3)), "out", 3.6, casts, "s", 5.2, add(casts, body(-0.1, -0.1, chest=-3, head=-4)), "s"), shake=(0.8, 4.0, 0.7), beat=wind(2.0, 9.0, 30))
    # the gift, in profile: his hands come up under it, he looks at it, then up at her, and smiles
    waits = add(body(0.05, 0, lean=2, chest=4, head=8), ft("L", 0.1, -0.2, 0, 8), ft("R", 0.1, 0.2, 0, 8), hand("L", 1.55, -0.7, 5.2), look(5))
    waits = add(waits, free(1.55, -0.7, 5.2, (0, -0.3, -1), (1, 0, 0)))
    open_ = lambda y, z, dz=0.0: facing(add(hand("L", 0.75, y, z, (1, 0.7, -0.6)), palm(0.72)), "L", (-0.25, -1, 0.1 + dz), (-0.15, 0.1, 1))
    offers = lambda y, z: add(body(0.06, 0.1, lean=4, chest=8, head=6), ft("L", 0.1, -0.2, 0, 8), ft("R", 0.1, 0.2, 0, 8), {k: v for k, v in open_(y, z).items()}, free(0.75, y, z, (0.25, -1, 0.1), (0.15, 0.1, 1), (1, 0.7, -0.6)))
    has = add(offers(-2.0, 6.0), look(5, smile=5))
    c["FilmGift"] = Clip(8.0, key(0, waits, 0.9, waits, "s", 1.9, add(offers(-1.8, 5.8), look(2)), "s", 3.0, has, "s", 4.0, add(has, look(1, smile=6), body(0, 0, head=2)), "s", 4.7, add(has, body(-0.03, 0, chest=-3, head=-17), look(-3, smile=4)), "s", 5.6, add(has, body(-0.03, 0, chest=-3, head=-17), look(-3, smile=9, brows=-4)), "s",
                                  6.5, add(has, body(0.02, 0, chest=0, head=-4), look(6, smile=10, brows=-3)), "s", 8.0, add(has, body(0.0, 0, chest=1, head=-3), look(6, smile=10, brows=-3)), "s"), beat=wind(0.5, 2.6, 4))
    return c


def facing(pose, s, fingers, inside):
    """The hand turned so its fingers and its inside point there; x counts to his left."""
    global PALM_L
    PALM_L = (-side(s), 0, 0)
    return aimed(pose, fingers, inside, s)
