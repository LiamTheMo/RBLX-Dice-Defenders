"""W3F2 Cone Sprite: a low, knees-out scuttle; the big head nods and the hat whips after it. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 24


def walk(p):
    a = math.tau * p
    pose = feet(p, 2.8, 0.25, 0.55, 0.5, 1.2, push=40, narrow=0.2, ahead=0.05)
    pose["hips"] = (0.16 * math.sin(a), 0, 0.3 * abs(math.sin(a - 0.6)) - 0.08)
    pose["Hips"] = (6, 5 * math.sin(a), 14 * math.cos(a))
    pose["Chest"] = (4, -3 * math.sin(a), -26 * math.cos(a))
    pose["Head"] = (-6 + 6 * math.cos(2 * a - 0.4), 9 * math.sin(a - 0.5), 12 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        c = k * math.cos(a - 0.2)
        pose["hand_" + s] = (0.1 * k, -0.25 + 0.95 * c, 0.35 + 0.3 * abs(c))
        pose["Hand_" + s] = (-25 * c, 0, 0)
    return pose


def animate(rig):
    return cycle(rig, "ConeSprite", walk, WALK_FRAMES, {**LEGS, **ARMS}, {"HatA": ("Head", 0.07, 0.7), "HatB": ("Head", 0.13, 1.0)}, follow=("Hand_L", "Hand_R"))
