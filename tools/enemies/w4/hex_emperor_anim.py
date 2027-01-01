"""RB1 Hex Emperor: walk and clips. exec() after moves.py. Impacts sit on BossAbilityLib's CastAt."""
WALK_FRAMES = 46
LOOSE = {"Sleeve_L": ("Chest", 0.12, 0.9), "Sleeve_R": ("Chest", 0.12, 0.9), "ObiB": ("Hips", 0.16, 1.0), "HairB": ("Head", 0.08, 0.5)}


def walk(p):
    """Unhurried, chin up: the sleeves and wide trousers carry the motion."""
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=0.75, toe=1.5, narrow=0.5, lift=0.45, push=28), swing(p, 0.65, 0.2, 0.3, 0.2))
    pose.update({"hips": (-0.1 * sin(a + 0.4), 0, 0.07 * cos(2 * a - 2.5) - 0.14), "Hips": (-1, 2 * sin(a + 0.4), 7 * cos(a)), "Spine": (-2, -1.5 * sin(a + 0.4), -5 * cos(a)), "Chest": (-2, -1.5 * sin(a + 0.4), -8 * cos(a)), "Head": (3, 0, 6 * cos(a)), "ObiB": (8 + 3 * sin(2 * a), 0, 0)})
    for s, k in (("L", 1), ("R", -1)):
        c = k * cos(a - 0.3)
        pose["Sleeve_" + s] = (9 * k * sin(a - 0.6), 0, 0)
        pose["Hem_" + s] = (-10 * k * cos(a) + 4, 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, LOOSE, follow=("Hand_L", "Hand_R"))
