"""W4F1 Swarm Wisp: hovers forward on beating shard wings, the body swinging like a lantern. exec() after moves.py."""
WALK_FRAMES = 24


def walk(p):
    a = tau * p
    pose = {"hips": (0.18 * sin(a), 0, 0.9 + 0.45 * sin(2 * a - 1.2)), "Hips": (12 + 4 * cos(2 * a), 6 * sin(a), 6 * cos(a)), "Chest": (-3, 3 * sin(a - 0.4), 0), "Tail": (16 + 8 * sin(2 * a), 0, 10 * sin(a))}
    for s, k in (("L", 1), ("R", -1)):
        pose["Wing_" + s] = (0, k * (4 + 24 * sin(4 * a)), k * 10 * cos(4 * a))
        pose["UpperArm_" + s] = (16 * sin(2 * a + k), k * (-10 + 8 * sin(2 * a)), 0)
        pose["Forearm_" + s] = (-14 + 14 * sin(2 * a - 0.8 + k), 0, 0)
        pose["Hand_" + s] = (10 * sin(2 * a - 1.6 + k), 0, 0)
    return pose


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, {})
