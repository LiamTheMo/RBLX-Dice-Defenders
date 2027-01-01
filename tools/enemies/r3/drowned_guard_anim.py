"""R4N1 Drowned Guard: wading, one leg dragging, the head lolling. exec() after w4/moves.py."""
WALK_FRAMES = 32
LOOSE = {"Weed": ("Head", 0.14, 0.9), "Rag": ("Hips", 0.14, 0.9)}


def walk(p):
    a = tau * p
    pose = add(feet(p, 2.4, 0.58, 0.4, 0.6, 1.1, strike=-8, push=36, narrow=0.15), swing(p, 0.8, 0.1, 0.4, 0.15))
    pose.update({"hips": (0.26 * sin(a), 0, 0.14 * cos(2 * a - 2.4) - 0.3), "Hips": (6, 6 * sin(a), 7 * cos(a)), "Spine": (6, -4 * sin(a), -5 * cos(a)), "Chest": (6, -6 * sin(a + 0.4), -8 * cos(a)), "Head": (-8 + 4 * cos(2 * a), 12 * sin(a - 0.8), 8 * cos(a))})
    pose["hand_R"], pose["Hand_R"] = (-0.05, 0.5 * cos(a), 0.1 + 0.15 * cos(2 * a)), (10 + 6 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
