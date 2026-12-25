"""RB4 Storm Sovereign: walk. exec() after w4/moves.py; clips in tools/enemies/anim/StormSovereign.py. The staff hand keeps its own orientation."""
WALK_FRAMES = 36
LOOSE = {"HairB": ("Head", 0.08, 0.7), "Tuft_L": ("Head", 0.07, 0.8), "Tuft_R": ("Head", 0.07, 0.8), "SashA": ("Hips", 0.14, 1.0), "Coat_L": ("Hips", 0.12, 0.7), "Coat_R": ("Hips", 0.12, 0.7), "CoatB": ("Hips", 0.16, 0.9)}


def walk(p):
    """Loose and springy on bare feet, head low like a cat, the staff carried off the ground."""
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.6, toe=1.3, narrow=0.4, lift=0.6, push=32), swing(p, 1.0, 0.3, 0.3, 0.3))
    pose.update({"hips": (-0.16 * sin(a + 0.4), 0, 0.14 * cos(2 * a - 2.5) - 0.24), "Hips": (3, 3 * sin(a + 0.4), 9 * cos(a)), "Spine": (2, -2 * sin(a + 0.4), -7 * cos(a)), "Chest": (3, -2 * sin(a + 0.4), -9 * cos(a)), "Head": (-6 + 2 * cos(2 * a), 0, 7 * cos(a)), "SashA": (-8 - 6 * sin(2 * a), 0, 0)})
    pose["hand_R"], pose["Hand_R"] = (-0.1, 0.4 * cos(a), 0.5 + 0.1 * cos(2 * a)), (9 + 3 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
