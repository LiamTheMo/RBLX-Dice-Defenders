"""W4N2 Soot Toad: a sulky waddle; the belly swings, the arms hang. exec() after moves.py."""
WALK_FRAMES = 30


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.4, 0.46, 0.5, 0.75, 1.7, strike=-10, push=24, narrow=0.2), swing(p, 0.9, 0.15, 0.5, 0.35))
    pose.update({"hips": (0.4 * sin(a), 0, 0.16 * cos(2 * a - 2.4) - 0.16), "Hips": (0, 9 * sin(a), 7 * cos(a)), "Chest": (3, -11 * sin(a - 0.3), -12 * cos(a)), "Head": (-2 + 3 * cos(2 * a), 6 * sin(a - 0.8), 8 * cos(a))})
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"Hair": ("Head", 0.1, 0.9)}, follow=("Hand_L", "Hand_R"))
