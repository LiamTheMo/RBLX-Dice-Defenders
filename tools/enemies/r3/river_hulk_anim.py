"""R4E1 River Hulk: a rolling, dripping stomp, arms like pendulums. exec() after w4/moves.py."""
WALK_FRAMES = 36


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.8, 0.6, 0.6, 0.8, 1.3, strike=-10, push=24, narrow=0.25), swing(p, 1.5, 0.3, 0.35, 0.3))
    pose.update({"hips": (0.36 * sin(a), 0, 0.16 * cos(2 * a - 2.4) - 0.26), "Hips": (5, 7 * sin(a), 7 * cos(a)), "Spine": (4, -4 * sin(a), -7 * cos(a)), "Chest": (4, -7 * sin(a), -10 * cos(a)), "Head": (-9 + 3 * cos(2 * a), 5 * sin(a - 0.5), 8 * cos(a)), "Jaw": (5 + 4 * sin(2 * a), 0, 0), "Reeds": (3 * sin(2 * a), 4 * sin(a - 0.5), 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_L", "Hand_R"))
