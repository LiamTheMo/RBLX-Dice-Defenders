"""W3F3 Signal Skitter: a hunched, long-legged lope with dangling claws; the sign wags on its thin neck. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 26


def walk(p):
    a = math.tau * p
    pose = feet(p, 3.5, 0.27, 0.95, 0.95, 1.5, strike=-10, push=42, narrow=0.35, ahead=0.1)
    pose["hips"] = (0.1 * math.sin(a), 0, 0.34 * abs(math.sin(a - 0.6)) - 0.22)
    pose["Hips"] = (7, 4 * math.sin(a), 11 * math.cos(a))
    pose["Chest"] = (5 + 4 * math.cos(2 * a), -3 * math.sin(a), -22 * math.cos(a))
    pose["Neck"] = (-8 + 6 * math.cos(2 * a - 0.8), 0, 8 * math.cos(a))
    pose["Head"] = (-4 + 7 * math.cos(2 * a - 1.4), 13 * math.sin(a - 0.5), 5 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        c = k * math.cos(a - 0.35)
        pose["hand_" + s] = (0.2 * k, 0.35 + 1.35 * c, 0.25 + 0.45 * abs(c))
        pose["Fingers_" + s] = (12 * k * math.sin(a), 0, 0)
    pose["ScarfA"] = (0, 10 * math.sin(2 * a), 42)
    pose["ScarfB"] = (0, 16 * math.sin(2 * a - 1.1), 10)
    return pose


def animate(rig):
    return cycle(rig, "SignalSkitter", walk, WALK_FRAMES, {**LEGS, **ARMS}, follow=("Hand_L", "Hand_R"))
