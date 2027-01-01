"""RB20 Shade Spearman: a slow march, the spear goes along with every second step. exec() after w4/moves.py."""
WALK_FRAMES = 36


def walk(p):
    a = tau * p
    pose = add(shade_walk(p, WALK_FRAMES), swing(p, 0.7, 0.12, 0.3, 0.2))
    pose["hand_R"], pose["Hand_R"] = (0, 0.4 * cos(a), 0.25 + 0.2 * cos(2 * a)), (5 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_L",))
