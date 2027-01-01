"""W4E1 Mossback Glutton: a slow four-legged prowl, the whole mane rolling after the shoulders. exec() after moves.py."""
WALK_FRAMES = 34


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.4, 0.54, 0.4, 0.8, 1.3, strike=-6, push=22), paws(p, 2.8, 0.56, 0.8, 0.42))
    pose.update({"hips": (0.3 * sin(a), 0, 0.16 * cos(2 * a - 2.0) - 0.12), "Hips": (2 + 2 * cos(2 * a), 5 * sin(a), 5 * cos(a)), "Chest": (2 + 2 * cos(2 * a - 1), -8 * sin(a), -9 * cos(a)), "Head": (3 * cos(2 * a - 1.4), 7 * sin(a - 0.6), 7 * cos(a)), "Jaw": (3 + 4 * sin(2 * a), 0, 0)})
    for i, s in enumerate("LR"):
        pose["ManeS_" + s] = (0, (1 - 2 * i) * (-3 + 4 * sin(2 * a - 0.5)), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"Mane": ("Chest", 0.12, 1.0), "ManeB": ("Hips", 0.16, 1.2), "Beard": ("Chest", 0.14, 1.0), "ManeS_L": ("Chest", 0.12, 0.9), "ManeS_R": ("Chest", 0.12, 0.9)})
