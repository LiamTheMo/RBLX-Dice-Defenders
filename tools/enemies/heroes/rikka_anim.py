"""RB19 Rikka: she drifts forward, the smoke swings under her like a bell, the hands open and close slowly. exec() after moves.py."""
WALK_FRAMES = 60
LOOSE = {"Veil": ("Head", 0.1, 0.8)}
for _s in "LR":
    LOOSE.update({f"R{k}_{_s}": ("Head" if k < 3 else "Chest", 0.12 + 0.03 * k, 1.0) for k in (1, 2, 3)})


def walk(p):
    a = tau * p
    pose = {"hips": (0.12 * sin(a), 0, 0.28 + 0.2 * sin(a - 0.6)), "Hips": (5 + 2 * cos(a), 0, 3 * sin(a)), "Chest": (3 + 2 * sin(a), 0, -2 * sin(a)), "Head": (-6 - 2 * sin(a - 0.5), 3 * sin(a - 0.8), 0)}
    for i in range(4):  # a wave runs down the smoke
        pose[f"Tail{i + 1}"] = (4 + 5 * sin(a - 0.8 * i), 6 * sin(a - 0.9 * i - 0.6), 0)
    for s, k in (("L", 1), ("R", -1)):
        b = a + (0.5 if k > 0 else -0.3)
        pose["UpperArm_" + s] = (-6 + 5 * sin(b), k * (-5 - 4 * sin(b)), 0)
        pose["Forearm_" + s] = (-9 + 6 * sin(b - 0.7), 0, 0)
        pose["Hand_" + s] = (7 * sin(b - 1.4), k * 3 * sin(b), 0)
        for i, d in enumerate(("Thumb", "F3", "F2", "F1")):  # the fingers follow one after the other
            w = sin(b - 1.0 - 0.35 * i)
            pose[f"{d}_{s}"] = (-5 * w, k * (2 if d != "Thumb" else -4) * w, 0)
            pose[f"{d}B_{s}"] = (-9 * w - 3, 0, 0)
        for i in (1, 2, 3):
            pose[f"R{i}_{s}"] = (6 * sin(a - i), 0, k * 7 * sin(a - i - 0.5))
            pose[f"R{i}B_{s}"] = (10 * sin(a - i - 1.1), 0, k * 12 * sin(a - i - 1.6))
        pose["Curl_" + s] = (8 * sin(a - 2.4 + k), 0, k * 12 * sin(a - 2.8))
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, {}, LOOSE)
