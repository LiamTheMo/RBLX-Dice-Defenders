"""Scorpion Guard: Twin Sting, Venom Sac and his life-cycle clips. Impacts sit on BossAbilityLib's CastAt. The tail is six bones; + curls it forward over
his head. Arms 2.6 long from (1.45, 0, 6.6), wrists rest at (2.55, -0.35, 4.2); the pincers reach 3 past the wrist."""
BLEND = "RB6_ScorpionGuard/RB6_ScorpionGuard.blend"
STEM, ANKLE, TOE = "../r3/scorpion_guard", 0.75, 1.5
exec(open(os.path.join(HERE, "w4.py"), encoding="utf-8").read())


def tail(*a, side=0):
    """Degrees of the six tail bones, root first (+ = forward, over the head)."""
    return {f"Tail{k}": (v, side, 0) for k, v in enumerate(a)}


def nip(a):
    """Both pincers: + opens the working finger."""
    return {"Fingers_L": (-a, 0, 0), "Fingers_R": (-a, 0, 0)}


def CLIPS():
    rest, c = {}, {}
    # Twin Sting: feints with one claw, cocks the tail right back and drives the sting over his own head
    feint = add(body(0.7, 0.4, lean=6, chest=6, head=-8, twist=28), ft("R", 0.4, -1.0), ft("L", 0.4, 0.6, 12), hand("R", 1.0, -2.5, 6.0), hand("L", 2.8, 0.2, 5.0), nip(26), tail(-4, -4, -4, -4, 0, 0))
    cock = add(body(0.5, -0.6, lean=-4, chest=-6, head=2, twist=-10), ft("L", 0.4, -0.6), ft("R", 0.5, 0.8, 12), hand("L", 2.4, -1.6, 5.6), hand("R", 2.8, -0.2, 5.4), nip(30), tail(-16, -14, -10, -6, 6, 14))
    sting = add(body(1.9, 0.7, lean=26, chest=22, head=-22), ft("L", 0.7, -1.1), ft("R", 0.7, 0.8, 24), hands(3.2, -0.6, 4.4), nip(34), tail(14, 16, 16, 14, 4, -30))
    c["TwinSting"] = Clip(2.0, key(0, rest, 0.24, feint, "out", 0.4, add(feint, body(0.05)), "s", 0.86, cock, "s", 1.08, add(cock, body(0, -0.1), tail(-3, -3, -2, -2, 0, 0)), "s", 1.2, sting, "hit", 1.3, add(sting, body(-0.08)), "out", 1.6, sting, "s", 2.0, rest, "s"),
                          [(1.08, "windup_end"), (1.2, "impact:SlamHeavy:0.8")])
    # Venom Sac: claws dug in, the tail pumps twice and flicks a sac of venom onto the board
    brace = add(body(1.5, 0.2, lean=16, chest=10, head=-20), wide(0.8, 0.3), hands(2.3, -2.0, 4.0), nip(10), tail(-6, -8, -8, -4, 8, 20))
    pump = add(brace, body(0.15), tail(-4, -6, -6, -4, 6, 14))
    flick = add(body(1.0, 0.5, lean=14, chest=8, head=-14), wide(0.8, 0.3), hands(3.0, -1.0, 5.4), nip(36), tail(10, 14, 14, 10, -6, -44))
    c["VenomSac"] = Clip(2.0, key(0, rest, 0.32, brace, "s", 0.5, pump, "s", 0.66, brace, "s", 0.84, pump, "s", 1.08, add(pump, tail(-3, -3, -3, -2, 0, 0)), "s", 1.2, flick, "hit", 1.32, add(flick, tail(-3, -4, -4, -2, 0, 14)), "out", 1.6, flick, "s", 2.0, rest, "s"),
                         [(1.08, "windup_end"), (1.2, "impact:SlamLight")])
    # Entrance: arms crossed under a folded tail; snaps to attention, claws wide
    folded = add(body(0.5, 0, chest=10, head=20), wide(0.1), hands(0.8, -1.7, 5.2, (1, 0, -0.3)), tail(6, 8, 10, 10, 10, 8))
    proud = add(body(0.3, 0, lean=-2, chest=-14, head=-8), wide(0.7, 0.2), hands(3.7, -0.8, 6.2), nip(36), tail(-8, -8, -6, -4, 6, 14))
    c["Entrance"] = Clip(2.2, key(0, folded, 0.55, folded, "s", 0.8, add(folded, body(0.3, 0, chest=6)), "s", 0.98, proud, "back", 1.12, add(proud, nip(-36)), "out", 1.24, proud, "out", 1.36, add(proud, nip(-36)), "out", 1.7, proud, "s", 2.2, rest, "s"), [(0.98, "land:SlamLight:0.8")])
    coil = add(body(1.1, -0.2, lean=10, chest=16, head=-4), wide(0.5, 0.2), hands(1.6, -1.8, 4.6), tail(8, 8, 8, 8, 6, 0))
    c["Phase2"] = Clip(1.4, key(0, rest, 0.3, coil, "s", 0.46, coil, "s", 0.62, proud, "back", 1.06, proud, "s", 1.4, rest, "s"), [(0.62, "roar")], shake=(0.6, 1.08, 1.6))
    hit = add(body(0.5, -0.8, lean=-8, chest=-14, head=-18, twist=20), ft("L", 0.3, -0.2), ft("R", 0.4, 1.0), hand("L", 3.2, -1.2, 6.0), hand("R", 3.2, 0.2, 5.4), nip(20), tail(-10, -12, -12, -10, -4, 0, side=8))
    droop = add(body(1.3, 0.3, lean=14, chest=18, head=4), wide(0.5, 0.3), hands(1.9, -1.5, 3.4), tail(-6, -10, -14, -16, -10, 0))
    c["Stagger"] = Clip(1.1, key(0, rest, 0.14, hit, "out", 0.34, add(hit, body(0.05, -0.08)), "s", 0.68, droop, "s", 1.1, rest, "s"))
    # Death: one knee, both claws in the ground, the tail topples backwards last
    knee = add(body(2.3, 0.1, lean=10, chest=16, head=10), step("L", 0.4, -1.1), step("R", 0.4, 1.3, 0.2, 60), hands(1.8, -2.2, 3.1), nip(8), tail(2, 2, 2, 2, 0, 0))
    over = add(knee, body(0.1, 0, chest=10, head=18), tail(-22, -24, -22, -20, -10, 6, side=6))
    c["Death"] = Clip(1.9, key(0, rest, 0.16, hit, "out", 0.5, droop, "s", 0.9, knee, "hit", 1.15, add(knee, body(0, 0, head=-14)), "s", 1.6, over, "hit", 1.9, add(over, body(0.03)), "s"), [(0.9, "knee"), (1.6, "fall")])
    return c
