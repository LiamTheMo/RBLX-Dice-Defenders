"""W4B2 Briar Sentinel: walk and clips. exec() after moves.py. Impacts sit on BossAbilityLib's CastAt."""
WALK_FRAMES = 42
LOOSE = {"SashA": ("Hips", 0.12, 0.9), "SashB": ("Hips", 0.22, 1.1), "Lotus": ("Chest", 0.1, 0.5)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.95, toe=1.6, narrow=0.3), swing(p, 0.85, 0.2, 0.3, 0.25))
    pose.update({"hips": (-0.1 * sin(a + 0.4), 0, 0.09 * cos(2 * a - 2.5) - 0.18), "Hips": (2, 2.4 * sin(a + 0.4), 7 * cos(a)), "Spine": (1, -1.6 * sin(a + 0.4), -5 * cos(a)), "Chest": (1, -1.6 * sin(a + 0.4), -8 * cos(a)), "Head": (-2, 0, 6 * cos(a))})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
