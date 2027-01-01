"""The antlered giant of Jino's film (Play/DropFilms/S03): it raises its mace on him in iron, later it comes back as a shade and kneels.
The mace is part of the figure and stands up out of his right fist (AIMS). Shoulder (2.35, 0, 7.3), right arm 3.2 long, left 3.8; hips 5.1 high."""
BLEND = "RB22_ShadeGiant/RB22_ShadeGiant.blend"
STEM, ANKLE, TOE = "../heroes/shade_giant", 0.98, 1.9
AIMS = {"Hand_R": Vector((0, 0, 1))}
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def CLIPS():
    c = {}
    feet_ = add(ft("L", 0.5, -0.7, 0, 12), ft("R", 0.5, 0.7, 0, 14))
    breath = lambda t: {"Chest": (1.6 * math.sin(2.2 * t), 0, 0), "Head": (-1.2 * math.sin(2.2 * t - 0.6), 0, 0)}
    looms = add(body(0.3, 0.1, lean=3, chest=8, head=12, twist=-12), feet_, armed("R", 4.5, -0.3, 9.1, (0.2, -0.1, 1), (1, 0.6, -0.4)), hand("L", 4.7, -1.1, 4.9, (1, 0.6, 0.2)))
    back = add(looms, body(-0.05, -0.2, lean=-3, chest=-8, twist=-10), armed("R", 4.2, 0.5, 9.7, (-0.1, 0.55, 0.9), (1, 0.6, -0.4)))
    down = add(body(1.1, 0.7, lean=16, chest=24, head=-10, twist=22), feet_, armed("R", 1.2, -3.4, 4.9, (-0.1, -1, -0.45), (1, 0.4, 0.2)), hand("L", 4.6, 0.6, 5.2, (1, 0.6, 0.2)))
    c["FilmLooms"] = Clip(6.0, key(0, looms, 2.2, add(looms, body(-0.08, 0, chest=-3)), "s", 3.4, looms, "s", 4.2, back, "s", 4.7, add(back, body(0, 0, chest=-3)), "s", 4.95, down, "hit", 5.1, add(down, body(0.12, 0, chest=3)), "out", 6.0, down, "s"), beat=breath)
    # comes up out of the ground bowed (the film lifts it), straightens, looks down at him and goes on one knee, the left fist on the floor
    bowed = add(body(0.9, 0.2, lean=16, chest=30, head=20), feet_, armed("R", 4.1, -1.3, 4.6, (0.1, -0.3, 1)), hand("L", 3.7, -1.5, 3.2))
    tall = add(body(0.05, 0, lean=0, chest=-2, head=10), feet_, armed("R", 4.35, -0.9, 5.7, (0.05, 0, 1)), hand("L", 3.95, -0.4, 4.1))
    going = add(body(1.4, 0.2, lean=8, chest=12, head=14), ft("L", 0.5, -1.7, 0, 10), ft("R", 0.4, 1.3, 40, 8), armed("R", 4.3, -1.2, 4.6, (0.05, 0, 1)), hand("L", 3.7, -1.6, 3.2))
    knee = add(body(2.35, 0.3, lean=14, chest=26, head=18), ft("L", 0.5, -2.2, 0, 10), ft("R", 0.3, 1.5, 62, 4), armed("R", 4.2, -1.5, 3.45, (0.05, 0, 1)), hand("L", 2.7, -2.9, 1.75, (1, 0.4, 0.2)))
    c["FilmKneels"] = Clip(7.0, key(0, bowed, 0.5, bowed, "s", 1.9, tall, "s", 2.7, add(tall, body(-0.05, 0, chest=-2)), "s", 3.4, going, "s", 3.95, knee, "in", 4.12, add(knee, body(0.12, 0, chest=4)), "out", 4.8, knee, "s", 7.0, add(knee, body(-0.04, 0, chest=-1, head=4)), "s"), beat=breath)
    return c
