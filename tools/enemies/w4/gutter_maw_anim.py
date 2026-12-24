"""W4N1 Gutter Maw: a four-legged ape gait, the big arms hauling the body, jaw chattering. exec() after moves.py."""
WALK_FRAMES = 28


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.6, 0.5, 0.55, 1.5, 1.0, strike=-6, push=26), paws(p, 3.0, 0.52, 0.9, 0.5))
    pose.update({"hips": (0.24 * sin(a), 0, 0.2 * cos(2 * a - 2.0) - 0.1), "Hips": (2 + 3 * cos(2 * a), 5 * sin(a), 5 * cos(a)), "Chest": (3 * cos(2 * a - 1), -7 * sin(a), -9 * cos(a)), "Head": (-3 + 4 * cos(2 * a - 1.6), 5 * sin(a - 0.6), 6 * cos(a)), "Jaw": (6 + 7 * sin(4 * a), 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS)
