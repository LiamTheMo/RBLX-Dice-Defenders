"""W3E2 Satellite Maw: a wide ape-like lumber, big claws swinging, the small pair twitching, the dish bobbing. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = feet(p, 2.2, 0.57, 0.5, 0.75, 1.8, strike=-12, push=24, narrow=0.2, ahead=0.05)
    drop = 0.15 * math.cos(2 * a - 1.4)
    pose["hips"] = (0.34 * math.sin(a), 0, drop - 0.24)
    pose["Hips"] = (3, -6 * math.sin(a), 12 * math.cos(a))
    pose["Chest"] = (8 + 3 * math.cos(2 * a - 0.9), -2 * math.sin(a), -20 * math.cos(a))
    pose["Head"] = (-7 - 3 * math.cos(2 * a - 1.4), 5 * math.sin(a), 9 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        sw = k * math.cos(a)
        pose["hand_" + s] = (0.15 * k, 1.15 * sw - 0.45, 0.4 * sw * sw + drop)
        pose["LowArm_" + s] = (-10 + 12 * math.sin(2 * a + k), 0, k * 6 * math.sin(2 * a))
    return pose


def animate(rig):
    return cycle(rig, "SatelliteMaw", walk, WALK_FRAMES, {**LEGS, **ARMS}, {"Dish": ("Head", 0.08, 1.2)}, follow=("Hand_L", "Hand_R"))
