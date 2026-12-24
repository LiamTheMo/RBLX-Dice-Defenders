"""W4F2 Stalkling: a quick bouncing scuttle; the eye stalks whip after the body. exec() after moves.py."""
WALK_FRAMES = 20


def walk(p):
    a = tau * p
    pose = feet(p, 2.4, 0.36, 0.55, 0.45, 1.0, push=34, narrow=0.25)
    pose.update({"hips": (0.2 * sin(a), 0, 0.35 * abs(sin(a - 0.5)) - 0.08), "Hips": (7, 8 * sin(a), 9 * cos(a)), "Chest": (2, -4 * sin(a), -5 * cos(a)), "Tail": (0, 0, 22 * sin(a - 0.6))})
    for s, k in (("L", 1), ("R", -1)):
        c = k * cos(a)
        pose["UpperArm_" + s] = (-26 * c, k * -10, 0)
        pose["Forearm_" + s] = (-22 - 14 * c, 0, 0)
    pose["StalkA_L"], pose["StalkB_L"] = (4 * cos(2 * a - 0.8), -5 * sin(a - 0.6), 0), (9 * cos(2 * a - 1.6), -10 * sin(a - 1.2), 0)
    pose["StalkA_R"], pose["StalkB_R"] = (5 * cos(2 * a - 1.2), -6 * sin(a - 0.9), 0), (10 * cos(2 * a - 2.0), -10 * sin(a - 1.5), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LEGS, {"StalkA_L": ("Hips", 0.05, 0.6), "StalkB_L": ("Hips", 0.1, 0.7), "StalkA_R": ("Hips", 0.05, 0.6), "StalkB_R": ("Hips", 0.09, 0.7)})
