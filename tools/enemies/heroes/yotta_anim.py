"""RB17 Yotta: tired and unhurried, hands low, the coat does the moving. exec() after w4/moves.py; clips in tools/enemies/anim/Yotta.py."""
WALK_FRAMES = 44
LOOSE = {"Tail": ("Hips", 0.1, 0.8), "TailB": ("Hips", 0.2, 1.1), "Sash": ("Hips", 0.1, 0.9), "SashB": ("Hips", 0.2, 1.2), "Ring": ("Chest", 0.1, 0.8), "Forelock": ("Head", 0.1, 0.4)}
for _n in "LR":
    LOOSE.update({f"Coat_{_n}": ("Hips", 0.1, 0.8), f"CoatB_{_n}": ("Hips", 0.2, 1.1)})


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.64, ankle=0.9, toe=1.7, narrow=0.2, lift=0.42, strike=-10, push=22), swing(p, 0.7, 0.08, 0.4, 0.1))
    pose.update({"hips": (0.16 * sin(a), 0, 0.09 * cos(2 * a - 2.4) - 0.1), "Hips": (2, 4 * sin(a), 4 * cos(a)), "Spine": (2, -3 * sin(a), -4 * cos(a - 0.3)), "Chest": (4 + 1.2 * cos(2 * a - 1), -3 * sin(a), -7 * cos(a - 0.4)), "Head": (6 + 1.2 * cos(2 * a), 1.5 * sin(a), 5 * cos(a - 0.3))})
    for n, s in (("L", 1), ("R", -1)):  # the front of the coat opens with the leg that steps
        k = max(0.0, s * cos(a + 0.75))
        pose[f"Coat_{n}"], pose[f"CoatB_{n}"] = (-8 - 24 * k, 0, 0), (-2 + 8 * k - 6 * max(0.0, s * cos(a + 0.1)), 0, 0)
    pose["Tail"], pose["TailB"] = (8 + 5 * sin(2 * a - 0.8), 4 * sin(a - 0.6), 0), (9 + 8 * sin(2 * a - 1.6), 6 * sin(a - 1.2), 0)
    pose["Sash"], pose["SashB"] = (-5 + 5 * sin(2 * a - 0.6), 6 * sin(a - 0.6), 0), (-4 + 8 * sin(2 * a - 1.4), 8 * sin(a - 1.3), 0)
    pose["Ring"], pose["Forelock"] = (-3 + 3 * sin(2 * a - 0.8), 4 * sin(a - 0.7), 0), (3 * sin(2 * a - 0.9), 2 * sin(a), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
