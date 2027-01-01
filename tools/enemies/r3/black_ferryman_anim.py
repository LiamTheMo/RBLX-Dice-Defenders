"""RB8 Black Ferryman: he leans on the pole and lets the water carry him. exec() after w4/moves.py; clips in tools/enemies/anim/BlackFerryman.py."""
WALK_FRAMES = 42
LOOSE = {"SashA": ("Hips", 0.14, 0.9), "Coat_L": ("Hips", 0.12, 0.6), "Coat_R": ("Hips", 0.12, 0.6), "CoatB": ("Hips", 0.16, 0.8), "Cape": ("Chest", 0.1, 0.5), "CapeB": ("Chest", 0.2, 0.7), "Lamp": ("Hand_R", 0.16, 1.0)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.65, toe=1.25, narrow=0.2, lift=0.45, push=28), swing(p, 0.7, 0.2, 0.35, 0.2))
    pose.update({"hips": (0.14 * sin(a), 0, 0.1 * cos(2 * a - 2.5) - 0.18), "Hips": (3, 3 * sin(a), 5 * cos(a)), "Spine": (4, -2 * sin(a), -4 * cos(a)), "Chest": (5, -2 * sin(a), -6 * cos(a)), "Head": (-7 + 2 * cos(2 * a), 0, 5 * cos(a)), "SashA": (-4 - 5 * sin(2 * a), 0, 0)})
    pose["hand_R"], pose["Hand_R"] = (-0.05, 0.5 * cos(a), 0.35 + 0.15 * cos(2 * a)), (6 + 5 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
