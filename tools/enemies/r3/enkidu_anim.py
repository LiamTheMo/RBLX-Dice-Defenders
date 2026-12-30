"""RB12 Enkiru: light on his feet, the clay arms swing like two bells. exec() after w4/moves.py; clips in tools/enemies/anim/Enkidu.py."""
WALK_FRAMES = 42
LOOSE = {"Rope": ("Hips", 0.08, 0.8)}
for _n in "LR":
    LOOSE.update({f"Mane_{_n}": ("Head", 0.08, 0.5), f"ManeB_{_n}": ("Head", 0.16, 0.9), f"ManeC_{_n}": ("Head", 0.26, 1.2), f"Lock_{_n}": ("Head", 0.1, 0.6)})


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, duty=0.62, ankle=0.9, toe=1.7, narrow=0.2, lift=0.55, strike=-12, push=26), swing(p, 1.05, 0.12, 0.55, 0.16))
    pose.update({"hips": (0.22 * sin(a), 0, 0.12 * cos(2 * a - 2.4) - 0.14), "Hips": (2, 5 * sin(a), 5 * cos(a)), "Spine": (0, -4 * sin(a), -5 * cos(a - 0.3)), "Chest": (3 + 1.5 * cos(2 * a - 1), -4 * sin(a), -9 * cos(a - 0.4)), "Head": (-3 + 1.5 * cos(2 * a), 1.5 * sin(a), 7 * cos(a - 0.3))})
    for n, s in (("L", 1), ("R", -1)):
        pose[f"Mane_{n}"], pose[f"ManeB_{n}"], pose[f"ManeC_{n}"] = (5 + 2 * sin(2 * a), 3 * sin(a - 0.5), 0), (5 + 4 * sin(2 * a - 0.9), 4 * sin(a - 1.1), 0), (5 + 6 * sin(2 * a - 1.7), 5 * sin(a - 1.7), 0)
        pose[f"Lock_{n}"] = (3 * sin(2 * a - 0.8), 3 * sin(a - 0.8), 0)
    pose["Rope"] = (-4 + 6 * sin(2 * a - 0.6), 6 * sin(a - 0.6), 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
