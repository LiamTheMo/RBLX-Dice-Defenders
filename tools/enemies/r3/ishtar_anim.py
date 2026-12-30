"""RB11 Ashtara: a dancer's walk, hips first, hair and ribbons a beat behind. exec() after w4/moves.py; clips in tools/enemies/anim/Ishtar.py."""
WALK_FRAMES = 38
LOOSE = {}
for _n in "LR":
    LOOSE.update({f"Tail_{_n}": ("Head", 0.06, 0.4), f"TailB_{_n}": ("Head", 0.14, 0.8), f"TailC_{_n}": ("Head", 0.24, 1.2), f"Veil_{_n}": ("Chest", 0.1, 0.5), f"VeilB_{_n}": ("Chest", 0.22, 1.0)})


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.6, ankle=0.7, toe=1.7, narrow=0.42, lift=0.5, strike=-10, push=28), swing(p, 1.0, 0.3, 0.3, 0.25))
    pose.update({"hips": (0.3 * sin(a), 0, 0.12 * cos(2 * a - 2.4) - 0.12), "Hips": (0, 6 * sin(a), 9 * cos(a)), "Spine": (-1, -5 * sin(a), -6 * cos(a)), "Chest": (-4, -4 * sin(a), -8 * cos(a)), "Head": (3 + 1.5 * cos(2 * a), 0, 6 * cos(a))})
    pose["hand_R"], pose["Hand_R"] = (0.1, 0.4 * cos(a), 0.35 + 0.14 * cos(2 * a)), (6 + 4 * cos(a), 0, 0)
    for n, s in (("L", 1), ("R", -1)):
        pose[f"Veil_{n}"], pose[f"VeilB_{n}"] = (7 + 3 * sin(2 * a), 0, 0), (5 + 6 * sin(2 * a - 1.2 + s * 0.6), 0, 0)
        pose[f"Tail_{n}"], pose[f"TailB_{n}"] = (3 * sin(2 * a), 0, 0), (4 * sin(2 * a - 1), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
