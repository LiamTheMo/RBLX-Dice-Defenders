"""RB13 Ereshka: she does not hurry. Short even steps under the dress, the key set down like a sceptre, cloak and hair a beat behind. exec() after w4/moves.py;
clips in tools/enemies/anim/Ereshkigal.py."""
WALK_FRAMES = 44
LOOSE = {"Cape": ("Chest", 0.1, 0.4), "CapeB": ("Chest", 0.2, 0.8), "Keys": ("Hips", 0.1, 1.0), "Gown": ("Hips", 0.12, 0.6), "Lamp": ("Hand_R", 0.16, 1.2), "Chain": ("Forearm_L", 0.14, 1.0)}
for _n in "LR":
    LOOSE.update({f"Tail_{_n}": ("Head", 0.06, 0.4), f"TailB_{_n}": ("Head", 0.16, 0.9), f"Side_{_n}": ("Chest", 0.1, 0.4), f"SideB_{_n}": ("Chest", 0.22, 0.8)})


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.64, ankle=0.7, toe=1.7, narrow=0.2, lift=0.35, strike=-6, push=20), swing(p, 0.6, 0.2, 0.2, 0.25))
    pose.update({"hips": (0.16 * sin(a), 0, 0.08 * cos(2 * a - 2.4) - 0.1), "Hips": (0, 3 * sin(a), 4 * cos(a)), "Spine": (0, -3 * sin(a), -3 * cos(a)), "Chest": (-3, -2 * sin(a), -5 * cos(a)), "Head": (2 + 1 * cos(2 * a), 0, 4 * cos(a)), "Gown": (-6 - 3 * sin(2 * a), 0, 0), "Cape": (7 + 2 * sin(2 * a), 0, 0), "CapeB": (6 + 3 * sin(2 * a - 1), 0, 0)})
    pose["hand_R"], pose["Hand_R"] = (-0.05, 0.4 * cos(a), 0.35 + 0.12 * cos(2 * a)), (4 + 3 * cos(a), 0, 0)
    for n, s in (("L", 1), ("R", -1)):
        pose[f"Side_{n}"], pose[f"SideB_{n}"] = (6 + 2 * sin(2 * a + s), -s * 3, 0), (5 + 3 * sin(2 * a - 1 + s), 0, 0)
        pose[f"Tail_{n}"], pose[f"TailB_{n}"] = (2 * sin(2 * a), 0, 0), (3 * sin(2 * a - 1), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L",))
