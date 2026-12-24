"""Shared walks and pose helpers for the World 4 rigs. exec() after gait.py."""
FPS = 30
LIMBS = {**LEGS, **ARMS}
sin, cos, tau = math.sin, math.cos, math.tau


def stride(p, frames, duty=0.6, ankle=0.95, toe=1.2, narrow=0.35, lift=0.6, strike=-16, push=34, height=10.0):
    """Boss steps: planted feet travel at the boss's 3 studs a second (15 studs tall in game)."""
    return feet(p, 2 * 3 * height / 15 * duty * frames / FPS / 2, duty, lift, ankle, toe, strike, push, narrow)


def paws(p, sweep, duty, lift, first=0.5, narrow=0.0, push=24):
    """Front feet of a four-legged walk: planted flat, peeled off, swung forward. `first`: phase of the left hand."""
    pose = {}
    for s, k in (("L", 1), ("R", -1)):
        q = (p - first - (0 if s == "L" else 0.5)) % 1
        if q < duty:
            u = q / duty
            y, z, a = lerp(-sweep / 2, sweep / 2, u), 0.0, push * smooth((u - 0.75) / 0.25)
            z = 1.1 * math.sin(math.radians(a))
        else:
            u = (q - duty) / (1 - duty)
            y, a = lerp(sweep / 2, -sweep / 2, smooth(u)), push * (1 - smooth(u / 0.7)) - 10 * sin(math.pi * u)
            z = 1.1 * math.sin(math.radians(max(0, a))) + lift * sin(math.pi * u)
        pose["hand_" + s] = (-narrow * k, y, z)
        pose["Hand_" + s] = (a, 0, 0)
    return pose


def swing(p, reach=1.0, out=0.2, lag=0.3, lift=0.3, bend=0.0):
    """Arms go with the opposite leg."""
    pose = {}
    for s, k in (("L", 1), ("R", -1)):
        c = k * cos(tau * p - lag)
        pose["hand_" + s] = (k * (out - 0.2 * max(0, -c)), bend * -1 + reach * c, 0.2 + lift * abs(c) + bend * 0.5)
    return pose
