"""W3N1 Grinning Clerk: a heavy office shuffle, shoulders rocking, the grin tipping from side to side. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = feet(p, 3.4, 0.42, 0.5, 0.8, 1.7, strike=-12, push=30, narrow=0.25, ahead=0.05)
    pose["hips"] = (0.22 * math.sin(a), 0, 0.12 * math.cos(2 * a - 2.4) - 0.24)
    pose["Hips"] = (3, 5 * math.sin(a), 9 * math.cos(a))
    pose["Chest"] = (3, -8 * math.sin(a), -17 * math.cos(a))
    pose["Head"] = (-2 + 3 * math.cos(2 * a), 11 * math.sin(a - 0.5), 7 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        c = k * math.cos(a - 0.3)
        pose["hand_" + s] = (0.1 * k, 0.1 + 1.25 * c, 0.2 + 0.3 * abs(c))
    return pose


def animate(rig):
    return cycle(rig, "GrinningClerk", walk, WALK_FRAMES, {**LEGS, **ARMS}, {"Quiff": ("Head", 0.07, 0.8), "TieA": ("Chest", 0.1, 0.9), "TieB": ("Chest", 0.18, 1.1)}, follow=("Hand_L", "Hand_R"))
