"""W4F3 Pocket Hex: a worried flutter; wings blur, fists shake, the head turns left and right. exec() after moves.py."""
WALK_FRAMES = 24


def walk(p):
    a = tau * p
    pose = {"hips": (0.25 * sin(a), 0, 0.8 + 0.4 * sin(2 * a - 1.0)), "Hips": (12, 5 * sin(a), 4 * cos(a)), "Chest": (-4, 0, 0), "Head": (-6 + 4 * cos(2 * a), 5 * sin(a - 0.6), 14 * sin(a))}
    for s, k in (("L", 1), ("R", -1)):
        pose["Wing_" + s] = (0, k * (4 + 32 * sin(6 * a)), k * 12 * cos(6 * a))
        pose["Arm_" + s] = (5 * sin(6 * a + k), k * 4 * sin(6 * a), 0)
        pose["Foot_" + s] = (14 + 12 * sin(2 * a + 1.2 * k), 0, 0)
    pose["AntA"], pose["AntB"] = (0, 6 * sin(2 * a - 0.8), 0), (0, 12 * sin(2 * a - 1.6), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, {}, {"AntA": ("Head", 0.06, 0.6), "AntB": ("Head", 0.12, 0.8)})
