"""W3N3 Brass Brawler: advances with his guard up, bobbing, and jabs with the leading glove. exec() after poser.py."""
exec(compile(open(D + r"\gait.py", encoding="utf8").read(), "gait.py", "exec"), globals())
WALK_FRAMES = 30


def walk(p):
    a = math.tau * p
    pose = feet(p, 3.4, 0.42, 0.55, 0.85, 1.6, strike=-10, push=32, narrow=0.35, ahead=0.05)
    pose["hips"] = (0.24 * math.sin(a), 0, 0.2 * math.cos(2 * a - 2.4) - 0.36)
    pose["Hips"] = (4, 5 * math.sin(a), 10 * math.cos(a))
    pose["Chest"] = (7, -5 * math.sin(a), -20 * math.cos(a))
    pose["Head"] = (-6, 4 * math.sin(a), 11 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        jab = max(0, k * math.cos(a + 2.6)) ** 3  # the glove opposite the leading foot
        pose["hand_" + s] = (k * (1.72 - 2.62), -1.3 - 0.75 * jab, 0.8 + 0.5 * jab)
        pose["Hand_" + s] = (-78 + 26 * jab, k * -6, k * 14)
        pose["pole_Hand_" + s] = (0.5 * k, 0.2, -0.7)
    return pose


def animate(rig):
    return cycle(rig, "BrassBrawler", walk, WALK_FRAMES, {**LEGS, **ARMS}, {"Ant_L": ("Hat", 0.07, 1.4), "Ant_R": ("Hat", 0.1, 1.4), "Hat": ("Head", 0.05, 0.3)})
