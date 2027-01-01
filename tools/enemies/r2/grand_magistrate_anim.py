"""RB3 Grand Magistrate: walk. exec() after w4/moves.py; clips in tools/enemies/anim/GrandMagistrate.py. The gavel hand keeps its own
orientation (not in `follow`), so the shaft stays upright."""
WALK_FRAMES = 44
LOOSE = {"HairB": ("Head", 0.08, 0.5), "Tab": ("Hips", 0.14, 0.9), "RobeB": ("Hips", 0.16, 0.9), "Sleeve_L": ("Chest", 0.12, 0.9), "Sleeve_R": ("Chest", 0.12, 0.9)}


def walk(p):
    """Measured steps; the gavel is planted with every left foot and lifted between."""
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.75, toe=1.5, narrow=0.35, lift=0.42, push=26), swing(p, 0.6, 0.2, 0.3, 0.2))
    pose.update({"hips": (-0.12 * sin(a + 0.4), 0, 0.07 * cos(2 * a - 2.5) - 0.14), "Hips": (0, 2 * sin(a + 0.4), 6 * cos(a)), "Spine": (-1, -1.5 * sin(a + 0.4), -4 * cos(a)), "Chest": (-2, -1.5 * sin(a + 0.4), -5 * cos(a)), "Head": (2, 0, 4 * cos(a)),
                 "Tab": (-5 - 4 * sin(2 * a), 0, 0), "RobeB": (6 + 4 * sin(2 * a), 0, 0), "Sleeve_L": (8 * sin(a - 0.6), 0, 0)})
    pose["hand_R"], pose["Hand_R"] = (-0.1, 0.5 * cos(a), 0.35 + 0.3 * sin(a)), (5 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
