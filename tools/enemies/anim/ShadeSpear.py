"""The spearmen of Jino's shadow army in his film (Play/DropFilms/S03): they come up out of the ground, stand, and kneel. The spear stands on the floor in the right fist."""
BLEND = "RB20_ShadeSpear/RB20_ShadeSpear.blend"
STEM, ANKLE, TOE = "../heroes/shade_spear", 0.8, 1.2
AIMS = {"Hand_R": Vector((0, 0, 1))}
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def CLIPS():
    c = {}
    feet_ = add(ft("L", 0.05, -0.1, 0, 10), ft("R", 0.05, 0.15, 0, 12))
    tall = add(body(0.05, 0, lean=0, chest=0, head=2), feet_, armed("R", 2.25, -0.62, 5.55, (0, 0, 1)), hand("L", 2.12, -0.25, 4.6))
    bowed = add(body(0.7, 0.1, lean=14, chest=34, head=26), feet_, armed("R", 2.1, -1.2, 5.3, (0.05, -0.1, 1)), hand("L", 1.8, -1.2, 3.7))
    c["FilmRises"] = Clip(3.4, key(0, bowed, 0.5, bowed, "s", 1.7, add(tall, body(0, 0, chest=6, head=14)), "s", 2.3, add(tall, body(-0.05, 0, chest=-3, head=-4)), "s", 3.4, tall, "s"))
    knee = add(body(2.35, 0.15, lean=8, chest=16, head=26), ft("L", 0.2, -1.5, 0, 8), ft("R", 0.1, 1.3, 64, 4), armed("R", 2.2, -1.0, 5.55, (0, 0, 1)), hand("L", 0.75, -1.75, 3.1, (1, 0.5, -0.4)))
    c["FilmKneels"] = Clip(3.0, key(0, tall, 0.5, tall, "s", 1.3, add(knee, body(-0.8, 0, chest=-8, head=-10)), "s", 1.65, knee, "in", 1.8, add(knee, body(0.08, 0, chest=3)), "out", 2.3, knee, "s", 3.0, knee, "s"))
    return c
