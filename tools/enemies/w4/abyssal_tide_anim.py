"""W4B1 Abyssal Tide: walk and clips. exec() after moves.py. Impacts sit on BossAbilityLib's CastAt."""
WALK_FRAMES = 42
LOOSE = {**{f"Tent{n}{ab}": ("Head", 0.1 + (0.12 if ab == "B" else 0), 0.8 if ab == "A" else 1.1) for n in "CLR" for ab in "AB"}, "FlapF": ("Hips", 0.12, 0.8), "FlapB": ("Hips", 0.14, 0.9)}


def walk(p):
    a = tau * p
    pose = add(stride(p, WALK_FRAMES, ankle=1.0, toe=1.7, narrow=0.3, lift=0.7), swing(p, 1.05, 0.2, 0.3, 0.3))
    pose.update({"hips": (-0.14 * sin(a + 0.4), 0, 0.12 * cos(2 * a - 2.5) - 0.2), "Hips": (3, 3 * sin(a + 0.4), 7 * cos(a)), "Spine": (2, -2 * sin(a + 0.4), -6 * cos(a)), "Chest": (3, -3 * sin(a + 0.4), -10 * cos(a)), "Head": (-5, 2 * sin(a), 8 * cos(a))})
    for b in TENT:
        pose[b] = (3 * sin(2 * a - (1.2 if b[-1] == "B" else 0)), 0, 5 * sin(a - (1.0 if b[-1] == "B" else 0)))
    return pose


def animate(rig):
    global TENT
    TENT = [b.name for b in rig.data.bones if b.name.startswith("Tent")]
    loose = {k: v for k, v in LOOSE.items() if k in rig.data.bones}
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS, loose, follow=("Hand_L", "Hand_R"))
