"""Leg cycles for the World 3 ordinary enemies. exec() after poser.py. Phase 0..1 = one cycle, planted feet slide back `sweep` units."""

LEGS = {f"Foot_{s}": (f"Thigh_{s}", f"Shin_{s}") for s in "LR"}
ARMS = {f"Hand_{s}": (f"UpperArm_{s}", f"Forearm_{s}") for s in "LR"}


def feet(p, sweep, duty, lift, ankle, toe, strike=-14, push=36, narrow=0.0, ahead=0.0):
    """Heel strike, roll over the toe, swing through. ankle / toe: height of the ankle and its distance to the toe tip."""
    def heel(a):
        a = math.radians(max(0, a))
        return toe * math.sin(a) + ankle * math.cos(a) - ankle
    pose = {}
    for side, off in (("L", 0.0), ("R", 0.5)):
        s = 1 if side == "L" else -1
        q = (p - off) % 1
        if q < duty:
            u = q / duty
            y, a = lerp(-sweep / 2, sweep / 2, u), strike * (1 - smooth(u / 0.2)) + push * smooth((u - 0.6) / 0.4)
            z = heel(a) if a > 0 else 0.5 * ankle * math.sin(math.radians(-a))
        else:
            u = (q - duty) / (1 - duty)
            y, a = lerp(sweep / 2, -sweep / 2, smooth(u)), lerp(push, strike, smooth(u))
            z = lerp(heel(push), 0.1, smooth(u)) + lift * math.sin(math.pi * u)
        pose[f"foot_{side}"] = (-narrow * s, y + ahead, z)
        pose[f"Foot_{side}"] = (a, 0, 0)
    return pose


def cycle(rig, name, fn, frames, limbs, loose=None, follow=()):
    """Write <name>_Walk from fn(phase)."""
    po = Poser(rig, limbs, loose, follow)
    po.write(name + "_Walk", po.sample(lambda t: fn((t * 30 / frames) % 1), frames, 30, True), hold=0, loop=1)
    return po
