"""Mage Orc: Gravity Hymn, Raider Call, War Chant (+ hold), Hellfire Meteor, Hex Barrier (+ hold). Impacts sit on BossAbilityLib's CastAt."""
BLEND = "W1B2_MageOrc/W1B2_MageOrc.blend"
RIG, OUT, HIPS, CHEST, HEAD, HAND = "MageOrc", "MageOrcNew", "Pelvis", "Chest", "Head", "Hand"
LIMBS = {f"{e}_{s}": (f"{u}_{s}", f"{l}_{s}") for s in "LR" for e, u, l in (("Hand", "Upper", "Lower"), ("Foot", "Thigh", "Shin"))}
LOOSE = {"Mantle": ("Chest", 0.1, 0.8), "Hem": ("Chest", 0.17, 1.1), "Stole": ("Pelvis", 0.12, 1.4),
         "Seal_L": ("Chest", 0.08, 1.2), "Seal": ("Chest", 0.1, 1.3), "Seal_R": ("Chest", 0.12, 1.2)}
FOLLOW = ("Hand_L", "Hand_R")


def cape(a, hem=None):
    """+ blows the cloak out behind him, - lets it fall forward against the legs."""
    return {"Mantle": (a, 0, 0), "Hem": (a * 0.7 if hem is None else hem, 0, 0), "Stole": (-a * 0.4, 0, 0)}


def CLIPS():
    rest = {}
    c = {}
    # Gravity Hymn: lifts a weight nobody sees, it trembles over his head, and he brings it down with both fists
    grip = add(body(0.9, -0.2, lean=10, chest=18, head=6), wide(0.45, 0.35), hands(1.5, -2.2, 3.6, (1, 0.6, 0.2)), wrist(-60), cape(6))
    heave = add(body(0.45, -0.35, lean=-4, chest=-6, head=-10), wide(0.45, 0.35), hands(2.5, -1.6, 6.6, (1, 0.6, -0.8)), wrist(-60), cape(-6))
    aloft = add(body(-0.12, -0.5, lean=-8, chest=-18, head=-14), wide(0.45, 0.35), hands(2.0, -0.2, 9.6, (1, 0.3, 0)), wrist(-60), cape(-10))
    drop = add(body(1.35, 1.0, lean=26, chest=30, head=-26), wide(0.6, 0.6), hands(1.15, -3.4, 2.0, (1, 0.2, 0.5)), wrist(20), cape(14))
    c["GravityHymn"] = Clip(2.0, [(0, rest, "s"), (0.28, grip, "out"), (0.6, heave, "s"), (0.92, aloft, "s"), (1.03, add(aloft, body(-0.05, -0.1, chest=-4)), "s"), (1.2, drop, "hit"),
                                  (1.32, add(drop, body(0.2, chest=4)), "out"), (1.6, add(drop, cape(-52, -10)), "s"), (2.0, rest, "s")], [(1.03, "windup_end"), (1.2, "impact")], shake=(0.35, 1.03, 2.2))
    # Raider Call: fills his lungs, blows the war horn over the road, then sends the raiders forward
    breath = add(body(0.15, -0.5, lean=-6, chest=-20, head=-18), wide(0.4, 0.4), hand("R", 1.5, -1.6, 5.4, (1, 0.6, -0.3)), hand("L", 2.7, 0.3, 4.4, (1, 1, 0)), cape(-8))
    raise_ = add(breath, body(-0.1, -0.15, chest=-4, head=-4))
    raise_.update(hand("R", 0.45, -2.0, 7.2, (1, 0.2, -0.5)))
    raise_.update(hand("L", 0.75, -1.9, 6.4, (1, 0.2, -0.6)))
    blow = add(body(0.75, 0.9, lean=12, chest=14, head=-14), step("L", 0.4, -1.1), step("R", 0.4, 0.6), hand("R", 0.45, -3.0, 6.6, (1, 0.2, -0.4)), hand("L", 0.75, -2.8, 5.9, (1, 0.2, -0.6)), cape(22))
    order = add(body(0.6, 0.6, lean=6, chest=6, head=-8, twist=24), step("L", 0.4, -1.1), step("R", 0.4, 0.6), hand("R", 1.0, -3.2, 6.6, (1, 0.4, -0.3)), hand("L", 2.5, 0.7, 4.0, (1, 1, 0)), cape(14))
    c["RaiderCall"] = Clip(1.8, [(0, rest, "s"), (0.34, breath, "s"), (0.7, raise_, "s"), (0.84, add(raise_, body(0, -0.1, chest=-3)), "s"), (1.0, blow, "hit"), (1.28, add(blow, body(0.1, 0.15, chest=3)), "s"),
                                 (1.42, order, "back"), (1.56, order, "s"), (1.8, rest, "s")], [(0.84, "windup_end"), (1.0, "impact")], shake=(0.98, 1.3, 2.2))
    # War Chant: stamps left, stamps right, beats his chest, then throws both fists wide and roars the chant
    low = add(body(0.9, 0, lean=12, chest=14, head=-10), hands(2.4, -1.4, 3.4, (1, 0.8, 0)))
    stampL = add(low, body(-0.35, 0, x=-0.55, tilt=12), step("L", 0.7, -0.5, 1.5, -10), step("R", 0.4, 0.2))
    downL = add(low, body(0.35, 0, x=0.3, tilt=-8), step("L", 0.7, -0.5), step("R", 0.4, 0.2), cape(12))
    stampR = add(low, body(-0.35, 0, x=0.55, tilt=-12), step("L", 0.7, -0.5), step("R", 0.8, -0.3, 1.5, -10))
    downR = add(low, body(0.35, 0, x=0, tilt=4), step("L", 0.7, -0.5), step("R", 0.8, -0.3), cape(12))
    beat = add(body(0.6, 0.1, lean=4, chest=16, head=8), step("L", 0.7, -0.5), step("R", 0.8, -0.3), hands(0.75, -1.9, 5.5, (1, 0.5, 0.2)), cape(4))
    chant = add(body(0.75, 0.2, lean=-6, chest=-24, head=-32), step("L", 0.7, -0.5), step("R", 0.8, -0.3), hands(2.75, -0.9, 7.6, (1, 0.2, -1.2)), wrist(-20), cape(24))
    after_ = add(body(0.55, 0.1, lean=2, chest=-6, head=-8), step("L", 0.7, -0.5), step("R", 0.8, -0.3), hands(2.6, -1.3, 7.0, (1, 0.2, -1.0)), wrist(-20), cape(6))
    c["WarChant"] = Clip(2.3, [(0, rest, "s"), (0.26, stampL, "s"), (0.4, downL, "hit"), (0.6, stampR, "s"), (0.74, downR, "hit"), (0.98, add(beat, body(-0.2, -0.3, chest=-14)), "s"), (1.1, beat, "hit"),
                               (1.34, add(beat, body(0.35, 0.1, chest=10)), "s"), (1.5, chant, "hit"), (1.66, add(chant, body(-0.12, chest=-4)), "out"), (1.95, chant, "s"), (2.3, after_, "s")],
                         [(1.34, "windup_end"), (1.5, "impact")], shake=(1.48, 2.0, 2))

    def sway(t):  # one chant beat a second: fists pump, weight rolls from foot to foot
        a = math.tau * t
        return add(after_, body(0.18 * math.cos(2 * a), 0, x=0.3 * math.sin(a), chest=5 * math.cos(2 * a), head=7 * math.cos(2 * a - 0.6), twist=9 * math.sin(a), tilt=6 * math.sin(a)),
                   {"hand_L": (0, -0.3 * math.cos(2 * a), 0.55 * math.cos(2 * a)), "hand_R": (0, -0.3 * math.cos(2 * a), 0.55 * math.cos(2 * a))}, cape(4 * math.sin(2 * a)))
    c["ChantHold"] = Clip(1.0, [(t / 15, sway(t / 15), "lin") for t in range(16)], loop=True)
    # Hellfire Meteor: reaches into the sky with one hand, closes the fist on a star, and hauls it down across his body
    reach = add(body(0.5, -0.4, lean=-6, chest=-16, head=-30, twist=-26), step("L", 0.4, -0.7), step("R", 0.5, 0.7), hand("R", 1.7, 0.2, 9.3, (1, 0.3, -0.2)), hand("L", 2.0, -2.0, 3.8, (1, 0.5, 0)), wrist(-30), cape(-6))
    seize = add(reach, body(-0.35, -0.1, chest=-6, head=-6, twist=-6))
    seize.update(hand("L", 1.6, -1.2, 5.4, (1, 0.5, 0)))
    haul = add(body(1.4, 1.1, lean=26, chest=28, head=-30, twist=34), step("L", 0.5, -1.4), step("R", 0.6, 0.8, 0.1, 25), hand("R", 0.2, -3.5, 1.9, (1, 0.2, 0.6)), hand("L", 2.6, 0.9, 4.8, (1, 1, 0)), wrist(20), cape(14))
    c["HellfireMeteor"] = Clip(2.3, [(0, rest, "s"), (0.4, add(grip, body(0.3, twist=20)), "s"), (0.85, reach, "s"), (1.0, seize, "back"), (1.32, add(seize, body(0.1, -0.15, chest=-3)), "s"), (1.5, haul, "hit"),
                                     (1.62, add(haul, body(0.2, chest=4)), "out"), (1.95, add(haul, cape(-52, -10)), "s"), (2.3, rest, "s")], [(1.32, "windup_end"), (1.5, "impact")], shake=(0.98, 1.34, 3))
    # Hex Barrier: folds his arms over the seals, sinks, then pushes both palms out and the dome stands
    fold = add(body(1.1, -0.3, lean=10, chest=22, head=20), wide(0.45, 0.3), hand("L", -0.75, -2.1, 5.3, (1, -0.2, -0.3)), hand("R", -0.75, -2.35, 4.7, (1, -0.2, -0.3)), cape(-14))
    push = add(body(0.7, 0.4, lean=-2, chest=-14, head=-16), wide(0.6, 0.45), hands(3.6, -1.7, 5.9, (0.4, 0.8, -0.8)), wrist(-70), cape(30))
    ward = add(body(0.6, 0.1, lean=2, chest=-2, head=-6), wide(0.6, 0.45), hands(3.1, -1.9, 5.0, (0.6, 0.8, -0.6)), wrist(-65), cape(8))
    c["HexBarrier"] = Clip(1.8, [(0, rest, "s"), (0.4, fold, "s"), (0.84, add(fold, body(0.25, chest=4, head=4)), "s"), (1.0, push, "hit"), (1.16, add(push, body(-0.12, 0.1, chest=-4)), "out"), (1.8, ward, "s")],
                           [(0.84, "windup_end"), (1.0, "impact")], shake=(0.45, 0.86, 1.6))

    def hum(t):
        a = math.tau * t
        return add(ward, body(0.12 * math.sin(a), 0, chest=3 * math.sin(a - 0.5), head=3 * math.sin(a - 1)), {"hand_L": (0, 0, 0.22 * math.sin(a + 0.6)), "hand_R": (0, 0, 0.22 * math.sin(a + 0.6))}, cape(5 * math.sin(a - 0.8)))
    c["BarrierHold"] = Clip(1.0, [(t / 12, hum(t / 12), "lin") for t in range(13)], loop=True)
    return c
