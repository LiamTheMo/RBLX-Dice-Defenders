"""RB18 Jino: he strolls with his hands in his coat pockets, the coat does the work. exec() after w4/moves.py; clips in tools/enemies/anim/Jino.py."""
WALK_FRAMES = 42
LOOSE = {"Tail": ("Hips", 0.1, 0.8), "TailB": ("Hips", 0.2, 1.1), "Fringe": ("Head", 0.1, 0.35), "Cape": ("Chest", 0.1, 0.5)}
for _n in "LR":
    LOOSE.update({f"Coat_{_n}": ("Hips", 0.1, 0.8), f"CoatB_{_n}": ("Hips", 0.2, 1.1)})
POCKETS = {"hand_L": (-0.56, 0.16, 0.2), "hand_R": (0.56, 0.16, 0.2), "Hand_L": (14, 26, 0), "Hand_R": (14, -26, 0)}


def walk(p):
    a = tau * p
    pose = stride(p, WALK_FRAMES, duty=0.62, ankle=0.9, toe=1.7, narrow=0.3, lift=0.42, strike=-14, push=26)
    pose.update(POCKETS)
    pose.update({"hips": (0.14 * sin(a), 0, 0.1 * cos(2 * a - 2.4) - 0.1), "Hips": (1, 4 * sin(a), 5 * cos(a)), "Spine": (0, -3 * sin(a), -5 * cos(a - 0.3)), "Chest": (-1 + 1.2 * cos(2 * a - 1), -3 * sin(a), -7 * cos(a - 0.4)), "Head": (3 + 1.2 * cos(2 * a), 1.5 * sin(a), 7 * cos(a - 0.3))})
    for n, s in (("L", 1), ("R", -1)):  # the front of the coat opens with the leg that steps
        k = max(0.0, s * cos(a + 0.75))
        pose[f"Coat_{n}"], pose[f"CoatB_{n}"] = (-7 - 24 * k, 0, 0), (-2 + 8 * k - 6 * max(0.0, s * cos(a + 0.1)), 0, 0)
    pose["Tail"], pose["TailB"] = (9 + 5 * sin(2 * a - 0.8), 4 * sin(a - 0.6), 0), (10 + 8 * sin(2 * a - 1.6), 6 * sin(a - 1.2), 0)
    pose["Fringe"], pose["Cape"] = (2.5 * sin(2 * a - 0.9), 2 * sin(a), 0), (3 * sin(2 * a - 1), 4 * sin(a - 0.8), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
