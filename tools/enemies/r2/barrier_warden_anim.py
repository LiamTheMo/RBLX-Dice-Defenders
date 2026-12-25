"""R2E1 Barrier Warden: stone on stone, the shield kept toward the enemy. exec() after w4/moves.py."""
WALK_FRAMES = 38


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.8, 0.6, 0.75, 1.1, 1.5, strike=-10, push=18, narrow=0.2), swing(p, 1.0, 0.2, 0.35, 0.3))
    pose.update({"hips": (0.34 * sin(a), 0, 0.16 * cos(2 * a - 2.4) - 0.2), "Hips": (4, 6 * sin(a), 7 * cos(a)), "Spine": (3, -4 * sin(a), -7 * cos(a)), "Chest": (3, -6 * sin(a), -9 * cos(a)), "Head": (-7 + 3 * cos(2 * a), 5 * sin(a - 0.5), 7 * cos(a))})
    pose["hand_L"] = (0.0, -0.9 + 0.3 * cos(a), 0.5 + 0.15 * cos(2 * a))
    for s, k in (("L", 1), ("R", -1)):
        pose["Pad_" + s] = (0, k * -4 * cos(2 * a - 0.8), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {}, follow=("Hand_L", "Hand_R"))
