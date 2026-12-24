"""W3E1 Fare Collector: a heavy stomp, the whole hull rocking from leg to leg, barrier arms swinging. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = feet(p, 2.0, 0.56, 0.42, 1.2, 1.85, strike=-7, push=15, narrow=0.12, ahead=0.05)
    drop = 0.13 * math.cos(2 * a - 1.2)  # lands hard just after each step
    pose["hips"] = (0.3 * math.sin(a), 0, drop - 0.24)
    pose["Hips"] = (2, -5 * math.sin(a), 11 * math.cos(a))
    pose["Chest"] = (3 + 2 * math.cos(2 * a - 0.8), -3 * math.sin(a), -17 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        sw = k * math.cos(a)  # +1 = this foot is ahead, so this arm is behind
        pose["hand_" + s] = (0.12 * k, 0.85 * sw - 0.15, 0.3 * sw * sw + drop * 1.6)
    return pose


def animate(rig):
    return cycle(rig, "FareCollector", walk, WALK_FRAMES, {**LEGS, **ARMS}, follow=("Hand_L", "Hand_R"))
