"""W3N2 Maze Invader: a broad stomp, fists swinging wide, jaw chattering, dishes wobbling. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = feet(p, 3.4, 0.42, 0.62, 0.75, 1.4, strike=-10, push=32, narrow=0.2, ahead=0.05)
    pose["hips"] = (0.2 * math.sin(a), 0, 0.14 * math.cos(2 * a - 2.4) - 0.3)
    pose["Hips"] = (4, 5 * math.sin(a), 10 * math.cos(a))
    pose["Chest"] = (6, -7 * math.sin(a), -24 * math.cos(a))
    pose["Head"] = (-6 + 3 * math.cos(2 * a), 4 * math.sin(a), 13 * math.cos(a))
    pose["Jaw"] = (6 + 7 * math.sin(4 * a), 0, 0)
    for s, k in (("L", 1), ("R", -1)):
        c = k * math.cos(a - 0.3)
        pose["hand_" + s] = (0.35 * k, 0.1 + 1.5 * c, 0.3 + 0.35 * abs(c))
    return pose


def animate(rig):
    return cycle(rig, "MazeInvader", walk, WALK_FRAMES, {**LEGS, **ARMS}, {"Ant_L": ("Head", 0.1, 1.6), "Ant_R": ("Head", 0.13, 1.6)}, follow=("Hand_L", "Hand_R"))
