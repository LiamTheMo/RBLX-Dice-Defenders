"""R3N1 Clay Soldier: a stiff drill step. exec() after w4/moves.py."""
WALK_FRAMES = 26


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.7, 0.55, 0.65, 0.6, 1.1, strike=-14, push=30, narrow=0.2), swing(p, 0.7, 0.15, 0.3, 0.2))
    pose.update({"hips": (0.1 * sin(a), 0, 0.12 * cos(2 * a - 2.4) - 0.16), "Hips": (2, 2 * sin(a), 7 * cos(a)), "Spine": (1, 0, -6 * cos(a)), "Chest": (1, -2 * sin(a), -8 * cos(a)), "Head": (-2 + 2 * cos(2 * a), 4 * sin(2 * a), 7 * cos(a))})
    pose["hand_L"] = (0.05, 0.25 * cos(a), 0.45 + 0.1 * sin(2 * a))
    pose["hand_R"], pose["Hand_R"] = (-0.05, 0.4 * cos(a), 0.25 + 0.15 * cos(2 * a)), (8 + 4 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_L",))
