"""RB10 King Gilga: a king's slow, broad stride, the axe set down at every second step. exec() after w4/moves.py; clips in tools/enemies/anim/Gilgamesh.py."""
WALK_FRAMES = 42
LOOSE = {"Cape": ("Hips", 0.1, 0.5), "CapeB": ("Hips", 0.2, 0.8)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.62, ankle=0.8, toe=1.5, narrow=0.15, lift=0.5, strike=-12, push=22), swing(p, 0.8, 0.35, 0.3, 0.25))
    pose.update({"hips": (0.22 * sin(a), 0, 0.11 * cos(2 * a - 2.4) - 0.14), "Hips": (0, 4 * sin(a), 6 * cos(a)), "Spine": (-1, -3 * sin(a), -5 * cos(a)), "Chest": (-3, -3 * sin(a), -7 * cos(a)), "Head": (2 + 1.5 * cos(2 * a), 0, 6 * cos(a)), "Cape": (4 + 3 * cos(2 * a), 0, 0), "CapeB": (4 + 4 * cos(2 * a - 1), 0, 0)})
    # the axe foot leaves the ground, swings ahead and lands with the left foot
    up = max(0.0, sin(a))
    pose["hand_R"], pose["Hand_R"] = (-0.12, 0.55 * cos(a), 0.12 + 0.5 * up), (9 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
