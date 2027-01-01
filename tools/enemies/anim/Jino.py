"""Jino: so far only his film clips (Play/DropFilms/S03, storyboard _heroes/Jino_film.png); fight clips come when he becomes a boss (_heroes/Jino_poses.png).
His daggers hang on the bones Dagger_L / Dagger_R behind the belt. Shoulder (1.0, 0, 8.0), arm 2.6 long; hips 5.8 high. His walk already has the hands in the pockets."""
BLEND = "RB18_Jino/RB18_Jino.blend"
STEM, ANKLE, TOE = "../heroes/jino", 0.75, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def palm(q=1.0, sides="LR", spread=1.0):
    """The fist opens: q = 1 straight fingers, 0 closed, below 0 clenched harder."""
    out = {}
    for s in sides:
        k = side(s)
        out.update({f"Fingers_{s}": (0, -69.5 * q * k, 0), f"FingersB_{s}": (0, -100 * q * k, 0), f"Thumb_{s}": (-24 * q * spread, -34 * q * k, 0)})
    return out


def look(lids=2, eyes=0, smile=0, brows=0):
    """lids: -6 wide open, 2 calm, 12 shut; smile in degrees at the corners of the mouth."""
    return {"Lids": (lids, 0, 0), "Eyes": (0, 0, eyes), "Brows": (brows, 0, 0), "Mouth_L": (0, -smile, 0), "Mouth_R": (0, smile, 0)}


def facing(pose, s, fingers, inside):
    """The hand turned so its fingers and its inside point there; x counts to his left."""
    global PALM_L
    PALM_L = (-side(s), 0, 0)
    return aimed(pose, fingers, inside, s)


def wind(k=1.0, speed=4.0, back=8.0):
    """The coat, the fringe and the feathers in the wind; back = how far it blows behind him."""
    def at(t):
        a = speed * t
        out = {"Tail": (back + 5 * k * math.sin(a), 5 * k * math.sin(0.7 * a), 0), "TailB": (back + 9 * k * math.sin(a - 0.9), 7 * k * math.sin(0.7 * a - 0.8), 0),
               "Fringe": (3 * k * math.sin(1.1 * a), 4 * k * math.sin(0.8 * a), 0), "Cape": (4 * k * math.sin(a - 0.5), 4 * k * math.sin(0.9 * a), 0)}
        for n in "LR":
            s = side(n)
            out[f"Coat_{n}"] = (0.6 * back + 5 * k * math.sin(a - 0.3 * s), -s * (3 + 3 * k * math.sin(0.8 * a)), 0)
            out[f"CoatB_{n}"] = (0.8 * back + 8 * k * math.sin(a - 1.1 - 0.3 * s), -s * 4 * k * math.sin(0.8 * a - 0.8), 0)
        return out
    return at


POCKETS = {"hand_L": (-0.56, 0.16, 0.2), "hand_R": (0.56, 0.16, 0.2), "Hand_L": (14, 26, 0), "Hand_R": (14, -26, 0)}  # as in his walk
LEFT = {k: v for k, v in POCKETS.items() if k.endswith("_L")}


def CLIPS():
    c = {}
    feet_ = add(ft("L", 0.1, -0.15, 0, 8), ft("R", 0.14, 0.2, 0, 10))
    easy = add(body(0.05, 0, lean=0, chest=0, head=3), feet_, look())
    pockets = add(easy, POCKETS)
    # it is done: he stands behind the giant, arms a little away from him; he breathes out and the hands go back to the pockets
    after = add(body(0.16, 0.05, lean=3, chest=6, head=4), ft("L", 0.12, -0.7, 0, 8), ft("R", 0.14, 0.75, 14, 12), hand("L", 2.3, -0.1, 5.75, (1, 0.8, -0.2)), hand("R", 2.3, -0.1, 5.75, (1, 0.8, -0.2)), palm(0.35), look(4))
    c["FilmDone"] = Clip(5.0, key(0, after, 1.3, add(after, body(-0.02, 0, chest=-1)), "s", 2.0, add(easy, hand("L", 2.0, -0.35, 5.5), hand("R", 2.0, -0.35, 5.5), palm(0.25), look(12)), "s", 2.7, add(pockets, look(12)), "s", 3.4, add(pockets, body(-0.03, 0, chest=-3, head=-2), look(4)), "s", 5.0, add(pockets, body(0, 0, head=0), look(3)), "s"),
                          beat=lambda t: wind(0.9, 3.4, 6 + 16 * max(0.0, 1 - t / 1.2) + 14 * max(0.0, 1 - abs(t - 3.2) / 0.7))(t))
    # the order: his right hand comes up over the field, palm down, and closes a little, as if it pulled at threads
    calm = add(body(0.05, 0, lean=0, chest=-2, head=-2, twist=6), feet_, hand("R", 1.7, -0.6, 5.7), LEFT, look(3))
    over = facing(add(body(0.1, 0.1, lean=3, chest=2, head=-5, twist=16), feet_, hand("R", 1.15, -2.45, 7.5, (1, 0.3, -0.5)), palm(0.78, "R", 1.2), LEFT, look(1, brows=2)), "R", (0.05, -1, -0.45), (0, 0.4, -1))
    pull = facing(add(body(0.08, 0.06, lean=2, chest=-1, head=-7, twist=14), feet_, hand("R", 1.15, -2.35, 8.0, (1, 0.3, -0.5)), palm(0.45, "R", 1.2), LEFT, look(-3, brows=4)), "R", (0.05, -1, -0.1), (0, 0.4, -1))
    c["FilmOrders"] = Clip(5.0, key(0, calm, 0.5, calm, "s", 1.4, over, "s", 2.3, add(over, body(-0.02, 0, chest=-1), look(0)), "s", 3.0, add(over, palm(0.16, "R")), "s", 3.7, pull, "s", 5.0, add(pull, body(-0.02, 0, chest=-1)), "s"), beat=wind(0.9, 3.6, 12))
    # before the kneeling giant: hands in the pockets, he looks up at it, then on
    c["FilmLord"] = Clip(6.0, key(0, add(pockets, body(0, 0, head=-10)), 1.6, add(pockets, body(-0.03, 0, chest=-2, head=-16)), "s", 2.8, add(pockets, body(-0.03, 0, chest=-2, head=-15)), "s", 4.0, add(pockets, body(0, 0, chest=0, head=3)), "s", 6.0, add(pockets, body(-0.02, 0, chest=-1, head=2)), "s"), beat=wind(1.0, 3.2, 12))
    # the gift: the open hand comes up in front of him, the die hangs over it; he watches it, then looks at us from the side and nearly smiles
    waits = add(body(0.05, 0, lean=0, chest=2, head=8, twist=10), feet_, hand("R", 1.9, -0.7, 5.6), palm(0.3, "R"), LEFT, look(5))
    opens = facing(add(body(0.06, 0.05, lean=1, chest=0, head=5, twist=18), feet_, hand("R", 1.75, -1.95, 7.05, (1, 0.5, -0.7)), palm(0.8, "R", 1.3), LEFT, look(4)), "R", (-0.25, -1, 0.3), (0.05, 0.25, 1))
    turn_ = lambda y, z: {"Head": (y, z, 0)}
    c["FilmGift"] = Clip(9.0, key(0, waits, 0.8, waits, "s", 1.9, opens, "s", 3.4, add(opens, body(-0.02, 0, chest=-1), look(3)), "s", 4.3, add(opens, {"Head": (-2, -4, 16)}, look(5, eyes=-3, smile=3)), "s", 5.4, add(opens, {"Head": (-3, -5, 18)}, look(-2, eyes=-4, smile=10, brows=-2)), "s", 9.0, add(opens, body(-0.02, 0, chest=-1), {"Head": (-3, -5, 18)}, look(-1, eyes=-4, smile=12, brows=-2)), "s"),
                          beat=wind(1.0, 3.2, 10))
    return c
