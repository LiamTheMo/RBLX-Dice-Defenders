"""W3E3 Lantern Wraith: glides, bobbing and swaying, claws drifting, the tail whipping behind. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = {"hips": (0.22 * math.sin(a), 0, 0.5 + 0.28 * math.sin(2 * a)), "Hips": (9, 5 * math.sin(a), 6 * math.cos(a)),
            "Chest": (5 + 2 * math.sin(2 * a), -4 * math.sin(a), -8 * math.cos(a)), "Head": (-9 - 2 * math.sin(2 * a), 5 * math.sin(a - 0.5), 5 * math.cos(a)),
            "Skirt": (7 + 5 * math.sin(2 * a - 1.0), 5 * math.sin(a - 0.8), 0)}
    for i in (1, 2, 3):  # a wave running down to the tip
        pose[f"Tail{i}"] = (9 + 7 * math.sin(2 * a - 0.9 * i), (7 + 5 * i) * math.sin(a - 0.9 * i), 0)
    for s, k in (("L", 1), ("R", -1)):
        q = a + (0 if k > 0 else 2.2)
        pose["hand_" + s] = (k * (0.1 + 0.22 * math.sin(q)), -0.95 + 0.35 * math.cos(q), 0.85 + 0.35 * math.sin(2 * a - 0.7 + k * 0.5))
        pose["Hand_" + s] = (-34 + 14 * math.sin(q - 0.8), k * -8, k * 10)
        pose["pole_Hand_" + s] = (0.5 * k, 0.6, 0)
    return pose


def animate(rig):
    return cycle(rig, "LanternWraith", walk, WALK_FRAMES, ARMS, {"HairL": ("Head", 0.1, 1.5), "HairR": ("Head", 0.13, 1.5), "Tags": ("Hips", 0.12, 2.0), "Hat": ("Head", 0.05, 0.5)})
