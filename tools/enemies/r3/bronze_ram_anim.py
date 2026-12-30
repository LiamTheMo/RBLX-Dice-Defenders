"""R3E1 Bronze Ram: a trot with the plate held low. exec() after w4/moves.py."""
WALK_FRAMES = 26


def walk(p):
    pose = quad_walk(p, WALK_FRAMES, 2.8, 0.7, 0.14, 1.5)
    pose["Head"] = (8 + 7 * cos(2 * tau * p - 1.4), 0, 3 * cos(tau * p))
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS)
