"""RB6 Scorpion Guard: a marching stride, claws open and shut, the tail swaying over him. exec() after w4/moves.py; clips in tools/enemies/anim/ScorpionGuard.py."""
WALK_FRAMES = 34


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.75, toe=1.5, narrow=0.2, lift=0.7, push=30), swing(p, 1.0, 0.3, 0.3, 0.35))
    pose.update({"hips": (0.16 * sin(a), 0, 0.13 * cos(2 * a - 2.4) - 0.2), "Hips": (2, 3 * sin(a), 8 * cos(a)), "Spine": (0, -2 * sin(a), -6 * cos(a)), "Chest": (0, -3 * sin(a), -9 * cos(a)), "Head": (-1 + 2 * cos(2 * a), 0, 7 * cos(a)),
                 "Fingers_L": (10 + 12 * sin(2 * a), 0, 0), "Fingers_R": (10 - 12 * sin(2 * a), 0, 0)})
    for k in range(6):
        pose[f"Tail{k}"] = (1.6 * sin(2 * a - 0.5 * k), (4 if k else 5) * sin(a - 0.45 * k), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_L", "Hand_R"))
