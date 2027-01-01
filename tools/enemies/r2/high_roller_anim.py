"""RB2 High Roller: walk. exec() after w4/moves.py; clips in tools/enemies/anim/HighRoller.py."""
WALK_FRAMES = 38
LOOSE = {"HairB": ("Head", 0.08, 0.7), "Coat_L": ("Hips", 0.12, 0.8), "Coat_R": ("Hips", 0.12, 0.8), "CoatB": ("Hips", 0.16, 1.0)}


def walk(p):
    """A swagger: hips and shoulders roll, the heavy gauntlet swings low, the coat follows a beat late."""
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.75, toe=1.5, narrow=0.35, lift=0.5, push=30), swing(p, 1.0, 0.35, 0.3, 0.3))
    pose.update({"hips": (-0.2 * sin(a + 0.4), 0, 0.1 * cos(2 * a - 2.5) - 0.18), "Hips": (-2, 4 * sin(a + 0.4), 9 * cos(a)), "Spine": (-2, -3 * sin(a + 0.4), -7 * cos(a)), "Chest": (-4, -4 * sin(a + 0.4), -11 * cos(a)), "Head": (5 + 2 * cos(2 * a), 5 * sin(a), 8 * cos(a)),
                 "CoatB": (10 + 5 * sin(2 * a), 0, 0), "Coat_L": (-6 * cos(a) - 2, 0, 0), "Coat_R": (6 * cos(a) - 2, 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
