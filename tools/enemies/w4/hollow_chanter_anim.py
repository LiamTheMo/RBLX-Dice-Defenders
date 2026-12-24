"""W4N3 Hollow Chanter: small dragging steps with clasped hands; the heavy head rolls and the jaw drones. exec() after moves.py."""
WALK_FRAMES = 36


def walk(p):
    a = tau * p
    pose = feet(p, 2.0, 0.56, 0.3, 0.42, 0.7, strike=-8, push=24)
    pose.update({"hips": (0.16 * sin(a), 0, 0.07 * cos(2 * a - 2.4) - 0.1), "Hips": (3, 5 * sin(a), 7 * cos(a)), "Spine": (2, -4 * sin(a), -5 * cos(a)), "Chest": (3, -5 * sin(a), -4 * cos(a)), "Head": (2 + 5 * cos(2 * a - 0.6), 11 * sin(a - 0.7), 4 * cos(a)), "Jaw": (5 + 5 * sin(2 * a), 0, 0)})
    for s, k in (("L", 1), ("R", -1)):
        pose["hand_" + s] = (0.12 * sin(a), -0.08, 0.1 * cos(2 * a - 0.6))
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, {"Tail": ("Hips", 0.14, 1.2)}, follow=("Hand_L", "Hand_R"))
