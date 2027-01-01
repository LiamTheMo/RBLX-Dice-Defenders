"""RB5 Humbaba: walk of a tree that decided to move. exec() after w4/moves.py; clips in tools/enemies/anim/CedarKeeper.py."""
WALK_FRAMES = 44
LOOSE = {"Mane": ("Chest", 0.1, 0.4), "ManeB": ("Chest", 0.2, 0.6), "Branch_L": ("Head", 0.05, 0.3), "Branch_R": ("Head", 0.05, 0.3), "Apron": ("Hips", 0.12, 0.8)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.64, ankle=0.85, toe=1.6, narrow=0.25, lift=0.55, strike=-10, push=22), swing(p, 1.5, 0.35, 0.35, 0.3))
    pose.update({"hips": (0.42 * sin(a), 0, 0.12 * cos(2 * a - 2.4) - 0.24), "Hips": (3, 7 * sin(a), 7 * cos(a)), "Spine": (3, -4 * sin(a), -6 * cos(a)), "Chest": (4, -7 * sin(a), -9 * cos(a)), "Head": (-8 + 2 * cos(2 * a), 6 * sin(a - 0.4), 7 * cos(a)), "Apron": (-5 - 5 * sin(2 * a), 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
