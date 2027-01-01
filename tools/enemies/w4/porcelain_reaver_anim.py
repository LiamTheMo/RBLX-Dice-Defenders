"""W4E3 Porcelain Reaver: a low, hungry prowl; claws half raised, shoulders rolling. exec() after moves.py."""
WALK_FRAMES = 30


def walk(p):
    a = tau * p
    pose = add(feet(p, 3.6, 0.46, 0.6, 0.8, 1.3, strike=-12, push=34, narrow=0.3, ahead=-0.1), swing(p, 1.15, 0.5, 0.3, 0.3, bend=0.7))
    pose.update({"hips": (0.22 * sin(a), -0.1, 0.12 * cos(2 * a - 2.4) - 0.5), "Hips": (9, 5 * sin(a), 10 * cos(a)), "Spine": (8, -3 * sin(a), -10 * cos(a)), "Chest": (8, -6 * sin(a), -12 * cos(a)), "Head": (-24 + 2 * cos(2 * a), 5 * sin(a - 0.5), 12 * cos(a)), "Plate": (-12 - 14 * cos(a), 0, 0)})
    for s, k in (("L", 1), ("R", -1)):
        pose["Fingers_" + s] = (0, k * (-8 + 10 * sin(2 * a + k)), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"Plate": ("Hips", 0.1, 0.6)}, follow=("Hand_L", "Hand_R"))
