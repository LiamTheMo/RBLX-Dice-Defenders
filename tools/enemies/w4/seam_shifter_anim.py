"""W4B3 Seam Shifter: walk and clips. exec() after moves.py. Impacts sit on BossAbilityLib's CastAt."""
WALK_FRAMES = 42
LOOSE = {"HairB": ("Head", 0.1, 0.4), "HairC": ("Head", 0.2, 0.5), "LockR": ("Head", 0.1, 0.7), "Braid": ("Head", 0.12, 1.0), "SashA": ("Hips", 0.12, 1.0), "SashB": ("Hips", 0.22, 1.1)}


def walk(p):
    """A loose, amused saunter: hips lead, the head tilts from side to side."""
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=1.0, toe=1.75, narrow=0.45, strike=-18), swing(p, 0.95, 0.15, 0.35, 0.3))
    pose.update({"hips": (-0.16 * sin(a + 0.4), -0.05, 0.1 * cos(2 * a - 2.5) - 0.18), "Hips": (-2, 4 * sin(a + 0.4), 10 * cos(a)), "Spine": (-2, -3 * sin(a + 0.4), -8 * cos(a)), "Chest": (-1, -4 * sin(a + 0.4), -9 * cos(a)), "Head": (4, 8 * sin(a - 0.4), 7 * cos(a)),
                 "HairB": (-1 + 2 * sin(2 * a), 0, 0), "HairC": (1 + 3 * sin(2 * a - 1), 0, 0), "SashA": (-6, 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
