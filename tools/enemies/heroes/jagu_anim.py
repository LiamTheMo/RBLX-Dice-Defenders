"""RB16 Jagu: short legs, a great weight. Every step is a stomp, the fists swing like hammers. exec() after w4/moves.py; clips in tools/enemies/anim/Jagu.py."""
WALK_FRAMES = 40
LOOSE = {"Beard": ("Head", 0.06, 0.5), "BeardB": ("Head", 0.12, 0.8), "BeardC": ("Head", 0.18, 1.0), "Mantle_L": ("Chest", 0.08, 0.5), "Mantle_R": ("Chest", 0.08, 0.5), "MantleB": ("Chest", 0.1, 0.6), "Tassel_L": ("Hips", 0.1, 1.0), "Tassel_R": ("Hips", 0.1, 1.0)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.62, ankle=1.0, toe=1.9, narrow=0.3, lift=0.95, strike=-14, push=24), swing(p, 1.25, 0.25, 0.4, 0.3))
    pose.update({"hips": (0.42 * sin(a), 0, 0.2 * cos(2 * a - 2.2) - 0.2), "Hips": (4, 7 * sin(a), 7 * cos(a)), "Spine": (2, -4 * sin(a), -6 * cos(a - 0.3)), "Chest": (4 + 3 * cos(2 * a - 1), -5 * sin(a), -13 * cos(a - 0.4)), "Head": (-6 + 3 * cos(2 * a - 0.4), 2 * sin(a), 11 * cos(a - 0.35))})
    beat = max(0.0, cos(2 * a - 2.6)) ** 2  # the roof tiles jump when a foot lands
    pose.update({"Mantle_L": (0, -7 * beat, 0), "Mantle_R": (0, 7 * beat, 0), "MantleB": (6 * beat, 0, 0)})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
