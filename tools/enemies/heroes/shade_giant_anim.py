"""RB22 Antlered Shade: the ground shakes under every step; clips in tools/enemies/anim/ShadeGiant.py. exec() after w4/moves.py."""
WALK_FRAMES = 46


def walk(p):
    a = tau * p
    pose = add(shade_walk(p, WALK_FRAMES, weight=2.4, lift=0.75, toe=2.0, narrow=0.2), swing(p, 0.9, 0.15, 0.3, 0.2))
    pose["hand_R"], pose["Hand_R"] = (0, 0.5 * cos(a), 0.2 + 0.25 * cos(2 * a)), (6 * cos(a), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, follow=("Hand_L",))
