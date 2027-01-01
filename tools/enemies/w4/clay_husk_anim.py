"""W4E2 Clay Husk: a slow lumbering stomp, the great arms swinging like weights. exec() after moves.py."""
WALK_FRAMES = 32


def walk(p):
    a = tau * p
    pose = add(feet(p, 3.0, 0.5, 0.6, 0.85, 1.4, strike=-12, push=26, narrow=0.25), swing(p, 1.3, 0.25, 0.35, 0.35))
    pose.update({"hips": (0.32 * sin(a), 0, 0.14 * cos(2 * a - 2.4) - 0.26), "Hips": (5, 6 * sin(a), 8 * cos(a)), "Spine": (4, -4 * sin(a), -8 * cos(a)), "Chest": (4, -6 * sin(a), -10 * cos(a)), "Head": (-9 + 3 * cos(2 * a), 6 * sin(a - 0.5), 8 * cos(a)), "Cape": (-9, 0, 0), "CapeB": (-2 + 2 * sin(2 * a), 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"Cape": ("Chest", 0.1, 0.4), "CapeB": ("Chest", 0.2, 0.5), "Strip_L": ("Chest", 0.08, 0.6), "StripB_L": ("Chest", 0.18, 0.9), "Strip_R": ("Chest", 0.08, 0.6), "StripB_R": ("Chest", 0.18, 0.9)}, follow=("Hand_L", "Hand_R"))
