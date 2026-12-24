"""W3F1 Lucky Cat: a bouncing scamper with the left paw up, beckoning like the shop statue. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 24


def walk(p):
    a = math.tau * p
    pose = feet(p, 2.8, 0.24, 0.75, 0.35, 0.85, push=44, narrow=0.35)
    hop = abs(math.sin(a - 0.55))  # both feet are off the ground twice a cycle
    pose["hips"] = (0.12 * math.sin(a), -0.1, 0.62 * hop - 0.12)
    pose["Hips"] = (9, 5 * math.sin(a), 9 * math.cos(a))
    pose["Chest"] = (3, -4 * math.sin(a), -16 * math.cos(a))
    pose["Head"] = (-9 + 4 * math.cos(2 * a), 6 * math.sin(a + 0.6), 7 * math.cos(a))
    pose["Arm_L"] = (-18 + 24 * math.sin(2 * a), -98, 0)  # the beckoning paw
    pose["Arm_R"] = (-46 * math.cos(a), 10, 0)
    for i, b in enumerate("ABC"):
        pose["Tail" + b] = (8 * math.sin(2 * a - i), 0, 15 * math.sin(a - 0.8 * i))
    for s in "LR":
        pose["Ear_" + s] = (12 * math.sin(2 * a - 0.9), 0, 0)
    pose["Medal"] = (-7 + 8 * math.sin(2 * a + 0.8), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, "LuckyCat", walk, WALK_FRAMES, LEGS)
