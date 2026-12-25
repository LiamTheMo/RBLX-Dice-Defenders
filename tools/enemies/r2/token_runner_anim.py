"""R2N1 Token Runner: a thief's sprint, bent forward, the coin bouncing on his back. exec() after w4/moves.py."""
WALK_FRAMES = 20


def walk(p):
    a = tau * p
    pose = add(feet(p, 3.0, 0.42, 1.3, 0.7, 1.5, strike=-10, push=44, narrow=0.35, ahead=0.2), swing(p, 1.9, 0.35, 0.25, 0.8, 0.6))
    pose.update({"hips": (-0.12 * sin(a), 0, 0.26 * cos(2 * a - 0.6) - 0.1), "Hips": (14, 3 * sin(a), 12 * cos(a)), "Spine": (6, 0, -10 * cos(a)), "Chest": (6, -3 * sin(a), -14 * cos(a)), "Head": (-20 + 4 * cos(2 * a), 0, 11 * cos(a)), "Coin": (5 * sin(2 * a - 0.8), 5 * sin(a), 0)})
    for s, k in (("L", 1), ("R", -1)):
        pose["Ear_" + s] = (0, k * (8 + 9 * sin(2 * a - 0.9)), -k * 20)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"HairB": ("Head", 0.07, 0.7), "Tab": ("Hips", 0.08, 1.2)}, follow=("Hand_L", "Hand_R"))
