"""The shield guards of Jino's shadow army in his film (Play/DropFilms/S03): they come up out of the ground, stand, and kneel behind their shields."""
BLEND = "RB21_ShadeGuard/RB21_ShadeGuard.blend"
STEM, ANKLE, TOE = "../heroes/shade_guard", 0.86, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def CLIPS():
    c = {}
    feet_ = add(ft("L", 0.05, -0.1, 0, 10), ft("R", 0.05, 0.15, 0, 12))
    tall = add(body(0.05, 0, lean=0, chest=0, head=2), feet_, hand("L", 2.72, -0.5, 4.6), hand("R", 2.75, -0.35, 4.4))
    bowed = add(body(0.7, 0.1, lean=14, chest=30, head=26), feet_, hand("L", 2.6, -1.2, 4.2), hand("R", 2.4, -1.4, 3.4))
    c["FilmRises"] = Clip(3.4, key(0, bowed, 0.5, bowed, "s", 1.7, add(tall, body(0, 0, chest=6, head=14)), "s", 2.3, add(tall, body(-0.05, 0, chest=-3, head=-4)), "s", 3.4, tall, "s"))
    knee = add(body(2.2, 0.15, lean=8, chest=16, head=26), ft("L", 0.25, -1.5, 0, 8), ft("R", 0.15, 1.4, 64, 4), hand("L", 3.25, -0.7, 3.75, (1, 0.25, 0.4)), hand("R", 1.9, -2.0, 1.9, (1, 0.5, -0.2)))
    c["FilmKneels"] = Clip(3.0, key(0, tall, 0.5, tall, "s", 1.3, add(knee, body(-0.8, 0, chest=-8, head=-10)), "s", 1.65, knee, "in", 1.8, add(knee, body(0.08, 0, chest=3)), "out", 2.3, knee, "s", 3.0, knee, "s"))
    return c
