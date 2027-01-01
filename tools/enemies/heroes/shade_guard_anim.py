"""RB21 Shade Guard: heavy steps behind the shield. exec() after w4/moves.py."""
WALK_FRAMES = 40


def walk(p):
    a = tau * p
    pose = add(shade_walk(p, WALK_FRAMES, weight=1.6, lift=0.6, toe=1.6), swing(p, 0.7, 0.12, 0.3, 0.2))
    pose["hand_L"] = (0, -0.2 + 0.12 * cos(a), 0.3 + 0.12 * cos(2 * a))
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_R",))
